local name, TC = ...
TC.db = nil
local defaults = { favorites={}, collapsed={}, hideMissing=false, showTooltips=true, showPVEButton=true, showMapButton=true, locked=false, pos=nil, scale=1 }
local function startup()
    if WaygateDB == nil and TeleportCompendiumDB ~= nil then
        WaygateDB = TeleportCompendiumDB -- migrate saved preferences from the previous name
    end
    WaygateDB = WaygateDB or {}
    TC.db = WaygateDB
    for k,v in pairs(defaults) do if TC.db[k] == nil then TC.db[k] = type(v)=="table" and {} or v end end
    TC:PrepareEntries()
    TC:InitializeUI()
end
TC.event = CreateFrame("Frame")
TC.event:RegisterEvent("ADDON_LOADED")
TC.event:RegisterEvent("PLAYER_ENTERING_WORLD")
TC.event:RegisterEvent("SPELLS_CHANGED")
TC.event:RegisterEvent("BAG_UPDATE_DELAYED")
TC.event:RegisterEvent("TOYS_UPDATED")
TC.event:RegisterEvent("PLAYER_REGEN_ENABLED")
TC.event:SetScript("OnEvent",function(_,event,arg)
    if event == "ADDON_LOADED" then
        if arg == name then startup() end
        if arg == "Blizzard_PVEFrame" or arg == "Blizzard_WorldMap" then TC:AttachIntegration() end
    elseif TC.db then
        if event == "PLAYER_REGEN_ENABLED" then
            TC:Refresh()
        elseif event == "PLAYER_ENTERING_WORLD" then
            TC:AttachIntegration()
            TC:Refresh()
        elseif event ~= "BAG_UPDATE_DELAYED" or (TC.frame and TC.frame:IsShown()) then
            TC:Refresh()
        end
    end
end)
function TC:Key(e) return (e.spell and "s:" .. e.spell) or (e.toy and "t:" .. e.toy) or ("i:" .. e.item) end
function TC:IsAvailable(e)
    if e.class and select(2,UnitClass("player")) ~= e.class then return false end
    if e.faction and UnitFactionGroup("player") ~= e.faction then return false end
    if e.item then return C_Item and C_Item.GetItemCount and C_Item.GetItemCount(e.item) > 0 end
    if e.toy then return PlayerHasToy and PlayerHasToy(e.toy) == true end
    if e.spell then
        if C_SpellBook and C_SpellBook.IsSpellInSpellBook then
            return C_SpellBook.IsSpellInSpellBook(e.spell, Enum.SpellBookSpellBank.Player, true) == true
        end
        return IsSpellKnown and IsSpellKnown(e.spell) == true
    end
    return false
end
function TC:MapInfo(id)
    if not id or not C_Map or not C_Map.GetMapInfo then return nil end
    return C_Map.GetMapInfo(id)
end
function TC:Location(e)
    if e.home or not e.zone then return "~", "Hogar / destino variable", "Hogar / destino variable" end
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
SLASH_WAYGATE1="/wg"
SLASH_WAYGATE2="/waygate"
SLASH_WAYGATE3="/tp"
SlashCmdList.WAYGATE=function(msg)
    if not TC.db then return end
    msg=(msg or ""):lower()
    if msg=="reset" then TC.db.pos=nil; TC.frame:ClearAllPoints(); TC.frame:SetPoint("CENTER"); print("|cff59b7ffWaygate|r: posición restablecida")
    elseif msg=="settings" or msg=="config" then TC:ToggleSettings()
    else TC:Toggle() end
end
