local _, ns = ...

local Protocol = {}
ns.Protocol = Protocol

ns.COMM_PREFIX = "FBZ1"

local SEP = "\031"      -- Unit Separator (safe against normal chat text)
local SUB_SEP = "\030"  -- Record Separator for nested service items

local function Sanitize(str, maxLen)
    str = tostring(str or "")
    str = str:gsub("[\030\031\r\n]", " ")
    if maxLen and #str > maxLen then
        str = str:sub(1, maxLen)
    end
    return str
end

local function Split(str, sep)
    local out = {}
    local pattern = "([^" .. sep .. "]*)" .. sep .. "?"
    for field in str:gmatch(pattern) do
        table.insert(out, field)
        if #out > 64 then break end
    end
    return out
end

local function EmblemToId(tex)
    for _, emb in ipairs(ns.EMBLEMS or {}) do
        if emb.texture == tex then return emb.id end
    end
    return ""
end

local function IdToEmblem(id)
    for _, emb in ipairs(ns.EMBLEMS or {}) do
        if emb.id == id then return emb.texture end
    end
    return nil
end

-- Encode a compact <= 255 byte summary for mesh relay
function Protocol.EncodeSummary(store)
    if not store or not store.owner then return nil end
    local cats = table.concat(store.categories or {}, ",")
    local parts = {
        tostring(ns.PROTOCOL_VERSION),
        "S",
        Sanitize(store.owner, 32),
        Sanitize(store.shopName, 44),
        Sanitize(store.zone, 30),
        Sanitize(store.status, 10),
        Sanitize(store.presetId, 14),
        Sanitize(store.pattern, 14),
        Sanitize(cats, 36),
        Sanitize(store.tagline, 52),
        Sanitize(EmblemToId(store.emblem), 12),
    }
    local msg = table.concat(parts, SEP)
    if #msg > 250 then
        msg = msg:sub(1, 250)
    end
    return msg
end

-- Encode a lightweight mesh ping/query
function Protocol.EncodeQuery()
    return tostring(ns.PROTOCOL_VERSION) .. SEP .. "Q"
end

-- Encode a 1-to-1 WHISPER request for a provider's full storefront
function Protocol.EncodeFullRequest()
    return tostring(ns.PROTOCOL_VERSION) .. SEP .. "R"
end

-- Encode a full storefront (services included) into <= 240-byte chunks for WHISPER
function Protocol.EncodeFullStoreChunks(store, msgId)
    local serviceChunks = {}
    for _, srv in ipairs(store.services or {}) do
        if srv.active ~= false then
            local s = table.concat({
                Sanitize(srv.name, 48),
                Sanitize(srv.price, 16),
                Sanitize(srv.category or "Enchants", 16),
                Sanitize(srv.mats or "", 24),
                Sanitize(srv.desc, 80),
            }, "~")
            table.insert(serviceChunks, s)
        end
    end

    local body = table.concat({
        Sanitize(store.owner, 32),
        Sanitize(store.shopName, 48),
        Sanitize(store.zone, 32),
        Sanitize(store.status, 10),
        Sanitize(store.presetId, 16),
        Sanitize(EmblemToId(store.emblem), 16),
        Sanitize(store.tagline, 80),
        table.concat(serviceChunks, SUB_SEP),
    }, SEP)

    local maxPayload = 200
    local total = math.max(1, math.ceil(#body / maxPayload))
    local packets = {}
    for i = 1, total do
        local slice = body:sub((i - 1) * maxPayload + 1, i * maxPayload)
        local header = table.concat({
            tostring(ns.PROTOCOL_VERSION),
            "F",
            tostring(msgId),
            tostring(i),
            tostring(total),
            slice,
        }, SEP)
        table.insert(packets, header)
    end
    return packets
end

-- Decode any incoming ForeverBazaar packet
function Protocol.Decode(raw)
    if type(raw) ~= "string" or raw == "" then return nil end

    -- Fast-path for chunked F packets so SEP characters inside payload stay intact
    local fVer, fMsgId, fIdx, fTotal, fPayload = raw:match("^(%d+)" .. SEP .. "F" .. SEP .. "([^" .. SEP .. "]+)" .. SEP .. "(%d+)" .. SEP .. "(%d+)" .. SEP .. "(.*)$")
    if fVer then
        local ver = tonumber(fVer)
        if not ver or ver > ns.PROTOCOL_VERSION then return nil end
        return {
            type = "F",
            version = ver,
            msgId = fMsgId,
            index = tonumber(fIdx) or 1,
            total = tonumber(fTotal) or 1,
            payload = fPayload or "",
        }
    end

    local fields = Split(raw, SEP)
    local ver = tonumber(fields[1])
    if not ver or ver > ns.PROTOCOL_VERSION then
        return nil -- Ignore unknown future protocol versions safely
    end

    local msgType = fields[2]
    if msgType == "S" then
        local cats = {}
        for c in (fields[9] or ""):gmatch("[^,]+") do
            table.insert(cats, c)
        end
        return {
            type = "S",
            version = ver,
            store = {
                owner = fields[3],
                shopName = fields[4],
                zone = fields[5],
                status = fields[6],
                presetId = fields[7],
                pattern = fields[8],
                categories = cats,
                tagline = fields[10] or "",
                emblem = IdToEmblem(fields[11]),
            },
        }
    elseif msgType == "Q" then
        return { type = "Q", version = ver }
    elseif msgType == "R" then
        return { type = "R", version = ver }
    elseif msgType == "F" then
        return {
            type = "F",
            version = ver,
            msgId = fields[3],
            index = tonumber(fields[4]) or 1,
            total = tonumber(fields[5]) or 1,
            payload = fields[6] or "",
        }
    end
    return nil
end

function Protocol.DecodeFullBody(body)
    local fields = Split(body, SEP)
    local services = {}
    local rawServices = fields[8] or ""
    if rawServices ~= "" then
        for entry in rawServices:gmatch("[^" .. SUB_SEP .. "]+") do
            local p = Split(entry, "~")
            if p[1] and p[1] ~= "" then
                table.insert(services, {
                    name = p[1],
                    price = p[2] or "Tip",
                    category = p[3] or "Enchants",
                    mats = p[4] or "",
                    desc = p[5] or "",
                    active = true,
                })
            end
        end
    end
    return {
        owner = fields[1],
        shopName = fields[2],
        zone = fields[3],
        status = fields[4],
        presetId = fields[5],
        emblem = IdToEmblem(fields[6]),
        tagline = fields[7] or "",
        services = services,
        hasFullDetails = true,
    }
end
