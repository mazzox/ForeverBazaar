local _, ns = ...

local StoreModal = {}
ns.StoreModal = StoreModal

local modal
local rowPool = {}
local activeStoreOwner

local function EnsureModal()
    if modal then return modal end

    modal = CreateFrame("Frame", "ForeverBazaarStoreModal", UIParent, "BackdropTemplate")
    modal:SetSize(560, 440)
    modal:SetPoint("CENTER")
    modal:SetFrameStrata("DIALOG")
    modal:SetBackdrop(ns.Theme.DARK_WOOD_BACKDROP)
    modal:SetBackdropColor(0.07, 0.05, 0.04, 0.98)
    ns.Theme.ApplySolidBackground(modal, 0.07, 0.05, 0.04, 0.98)
    modal:EnableMouse(true)
    modal:SetMovable(true)
    modal:RegisterForDrag("LeftButton")
    modal:SetScript("OnDragStart", modal.StartMoving)
    modal:SetScript("OnDragStop", modal.StopMovingOrSizing)
    modal:Hide()

    table.insert(UISpecialFrames, "ForeverBazaarStoreModal")

    -- Top Banner
    local banner = CreateFrame("Frame", nil, modal, "BackdropTemplate")
    banner:SetPoint("TOPLEFT", 12, -12)
    banner:SetPoint("TOPRIGHT", -12, -12)
    banner:SetHeight(98)
    banner:SetBackdrop(ns.Theme.INSET_BACKDROP)
    banner:SetBackdropColor(0.06, 0.05, 0.04, 0.95)
    modal.banner = banner

    local bannerBg = banner:CreateTexture(nil, "BACKGROUND", nil, -6)
    bannerBg:SetPoint("TOPLEFT", 3, -3)
    bannerBg:SetPoint("BOTTOMRIGHT", -3, 3)
    bannerBg:SetTexture("Interface\\Buttons\\WHITE8X8")
    modal.bannerBg = bannerBg

    local bannerPattern = banner:CreateTexture(nil, "BORDER")
    bannerPattern:SetPoint("TOPLEFT", 3, -3)
    bannerPattern:SetPoint("BOTTOMRIGHT", -3, 3)
    modal.bannerPattern = bannerPattern

    local emblem = banner:CreateTexture(nil, "ARTWORK")
    emblem:SetSize(46, 46)
    emblem:SetPoint("TOPLEFT", 12, -14)
    modal.emblem = emblem

    -- Top-Right Utility Cluster (Save + Close)
    local closeBtn = CreateFrame("Button", nil, banner, "UIPanelCloseButton")
    closeBtn:SetPoint("TOPRIGHT", -2, -2)
    closeBtn:SetScript("OnClick", function() modal:Hide() end)

    local favBtn = CreateFrame("Button", nil, banner, "UIPanelButtonTemplate")
    favBtn:SetSize(72, 22)
    favBtn:SetPoint("RIGHT", closeBtn, "LEFT", -4, 0)
    favBtn:SetScript("OnClick", function()
        if activeStoreOwner then
            ns.StoreManager:ToggleFavorite(activeStoreOwner)
            StoreModal:Refresh()
            if ns.MainFrame and ns.MainFrame.Refresh then
                ns.MainFrame:Refresh()
            end
        end
    end)
    modal.favBtn = favBtn

    local shopTitle = banner:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    shopTitle:SetPoint("TOPLEFT", emblem, "TOPRIGHT", 12, 2)
    shopTitle:SetPoint("RIGHT", favBtn, "LEFT", -8, 0)
    shopTitle:SetJustifyH("LEFT")
    shopTitle:SetWordWrap(false)
    modal.shopTitle = shopTitle

    local tagline = banner:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    tagline:SetPoint("TOPLEFT", shopTitle, "BOTTOMLEFT", 0, -4)
    tagline:SetPoint("RIGHT", banner, "RIGHT", -14, 0)
    tagline:SetJustifyH("LEFT")
    tagline:SetWordWrap(false)
    modal.tagline = tagline

    local metaText = banner:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    metaText:SetPoint("BOTTOMLEFT", banner, "BOTTOMLEFT", 12, 10)
    metaText:SetPoint("RIGHT", banner, "RIGHT", -12, 0)
    metaText:SetJustifyH("LEFT")
    modal.metaText = metaText

    -- Section Label
    local ledgerLabel = modal:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    ledgerLabel:SetPoint("TOPLEFT", banner, "BOTTOMLEFT", 4, -10)
    ledgerLabel:SetText("|cffffd100AVAILABLE SERVICES & PRICE LEDGER|r")

    -- Scrollable Ledger
    local ledgerFrame = CreateFrame("Frame", nil, modal, "BackdropTemplate")
    ledgerFrame:SetPoint("TOPLEFT", ledgerLabel, "BOTTOMLEFT", -4, -6)
    ledgerFrame:SetPoint("BOTTOMRIGHT", modal, "BOTTOMRIGHT", -12, 54)
    ledgerFrame:SetBackdrop(ns.Theme.INSET_BACKDROP)
    ledgerFrame:SetBackdropColor(0.06, 0.05, 0.04, 0.95)
    ledgerFrame:SetBackdropBorderColor(0.45, 0.34, 0.16, 0.9)

    local scroll = CreateFrame("ScrollFrame", "ForeverBazaarModalScroll", ledgerFrame, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 6, -6)
    scroll:SetPoint("BOTTOMRIGHT", -28, 6)

    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(490, 200)
    scroll:SetScrollChild(content)
    modal.content = content

    -- Empty/Loading text
    local emptyText = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    emptyText:SetPoint("CENTER", ledgerFrame, "CENTER", -10, 0)
    emptyText:SetText("Fetching live services...")
    modal.emptyText = emptyText

    -- Footer Actions
    local inviteBtn = CreateFrame("Button", nil, modal, "UIPanelButtonTemplate")
    inviteBtn:SetSize(124, 26)
    inviteBtn:SetPoint("BOTTOMRIGHT", modal, "BOTTOMRIGHT", -14, 14)
    inviteBtn:SetText("Invite to Group")
    inviteBtn:SetScript("OnClick", function()
        if activeStoreOwner then
            ns.Theme.InvitePlayer(activeStoreOwner)
            modal:Hide()
        end
    end)
    modal.inviteBtn = inviteBtn

    local whisperBtn = CreateFrame("Button", nil, modal, "UIPanelButtonTemplate")
    whisperBtn:SetSize(124, 26)
    whisperBtn:SetPoint("RIGHT", inviteBtn, "LEFT", -8, 0)
    whisperBtn:SetText("Whisper")
    whisperBtn:SetScript("OnClick", function()
        if activeStoreOwner then
            ns.Theme.OpenServiceWhisper(activeStoreOwner)
            modal:Hide()
        end
    end)
    modal.whisperBtn = whisperBtn

    local tipText = modal:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    tipText:SetPoint("BOTTOMLEFT", modal, "BOTTOMLEFT", 16, 20)
    tipText:SetPoint("RIGHT", whisperBtn, "LEFT", -10, 0)
    tipText:SetJustifyH("LEFT")
    tipText:SetWordWrap(false)
    tipText:SetText("Whisper provider to confirm spot.")

    return modal
end

local function AcquireRow(index)
    if rowPool[index] then return rowPool[index] end
    local row = CreateFrame("Frame", nil, modal.content, "BackdropTemplate")
    row:SetSize(486, 48)
    row:SetBackdrop(ns.Theme.INSET_BACKDROP)
    row:SetBackdropColor(0.09, 0.07, 0.05, 0.95)
    row:SetBackdropBorderColor(0.28, 0.21, 0.10, 0.9)

    row.title = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    row.title:SetPoint("TOPLEFT", 10, -7)
    row.title:SetPoint("RIGHT", row, "RIGHT", -145, 0)
    row.title:SetJustifyH("LEFT")
    row.title:SetWordWrap(false)

    row.desc = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    row.desc:SetPoint("BOTTOMLEFT", 10, 7)
    row.desc:SetPoint("RIGHT", row, "RIGHT", -145, 0)
    row.desc:SetJustifyH("LEFT")
    row.desc:SetWordWrap(false)

    row.whisperBtn = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
    row.whisperBtn:SetSize(64, 22)
    row.whisperBtn:SetPoint("RIGHT", -8, 0)
    row.whisperBtn:SetText("Whisper")

    row.price = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.price:SetPoint("RIGHT", row.whisperBtn, "LEFT", -10, 0)
    row.price:SetJustifyH("RIGHT")

    rowPool[index] = row
    return row
end

function StoreModal:Refresh()
    if not modal or not modal:IsShown() or not activeStoreOwner then return end
    local store = ns.StoreManager.stores[activeStoreOwner]
    if not store and ns.Sync then
        local my = ns.Sync:GetMyStoreRecord()
        if my and my.owner == activeStoreOwner then
            store = my
        end
    end
    if not store then return end

    local preset = ns.Theme.GetPreset(store.presetId)
    local r, g, b, a = ns.Theme.GetStatusBorderColor(store.status, store.presetId)
    modal.banner:SetBackdropBorderColor(r, g, b, a)
    modal.bannerBg:SetGradient("HORIZONTAL",
        CreateColor(preset.bannerTop[1], preset.bannerTop[2], preset.bannerTop[3], 0.92),
        CreateColor(preset.bannerBot[1], preset.bannerBot[2], preset.bannerBot[3], 0.92)
    )
    ns.Theme.ApplyBannerPattern(modal.bannerPattern, store.pattern)
    modal.emblem:SetTexture(store.emblem or preset.emblem)
    modal.shopTitle:SetText(store.shopName or (store.owner .. "'s Bazaar"))
    modal.tagline:SetText(store.tagline or "")
    modal.metaText:SetText(string.format("%s   |cffd4bc8b%s|r   %s",
        store.owner,
        store.zone or "Azeroth",
        ns.Theme.GetStatusBadgeText(store.status)
    ))

    local isFav = ns.StoreManager:IsFavorite(store.owner)
    modal.favBtn:SetText(isFav and (ns.Theme.STAR_INLINE .. " |cffffd100Saved|r") or (ns.Theme.STAR_INLINE .. " Save"))
    modal.whisperBtn:SetText("Whisper " .. store.owner)

    for _, row in ipairs(rowPool) do
        row:Hide()
    end

    local services = store.services or {}
    if #services == 0 then
        modal.emptyText:SetText(store.hasFullDetails and "No active services listed." or "Requesting live menu from " .. store.owner .. "...")
        modal.emptyText:Show()
    else
        modal.emptyText:Hide()
        for i, srv in ipairs(services) do
            local row = AcquireRow(i)
            row:SetPoint("TOPLEFT", 2, -((i - 1) * 52))
            row.title:SetText(srv.name)
            row.desc:SetText((srv.mats and srv.mats ~= "" and (srv.mats .. " • ") or "") .. (srv.desc or ""))
            row.price:SetText(ns.Theme.FormatPrice(srv.price))
            row.whisperBtn:SetScript("OnClick", function()
                ns.Theme.OpenServiceWhisper(store.owner, srv.name, srv.price)
                modal:Hide()
            end)
            row:Show()
        end
        modal.content:SetHeight(math.max(200, #services * 52))
    end
end

function StoreModal:Open(owner)
    if not owner then return end
    EnsureModal()
    activeStoreOwner = owner
    modal:Show()
    self:Refresh()

    if ns.Sync and owner ~= UnitName("player") then
        ns.Sync:RequestFullStore(owner)
    end
end

ns.OnStoreUpdated = function(owner)
    if modal and modal:IsShown() and activeStoreOwner == owner then
        StoreModal:Refresh()
    end
    if ns.MainFrame and ns.MainFrame.Refresh then
        ns.MainFrame:Refresh()
    end
end
