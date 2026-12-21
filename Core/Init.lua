local addonName, ns = ...

ns.DEV_MODE = false -- Set to true locally to enable /fb demo, /fb clear, and /fb selftest

local DEFAULT_GLOBAL_DB = {
    favorites = {},
    minimap = { hide = false, angle = 225 },
    viewMode = "grid",
    sortBy = "online",
    startupStatus = "offline", -- "offline" | "remember"
    enableYellSync = true,
    defaultOpenOnly = false,
    adChannel = "AUTO_TRADE",
    adTemplate = "WTS [{shop}] in {zone}: {services} - Full menu on ForeverBazaar (/fb)!",
    whisperTemplate = "Hey! Looking to buy [{service}] ({price}) via ForeverBazaar.",
}

ns.DEFAULT_AD_TEMPLATE = DEFAULT_GLOBAL_DB.adTemplate
ns.DEFAULT_WHISPER_TEMPLATE = DEFAULT_GLOBAL_DB.whisperTemplate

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

function ns.GetPlayerName()
    return (GetUnitName and GetUnitName("player")) or UnitName("player") or "Adventurer"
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
            ForeverBazaarCharDB.shopName = ns.GetPlayerName() .. "'s Bazaar"
        end

        if ForeverBazaarDB.startupStatus == "offline" then
            ForeverBazaarCharDB.status = "Offline"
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
            elseif cmd == "options" or cmd == "settings" then
                if ns.SettingsModal and ns.SettingsModal.Toggle then
                    ns.SettingsModal:Toggle()
                end
            elseif cmd == "debug" then
                ns.debugComms = not ns.debugComms
                ns.Print("Comms debug logging: " .. (ns.debugComms and "|cff4ade80ON|r" or "|cff94a3b8OFF|r"))
                if ns.Sync and ns.Sync.GetStatusReport then
                    ns.Print(ns.Sync:GetStatusReport())
                end
            elseif cmd == "clear" and ns.DEV_MODE then
                wipe(ns.StoreManager.stores)
                ns.Print("Cleared local storefront directory cache.")
                if ns.MainFrame and ns.MainFrame.Refresh then ns.MainFrame:Refresh() end
            elseif cmd == "selftest" and ns.DEV_MODE then
                if ns.Sync then ns.Sync:RunSelfTest() end
            elseif cmd == "demo" and ns.DEV_MODE then
                local samples = {
                    { owner = "Kaelindra", shopName = "Archmage Kael's Express Portals", zone = "Stormwind City", status = "Open", presetId = "dalaran", pattern = "runes", categories = { "Portals" }, tagline = "Instant ley-line transit across Azeroth & Zephras Isle.", hasFullDetails = true, services = {
                        { name = "Portal: Stormwind / Ironforge", price = "2g", category = "Portals", mats = "No Mats Needed", desc = "Immediate invite near Trade District.", active = true },
                        { name = "Portal: Zephras Isle", price = "5g", category = "Portals", mats = "No Mats Needed", desc = "Direct arcane tear to Zephras.", active = true },
                    }},
                    { owner = "Vexthar", shopName = "Nether-Anchor Summoning Co.", zone = "Zephras Isle", status = "Open", presetId = "nether", pattern = "starlight", categories = { "Summons" }, tagline = "Two clickers ready! Skip the boat queues.", hasFullDetails = true, services = {
                        { name = "Zephras Safe-Rock Summon", price = "8g", category = "Summons", mats = "No Mats Needed", desc = "Guarded ridge overlooking docks.", active = true },
                    }},
                    { owner = "Vaelen", shopName = "Silent Tumbler Lockworks", zone = "Stormwind City", status = "Busy", presetId = "ravenholdt", pattern = "damask", categories = { "Lockpicking" }, tagline = "300/300 Lockpicking. Standing by SW Bank.", hasFullDetails = true, services = {
                        { name = "Eternium & Thorium Lockboxes", price = "Tip", category = "Lockpicking", mats = "No Mats Needed", desc = "Trade window ready!", active = true },
                    }},
                    { owner = "Thrainor", shopName = "Ironbeard's Anvil & Enchants", zone = "Ironforge", status = "Offline", presetId = "blackrock", pattern = "scales", categories = { "Enchants" }, tagline = "All rare Vanilla & Classic+ formulas.", hasFullDetails = true, services = {
                        { name = "Enchant Weapon - Crusader", price = "15g", category = "Enchants", mats = "Your Mats", desc = "Instant trade in Ironforge.", active = true },
                    }},
                }
                for _, s in ipairs(samples) do
                    ns.StoreManager:UpsertFullStore(s)
                end
                ns.Print("Loaded 4 demo storefronts. Type /fb to view!")
                if ns.MainFrame and ns.MainFrame.Refresh then ns.MainFrame:Refresh() end
            else
                ns.ToggleMainFrame()
            end
        end

        self:UnregisterEvent("ADDON_LOADED")
    end
end)
