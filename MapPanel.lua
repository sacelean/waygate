local _, WG = ...

-- Overlay the existing quest-log side panel. Blizzard still controls its
-- dimensions and the map layout; Waygate is only visible on its selected tab.
local function label(parent, template, title)
    local f = parent:CreateFontString(nil, "OVERLAY", template or "GameFontNormalSmall")
    f:SetText(title or "")
    return f
end

local function smallButton(parent, title, width, onClick)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(width, 22)
    b:SetText(title)
    b:SetScript("OnClick", onClick)
    return b
end

local function contains(source, query)
    return tostring(source or ""):lower():find(query, 1, true) ~= nil
end

local function makeTab(map, icon, tooltip, offset)
    local b = CreateFrame("Button", nil, map, "BackdropTemplate")
    b:SetSize(38, 42)
    b:SetPoint("TOPLEFT", map, "TOPRIGHT", 2, offset)
    b:SetFrameLevel(map:GetFrameLevel() + 55)
    b:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 14,
        insets = { left=3, right=3, top=3, bottom=3 },
    })
    b:SetBackdropColor(0.06, 0.06, 0.09, 0.95)
    b:SetBackdropBorderColor(0.45, 0.45, 0.45)
    local texture = b:CreateTexture(nil, "ARTWORK")
    texture:SetPoint("CENTER")
    texture:SetSize(29, 29)
    texture:SetTexture(icon)
    b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(tooltip)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end

function WG:InitializeMapPanel()
    if InCombatLockdown() then return end
    if self.mapPanel or not WorldMapFrame or not WorldMapFrame.QuestLog then return end
    local map = WorldMapFrame
    local questLog = map.QuestLog

    local panel = CreateFrame("Frame", "WaygateWorldMapPanel", questLog, "BackdropTemplate")
    panel:SetPoint("TOPLEFT", questLog, "TOPLEFT", 5, -4)
    panel:SetPoint("BOTTOMRIGHT", questLog, "BOTTOMRIGHT", -5, 5)
    panel:SetFrameLevel(questLog:GetFrameLevel() + 70)
    panel:SetBackdrop({ bgFile="Interface\\Buttons\\WHITE8X8" })
    panel:SetBackdropColor(0.035, 0.035, 0.04, 0.98)
    panel:EnableMouse(true)
    panel:Hide()
    self.mapPanel = panel
    self.mapRows = {}

    local title = label(panel, "GameFontNormal", "Waygate")
    title:SetPoint("TOP", panel, "TOP", 0, -12)

    local search = CreateFrame("EditBox", nil, panel, "SearchBoxTemplate")
    search:SetPoint("TOPLEFT", panel, "TOPLEFT", 14, -35)
    search:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -14, -35)
    search:SetHeight(22)
    search:SetAutoFocus(false)
    search:SetScript("OnTextChanged", function(box, changedByUser)
        if SearchBoxTemplate_OnTextChanged then SearchBoxTemplate_OnTextChanged(box) end
        if changedByUser then WG:RefreshMapPanel() end
    end)
    search:SetScript("OnEscapePressed", function(box) box:ClearFocus() end)
    self.mapSearch = search

    local star = smallButton(panel, "★ Favoritos", 115, function()
        WG.mapFavoritesOnly = not WG.mapFavoritesOnly
        WG:RefreshMapPanel()
    end)
    star:SetPoint("TOPLEFT", panel, "TOPLEFT", 12, -67)
    local reset = smallButton(panel, "Todos", 64, function()
        WG.mapFavoritesOnly = false
        WG.mapSearch:SetText("")
        WG:RefreshMapPanel()
    end)
    reset:SetPoint("LEFT", star, "RIGHT", 4, 0)
    local options = smallButton(panel, "⚙", 30, function() WG:ToggleSettings() end)
    options:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -12, -67)

    local scroll = CreateFrame("ScrollFrame", "WaygateWorldMapScroll", panel, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", panel, "TOPLEFT", 9, -99)
    scroll:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -28, 12)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(260, 1)
    scroll:SetScrollChild(child)
    self.mapScroll = scroll
    self.mapContent = child

    local waygate = makeTab(map, "Interface\\AddOns\\Waygate\\Art\\WaygateIcon.tga", "Waygate - teletransportes", -243)
    local quests = makeTab(map, "Interface\\Icons\\INV_Misc_Book_09", "Misiones del mapa", -199)
    self.mapTab = waygate
    self.mapQuestTab = quests
    waygate:SetScript("OnClick", function() WG:SelectMapTab(true) end)
    quests:SetScript("OnClick", function() WG:SelectMapTab(false) end)

    map:HookScript("OnShow", function() WG:SyncMapPanel() end)
    map:HookScript("OnHide", function()
        WG.mapTabSelected = false
        if not InCombatLockdown() then panel:Hide() end
    end)
    questLog:HookScript("OnShow", function() WG:SyncMapPanel() end)
    questLog:HookScript("OnHide", function()
        if not InCombatLockdown() then panel:Hide() end
    end)
    self:SyncMapPanel()
end

function WG:SyncMapPanel()
    if InCombatLockdown() then return end
    if not self.mapPanel or not WorldMapFrame then return end
    local map = WorldMapFrame
    local visible = self.db and self.db.showMapButton ~= false and map:IsShown()
    self.mapTab:SetShown(visible)
    self.mapQuestTab:SetShown(visible)
    local active = visible and self.mapTabSelected and map.QuestLog and map.QuestLog:IsShown()
    self.mapPanel:SetShown(active and true or false)
    self.mapTab:SetBackdropBorderColor(active and 1 or 0.45, active and 0.78 or 0.45, active and 0.16 or 0.45)
    self.mapQuestTab:SetBackdropBorderColor(not active and 1 or 0.45, not active and 0.78 or 0.45, not active and 0.16 or 0.45)
    if active then self:RefreshMapPanel() end
end

function WG:SelectMapTab(waygate)
    if InCombatLockdown() then
        UIErrorsFrame:AddMessage("Waygate: cambia de pestaña fuera de combate", 1, 0.65, 0.2)
        return
    end
    if not self.mapPanel or not WorldMapFrame then return end
    local map = WorldMapFrame
    if waygate and not (map.QuestLog and map.QuestLog:IsShown()) then
        -- Let Blizzard expand its own side panel.
        if map.HandleUserActionOpenQuestLog then
            map:HandleUserActionOpenQuestLog()
        elseif map.SetQuestLogPanelShown then
            map:SetQuestLogPanelShown(true)
        end
    end
    self.mapTabSelected = waygate and true or false
    self:SyncMapPanel()
end

function WG:MakeMapRow(index)
    local parent = self.mapContent
    local heading = CreateFrame("Button", nil, parent)
    heading:SetHeight(29)
    local bar = heading:CreateTexture(nil, "BACKGROUND")
    bar:SetAllPoints()
    bar:SetColorTexture(0.19, 0.16, 0.11, 0.65)
    local headingText = label(heading, "GameFontNormalSmall")
    headingText:SetPoint("LEFT", 5, 0)
    headingText:SetPoint("RIGHT", -5, 0)
    headingText:SetJustifyH("LEFT")

    local action = CreateFrame("Button", nil, parent, "SecureActionButtonTemplate")
    action:SetHeight(29)
    action:RegisterForClicks("LeftButtonUp")
    local image = action:CreateTexture(nil, "ARTWORK")
    image:SetSize(22, 22)
    image:SetPoint("LEFT", 6, 0)
    local text = label(action, "GameFontHighlightSmall")
    text:SetPoint("LEFT", image, "RIGHT", 6, 0)
    text:SetPoint("RIGHT", action, "RIGHT", -3, 0)
    text:SetJustifyH("LEFT")
    text:SetWordWrap(false)
    local cd = CreateFrame("Cooldown", nil, action, "CooldownFrameTemplate")
    cd:SetAllPoints(image)
    cd:SetDrawEdge(false)
    local favorite = CreateFrame("Button", nil, parent)
    favorite:SetSize(28, 29)
    local symbol = label(favorite, "GameFontNormalLarge")
    symbol:SetPoint("CENTER")
    favorite:SetScript("OnClick", function(b)
        if InCombatLockdown() or not b.entry then return end
        WG.db.favorites[b.entry.key] = not WG.db.favorites[b.entry.key] or nil
        WG:RefreshMapPanel()
    end)
    action:SetScript("OnEnter", function(b)
        if not WG.db.showTooltips or not b.entry then return end
        GameTooltip:SetOwner(b, "ANCHOR_LEFT")
        if b.entry.spell then GameTooltip:SetSpellByID(b.entry.spell)
        else GameTooltip:SetItemByID(b.entry.item or b.entry.toy) end
        GameTooltip:AddLine(b.entry.zoneName or "Destino variable", 0.6, 0.8, 1)
        if not WG:IsAvailable(b.entry) then GameTooltip:AddLine("No disponible", 1, 0.4, 0.4) end
        GameTooltip:Show()
    end)
    action:SetScript("OnLeave", function() GameTooltip:Hide() end)
    local row = {heading=heading,headingText=headingText,action=action,image=image,text=text,cd=cd,favorite=favorite,symbol=symbol}
    self.mapRows[index]=row
    return row
end

function WG:RefreshMapPanel()
    if not self.mapPanel or not self.mapPanel:IsShown() then return end
    if InCombatLockdown() then self.mapNeedsRefresh = true; return end
    self.mapNeedsRefresh = false
    local scroll = self.mapScroll
    local width = math.max(210, math.floor(scroll:GetWidth() - 3))
    self.mapContent:SetWidth(width)
    local query = (self.mapSearch:GetText() or ""):lower():match("^%s*(.-)%s*$")
    local continents, byContinent = {}, {}
    self:PrepareEntries()
    for _, entry in ipairs(self.entries) do
        local available = self:IsAvailable(entry)
        local matching = query == "" or contains(self:Name(entry),query) or contains(entry.zoneName,query) or contains(entry.continent,query)
        if matching and (not self.db.hideMissing or available) and (not self.mapFavoritesOnly or self.db.favorites[entry.key]) then
            local group = byContinent[entry.continentKey]
            if not group then
                group={name=entry.continent,zones={},zoneNames={}}
                byContinent[entry.continentKey]=group
                table.insert(continents,group)
            end
            if not group.zones[entry.zoneName] then
                group.zones[entry.zoneName]={}
                table.insert(group.zoneNames,entry.zoneName)
            end
            table.insert(group.zones[entry.zoneName],entry)
        end
    end
    table.sort(continents, function(a,b) return a.name < b.name end)
    local rows={}
    for _,continent in ipairs(continents) do
        local ck="c:"..continent.name
        table.insert(rows,{kind="continent",key=ck,text=continent.name})
        if query ~= "" or (not self.db.collapseAll and not self.db.collapsed[ck]) then
            table.sort(continent.zoneNames)
            for _,zone in ipairs(continent.zoneNames) do
                local zk="z:"..continent.name..":"..zone
                table.insert(rows,{kind="zone",key=zk,text=zone})
                if query ~= "" or not self.db.collapsed[zk] then
                    table.sort(continent.zones[zone],function(a,b)
                        local aFav = self.db.favorites[a.key] and 1 or 0
                        local bFav = self.db.favorites[b.key] and 1 or 0
                        if aFav ~= bFav then return aFav > bFav end
                        return self:Name(a) < self:Name(b)
                    end)
                    for _,e in ipairs(continent.zones[zone]) do table.insert(rows,{kind="teleport",entry=e}) end
                end
            end
        end
    end
    if #rows == 0 then table.insert(rows,{kind="empty",text="No hay destinos disponibles"}) end
    local oldScroll = scroll:GetVerticalScroll()
    for index,data in ipairs(rows) do
        local w = self.mapRows[index] or self:MakeMapRow(index)
        w.heading:Hide(); w.action:Hide(); w.favorite:Hide()
        local y = -(index-1)*30
        if data.kind == "teleport" then
            local e=data.entry
            w.action:ClearAllPoints()
            w.action:SetPoint("TOPLEFT",self.mapContent,"TOPLEFT",10,y)
            w.action:SetWidth(width-43)
            w.favorite:ClearAllPoints()
            w.favorite:SetPoint("TOPRIGHT",self.mapContent,"TOPRIGHT",-4,y)
            w.action:SetAttribute("type",e.spell and "spell" or "item")
            if e.spell then
                w.action:SetAttribute("spell",e.spell)
                w.action:SetAttribute("item",nil)
            else
                w.action:SetAttribute("spell",nil)
                w.action:SetAttribute("item","item:"..(e.item or e.toy))
            end
            w.action.entry=e; w.favorite.entry=e
            w.image:SetTexture(self:Icon(e))
            local available=self:IsAvailable(e)
            w.image:SetDesaturated(not available)
            w.text:SetText(self:Name(e))
            w.text:SetTextColor(available and 1 or .55, available and .85 or .55, available and .25 or .55)
            w.symbol:SetText(self.db.favorites[e.key] and "★" or "☆")
            local start,duration,rate=self:Cooldown(e)
            if type(start)=="number" and type(duration)=="number" and duration>1 then
                w.cd:SetCooldown(start,duration,rate or 1)
            else
                w.cd:Clear()
            end
            w.action:Show(); w.favorite:Show()
        else
            w.heading:ClearAllPoints()
            w.heading:SetPoint("TOPLEFT",self.mapContent,"TOPLEFT",data.kind=="zone" and 8 or 0,y)
            w.heading:SetWidth(width-(data.kind=="zone" and 8 or 0))
            local collapsed=data.key and self.db.collapsed[data.key]
            local prefix=(data.kind=="continent" or data.kind=="zone") and (collapsed and "▸ " or "▾ ") or ""
            w.headingText:SetText(prefix..data.text)
            w.heading:SetScript("OnClick",function()
                if data.key then
                    WG.db.collapsed[data.key] = not WG.db.collapsed[data.key] or nil
                    WG:RefreshMapPanel()
                end
            end)
            w.heading:Show()
        end
    end
    for n=#rows+1,#self.mapRows do
        local w=self.mapRows[n]; w.heading:Hide(); w.action:Hide(); w.favorite:Hide()
    end
    self.mapContent:SetHeight(math.max(1,#rows*30))
    scroll:SetVerticalScroll(math.min(oldScroll,math.max(0,#rows*30-scroll:GetHeight())))
end
