local name, TC = ...
TC.db = nil
local defaults = { favorites={}, collapsed={}, hideMissing=false, showTooltips=true }
local function startup()
    WaygateDB = WaygateDB or {}
    TC.db = WaygateDB
    for key,value in pairs(defaults) do
        if TC.db[key] == nil then TC.db[key] = type(value)=="table" and {} or value end
    end
    TC.candidates=TC.entries
    TC:DiscoverTeleports()
    TC:AttachIntegration()
end

TC.event = CreateFrame("Frame")
for _,event in ipairs({
    "ADDON_LOADED", "PLAYER_ENTERING_WORLD", "SPELLS_CHANGED",
    "BAG_UPDATE_DELAYED", "TOYS_UPDATED", "PLAYER_REGEN_ENABLED",
    "PLAYER_EQUIPMENT_CHANGED", "LEARNED_SPELL_IN_TAB", "SPELL_TEXT_UPDATE",
    "PLAYER_SPECIALIZATION_CHANGED", "SKILL_LINES_CHANGED",
    "TRADE_SKILL_LIST_UPDATE", "NEW_TOY_ADDED",
    "ACHIEVEMENT_EARNED", "UPDATE_FACTION", "GET_ITEM_INFO_RECEIVED"
}) do
    TC.event:RegisterEvent(event)
end
TC.event:SetScript("OnEvent",function(_,event,arg)
    if event=="ADDON_LOADED" then
        if arg==name then startup()
        elseif TC.db and arg=="Blizzard_WorldMap" then TC:AttachIntegration() end
        return
    end
    if not TC.db then return end
    if event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_REGEN_ENABLED" then
        TC:AttachIntegration()
    end
    TC:ScheduleDiscovery()
end)

function TC:Key(e) return (e.spell and "s:" .. e.spell) or (e.toy and "t:" .. e.toy) or ("i:" .. e.item) end
-- Entries are materialized only after the character actually learns or owns them.
function TC:IsAvailable(e)
    return e and e.available == true
end
function TC:MapInfo(id)
    if not id or not C_Map or not C_Map.GetMapInfo then return nil end
    return C_Map.GetMapInfo(id)
end
function TC:Location(e)
    if e.home then return "~", "Otros destinos", "Piedras de hogar" end
    if e.continentMap then
        local continent=self:MapInfo(e.continentMap)
        return tostring(e.continentMap), continent and continent.name or "Otros destinos", "Destino variable"
    end
    if not e.zone then return "~", "Otros destinos", "Destino sin clasificar" end
    local info = self:MapInfo(e.zone)
    local zoneName = (info and info.name) or ("Mapa "..e.zone)
    local curr, continent = info, nil
    for i=1,16 do
        if not curr then break end
        if curr.mapType == Enum.UIMapType.Continent then continent = curr; break end
        if not curr.parentMapID or curr.parentMapID == 0 or curr.parentMapID == curr.mapID then break end
        curr = self:MapInfo(curr.parentMapID)
    end
    local continentName = continent and continent.name or "Otras ubicaciones"
    return tostring(continent and continent.mapID or "other"), continentName, zoneName
end
function TC:Name(e)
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
        if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
    end
    return (e.toy and "Juguete" or e.item and "Objeto" or "Hechizo") .. " #" .. (id or e.spell)
end
function TC:Icon(e)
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
function TC:PrepareEntries()
    for _,e in ipairs(self.entries) do
        e.key=self:Key(e)
        e.continentKey,e.continent,e.zoneName=self:Location(e)
    end
end
function TC:Cooldown(e)
    if e.spell and C_Spell and C_Spell.GetSpellCooldown then
        local cd=C_Spell.GetSpellCooldown(e.spell)
        if cd then return cd.startTime,cd.duration,cd.modRate end
    else
        local id=e.toy or e.item
        if id and C_Item and C_Item.GetItemCooldown then
            local start,duration=C_Item.GetItemCooldown(id)
            return start,duration,1
        end
    end
end
