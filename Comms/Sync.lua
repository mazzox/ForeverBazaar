local _, ns = ...

local Sync = {}
ns.Sync = Sync

local SEND_INTERVAL = 0.45        -- Seconds between queued addon messages (throttle-safe)
local HEARTBEAT_INTERVAL = 180    -- 3 minutes between passive mesh heartbeats
local QUERY_COOLDOWN = 45         -- Min seconds between replying to mesh queries per channel

local sendQueue = {}
local lastSendTime = 0
local lastQueryReply = {}
local chunkBuffers = {}
local msgCounter = 0
local selfTestUntil = 0

local function SendRaw(payload, chatType, target)
    if C_ChatInfo and C_ChatInfo.SendAddonMessage then
        C_ChatInfo.SendAddonMessage(ns.COMM_PREFIX, payload, chatType, target)
    elseif SendAddonMessage then
        SendAddonMessage(ns.COMM_PREFIX, payload, chatType, target)
    end
end

function Sync:Enqueue(payload, chatType, target)
    if not payload or payload == "" then return end
    if #sendQueue >= 60 then return end -- Hard cap to prevent runaway queues
    table.insert(sendQueue, {
        payload = payload,
        chatType = chatType,
        target = target,
    })
end

function Sync:GetMyStoreRecord()
    local db = ns.charDb
    if not db then return nil end

    local owner = ns.GetPlayerName()
    if not owner then return nil end

    local cats = {}
    local seenCats = {}
    for _, srv in ipairs(db.services or {}) do
        if srv.active ~= false and srv.category and not seenCats[srv.category] then
            seenCats[srv.category] = true
            table.insert(cats, srv.category)
        end
    end

    local zone = (db.zone and db.zone ~= "" and db.zone) or GetRealZoneText() or "Azeroth"
    return {
        owner = owner,
        shopName = db.shopName,
        zone = zone,
        status = db.status or "Offline",
        presetId = db.presetId or "dalaran",
        pattern = db.pattern or "runes",
        emblem = db.emblem,
        categories = cats,
        tagline = db.tagline or "",
        services = db.services or {},
    }
end

function Sync:GetActiveMeshChannels()
    local channels = {}
    if IsInGuild() then
        table.insert(channels, "GUILD")
    end
    if IsInRaid() then
        table.insert(channels, "RAID")
    elseif IsInGroup() then
        table.insert(channels, "PARTY")
    end
    return channels
end

function Sync:BroadcastMySummary(includeYell)
    local myStore = self:GetMyStoreRecord()
    if not myStore or myStore.status == "Offline" then return end

    local packet = ns.Protocol.EncodeSummary(myStore)
    if not packet then return end

    for _, ch in ipairs(self:GetActiveMeshChannels()) do
        self:Enqueue(packet, ch)
    end
    if includeYell and (not ns.db or ns.db.enableYellSync ~= false) then
        self:Enqueue(packet, "YELL")
    end
end

function Sync:RequestMeshSync()
    local queryPacket = ns.Protocol.EncodeQuery()
    for _, ch in ipairs(self:GetActiveMeshChannels()) do
        self:Enqueue(queryPacket, ch)
    end
    if not ns.db or ns.db.enableYellSync ~= false then
        self:Enqueue(queryPacket, "YELL")
    end
end

function Sync:RequestFullStore(owner)
    if not owner or owner == "" then return end
    local req = ns.Protocol.EncodeFullRequest()
    self:Enqueue(req, "WHISPER", owner)
end

function Sync:SendFullStore(target)
    local myStore = self:GetMyStoreRecord()
    if not myStore then return end
    msgCounter = msgCounter + 1
    local chunks = ns.Protocol.EncodeFullStoreChunks(myStore, msgCounter)
    for _, pkt in ipairs(chunks) do
        self:Enqueue(pkt, "WHISPER", target)
    end
end

function Sync:RunSelfTest()
    local me = ns.GetPlayerName()
    if not me then return end
    selfTestUntil = GetTime() + 10
    ns.Print("Running live WHISPER self-test to " .. me .. "...")
    self:RequestFullStore(me)
end

local function HandleQuery(channel)
    local now = GetTime()
    if (now - (lastQueryReply[channel] or 0)) < QUERY_COOLDOWN then
        return
    end
    lastQueryReply[channel] = now

    -- Share our own active storefront
    local myStore = Sync:GetMyStoreRecord()
    if myStore and myStore.status ~= "Offline" then
        local myPkt = ns.Protocol.EncodeSummary(myStore)
        if myPkt then
            Sync:Enqueue(myPkt, channel)
        end
    end

    -- Relay up to 5 freshest known storefronts from our local directory
    local relayed = 0
    local myName = ns.GetPlayerName()
    for _, store in ipairs(ns.StoreManager:GetAllStores()) do
        if store.owner ~= myName and store.status ~= "Offline" then
            local pkt = ns.Protocol.EncodeSummary(store)
            if pkt then
                Sync:Enqueue(pkt, channel)
                relayed = relayed + 1
                if relayed >= 5 then break end
            end
        end
    end
end

local function HandleIncomingChunk(sender, pkt)
    local key = sender .. ":" .. tostring(pkt.msgId)
    local buf = chunkBuffers[key]
    if not buf then
        buf = { total = pkt.total, parts = {}, received = 0, createdAt = GetTime() }
        chunkBuffers[key] = buf
    end
    if not buf.parts[pkt.index] then
        buf.parts[pkt.index] = pkt.payload
        buf.received = buf.received + 1
    end
    if buf.received >= buf.total then
        local combined = table.concat(buf.parts)
        chunkBuffers[key] = nil
        local fullStore = ns.Protocol.DecodeFullBody(combined)
        if fullStore and fullStore.owner then
            fullStore.owner = sender
            ns.StoreManager:UpsertFullStore(fullStore)
            if GetTime() <= selfTestUntil and sender == ns.GetPlayerName() then
                selfTestUntil = 0
                ns.Print(string.format("|cff4ade80Self-test PASSED!|r Live WHISPER round-trip received (%d services, %d chunk(s)).", #(fullStore.services or {}), buf.total))
            end
            if ns.OnStoreUpdated then
                ns.OnStoreUpdated(sender)
            end
        end
    end
end

function Sync:OnAddonMessage(prefix, message, channel, sender)
    if prefix ~= ns.COMM_PREFIX then return end
    local myName = ns.GetPlayerName()
    local shortSender = sender and sender:match("^([^%-]+)") or sender
    local allowSelf = (channel == "WHISPER" and GetTime() <= selfTestUntil)
    if shortSender == myName and not allowSelf then return end

    local pkt = ns.Protocol.Decode(message)
    if not pkt then return end

    if pkt.type == "S" and pkt.store then
        pkt.store.owner = shortSender
        ns.StoreManager:UpsertSummary(pkt.store)
    elseif pkt.type == "Q" then
        if channel == "GUILD" or channel == "PARTY" or channel == "RAID" or channel == "YELL" then
            HandleQuery(channel)
        end
    elseif pkt.type == "R" and channel == "WHISPER" then
        self:SendFullStore(sender)
    elseif pkt.type == "F" and channel == "WHISPER" then
        HandleIncomingChunk(shortSender, pkt)
    end
end

-- Event & Throttle Frame
local syncFrame = CreateFrame("Frame")
syncFrame:RegisterEvent("PLAYER_LOGIN")
syncFrame:RegisterEvent("CHAT_MSG_ADDON")
syncFrame:RegisterEvent("GROUP_ROSTER_UPDATE")

local lastHeartbeat = 0
syncFrame:SetScript("OnUpdate", function()
    local now = GetTime()
    if #sendQueue > 0 and (now - lastSendTime) >= SEND_INTERVAL then
        lastSendTime = now
        local item = table.remove(sendQueue, 1)
        SendRaw(item.payload, item.chatType, item.target)
    end
    if (now - lastHeartbeat) >= HEARTBEAT_INTERVAL then
        lastHeartbeat = now
        Sync:BroadcastMySummary(false)
    end
end)

syncFrame:SetScript("OnEvent", function(_, event, ...)
    if event == "PLAYER_LOGIN" then
        if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
            C_ChatInfo.RegisterAddonMessagePrefix(ns.COMM_PREFIX)
        elseif RegisterAddonMessagePrefix then
            RegisterAddonMessagePrefix(ns.COMM_PREFIX)
        end
        lastHeartbeat = GetTime()
        Sync:RequestMeshSync()
    elseif event == "CHAT_MSG_ADDON" then
        Sync:OnAddonMessage(...)
    elseif event == "GROUP_ROSTER_UPDATE" then
        Sync:BroadcastMySummary(false)
    end
end)
