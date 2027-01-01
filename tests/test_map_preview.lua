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
assert(coverage.approximate==84,"Unexpected documented coordinate coverage")
for _,id in ipairs({1254400,1254572,1254559,1254563,1286801,1286804,1286807,1286809,1286812,1254555,1254551,1286828,1286831,393273,393256,159898}) do
    assert(WG:ResolveDestination(keys["s:"..id]).precision=="approximate","Missing Midnight seasonal destination "..id)
end
assert(WG:ResolveDestination(keys["s:3561"]).precision=="approximate")
for _,id in ipairs({32272,33690,35715,281403,344587}) do
    assert(WG:ResolveDestination(keys["s:"..id]).precision=="approximate")
end
for _,id in ipairs({3563,3565,11418,11419}) do
    assert(not WG:ResolveDestination(keys["s:"..id]),"phase-dependent teleport must not show a fixed point")
end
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
local names={[37]="Elwynn Forest",[84]="Stormwind City",[85]="Orgrimmar",[500]="Bizmo's Brawlpub",[503]="Brawl'gar Arena",[2214]="The Ringing Deeps",[999]="Other Zone"}
function WG:MapInfo(id) return names[id] and {name=names[id],mapID=id} or nil end
local function check(e,top,bottom)
    local a,b=WG:DestinationLabels(e)
    assert(a==top and b==bottom,("unexpected labels: %s / %s"):format(tostring(a),tostring(b)))
end
-- Names come from the game client, not hardcoded English UI strings.
check({spell=3561,zone=84,zoneName="Stormwind City"},"Elwynn Forest","Stormwind City")
check({item=144391,zone=500,zoneName="Bizmo's Brawlpub"},"Stormwind City","Bizmo's Brawlpub")
check({item=144392,zone=503,zoneName="Brawl'gar Arena"},"Orgrimmar","Brawl'gar Arena")
assert(WG:ResolveDestination(keys["i:144391"]).mapID==500)
assert(WG:ResolveDestination(keys["i:144392"]).mapID==503)
C_Spell.GetSpellDescription=function() return "Teleport to the entrance to Stonevault." end
check({spell=445269,zone=2214,zoneName="The Ringing Deeps",dungeon=true},"The Ringing Deeps","Stonevault")
check({spell=1,zone=999,zoneName="Other Zone"},"Other Zone",nil)
local saved=WG.Name
WG.Name=function() return "Wormhole" end
-- Variable destinations retain their source name, not a fictional place.
-- Core uses the existing locale table (empty in the original mock).
check({toy=1,variable=true,zoneName="Other Zone"},WG.L.VARIABLE,"Wormhole")
WG.Name=saved
-- Midnight portal names are resolved by instance/map IDs even when the
-- spell descriptions are generic, not loaded, or in a different locale.
local murder,vale=keys["s:1286809"],keys["s:1286801"]
assert(murder.zone==2393 and murder.dungeonMap==2433 and murder.dungeonInstance==2813)
assert(vale.zone==2413 and vale.dungeonMap==2500 and vale.dungeonInstance==2859)
names[2395]="Bosque Canción Eterna"; names[2393]="Ciudad de Lunargenta"
names[2413]="Harandar"; names[2433]="El Frontal de la Muerte"; names[2500]="El Valle Cegador"
murder.zoneName=names[2393]; vale.zoneName=names[2413]
C_Spell.GetSpellDescription=function() return nil end
check(murder,"Bosque Canción Eterna","El Frontal de la Muerte")
check(vale,"Harandar","El Valle Cegador")
-- The native journal name takes priority over an interior map/floor name.
C_EncounterJournal.GetInstanceForGameMap=function(id) return ({[2813]=1001,[2859]=1002})[id] end
EJ_GetInstanceInfo=function(id) return ({[1001]="Murder Row",[1002]="The Blinding Vale"})[id] end
names[2433]="Interior"; names[2500]="Floor"
check(murder,"Bosque Canción Eterna","Murder Row")
check(vale,"Harandar","The Blinding Vale")
-- Journal matching does not rely on the spell text when the ID is known.
WG.journalEntrancesCache=nil
C_EncounterJournal.GetDungeonEntrancesForMap=function() return {
    {name="Unrelated",journalInstanceID=999,position=pos(.1,.2)},
    {name="Murder Row",journalInstanceID=1001,position=pos(.5,.6)},
} end
assert(WG:MatchDungeonEntrance(murder).journalInstanceID==1001)
EJ_GetInstanceInfo=nil
C_EncounterJournal.GetInstanceForGameMap=nil
WG.journalEntrancesCache=nil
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
            rim={SetAlpha=function() error("Static marker must not change opacity during refresh") end},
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
-- Hiding the icon removes only our pin, not the current preview or return map.
WG.db={previewMapIcon=false,previewWaypoint=true}
function InCombatLockdown() return false end
WorldMapFrame.SetMapID=function(_,id) mapID=id end
C_Map.CanSetUserWaypointOnMap=function() error("Waygate must not query or create waypoints") end
C_Map.GetUserWaypoint=function() error("Waygate must not touch existing waypoints") end
C_Map.SetUserWaypoint=function() error("Waygate must not create waypoints") end
local originalResolver=WG.ResolveDestination
WG.ResolveDestination=function() return {mapID=542,x=.3557,y=.3349,precision="approximate"} end
mapID=84
WG:ShowDestination({destinationName="Test"})
assert(mapID==542 and WG.previewDestination and WG.previewPreviousMap==84)
assert(not activePin and acquired==3)
WG.db.previewMapIcon=true
WG:UpdateDestinationPin()
assert(acquired==4 and activePin)
WG.db.previewMapIcon=false
WG:UpdateDestinationPin()
assert(not activePin and WG.previewDestination and WG.previewPreviousMap==84)
WG:UpdateDestinationPin()
assert(acquired==4,"hidden icon must not be recreated by refresh")
WG:ReturnFromDestination()
assert(mapID==84 and not WG.previewDestination and not WG.previewPin)
WG.ResolveDestination=originalResolver
WG.db={}
C_Map.CanSetUserWaypointOnMap=nil
C_Map.GetUserWaypoint=nil
C_Map.SetUserWaypoint=nil
print("Waygate native map pin lifecycle tests passed")

-- The portal protrudes beyond its circular precision medallion.
local mock={}
local function texture()
    return {
        SetSize=function(self,w,h) self.width=w; self.height=h end,
        SetPoint=function() end,
        SetTexture=function(self,path) self.path=path end,
        SetAlpha=function(self,alpha) self.alpha=alpha end,
    }
end
function mock:UseFrameLevelType(kind) assert(kind=="PIN_FRAME_LEVEL_TOPMOST") end
function mock:SetIgnoreGlobalPinScale() end
function mock:SetScalingLimits() end
function mock:SetSize(w,h) self.width=w; self.height=h end
function mock:CreateTexture() return texture() end
function mock:SetAlpha() end
function mock:SetPosition() end
WaygateDestinationPinMixin.OnLoad(mock)
assert(mock.width==22 and mock.height==22)
assert(mock.rim.width==19 and mock.icon.width==26)
WaygateDestinationPinMixin.OnAcquired(mock,{x=.35,y=.33,precision="approximate"})
assert(mock.rim.path:find("WaygatePinApproximate.tga",1,true))
WaygateDestinationPinMixin.OnAcquired(mock,{x=.35,y=.33,precision="observed"})
assert(mock.rim.path:find("WaygatePinObserved.tga",1,true))
assert(mock.rim.alpha==1,"Precision medallion must remain fully opaque")
for _,name in ipairs({"WaygatePinApproximate.tga","WaygatePinObserved.tga"}) do
    local file=assert(io.open("Art/"..name,"rb"))
    local bytes=file:read("*a"); file:close()
    assert(#bytes==18+64*64*4 and bytes:byte(3)==2 and bytes:byte(17)==32)
    assert(bytes:byte(22)==0,"marker texture corners must be transparent")
end
print("Waygate compact marker appearance tests passed")

-- Arrival retries are scoped to one cast and one observation.
-- Loading Core above resets db; simulate startup before testing learning again.
WG.db={}
local callbacks={}
C_Timer={After=function(delay,fn) callbacks[#callbacks+1]={delay=delay,fn=fn} end}
C_Map.GetBestMapForUnit=function() return 85 end
WG:BeginArrivalObservation(mage)
local observation=WG.pendingArrival
WG:ArrivalEvent("UNIT_SPELLCAST_SENT","player","cast-1",3561)
WG:ArrivalEvent("UNIT_SPELLCAST_SUCCEEDED","player","cast-2",3561)
assert(not observation.success,"unrelated cast must not be accepted")
WG:ArrivalEvent("UNIT_SPELLCAST_FAILED","player","cast-2",3561)
assert(WG.pendingArrival==observation,"unrelated failure must not cancel")
WG:ArrivalEvent("UNIT_SPELLCAST_SUCCEEDED","player","cast-1",3561)
WG:ArrivalEvent("ZONE_CHANGED_NEW_AREA")
WG:ArrivalEvent("PLAYER_ENTERING_WORLD",false,false)
assert(#callbacks==5,"one expiry and one set of four retries")
local old=callbacks[1].fn
WG:BeginArrivalObservation(mage)
local nextObservation=WG.pendingArrival
old()
assert(WG.pendingArrival==nextObservation,"old expiry must not clear a new observation")
callbacks[#callbacks].fn()
assert(not WG.pendingArrival,"abandoned observation expires")
-- Preview polling runs at most once per 250 ms, not every frame.
local update,checks
WG.previewMap=nil
local map={HookScript=function(_,event,fn) if event=="OnUpdate" then update=fn end end}
WG:AttachPreviewMap(map)
WG.previewDestination={}
checks=0
WG.UpdateDestinationPin=function() checks=checks+1 end
for i=1,16 do update(map,1/16) end
assert(checks==4,"marker recovery should be throttled")
WG.previewDestination=nil
update(map,1)
assert(checks==4,"no marker recovery when no preview is active")
print("Waygate arrival and preview scheduling tests passed")

-- Housing map data has actual plot coordinates, not arbitrary player positions.
WG.db={}
names[2352]="Neighborhood A"; names[2351]="Neighborhood B"
local homeA={housing=true,houseGUID="house-a",neighborhoodGUID="area-a",plotID=3}
local homeB={housing=true,houseGUID="house-b",neighborhoodGUID="area-b",plotID=3}
local back={housing=true,housingReturn=true}
WG.ownedHouses={homeA,homeB}
local neighborhood="area-a"
local outdoor=true
local currentMap=2352
local plotData={{plotID=3,mapPosition=pos(.21,.42)}}
C_Housing={
    GetCurrentNeighborhoodGUID=function() return neighborhood end,
    IsOnNeighborhoodMap=function() return outdoor end,
    GetUIMapIDForNeighborhood=function(guid) return guid=="area-a" and 2352 or 2351 end,
}
C_HousingNeighborhood={GetNeighborhoodMapData=function() return plotData end}
C_Map.GetBestMapForUnit=function() return currentMap end
assert(WG:FixedDestination(homeA) and WG:ResolveDestination(homeA).precision=="zone")
assert(not WG:FixedDestination(back) and not WG:ResolveDestination(back))
WG:LearnHousingLocations()
local learned=WG:ResolveDestination(homeA)
assert(learned.precision=="plot" and learned.mapID==2352 and learned.x==.21 and learned.y==.42)
assert(WG:ResolveDestination(homeB).precision=="zone","same plot number in another neighborhood is not a match")
neighborhood="area-b"; currentMap=2351
plotData={{plotID=3,mapPosition=pos(.61,.72)}}
WG.db.previewLearn=false
WG:LearnHousingLocations()
assert(WG:ResolveDestination(homeB).precision=="zone","learning preference")
WG.db.previewLearn=true; outdoor=false
WG:LearnHousingLocations()
assert(WG:ResolveDestination(homeB).precision=="zone","never use an interior")
outdoor=true; currentMap=2352
WG:LearnHousingLocations()
assert(WG:ResolveDestination(homeB).precision=="zone","reject mismatched map")
currentMap=2351
plotData={{plotID=3,mapPosition=pos(0,0)}}
WG:LearnHousingLocations()
assert(WG:ResolveDestination(homeB).precision=="zone","reject invalid position")
plotData={{plotID=3,mapPosition=pos(.61,.72)},{plotID=3,mapPosition=pos(.1,.2)}}
WG:LearnHousingLocations()
assert(WG:ResolveDestination(homeB).precision=="zone","reject duplicate plot")
plotData={{plotID=3,mapPosition=pos(.61,.72)}}
WG:LearnHousingLocations()
assert(WG:ResolveDestination(homeB).x==.61)
function UnitGUID() return "Player-other" end
assert(WG:ResolveDestination(homeA).x==.21,"account-wide coordinates")
assert(not WG:ArrivalExport():find("house-a",1,true),"never export housing IDs")
local moved={housing=true,houseGUID="house-a",neighborhoodGUID="area-a",plotID=4}
assert(WG:ResolveDestination(moved).precision=="zone","old coordinates cannot survive a move")
WG:PruneHousingLocations({moved})
assert(next(WG.db.housingLocations)==nil,"prune moved and relinquished houses")
print("Waygate housing location learning tests passed")
