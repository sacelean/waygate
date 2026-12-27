# Waygate 0.1.2 (independent implementation)

> **Repository upload status:** The Lua source and TOC have been published. The binary PNG/TGA artwork from the Waygate 0.1.2 ZIP is not yet committed. Until `Art/WaygateIcon.tga` is added, the addon-list icon referenced in the TOC will be missing. To add the artwork, extract `Waygate-0.1.2.zip` and upload both `Assets/` and `Art/` to the root of this repository.

**Installation:** Copy the `Waygate` folder into `World of Warcraft/_retail_/Interface/AddOns/`, restart or reload UI and enable it.

## Commands
- `/wg` or `/tp` — toggle selector.
- `/wg config` — open options.
- `/wg reset` — reset window position.

## Features
- 2-level geographical grouping: continent > map zone, via Blizzard `C_Map` map hierarchy.
- Localized map and spell names using the WoW client locale.
- Search across continent, zone, and teleport names.
- Favourites (star) and favourites-only filter.
- Collapse/expand continents and zones; hide missing teleports.
- Secure spell/item buttons, tooltips, cooldown icons, persistent settings.
- Optional launcher buttons in PvE and world-map frames.
- Starter dataset of selected Mythic+, mage, class, hearthstone, and toy teleports.

## Limitations
This is a **starter release**, not a feature-complete drop-in clone. The catalogue
is intentionally limited: it currently contains only six Mythic+ dungeon portal entries and
lacks many expansion/race/profession-specific teleports. It also has not been tested
inside the WoW client. Some toys may need their secure item action adjusted
in future patches; WoW combat lockdown restricts changing protected buttons.
Dynamic Hearthstone destinations are grouped under a special 'Home' section.

## Copyright and provenance
Created from scratch as an independent add-on. The proprietary Enhance QoL
source code and its proprietary teleport database are NOT included or copied.
Spell and item IDs here are factual public game identifiers. Do not copy code
from Enhance QoL without written authorization from its copyright holder.

## Upgrade from TeleportCompendium
Delete the old `TeleportCompendium` folder after installing `Waygate` to prevent duplicate windows and `/tp` conflicts. Previous settings are migrated from `TeleportCompendiumDB` when available. They are not deleted.

## Artwork
`Art/WaygateIcon.tga` is a runtime icon; PNG files in `Art/` are branding assets and do not need to be loaded as WoW textures.

## Project assets
The editable/source artwork collection lives in `Assets/`.
- `Waygate-Banner.png`: banner and project branding.
- `Waygate-Emblem.png`: decorative emblem.
- `Waygate-Background.png`: UI illustration.
- `Waygate-Icon-Master.png`: high-resolution simplified icon on transparent background.
- `Waygate-Icon-32.png`, `-64.png`, `-128.png`, `-256.png`: scaled icon exports.
- `Art/WaygateIcon.tga`: in-game addon-list icon (64x64), referenced by `Waygate.toc`.

The graphical assets are original creations for Waygate, distinct from the original module.
