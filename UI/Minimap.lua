local _, ns = ...

local MinimapBtn = CreateFrame("Button", "ForeverBazaarMinimapButton", Minimap)
ns.MinimapBtn = MinimapBtn

MinimapBtn:SetSize(32, 32)
MinimapBtn:SetFrameStrata("MEDIUM")
MinimapBtn:SetFrameLevel(8)
MinimapBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
MinimapBtn:RegisterForDrag("LeftButton")
MinimapBtn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

local icon = MinimapBtn:CreateTexture(nil, "BACKGROUND")
icon:SetTexture("Interface\\Icons\\INV_Misc_Coin_02")
icon:SetSize(20, 20)
icon:SetPoint("CENTER", 0, 1)

local border = MinimapBtn:CreateTexture(nil, "OVERLAY")
border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
border:SetSize(54, 54)
border:SetPoint("TOPLEFT", 0, 0)

local angle = 225
local function UpdatePosition()
    local rad = math.rad(angle)
    local x = math.cos(rad) * 80
    local y = math.sin(rad) * 80
    MinimapBtn:SetPoint("CENTER", Minimap, "CENTER", x, y)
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
    GameTooltip:AddLine("ForeverBazaar", 1, 0.82, 0)
    if ns.charDb then
        GameTooltip:AddLine("My Shop: " .. ns.Theme.GetStatusBadgeText(ns.charDb.status), 1, 1, 1)
    end
    GameTooltip:AddLine("|cffccccccLeft-Click:|r Open Bazaar", 0.8, 0.8, 0.8)
    GameTooltip:AddLine("|cffccccccRight-Click:|r Cycle Open / Busy / Offline", 0.8, 0.8, 0.8)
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
end)
