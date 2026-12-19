local addonName, ns = ...

local DEFAULT_GLOBAL_DB = {
    favorites = {},
    minimap = { hide = false },
    viewMode = "grid",
    sortBy = "online",
}

local DEFAULT_CHAR_DB = {
    shopName = "",
    tagline = "",
    zone = "",
    status = "Offline", -- "Open" | "Busy" | "Offline"
    presetId = "dalaran",
    pattern = "runes",
    emblem = "Interface\\Icons\\Spell_Arcane_PortalStormwind",
    services = {},
}

local function ApplyDefaults(target, defaults)
    for k, v in pairs(defaults) do
        if type(v) == "table" then
            if type(target[k]) ~= "table" then
                target[k] = {}
            end
            ApplyDefaults(target[k], v)
        elseif target[k] == nil then
            target[k] = v
        end
    end
end

function ns.Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cffffd100[ForeverBazaar]|r " .. tostring(msg))
end

function ns.ToggleMainFrame()
    if ns.MainFrame and ns.MainFrame.Toggle then
        ns.MainFrame:Toggle()
    else
        ns.Print("Loaded v" .. ns.VERSION .. " (UI coming in Phase 4). Protocol v" .. ns.PROTOCOL_VERSION)
    end
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:SetScript("OnEvent", function(self, event, loadedName)
    if event == "ADDON_LOADED" and loadedName == addonName then
        ForeverBazaarDB = ForeverBazaarDB or {}
        ForeverBazaarCharDB = ForeverBazaarCharDB or {}

        ApplyDefaults(ForeverBazaarDB, DEFAULT_GLOBAL_DB)
        ApplyDefaults(ForeverBazaarCharDB, DEFAULT_CHAR_DB)

        if ForeverBazaarCharDB.shopName == "" then
            local playerName = UnitName("player") or "Adventurer"
            ForeverBazaarCharDB.shopName = playerName .. "'s Bazaar"
        end

        ns.db = ForeverBazaarDB
        ns.charDb = ForeverBazaarCharDB

        SLASH_FOREVERBAZAAR1 = "/fb"
        SLASH_FOREVERBAZAAR2 = "/bazaar"
        SLASH_FOREVERBAZAAR3 = "/foreverbazaar"
        SlashCmdList["FOREVERBAZAAR"] = function(msg)
            local cmd = (msg or ""):lower():match("^%s*(%S*)")
            if cmd == "sync" then
                if ns.Sync then
                    ns.Sync:RequestMeshSync()
                    ns.Sync:BroadcastMySummary(true)
                    ns.Print("Mesh sync & broadcast queued.")
                end
            elseif cmd == "count" then
                local stores = ns.StoreManager:GetAllStores()
                ns.Print("Known storefronts in directory: " .. tostring(#stores))
            else
                ns.ToggleMainFrame()
            end
        end

        self:UnregisterEvent("ADDON_LOADED")
    end
end)
