-- Regression: one shared hearthstone row, using only acquired appearances.
-- Run from repository root: lua tests/test_hearthstone.lua
local WG={}
function WG:PrepareEntries()
    for _,e in ipairs(self.entries) do
        if not e.key then error("missing discovery key") end
        e.continentKey=e.home and "~" or "other"
        e.continent=e.home and "Otros destinos" or "Otras ubicaciones"
        e.zoneName=e.home and "Piedras de hogar" or "Destino sin clasificar"
    end
end
WG.db={favorites={["t:163045"]=true}}
WG.candidates={
    {item=6948,home=true},
    {toy=64488,home=true},
    {toy=163045,home=true},
    {toy=165669,home=true},
    {spell=556,home=true}, -- Astral Recall must stay separate
    {toy=221966,continentMap=2274}, -- Wormhole is not a hearthstone
}
local ownedToys={[64488]=true,[163045]=true,[221966]=true}
local ownedBag={[1]=6948}
local known={[556]=true}
local combat=false
Enum={SpellBookSpellBank={Player=1}}
C_SpellBook={IsSpellKnown=function(id) return known[id] or false end}
C_Container={
    GetContainerNumSlots=function(bag) return bag==0 and 1 or 0 end,
    GetContainerItemID=function(_,slot) return ownedBag[slot] end,
}
C_ToyBox={
    GetNumFilteredToys=function() return 0 end,
    GetToyFromIndex=function() return nil end,
}
C_Spell={GetSpellInfo=function(id) return {name="Spell "..id} end}
NUM_BAG_SLOTS=4;BACKPACK_CONTAINER=0
function GetInventoryItemID() return nil end
function PlayerHasToy(id) return ownedToys[id] == true end
function InCombatLockdown() return combat end
C_Timer={After=function(_,fn) fn() end}
assert(loadfile("Discovery.lua"))("Waygate",WG)

local function list()
    local keyed={}
    for _,entry in ipairs(WG.entries) do
        assert(not keyed[entry.key],"duplicate key: "..entry.key)
        keyed[entry.key]=entry
    end
    return keyed
end
WG:DiscoverTeleports()
local rows=list()
assert(rows["h:hearthstone"] and rows["h:hearthstone"].hearthstoneGroup,
       "group of hearthstone variants is missing")
assert(#rows["h:hearthstone"].variants==3,"only owned item and toys are grouped")
assert(rows["s:556"],"separate class home spell is retained")
assert(rows["t:221966"],"unrelated wormhole is retained")
assert(not rows["i:6948"] and not rows["t:64488"] and not rows["t:163045"],
       "individual hearthstones must not appear in the sidebar")
assert(WG.db.favorites["h:hearthstone"],"favorite must migrate to the group")
assert(not WG.db.favorites["t:163045"],"legacy favorite must be consumed")
WG.db.favorites["h:hearthstone"]=nil
WG:DiscoverTeleports()
assert(not WG.db.favorites["h:hearthstone"],
       "unfavoriting the shared group must survive rescans")
rows=list()
assert(#WG.entries==3,"one group + one spell + one wormhole")

-- Avoid consecutive duplicate appearances when multiple are owned.
math.randomseed(173)
local group=rows["h:hearthstone"]
local previous
for _=1,30 do
    local current=WG:ChooseHearthstoneVariant(group,true)
    assert(current and (current.item==6948 or current.toy==64488 or current.toy==163045),
           "selection must belong to this character")
    if previous then assert(previous.key~=current.key,"consecutive duplicate animation") end
    previous=current
    -- A redraw is only a preview; it must never change last-used state.
    WG:ChooseHearthstoneVariant(group,false)
end

-- Losing an item/toy on the character immediately reduces the pool.
ownedBag[1]=nil
ownedToys[64488]=nil
WG:ScheduleDiscovery()
rows=list()
assert(#rows["h:hearthstone"].variants==1,"lost appearances must leave the pool")
assert(WG:ChooseHearthstoneVariant(rows["h:hearthstone"]).toy==163045,
       "the remaining animation is always chosen")

-- With no owned hearthstones, the group disappears, but Astral Recall remains.
ownedToys[163045]=nil
WG:ScheduleDiscovery()
rows=list()
assert(not rows["h:hearthstone"] and rows["s:556"],
       "no empty hearthstone group should be shown")

print("Waygate grouped hearthstone tests passed")

-- Ignore settings persist across rescans and all disabled variants remain
-- available for management, even when the shared row disappears.
ownedBag[1]=6948
ownedToys[64488]=true
ownedToys[163045]=true
WG:ScheduleDiscovery()
rows=list()
WG.db.favorites["t:221966"]=true
assert(WG:SetIgnored(rows["t:221966"],true))
assert(not list()["t:221966"] and WG.db.favorites["t:221966"])
WG:ScheduleDiscovery()
assert(not list()["t:221966"])
assert(WG:SetIgnored("t:221966",false) and list()["t:221966"])
local appearances=WG.hearthstoneAppearances
assert(#appearances==3)
assert(WG:SetIgnored(appearances[1],true))
assert(#list()["h:hearthstone"].variants==2)
for i=1,20 do assert(WG:ChooseHearthstoneVariant(list()["h:hearthstone"],true).key~=appearances[1].key) end
assert(WG:SetIgnored(appearances[2],true))
assert(WG:SetIgnored(appearances[3],true))
assert(not list()["h:hearthstone"] and #WG.hearthstoneAppearances==3)
assert(WG:SetIgnored(appearances[2].key,false))
assert(WG:ChooseHearthstoneVariant(list()["h:hearthstone"],true).key==appearances[2].key)
assert(WG:SetIgnored(list()["h:hearthstone"],true))
assert(not list()["h:hearthstone"])
assert(WG:SetIgnored("h:hearthstone",false) and list()["h:hearthstone"])
combat=true
assert(not WG:SetIgnored("s:556",true) and list()["s:556"])
combat=false
print("Waygate ignore and appearance selection tests passed")
