local _, ns = ...

local SettingsModal = {}
ns.SettingsModal = SettingsModal

local modal

local function CreateCheckbox(parent, labelText, anchor, x, y, onClick)
    local chk = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    chk:SetSize(22, 22)
    chk:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", x, y)
    local lbl = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lbl:SetPoint("LEFT", chk, "RIGHT", 4, 0)
    lbl:SetText(labelText)
    chk:SetScript("OnClick", function(self)
        if onClick then onClick(self:GetChecked()) end
    end)
    return chk
end

local function EnsureModal()
    if modal then return modal end

    modal = CreateFrame("Frame", "ForeverBazaarSettingsModal", UIParent, "BackdropTemplate")
    modal:SetSize(510, 560)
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

    table.insert(UISpecialFrames, "ForeverBazaarSettingsModal")

    local title = modal:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -14)
    title:SetText("|cffffd100ForeverBazaar|r  |cffbfa77aOptions & Guide|r")

    local closeBtn = CreateFrame("Button", nil, modal, "UIPanelCloseButton")
    closeBtn:SetPoint("TOPRIGHT", -6, -6)
    closeBtn:SetScript("OnClick", function()
        ns.Theme.CloseDropdowns()
        modal:Hide()
    end)

    -- Section 1: Preferences Panel
    local prefBox = CreateFrame("Frame", nil, modal, "BackdropTemplate")
    prefBox:SetPoint("TOPLEFT", 14, -44)
    prefBox:SetPoint("TOPRIGHT", -14, -44)
    prefBox:SetHeight(196)
    prefBox:SetBackdrop(ns.Theme.INSET_BACKDROP)
    prefBox:SetBackdropColor(0.05, 0.04, 0.03, 0.94)
    prefBox:SetBackdropBorderColor(0.42, 0.31, 0.14, 0.9)

    local prefHeader = prefBox:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    prefHeader:SetPoint("TOPLEFT", 12, -10)
    prefHeader:SetText("|cffffd100Preferences|r")

    modal.minimapChk = CreateCheckbox(prefBox, "Show Minimap Button", prefHeader, -2, -8, function(checked)
        if ns.db and ns.db.minimap then
            ns.db.minimap.hide = not checked
            if ns.MinimapBtn and ns.MinimapBtn.Refresh then
                ns.MinimapBtn:Refresh()
            end
        end
    end)

    modal.yellChk = CreateCheckbox(prefBox, "Sync with Nearby Players in Cities / Hubs", modal.minimapChk, 0, -4, function(checked)
        if ns.db then
            ns.db.enableYellSync = checked
        end
    end)

    modal.openOnlyChk = CreateCheckbox(prefBox, "Default Browse Filter to 'Open Shops Only'", modal.yellChk, 0, -4, function(checked)
        if ns.db then
            ns.db.defaultOpenOnly = checked
        end
    end)

    local startLbl = prefBox:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    startLbl:SetPoint("TOPLEFT", modal.openOnlyChk, "BOTTOMLEFT", 4, -12)
    startLbl:SetText("Startup Shop Status:")

    local startOptions = {
        { value = "offline",  label = "Always Start Offline" },
        { value = "remember", label = "Remember Last Status" },
    }
    modal.startupDropdown = ns.Theme.CreateDropdown(prefBox, 168, startOptions, "offline", function(val)
        if ns.db then
            ns.db.startupStatus = val
        end
    end)
    modal.startupDropdown:SetPoint("LEFT", startLbl, "RIGHT", 10, 0)

    local clearBtn = CreateFrame("Button", nil, prefBox, "UIPanelButtonTemplate")
    clearBtn:SetSize(166, 22)
    clearBtn:SetPoint("BOTTOMLEFT", prefBox, "BOTTOMLEFT", 12, 12)
    clearBtn:SetText("Clear Cached Directory")
    clearBtn:SetScript("OnClick", function()
        wipe(ns.StoreManager.stores)
        ns.Print("Cleared local storefront directory cache.")
        if ns.MainFrame and ns.MainFrame.Refresh then
            ns.MainFrame:Refresh()
        end
    end)

    -- Section 2: Message Templates
    local tplBox = CreateFrame("Frame", nil, modal, "BackdropTemplate")
    tplBox:SetPoint("TOPLEFT", prefBox, "BOTTOMLEFT", 0, -10)
    tplBox:SetPoint("TOPRIGHT", prefBox, "BOTTOMRIGHT", 0, -10)
    tplBox:SetHeight(144)
    tplBox:SetBackdrop(ns.Theme.INSET_BACKDROP)
    tplBox:SetBackdropColor(0.05, 0.04, 0.03, 0.94)
    tplBox:SetBackdropBorderColor(0.42, 0.31, 0.14, 0.9)

    local tplHeader = tplBox:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    tplHeader:SetPoint("TOPLEFT", 12, -10)
    tplHeader:SetText("|cffffd100Message Templates|r")

    local resetTplBtn = CreateFrame("Button", nil, tplBox, "UIPanelButtonTemplate")
    resetTplBtn:SetSize(112, 20)
    resetTplBtn:SetPoint("TOPRIGHT", -10, -8)
    resetTplBtn:SetText("Reset Defaults")
    resetTplBtn:SetScript("OnClick", function()
        if ns.db then
            ns.db.adTemplate = ns.DEFAULT_AD_TEMPLATE
            ns.db.whisperTemplate = ns.DEFAULT_WHISPER_TEMPLATE
            SettingsModal:Refresh()
            ns.Print("Message templates reset to defaults.")
        end
    end)

    local adTplLbl = tplBox:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    adTplLbl:SetPoint("TOPLEFT", tplHeader, "BOTTOMLEFT", 0, -8)
    adTplLbl:SetText("Ad Template  |cff94a3b8({shop}, {zone}, {services})|r")

    local adTplBox = CreateFrame("EditBox", nil, tplBox, "InputBoxTemplate")
    adTplBox:SetSize(452, 22)
    adTplBox:SetPoint("TOPLEFT", adTplLbl, "BOTTOMLEFT", 4, -4)
    adTplBox:SetAutoFocus(false)
    adTplBox:SetScript("OnTextChanged", function(self)
        if ns.db then ns.db.adTemplate = self:GetText() end
    end)
    modal.adTplBox = adTplBox

    local whTplLbl = tplBox:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    whTplLbl:SetPoint("TOPLEFT", adTplBox, "BOTTOMLEFT", -4, -10)
    whTplLbl:SetText("Service Whisper  |cff94a3b8({service}, {price})|r")

    local whTplBox = CreateFrame("EditBox", nil, tplBox, "InputBoxTemplate")
    whTplBox:SetSize(452, 22)
    whTplBox:SetPoint("TOPLEFT", whTplLbl, "BOTTOMLEFT", 4, -4)
    whTplBox:SetAutoFocus(false)
    whTplBox:SetScript("OnTextChanged", function(self)
        if ns.db then ns.db.whisperTemplate = self:GetText() end
    end)
    modal.whTplBox = whTplBox

    -- Section 3: Quick Guide & Slash Commands
    local guideBox = CreateFrame("Frame", nil, modal, "BackdropTemplate")
    guideBox:SetPoint("TOPLEFT", tplBox, "BOTTOMLEFT", 0, -10)
    guideBox:SetPoint("BOTTOMRIGHT", modal, "BOTTOMRIGHT", -14, 14)
    guideBox:SetBackdrop(ns.Theme.INSET_BACKDROP)
    guideBox:SetBackdropColor(0.05, 0.04, 0.03, 0.94)
    guideBox:SetBackdropBorderColor(0.42, 0.31, 0.14, 0.9)

    local guideHeader = guideBox:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    guideHeader:SetPoint("TOPLEFT", 12, -10)
    guideHeader:SetText("|cffffd100Quick Guide & Slash Commands|r")

    local guideText = guideBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    guideText:SetPoint("TOPLEFT", guideHeader, "BOTTOMLEFT", 0, -8)
    guideText:SetPoint("BOTTOMRIGHT", guideBox, "BOTTOMRIGHT", -12, 10)
    guideText:SetJustifyH("LEFT")
    guideText:SetJustifyV("TOP")
    guideText:SetSpacing(3)
    guideText:SetText(
        "|cffffd100/fb|r, |cffffd100/bazaar|r, |cffffd100/foreverbazaar|r  - Open or close the Bazaar\n" ..
        "|cffffd100/fb sync|r  - Request storefronts & broadcast your active shop\n" ..
        "|cffffd100/fb count|r  - Show how many storefronts are currently cached\n" ..
        "|cffffd100/fb options|r  - Open this Options & Guide window\n\n" ..
        "|cffffd100Minimap Button:|r Left-Click opens Bazaar • Right-Click cycles Open / Busy / Offline • Drag to move.\n" ..
        "|cffffd100How Sync Works:|r Storefronts sync silently via Guild, Party/Raid, and nearby Hub users (never visible in chat). Clicking |cffffd100Open Store|r fetches the live menu via silent whisper."
    )

    return modal
end

function SettingsModal:Refresh()
    if not modal or not ns.db then return end
    modal.minimapChk:SetChecked(not (ns.db.minimap and ns.db.minimap.hide))
    modal.yellChk:SetChecked(ns.db.enableYellSync ~= false)
    modal.openOnlyChk:SetChecked(ns.db.defaultOpenOnly == true)
    modal.startupDropdown:SetValue(ns.db.startupStatus or "offline")
    if modal.adTplBox then
        modal.adTplBox:SetText(ns.db.adTemplate or ns.DEFAULT_AD_TEMPLATE or "")
    end
    if modal.whTplBox then
        modal.whTplBox:SetText(ns.db.whisperTemplate or ns.DEFAULT_WHISPER_TEMPLATE or "")
    end
end

function SettingsModal:Toggle()
    EnsureModal()
    if modal:IsShown() then
        ns.Theme.CloseDropdowns()
        modal:Hide()
    else
        self:Refresh()
        modal:Show()
    end
end

-- Register a lightweight entry in Blizzard's Esc -> Options -> AddOns
local blizzPanel = CreateFrame("Frame")
blizzPanel.name = "ForeverBazaar"

local bpTitle = blizzPanel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
bpTitle:SetPoint("TOPLEFT", 16, -16)
bpTitle:SetText("ForeverBazaar  |cffbfa77av" .. ns.VERSION .. "|r")

local bpDesc = blizzPanel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
bpDesc:SetPoint("TOPLEFT", bpTitle, "BOTTOMLEFT", 0, -8)
bpDesc:SetText("Player Service Marketplace & Storefronts for WoW: Forever. Type /fb or click below to open.")

local bpOpenBtn = CreateFrame("Button", nil, blizzPanel, "UIPanelButtonTemplate")
bpOpenBtn:SetSize(160, 26)
bpOpenBtn:SetPoint("TOPLEFT", bpDesc, "BOTTOMLEFT", 0, -16)
bpOpenBtn:SetText("Open ForeverBazaar")
bpOpenBtn:SetScript("OnClick", function()
    ns.ToggleMainFrame()
end)

local bpOptBtn = CreateFrame("Button", nil, blizzPanel, "UIPanelButtonTemplate")
bpOptBtn:SetSize(160, 26)
bpOptBtn:SetPoint("LEFT", bpOpenBtn, "RIGHT", 10, 0)
bpOptBtn:SetText("Open Options & Guide")
bpOptBtn:SetScript("OnClick", function()
    SettingsModal:Toggle()
end)

if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
    local category = Settings.RegisterCanvasLayoutCategory(blizzPanel, blizzPanel.name)
    Settings.RegisterAddOnCategory(category)
elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(blizzPanel)
end
