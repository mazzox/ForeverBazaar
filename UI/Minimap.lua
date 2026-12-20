local _, ns = ...

local MinimapBtn = CreateFrame("Button", "ForeverBazaarMinimapButton", Minimap)
ns.MinimapBtn = MinimapBtn

MinimapBtn:SetSize(32, 32)
MinimapBtn:SetFrameStrata("MEDIUM")
MinimapBtn:SetFrameLevel(8)
MinimapBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
MinimapBtn:RegisterForDrag("LeftButton")
MinimapBtn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

-- Dark circular backing
local bg = MinimapBtn:CreateTexture(nil, "BACKGROUND")
bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
bg:SetSize(24, 24)
bg:SetPoint("CENTER", 0, 0)

-- Gold coin stack icon with circular mask
local icon = MinimapBtn:CreateTexture(nil, "ARTWORK")
icon:SetTexture("Interface\\Icons\\INV_Misc_Coin_01")
icon:SetSize(20, 20)
icon:SetPoint("CENTER", 0, 0)
icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
if icon.SetMask then
    pcall(icon.SetMask, icon, "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask")
end

-- Classic Blizzard tracking ring
local border = MinimapBtn:CreateTexture(nil, "OVERLAY")
border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
border:SetSize(54, 54)
border:SetPoint("TOPLEFT", 0, 0)

-- Live Status Dot (bottom-right corner)
local statusDot = MinimapBtn:CreateTexture(nil, "OVERLAY", nil, 2)
statusDot:SetSize(11, 11)
statusDot:SetPoint("BOTTOMRIGHT", -1, 1)

local angle = 225
local function UpdatePosition()
    local rad = math.rad(angle)
    local x = math.cos(rad) * 80
    local y = math.sin(rad) * 80
    MinimapBtn:ClearAllPoints()
    MinimapBtn:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

function MinimapBtn:Refresh()
    if ns.db and ns.db.minimap and ns.db.minimap.hide then
        self:Hide()
        return
    end
    self:Show()

    local status = (ns.charDb and ns.charDb.status) or "Offline"
    if status == "Open" then
        statusDot:SetTexture("Interface\\FriendsFrame\\StatusIcon-Online")
    elseif status == "Busy" then
        statusDot:SetTexture("Interface\\FriendsFrame\\StatusIcon-Away")
    else
        statusDot:SetTexture("Interface\\FriendsFrame\\StatusIcon-Offline")
    end
end

MinimapBtn:SetScript("OnDragStart", function(self)
    self:SetScript("OnUpdate", function()
        local mx, my = Minimap:GetCenter()
        local cx, cy = GetCursorPosition()
        local scale = Minimap:GetEffectiveScale()
        angle = math.deg(math.atan2((cy / scale) - my, (cx / scale) - mx))
        UpdatePosition()
    end)
end)

MinimapBtn:SetScript("OnDragStop", function(self)
    self:SetScript("OnUpdate", nil)
    if ns.db and ns.db.minimap then
        ns.db.minimap.angle = angle
    end
end)

MinimapBtn:SetScript("OnClick", function(_, button)
    if button == "RightButton" then
        if ns.CycleMyStatus then
            ns.CycleMyStatus()
        end
    else
        ns.ToggleMainFrame()
    end
end)

MinimapBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddDoubleLine("ForeverBazaar", "v" .. (ns.VERSION or "0.1.0"), 1, 0.82, 0, 0.75, 0.65, 0.48)

    if ns.charDb then
        local activeCount = 0
        for _, srv in ipairs(ns.charDb.services or {}) do
            if srv.active ~= false then activeCount = activeCount + 1 end
        end
        GameTooltip:AddLine(
            string.format("My Shop: %s |cffbfa77a(%d active %s)|r",
                ns.Theme.GetStatusBadgeText(ns.charDb.status),
                activeCount,
                activeCount == 1 and "service" or "services"
            ),
            1, 1, 1
        )
    end

    local cachedCount = ns.StoreManager and #ns.StoreManager:GetAllStores() or 0
    GameTooltip:AddLine(
        string.format("Bazaar: |cffffd100%d|r %s cached", cachedCount, cachedCount == 1 and "storefront" or "storefronts"),
        0.85, 0.85, 0.85
    )

    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("|cffffd100Left-Click:|r Open ForeverBazaar", 0.9, 0.9, 0.9)
    GameTooltip:AddLine("|cffffd100Right-Click:|r Cycle Shop Status", 0.9, 0.9, 0.9)
    GameTooltip:AddLine("|cffffd100Drag:|r Move Icon", 0.75, 0.75, 0.75)
    GameTooltip:Show()
end)

MinimapBtn:SetScript("OnLeave", function()
    GameTooltip:Hide()
end)

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("PLAYER_LOGIN")
initFrame:SetScript("OnEvent", function()
    if ns.db and ns.db.minimap and ns.db.minimap.angle then
        angle = ns.db.minimap.angle
    end
    UpdatePosition()
    MinimapBtn:Refresh()
end)
