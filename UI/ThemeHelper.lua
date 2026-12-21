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

function Theme.GetStatusBorderColor(status)
    if status == "Open" then
        return 0.25, 0.85, 0.45, 0.95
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

function Theme.AttachTooltip(frame, title, body)
    if not frame then return end
    frame:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(title, 1, 0.82, 0)
        if body and body ~= "" then
            GameTooltip:AddLine(body, 0.9, 0.9, 0.9, true)
        end
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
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
    local formatted = priceStr
        :gsub("(%d+)g", "|cffffd100%1|r|TInterface\\MoneyFrame\\UI-GoldIcon:11:11:1:0|t")
        :gsub("(%d+)s", "|cffd1d5db%1|r|TInterface\\MoneyFrame\\UI-SilverIcon:11:11:1:0|t")
    return formatted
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

local function FormatTemplate(tpl, vars)
    local out = tpl or ""
    for k, v in pairs(vars) do
        local safeVal = tostring(v or ""):gsub("%%", "%%%%")
        out = out:gsub("{" .. k .. "}", safeVal)
    end
    return out
end

function Theme.OpenServiceWhisper(owner, serviceName, price)
    if not owner then return end
    local msg
    if serviceName then
        local tpl = (ns.db and ns.db.whisperTemplate and ns.db.whisperTemplate ~= "" and ns.db.whisperTemplate)
            or ns.DEFAULT_WHISPER_TEMPLATE
            or "Hey! Looking to buy [{service}] ({price}) via ForeverBazaar."
        msg = FormatTemplate(tpl, { service = serviceName, price = price or "Tip" })
    else
        msg = "Hey! Saw your storefront on ForeverBazaar - are you available?"
    end
    if ChatFrame_SendTell then
        ChatFrame_SendTell(owner)
        local editBox = ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()
        if editBox then
            editBox:SetText(msg)
        end
    elseif ChatFrame_OpenChat then
        ChatFrame_OpenChat("/w " .. owner .. " " .. msg)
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

function Theme.GetAvailableAdChannels()
    local opts = {
        { value = "AUTO_TRADE", label = "Auto (Trade / Services)" },
        { value = "YELL",       label = "Yell (Nearby)" },
        { value = "GUILD",      label = "Guild" },
    }
    if GetChannelList then
        local list = { GetChannelList() }
        -- Modern clients return triples (id, name, disabled); older return pairs (id, name)
        local step = (type(list[3]) == "boolean") and 3 or 2
        for i = 1, #list, step do
            local id, name = list[i], list[i + 1]
            if type(id) == "number" and type(name) == "string" and name ~= "" and name:lower() ~= (ns.SYNC_CHANNEL_NAME or "foreverbazaar"):lower() then
                table.insert(opts, { value = "CH:" .. id, label = id .. ". " .. name })
            end
        end
    end
    return opts
end

local function FindAutoTradeChannel()
    if GetChannelList then
        local list = { GetChannelList() }
        local step = (type(list[3]) == "boolean") and 3 or 2
        for i = 1, #list, step do
            local id, name = list[i], list[i + 1]
            if type(id) == "number" and type(name) == "string" then
                local low = name:lower()
                if low:find("trade") or low:find("service") then
                    return id, name
                end
            end
        end
    end
    return nil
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
    local tpl = (ns.db and ns.db.adTemplate and ns.db.adTemplate ~= "" and ns.db.adTemplate)
        or ns.DEFAULT_AD_TEMPLATE
        or "WTS [{shop}] in {zone}: {services} - Full menu on ForeverBazaar (/fb)!"

    local msg = FormatTemplate(tpl, {
        shop = db.shopName or "My Bazaar",
        zone = zone,
        services = summary,
    })
    if #msg > 250 then
        msg = msg:sub(1, 247) .. "..."
    end

    local target = (ns.db and ns.db.adChannel) or "AUTO_TRADE"
    if target == "YELL" then
        SendChatMessage(msg, "YELL")
        ns.Print("Posted ad to Yell.")
    elseif target == "GUILD" then
        if IsInGuild() then
            SendChatMessage(msg, "GUILD")
            ns.Print("Posted ad to Guild chat.")
        else
            ns.Print("You are not in a guild.")
        end
    elseif target:sub(1, 3) == "CH:" then
        local chId = tonumber(target:sub(4))
        if chId and chId > 0 then
            SendChatMessage(msg, "CHANNEL", nil, chId)
            ns.Print("Posted ad to channel " .. chId .. ".")
        else
            ns.Print("Selected channel is unavailable.")
        end
    else
        local chId, chName = FindAutoTradeChannel()
        if chId then
            SendChatMessage(msg, "CHANNEL", nil, chId)
            ns.Print("Posted ad to [" .. chId .. ". " .. chName .. "].")
        else
            ns.Print("No Trade channel found here (switch Ad Channel to Yell/General). Preview: " .. msg)
        end
    end
end

local activeDropdownMenu

function Theme.CloseDropdowns()
    if activeDropdownMenu and activeDropdownMenu:IsShown() then
        activeDropdownMenu:Hide()
    end
    activeDropdownMenu = nil
end

function Theme.CreateDropdown(parent, width, options, initialValue, onSelect)
    local btn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    btn:SetSize(width, 22)

    local arrow = btn:CreateTexture(nil, "OVERLAY")
    arrow:SetSize(14, 14)
    arrow:SetPoint("RIGHT", -4, 0)
    arrow:SetTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up")

    local menu = CreateFrame("Frame", nil, btn, "BackdropTemplate")
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    menu:SetPoint("TOPLEFT", btn, "BOTTOMLEFT", 0, -2)
    menu:SetWidth(math.max(width, 130))
    menu:SetBackdrop(Theme.INSET_BACKDROP)
    menu:SetBackdropColor(0.06, 0.05, 0.04, 0.98)
    menu:SetBackdropBorderColor(0.65, 0.50, 0.22, 0.95)
    Theme.ApplySolidBackground(menu, 0.06, 0.05, 0.04, 0.98)
    menu:EnableMouse(true)
    menu:Hide()

    local selectedValue = initialValue or (options[1] and options[1].value)

    local function UpdateLabel()
        local label = tostring(selectedValue or "")
        for _, opt in ipairs(options) do
            if opt.value == selectedValue then
                label = opt.label
                break
            end
        end
        btn:SetText(label .. "   ")
    end

    for i, opt in ipairs(options) do
        local item = CreateFrame("Button", nil, menu)
        item:SetHeight(20)
        item:SetPoint("TOPLEFT", 6, -(6 + (i - 1) * 21))
        item:SetPoint("TOPRIGHT", -6, -(6 + (i - 1) * 21))

        local hl = item:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(0.85, 0.65, 0.15, 0.25)

        local txt = item:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        txt:SetPoint("LEFT", 4, 0)
        txt:SetText(opt.label)

        item:SetScript("OnClick", function()
            selectedValue = opt.value
            UpdateLabel()
            menu:Hide()
            activeDropdownMenu = nil
            if onSelect then onSelect(opt.value, opt.label) end
        end)
    end
    menu:SetHeight(12 + #options * 21)

    btn:SetScript("OnClick", function()
        if menu:IsShown() then
            menu:Hide()
            activeDropdownMenu = nil
        else
            Theme.CloseDropdowns()
            menu:Show()
            activeDropdownMenu = menu
        end
    end)

    function btn:SetValue(val)
        selectedValue = val
        UpdateLabel()
    end

    function btn:GetValue()
        return selectedValue
    end

    UpdateLabel()
    return btn
end
