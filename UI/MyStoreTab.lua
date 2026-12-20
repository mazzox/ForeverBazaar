local _, ns = ...

local MyStoreTab = {}
ns.MyStoreTab = MyStoreTab

local container
local serviceRows = {}
local presetButtons = {}

local function CreateLabeledInput(parent, labelText, width, anchor, relPoint, x, y)
    local label = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    label:SetPoint("TOPLEFT", anchor, relPoint, x, y)
    label:SetText(labelText)

    local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    box:SetSize(width, 22)
    box:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 4, -4)
    box:SetAutoFocus(false)
    return box, label
end

function MyStoreTab:Build(parent)
    if container then return container end

    container = CreateFrame("Frame", nil, parent)
    container:SetAllPoints()

    -- LEFT COLUMN: Two decoupled panels (1. Identity & Bio, 2. Service Menu & Pricing)
    local idPanel = CreateFrame("Frame", nil, container, "BackdropTemplate")
    idPanel:SetPoint("TOPLEFT", 0, 0)
    idPanel:SetSize(490, 128)
    idPanel:SetBackdrop(ns.Theme.INSET_BACKDROP)
    idPanel:SetBackdropColor(0.06, 0.05, 0.04, 0.92)
    idPanel:SetBackdropBorderColor(0.42, 0.31, 0.15, 0.9)

    local idHeader = idPanel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    idHeader:SetPoint("TOPLEFT", 12, -10)
    idHeader:SetText("|cffffd1001. Storefront Identity & Bio|r")

    local shopBox = CreateLabeledInput(idPanel, "Storefront Name", 222, idHeader, "BOTTOMLEFT", 0, -8)
    shopBox:SetScript("OnTextChanged", function(self)
        if ns.charDb then
            ns.charDb.shopName = self:GetText()
            MyStoreTab:RefreshPreview()
        end
    end)
    container.shopBox = shopBox

    local zoneBox = CreateLabeledInput(idPanel, "Hub / Zone (blank = auto)", 212, idHeader, "BOTTOMLEFT", 242, -8)
    zoneBox:SetScript("OnTextChanged", function(self)
        if ns.charDb then
            ns.charDb.zone = self:GetText()
            MyStoreTab:RefreshPreview()
        end
    end)
    container.zoneBox = zoneBox

    local tagBox = CreateLabeledInput(idPanel, "Tagline / Trade Pitch", 454, shopBox, "BOTTOMLEFT", -4, -10)
    tagBox:SetScript("OnTextChanged", function(self)
        if ns.charDb then
            ns.charDb.tagline = self:GetText()
            MyStoreTab:RefreshPreview()
        end
    end)
    container.tagBox = tagBox

    -- 2. Service Menu & Pricing (Separate Panel)
    local left = CreateFrame("Frame", nil, container, "BackdropTemplate")
    left:SetPoint("TOPLEFT", idPanel, "BOTTOMLEFT", 0, -10)
    left:SetPoint("BOTTOMLEFT", 0, 0)
    left:SetWidth(490)
    left:SetBackdrop(ns.Theme.INSET_BACKDROP)
    left:SetBackdropColor(0.06, 0.05, 0.04, 0.92)
    left:SetBackdropBorderColor(0.42, 0.31, 0.15, 0.9)

    local srvHeader = left:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    srvHeader:SetPoint("TOPLEFT", 12, -10)
    srvHeader:SetText("|cffffd1002. Service Menu & Pricing|r")

    local srvNameBox = CreateLabeledInput(left, "Service Name", 220, srvHeader, "BOTTOMLEFT", 0, -8)
    local goldBox = CreateLabeledInput(left, "Gold", 52, srvHeader, "BOTTOMLEFT", 234, -8)
    goldBox:SetNumeric(true)
    goldBox:SetText("5")

    local catLabel = left:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    catLabel:SetPoint("TOPLEFT", srvHeader, "BOTTOMLEFT", 300, -8)
    catLabel:SetText("Category")

    local selectedCatIndex = 1
    local catBtn = CreateFrame("Button", nil, left, "UIPanelButtonTemplate")
    catBtn:SetSize(96, 22)
    catBtn:SetPoint("TOPLEFT", catLabel, "BOTTOMLEFT", 0, -4)
    catBtn:SetText(ns.CATEGORIES[selectedCatIndex].id)
    catBtn:SetScript("OnClick", function(self)
        selectedCatIndex = (selectedCatIndex % #ns.CATEGORIES) + 1
        self:SetText(ns.CATEGORIES[selectedCatIndex].id)
    end)

    local tipCheck = CreateFrame("CheckButton", nil, left, "UICheckButtonTemplate")
    tipCheck:SetSize(22, 22)
    tipCheck:SetPoint("TOPLEFT", srvNameBox, "BOTTOMLEFT", -6, -10)
    local tipLabel = left:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    tipLabel:SetPoint("LEFT", tipCheck, "RIGHT", 2, 0)
    tipLabel:SetText("Tip / Free")

    local matsOptions = { "Your Mats", "Mats Included", "No Mats Needed" }
    local matsIndex = 1
    local matsBtn = CreateFrame("Button", nil, left, "UIPanelButtonTemplate")
    matsBtn:SetSize(118, 22)
    matsBtn:SetPoint("LEFT", tipLabel, "RIGHT", 14, 0)
    matsBtn:SetText(matsOptions[matsIndex])
    matsBtn:SetScript("OnClick", function(self)
        matsIndex = (matsIndex % #matsOptions) + 1
        self:SetText(matsOptions[matsIndex])
    end)

    local addBtn = CreateFrame("Button", nil, left, "UIPanelButtonTemplate")
    addBtn:SetSize(108, 22)
    addBtn:SetPoint("RIGHT", left, "RIGHT", -14, 0)
    addBtn:SetPoint("TOP", matsBtn, "TOP", 0, 0)
    addBtn:SetText("+ Add Service")
    addBtn:SetScript("OnClick", function()
        local name = (srvNameBox:GetText() or ""):trim()
        if name == "" then
            ns.Print("Enter a service name first.")
            return
        end
        local price = tipCheck:GetChecked() and "Tip" or (tostring(tonumber(goldBox:GetText()) or 5) .. "g")
        table.insert(ns.charDb.services, {
            name = name,
            price = price,
            category = ns.CATEGORIES[selectedCatIndex].id,
            mats = matsOptions[matsIndex],
            desc = matsOptions[matsIndex],
            active = true,
        })
        srvNameBox:SetText("")
        MyStoreTab:Refresh()
        if ns.Sync then ns.Sync:BroadcastMySummary(false) end
    end)

    -- Scrollable Service List
    local listBox = CreateFrame("Frame", nil, left, "BackdropTemplate")
    listBox:SetPoint("TOPLEFT", tipCheck, "BOTTOMLEFT", 2, -8)
    listBox:SetPoint("BOTTOMRIGHT", left, "BOTTOMRIGHT", -10, 10)
    listBox:SetBackdrop(ns.Theme.INSET_BACKDROP)
    listBox:SetBackdropColor(0.04, 0.03, 0.03, 0.9)
    listBox:SetBackdropBorderColor(0.25, 0.19, 0.09, 0.85)

    local scroll = CreateFrame("ScrollFrame", "ForeverBazaarMyServicesScroll", listBox, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 4, -4)
    scroll:SetPoint("BOTTOMRIGHT", -26, 4)

    local scrollChild = CreateFrame("Frame", nil, scroll)
    scrollChild:SetSize(435, 160)
    scroll:SetScrollChild(scrollChild)
    container.scrollChild = scrollChild

    -- RIGHT PANEL: Live Preview + Storefront Theme + Banner Pattern + Trade Ad
    local right = CreateFrame("Frame", nil, container, "BackdropTemplate")
    right:SetPoint("TOPLEFT", idPanel, "TOPRIGHT", 10, 0)
    right:SetPoint("BOTTOMRIGHT", 0, 0)
    right:SetBackdrop(ns.Theme.INSET_BACKDROP)
    right:SetBackdropColor(0.06, 0.05, 0.04, 0.92)
    right:SetBackdropBorderColor(0.38, 0.28, 0.14, 0.9)

    local prevHeader = right:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    prevHeader:SetPoint("TOPLEFT", 12, -12)
    prevHeader:SetText("|cffffd100Live Card Preview|r")

    local previewCard = CreateFrame("Frame", nil, right, "BackdropTemplate")
    previewCard:SetPoint("TOPLEFT", prevHeader, "BOTTOMLEFT", 0, -8)
    previewCard:SetPoint("TOPRIGHT", right, "TOPRIGHT", -12, -32)
    previewCard:SetHeight(112)
    previewCard:SetBackdrop(ns.Theme.CARD_BACKDROP)
    previewCard:SetBackdropColor(0.08, 0.07, 0.06, 0.95)
    container.previewCard = previewCard

    local prevBg = previewCard:CreateTexture(nil, "BACKGROUND")
    prevBg:SetPoint("TOPLEFT", 4, -4)
    prevBg:SetPoint("BOTTOMRIGHT", -4, 4)
    prevBg:SetTexture("Interface\\Buttons\\WHITE8X8")
    container.prevBg = prevBg

    local prevIcon = previewCard:CreateTexture(nil, "ARTWORK")
    prevIcon:SetSize(38, 38)
    prevIcon:SetPoint("TOPLEFT", 12, -12)
    container.prevIcon = prevIcon

    local prevTitle = previewCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    prevTitle:SetPoint("TOPLEFT", prevIcon, "TOPRIGHT", 10, -2)
    prevTitle:SetPoint("RIGHT", previewCard, "RIGHT", -12, 0)
    prevTitle:SetJustifyH("LEFT")
    prevTitle:SetWordWrap(false)
    container.prevTitle = prevTitle

    local prevMeta = previewCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    prevMeta:SetPoint("TOPLEFT", prevTitle, "BOTTOMLEFT", 0, -4)
    prevMeta:SetPoint("RIGHT", previewCard, "RIGHT", -12, 0)
    prevMeta:SetJustifyH("LEFT")
    container.prevMeta = prevMeta

    local prevTag = previewCard:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    prevTag:SetPoint("BOTTOMLEFT", 12, 12)
    prevTag:SetPoint("RIGHT", previewCard, "RIGHT", -12, 0)
    prevTag:SetJustifyH("LEFT")
    prevTag:SetWordWrap(false)
    container.prevTag = prevTag

    -- Storefront Theme Presets
    local themeHeader = right:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    themeHeader:SetPoint("TOPLEFT", previewCard, "BOTTOMLEFT", 0, -14)
    themeHeader:SetText("|cffffd1003. Storefront Theme|r")

    for i, preset in ipairs(ns.THEME_PRESETS) do
        local col = (i - 1) % 2
        local row = math.floor((i - 1) / 2)
        local btn = CreateFrame("Button", nil, right, "UIPanelButtonTemplate")
        btn:SetSize(156, 24)
        btn:SetPoint("TOPLEFT", themeHeader, "BOTTOMLEFT", col * 164, -(8 + row * 28))
        btn:SetText(preset.name)
        btn:SetScript("OnClick", function()
            ns.charDb.presetId = preset.id
            ns.charDb.pattern = preset.pattern
            ns.charDb.emblem = preset.emblem
            MyStoreTab:Refresh()
            if ns.Sync then ns.Sync:BroadcastMySummary(false) end
        end)
        presetButtons[preset.id] = btn
    end

    local autoInfo = right:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    autoInfo:SetPoint("TOPLEFT", themeHeader, "BOTTOMLEFT", 0, -94)
    autoInfo:SetPoint("RIGHT", right, "RIGHT", -12, 0)
    autoInfo:SetJustifyH("LEFT")
    autoInfo:SetText("Accent & status border (Solid=Open, Dashed=Busy, Dim=Offline) are automatic.")

    -- Shop Emblem Picker (8 WoW Icons)
    local emblemHeader = right:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    emblemHeader:SetPoint("TOPLEFT", autoInfo, "BOTTOMLEFT", 0, -10)
    emblemHeader:SetText("|cffffd100Shop Emblem / Icon|r")

    container.emblemButtons = {}
    for i, emb in ipairs(ns.EMBLEMS) do
        local btn = CreateFrame("Button", nil, right, "BackdropTemplate")
        btn:SetSize(34, 34)
        btn:SetPoint("TOPLEFT", emblemHeader, "BOTTOMLEFT", (i - 1) * 40, -6)
        btn:SetBackdrop(ns.Theme.INSET_BACKDROP)
        btn:SetBackdropColor(0.05, 0.04, 0.03, 0.95)

        local tex = btn:CreateTexture(nil, "ARTWORK")
        tex:SetPoint("TOPLEFT", 4, -4)
        tex:SetPoint("BOTTOMRIGHT", -4, 4)
        tex:SetTexture(emb.texture)

        btn:SetScript("OnClick", function()
            ns.charDb.emblem = emb.texture
            MyStoreTab:Refresh()
            if ns.Sync then ns.Sync:BroadcastMySummary(false) end
        end)
        btn:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(emb.label, 1, 0.82, 0)
            GameTooltip:Show()
        end)
        btn:SetScript("OnLeave", function() GameTooltip:Hide() end)

        container.emblemButtons[emb.texture] = btn
    end

    -- Banner Pattern Selector
    local patHeader = right:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    patHeader:SetPoint("TOPLEFT", emblemHeader, "BOTTOMLEFT", 0, -52)
    patHeader:SetText("|cffffd100Banner Pattern|r")

    local patBtn = CreateFrame("Button", nil, right, "UIPanelButtonTemplate")
    patBtn:SetSize(180, 22)
    patBtn:SetPoint("LEFT", patHeader, "RIGHT", 12, 0)
    patBtn:SetScript("OnClick", function()
        local cur = ns.charDb.pattern or "none"
        local idx = 1
        for i, p in ipairs(ns.BANNER_PATTERNS) do
            if p.id == cur then idx = i break end
        end
        local nextPat = ns.BANNER_PATTERNS[(idx % #ns.BANNER_PATTERNS) + 1]
        ns.charDb.pattern = nextPat.id
        MyStoreTab:Refresh()
        if ns.Sync then ns.Sync:BroadcastMySummary(false) end
    end)
    container.patBtn = patBtn

    -- Manual Trade Ad & Broadcast Buttons
    local adBtn = CreateFrame("Button", nil, right, "UIPanelButtonTemplate")
    adBtn:SetSize(170, 26)
    adBtn:SetPoint("BOTTOMLEFT", right, "BOTTOMLEFT", 12, 12)
    adBtn:SetText("Post Ad to Trade Chat")
    adBtn:SetScript("OnClick", function()
        ns.Theme.PostTradeAd()
    end)

    local syncBtn = CreateFrame("Button", nil, right, "UIPanelButtonTemplate")
    syncBtn:SetSize(136, 26)
    syncBtn:SetPoint("BOTTOMRIGHT", right, "BOTTOMRIGHT", -12, 12)
    syncBtn:SetText("Broadcast Now")
    syncBtn:SetScript("OnClick", function()
        if ns.Sync then
            ns.Sync:BroadcastMySummary(true)
            ns.Print("Broadcasted your storefront to guild/group/nearby.")
        end
    end)

    return container
end

function MyStoreTab:RefreshPreview()
    if not container or not ns.charDb then return end
    local db = ns.charDb
    local preset = ns.Theme.GetPreset(db.presetId)
    local r, g, b, a = ns.Theme.GetStatusBorderColor(db.status, db.presetId)

    container.previewCard:SetBackdropBorderColor(r, g, b, a)
    container.prevBg:SetGradient("HORIZONTAL",
        CreateColor(preset.bannerTop[1], preset.bannerTop[2], preset.bannerTop[3], 0.9),
        CreateColor(preset.bannerBot[1], preset.bannerBot[2], preset.bannerBot[3], 0.9)
    )
    container.prevIcon:SetTexture(db.emblem or preset.emblem)
    container.prevTitle:SetText(db.shopName or "My Bazaar")
    local zone = (db.zone and db.zone ~= "" and db.zone) or GetRealZoneText() or "Azeroth"
    container.prevMeta:SetText(ns.Theme.GetStatusBadgeText(db.status) .. "   |cffd4bc8b" .. zone .. "|r")
    container.prevTag:SetText(db.tagline ~= "" and db.tagline or "Add a tagline on the left...")
end

function MyStoreTab:Refresh()
    if not container or not ns.charDb then return end
    local db = ns.charDb
    if container.shopBox:GetText() ~= (db.shopName or "") then
        container.shopBox:SetText(db.shopName or "")
    end
    if container.zoneBox:GetText() ~= (db.zone or "") then
        container.zoneBox:SetText(db.zone or "")
    end
    if container.tagBox:GetText() ~= (db.tagline or "") then
        container.tagBox:SetText(db.tagline or "")
    end

    self:RefreshPreview()

    if container.emblemButtons then
        for texPath, btn in pairs(container.emblemButtons) do
            if texPath == db.emblem then
                btn:SetBackdropBorderColor(1, 0.82, 0, 1)
            else
                btn:SetBackdropBorderColor(0.35, 0.25, 0.12, 0.8)
            end
        end
    end

    if container.patBtn then
        local patLabel = "Clean / Solid"
        for _, p in ipairs(ns.BANNER_PATTERNS) do
            if p.id == db.pattern then patLabel = p.label break end
        end
        container.patBtn:SetText(patLabel .. "  >")
    end

    for _, row in ipairs(serviceRows) do
        row:Hide()
    end

    for i, srv in ipairs(db.services or {}) do
        local row = serviceRows[i]
        if not row then
            row = CreateFrame("Frame", nil, container.scrollChild, "BackdropTemplate")
            row:SetSize(430, 34)
            row:SetBackdrop(ns.Theme.INSET_BACKDROP)
            row:SetBackdropColor(0.08, 0.06, 0.05, 0.95)

            row.chk = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
            row.chk:SetSize(22, 22)
            row.chk:SetPoint("LEFT", 4, 0)

            row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            row.label:SetPoint("LEFT", row.chk, "RIGHT", 4, 0)
            row.label:SetPoint("RIGHT", row, "RIGHT", -90, 0)
            row.label:SetJustifyH("LEFT")
            row.label:SetWordWrap(false)

            row.del = CreateFrame("Button", nil, row, "UIPanelCloseButton")
            row.del:SetSize(22, 22)
            row.del:SetPoint("RIGHT", -4, 0)
            row.del:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_TOP")
                GameTooltip:AddLine("Remove Service", 1, 0.3, 0.3)
                GameTooltip:Show()
            end)
            row.del:SetScript("OnLeave", function() GameTooltip:Hide() end)

            row.price = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            row.price:SetPoint("RIGHT", row.del, "LEFT", -8, 0)

            serviceRows[i] = row
        end

        row:SetPoint("TOPLEFT", 2, -((i - 1) * 38))
        row.chk:SetChecked(srv.active ~= false)
        row.chk:SetScript("OnClick", function(self)
            srv.active = self:GetChecked()
            if ns.Sync then ns.Sync:BroadcastMySummary(false) end
        end)
        row.label:SetText(string.format("[%s] %s", srv.category or "Service", srv.name))
        row.price:SetText(ns.Theme.FormatPrice(srv.price))
        row.del:SetScript("OnClick", function()
            table.remove(db.services, i)
            MyStoreTab:Refresh()
            if ns.Sync then ns.Sync:BroadcastMySummary(false) end
        end)
        row:Show()
    end
    container.scrollChild:SetHeight(math.max(160, #(db.services or {}) * 38))
end
