local _, ns = ...

ns.ADDON_NAME = "ForeverBazaar"
ns.VERSION = "0.1.0-dev"
ns.PROTOCOL_VERSION = 1

-- v1 Quick Service Categories (Professions catalog planned for v2)
ns.CATEGORIES = {
    { id = "Portals",     label = "Portals" },
    { id = "Summons",     label = "Summons" },
    { id = "Lockpicking", label = "Lockpicking" },
    { id = "Enchants",    label = "Enchants" },
}

-- Lore-rich Storefront Theme Presets (accent & trim tied to preset)
ns.THEME_PRESETS = {
    {
        id = "dalaran",
        name = "Dalaran Ley-Line",
        accent = { 0.25, 0.78, 0.92 },
        bannerTop = { 0.06, 0.16, 0.30 },
        bannerBot = { 0.11, 0.31, 0.85 },
        pattern = "runes",
        emblem = "Interface\\Icons\\Spell_Arcane_PortalStormwind",
    },
    {
        id = "nether",
        name = "Twisting Nether",
        accent = { 0.29, 0.87, 0.50 },
        bannerTop = { 0.12, 0.06, 0.21 },
        bannerBot = { 0.02, 0.17, 0.10 },
        pattern = "starlight",
        emblem = "Interface\\Icons\\Spell_Shadow_SummonVoidWalker",
    },
    {
        id = "ravenholdt",
        name = "Ravenholdt Velvet",
        accent = { 1.00, 0.96, 0.41 },
        bannerTop = { 0.09, 0.09, 0.11 },
        bannerBot = { 0.15, 0.15, 0.16 },
        pattern = "damask",
        emblem = "Interface\\Icons\\INV_Misc_Key_03",
    },
    {
        id = "blackrock",
        name = "Blackrock Hearth",
        accent = { 0.98, 0.57, 0.24 },
        bannerTop = { 0.23, 0.10, 0.05 },
        bannerBot = { 0.60, 0.20, 0.07 },
        pattern = "scales",
        emblem = "Interface\\Icons\\Trade_BlackSmithing",
    },
    {
        id = "goldshire",
        name = "Goldshire Tavern",
        accent = { 0.99, 0.83, 0.30 },
        bannerTop = { 0.27, 0.15, 0.08 },
        bannerBot = { 0.47, 0.21, 0.06 },
        pattern = "wood",
        emblem = "Interface\\Icons\\INV_Drink_05",
    },
    {
        id = "zephras",
        name = "Zephras Horizon",
        accent = { 0.98, 0.80, 0.08 },
        bannerTop = { 0.06, 0.20, 0.24 },
        bannerBot = { 0.05, 0.58, 0.53 },
        pattern = "starlight",
        emblem = "Interface\\Icons\\Ability_Mount_Gryphon_01",
    },
}

ns.BANNER_PATTERNS = {
    { id = "none",      label = "Clean / Solid" },
    { id = "runes",     label = "Arcane Runes" },
    { id = "damask",    label = "Royal Damask" },
    { id = "scales",    label = "Forged Dragonscale" },
    { id = "starlight", label = "Astral Starlight" },
    { id = "wood",      label = "Tavern Timber" },
}

ns.EMBLEMS = {
    { id = "portal",   label = "Portal",   texture = "Interface\\Icons\\Spell_Arcane_PortalStormwind" },
    { id = "nether",   label = "Nether",   texture = "Interface\\Icons\\Spell_Shadow_SummonVoidWalker" },
    { id = "key",      label = "Lockpick", texture = "Interface\\Icons\\INV_Misc_Key_03" },
    { id = "anvil",    label = "Anvil",    texture = "Interface\\Icons\\Trade_BlackSmithing" },
    { id = "enchant",  label = "Enchant",  texture = "Interface\\Icons\\Trade_Engraving" },
    { id = "potion",   label = "Alchemy",  texture = "Interface\\Icons\\INV_Potion_54" },
    { id = "tankard",  label = "Tavern",   texture = "Interface\\Icons\\INV_Drink_05" },
    { id = "gryphon",  label = "Crest",    texture = "Interface\\Icons\\Ability_Mount_Gryphon_01" },
}
