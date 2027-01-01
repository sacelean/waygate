local name, TC = ...
local L = TC.L or {OTHER="Otros destinos",HOME_GROUP="Piedras de hogar",VARIABLE="Destino variable",UNCLASSIFIED="Destino sin clasificar",MAP="Mapa",OTHER_LOC="Otras ubicaciones",HOME="Piedra de hogar",TOY="Juguete",ITEM="Objeto",SPELL="Hechizo"}
TC.db = nil
local defaults = { favorites={}, collapsed={}, ignored={}, hideMissing=false, showTooltips=true }
local function startup()
    WaygateDB = WaygateDB or {}
    TC.db = WaygateDB
    -- Discard retired preferences without touching the player's own waypoints.
    TC.db.previewPulse=nil
    TC.db.previewWaypoint=nil
    for key,value in pairs(defaults) do
        if TC.db[key] == nil then TC.db[key] = type(value)=="table" and {} or value end
    end
    TC.candidates=TC.entries
    -- Mount the map tab independently from discovery. A scan failure must
    -- never prevent the map interface from being initialized.
    TC:WatchWorldMap()
    TC:AttachIntegration()
    if TC.InitializeArrivalLearning then TC:InitializeArrivalLearning() end
    TC:ScheduleDiscovery()
end

TC.event = CreateFrame("Frame")
-- Some optional events change between Retail client builds.
-- An unsupported event must not abort loading the entire addon.
local optionalEvents={
    "SPELLS_CHANGED", "BAG_UPDATE_DELAYED", "TOYS_UPDATED",
    "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "PLAYERBANKSLOTS_CHANGED",
    "PLAYER_ACCOUNT_BANK_TAB_SLOTS_CHANGED", "MAIL_SHOW", "MAIL_INBOX_UPDATE", "MAIL_CLOSED",
    "PLAYER_EQUIPMENT_CHANGED", "LEARNED_SPELL_IN_TAB", "SPELL_TEXT_UPDATE",
    "PLAYER_SPECIALIZATION_CHANGED", "SKILL_LINES_CHANGED",
    "TRADE_SKILL_LIST_UPDATE", "NEW_TOY_ADDED",
    "ACHIEVEMENT_EARNED", "UPDATE_FACTION", "GET_ITEM_INFO_RECEIVED",
    "PLAYER_HOUSE_LIST_UPDATED", "HOUSE_INFO_UPDATED", "HOUSING_SERVICES_AVAILABILITY_UPDATED",
    "CURRENT_HOUSE_INFO_UPDATED", "CURRENT_HOUSE_INFO_RECIEVED", "ZONE_CHANGED_NEW_AREA",
    "NEIGHBORHOOD_MAP_DATA_UPDATED", "NEIGHBORHOOD_INFO_UPDATED"
}
TC.event:RegisterEvent("ADDON_LOADED")
TC.event:RegisterEvent("PLAYER_ENTERING_WORLD")
TC.event:RegisterEvent("PLAYER_REGEN_ENABLED")
for _,event in ipairs(optionalEvents) do
    local isValid=not C_EventUtils or not C_EventUtils.IsEventValid
        or C_EventUtils.IsEventValid(event)
    if isValid then
        pcall(TC.event.RegisterEvent,TC.event,event)
    end
end

-- Map loading can be lazy, and Blizzard_WorldMap may already be loaded
-- before Waygate registers ADDON_LOADED. Bind to the actual map frame too.
function TC:WatchWorldMap()
    local map=WorldMapFrame
    if not map or self.mapWatchFrame==map then return end
    self.mapWatchFrame=map
    map:HookScript("OnShow",function()
        TC:AttachIntegration()
    end)
end
TC.event:SetScript("OnEvent",function(_,event,arg,success)
    if event=="ADDON_LOADED" then
        if arg==name then startup()
        elseif TC.db and arg=="Blizzard_WorldMap" then
            TC:WatchWorldMap()
            TC:AttachIntegration()
        end
        return
    end
    if not TC.db then return end
    if event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_REGEN_ENABLED" then
        TC:WatchWorldMap()
        TC:AttachIntegration()
    end
    -- Only inventory, spells or toys affected by the event need rescanning.
    if event=="PLAYER_HOUSE_LIST_UPDATED" then
        if TC.ReceiveHousing then TC:ReceiveHousing(arg) end
    elseif event=="HOUSE_INFO_UPDATED" or event=="HOUSING_SERVICES_AVAILABILITY_UPDATED" then
        TC:ScheduleDiscovery()
    elseif event=="CURRENT_HOUSE_INFO_UPDATED" or event=="CURRENT_HOUSE_INFO_RECIEVED"
        or event=="ZONE_CHANGED_NEW_AREA" or event=="NEIGHBORHOOD_MAP_DATA_UPDATED"
        or event=="NEIGHBORHOOD_INFO_UPDATED" then
        TC:ScheduleDiscovery("housing")
    elseif event=="GET_ITEM_INFO_RECEIVED" then
        local id=arg
        if success==false or not id or not ((TC.observedItems and TC.observedItems[id]) or
            (TC.requestedItemNames and TC.requestedItemNames[id])) then return end
        if TC.requestedDiscoveryItems then TC.requestedDiscoveryItems[id]=nil end
        TC.itemInfoSeen=TC.itemInfoSeen or {}
        if TC.itemInfoSeen[id] then return end
        TC.itemInfoSeen[id]=true
        TC:ScheduleDiscovery("items")
    elseif event=="BANKFRAME_OPENED" or event=="BANKFRAME_CLOSED" or event=="PLAYERBANKSLOTS_CHANGED"
        or event=="PLAYER_ACCOUNT_BANK_TAB_SLOTS_CHANGED" or event=="MAIL_SHOW" or event=="MAIL_INBOX_UPDATE" or event=="MAIL_CLOSED" then
        TC:ScheduleDiscovery("inventory")
    elseif event=="BAG_UPDATE_DELAYED" or event=="PLAYER_EQUIPMENT_CHANGED" then
        TC:ScheduleDiscovery("items")
    elseif event=="TOYS_UPDATED" or event=="NEW_TOY_ADDED" then
        TC:ScheduleDiscovery("toys")
    elseif event=="PLAYER_REGEN_ENABLED" then
        if TC.discoveryDeferred then TC:ScheduleDiscovery("resume") end
    elseif event=="PLAYER_ENTERING_WORLD" then
        TC.journalEntrancesCache=nil
        TC:ScheduleDiscovery()
    elseif event=="SKILL_LINES_CHANGED" or event=="TRADE_SKILL_LIST_UPDATE"
        or event=="UPDATE_FACTION" or event=="ACHIEVEMENT_EARNED" then
        if event=="UPDATE_FACTION" then
            TC:ScheduleDiscovery()
        else
            TC:ScheduleDiscovery("spells")
            TC:ScheduleDiscovery("toys")
        end
    else
        TC:ScheduleDiscovery("spells")
    end
end)

function TC:Key(e)
    if e.housing then return e.housingReturn and "housing:return" or ("housing:"..e.houseGUID) end
    if e.hearthstoneGroup then return "h:hearthstone" end
    return (e.spell and "s:" .. e.spell) or (e.toy and "t:" .. e.toy) or ("i:" .. e.item)
end
-- Entries are materialized only after the character actually learns or owns them.
function TC:IsAvailable(e)
    return e and e.available == true
end
function TC:MapInfo(id)
    if not id or not C_Map or not C_Map.GetMapInfo then return nil end
    self.mapInfoCache=self.mapInfoCache or {}
    local info=self.mapInfoCache[id]
    if not info then
        info=C_Map.GetMapInfo(id)
        if info and info.name and info.name~="" then self.mapInfoCache[id]=info end
    end
    return info
end
function TC:Location(e)
    if e.housing then
        local group=L.HOUSING_GROUP or "Housing"
        return "housing",group,e.neighborhoodName and e.neighborhoodName~="" and e.neighborhoodName or group
    end
    if e.home then return "~", L.OTHER, L.HOME_GROUP end
    if e.continentMap then
        local continent=self:MapInfo(e.continentMap)
        return tostring(e.continentMap), continent and continent.name or L.OTHER, L.VARIABLE
    end
    if not e.zone then return "~", L.OTHER, L.UNCLASSIFIED end
    local info = self:MapInfo(e.zone)
    local zoneName = (info and info.name) or (L.MAP.." "..e.zone)
    local curr, continent = info, nil
    for i=1,16 do
        if not curr then break end
        if curr.mapType == Enum.UIMapType.Continent then continent = curr; break end
        if not curr.parentMapID or curr.parentMapID == 0 or curr.parentMapID == curr.mapID then break end
        curr = self:MapInfo(curr.parentMapID)
    end
    local continentName = continent and continent.name or L.OTHER_LOC
    return tostring(continent and continent.mapID or "other"), continentName, zoneName
end
function TC:Name(e)
    if e.housing then
        if e.housingReturn then return L.HOUSING_RETURN or "Return to previous location" end
        if e.houseName and e.houseName~="" then return e.houseName end
        return (L.HOUSING_PLOT or "Plot %d"):format(e.plotID)
    end
    if e.hearthstoneGroup then
        local name=C_Item and C_Item.GetItemInfo and C_Item.GetItemInfo(6948)
        return name or L.HOME
    end
    if e.spell and C_Spell and C_Spell.GetSpellInfo then
        local info = C_Spell.GetSpellInfo(e.spell)
        if info and info.name then return info.name end
    end
    local id = e.toy or e.item
    if e.toy and C_ToyBox and C_ToyBox.GetToyInfo then
        local _,toyName=C_ToyBox.GetToyInfo(id)
        if toyName and toyName~="" then return toyName end
    end
    if id then
        local n = C_Item and C_Item.GetItemInfo and C_Item.GetItemInfo(id)
        if n then return n end
        if C_Item and C_Item.RequestLoadItemDataByID then
            self.requestedItemNames=self.requestedItemNames or {}
            if not self.requestedItemNames[id] then
                self.requestedItemNames[id]=true
                C_Item.RequestLoadItemDataByID(id)
            end
        end
    end
    return (e.toy and L.TOY or e.item and L.ITEM or L.SPELL) .. " #" .. (id or e.spell)
end
function TC:Icon(e)
    if e.housing then
        return C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(1233637) or 134414
    end
    if e.hearthstoneGroup then
        return C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(6948) or 134414
    end
    if e.spell and C_Spell and C_Spell.GetSpellInfo then
        local info=C_Spell.GetSpellInfo(e.spell); if info and info.iconID then return info.iconID end
    end
    local id=e.toy or e.item
    if e.toy and C_ToyBox and C_ToyBox.GetToyInfo then
        local _,_,icon=C_ToyBox.GetToyInfo(id)
        if icon then return icon end
    end
    if id and C_Item and C_Item.GetItemIconByID then return C_Item.GetItemIconByID(id) end
    return 134400
end
-- Presentation only: cities often have their own UI map rather than
-- being children of the surrounding zone. Never change the arrival map.
-- Map identifiers: https://warcraft.wiki.gg/wiki/UiMapID
local cityRegions={
    [84]=37, [85]=1, [87]=27, [88]=7, [89]=57, [90]=18,
    [103]=97, [110]=94, [125]=127, [627]=619,
    [1161]=895, [1165]=862, [1670]=1550, [2112]=2025,
    [2339]=2248, [2393]=2395, [2605]=2395,
    [500]=84, [503]=85, -- Bizmo's Brawlpub / Brawl'gar Arena
}
function TC:DestinationLabels(e)
    if e.housing then
        if e.housingReturn then return self:Name(e),nil end
        return e.zoneName,self:Name(e)
    end
    local zone=e.zoneName or L.UNCLASSIFIED
    if e.home or e.hearthstoneGroup then return L.HOME_GROUP,e.displayName or self:Name(e) end
    if e.variable or e.continentMap then return L.VARIABLE,e.displayName or self:Name(e) end
    if not e.zone then return L.UNCLASSIFIED,e.displayName or self:Name(e) end
    local place=self.DungeonDestinationName and self:DungeonDestinationName(e)
    local dungeon=e.dungeonMap and self:MapInfo(e.dungeonMap)
    place=place or (dungeon and dungeon.name)
    if not place and e.dungeon then
        if self.MatchDungeonEntrance then
            local entrance=self:MatchDungeonEntrance(e)
            place=entrance and entrance.name
        end
        -- A learned spell may be available before the journal entry is
        -- discovered. Keep its localized name rather than invent a place.
        if not place or place=="" then place=e.displayName or self:Name(e) end
    end
    local region=cityRegions[e.zone] and self:MapInfo(cityRegions[e.zone])
    if region and region.name and region.name~="" and region.name~=zone then
        return region.name,place or zone
    end
    -- For a known sublocation, show the localized name from the client.
    local sub=e.destinationMap and self:MapInfo(e.destinationMap)
    if not place and sub and sub.name~=zone then place=sub.name end
    -- A zone-only entry has no documented more specific place.
    return zone,place~=zone and place or nil
end
function TC:PrepareEntries()
    for _,e in ipairs(self.entries) do
        e.key=self:Key(e)
        e.displayName=self:Name(e)
        e.displayIcon=self:Icon(e)
        e.continentKey,e.continent,e.zoneName=self:Location(e)
        e.displayZone,e.displayPlace=self:DestinationLabels(e)
        e.destinationName=e.displayPlace or e.zoneName
    end
end
function TC:Cooldown(e)
    if e.housing then
        if not e.housingReturn and C_Housing and C_Housing.GetVisitCooldownInfo then
            local cd=C_Housing.GetVisitCooldownInfo()
            if cd then return cd.startTime,cd.duration,cd.modRate end
        end
        return
    end
    if e.hearthstoneGroup then
        e=e.activeVariant or (e.variants and e.variants[1])
        if not e then return end
    end
    if e.spell and C_Spell and C_Spell.GetSpellCooldown then
        local cd=C_Spell.GetSpellCooldown(e.spell)
        if cd then return cd.startTime,cd.duration,cd.modRate end
    else
        local id=e.toy or e.item
        local slot=not e.toy and self.TeleportEquipmentSlot and self:TeleportEquipmentSlot(e)
        if slot and GetInventoryItemCooldown then
            local start,duration=GetInventoryItemCooldown("player",slot)
            return start,duration,1
        end
        if id and C_Item and C_Item.GetItemCooldown then
            local start,duration=C_Item.GetItemCooldown(id)
            return start,duration,1
        end
    end
end

function TC:RemainingFromCooldown(start,duration,rate)
    if issecretvalue and (issecretvalue(start) or issecretvalue(duration) or issecretvalue(rate)) then return nil end
    if type(start)~="number" or type(duration)~="number" then return nil end
    if start<=0 or duration<=1.5 then return 0 end
    return math.max(0,start+duration-GetTime())
end
function TC:Remaining(e)
    return self:RemainingFromCooldown(self:Cooldown(e))
end
function TC:FormatRemaining(seconds)
    if not seconds or seconds<=0 then return "" end
    seconds=math.ceil(seconds)
    if seconds>=3600 then return string.format("%d:%02d:%02d",math.floor(seconds/3600),math.floor(seconds/60)%60,seconds%60) end
    return string.format("%d:%02d",math.floor(seconds/60),seconds%60)
end
