local _, ns = ...

local MinimapBtn = {}
ns.MinimapBtn = MinimapBtn

local ldbIcon
local dataObj
local fallbackBtn

local function PopulateTooltip(tooltip)
    tooltip:AddDoubleLine("ForeverBazaar", "v" .. (ns.VERSION or "0.1.0"), 1, 0.82, 0, 0.75, 0.65, 0.48)

    if ns.charDb then
        local activeCount = 0
        for _, srv in ipairs(ns.charDb.services or {}) do
            if srv.active ~= false then activeCount = activeCount + 1 end
        end
        tooltip:AddLine(
            string.format("My Shop: %s |cffbfa77a(%d active %s)|r",
                ns.Theme.GetStatusBadgeText(ns.charDb.status),
                activeCount,
                activeCount == 1 and "service" or "services"
            ),
            1, 1, 1
        )
    end

    local cachedCount = ns.StoreManager and #ns.StoreManager:GetAllStores() or 0
    tooltip:AddLine(
        string.format("Bazaar: |cffffd100%d|r %s cached", cachedCount, cachedCount == 1 and "storefront" or "storefronts"),
        0.85, 0.85, 0.85
    )

    tooltip:AddLine(" ")
    tooltip:AddLine("|cffffd100Left-Click:|r Open ForeverBazaar", 0.9, 0.9, 0.9)
    tooltip:AddLine("|cffffd100Right-Click:|r Cycle Shop Status", 0.9, 0.9, 0.9)
    tooltip:AddLine("|cffffd100Drag:|r Move Icon", 0.75, 0.75, 0.75)
end

local function OnButtonClick(_, button)
    if button == "RightButton" then
        if ns.CycleMyStatus then
            ns.CycleMyStatus()
        end
    else
        ns.ToggleMainFrame()
    end
end

local function CreateFallbackButton()
    local btn = CreateFrame("Button", "ForeverBazaarMinimapFallback", Minimap)
    btn:SetSize(32, 32)
    btn:SetFrameStrata("MEDIUM")
    btn:SetFrameLevel(8)
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:RegisterForDrag("LeftButton")
    btn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    bg:SetSize(24, 24)
    bg:SetPoint("CENTER", 0, 0)

    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetTexture("Interface\\Icons\\INV_Misc_Coin_01")
    icon:SetSize(20, 20)
    icon:SetPoint("CENTER", 0, 0)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    local border = btn:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(54, 54)
    border:SetPoint("TOPLEFT", 0, 0)

    local angle = (ns.db and ns.db.minimap and ns.db.minimap.angle) or 225
    local function UpdatePos()
        local rad = math.rad(angle)
        btn:ClearAllPoints()
        btn:SetPoint("CENTER", Minimap, "CENTER", math.cos(rad) * 80, math.sin(rad) * 80)
    end

    btn:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            angle = math.deg(math.atan2((cy / scale) - my, (cx / scale) - mx))
            UpdatePos()
        end)
    end)
    btn:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
        if ns.db and ns.db.minimap then ns.db.minimap.angle = angle end
    end)
    btn:SetScript("OnClick", OnButtonClick)
    btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        PopulateTooltip(GameTooltip)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    UpdatePos()
    return btn
end

function MinimapBtn:Refresh()
    local hide = ns.db and ns.db.minimap and ns.db.minimap.hide
    if ldbIcon then
        if hide then
            ldbIcon:Hide("ForeverBazaar")
        else
            ldbIcon:Show("ForeverBazaar")
        end
    elseif fallbackBtn then
        fallbackBtn:SetShown(not hide)
    end
end

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("PLAYER_LOGIN")
initFrame:SetScript("OnEvent", function()
    local LDB = LibStub and LibStub("LibDataBroker-1.1", true)
    local LDBI = LibStub and LibStub("LibDBIcon-1.0", true)

    if LDB and LDBI then
        ldbIcon = LDBI
        dataObj = LDB:NewDataObject("ForeverBazaar", {
            type = "launcher",
            text = "ForeverBazaar",
            icon = "Interface\\Icons\\INV_Misc_Coin_01",
            OnClick = OnButtonClick,
            OnTooltipShow = PopulateTooltip,
        })
        if ns.db and ns.db.minimap then
            LDBI:Register("ForeverBazaar", dataObj, ns.db.minimap)
        end
    else
        fallbackBtn = CreateFallbackButton()
    end

    MinimapBtn:Refresh()
end)
