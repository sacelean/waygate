local _, WG = ...
local L = WG.L
-- Entrance coordinates are normalized (0..1), NOT measured arrival points.
-- Each fallback is keyed by the actual travel spell, never just the zone.
local guide="https://www.wowhead.com/guide/the-war-within/dungeons/"
WG.arrivalCatalog = {
    ["s:445269"]={mapID=2214,x=.468,y=.094,source=guide.."the-stonevault-overview"},
    ["s:445416"]={mapID=2255,x=.4681,y=.6900,source="https://www.wowhead.com/zone=14979/city-of-threads"},
    ["s:445417"]={mapID=2255,x=.494,y=.808,source=guide.."ara-kara-city-of-echoes-overview"},
    ["s:445414"]={mapID=2215,x=.547,y=.627,source=guide.."the-dawnbreaker-overview"},
    ["s:445440"]={mapID=2248,x=.759,y=.446,source=guide.."cinderbrew-meadery-overview"},
    ["s:445443"]={mapID=2339,x=.315,y=.355,source=guide.."the-rookery-overview"},
    ["s:445444"]={mapID=2215,x=.420,y=.500,source=guide.."priory-of-the-sacred-flame-overview"},
    ["s:445441"]={mapID=2214,x=.55,y=.21,source="https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974"},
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
    return e and not e.variable and not e.continentMap and not e.home
        and not e.hearthstoneGroup and validMap(e.zone)
end
local function position(p)
    if not p or not ordinary(p) or not p.GetXY then return end
    local x,y=p:GetXY()
    if validPosition(x,y) then return x,y end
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
-- Match an explicit journal ID, a dungeon map, or the localized dungeon
-- name in the spell description. Never select an entrance by zone alone.
function WG:JournalArrival(e)
    if not e.dungeon or not C_EncounterJournal or not C_EncounterJournal.GetDungeonEntrancesForMap then return end
    local ok,entrances=pcall(C_EncounterJournal.GetDungeonEntrancesForMap,e.zone)
    if not ok or not entrances then return end
    local desc=e.spell and C_Spell and C_Spell.GetSpellDescription and C_Spell.GetSpellDescription(e.spell)
    local dungeon=e.dungeonMap and self:MapInfo(e.dungeonMap)
    local match
    for _,p in ipairs(entrances) do
        local name=p.name
        local matches
        if e.journalInstanceID then
            matches=p.journalInstanceID==e.journalInstanceID
        elseif dungeon and dungeon.name then
            matches=name==dungeon.name
        elseif ordinary(desc) and type(desc)=="string" and type(name)=="string" and name~="" then
            matches=desc:find(name,1,true)~=nil
        end
        if matches then
            -- Ambiguous descriptions/duplicate entrances cannot be resolved.
            if match then return end
            match=p
        end
    end
    if match then
        local x,y=position(match.position)
        if x then return {mapID=e.zone,x=x,y=y,precision="approximate",source="Blizzard"} end
    end
end
function WG:ResolveDestination(e)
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
    return d.precision=="observed" and L.PREVIEW_OBSERVED
        or d.precision=="approximate" and L.PREVIEW_APPROX or L.PREVIEW_ZONE
end
function WG:PreviewOption(key)
    return self.db and self.db[key]~=false
end
function WG:ClearDestinationPreview()
    self.previewDestination=nil
    self.previewPreviousMap=nil
    if self.previewPin then self.previewPin:Hide() end
    if self.previewBack then self.previewBack:Disable() end
    if self.previewStatus then self.previewStatus:SetText("") end
end
function WG:UpdateDestinationPin()
    local map=WorldMapFrame
    local d=self.previewDestination
    local pin=self.previewPin
    if not d or not map or not map:IsShown() or map:GetMapID()~=d.mapID or not d.x then
        if pin then pin:Hide() end
        return
    end
    local canvas=map.GetCanvas and map:GetCanvas()
    if not canvas then return end
    if not pin then
        pin=CreateFrame("Frame",nil,canvas)
        pin:SetSize(28,28)
        pin:SetFrameLevel(canvas:GetFrameLevel()+30)
        pin:EnableMouse(true)
        if pin.SetMouseClickEnabled then pin:SetMouseClickEnabled(false) end
        local icon=pin:CreateTexture(nil,"OVERLAY")
        icon:SetAllPoints()
        icon:SetTexture("Interface\\AddOns\\Waygate\\Art\\WaygateIcon.tga")
        pin.icon=icon
        pin:SetScript("OnEnter",function(f)
            local target=WG.previewDestination
            if not target then return end
            GameTooltip:SetOwner(f,"ANCHOR_RIGHT")
            GameTooltip:SetText(target.name)
            GameTooltip:AddLine(WG:PreviewPrecision(target),1,1,1,true)
            GameTooltip:AddLine(("%.1f, %.1f"):format(target.x*100,target.y*100))
            GameTooltip:Show()
        end)
        pin:SetScript("OnLeave",function() GameTooltip:Hide() end)
        self.previewPin=pin
    end
    local width,height=canvas:GetSize()
    local scale=map.GetGlobalPinScale and map:GetGlobalPinScale() or 1
    if not number(scale) or scale<=0 then scale=1 end
    pin:SetScale(scale)
    pin:ClearAllPoints()
    pin:SetPoint("CENTER",canvas,"TOPLEFT",width*d.x/scale,-height*d.y/scale)
    if d.precision=="observed" then pin.icon:SetVertexColor(.85,.55,1)
    else pin.icon:SetVertexColor(1,.82,.3) end
    pin:SetAlpha(self:PreviewOption("previewPulse") and (.85+.15*math.sin(GetTime()*5)) or 1)
    pin:Show()
end
function WG:ShowDestination(e)
    if InCombatLockdown() then return end
    local d=self:ResolveDestination(e)
    if not d then return end
    local map=WorldMapFrame
    if not map or not map.SetMapID or not map.GetMapID then return end
    local previous=self.previewPreviousMap or map:GetMapID()
    self.previewDestination=nil
    if self.previewPin then self.previewPin:Hide() end
    local ok=pcall(map.SetMapID,map,d.mapID)
    if not ok or map:GetMapID()~=d.mapID then
        self:ClearDestinationPreview()
        return
    end
    d.name=e.destinationName or self:Name(e)
    self.previewDestination=d
    self.previewPreviousMap=previous
    if self.previewBack then self.previewBack:Enable() end
    if self.previewStatus then self.previewStatus:SetText(self:PreviewPrecision(d)) end
    self:UpdateDestinationPin()
    -- Optional, explicit opt-in; never replace the player's existing waypoint.
    if self.db.previewWaypoint==true and d.x and C_Map.CanSetUserWaypointOnMap
        and C_Map.GetUserWaypoint and C_Map.SetUserWaypoint and UiMapPoint
        and not C_Map.GetUserWaypoint() and C_Map.CanSetUserWaypointOnMap(d.mapID) then
        pcall(C_Map.SetUserWaypoint,UiMapPoint.CreateFromCoordinates(d.mapID,d.x,d.y))
    end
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
    -- The overlay belongs to the canvas, so zoom/pan follow it naturally.
    -- Refresh positioning only while a preview is active.
    map:HookScript("OnUpdate",function()
        if WG.previewDestination then WG:UpdateDestinationPin() end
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
        local info=C_Map.GetMapInfo(id)
        if not info or not validMap(info.parentMapID) or info.parentMapID==id then return end
        id=info.parentMapID
    end
end
function WG:BeginArrivalObservation(e)
    self.pendingArrival=nil
    if not self:PreviewOption("previewLearn") or not self:FixedDestination(e) or not characterKey() then return end
    local spell=e.spell
    if not spell and C_Item and C_Item.GetItemSpell then
        local _,id=C_Item.GetItemSpell(e.item or e.toy)
        spell=id
    end
    if not validMap(spell) then return end
    local x,y=currentPosition(e.zone)
    self.pendingArrival={key=self:Key(e),mapID=e.zone,spell=spell,x=x,y=y,expires=GetTime()+30}
end
function WG:TryArrivalObservation(p)
    if self.pendingArrival~=p then return end
    if GetTime()>p.expires then self.pendingArrival=nil; return end
    if not p.success or not p.transition or math.abs(p.success-p.transition)>5 then return end
    local x,y=currentPosition(p.mapID)
    if not x or (GetUnitSpeed and GetUnitSpeed("player")>0) then return end
    if p.x and (math.abs(x-p.x)+math.abs(y-p.y)<.08) then return end
    local store=self:ArrivalStore(true)
    if store then
        store[p.key]={mapID=p.mapID,x=x,y=y}
        self.pendingArrival=nil
    end
end
function WG:ArrivalEvent(event,unit,castGUID,spellID)
    local p=self.pendingArrival
    if not p then return end
    if GetTime()>p.expires then self.pendingArrival=nil; return end
    if event=="UNIT_SPELLCAST_SUCCEEDED" then
        if unit~="player" or not ordinary(spellID) or spellID~=p.spell then return end
        p.success=GetTime()
    elseif event=="UNIT_SPELLCAST_FAILED" or event=="UNIT_SPELLCAST_INTERRUPTED" then
        if unit=="player" and ordinary(spellID) and spellID==p.spell then self.pendingArrival=nil end
        return
    elseif event=="PLAYER_ENTERING_WORLD" then
        if unit or castGUID then self.pendingArrival=nil; return end
        p.transition=GetTime()
    elseif event=="ZONE_CHANGED_NEW_AREA" then
        p.transition=GetTime()
    else return end
    if p.success and p.transition then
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
    for _,event in ipairs({"UNIT_SPELLCAST_SUCCEEDED","UNIT_SPELLCAST_FAILED","UNIT_SPELLCAST_INTERRUPTED","PLAYER_ENTERING_WORLD","ZONE_CHANGED_NEW_AREA"}) do
        pcall(f.RegisterEvent,f,event)
    end
    f:SetScript("OnEvent",function(_,...) WG:ArrivalEvent(...) end)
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
