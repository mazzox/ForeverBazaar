local _, ns = ...

local MainFrame = {}
ns.MainFrame = MainFrame

local frame
local cardPool = {}
local listPool = {}
local categoryButtons = {}

local filterState = {
    tab = "browser",      -- "browser" | "mystore"
    category = "All",     -- "All" | "Portals" | "Summons" | "Lockpicking" | "Enchants" | "Favorites"
    zone = "",
    search = "",
    openOnly = false,
}

local SORT_OPTIONS = {
    { id = "online", label = "Sort: Online First" },
    { id = "zone",   label = "Sort: My Zone First" },
    { id = "price",  label = "Sort: Lowest Price" },
}

local function GetStatusRank(status)
    if status == "Open" then return 0 end
    if status == "Busy" then return 1 end
    return 2
end

local function ParseGoldValue(priceStr)
    if not priceStr then return 9999 end
    local lower = priceStr:lower()
    if lower:find("tip") or lower:find("free") then return 0 end
    local g = tonumber(priceStr:match("(%d+)g")) or 0
    local s = tonumber(priceStr:match("(%d+)s")) or 0
    return g + (s / 100)
end

local function StoreMatchesCategory(store, cat)
    if cat == "All" then return true end
    if cat == "Favorites" then return ns.StoreManager:IsFavorite(store.owner) end
    for _, c in ipairs(store.categories or {}) do
        if c == cat then return true end
    end
    for _, srv in ipairs(store.services or {}) do
        if srv.active ~= false and srv.category == cat then return true end
    end
    return false
end

local function GetFilteredStores()
    local raw = ns.StoreManager:GetAllStores()
    local out = {}
    local q = (filterState.search or ""):lower():trim()
    local zFilter = (filterState.zone or ""):lower():trim()

    for _, store in ipairs(raw) do
        local ok = true
        if filterState.openOnly and store.status ~= "Open" then ok = false end
        if ok and not StoreMatchesCategory(store, filterState.category) then ok = false end
        if ok and zFilter ~= "" and not (store.zone or ""):lower():find(zFilter, 1, true) then ok = false end
        if ok and q ~= "" then
            local hit = (store.shopName or ""):lower():find(q, 1, true)
                or (store.owner or ""):lower():find(q, 1, true)
                or (store.tagline or ""):lower():find(q, 1, true)
            if not hit then
                for _, srv in ipairs(store.services or {}) do
                    if (srv.name or ""):lower():find(q, 1, true) then
                        hit = true
                        break
                    end
                end
            end
            if not hit then ok = false end
        end
        if ok then table.insert(out, store) end
    end

    local sortBy = (ns.db and ns.db.sortBy) or "online"
    local myZone = ((ns.charDb and ns.charDb.zone ~= "" and ns.charDb.zone) or GetRealZoneText() or ""):lower()

    table.sort(out, function(a, b)
        if sortBy == "zone" then
            local am = (a.zone or ""):lower() == myZone and 0 or 1
            local bm = (b.zone or ""):lower() == myZone and 0 or 1
            if am ~= bm then return am < bm end
        elseif sortBy == "price" then
            local amin, bmin = 9999, 9999
            for _, s in ipairs(a.services or {}) do amin = math.min(amin, ParseGoldValue(s.price)) end
            for _, s in ipairs(b.services or {}) do bmin = math.min(bmin, ParseGoldValue(s.price)) end
            if amin ~= bmin then return amin < bmin end
        end
        local ar, br = GetStatusRank(a.status), GetStatusRank(b.status)
        if ar ~= br then return ar < br end
        return (a.owner or "") < (b.owner or "")
    end)

    return out
end

function ns.CycleMyStatus()
    if not ns.charDb then return end
    local order = { "Open", "Busy", "Offline" }
    local cur = ns.charDb.status or "Offline"
    local idx = 1
    for i, v in ipairs(order) do
        if v == cur then idx = i break end
    end
    ns.charDb.status = order[(idx % #order) + 1]
    if ns.Sync then
        ns.Sync:BroadcastMySummary(true)
    end
    if ns.MinimapBtn and ns.MinimapBtn.Refresh then
        ns.MinimapBtn:Refresh()
    end
    if frame and frame:IsShown() then
        MainFrame:Refresh()
    end
end

local function AcquireCard(i)
    if cardPool[i] then return cardPool[i] end
    local card = CreateFrame("Frame", nil, frame.scrollChild, "BackdropTemplate")
    card:SetSize(296, 166)
    card:SetBackdrop(ns.Theme.CARD_BACKDROP)
    card:SetBackdropColor(0.08, 0.06, 0.05, 0.96)

    local banner = CreateFrame("Frame", nil, card)
    banner:SetPoint("TOPLEFT", 4, -4)
    banner:SetPoint("TOPRIGHT", -4, -4)
    banner:SetHeight(64)
    card.bannerBg = banner:CreateTexture(nil, "BACKGROUND")
    card.bannerBg:SetAllPoints()
    card.bannerBg:SetTexture("Interface\\Buttons\\WHITE8X8")

    card.icon = banner:CreateTexture(nil, "ARTWORK")
    card.icon:SetSize(34, 34)
    card.icon:SetPoint("TOPLEFT", 8, -8)

    card.favBtn = CreateFrame("Button", nil, banner, "UIPanelButtonTemplate")
    card.favBtn:SetSize(24, 22)
    card.favBtn:SetPoint("TOPRIGHT", -6, -6)
    card.favIcon = card.favBtn:CreateTexture(nil, "OVERLAY")
    card.favIcon:SetSize(14, 14)
    card.favIcon:SetPoint("CENTER")
    card.favIcon:SetTexture(ns.Theme.STAR_ICON)

    card.title = banner:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    card.title:SetPoint("TOPLEFT", card.icon, "TOPRIGHT", 8, -1)
    card.title:SetPoint("RIGHT", card.favBtn, "LEFT", -4, 0)
    card.title:SetJustifyH("LEFT")
    card.title:SetWordWrap(false)

    card.ownerLine = banner:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    card.ownerLine:SetPoint("TOPLEFT", card.title, "BOTTOMLEFT", 0, -3)
    card.ownerLine:SetPoint("RIGHT", banner, "RIGHT", -8, 0)
    card.ownerLine:SetJustifyH("LEFT")
    card.ownerLine:SetWordWrap(false)

    card.zoneLine = banner:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    card.zoneLine:SetPoint("BOTTOMLEFT", 8, 5)
    card.zoneLine:SetPoint("RIGHT", banner, "RIGHT", -8, 0)
    card.zoneLine:SetJustifyH("LEFT")
    card.zoneLine:SetWordWrap(false)

    card.tagline = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    card.tagline:SetPoint("TOPLEFT", banner, "BOTTOMLEFT", 8, -8)
    card.tagline:SetPoint("RIGHT", card, "RIGHT", -10, 0)
    card.tagline:SetJustifyH("LEFT")
    card.tagline:SetWordWrap(false)

    card.srvLine = card:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    card.srvLine:SetPoint("TOPLEFT", card.tagline, "BOTTOMLEFT", 0, -6)
    card.srvLine:SetPoint("RIGHT", card, "RIGHT", -10, 0)
    card.srvLine:SetJustifyH("LEFT")
    card.srvLine:SetWordWrap(false)

    card.openBtn = CreateFrame("Button", nil, card, "UIPanelButtonTemplate")
    card.openBtn:SetSize(112, 22)
    card.openBtn:SetPoint("BOTTOMLEFT", 10, 8)
    card.openBtn:SetText("Open Store")

    card.whisperBtn = CreateFrame("Button", nil, card, "UIPanelButtonTemplate")
    card.whisperBtn:SetSize(78, 22)
    card.whisperBtn:SetPoint("LEFT", card.openBtn, "RIGHT", 6, 0)
    card.whisperBtn:SetText("Whisper")

    card.inviteBtn = CreateFrame("Button", nil, card, "UIPanelButtonTemplate")
    card.inviteBtn:SetSize(74, 22)
    card.inviteBtn:SetPoint("LEFT", card.whisperBtn, "RIGHT", 6, 0)
    card.inviteBtn:SetText("Invite")

    cardPool[i] = card
    return card
end

local function AcquireListRow(i)
    if listPool[i] then return listPool[i] end
    local row = CreateFrame("Frame", nil, frame.scrollChild, "BackdropTemplate")
    row:SetSize(598, 36)
    row:SetBackdrop(ns.Theme.INSET_BACKDROP)
    row:SetBackdropColor(0.08, 0.06, 0.05, 0.94)

    row.emblemFrame = CreateFrame("Frame", nil, row, "BackdropTemplate")
    row.emblemFrame:SetSize(24, 24)
    row.emblemFrame:SetPoint("LEFT", 6, 0)
    row.emblemFrame:SetBackdrop(ns.Theme.INSET_BACKDROP)
    row.emblemFrame:SetBackdropColor(0.04, 0.03, 0.03, 0.95)
    row.emblemIcon = row.emblemFrame:CreateTexture(nil, "ARTWORK")
    row.emblemIcon:SetPoint("TOPLEFT", 3, -3)
    row.emblemIcon:SetPoint("BOTTOMRIGHT", -3, 3)

    row.title = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    row.title:SetPoint("LEFT", row.emblemFrame, "RIGHT", 8, 0)
    row.title:SetWidth(196)
    row.title:SetJustifyH("LEFT")
    row.title:SetWordWrap(false)

    row.meta = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.meta:SetPoint("LEFT", row.title, "RIGHT", 8, 0)
    row.meta:SetWidth(152)
    row.meta:SetJustifyH("LEFT")
    row.meta:SetWordWrap(false)

    row.inviteBtn = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
    row.inviteBtn:SetSize(56, 20)
    row.inviteBtn:SetPoint("RIGHT", -6, 0)
    row.inviteBtn:SetText("Invite")

    row.whisperBtn = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
    row.whisperBtn:SetSize(62, 20)
    row.whisperBtn:SetPoint("RIGHT", row.inviteBtn, "LEFT", -4, 0)
    row.whisperBtn:SetText("Whisper")

    row.openBtn = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
    row.openBtn:SetSize(56, 20)
    row.openBtn:SetPoint("RIGHT", row.whisperBtn, "LEFT", -4, 0)
    row.openBtn:SetText("Open")

    listPool[i] = row
    return row
end

local function BuildFrame()
    frame = CreateFrame("Frame", "ForeverBazaarMainFrame", UIParent, "BackdropTemplate")
    frame:SetSize(890, 560)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("HIGH")
    frame:SetBackdrop(ns.Theme.DARK_WOOD_BACKDROP)
    frame:SetBackdropColor(0.08, 0.06, 0.05, 0.97)
    ns.Theme.ApplySolidBackground(frame, 0.07, 0.05, 0.04, 0.97)
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:Hide()

    table.insert(UISpecialFrames, "ForeverBazaarMainFrame")

    -- Header
    local headerIcon = frame:CreateTexture(nil, "ARTWORK")
    headerIcon:SetSize(22, 22)
    headerIcon:SetPoint("TOPLEFT", 16, -13)
    headerIcon:SetTexture("Interface\\Icons\\INV_Misc_Coin_02")

    local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("LEFT", headerIcon, "RIGHT", 8, 0)
    title:SetText("|cffffd100ForeverBazaar|r  |cffbfa77av" .. ns.VERSION .. "|r")

    local closeBtn = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    closeBtn:SetPoint("TOPRIGHT", -6, -6)
    closeBtn:SetScript("OnClick", function() frame:Hide() end)

    local function CreateFolderTab(parent, width, labelText, onClick)
        local tab = CreateFrame("Button", nil, parent, "BackdropTemplate")
        tab:SetSize(width, 26)
        tab:SetBackdrop(ns.Theme.INSET_BACKDROP)

        tab.text = tab:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        tab.text:SetPoint("CENTER", 0, 0)
        tab.text:SetText(labelText)

        local hl = tab:CreateTexture(nil, "HIGHLIGHT")
        hl:SetPoint("TOPLEFT", 3, -3)
        hl:SetPoint("BOTTOMRIGHT", -3, 3)
        hl:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
        hl:SetBlendMode("ADD")
        hl:SetAlpha(0.35)

        tab.activeBar = tab:CreateTexture(nil, "OVERLAY")
        tab.activeBar:SetHeight(2)
        tab.activeBar:SetPoint("TOPLEFT", 4, -3)
        tab.activeBar:SetPoint("TOPRIGHT", -4, -3)
        tab.activeBar:SetColorTexture(1, 0.82, 0, 0.95)
        tab.activeBar:Hide()

        function tab:SetActive(isActive)
            if isActive then
                self:SetBackdropColor(0.15, 0.11, 0.06, 0.98)
                self:SetBackdropBorderColor(0.95, 0.78, 0.25, 1.0)
                self.text:SetText("|cffffd100" .. labelText .. "|r")
                self.activeBar:Show()
            else
                self:SetBackdropColor(0.06, 0.05, 0.04, 0.92)
                self:SetBackdropBorderColor(0.35, 0.27, 0.14, 0.75)
                self.text:SetText("|cffbfa77a" .. labelText .. "|r")
                self.activeBar:Hide()
            end
        end

        tab:SetScript("OnClick", onClick)
        return tab
    end

    -- Bottom Folder Tabs (Auction House style)
    local browseTabBtn = CreateFolderTab(frame, 134, "Browse Bazaar", function()
        filterState.tab = "browser"
        MainFrame:Refresh()
    end)
    browseTabBtn:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 18, 4)
    browseTabBtn:SetFrameLevel(frame:GetFrameLevel() + 2)
    frame.browseTabBtn = browseTabBtn

    local myTabBtn = CreateFolderTab(frame, 168, "My Storefront & Theme", function()
        filterState.tab = "mystore"
        MainFrame:Refresh()
    end)
    myTabBtn:SetPoint("LEFT", browseTabBtn, "RIGHT", 4, 0)
    myTabBtn:SetFrameLevel(frame:GetFrameLevel() + 2)
    frame.myTabBtn = myTabBtn

    -- Clean Top-Right Header Controls: Options + My Shop Status Dropdown
    local statusOptions = {
        { value = "Open",    label = ns.Theme.GetStatusBadgeText("Open") },
        { value = "Busy",    label = ns.Theme.GetStatusBadgeText("Busy") },
        { value = "Offline", label = ns.Theme.GetStatusBadgeText("Offline") },
    }
    local statusDropdown = ns.Theme.CreateDropdown(frame, 118, statusOptions, (ns.charDb and ns.charDb.status) or "Offline", function(val)
        if not ns.charDb then return end
        ns.charDb.status = val
        if ns.Sync then ns.Sync:BroadcastMySummary(true) end
        if ns.MinimapBtn and ns.MinimapBtn.Refresh then ns.MinimapBtn:Refresh() end
        MainFrame:Refresh()
    end)
    statusDropdown:SetPoint("RIGHT", closeBtn, "LEFT", -8, 0)
    ns.Theme.AttachTooltip(statusDropdown, "My Shop Status", "Open = visible to others, Busy = away/slow reply, Offline = hidden.")
    frame.statusDropdown = statusDropdown

    local statusLbl = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    statusLbl:SetPoint("RIGHT", statusDropdown, "LEFT", -6, 0)
    statusLbl:SetText("My Shop:")

    local optionsBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    optionsBtn:SetSize(72, 22)
    optionsBtn:SetPoint("RIGHT", statusLbl, "LEFT", -12, 0)
    optionsBtn:SetText("Options")
    optionsBtn:SetScript("OnClick", function()
        if ns.SettingsModal and ns.SettingsModal.Toggle then
            ns.SettingsModal:Toggle()
        end
    end)
    ns.Theme.AttachTooltip(optionsBtn, "Options & Quick Guide", "Configure minimap button, message templates, sync settings, and view slash commands.")

    -- Browser Container
    local browser = CreateFrame("Frame", nil, frame)
    browser:SetPoint("TOPLEFT", 14, -48)
    browser:SetPoint("BOTTOMRIGHT", -14, 14)
    frame.browser = browser

    -- Left Sidebar (Auction House Style)
    local sidebar = CreateFrame("Frame", nil, browser, "BackdropTemplate")
    sidebar:SetPoint("TOPLEFT", 0, 0)
    sidebar:SetPoint("BOTTOMLEFT", 0, 0)
    sidebar:SetWidth(210)
    sidebar:SetBackdrop(ns.Theme.INSET_BACKDROP)
    sidebar:SetBackdropColor(0.05, 0.04, 0.03, 0.94)
    sidebar:SetBackdropBorderColor(0.42, 0.31, 0.14, 0.9)

    local searchLbl = sidebar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    searchLbl:SetPoint("TOPLEFT", 12, -12)
    searchLbl:SetText("|cffffd100SEARCH BAZAAR|r")

    local searchBox = CreateFrame("EditBox", nil, sidebar, "InputBoxTemplate")
    searchBox:SetSize(180, 22)
    searchBox:SetPoint("TOPLEFT", searchLbl, "BOTTOMLEFT", 4, -4)
    searchBox:SetAutoFocus(false)
    local searchHint = searchBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    searchHint:SetPoint("LEFT", 4, 0)
    searchHint:SetText("Service or player...")
    searchBox:SetScript("OnTextChanged", function(self)
        local txt = self:GetText()
        searchHint:SetShown(txt == "")
        filterState.search = txt
        MainFrame:RefreshResults()
    end)
    frame.searchBox = searchBox

    local catLbl = sidebar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    catLbl:SetPoint("TOPLEFT", searchBox, "BOTTOMLEFT", -4, -14)
    catLbl:SetText("|cffffd100CATEGORIES|r")

    local cats = { "All", "Portals", "Summons", "Lockpicking", "Enchants", "Favorites" }
    for i, cat in ipairs(cats) do
        local rowBtn = CreateFrame("Button", nil, sidebar)
        rowBtn:SetSize(186, 23)
        rowBtn:SetPoint("TOPLEFT", catLbl, "BOTTOMLEFT", 0, -(6 + (i - 1) * 25))

        local bg = rowBtn:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(0.10, 0.08, 0.06, 0.45)

        local hl = rowBtn:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
        hl:SetBlendMode("ADD")
        hl:SetAlpha(0.35)

        rowBtn.selectedBg = rowBtn:CreateTexture(nil, "ARTWORK")
        rowBtn.selectedBg:SetAllPoints()
        rowBtn.selectedBg:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
        rowBtn.selectedBg:SetBlendMode("ADD")
        rowBtn.selectedBg:SetAlpha(0.75)
        rowBtn.selectedBg:Hide()

        rowBtn.accentBar = rowBtn:CreateTexture(nil, "OVERLAY")
        rowBtn.accentBar:SetWidth(3)
        rowBtn.accentBar:SetPoint("TOPLEFT", 0, -1)
        rowBtn.accentBar:SetPoint("BOTTOMLEFT", 0, 1)
        rowBtn.accentBar:SetColorTexture(1, 0.82, 0, 0.95)
        rowBtn.accentBar:Hide()

        rowBtn.label = rowBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        rowBtn.label:SetPoint("LEFT", 10, 0)
        rowBtn.label:SetJustifyH("LEFT")

        rowBtn.count = rowBtn:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        rowBtn.count:SetPoint("RIGHT", -8, 0)
        rowBtn.count:SetJustifyH("RIGHT")

        rowBtn.rawLabel = (cat == "Favorites") and (ns.Theme.STAR_INLINE .. " Favorites") or cat
        rowBtn:SetScript("OnClick", function()
            filterState.category = cat
            MainFrame:RefreshResults()
        end)
        categoryButtons[cat] = rowBtn
    end

    local zoneLbl = sidebar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    zoneLbl:SetPoint("TOPLEFT", catLbl, "BOTTOMLEFT", 0, -(16 + #cats * 25))
    zoneLbl:SetText("|cffffd100ZONE FILTER|r")

    local zoneBox = CreateFrame("EditBox", nil, sidebar, "InputBoxTemplate")
    zoneBox:SetSize(180, 22)
    zoneBox:SetPoint("TOPLEFT", zoneLbl, "BOTTOMLEFT", 4, -4)
    zoneBox:SetAutoFocus(false)
    local zoneHint = zoneBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    zoneHint:SetPoint("LEFT", 4, 0)
    zoneHint:SetText("e.g. Stormwind...")
    zoneBox:SetScript("OnTextChanged", function(self)
        local txt = self:GetText()
        zoneHint:SetShown(txt == "")
        filterState.zone = txt
        MainFrame:RefreshResults()
    end)
    frame.zoneBox = zoneBox

    local openChk = CreateFrame("CheckButton", nil, sidebar, "UICheckButtonTemplate")
    openChk:SetSize(22, 22)
    openChk:SetPoint("TOPLEFT", zoneBox, "BOTTOMLEFT", -6, -8)
    if ns.db and ns.db.defaultOpenOnly then
        filterState.openOnly = true
        openChk:SetChecked(true)
    end
    openChk:SetScript("OnClick", function(self)
        filterState.openOnly = self:GetChecked()
        MainFrame:RefreshResults()
    end)
    frame.openChk = openChk

    local openLbl = sidebar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    openLbl:SetPoint("LEFT", openChk, "RIGHT", 4, 0)
    openLbl:SetText("Open Shops Only")

    -- Pinned My Storefront Mini-Widget
    local myBox = CreateFrame("Frame", nil, sidebar, "BackdropTemplate")
    myBox:SetPoint("BOTTOMLEFT", 8, 8)
    myBox:SetPoint("BOTTOMRIGHT", -8, 8)
    myBox:SetHeight(76)
    myBox:SetBackdrop(ns.Theme.INSET_BACKDROP)
    myBox:SetBackdropColor(0.08, 0.06, 0.04, 0.96)
    myBox:SetBackdropBorderColor(0.55, 0.42, 0.18, 0.9)

    frame.myBoxTitle = myBox:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    frame.myBoxTitle:SetPoint("TOPLEFT", 8, -8)
    frame.myBoxTitle:SetPoint("RIGHT", -8, 0)
    frame.myBoxTitle:SetJustifyH("LEFT")
    frame.myBoxTitle:SetWordWrap(false)

    frame.myBoxMeta = myBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    frame.myBoxMeta:SetPoint("TOPLEFT", frame.myBoxTitle, "BOTTOMLEFT", 0, -4)

    local editShopBtn = CreateFrame("Button", nil, myBox, "UIPanelButtonTemplate")
    editShopBtn:SetSize(102, 20)
    editShopBtn:SetPoint("BOTTOMLEFT", 8, 8)
    editShopBtn:SetText("Edit & Theme")
    editShopBtn:SetScript("OnClick", function()
        filterState.tab = "mystore"
        MainFrame:Refresh()
    end)

    local adBtn = CreateFrame("Button", nil, myBox, "UIPanelButtonTemplate")
    adBtn:SetSize(68, 20)
    adBtn:SetPoint("BOTTOMRIGHT", -8, 8)
    adBtn:SetText("Post Ad")
    adBtn:SetScript("OnClick", function()
        ns.Theme.PostTradeAd()
    end)
    ns.Theme.AttachTooltip(adBtn, "Post Chat Ad", "Posts a visible ad message for your storefront to your selected chat channel.")

    -- Right Toolbar (Count + Sort + View Toggle)
    local toolbar = CreateFrame("Frame", nil, browser, "BackdropTemplate")
    toolbar:SetPoint("TOPLEFT", sidebar, "TOPRIGHT", 10, 0)
    toolbar:SetPoint("TOPRIGHT", 0, 0)
    toolbar:SetHeight(34)
    toolbar:SetBackdrop(ns.Theme.INSET_BACKDROP)
    toolbar:SetBackdropColor(0.05, 0.04, 0.03, 0.94)
    toolbar:SetBackdropBorderColor(0.42, 0.31, 0.14, 0.9)

    frame.countText = toolbar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.countText:SetPoint("LEFT", 10, 0)

    local viewBtn = CreateFrame("Button", nil, toolbar, "UIPanelButtonTemplate")
    viewBtn:SetSize(136, 22)
    viewBtn:SetPoint("RIGHT", -8, 0)
    viewBtn:SetScript("OnClick", function()
        ns.db.viewMode = (ns.db.viewMode == "grid") and "list" or "grid"
        MainFrame:RefreshResults()
    end)
    frame.viewBtn = viewBtn

    local sortOptions = {}
    for _, opt in ipairs(SORT_OPTIONS) do
        table.insert(sortOptions, { value = opt.id, label = opt.label })
    end
    local sortDropdown = ns.Theme.CreateDropdown(toolbar, 152, sortOptions, "online", function(val)
        if ns.db then
            ns.db.sortBy = val
            MainFrame:RefreshResults()
        end
    end)
    sortDropdown:SetPoint("RIGHT", viewBtn, "LEFT", -6, 0)
    frame.sortDropdown = sortDropdown

    local syncBtn = CreateFrame("Button", nil, toolbar, "UIPanelButtonTemplate")
    syncBtn:SetSize(74, 22)
    syncBtn:SetPoint("RIGHT", sortDropdown, "LEFT", -6, 0)
    syncBtn:SetText("Sync Now")
    syncBtn:SetScript("OnClick", function()
        if ns.Sync then
            ns.Sync:RequestMeshSync()
            ns.Sync:BroadcastMySummary(true)
            ns.Print("Scanning for active storefronts...")
        end
    end)
    ns.Theme.AttachTooltip(syncBtn, "Sync Storefronts", "Silently scans the ForeverBazaar channel, guild, and group for active shops.")

    -- Results ScrollFrame
    local resultsBox = CreateFrame("Frame", nil, browser, "BackdropTemplate")
    resultsBox:SetPoint("TOPLEFT", toolbar, "BOTTOMLEFT", 0, -8)
    resultsBox:SetPoint("BOTTOMRIGHT", 0, 0)
    resultsBox:SetBackdrop(ns.Theme.INSET_BACKDROP)
    resultsBox:SetBackdropColor(0.04, 0.03, 0.03, 0.92)
    resultsBox:SetBackdropBorderColor(0.35, 0.25, 0.12, 0.9)

    local scroll = CreateFrame("ScrollFrame", "ForeverBazaarResultsScroll", resultsBox, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 8, -8)
    scroll:SetPoint("BOTTOMRIGHT", -28, 8)

    local scrollChild = CreateFrame("Frame", nil, scroll)
    scrollChild:SetSize(620, 400)
    scroll:SetScrollChild(scrollChild)
    frame.scrollChild = scrollChild

    frame.emptyText = resultsBox:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.emptyText:SetPoint("CENTER", 0, 20)
    frame.emptyText:SetWidth(420)
    frame.emptyText:SetJustifyH("CENTER")
    frame.emptyText:SetText("No storefronts match your current filters.")

    frame.resetBtn = CreateFrame("Button", nil, resultsBox, "UIPanelButtonTemplate")
    frame.resetBtn:SetSize(124, 24)
    frame.resetBtn:SetPoint("TOP", frame.emptyText, "BOTTOM", 0, -12)
    frame.resetBtn:SetText("Reset Filters")
    frame.resetBtn:SetScript("OnClick", function()
        filterState.category = "All"
        filterState.search = ""
        filterState.zone = ""
        filterState.openOnly = false
        frame.searchBox:SetText("")
        frame.zoneBox:SetText("")
        frame.openChk:SetChecked(false)
        MainFrame:RefreshResults()
    end)

    frame.emptySyncBtn = CreateFrame("Button", nil, resultsBox, "UIPanelButtonTemplate")
    frame.emptySyncBtn:SetSize(116, 24)
    frame.emptySyncBtn:SetPoint("TOPRIGHT", frame.emptyText, "BOTTOM", -6, -12)
    frame.emptySyncBtn:SetText("Sync Now")
    frame.emptySyncBtn:SetScript("OnClick", function()
        if ns.Sync then
            ns.Sync:RequestMeshSync()
            ns.Sync:BroadcastMySummary(true)
            ns.Print("Scanning for active storefronts...")
        end
    end)

    frame.emptyShopBtn = CreateFrame("Button", nil, resultsBox, "UIPanelButtonTemplate")
    frame.emptyShopBtn:SetSize(126, 24)
    frame.emptyShopBtn:SetPoint("TOPLEFT", frame.emptyText, "BOTTOM", 6, -12)
    frame.emptyShopBtn:SetText("Open My Shop")
    frame.emptyShopBtn:SetScript("OnClick", function()
        filterState.tab = "mystore"
        MainFrame:Refresh()
    end)

    -- My Store Container
    local myStoreContainer = CreateFrame("Frame", nil, frame)
    myStoreContainer:SetPoint("TOPLEFT", 14, -48)
    myStoreContainer:SetPoint("BOTTOMRIGHT", -14, 14)
    ns.MyStoreTab:Build(myStoreContainer)
    frame.myStoreContainer = myStoreContainer
end

function MainFrame:RefreshResults()
    if not frame then return end
    local stores = GetFilteredStores()
    local viewMode = (ns.db and ns.db.viewMode) or "grid"
    local sortBy = (ns.db and ns.db.sortBy) or "online"

    frame.countText:SetText(string.format("Showing |cffffd100%d|r %s", #stores, #stores == 1 and "storefront" or "storefronts"))
    frame.viewBtn:SetText(viewMode == "grid" and "View: 2-Col Cards" or "View: Compact List")
    if frame.sortDropdown then
        frame.sortDropdown:SetValue(sortBy)
    end

    local allStores = ns.StoreManager:GetAllStores()
    for cat, rowBtn in pairs(categoryButtons) do
        local isSelected = (cat == filterState.category)
        rowBtn.selectedBg:SetShown(isSelected)
        rowBtn.accentBar:SetShown(isSelected)
        if isSelected then
            rowBtn.label:SetText("|cffffd100" .. rowBtn.rawLabel .. "|r")
        else
            rowBtn.label:SetText("|cffd4c5a9" .. rowBtn.rawLabel .. "|r")
        end

        local cnt = 0
        for _, st in ipairs(allStores) do
            if StoreMatchesCategory(st, cat) then cnt = cnt + 1 end
        end
        rowBtn.count:SetText(cnt > 0 and ("|cffbfa77a" .. cnt .. "|r") or "|cff55504a0|r")
    end

    for _, c in ipairs(cardPool) do c:Hide() end
    for _, r in ipairs(listPool) do r:Hide() end

    if #stores == 0 then
        frame.emptyText:Show()
        if #allStores == 0 then
            frame.emptyText:SetText("No storefronts discovered yet.\nClick |cffffd100Sync Now|r to scan for nearby or realm shops, or set up your own!")
            frame.resetBtn:Hide()
            frame.emptySyncBtn:Show()
            frame.emptyShopBtn:Show()
        else
            frame.emptyText:SetText("No storefronts match your current filters.")
            frame.resetBtn:Show()
            frame.emptySyncBtn:Hide()
            frame.emptyShopBtn:Hide()
        end
        frame.scrollChild:SetHeight(100)
        return
    end

    frame.emptyText:Hide()
    frame.resetBtn:Hide()
    frame.emptySyncBtn:Hide()
    frame.emptyShopBtn:Hide()

    if viewMode == "grid" then
        for i, store in ipairs(stores) do
            local card = AcquireCard(i)
            local col = (i - 1) % 2
            local row = math.floor((i - 1) / 2)
            card:SetPoint("TOPLEFT", col * 306, -(row * 174))

            local preset = ns.Theme.GetPreset(store.presetId)
            local r, g, b, a = ns.Theme.GetStatusBorderColor(store.status, store.presetId)
            card:SetBackdropBorderColor(r, g, b, a)
            card.bannerBg:SetGradient("HORIZONTAL",
                CreateColor(preset.bannerTop[1], preset.bannerTop[2], preset.bannerTop[3], 0.9),
                CreateColor(preset.bannerBot[1], preset.bannerBot[2], preset.bannerBot[3], 0.9)
            )
            card.icon:SetTexture(store.emblem or preset.emblem)
            card.title:SetText(store.shopName or (store.owner .. "'s Bazaar"))
            card.ownerLine:SetText(store.owner .. "  " .. ns.Theme.GetStatusBadgeText(store.status))
            card.zoneLine:SetText((store.zone or "Azeroth") .. "  •  " .. ns.Theme.FormatFreshness(store.lastSeen, store.status))
            card.tagline:SetText(store.tagline ~= "" and store.tagline or "Click Open Store to view full services.")

            local firstSrv = store.services and store.services[1]
            if firstSrv then
                card.srvLine:SetText(firstSrv.name .. "  " .. ns.Theme.FormatPrice(firstSrv.price))
            else
                card.srvLine:SetText("|cff94a3b8Click Open Store to fetch live menu|r")
            end

            local isFav = ns.StoreManager:IsFavorite(store.owner)
            card.favIcon:SetDesaturated(not isFav)
            card.favIcon:SetAlpha(isFav and 1.0 or 0.45)
            card.favBtn:SetScript("OnClick", function()
                ns.StoreManager:ToggleFavorite(store.owner)
                MainFrame:RefreshResults()
            end)
            card.openBtn:SetScript("OnClick", function() ns.StoreModal:Open(store.owner) end)
            card.whisperBtn:SetScript("OnClick", function() ns.Theme.OpenServiceWhisper(store.owner) end)
            card.inviteBtn:SetScript("OnClick", function() ns.Theme.InvitePlayer(store.owner) end)
            card:Show()
        end
        local rows = math.ceil(#stores / 2)
        frame.scrollChild:SetHeight(math.max(200, rows * 174))
    else
        for i, store in ipairs(stores) do
            local row = AcquireListRow(i)
            row:SetPoint("TOPLEFT", 0, -((i - 1) * 40))
            local r, g, b, a = ns.Theme.GetStatusBorderColor(store.status, store.presetId)
            row:SetBackdropBorderColor(r, g, b, a)
            local preset = ns.Theme.GetPreset(store.presetId)
            row.emblemIcon:SetTexture(store.emblem or preset.emblem)
            row.emblemFrame:SetBackdropBorderColor(r, g, b, a)
            row.title:SetText(store.shopName or store.owner)
            row.meta:SetText((store.zone or "Azeroth") .. " • " .. ns.Theme.GetStatusBadgeText(store.status))
            row.openBtn:SetScript("OnClick", function() ns.StoreModal:Open(store.owner) end)
            row.whisperBtn:SetScript("OnClick", function() ns.Theme.OpenServiceWhisper(store.owner) end)
            row.inviteBtn:SetScript("OnClick", function() ns.Theme.InvitePlayer(store.owner) end)
            row:Show()
        end
        frame.scrollChild:SetHeight(math.max(200, #stores * 40))
    end
end

function MainFrame:Refresh()
    if not frame then return end
    ns.Theme.CloseDropdowns()
    if ns.charDb then
        local srvCount = #(ns.charDb.services or {})
        if frame.statusDropdown then
            frame.statusDropdown:SetValue(ns.charDb.status or "Offline")
        end
        frame.myBoxTitle:SetText(ns.charDb.shopName or "My Bazaar")
        frame.myBoxMeta:SetText(ns.Theme.GetStatusBadgeText(ns.charDb.status) .. " • " .. srvCount .. (srvCount == 1 and " service" or " services"))
    end

    if filterState.tab == "browser" then
        frame.browser:Show()
        frame.myStoreContainer:Hide()
        if frame.browseTabBtn then frame.browseTabBtn:SetActive(true) end
        if frame.myTabBtn then frame.myTabBtn:SetActive(false) end
        self:RefreshResults()
    else
        frame.browser:Hide()
        frame.myStoreContainer:Show()
        if frame.browseTabBtn then frame.browseTabBtn:SetActive(false) end
        if frame.myTabBtn then frame.myTabBtn:SetActive(true) end
        ns.MyStoreTab:Refresh()
    end
end

function MainFrame:Toggle()
    if not frame then BuildFrame() end
    if frame:IsShown() then
        frame:Hide()
    else
        frame:Show()
        self:Refresh()
    end
end
