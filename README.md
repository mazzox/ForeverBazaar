# ForeverBazaar

A free, open-source **Player Service Marketplace & Storefronts** addon for **World of Warcraft: Forever** (`Interface 16001`).

Instead of squinting through Trade chat spam for **Portals, Summons, Lockpicking, or Enchants**, providers can open customizable in-game storefronts, and seekers can browse, filter by zone, favorite reliable players, and whisper or invite them in one click.

---

## Screenshots

| Browse View | Storefront View |
| --- | --- |
| ![Browse View](docs/screenshots/browse-view.png) | ![Storefront View](docs/screenshots/storefront-view.png) |

---

## Features (v0.1.0)

- **v1 Quick Services:** Portals, Summons, Lockpicking, and Enchants *(Full Professions catalog planned for v2)*
- **Auction-House-Style Browser:** Left sidebar categories with live counts, live Search & Zone filtering, Sort (*Online First / My Zone First / Lowest Price*), **2-Col Cards** & **Compact List** views, and **★ Favorites**
- **Customizable Storefronts:** Pick from 6 lore-inspired banner themes (*Dalaran Ley-Line, Twisting Nether, Ravenholdt Velvet, Blackrock Hearth, Goldshire Tavern, Zephras Horizon*) and 8 Shop Emblems, with automatic status-colored borders (*Open / Busy / Offline*)
- **Safe Silent Sync (Zero Chat Spam):**
  - Storefront summaries sync silently over Blizzard's hidden addon channels (`GUILD`, `PARTY`, `RAID`, and optional silent `YELL` addon-channel sync) with a 20-minute expiration (TTL) and strict rate-limiting (`0.45s` queue pacing).
  - Clicking **Open Store** fetches the provider's live, full service menu 1-to-1 via silent `WHISPER` (supporting *WoW: Forever*'s two-part character names).
  - Automatically respects Blizzard's in-game **Ignore List**.
  - Makes **no external network requests** — all communication stays strictly inside Blizzard's in-game addon API.
- **Manual Ad Broadcaster & Custom Templates:** Pick your target channel (`Auto Trade/Services`, `Yell`, `Guild`, or any joined channel) and customize your Ad & Service Whisper templates in **Options**.
- **LibDBIcon Minimap Button:** Native `LibDataBroker-1.1` / `LibDBIcon-1.0` support with Left-Click (Open), Right-Click (Cycle Status), and Drag.

---

## Slash Commands

| Command | Description |
| --- | --- |
| `/fb`, `/bazaar`, `/foreverbazaar` | Open or close ForeverBazaar |
| `/fb sync` | Request storefronts & broadcast your active shop |
| `/fb count` | Print how many storefronts are currently cached |
| `/fb options` / `/fb settings` | Open the Options & Quick Guide window |

---

## Installation

1. Download the latest release `.zip` from **CurseForge**, **Wago Addons**, or **GitHub Releases**.
2. Extract the `ForeverBazaar` folder into your *WoW: Forever* `Interface\AddOns\` directory.
3. Launch the game (or run `/reload`) and type `/fb`.

---

## Contributing & Local Development

Contributions, bug fixes, and v2 profession data PRs are very welcome!

### Project Structure
```text
ForeverBazaar/
├── ForeverBazaar.toc        # Addon manifest (Interface 16001)
├── Core/
│   ├── Data.lua             # Version, protocol version, categories, themes, emblems
│   ├── Init.lua             # SavedVariables defaults, slash commands, DEV_MODE flag
│   └── StoreManager.lua     # In-memory directory cache, 20-min TTL, Favorites, Ignore filter
├── Comms/
│   ├── Protocol.lua         # Compact v1 packet encoder/decoder + chunking
│   └── Sync.lua             # Throttled SendAddonMessage queue, mesh relay & WHISPER fetch
└── UI/
    ├── ThemeHelper.lua      # Classic Ornate backdrops, dropdowns, templates, chat helpers
    ├── MainFrame.lua        # Main window, sidebar, 2-Col Cards & Compact List views
    ├── StoreModal.lua       # "Open Store" live service ledger modal
    ├── MyStoreTab.lua       # Storefront editor, service creator, theme & emblem customizer
    ├── SettingsModal.lua    # Options, templates, Quick Guide, Blizzard AddOns panel
    └── Minimap.lua          # LibDataBroker / LibDBIcon minimap launcher
```

### Enabling Developer Commands Locally
In `Core/Init.lua`, flip `ns.DEV_MODE = true` (do not commit it enabled) to unlock:
- `/fb demo` — Loads 4 sample storefronts locally for UI testing
- `/fb clear` — Clears the local directory cache
- `/fb selftest` — Runs a live Blizzard server `WHISPER` round-trip test to your own character

### Releasing
Pushing a `v*` tag (e.g., `git tag v0.1.0 && git push origin v0.1.0`) triggers `.github/workflows/release.yml` using `BigWigsMods/packager` to build a clean release archive.

---

## Voluntary Support

ForeverBazaar is 100% free and open-source forever (no paid features or paywalls). If you enjoy using it and want to support development voluntarily:

- **Bitcoin (BTC):** `bc1qju6vsjqwx7sn0gtahf4mrqscnrw326jwh0rwpp`
- **Ethereum / USDC (Base or Arbitrum):** `0x193Cca3f2D59c12C2e35D020a0594f11e956c025`
- **Solana (SOL / USDC):** `AFLYM9sguC5D2yZCQTXJ4BnWP9tdZAyfc74BzAtNSrQZ`

*(Double-check the network before sending!)*

---

## License

ForeverBazaar is licensed under the **GNU General Public License v3.0 (GPL-3.0)**. See [LICENSE](LICENSE) for full details. All forks and derivative works must remain open-source under GPL-3.0.
