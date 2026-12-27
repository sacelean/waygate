local name, TC = ...
TC.db = nil
local defaults = { favorites={}, collapsed={}, hideMissing=false, showTooltips=true }
local function startup()
    WaygateDB = WaygateDB or {}
    TC.db = WaygateDB
    for key,value in pairs(defaults) do
        if TC.db[key] == nil then TC.db[key] = type(value)=="table" and {} or value end
    end
    TC:PrepareEntries()
    TC:AttachIntegration()
end

TC.event = CreateFrame("Frame")
for _,event in ipairs({
    "ADDON_LOADED", "PLAYER_ENTERING_WORLD", "SPELLS_CHANGED",
    "BAG_UPDATE_DELAYED", "TOYS_UPDATED", "PLAYER_REGEN_ENABLED"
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
    if TC.mapPanel and TC.mapPanel:IsShown() then
        TC:RefreshMapPanel()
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
    if e.home or not e.zone then return "~", "Otros destinos", "Piedras de hogar" end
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
    msg=(msg or ""):lower():match("^%s*(.-)%s*$")
    if msg=="reset" then
        TC.db.collapsed={}
        TC.db.collapseAll=nil
        if TC.mapPanel and TC.mapPanel:IsShown() then TC:RefreshMapPanel() end
        print("|cff59b7ffWaygate|r: grupos restablecidos.")
        return
    elseif msg=="disponibles" then
        TC.db.hideMissing=not TC.db.hideMissing
        if TC.mapPanel and TC.mapPanel:IsShown() then TC:RefreshMapPanel() end
        print("|cff59b7ffWaygate|r: filtro de disponibles "..(TC.db.hideMissing and "activado." or "desactivado."))
        return
    elseif msg=="tooltips" then
        TC.db.showTooltips=not TC.db.showTooltips
        print("|cff59b7ffWaygate|r: descripciones "..(TC.db.showTooltips and "activadas." or "desactivadas."))
        return
    elseif msg=="config" or msg=="settings" or msg=="help" then
        print("|cff59b7ffWaygate|r: /wg abre la pestaña del mapa; /wg disponibles, /wg tooltips, /wg reset.")
        return
    end

    if InCombatLockdown() then
        print("|cff59b7ffWaygate|r: abre el mapa fuera de combate.")
        return
    end
    if not WorldMapFrame and C_AddOns and C_AddOns.LoadAddOn then
        C_AddOns.LoadAddOn("Blizzard_WorldMap")
    end
    if not WorldMapFrame then
        print("|cff59b7ffWaygate|r: no se pudo abrir el mapa del mundo.")
        return
    end
    if not WorldMapFrame:IsShown() then
        if ToggleWorldMap then ToggleWorldMap()
        else ShowUIPanel(WorldMapFrame) end
    end
    TC:AttachIntegration()
    local map=WorldMapFrame
    if map and map.QuestLog then
        if not map.QuestLog:IsShown() and map.HandleUserActionOpenQuestLog then
            map:HandleUserActionOpenQuestLog()
        end
        if TC.mapMode and map.QuestLog.SetDisplayMode then
            map.QuestLog:SetDisplayMode(TC.mapMode)
        end
    end
end
