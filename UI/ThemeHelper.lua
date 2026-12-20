local _, ns = ...

local Theme = {}
ns.Theme = Theme

Theme.DARK_WOOD_BACKDROP = {
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
    tile = true,
    tileSize = 32,
    edgeSize = 16,
    insets = { left = 4, right = 4, top = 4, bottom = 4 },
}

Theme.INSET_BACKDROP = {
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true,
    tileSize = 16,
    edgeSize = 12,
    insets = { left = 3, right = 3, top = 3, bottom = 3 },
}

Theme.CARD_BACKDROP = {
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true,
    tileSize = 16,
    edgeSize = 14,
    insets = { left = 3, right = 3, top = 3, bottom = 3 },
}

function Theme.GetPreset(presetId)
    for _, preset in ipairs(ns.THEME_PRESETS) do
        if preset.id == presetId then
            return preset
        end
    end
    return ns.THEME_PRESETS[1]
end

function Theme.GetStatusBorderColor(status, presetId)
    if status == "Open" then
        local p = Theme.GetPreset(presetId)
        return p.accent[1], p.accent[2], p.accent[3], 0.95
    elseif status == "Busy" then
        return 0.96, 0.62, 0.04, 0.90
    end
    return 0.35, 0.40, 0.48, 0.70
end

Theme.STAR_ICON = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1"
Theme.STAR_INLINE = "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_1:12:12|t"

function Theme.ApplySolidBackground(frame, r, g, b, a)
    local bg = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
    bg:SetPoint("TOPLEFT", 4, -4)
    bg:SetPoint("BOTTOMRIGHT", -4, 4)
    bg:SetColorTexture(r or 0.07, g or 0.05, b or 0.04, a or 0.98)
    return bg
end

function Theme.GetStatusBadgeText(status)
    if status == "Open" then
        return "|TInterface\\FriendsFrame\\StatusIcon-Online:12:12|t |cff4ade80Open|r"
    elseif status == "Busy" then
        return "|TInterface\\FriendsFrame\\StatusIcon-Away:12:12|t |cfffbbf24Busy|r"
    end
    return "|TInterface\\FriendsFrame\\StatusIcon-Offline:12:12|t |cff94a3b8Offline|r"
end

function Theme.FormatPrice(priceStr)
    if not priceStr or priceStr == "" then return "|cff4ade80Tip|r" end
    local lower = priceStr:lower()
    if lower:find("tip") or lower:find("free") then
        return "|cff4ade80" .. priceStr .. "|r"
    end
    return "|cffffd100" .. priceStr .. "|r"
end

function Theme.GetClassHex(wowClass)
    if wowClass and RAID_CLASS_COLORS and RAID_CLASS_COLORS[wowClass:upper()] then
        return RAID_CLASS_COLORS[wowClass:upper()].colorStr or "ffffffff"
    end
    return "ffffffff"
end

function Theme.FormatFreshness(lastSeen, status)
    if status == "Open" then return "|cff4ade80Live|r" end
    if status == "Offline" then return "|cff94a3b8Offline|r" end
    if not lastSeen then return "" end
    local mins = math.max(1, math.floor((time() - lastSeen) / 60))
    return "|cffd4bc8b" .. mins .. "m ago|r"
end

function Theme.OpenServiceWhisper(owner, serviceName, price)
    if not owner then return end
    local text
    if serviceName then
        text = string.format("/w %s Hey! Looking to buy [%s] (%s) via ForeverBazaar.", owner, serviceName, price or "Tip")
    else
        text = string.format("/w %s Hey! Saw your storefront on ForeverBazaar — are you available?", owner)
    end
    if ChatFrame_OpenChat then
        ChatFrame_OpenChat(text)
    end
end

function Theme.InvitePlayer(owner)
    if not owner then return end
    if C_PartyInfo and C_PartyInfo.InviteUnit then
        C_PartyInfo.InviteUnit(owner)
    elseif InviteUnit then
        InviteUnit(owner)
    end
end

function Theme.PostTradeAd()
    local db = ns.charDb
    if not db then return end
    local zone = (db.zone and db.zone ~= "" and db.zone) or GetRealZoneText() or "Azeroth"
    local active = {}
    for _, srv in ipairs(db.services or {}) do
        if srv.active ~= false then
            table.insert(active, srv.name .. " (" .. (srv.price or "Tip") .. ")")
            if #active >= 2 then break end
        end
    end
    local summary = #active > 0 and table.concat(active, ", ") or "Services available"
    local msg = string.format("WTS [%s] in %s: %s — Full menu on ForeverBazaar (/fb)!", db.shopName or "My Bazaar", zone, summary)

    local tradeChannel = GetChannelName and GetChannelName("Trade - City")
    if not tradeChannel or tradeChannel == 0 then
        tradeChannel = GetChannelName and GetChannelName("Trade")
    end
    if tradeChannel and tradeChannel > 0 then
        SendChatMessage(msg, "CHANNEL", nil, tradeChannel)
        ns.Print("Posted manual ad to Trade channel.")
    else
        -- Fallback to YELL/PRINT if not currently in a Trade channel
        ns.Print("Not in a Trade channel. Preview: " .. msg)
    end
end
