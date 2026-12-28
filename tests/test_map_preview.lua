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

-- Regression for the two-line labels; load Core with minimal event mocks.
function CreateFrame()
    return {RegisterEvent=function() end,SetScript=function() end}
end
load("Core.lua")
local names={[37]="Elwynn Forest",[84]="Stormwind City",[2214]="The Ringing Deeps",[999]="Other Zone"}
function WG:MapInfo(id) return names[id] and {name=names[id],mapID=id} or nil end
local function check(e,top,bottom)
    local a,b=WG:DestinationLabels(e)
    assert(a==top and b==bottom,("unexpected labels: %s / %s"):format(tostring(a),tostring(b)))
end
-- Names come from the game client, not hardcoded English UI strings.
check({spell=3561,zone=84,zoneName="Stormwind City"},"Elwynn Forest","Stormwind City")
C_Spell.GetSpellDescription=function() return "Teleport to the entrance to Stonevault." end
check({spell=445269,zone=2214,zoneName="The Ringing Deeps",dungeon=true},"The Ringing Deeps","Stonevault")
check({spell=1,zone=999,zoneName="Other Zone"},"Other Zone",nil)
local saved=WG.Name
WG.Name=function() return "Wormhole" end
-- Variable destinations retain their source name, not a fictional place.
-- Core uses the existing locale table (empty in the original mock).
check({toy=1,variable=true,zoneName="Other Zone"},WG.L.VARIABLE,"Wormhole")
WG.Name=saved
print("Waygate two-line label tests passed")

-- Native pin lifecycle, including map redraw, another zone and no coordinates.
MapCanvasPinMixin={}
function CreateFromMixins(...)
    local t={}
    for i=1,select("#",...) do
        for k,v in pairs(select(i,...)) do t[k]=v end
    end
    return t
end
local acquired,removed=0,0
local activePin
local mapID=542
local visible=true
WorldMapFrame={
    IsShown=function() return visible end,
    GetMapID=function() return mapID end,
    GetNumActivePinsByTemplate=function(_,template)
        assert(template=="WaygateDestinationPinTemplate")
        return activePin and 1 or 0
    end,
    AcquirePin=function(_,template,d)
        assert(template=="WaygateDestinationPinTemplate")
        assert(d.x==.3557 and d.y==.3349)
        assert(not activePin,"duplicate Waygate pin")
        acquired=acquired+1
        activePin={
            IsShown=function(self) return self.shown end,
            Show=function(self) self.shown=true end,
            rim={SetAlpha=function() end},
        }
        return activePin
    end,
    RemoveAllPinsByTemplate=function(_,template)
        assert(template=="WaygateDestinationPinTemplate")
        removed=removed+1
        activePin=nil
    end,
}
WG.previewDestination={mapID=542,x=.3557,y=.3349,precision="approximate"}
WG:UpdateDestinationPin()
assert(acquired==1 and activePin and activePin.shown)
WG:UpdateDestinationPin()
assert(acquired==1,"do not recreate a live pin each frame")
activePin=nil -- simulate Blizzard recycling all pins on redraw
WG:UpdateDestinationPin()
assert(acquired==2 and activePin)
mapID=84
WG:UpdateDestinationPin()
assert(not activePin and not WG.previewPin)
mapID=542
WG:UpdateDestinationPin()
assert(acquired==3 and activePin)
WG.previewDestination={mapID=542,precision="zone"}
WG:UpdateDestinationPin()
assert(not activePin and acquired==3)
WG:ClearDestinationPreview()
assert(not WG.previewDestination and not WG.previewPin)
print("Waygate native map pin lifecycle tests passed")
