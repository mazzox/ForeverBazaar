local _, ns = ...

local Sync = {}
ns.Sync = Sync

ns.SYNC_CHANNEL_NAME = "ForeverBazaar"
ns.debugComms = false

local SEND_INTERVAL = 0.45        -- Seconds between queued addon messages (throttle-safe)
local HEARTBEAT_INTERVAL = 180    -- 3 minutes between passive mesh heartbeats
local QUERY_COOLDOWN = 20         -- Min seconds between replying to mesh queries per channel

local sendQueue = {}
local lastSendTime = 0
local lastQueryReply = {}
local chunkBuffers = {}
local senderMap = {}              -- Maps display owner name -> exact raw sender string for WHISPER
local msgCounter = 0
local selfTestUntil = 0

local function DebugLog(msg)
    if ns.debugComms then
        ns.Print("|cff38bdf8[Sync]|r " .. tostring(msg))
    end
end

local function GetSyncChannelId()
    if type(GetChannelName) ~= "function" then return nil end
    local ok, id = pcall(GetChannelName, ns.SYNC_CHANNEL_NAME)
    if ok and type(id) == "number" and id > 0 then
        return id
    end
    return nil
end

function Sync:EnsureSyncChannel()
    local id = GetSyncChannelId()
    if id then
        if ChatFrame_RemoveChannel and DEFAULT_CHAT_FRAME then
            pcall(ChatFrame_RemoveChannel, DEFAULT_CHAT_FRAME, ns.SYNC_CHANNEL_NAME)
        end
        return id
    end

    local join = JoinPermanentChannel or JoinChannelByName
    if type(join) == "function" then
        local ok, err = pcall(join, ns.SYNC_CHANNEL_NAME)
        DebugLog("Join channel '" .. ns.SYNC_CHANNEL_NAME .. "': " .. tostring(ok) .. (err and (" " .. tostring(err)) or ""))
        if C_Timer and C_Timer.After then
            C_Timer.After(1.5, function()
                if ChatFrame_RemoveChannel and DEFAULT_CHAT_FRAME then
                    pcall(ChatFrame_RemoveChannel, DEFAULT_CHAT_FRAME, ns.SYNC_CHANNEL_NAME)
                end
                local newId = GetSyncChannelId()
                DebugLog("Sync channel ready, id=" .. tostring(newId))
                if newId then
                    Sync:RequestMeshSync()
                    Sync:BroadcastMySummary(false)
                end
            end)
        end
    end
    return nil
end

local function SendRaw(payload, chatType, target)
    local ok, res
    if C_ChatInfo and C_ChatInfo.SendAddonMessage then
        ok, res = pcall(C_ChatInfo.SendAddonMessage, ns.COMM_PREFIX, payload, chatType, target)
    elseif SendAddonMessage then
        ok, res = pcall(SendAddonMessage, ns.COMM_PREFIX, payload, chatType, target)
    end
    DebugLog(string.format("SEND %s(%s) len=%d ok=%s res=%s", tostring(chatType), tostring(target or "-"), #(payload or ""), tostring(ok), tostring(res)))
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

function Sync:GetActiveMeshTargets()
    local targets = {}
    local chId = GetSyncChannelId()
    if chId then
        table.insert(targets, { chatType = "CHANNEL", target = chId })
    end
    if IsInGuild() then
        table.insert(targets, { chatType = "GUILD", target = nil })
    end
    if IsInRaid() then
        table.insert(targets, { chatType = "RAID", target = nil })
    elseif IsInGroup() then
        table.insert(targets, { chatType = "PARTY", target = nil })
    end
    return targets
end

function Sync:BroadcastMySummary(includeYell)
    local myStore = self:GetMyStoreRecord()
    if not myStore or myStore.status == "Offline" then
        DebugLog("Skip broadcast: My Shop is Offline")
        return
    end

    local packet = ns.Protocol.EncodeSummary(myStore)
    if not packet then return end

    for _, t in ipairs(self:GetActiveMeshTargets()) do
        self:Enqueue(packet, t.chatType, t.target)
    end
    if includeYell and (not ns.db or ns.db.enableYellSync ~= false) then
        self:Enqueue(packet, "YELL")
    end
end

function Sync:RequestMeshSync()
    if not GetSyncChannelId() then
        self:EnsureSyncChannel()
    end
    local queryPacket = ns.Protocol.EncodeQuery()
    for _, t in ipairs(self:GetActiveMeshTargets()) do
        self:Enqueue(queryPacket, t.chatType, t.target)
    end
    if not ns.db or ns.db.enableYellSync ~= false then
        self:Enqueue(queryPacket, "YELL")
    end
end

function Sync:RequestFullStore(owner)
    if not owner or owner == "" then return end
    local req = ns.Protocol.EncodeFullRequest()
    local rawTarget = senderMap[owner] or owner
    self:Enqueue(req, "WHISPER", rawTarget)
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

function Sync:GetStatusReport()
    local chId = GetSyncChannelId()
    local myStatus = (ns.charDb and ns.charDb.status) or "Offline"
    local count = ns.StoreManager and #ns.StoreManager:GetAllStores() or 0
    return string.format("Channel '%s' id=%s | MyShop=%s | Cached=%d | Queue=%d",
        ns.SYNC_CHANNEL_NAME, tostring(chId or "NOT JOINED"), myStatus, count, #sendQueue)
end

local function HandleQuery(channel, target)
    local key = tostring(channel) .. ":" .. tostring(target or "")
    local now = GetTime()
    if (now - (lastQueryReply[key] or 0)) < QUERY_COOLDOWN then
        return
    end
    lastQueryReply[key] = now

    -- Share our own active storefront
    local myStore = Sync:GetMyStoreRecord()
    if myStore and myStore.status ~= "Offline" then
        local myPkt = ns.Protocol.EncodeSummary(myStore)
        if myPkt then
            Sync:Enqueue(myPkt, channel, target)
        end
    end

    -- Relay up to 5 freshest known storefronts from our local directory
    local relayed = 0
    local myName = ns.GetPlayerName()
    for _, store in ipairs(ns.StoreManager:GetAllStores()) do
        if store.owner ~= myName and store.status ~= "Offline" then
            local pkt = ns.Protocol.EncodeSummary(store)
            if pkt then
                Sync:Enqueue(pkt, channel, target)
                relayed = relayed + 1
                if relayed >= 5 then break end
            end
        end
    end
end

local function HandleIncomingChunk(sender, rawSender, pkt)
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
            senderMap[sender] = rawSender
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

    DebugLog(string.format("RECV %s from %s type=%s", tostring(channel), tostring(sender), tostring(pkt.type)))

    if pkt.type == "S" and pkt.store then
        local owner = (pkt.store.owner and pkt.store.owner ~= "") and pkt.store.owner or shortSender
        if owner == myName then return end
        pkt.store.owner = owner
        if owner == shortSender then
            senderMap[owner] = sender
        end
        ns.StoreManager:UpsertSummary(pkt.store)
        if ns.OnStoreUpdated then
            ns.OnStoreUpdated(owner)
        end
    elseif pkt.type == "Q" then
        if channel == "CHANNEL" then
            local chId = GetSyncChannelId()
            if chId then HandleQuery("CHANNEL", chId) end
        elseif channel == "GUILD" or channel == "PARTY" or channel == "RAID" or channel == "YELL" then
            HandleQuery(channel, nil)
        end
    elseif pkt.type == "R" and channel == "WHISPER" then
        self:SendFullStore(sender)
    elseif pkt.type == "F" and channel == "WHISPER" then
        HandleIncomingChunk(shortSender, sender, pkt)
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
        if C_Timer and C_Timer.After then
            C_Timer.After(2.0, function()
                Sync:EnsureSyncChannel()
                Sync:RequestMeshSync()
            end)
        else
            Sync:EnsureSyncChannel()
            Sync:RequestMeshSync()
        end
    elseif event == "CHAT_MSG_ADDON" then
        Sync:OnAddonMessage(...)
    elseif event == "GROUP_ROSTER_UPDATE" then
        Sync:BroadcastMySummary(false)
    end
end)
