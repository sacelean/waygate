-- Offline unit test for Waygate discovery. Run: lua tests/test_discovery.lua
local WG={}
function WG:PrepareEntries()
    for _,e in ipairs(self.entries) do
        e.key=e.hearthstoneGroup and "h:hearthstone" or e.housing and (e.housingReturn and "housing:return" or "housing:"..e.houseGUID)
            or (e.spell and "s:"..e.spell or e.toy and "t:"..e.toy or "i:"..e.item)
    end
end
WG.candidates={
    {spell=3561,zone=84},
    {spell=11417,zone=85},
    {item=65360,zone=84},
    {item=139599,zone=627},
    {toy=221966,continentMap=2274,variable=true},
}
local items={ [1]=65360,[2]=999555 }
local equipped=139599
local hasToy=true
local combat=false
local known={ [3561]=true,[999001]=true,[888777]=true }
Enum={SpellBookSpellBank={Player=1}}
C_SpellBook={
    IsSpellKnown=function(id) return known[id]==true end,
    GetNumSpellBookSkillLines=function() return 1 end,
    GetSpellBookSkillLineInfo=function() return {itemIndexOffset=0,numSpellBookItems=3} end,
    GetSpellBookItemInfo=function(index)
        if index==1 then return {spellID=3561,name="Teleport: Stormwind",isPassive=false,isOffSpec=false} end
        if index==2 then return {spellID=999001,name="Portal: Test destination",isPassive=false,isOffSpec=false} end
        return {spellID=888777,name="Path of New Dungeon",isPassive=false,isOffSpec=false}
    end,
}
C_Container={
    GetContainerNumSlots=function(bag) if bag==0 then return 2 end return 0 end,
    GetContainerItemID=function(_,slot) return items[slot] end,
}
C_Item={
    GetItemSpell=function(id) if id==999555 then return "Wormhole: Test destination" end end,
}
C_ToyBox={
    GetNumFilteredToys=function() return 0 end,
    GetToyFromIndex=function() return nil end,
}
C_Spell={GetSpellInfo=function(id) return {name="Spell "..id} end,
    GetSpellDescription=function(id)
        if id==888777 then return "Teleports you to the entrance of a dungeon." end
    end}
NUM_BAG_SLOTS=4;BACKPACK_CONTAINER=0
function GetInventoryItemID(_,slot) if slot==11 then return equipped end end
function PlayerHasToy(id) return id==221966 and hasToy end
function InCombatLockdown() return combat end
C_Timer={After=function(_,fn) fn() end}
assert(loadfile("Discovery.lua"))("Waygate",WG)

local function keys()
    local t={}
    for _,e in ipairs(WG.entries) do t[e.key]=e end
    return t
end
WG:DiscoverTeleports()
local got=keys()
if #WG.entries~=7 then
    local identifiers={}
    for key in pairs(got) do identifiers[#identifiers+1]=key end
    table.sort(identifiers)
    error("Expected seven, got "..#WG.entries..": "..table.concat(identifiers,", "))
end
assert(got["s:3561"] and got["s:999001"],"known and name-discovered spell")
assert(got["s:888777"],"dungeon portal with non-teleport name discovered from description")
assert(not got["s:11417"],"unknown learned spell must be absent")
assert(got["i:65360"],"bag item")
assert(got["i:139599"],"equipped item")
assert(got["i:999555"],"new item via use-spell name")
assert(got["t:221966"],"unlocked toy")
assert(got["t:221966"].continentMap==2274,"destination metadata preserved")

items[1]=nil
hasToy=false
WG:ScheduleDiscovery()
got=keys()
assert(#WG.entries==5 and not got["i:65360"] and not got["t:221966"],"removed item/toy vanished")
combat=true
items[1]=65360
WG:ScheduleDiscovery()
assert(WG.discoveryDeferred==true and #WG.entries==5,"defer protected refresh in combat")
combat=false
WG:ScheduleDiscovery()
assert(#WG.entries==6 and keys()["i:65360"],"refresh after combat")
-- Discover known flyout children and use-spell descriptions without
-- classifying unlearned children or unrelated effects.
Enum.SpellBookItemType={Flyout=2}
C_SpellBook.GetSpellBookSkillLineInfo=function() return {itemIndexOffset=0,numSpellBookItems=4} end
local oldInfo=C_SpellBook.GetSpellBookItemInfo
C_SpellBook.GetSpellBookItemInfo=function(index)
    if index==4 then return {itemType=2,actionID=777} end
    return oldInfo(index)
end
function GetFlyoutInfo() return "Travel","",3,true end
function GetFlyoutSlotInfo(_,i)
    if i==1 then return 123001,0,true,"Teleport: New city" end
    if i==2 then return 123002,0,false,"Teleport: Unknown city" end
    return 123003,0,true,"Blink"
end
items[2]=222555
C_Item.GetItemSpell=function(id) if id==222555 then return "Return",12345 end end
C_Spell.GetSpellDescription=function(id)
    if id==12345 then return "Returns you to your Hearthstone location." end
    if id==888777 then return "Teleports you to the entrance of a dungeon." end
end
WG:DiscoverTeleports()
got=keys()
assert(got["s:123001"] and not got["s:123002"] and not got["s:123003"])
assert(got["i:222555"],"discover hearthstone effect by description")
-- Filter changes must not erase a previously discovered owned toy.
local filtered=true
C_ToyBox.GetNumFilteredToys=function() return filtered and 1 or 0 end
C_ToyBox.GetToyFromIndex=function() return 333555 end
C_ToyBox.GetToyInfo=function() return 333555,"Wormhole: Test" end
function PlayerHasToy(id) return id==333555 end
WG:DiscoverTeleports()
assert(keys()["t:333555"])
filtered=false; WG:DiscoverTeleports()
assert(keys()["t:333555"],"retain owned toy across filters")
function PlayerHasToy() return false end
WG:DiscoverTeleports()
assert(not keys()["t:333555"],"remove no longer owned toy")
print("Waygate discovery tests passed")

-- Faction-specific destinations and ownership use the same stable item key.
local catalog={}
assert(loadfile("Data.lua"))("Waygate",catalog)
local byItem,byToy={},{}
for _,v in ipairs(catalog.entries) do
    if v.item then byItem[v.item]=v end
    if v.toy then byToy[v.toy]=v end
end
WG.candidates={byItem[144391],byItem[144392],byItem[128353],byToy[110560],
    {spell=777888,zone=84,faction="Alliance",dungeon=true}}
items={144391,144392,128353}
C_Container.GetContainerNumSlots=function(bag) return bag==0 and 3 or 0 end
equipped=nil
known[777888]=true
function PlayerHasToy(id) return id==110560 end
local faction="Horde"
function UnitFactionGroup() return faction end
WG:DiscoverTeleports()
got=keys()
assert(got["i:144392"].zone==503 and not got["i:144391"])
assert(got["i:128353"].zone==525 and got["t:110560"].zone==525)
assert(not got["s:777888"])
faction="Alliance"
WG:DiscoverTeleports({spells=true})
got=keys()
assert(got["i:144391"].zone==500 and not got["i:144392"])
assert(got["i:128353"].zone==539 and got["t:110560"].zone==539)
assert(got["s:777888"].dungeon)
assert(byItem[128353].zone==nil and byToy[110560].zone==nil,"catalog must not be mutated")
faction="Neutral"
WG:DiscoverTeleports({spells=true})
got=keys()
assert(got["i:128353"].zone==nil and got["i:128353"].variable)
assert(got["t:110560"].zone==nil and got["t:110560"].variable)
print("Waygate faction destination tests passed")

-- Housing does not require learned spells, toys, items or matching faction.
local requests,canReturn=0,false
C_Housing={GetPlayerOwnedHouses=function() requests=requests+1 end,
    TeleportHome=function() error("must only run via secure click") end,
    ReturnAfterVisitingHouse=function() error("must only run via secure click") end}
C_HousingNeighborhood={CanReturnAfterVisitingHouse=function() return canReturn end}
WG:ScheduleDiscovery()
assert(requests==1 and not keys()["housing:house-a"],"request is asynchronous")
WG:ReceiveHousing({
    {houseGUID="house-a",neighborhoodGUID="neighborhood-a",plotID=1,houseName="A"},
    {houseGUID="house-b",neighborhoodGUID="neighborhood-b",plotID=2,houseName="B"},
    {houseGUID="house-a",neighborhoodGUID="neighborhood-a",plotID=1},
    {houseGUID="invalid"},
})
assert(keys()["housing:house-a"].plotID==1 and keys()["housing:house-b"].plotID==2)
assert(#WG.ownedHouses==2 and requests==1,"deduplicate and do not request recursively")
canReturn=true
WG:ScheduleDiscovery("housing")
assert(keys()["housing:return"])
combat=true
WG:ReceiveHousing({})
assert(keys()["housing:house-a"],"defer row mutation in combat")
combat=false
WG:ScheduleDiscovery("resume")
assert(not keys()["housing:house-a"] and keys()["housing:return"])
canReturn=false
WG:ScheduleDiscovery("housing")
assert(not keys()["housing:return"])
print("Waygate housing discovery tests passed")

-- A card game title is not evidence of travel, even when localized or
-- present in the use-effect name. Catalogued hearthstones remain available.
local toyNames={
    [118427]="Autographed Hearthstone Card",
    [119211]="Carta de Hearthstone dorada: lord Jaraxxus",
    [211946]="Hearthstone Game Table",
    [990001]="Hearthstone Card: Future cosmetic",
    [990002]="炉石卡牌",
    [990003]="Piedra de hogar decorativa",
    [990004]="New Hearthstone appearance",
    [990005]="Wormhole: Test",
    [990006]="Hearthstone",
    [54452]="Ethereal Portal",
}
local toyIDs={118427,119211,211946,990001,990002,990003,990004,990005,990006,54452}
WG.candidates={{toy=54452,home=true},{toy=119211},{item=212924}}
function PlayerHasToy(id) return toyNames[id]~=nil end
C_ToyBox.GetNumFilteredToys=function() return #toyIDs end
C_ToyBox.GetToyFromIndex=function(index) return toyIDs[index] end
C_ToyBox.GetToyInfo=function(id) return id,toyNames[id] end
items={212924,990007,990008}
C_Item.GetItemSpell=function(id)
    if id==990007 then return "Hearthstone Card" end
    if id==990008 then return "Return",12345 end
    if id==990004 then return "Hearthstone",12345 end
    return toyNames[id]
end
WG:DiscoverTeleports()
got=keys()
for _,id in ipairs({118427,119211,211946,990001,990002,990003,990006}) do
    assert(not got["t:"..id],"false positive toy "..id)
end
assert(not got["i:212924"] and not got["i:990007"])
assert(got["t:990004"] and got["t:990005"] and got["i:990008"],"valid new travel effects")
local group
for _,e in ipairs(WG.entries) do if e.hearthstoneGroup then group=e end end
assert(group and #group.variants==1 and group.variants[1].toy==54452,"registered hearthstone still available")
print("Waygate Hearthstone card exclusion tests passed")

-- Both Time-Lost Artifact variants travel to Timeless Isle. Their effect
-- name need not match a teleport prefix and neither is class/faction gated.
assert(byItem[103678] and byItem[103678].zone==554)
assert(byItem[219222] and byItem[219222].zone==554)
WG.candidates={byItem[103678],byItem[219222]}
function PlayerHasToy() return false end
C_Item.GetItemSpell=function() return "Call of the Mists",145430 end
C_Container.GetContainerNumSlots=function(bag) return bag==0 and 2 or 0 end
equipped=nil
items={103678,219222}
for _,side in ipairs({"Alliance","Horde"}) do
    faction=side
    WG:DiscoverTeleports()
    got=keys()
    assert(got["i:103678"] and got["i:103678"].zone==554)
    assert(got["i:219222"] and got["i:219222"].zone==554)
end
items={219222}
WG:DiscoverTeleports()
assert(not keys()["i:103678"] and keys()["i:219222"],"only show owned variants")
items={}
WG:DiscoverTeleports()
assert(not keys()["i:219222"],"removed artifact must disappear")
equipped=103678
WG:DiscoverTeleports()
assert(keys()["i:103678"],"equipped Retail trinket must be discovered")
print("Waygate Time-Lost Artifact tests passed")
