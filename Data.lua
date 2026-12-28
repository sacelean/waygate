local _, TC = ...
-- Original, small starter catalogue. Spell/item IDs are public game identifiers.
-- Add new entries using: { spell=123, zone=84 } or { item=6948, home=true }.
-- Runtime map hierarchy and localized names come from Blizzard C_Map.
TC.entries = {
    -- Independently verified Mythic+ destination spell IDs (Wowhead / Blizzard map IDs).
    { spell=445269, zone=2248 }, -- The Stonevault (Ringing Deeps)
    { spell=445416, zone=2255 }, -- City of Threads (Azj-Kahet)
    { spell=445417, zone=2255 }, -- Ara-Kara (Azj-Kahet)
    { spell=393256, zone=2022 }, -- Ruby Life Pools (Waking Shores)
    { spell=393279, zone=2024 }, -- Azure Vault (Azure Span)
    { spell=393262, zone=2023 }, -- Nokhud Offensive (Ohn'ahran Plains)
    { spell=3561, zone=84, class="MAGE", faction="Alliance" }, -- Stormwind
    { spell=10059, zone=84, class="MAGE", faction="Alliance" }, -- Portal: Stormwind
    { spell=3562, zone=87, class="MAGE", faction="Alliance" }, -- Ironforge
    { spell=11416, zone=87, class="MAGE", faction="Alliance" },
    { spell=3565, zone=62, class="MAGE", faction="Alliance" }, -- Darnassus
    { spell=11419, zone=62, class="MAGE", faction="Alliance" },
    { spell=32271, zone=103, class="MAGE", faction="Alliance" }, -- Exodar
    { spell=32266, zone=103, class="MAGE", faction="Alliance" },
    { spell=3567, zone=85, class="MAGE", faction="Horde" }, -- Orgrimmar
    { spell=11417, zone=85, class="MAGE", faction="Horde" },
    { spell=3563, zone=90, class="MAGE", faction="Horde" }, -- Undercity
    { spell=11418, zone=90, class="MAGE", faction="Horde" },
    { spell=3566, zone=88, class="MAGE", faction="Horde" }, -- Thunder Bluff
    { spell=11420, zone=88, class="MAGE", faction="Horde" },
    { spell=32272, zone=110, class="MAGE", faction="Horde" }, -- Silvermoon
    { spell=32267, zone=110, class="MAGE", faction="Horde" },
    { spell=53140, zone=125, class="MAGE" }, -- Dalaran (Northrend)
    { spell=53142, zone=125, class="MAGE" },
    { spell=120145, zone=627, class="MAGE" }, -- Dalaran (Broken Isles)
    { spell=120146, zone=627, class="MAGE" },
    { spell=33690, zone=111, class="MAGE", faction="Alliance" }, -- Shattrath
    { spell=33691, zone=111, class="MAGE", faction="Alliance" },
    { spell=35715, zone=111, class="MAGE", faction="Horde" },
    { spell=35717, zone=111, class="MAGE", faction="Horde" },
    { spell=193753, zone=715, class="DRUID" }, -- Dreamwalk
    { spell=50977, zone=648, class="DEATHKNIGHT" }, -- Death Gate
    { spell=126892, zone=709, class="MONK" }, -- Zen Pilgrimage
    { spell=193759, zone=734, class="MAGE" }, -- Hall of the Guardian
    { spell=556, home=true, class="SHAMAN" }, -- Astral Recall
    { item=6948, home=true }, -- Hearthstone
    { toy=54452, home=true }, -- Ethereal Portal
    { toy=64488, home=true }, -- The Innkeeper's Daughter
    { toy=162973, home=true }, -- Greatfather Winter's Hearthstone
    { toy=163045, home=true }, -- Headless Horseman's Hearthstone
    { toy=165669, home=true }, -- Lunar Elder's Hearthstone
    { toy=165670, home=true }, -- Peddlefeet's Lovely Hearthstone
    { toy=165802, home=true }, -- Noble Gardener's Hearthstone
    { toy=166746, home=true }, -- Fire Eater's Hearthstone
    { toy=166747, home=true }, -- Brewfest Reveler's Hearthstone
    { toy=172179, home=true }, -- Eternal Traveler's Hearthstone
    { toy=188952, home=true }, -- Dominated Hearthstone
    { toy=190196, home=true }, -- Enlightened Hearthstone
    { toy=190237, home=true }, -- Broker Translocation Matrix
    { toy=193588, home=true }, -- Timewalker's Hearthstone
    { toy=200630, home=true }, -- Ohn'ir Windsage's Hearthstone
    { toy=206195, home=true }, -- Path of the Naaru
    { toy=208704, home=true }, -- Deepdweller's Earth Hearthstone
    { toy=209035, home=true }, -- Hearthstone of the Flame
    { toy=212337, home=true }, -- Stone of the Hearth
    { toy=230850, home=true }, -- Delver's Dirigible hearthstone
    -- Engineering devices, discovered only when actually owned.
    -- Random destinations retain their continent; they are not assigned an
    -- invented single destination zone.
    { toy=48933, continentMap=113, variable=true }, -- Northrend
    { toy=87215, continentMap=424, variable=true }, -- Pandaria
    { toy=172924, continentMap=1550, variable=true }, -- Shadowlands
    { toy=198156, continentMap=1978, variable=true }, -- Dragon Isles
    { toy=221966, continentMap=2274, variable=true }, -- Khaz Algar
    { item=168807, continentMap=876, variable=true }, -- Kul Tiras wormhole
    { item=168808, continentMap=875, variable=true }, -- Zandalar wormhole
    -- Equipped or bagged teleport equipment; never auto-equipped.
    { item=65360, zone=84 }, -- Alliance guild cloak (Stormwind)
    { item=65274, zone=85 }, -- Horde guild cloak (Orgrimmar)
    { item=139599, zone=627 }, -- Empowered Kirin Tor ring (Legion Dalaran)
    { item=52251, zone=125 }, -- Jaina's Locket (Northrend Dalaran)

}
