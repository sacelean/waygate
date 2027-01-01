local _, WG = ...
local L = WG.L
-- Documented approximate locations, normalized to 0..1. Not measured arrivals.
-- Each entry is keyed by spell; sources are retained for review.
WG.arrivalCatalog = {
    -- Midnight
    ["s:1254400"]={mapID=2395,x=0.3563,y=0.7887,source="https://nexttier.pro/guide/midnight-all-dungeons-guide"}, -- Windrunner Spire
    ["s:1254572"]={mapID=2424,x=0.6239,y=0.1455,source="https://nexttier.pro/guide/midnight-all-dungeons-guide"}, -- Magisters' Terrace
    ["s:1254559"]={mapID=2437,x=0.4393,y=0.3971,source="https://www.method.gg/guides/world-of-warcraft-midnight-season-1-dungeon-locations"}, -- Maisara Caverns
    ["s:1254563"]={mapID=2405,x=0.6470,y=0.6177,source="https://www.method.gg/guides/world-of-warcraft-midnight-season-1-dungeon-locations"}, -- Nexus-Point Xenas
    ["s:1286801"]={mapID=2413,x=0.2743,y=0.7798,source="https://www.method.gg/guides/wow-midnight-season-2-dungeon-entrance-locations"}, -- The Blinding Vale
    ["s:1286804"]={mapID=2405,x=0.5362,y=0.3545,source="https://www.method.gg/guides/wow-midnight-season-2-dungeon-entrance-locations"}, -- Voidscar Arena
    ["s:1286807"]={mapID=2437,x=0.2999,y=0.8445,source="https://www.method.gg/guides/wow-midnight-season-2-dungeon-entrance-locations"}, -- Den of Nalorakk
    ["s:1286809"]={mapID=2393,x=0.5661,y=0.6110,source="https://www.method.gg/guides/wow-midnight-season-2-dungeon-entrance-locations"}, -- Murder Row
    ["s:1286812"]={mapID=2509,x=0.4720,y=0.6760,source="https://www.wowhead.com/guide/midnight/dungeons-overview-locations-details"}, -- Altar of Fangs
    ["s:1254555"]={mapID=118,x=0.5450,y=0.9120,source="https://www.wowhead.com/guide/midnight/pit-of-saron-dungeon-overview-mythic-plus"}, -- Pit of Saron
    ["s:1254551"]={mapID=882,x=0.2186,y=0.5718,source="https://nexttier.pro/guide/midnight-all-dungeons-guide"}, -- Seat of the Triumvirate
    ["s:1286828"]={mapID=864,x=0.5200,y=0.2500,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Temple of Sethraliss
    ["s:1286831"]={mapID=862,x=0.3800,y=0.3900,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Kings' Rest
    -- The War Within
    ["s:445269"]={mapID=2214,x=0.4680,y=0.0940,source="https://www.wowhead.com/guide/the-war-within/dungeons/the-stonevault-overview"}, -- The Stonevault
    ["s:445416"]={mapID=2255,x=0.4700,y=0.6900,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- City of Threads
    ["s:445417"]={mapID=2255,x=0.4900,y=0.8100,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Ara-Kara, City of Echoes
    ["s:445414"]={mapID=2215,x=0.5470,y=0.6290,source="https://www.method.gg/guides/the-war-within-season-1-dungeon-entrance-locations"}, -- The Dawnbreaker
    ["s:445440"]={mapID=2248,x=0.7660,y=0.4380,source="https://www.method.gg/guides/the-war-within-season-1-dungeon-entrance-locations"}, -- Cinderbrew Meadery
    ["s:445443"]={mapID=2339,x=0.3200,y=0.3570,source="https://www.method.gg/guides/the-war-within-season-1-dungeon-entrance-locations"}, -- The Rookery
    ["s:445444"]={mapID=2215,x=0.4120,y=0.4960,source="https://www.method.gg/guides/the-war-within-season-1-dungeon-entrance-locations"}, -- Priory of the Sacred Flame
    ["s:445441"]={mapID=2214,x=0.5960,y=0.2180,source="https://www.method.gg/guides/the-war-within-season-1-dungeon-entrance-locations"}, -- Darkflame Cleft
    ["s:1216786"]={mapID=2214,x=0.4200,y=0.3900,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Operation: Floodgate
    ["s:445424"]={mapID=241,x=0.1930,y=0.5440,source="https://www.wowhead.com/guide/dungeon-entrances-wow-eastern-kingdoms"}, -- Grim Batol
    -- Dragonflight
    ["s:393256"]={mapID=2022,x=0.5984,y=0.7590,source="https://www.method.gg/guides/wow-midnight-season-2-dungeon-entrance-locations"}, -- Ruby Life Pools
    ["s:393262"]={mapID=2023,x=0.6100,y=0.3900,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- The Nokhud Offensive
    ["s:393267"]={mapID=2024,x=0.1100,y=0.4800,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Brackenhide Hollow
    ["s:393273"]={mapID=2025,x=0.5810,y=0.4260,source="https://nexttier.pro/guide/midnight-all-dungeons-guide"}, -- Algeth'ar Academy
    ["s:393276"]={mapID=2022,x=0.2557,y=0.5695,source="https://www.method.gg/guides/dragonflight-season-4-dungeon-entrance-locations"}, -- Neltharus
    ["s:393279"]={mapID=2024,x=0.3889,y=0.6476,source="https://www.method.gg/guides/dragonflight-season-4-dungeon-entrance-locations"}, -- The Azure Vault
    ["s:393283"]={mapID=2025,x=0.5900,y=0.6000,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Halls of Infusion
    ["s:393222"]={mapID=15,x=0.4110,y=0.1033,source="https://www.method.gg/guides/dragonflight-season-4-dungeon-entrance-locations"}, -- Uldaman: Legacy of Tyr
    ["s:424197"]={mapID=2025,x=0.6100,y=0.8400,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Dawn of the Infinite
    ["s:432254"]={mapID=2025,x=0.7300,y=0.5500,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Vault of the Incarnates
    ["s:432257"]={mapID=2133,x=0.4800,y=0.1100,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Aberrus
    ["s:432258"]={mapID=2200,x=0.2800,y=0.3100,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Amirdrassil
    -- Shadowlands
    ["s:354462"]={mapID=1533,x=0.4010,y=0.5530,source="https://www.method.gg/guides/the-war-within-season-1-dungeon-entrance-locations"}, -- The Necrotic Wake
    ["s:354463"]={mapID=1536,x=0.5900,y=0.6500,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Plaguefall
    ["s:354464"]={mapID=1565,x=0.3540,y=0.5420,source="https://www.method.gg/guides/the-war-within-season-1-dungeon-entrance-locations"}, -- Mists of Tirna Scithe
    ["s:354465"]={mapID=1525,x=0.7800,y=0.4900,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Halls of Atonement
    ["s:354466"]={mapID=1533,x=0.5800,y=0.2900,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Spires of Ascension
    ["s:354467"]={mapID=1536,x=0.5300,y=0.5300,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Theater of Pain
    ["s:354468"]={mapID=1565,x=0.6900,y=0.6600,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- De Other Side
    ["s:354469"]={mapID=1525,x=0.5100,y=0.3000,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Sanguine Depths
    ["s:373190"]={mapID=1525,x=0.4600,y=0.4100,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Castle Nathria
    ["s:373191"]={mapID=1543,x=0.6900,y=0.3100,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Sanctum of Domination
    ["s:373192"]={mapID=1970,x=0.8100,y=0.5300,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Sepulcher of the First Ones
    -- Battle for Azeroth
    ["s:410071"]={mapID=895,x=0.8500,y=0.7900,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Freehold
    ["s:410074"]={mapID=863,x=0.5200,y=0.6600,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- The Underrot
    ["s:424167"]={mapID=896,x=0.3400,y=0.1300,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Waycrest Manor
    ["s:424187"]={mapID=862,x=0.4400,y=0.3900,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Atal'Dazar
    ["s:373274"]={mapID=1462,x=0.7300,y=0.3600,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Operation: Mechagon
    -- Legion
    ["s:393764"]={mapID=634,x=0.6800,y=0.6600,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Halls of Valor
    ["s:410078"]={mapID=650,x=0.5000,y=0.6800,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Neltharion's Lair
    ["s:393766"]={mapID=680,x=0.5100,y=0.6500,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Court of Stars
    ["s:424153"]={mapID=641,x=0.3900,y=0.5300,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Black Rook Hold
    ["s:424163"]={mapID=641,x=0.5900,y=0.3100,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Darkheart Thicket
    ["s:373262"]={mapID=42,x=0.4700,y=0.7000,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Return to Karazhan
    -- Warlords of Draenor
    ["s:159895"]={mapID=525,x=0.4900,y=0.2400,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Bloodmaul Slag Mines
    ["s:159896"]={mapID=543,x=0.4500,y=0.1300,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Iron Docks
    ["s:159897"]={mapID=535,x=0.4600,y=0.7400,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Auchindoun
    ["s:159898"]={mapID=542,x=0.3557,y=0.3349,source="https://nexttier.pro/guide/midnight-all-dungeons-guide"}, -- Skyreach
    ["s:159899"]={mapID=539,x=0.3200,y=0.4200,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Shadowmoon Burial Grounds
    ["s:159900"]={mapID=543,x=0.5500,y=0.3200,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Grimrail Depot
    ["s:159901"]={mapID=543,x=0.5900,y=0.4500,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- The Everbloom
    -- Mists of Pandaria
    ["s:131204"]={mapID=371,x=0.5600,y=0.5800,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Temple of the Jade Serpent
    ["s:131205"]={mapID=376,x=0.3600,y=0.6900,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Stormstout Brewery
    ["s:131206"]={mapID=379,x=0.3700,y=0.4800,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Shado-Pan Monastery
    ["s:131222"]={mapID=390,x=0.7900,y=0.3400,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Mogu'shan Palace
    ["s:131228"]={mapID=388,x=0.3500,y=0.8200,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Siege of Niuzao Temple
    ["s:131229"]={mapID=18,x=0.8230,y=0.3340,source="https://www.wowhead.com/guide/dungeon-entrances-wow-eastern-kingdoms"}, -- Scarlet Monastery (shared exterior)
    ["s:131231"]={mapID=18,x=0.8230,y=0.3340,source="https://www.wowhead.com/guide/dungeon-entrances-wow-eastern-kingdoms"}, -- Scarlet Halls (shared exterior)
    ["s:131232"]={mapID=22,x=0.6900,y=0.7300,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"}, -- Scholomance
    -- Mage travel spells (documented landmarks, not measured arrivals)
    ["s:32272"]={mapID=110,x=0.5827,y=0.1925,source="https://warcraft.wiki.gg/wiki/Teleport%3A_Silvermoon"}, -- old Silvermoon
    ["s:33690"]={mapID=111,x=0.5301,y=0.4921,source="https://warcraft.wiki.gg/wiki/Teleport%3A_Shattrath"},
    ["s:35715"]={mapID=111,x=0.5301,y=0.4921,source="https://warcraft.wiki.gg/wiki/Teleport%3A_Shattrath"},
    ["s:281403"]={mapID=1161,x=0.7091,y=0.1639,source="https://warcraft.wiki.gg/wiki/Teleport%3A_Boralus"},
    ["s:344587"]={mapID=1670,x=0.2037,y=0.5032,source="https://warcraft.wiki.gg/wiki/Teleport%3A_Oribos"},
    ["s:3561"]={mapID=84,x=0.4635,y=0.9024,source="https://warcraft.wiki.gg/wiki/Teleport%3A_Stormwind"}, -- Stormwind
    ["s:3562"]={mapID=87,x=0.2552,y=0.0843,source="https://warcraft.wiki.gg/wiki/Teleport%3A_Ironforge"}, -- Ironforge
    ["s:3566"]={mapID=88,x=0.2222,y=0.1687,source="https://warcraft.wiki.gg/wiki/Teleport%3A_Thunder_Bluff"}, -- Thunder Bluff
    ["s:3567"]={mapID=85,x=0.5711,y=0.8982,source="https://warcraft.wiki.gg/wiki/Teleport%3A_Orgrimmar"}, -- Orgrimmar
    ["s:32271"]={mapID=103,x=0.4762,y=0.5983,source="https://warcraft.wiki.gg/wiki/Teleport%3A_Exodar"}, -- Exodar
    ["s:53140"]={mapID=125,x=0.5593,y=0.4680,source="https://warcraft.wiki.gg/wiki/Teleport%3A_Dalaran_-_Northrend"}, -- Dalaran - Northrend
    ["s:224869"]={mapID=627,x=0.6093,y=0.4473,source="https://warcraft.wiki.gg/wiki/Teleport%3A_Dalaran_-_Broken_Isles"}, -- Dalaran - Broken Isles
}
local function ordinary(v)
    return not issecretvalue or not issecretvalue(v)
end
local function number(v)
    return ordinary(v) and type(v)=="number" and v==v
end
local function validMap(id)
    return number(id) and id>0 and id%1==0
end
local function validPosition(x,y)
    return number(x) and number(y) and x>=0 and x<=1 and y>=0 and y<=1
        and not (x==0 and y==0)
end
WG.ValidArrivalPosition=validPosition
function WG:FixedDestination(e)
    if e and e.housing then return self:HousingDestination(e)~=nil end
    return e and not e.variable and not e.continentMap and not e.home
        and not e.hearthstoneGroup and validMap(e.zone)
end
local function position(p)
    if not p or not ordinary(p) or not p.GetXY then return end
    local x,y=p:GetXY()
    if validPosition(x,y) then return x,y end
end
-- Housing locations are account-wide, but are valid only for the exact
-- house, neighborhood and plot returned by the current ownership list.
local function housingMap(guid)
    if not (C_Housing and C_Housing.GetUIMapIDForNeighborhood) then return end
    local ok,id=pcall(C_Housing.GetUIMapIDForNeighborhood,guid)
    if ok and validMap(id) then return id end
end
local function samePlot(a,b)
    return a and b and a.houseGUID==b.houseGUID
        and a.neighborhoodGUID==b.neighborhoodGUID and a.plotID==b.plotID
end
function WG:HousingDestination(e)
    if not e or e.housingReturn or not e.houseGUID or not e.neighborhoodGUID then return end
    local store=self.db and self.db.housingLocations
    local saved=type(store)=="table" and store[e.houseGUID]
    local mapID=housingMap(e.neighborhoodGUID)
    if type(saved)=="table" and samePlot(saved,e) and validMap(saved.mapID)
        and (not mapID or mapID==saved.mapID) and validPosition(saved.x,saved.y) then
        return {mapID=saved.mapID,x=saved.x,y=saved.y,precision="plot",source="Blizzard",
            houseGUID=e.houseGUID,neighborhoodGUID=e.neighborhoodGUID,plotID=e.plotID}
    end
    if mapID and self:MapInfo(mapID) then
        return {mapID=mapID,precision="zone",houseGUID=e.houseGUID,
            neighborhoodGUID=e.neighborhoodGUID,plotID=e.plotID}
    end
end
function WG:LearnHousingLocations()
    if not self:PreviewOption("previewLearn") or InCombatLockdown()
        or not (C_Housing and C_Housing.GetCurrentNeighborhoodGUID
        and C_Housing.IsOnNeighborhoodMap and C_HousingNeighborhood
        and C_HousingNeighborhood.GetNeighborhoodMapData) then return end
    if not C_Housing.IsOnNeighborhoodMap() then return end
    local guid=C_Housing.GetCurrentNeighborhoodGUID()
    if not ordinary(guid) or type(guid)~="string" or guid=="" then return end
    local mapID=housingMap(guid)
    if not mapID then return end
    -- Do not associate a stale neighborhood response or interior map with
    -- another neighborhood. The player must be on the actual exterior map.
    if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")==mapID) then return end
    local owned={}
    for _,house in ipairs(self.ownedHouses or {}) do
        if house.neighborhoodGUID==guid then owned[house.plotID]=house end
    end
    if not next(owned) then return end
    local plots=C_HousingNeighborhood.GetNeighborhoodMapData()
    if type(plots)~="table" then return end
    local matches={}
    for _,plot in ipairs(plots) do
        if owned[plot.plotID] then
            -- Ambiguous duplicate plot IDs must not produce a marker.
            if matches[plot.plotID]~=nil then matches[plot.plotID]=false
            else
                local x,y=position(plot.mapPosition)
                matches[plot.plotID]=x and {x=x,y=y} or false
            end
        end
    end
    for plotID,point in pairs(matches) do
        if point then
            local house=owned[plotID]
            if type(self.db.housingLocations)~="table" then self.db.housingLocations={} end
            self.db.housingLocations[house.houseGUID]={houseGUID=house.houseGUID,
                neighborhoodGUID=guid,plotID=plotID,mapID=mapID,x=point.x,y=point.y}
        end
    end
end
function WG:PruneHousingLocations(houses)
    local current={}
    for _,house in ipairs(houses) do current[house.houseGUID]=house end
    local store=self.db and self.db.housingLocations
    if type(store)=="table" then
        for key,saved in pairs(store) do
            if type(saved)~="table" or not samePlot(saved,current[key]) then store[key]=nil end
        end
    end
    local d=self.previewDestination
    if d and d.houseGUID and not samePlot(d,current[d.houseGUID]) then
        self:ClearDestinationPreview()
    end
end
local function characterKey()
    local guid=UnitGUID and UnitGUID("player")
    if ordinary(guid) and type(guid)=="string" then return guid end
end
function WG:ArrivalStore(create)
    local guid=characterKey()
    if not self.db or not guid then return end
    if type(self.db.arrivals)~="table" then
        if not create then return end
        self.db.arrivals={}
    end
    if type(self.db.arrivals[guid])~="table" then
        if not create then return end
        self.db.arrivals[guid]={}
    end
    return self.db.arrivals[guid]
end
-- Resolve the official localized instance name by stable IDs. Do not
-- depend on a spell's translated description or a journal being open.
function WG:DungeonJournalID(e)
    if e.journalInstanceID then return e.journalInstanceID end
    if e.dungeonInstance and C_EncounterJournal and C_EncounterJournal.GetInstanceForGameMap then
        local ok,id=pcall(C_EncounterJournal.GetInstanceForGameMap,e.dungeonInstance)
        if ok and type(id)=="number" and id>0 then return id end
    end
end
function WG:DungeonDestinationName(e)
    local id=self:DungeonJournalID(e)
    if id and EJ_GetInstanceInfo then
        local ok,name=pcall(EJ_GetInstanceInfo,id)
        if ok and type(name)=="string" and name~="" then return name end
    end
    local info=e.dungeonMap and self:MapInfo(e.dungeonMap)
    return info and info.name
end
-- Match an explicit journal ID, a dungeon map, or the localized dungeon
-- name in the spell description. Never select an entrance by zone alone.
function WG:MatchDungeonEntrance(e)
    if not e.dungeon or not C_EncounterJournal or not C_EncounterJournal.GetDungeonEntrancesForMap then return end
    if not validMap(e.zone) then return end
    self.journalEntrancesCache=self.journalEntrancesCache or {}
    local entrances=self.journalEntrancesCache[e.zone]
    if not entrances then
        local ok,result=pcall(C_EncounterJournal.GetDungeonEntrancesForMap,e.zone)
        if not ok or type(result)~="table" then return end
        entrances=result
        -- A lazy/unavailable journal may return an empty list; retry later.
        if #entrances>0 then self.journalEntrancesCache[e.zone]=entrances end
    end
    local desc=e.spell and C_Spell and C_Spell.GetSpellDescription and C_Spell.GetSpellDescription(e.spell)
    local journalID=self:DungeonJournalID(e)
    local dungeonName=self:DungeonDestinationName(e)
    local match
    for _,p in ipairs(entrances) do
        local name=p.name
        local matches
        if journalID then
            matches=p.journalInstanceID==journalID
        elseif dungeonName then
            matches=name==dungeonName
        elseif ordinary(desc) and type(desc)=="string" and type(name)=="string" and name~="" then
            matches=desc:find(name,1,true)~=nil
        end
        if matches then
            -- Ambiguous descriptions/duplicate entrances cannot be resolved.
            if match then return end
            match=p
        end
    end
    return match
end
function WG:JournalArrival(e)
    local match=self:MatchDungeonEntrance(e)
    if match then
        local x,y=position(match.position)
        if x then return {mapID=e.zone,x=x,y=y,precision="approximate",source="Blizzard"} end
    end
end
function WG:ResolveDestination(e)
    if e and e.housing then return self:HousingDestination(e) end
    if not self:FixedDestination(e) or not self:MapInfo(e.zone) then return end
    local store=self:ArrivalStore(false)
    local learned=store and store[self:Key(e)]
    if type(learned)=="table" and learned.mapID==e.zone and validPosition(learned.x,learned.y) then
        return {mapID=learned.mapID,x=learned.x,y=learned.y,precision="observed",source="Waygate"}
    end
    local live=self:JournalArrival(e)
    if live then return live end
    local fallback=self.arrivalCatalog[self:Key(e)]
    if fallback and fallback.mapID==e.zone and validPosition(fallback.x,fallback.y) then
        return {mapID=fallback.mapID,x=fallback.x,y=fallback.y,precision="approximate",source=fallback.source}
    end
    return {mapID=e.zone,precision="zone"}
end
function WG:PreviewPrecision(d)
    if not d then return L.PREVIEW_ZONE end
    if d.precision=="plot" then return L.PREVIEW_HOUSING end
    return d.precision=="observed" and L.PREVIEW_OBSERVED
        or d.precision=="approximate" and L.PREVIEW_APPROX or L.PREVIEW_ZONE
end
function WG:PreviewOption(key)
    return self.db and self.db[key]~=false
end
-- Use a real Blizzard MapCanvas pin rather than a child of the detail
-- canvas with an arbitrary frame level. The native map owns positioning,
-- scaling, clipping and redraws (including zoom and map changes).
local PIN_TEMPLATE="WaygateDestinationPinTemplate"
WaygateDestinationPinMixin={}
local Pin=WaygateDestinationPinMixin
function Pin:OnLoad()
    self:UseFrameLevelType("PIN_FRAME_LEVEL_TOPMOST")
    self:SetIgnoreGlobalPinScale(true)
    self:SetScalingLimits(1,1,1)
    self:SetSize(22,22)
    -- A small warm stone medallion sits behind the original portal.
    -- The 64px portal art has transparent padding, so a 26px texture
    -- renders approximately 20px of visible artwork, above the 19px ring.
    local rim=self:CreateTexture(nil,"BACKGROUND")
    rim:SetSize(19,19)
    rim:SetPoint("CENTER",self,"CENTER",0,-1.5)
    self.rim=rim
    local icon=self:CreateTexture(nil,"ARTWORK")
    icon:SetSize(26,26)
    icon:SetPoint("CENTER",self,"CENTER",0,1)
    icon:SetTexture("Interface\\AddOns\\Waygate\\Art\\WaygateIcon.tga")
    self.icon=icon
end
function Pin:OnAcquired(destination)
    self.destination=destination
    if destination.precision=="observed" or destination.precision=="plot" then
        self.rim:SetTexture("Interface\\AddOns\\Waygate\\Art\\WaygatePinObserved.tga")
    else
        self.rim:SetTexture("Interface\\AddOns\\Waygate\\Art\\WaygatePinApproximate.tga")
    end
    self.rim:SetAlpha(1)
    self:SetAlpha(1)
    self:SetPosition(destination.x,destination.y)
end
function Pin:OnReleased()
    self.destination=nil
    if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    MapCanvasPinMixin.OnReleased(self)
end
function Pin:OnMouseEnter()
    local d=self.destination
    if not d then return end
    GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
    GameTooltip:SetText("Waygate: "..(d.name or ""))
    GameTooltip:AddLine(WG:PreviewPrecision(d),1,1,1,true)
    GameTooltip:AddLine(("%.1f, %.1f"):format(d.x*100,d.y*100))
    GameTooltip:Show()
end
function Pin:OnMouseLeave()
    if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
end
function Pin:IgnoresNudging() return true end

local pinMixinReady=false
local function ensurePinMixin()
    if not pinMixinReady and MapCanvasPinMixin and CreateFromMixins then
        -- Blizzard_WorldMap may load after Waygate. Compose its mixin only
        -- after the real map exists, before the first template acquisition.
        WaygateDestinationPinMixin=CreateFromMixins(MapCanvasPinMixin,Pin)
        pinMixinReady=true
    end
    return pinMixinReady
end
function WG:RemoveDestinationPin()
    local map=self.previewPinMap
    self.previewPin=nil
    self.previewPinMap=nil
    if map and map.RemoveAllPinsByTemplate then
        map:RemoveAllPinsByTemplate(PIN_TEMPLATE)
    end
end
function WG:ClearDestinationPreview()
    self.previewDestination=nil
    self.previewPreviousMap=nil
    self:RemoveDestinationPin()
    if self.previewBack then self.previewBack:Disable(); self.previewBack:Hide() end
    if self.previewStatus then self.previewStatus:SetText("") end
end
function WG:UpdateDestinationPin()
    local map=WorldMapFrame
    local d=self.previewDestination
    if (self.db and self.db.previewMapIcon==false) or not d
        or not map or not map:IsShown() or map:GetMapID()~=d.mapID
        or not validPosition(d.x,d.y) then
        self:RemoveDestinationPin()
        return
    end
    if not map.AcquirePin or not ensurePinMixin() then return end
    local pin=self.previewPin
    -- Blizzard may recycle all pins on a redraw. Reacquire ours if needed;
    -- never accumulate duplicates or touch another addon's pins.
    if self.previewPinMap~=map or (pin and map.GetNumActivePinsByTemplate
        and map:GetNumActivePinsByTemplate(PIN_TEMPLATE)==0) then
        self:RemoveDestinationPin()
        pin=nil
    end
    if not pin then
        pin=map:AcquirePin(PIN_TEMPLATE,d)
        if not pin then return end
        self.previewPin=pin
        self.previewPinMap=map
    end
    if not pin:IsShown() then pin:Show() end
    -- Keep the precision medallion static. Redraw recovery is independent
    -- of animation and must continue to run while a preview is active.
end
function WG:ShowDestination(e)
    if InCombatLockdown() then return end
    local d=self:ResolveDestination(e)
    if not d then return end
    local map=WorldMapFrame
    if not map or not map.SetMapID or not map.GetMapID then return end
    local previous=self.previewPreviousMap or map:GetMapID()
    self.previewDestination=nil
    self:RemoveDestinationPin()
    local ok=pcall(map.SetMapID,map,d.mapID)
    if not ok or map:GetMapID()~=d.mapID then
        self:ClearDestinationPreview()
        return
    end
    d.name=e.destinationName or self:Name(e)
    self.previewDestination=d
    self.previewPreviousMap=previous
    if self.previewBack then self.previewBack:Enable(); self.previewBack:Show() end
    if self.previewStatus then self.previewStatus:SetText(self:PreviewPrecision(d)) end
    self:UpdateDestinationPin()
end
function WG:ReturnFromDestination()
    if InCombatLockdown() then return end
    local previous=self.previewPreviousMap
    self:ClearDestinationPreview()
    if previous and WorldMapFrame then pcall(WorldMapFrame.SetMapID,WorldMapFrame,previous) end
end
function WG:AttachPreviewMap(map)
    if self.previewMap==map then return end
    self.previewMap=map
    map:HookScript("OnHide",function() WG:ClearDestinationPreview() end)
    -- The native pin follows zoom and pan. Reacquire it if the map redraws.
    -- Only update while a preview is active.
    local elapsed=0
    map:HookScript("OnUpdate",function(_,dt)
        if not WG.previewDestination then elapsed=0; return end
        elapsed=elapsed+dt
        if elapsed>=0.25 then
            elapsed=0
            WG:UpdateDestinationPin()
        end
    end)
end

-- Learn only known fixed destinations explicitly activated in Waygate.
-- A click alone, an equip-only click, a failed cast, or a portal creation
-- is not proof of travel. Require a matching successful cast, a zone/world
-- transition and a valid position in the expected map, within a short window.
local function currentPosition(mapID)
    if not C_Map or not C_Map.GetBestMapForUnit or not C_Map.GetPlayerMapPosition then return end
    local best=C_Map.GetBestMapForUnit("player")
    if not validMap(best) then return end
    local id=best
    for i=1,16 do
        if id==mapID then
            local x,y=position(C_Map.GetPlayerMapPosition(mapID,"player"))
            if x then return x,y end
            return
        end
        local info=C_Map.GetMapInfo and C_Map.GetMapInfo(id)
        if not info or not validMap(info.parentMapID) or info.parentMapID==id then return end
        id=info.parentMapID
    end
end
function WG:ClearArrivalObservation()
    local p=self.pendingArrival
    self.pendingArrival=nil
    if p and p.expiryTimer then p.expiryTimer:Cancel() end
end
function WG:BeginArrivalObservation(e)
    self:ClearArrivalObservation()
    if e and e.housing then return end
    if not self:PreviewOption("previewLearn") or not self:FixedDestination(e) or not characterKey() then return end
    local spell=e.spell
    if not spell and C_Item and C_Item.GetItemSpell then
        local _,id=C_Item.GetItemSpell(e.item or e.toy)
        spell=id
    end
    if not validMap(spell) then return end
    local x,y=currentPosition(e.zone)
    local p={key=self:Key(e),mapID=e.zone,spell=spell,x=x,y=y,expires=GetTime()+30}
    self.pendingArrival=p
    local function expire()
        if self.pendingArrival==p then self:ClearArrivalObservation() end
    end
    if C_Timer and C_Timer.NewTimer then p.expiryTimer=C_Timer.NewTimer(30,expire)
    elseif C_Timer and C_Timer.After then C_Timer.After(30,expire) end
end
function WG:TryArrivalObservation(p)
    if self.pendingArrival~=p then return end
    if GetTime()>=p.expires then self:ClearArrivalObservation(); return end
    if not p.success or not p.transition or math.abs(p.success-p.transition)>5 then return end
    if GetTime()-math.max(p.success,p.transition)>2 then return end
    local x,y=currentPosition(p.mapID)
    if not x then return end
    local speed=GetUnitSpeed and GetUnitSpeed("player")
    if not ordinary(speed) or (type(speed)=="number" and speed>0) then return end
    if p.x and (math.abs(x-p.x)+math.abs(y-p.y)<.08) then return end
    local store=self:ArrivalStore(true)
    if store then
        store[p.key]={mapID=p.mapID,x=x,y=y}
        self:ClearArrivalObservation()
    end
end
function WG:ArrivalEvent(event,unit,castGUID,spellID)
    local p=self.pendingArrival
    if not p then return end
    if GetTime()>=p.expires then self:ClearArrivalObservation(); return end
    if event=="UNIT_SPELLCAST_SENT" or event=="UNIT_SPELLCAST_START" or event=="UNIT_SPELLCAST_SUCCEEDED"
        or event=="UNIT_SPELLCAST_FAILED" or event=="UNIT_SPELLCAST_INTERRUPTED" then
        if unit~="player" or not ordinary(spellID) or spellID~=p.spell
            or not ordinary(castGUID) or type(castGUID)~="string" then return end
        if p.castGUID and p.castGUID~=castGUID then return end
        if event=="UNIT_SPELLCAST_FAILED" or event=="UNIT_SPELLCAST_INTERRUPTED" then
            self:ClearArrivalObservation()
            return
        end
        p.castGUID=castGUID
        if event=="UNIT_SPELLCAST_SUCCEEDED" then p.success=GetTime()
        else return end
    elseif event=="PLAYER_ENTERING_WORLD" then
        if unit or castGUID then self:ClearArrivalObservation(); return end
        p.transition=GetTime()
    elseif event=="ZONE_CHANGED_NEW_AREA" then
        p.transition=GetTime()
    else return end
    if p.success and p.transition and math.abs(p.success-p.transition)<=5 and not p.retriesScheduled then
        p.retriesScheduled=true
        if C_Timer and C_Timer.After then
            for _,delay in ipairs({0,.15,.4,1}) do
                C_Timer.After(delay,function() WG:TryArrivalObservation(p) end)
            end
        else self:TryArrivalObservation(p) end
    end
end
function WG:InitializeArrivalLearning()
    if self.arrivalEvents then return end
    local f=CreateFrame("Frame")
    self.arrivalEvents=f
    for _,event in ipairs({"UNIT_SPELLCAST_SENT","UNIT_SPELLCAST_START","UNIT_SPELLCAST_SUCCEEDED","UNIT_SPELLCAST_FAILED","UNIT_SPELLCAST_INTERRUPTED","PLAYER_ENTERING_WORLD","ZONE_CHANGED_NEW_AREA"}) do
        pcall(f.RegisterEvent,f,event)
    end
    f:SetScript("OnEvent",function(_,event,unit,a,b,c)
        if event=="UNIT_SPELLCAST_SENT" then WG:ArrivalEvent(event,unit,b,c)
        else WG:ArrivalEvent(event,unit,a,b) end
    end)
end
-- Export only spell/item keys, map IDs and coordinates, never character GUIDs.
function WG:ArrivalExport()
    local lines={}
    for key,p in pairs(self:ArrivalStore(false) or {}) do
        if type(key)=="string" and key:match("^[sit]:%d+$") and type(p)=="table"
            and validMap(p.mapID) and validPosition(p.x,p.y) then
            lines[#lines+1]=("%s %d %.5f %.5f"):format(key,p.mapID,p.x,p.y)
        end
    end
    table.sort(lines)
    return table.concat(lines,"\n")
end
function WG:ShowArrivalExport()
    if InCombatLockdown() then return end
    if not self.exportFrame then
        local f=CreateFrame("Frame",nil,UIParent,"BackdropTemplate")
        f:SetSize(420,280); f:SetPoint("CENTER"); f:SetFrameStrata("DIALOG")
        f:SetBackdrop({bgFile="Interface\\Tooltips\\UI-Tooltip-Background",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=14})
        f:SetBackdropColor(.06,.06,.10,.98)
        local title=f:CreateFontString(nil,"ARTWORK","GameFontNormal")
        title:SetPoint("TOP",0,-12); title:SetText(L.PREVIEW_EXPORT)
        local close=CreateFrame("Button",nil,f,"UIPanelCloseButton")
        close:SetPoint("TOPRIGHT")
        local scroll=CreateFrame("ScrollFrame",nil,f,"UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT",12,-35); scroll:SetPoint("BOTTOMRIGHT",-30,12)
        local edit=CreateFrame("EditBox",nil,scroll)
        edit:SetMultiLine(true); edit:SetAutoFocus(false); edit:SetFontObject(ChatFontNormal)
        edit:SetWidth(370); edit:SetHeight(220)
        edit:SetScript("OnEscapePressed",function() f:Hide() end)
        scroll:SetScrollChild(edit)
        f.edit=edit
        self.exportFrame=f
    end
    local f=self.exportFrame
    f:Show()
    f.edit:SetText(self:ArrivalExport())
    f.edit:SetFocus(); f.edit:HighlightText()
end
