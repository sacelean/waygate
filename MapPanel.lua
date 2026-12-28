local _, WG = ...

-- Waygate is a native-style fourth page in Blizzard's world-map sidebar.
local function label(parent, template, title)
    local f = parent:CreateFontString(nil, "OVERLAY", template or "GameFontNormalSmall")
    f:SetText(title or "")
    return f
end

local function smallButton(parent, title, width, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, 22)
    local caption = b:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    caption:SetPoint("CENTER")
    caption:SetText(title)
    b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    b:SetScript("OnClick", onClick)
    return b
end

local function contains(source, query)
    return tostring(source or ""):lower():find(query, 1, true) ~= nil
end


-- Page registered with the QuestMapFrame display-mode system. This is a true
-- sibling of Quests/Events/Legend, not a second set of map-switch buttons.
local function nextMode(log)
    local taken={}
    for _,tab in ipairs(log.TabButtons or {}) do
        if tab.displayMode ~= nil then taken[tab.displayMode]=true end
    end
    local id=100
    while taken[id] do id=id+1 end
    return id
end

function WG:PositionMapTab()
    if not self.mapTab or not WorldMapFrame or not WorldMapFrame.QuestLog then return end
    local log=WorldMapFrame.QuestLog
    local previous
    for _,tab in ipairs(log.TabButtons or {}) do
        if tab ~= self.mapTab and tab:GetParent()==log and tab:IsShown() then
            previous=tab
        end
    end
    previous=previous or log.MapLegendTab or log.QuestsTab
    if previous then
        local _,relative=self.mapTab:GetPoint(1)
        if relative~=previous then
            self.mapTab:ClearAllPoints()
            self.mapTab:SetPoint("TOP",previous,"BOTTOM",0,-3)
        end
    end
end

-- Attach Waygate only to Blizzard's map sidebar. No standalone frame,
-- independent launcher, or extra PvE-window button is created.
function WG:AttachIntegration()
    if not self.db or InCombatLockdown() then return end
    self:InitializeMapPanel()
    self:SyncMapPanel()
end

function WG:InitializeMapPanel()
    if InCombatLockdown() or self.mapPanel or not WorldMapFrame or not WorldMapFrame.QuestLog then return end
    local map=WorldMapFrame
    local log=map.QuestLog
    if not (log.ContentsAnchor and log.TabButtons and log.ContentFrames and log.SetDisplayMode) then return end
    self.mapMode=nextMode(log)

    -- Reuse the same ornament, background, and spacing as Map Legend.
    local panel=CreateFrame("Frame","WaygateWorldMapPanel",log)
    panel.displayMode=self.mapMode
    panel:SetPoint("TOPLEFT",log.ContentsAnchor,"TOPLEFT",0,-29)
    panel:SetPoint("BOTTOMRIGHT",log.ContentsAnchor,"BOTTOMRIGHT",-22,0)
    local background=panel:CreateTexture(nil,"BACKGROUND")
    background:SetAtlas("QuestLog-main-background")
    background:SetAllPoints(panel)
    local border=CreateFrame("Frame",nil,panel,"QuestLogBorderFrameTemplate")
    self.mapBorder=border
    panel:EnableMouse(true)
    panel:Hide()
    self.mapPanel=panel
    self.mapRows={}
    table.insert(log.ContentFrames,panel)

    local title=label(panel,"Game15Font_Shadow","Waygate")
    title:SetPoint("BOTTOM",border,"TOP",-1,3)
    local search=CreateFrame("EditBox",nil,panel,"SearchBoxTemplate")
    search:SetPoint("TOPLEFT",14,-17)
    search:SetPoint("TOPRIGHT",-16,-17)
    search:SetHeight(22)
    search:SetAutoFocus(false)
    search:SetScript("OnTextChanged",function(box,user)
        if SearchBoxTemplate_OnTextChanged then SearchBoxTemplate_OnTextChanged(box) end
        if user then WG:RefreshMapPanel() end
    end)
    search:SetScript("OnEscapePressed",function(box) box:ClearFocus() end)
    self.mapSearch=search
    local star=smallButton(panel,"Favoritos",112,function()
        WG.mapFavoritesOnly=not WG.mapFavoritesOnly
        WG:RefreshMapPanel()
    end)
    star:SetPoint("TOPLEFT",12,-49)
    local reset=smallButton(panel,"Todos",64,function()
        WG.mapFavoritesOnly=false
        WG.mapSearch:SetText("")
        WG:RefreshMapPanel()
    end)
    reset:SetPoint("LEFT",star,"RIGHT",4,0)
    local refresh=smallButton(panel,"Actualizar",76,function()
        WG:ScheduleDiscovery()
    end)
    refresh:SetPoint("TOPRIGHT",-14,-49)
    refresh:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetText("Volver a detectar los teletransportes del personaje")
        GameTooltip:Show()
    end)
    refresh:SetScript("OnLeave",function() GameTooltip:Hide() end)
    -- The same native ScrollFrameTemplate used by MapLegendFrame.xml.
    local scroll=CreateFrame("ScrollFrame","WaygateWorldMapScroll",panel,"ScrollFrameTemplate")
    scroll.scrollBarX=8
    scroll.scrollBarTopY=2
    scroll.scrollBarBottomY=-4
    scroll:SetPoint("TOPLEFT",10,-82)
    -- Occupy the panel's full inner width; the native scrollbar sits to
    -- the RIGHT of the scroll viewport, in the 22px gap Blizzard reserves
    -- outside the ornamented quest-log border.
    -- Do not resize or move the outer panel or its BorderFrame.
    scroll:SetPoint("BOTTOMRIGHT",0,10)
    -- Template offsets are read on OnLoad, prior to these assignments.
    if scroll.ScrollBar then
        scroll.ScrollBar:ClearAllPoints()
        -- Match the full-height track of Blizzard's map-side tabs. The
        -- scroll viewport begins below Waygate's search/filter controls,
        -- but the scrollbar track spans the *entire* panel.
        scroll.ScrollBar:SetPoint("TOPLEFT",panel,"TOPRIGHT",8,2)
        scroll.ScrollBar:SetPoint("BOTTOMLEFT",panel,"BOTTOMRIGHT",8,-4)
    end
    local content=CreateFrame("Frame",nil,scroll)
    content:SetSize(260,1)
    scroll:SetScrollChild(content)
    self.mapScroll=scroll
    self.mapContent=content

    local tab=CreateFrame("Frame","WaygateWorldMapTab",log,"QuestLogTabButtonTemplate")
    tab.displayMode=self.mapMode
    tab.tooltipText="Waygate - teletransportes"
    local iconPath="Interface\\AddOns\\Waygate\\Art\\WaygateIcon.tga"
    tab.Icon:SetTexture(iconPath)
    tab.Icon:SetSize(30,30)

    -- The original icon is blue/purple. Vertex tinting alone cannot make
    -- its dark blue pixels look like Blizzard's bright gold tab glyphs.
    -- Overlay a SOLID golden silhouette, using the icon's alpha as a mask.
    local gold=tab:CreateTexture(nil,"ARTWORK",nil,2)
    gold:SetAllPoints(tab.Icon)
    gold:SetColorTexture(1,0.78,0.12,1)
    local mask=tab:CreateMaskTexture(nil,"ARTWORK")
    mask:SetAllPoints(tab.Icon)
    mask:SetTexture(iconPath)
    gold:AddMaskTexture(mask)
    gold:Hide()
    tab.WaygateGoldIcon=gold
    tab:SetCustomOnMouseUpHandler(function(_,button,upInside)
        if button=="LeftButton" and upInside and not InCombatLockdown() then
            log:SetDisplayMode(WG.mapMode)
        end
    end)
    self.mapTab=tab
    local registered=false
    for _,native in ipairs(log.TabButtons) do
        if native==tab then registered=true; break end
    end
    if not registered then table.insert(log.TabButtons,tab) end
    -- Dynamically added tabs do not receive Blizzard's initial selection
    -- pass if the quest page was already active before addon loading.
    -- Explicitly start unselected and follow every native mode change.
    self:UpdateMapTabVisual()
    hooksecurefunc(log, "SetDisplayMode", function()
        WG:UpdateMapTabVisual()
    end)
    panel:HookScript("OnShow",function() WG:RefreshMapPanel() end)
    hooksecurefunc(log,"ValidateTabs",function() WG:PositionMapTab() end)
    map:HookScript("OnShow",function() WG:SyncMapPanel() end)
    log:HookScript("OnShow",function() WG:SyncMapPanel() end)
    tab:HookScript("OnShow",function() WG:UpdateMapTabVisual() end)
    self:PositionMapTab()
    self:SyncMapPanel()
end

-- Keep the same native selected-frame glow as the other map tabs, but
-- tint the Waygate artwork as a monochrome Blizzard-style gold glyph.
function WG:UpdateMapTabVisual()
    if not self.mapTab then return end
    local active=WorldMapFrame and WorldMapFrame.QuestLog
        and WorldMapFrame.QuestLog.displayMode==self.mapMode
    self.mapTab:SetChecked(active and true or false)
    local icon=self.mapTab.Icon
    if icon then
        icon:SetDesaturated(true)
        -- Keep a fully gray underlying silhouette. When selected, the
        -- mask above draws the portal entirely in Blizzard-like gold.
        icon:SetVertexColor(0.7,0.7,0.7,1)
    end
    if self.mapTab.WaygateGoldIcon then
        self.mapTab.WaygateGoldIcon:SetShown(active and true or false)
    end
end

function WG:SyncMapPanel()
    if InCombatLockdown() or not self.mapPanel or not WorldMapFrame then return end
    local log=WorldMapFrame.QuestLog
    local enabled=self.db ~= nil
    if not enabled and log.displayMode==self.mapMode then
        log:SetDisplayMode(QuestLogDisplayMode.Quests)
    end
    self.mapTab:SetShown(enabled and true or false)
    self:UpdateMapTabVisual()
    self:PositionMapTab()
    if enabled and log.displayMode==self.mapMode and self.mapPanel:IsShown() then
        self:RefreshMapPanel()
    end
end

function WG:MakeMapRow(index)
    local parent = self.mapContent
    -- Blizzard's quest-header visual template supplies the same dark
    -- header background and right-aligned +/- collapse control as Misiones.
    local heading = CreateFrame("Button", nil, parent, "ListHeaderVisualTemplate")
    heading:SetHeight(25)
    local headingText = heading.ButtonText
    headingText:SetWordWrap(false)
    -- Zone rows are simple labels: only continents use native collapsible headers.
    local zoneLabel = label(parent, "GameFontHighlightSmall")
    zoneLabel:SetJustifyH("LEFT")
    zoneLabel:SetWordWrap(false)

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
    -- A native checkbox avoids the unsupported star glyph in WoW fonts.
    local favorite = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    favorite:SetSize(23, 23)
    favorite:SetScript("OnClick", function(b)
        if InCombatLockdown() or not b.entry then return end
        WG.db.favorites[b.entry.key] = b:GetChecked() and true or nil
        WG:RefreshMapPanel()
    end)
    favorite:SetScript("OnEnter", function(b)
        GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
        GameTooltip:SetText("Añadir o quitar de favoritos")
        GameTooltip:Show()
    end)
    favorite:SetScript("OnLeave", function() GameTooltip:Hide() end)
    action:SetScript("OnEnter", function(b)
        if not WG.db.showTooltips or not b.entry then return end
        GameTooltip:SetOwner(b, "ANCHOR_LEFT")
        if b.entry.spell then GameTooltip:SetSpellByID(b.entry.spell)
        elseif b.entry.toy and GameTooltip.SetToyByItemID then GameTooltip:SetToyByItemID(b.entry.toy)
        else GameTooltip:SetItemByID(b.entry.item or b.entry.toy) end
        GameTooltip:AddLine(b.entry.zoneName or "Destino variable", 0.6, 0.8, 1)
        if not WG:IsAvailable(b.entry) then GameTooltip:AddLine("No disponible", 1, 0.4, 0.4) end
        GameTooltip:Show()
    end)
    action:SetScript("OnLeave", function() GameTooltip:Hide() end)
    local row = {heading=heading,headingText=headingText,zoneLabel=zoneLabel,action=action,image=image,text=text,cd=cd,favorite=favorite}
    self.mapRows[index]=row
    return row
end

function WG:RefreshMapPanel()
    if not self.mapPanel or not self.mapPanel:IsShown() then return end
    if InCombatLockdown() then self.mapNeedsRefresh = true; return end
    self.mapNeedsRefresh = false
    local scroll = self.mapScroll
    local width = math.max(210, math.floor(scroll:GetWidth() - 12))
    self.mapContent:SetWidth(width)
    local query = (self.mapSearch:GetText() or ""):lower():match("^%s*(.-)%s*$")
    local continents, byContinent = {}, {}
    self:PrepareEntries()
    for _, entry in ipairs(self.entries) do
        local available = self:IsAvailable(entry)
        local matching = query == "" or contains(self:Name(entry),query) or contains(entry.zoneName,query) or contains(entry.continent,query)
        if matching and available and (not self.mapFavoritesOnly or self.db.favorites[entry.key]) then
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
                table.insert(rows,{kind="zone",text=zone})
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
    if #rows == 0 then table.insert(rows,{kind="empty",text="No hay destinos disponibles"}) end
    local oldScroll = scroll:GetVerticalScroll()
    for index,data in ipairs(rows) do
        local w = self.mapRows[index] or self:MakeMapRow(index)
        w.heading:Hide(); w.zoneLabel:Hide(); w.action:Hide(); w.favorite:Hide()
        local y = -(index-1)*30
        if data.kind == "teleport" then
            local e=data.entry
            w.action:ClearAllPoints()
            w.action:SetPoint("TOPLEFT",self.mapContent,"TOPLEFT",10,y)
            w.action:SetWidth(width-43)
            w.favorite:ClearAllPoints()
            w.favorite:SetPoint("TOPRIGHT",self.mapContent,"TOPRIGHT",-4,y-3)
            -- Blizzard's secure action system has separate spell, item,
            -- and toy actions. Do not treat collected toys as bagged items.
            local actionType=e.spell and "spell" or e.toy and "toy" or "item"
            w.action:SetAttribute("type",actionType)
            w.action:SetAttribute("spell",e.spell)
            w.action:SetAttribute("toy",e.toy)
            w.action:SetAttribute("item",e.item and ("item:"..e.item) or nil)
            w.action.entry=e; w.favorite.entry=e
            w.image:SetTexture(self:Icon(e))
            local available=self:IsAvailable(e)
            w.image:SetDesaturated(not available)
            w.text:SetText(self:Name(e))
            w.text:SetTextColor(available and 1 or .55, available and .85 or .55, available and .25 or .55)
            w.favorite:SetChecked(self.db.favorites[e.key] and true or false)
            local start,duration,rate=self:Cooldown(e)
            if type(start)=="number" and type(duration)=="number" and duration>1 then
                w.cd:SetCooldown(start,duration,rate or 1)
            else
                w.cd:Clear()
            end
            w.action:Show(); w.favorite:Show()
        elseif data.kind == "zone" or data.kind == "empty" then
            w.zoneLabel:ClearAllPoints()
            w.zoneLabel:SetPoint("TOPLEFT",self.mapContent,"TOPLEFT",data.kind=="zone" and 17 or 10,y-7)
            w.zoneLabel:SetWidth(width-(data.kind=="zone" and 24 or 16))
            w.zoneLabel:SetText(data.text)
            w.zoneLabel:SetTextColor(0.78,0.76,0.71)
            w.zoneLabel:Show()
        else
            -- Only continent rows use the Blizzard quest-group header.
            w.heading:ClearAllPoints()
            w.heading:SetPoint("TOPLEFT",self.mapContent,"TOPLEFT",0,y)
            w.heading:SetWidth(width)
            w.heading:SetHeight(25)
            w.heading:SetText(data.text)
            w.heading:SetNormalFontObject("Game15Font_Shadow")
            w.headingText:SetTextColor(0.90,0.84,0.72)
            w.heading.CollapseButton:Show()
            w.heading.CollapseButton:UpdateCollapsedState(query=="" and self.db.collapsed[data.key] and true or false)
            w.heading:SetScript("OnClick",function()
                WG.db.collapsed[data.key]=not WG.db.collapsed[data.key] or nil
                WG:RefreshMapPanel()
            end)
            w.heading:Show()
        end
    end
    for n=#rows+1,#self.mapRows do
        local w=self.mapRows[n]; w.heading:Hide(); w.zoneLabel:Hide(); w.action:Hide(); w.favorite:Hide()
    end
    self.mapContent:SetHeight(math.max(1,#rows*30))
    scroll:SetVerticalScroll(math.min(oldScroll,math.max(0,#rows*30-scroll:GetHeight())))
end
