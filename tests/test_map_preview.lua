local WG={db={},L={}}
local function load(path) assert(loadfile(path))("Waygate",WG) end
load("Data.lua")
function WG:Key(e) return e.spell and "s:"..e.spell or e.toy and "t:"..e.toy or "i:"..e.item end
function WG:MapInfo(id) return {mapID=id,name="Map "..id} end
function UnitGUID() return "Player-test" end
load("MapPreview.lua")
local keys={}
local coverage={approximate=0,zone=0,excluded=0}
for _,e in ipairs(WG.entries) do
    local key=WG:Key(e)
    assert(not keys[key],"Duplicate catalog key "..key)
    keys[key]=e
    local d=WG:ResolveDestination(e)
    if d then coverage[d.precision]=coverage[d.precision]+1
    else coverage.excluded=coverage.excluded+1 end
    if e.variable or e.continentMap or e.home then assert(not d,"Variable destination marked: "..key) end
end
for key,p in pairs(WG.arrivalCatalog) do
    assert(keys[key] and WG:FixedDestination(keys[key]),"Invalid fallback key "..key)
    assert(p.mapID==keys[key].zone,"Fallback map mismatch "..key)
    assert(WG.ValidArrivalPosition(p.x,p.y),"Invalid fallback coordinates "..key)
    assert(type(p.source)=="string" and p.source:match("^https://"),"Missing source "..key)
end
assert(coverage.approximate==79,"Unexpected documented coordinate coverage")
for _,id in ipairs({1254400,1254572,1254559,1254563,1286801,1286804,1286807,1286809,1286812,1254555,1254551,1286828,1286831,393273,393256,159898}) do
    assert(WG:ResolveDestination(keys["s:"..id]).precision=="approximate","Missing Midnight seasonal destination "..id)
end
assert(WG:ResolveDestination(keys["s:3561"]).precision=="approximate")
assert(not WG.ValidArrivalPosition(0,0))
assert(not WG.ValidArrivalPosition(-.1,.5))
assert(not WG.ValidArrivalPosition(.1,1.1))
assert(not WG.ValidArrivalPosition(0/0,.5))
local stone=keys["s:445269"]
assert(WG:ResolveDestination(stone).precision=="approximate")
local function pos(x,y) return {GetXY=function() return x,y end} end
C_EncounterJournal={GetDungeonEntrancesForMap=function() return {
    {name="Stonevault",position=pos(.4,.1),journalInstanceID=1},
    {name="Darkflame Cleft",position=pos(.5,.2),journalInstanceID=2},
} end}
C_Spell={GetSpellDescription=function() return "Teleport to the entrance to Stonevault." end}
assert(WG:ResolveDestination(stone).source=="Blizzard")
C_Spell.GetSpellDescription=function() return "Stonevault or Darkflame Cleft" end
assert(WG:ResolveDestination(stone).source~="Blizzard")
local store=WG:ArrivalStore(true)
store["s:445269"]={mapID=2214,x=.45,y=.12}
assert(WG:ResolveDestination(stone).precision=="observed")
assert(WG:ArrivalExport():find("s:445269 2214",1,true))
assert(not WG:ArrivalExport():find("Player-test",1,true))
assert(not WG:ResolveDestination({spell=445269,zone=2214,variable=true}))
assert(WG:ResolveDestination({spell=999,zone=2214}).precision=="zone")
-- A matching cast without a transition must not save anything.
local now=100
function GetTime() return now end
C_Map={GetBestMapForUnit=function() return 84 end,GetPlayerMapPosition=function() return pos(.4,.5) end,GetMapInfo=function(id) return {mapID=id} end}
local mage=keys["s:3561"]
C_Map.GetBestMapForUnit=function() return 85 end
WG:BeginArrivalObservation(mage)
WG:ArrivalEvent("UNIT_SPELLCAST_SUCCEEDED","player","cast",3561)
assert(not store["s:3561"])
C_Map.GetBestMapForUnit=function() return 84 end
WG:ArrivalEvent("PLAYER_ENTERING_WORLD",false,false)
assert(store["s:3561"] and store["s:3561"].mapID==84)
WG:BeginArrivalObservation(mage)
WG:ArrivalEvent("UNIT_SPELLCAST_FAILED","player","cast",3561)
assert(not WG.pendingArrival)
WG:BeginArrivalObservation({spell=3561,zone=84,variable=true})
assert(not WG.pendingArrival)
print(("Waygate catalog: %d documented locations, %d map only, %d excluded"):format(coverage.approximate,coverage.zone,coverage.excluded))
print("Waygate preview tests passed")
