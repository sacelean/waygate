-- Offline unit test for Waygate discovery. Run: lua tests/test_discovery.lua
local WG={}
function WG:PrepareEntries()
    for _,e in ipairs(self.entries) do
        e.key=(e.spell and "s:"..e.spell or e.toy and "t:"..e.toy or "i:"..e.item)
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
