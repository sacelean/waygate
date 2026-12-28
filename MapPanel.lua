local _, WG = ...
local L = WG.L or setmetatable({}, {__index=function(_,key) return key end})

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

-- Secure teleport buttons must already be configured when clicked in
-- combat. Outside combat, hearthstone buttons can choose an owned variant
-- during PreClick and update the action before Blizzard executes it.
local function setTeleportAction(button, entry)
    local actionType=entry.spell and "spell" or entry.toy and "toy" or "item"
    button:SetAttribute("macrotext",nil)
    button:SetAttribute("type",actionType)
    button:SetAttribute("spell",entry.spell)
    button:SetAttribute("toy",entry.toy)
    button:SetAttribute("item",entry.item and ("item:"..entry.item) or nil)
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
    local star=CreateFrame("CheckButton",nil,panel,"UICheckButtonTemplate")
    star:SetSize(24,24)
    star:SetPoint("TOPLEFT",12,-48)
    local starText=label(star,"GameFontNormalSmall",L.FAVORITES)
    starText:SetPoint("LEFT",star,"RIGHT",3,0)
    star:SetHitRectInsets(0,-100,0,0)
    star:SetChecked(self.mapFavoritesOnly and true or false)
    star:SetScript("OnClick",function(button)
        WG.mapFavoritesOnly=button:GetChecked() and true or false
        WG:RefreshMapPanel()
    end)
    self.mapFavoritesButton=star
    local refresh=smallButton(panel,L.REFRESH,112,function()
        WG:ScheduleDiscovery()
    end)
    refresh:SetPoint("TOPRIGHT",-14,-49)
    refresh:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetText(L.REFRESH_TIP)
        GameTooltip:Show()
    end)
    refresh:SetScript("OnLeave",function() GameTooltip:Hide() end)
    local back=smallButton(panel,L.PREVIEW_BACK,68,function() WG:ReturnFromDestination() end)
    back:SetPoint("TOPLEFT",14,-76)
    back:Disable()
    self.previewBack=back
    local options=smallButton(panel,"",28,function(b)
        if InCombatLockdown() or not MenuUtil or not MenuUtil.CreateContextMenu then return end
        MenuUtil.CreateContextMenu(b,function(_,root)
            root:CreateTitle(L.PREVIEW_OPTIONS)
            local function toggle(key,title,default)
                root:CreateCheckbox(title,function()
                    return WG.db[key]==nil and default or WG.db[key]==true
                end,function()
                    local enabled=WG.db[key]==nil and default or WG.db[key]==true
                    WG.db[key]=not enabled
                    if key=="previewLearn" and enabled then WG.pendingArrival=nil end
                    WG:RefreshMapPanel()
                    WG:UpdateDestinationPin()
                end)
            end
            toggle("previewIcon",L.PREVIEW_ICON,true)
            toggle("previewRight",L.PREVIEW_RIGHT,true)
            toggle("previewPulse",L.PREVIEW_PULSE,true)
            toggle("previewLearn",L.PREVIEW_LEARN,true)
            toggle("previewWaypoint",L.PREVIEW_WAYPOINT,false)
            root:CreateButton(L.PREVIEW_EXPORT,function() WG:ShowArrivalExport() end)
        end)
    end)
    options:SetPoint("TOPRIGHT",-14,-76)
    options:SetNormalTexture("Interface\\Buttons\\UI-OptionsButton")
    options:SetScript("OnEnter",function(b)
        GameTooltip:SetOwner(b,"ANCHOR_RIGHT"); GameTooltip:SetText(L.PREVIEW_OPTIONS); GameTooltip:Show()
    end)
    options:SetScript("OnLeave",function() GameTooltip:Hide() end)
    local status=label(panel,"GameFontHighlightSmall")
    status:SetPoint("LEFT",back,"RIGHT",3,0)
    status:SetPoint("RIGHT",options,"LEFT",-3,0)
    status:SetWordWrap(false)
    self.previewStatus=status
    self:AttachPreviewMap(map)
    -- The same native ScrollFrameTemplate used by MapLegendFrame.xml.
    local scroll=CreateFrame("ScrollFrame","WaygateWorldMapScroll",panel,"ScrollFrameTemplate")
    scroll.scrollBarX=8
    scroll.scrollBarTopY=2
    scroll.scrollBarBottomY=-4
    scroll:SetPoint("TOPLEFT",10,-108)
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
    tab.tooltipText=L.TAB_TIP
    tab.waygateActiveTexture="Interface\\AddOns\\Waygate\\Art\\WaygateIcon.tga"
    tab.waygateInactiveTexture="Interface\\AddOns\\Waygate\\Art\\WaygateIconInactive.tga"
    tab.Icon:SetTexture(tab.waygateInactiveTexture)
    tab.Icon:SetSize(30,30)

    -- Both images have real transparency. Never tint the colorful original
    -- or draw a gold rectangle over it: use a pre-colored gold glyph
    -- only while the tab is inactive, matching Blizzard's other tabs.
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
    local elapsed=0
    panel:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if elapsed>=0.25 then elapsed=0; WG:UpdateMapCooldowns() end
    end)
    hooksecurefunc(log,"ValidateTabs",function() WG:PositionMapTab() end)
    map:HookScript("OnShow",function() WG:SyncMapPanel() end)
    log:HookScript("OnShow",function() WG:SyncMapPanel() end)
    tab:HookScript("OnShow",function() WG:UpdateMapTabVisual() end)
    self:PositionMapTab()
    self:SyncMapPanel()
end

-- Same behavior as Blizzard's native quest-map tabs:
-- inactive = golden glyph; active = full-color Waygate portal.
function WG:UpdateMapTabVisual()
    if not self.mapTab then return end
    local log=WorldMapFrame and WorldMapFrame.QuestLog
    local active=log and log.displayMode==self.mapMode
    self.mapTab:SetChecked(active and true or false)
    local icon=self.mapTab.Icon
    if not icon then return end
    icon:SetDesaturated(false)
    -- Match the subdued gold of the other inactive map tabs.
    local brightness=active and 1 or 0.72
    icon:SetVertexColor(brightness,brightness,brightness,1)
    icon:SetTexture(active and self.mapTab.waygateActiveTexture
        or self.mapTab.waygateInactiveTexture)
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
    local action = CreateFrame("Button", nil, parent, "SecureActionButtonTemplate")
    action:SetHeight(29)
    -- Secure actions must agree with the registered click phase, regardless
    -- of the player's global ActionButtonUseKeyDown setting.
    action:EnableMouse(true)
    action:RegisterForClicks("LeftButtonUp")
    action:SetAttribute("useOnKeyDown",false)
    action:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight","ADD")
    action:SetScript("PreClick",function(button)
        local entry=button.entry
        if not entry or InCombatLockdown() then return end
        if entry.hearthstoneGroup then
            local chosen=WG:ChooseHearthstoneVariant(entry,true)
            if chosen then setTeleportAction(button,chosen) end
        else
            setTeleportAction(button,entry)
            WG:PrepareEquipmentClick(button,entry)
            if button:GetAttribute("type") then WG:BeginArrivalObservation(entry) end
        end
    end)
    action:HookScript("OnMouseUp",function(b,mouseButton)
        if mouseButton=="RightButton" and b:IsMouseOver() and WG:PreviewOption("previewRight") then
            WG:ShowDestination(b.entry)
        end
    end)
    local preview=CreateFrame("Button",nil,parent)
    preview:SetSize(23,23)
    preview:SetNormalTexture("Interface\\AddOns\\Waygate\\Art\\WaygateIconInactive.tga")
    preview:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight","ADD")
    preview:SetScript("OnClick",function(b) WG:ShowDestination(b.entry) end)
    preview:SetScript("OnEnter",function(b)
        local d=WG:ResolveDestination(b.entry)
        if not d then return end
        GameTooltip:SetOwner(b,"ANCHOR_LEFT")
        GameTooltip:SetText(L.PREVIEW_SHOW)
        GameTooltip:AddLine(WG:PreviewPrecision(d),1,1,1,true)
        GameTooltip:Show()
    end)
    preview:SetScript("OnLeave",function() GameTooltip:Hide() end)
    local image = action:CreateTexture(nil, "ARTWORK")
    image:SetSize(22, 22)
    image:SetPoint("LEFT", 6, 0)
    local text = label(action, "GameFontHighlightSmall")
    text:SetPoint("LEFT", image, "RIGHT", 6, 0)
    text:SetPoint("RIGHT", action, "RIGHT", -62, 0)
    local remaining=label(action,"GameFontHighlightSmall")
    remaining:SetPoint("RIGHT",action,"RIGHT",-3,0)
    remaining:SetTextColor(0.65,0.65,0.65)
    text:SetJustifyH("LEFT")
    text:SetWordWrap(false)
    local cd = CreateFrame("Cooldown", nil, action, "CooldownFrameTemplate")
    cd:SetAllPoints(image)
    cd:SetDrawEdge(false)
    cd:EnableMouse(false)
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
        GameTooltip:SetText(L.FAVORITE_TIP)
        GameTooltip:Show()
    end)
    favorite:SetScript("OnLeave", function() GameTooltip:Hide() end)
    action:SetScript("OnEnter", function(b)
        if not WG.db.showTooltips or not b.entry then return end
        GameTooltip:SetOwner(b, "ANCHOR_LEFT")
        local target=b.entry.hearthstoneGroup and
            (b.entry.activeVariant or b.entry.variants[1]) or b.entry
        if target.spell then GameTooltip:SetSpellByID(target.spell)
        elseif target.toy and GameTooltip.SetToyByItemID then GameTooltip:SetToyByItemID(target.toy)
        else GameTooltip:SetItemByID(target.item or target.toy) end
        if b.entry.hearthstoneGroup then
            GameTooltip:AddLine(L.HOME_RANDOM,0.9,0.75,0.2)
            GameTooltip:AddLine(L.HOME_COUNT:format(#b.entry.variants),0.7,0.7,0.7)
        else
            GameTooltip:AddLine(b.entry.zoneName or L.VARIABLE,0.6,0.8,1)
        end
        if b.entry.item and WG:IsTeleportEquipment(b.entry.item) then
            GameTooltip:AddLine(L.EQUIP_TIP,0.7,0.7,0.7,true)
        end
        if not WG:IsAvailable(b.entry) then GameTooltip:AddLine(L.UNAVAILABLE, 1, 0.4, 0.4) end
        GameTooltip:Show()
    end)
    action:SetScript("OnLeave", function() GameTooltip:Hide() end)
    local row = {heading=heading,headingText=headingText,action=action,image=image,text=text,cd=cd,remaining=remaining,favorite=favorite,preview=preview}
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
        local matching = query == "" or contains(self:Name(entry),query) or contains(entry.destinationName,query) or contains(entry.zoneName,query) or contains(entry.continent,query)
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
    if #rows == 0 then table.insert(rows,{kind="empty",text=L.EMPTY}) end
    local oldScroll = scroll:GetVerticalScroll()
    for index,data in ipairs(rows) do
        local w = self.mapRows[index] or self:MakeMapRow(index)
        w.heading:Hide(); w.action:Hide(); w.favorite:Hide(); w.preview:Hide(); w.preview.entry=nil
        local y = -(index-1)*30
        if data.kind == "teleport" then
            local e=data.entry
            w.action:ClearAllPoints()
            w.action:SetPoint("TOPLEFT",self.mapContent,"TOPLEFT",10,y)
            local canPreview=self:FixedDestination(e) and self:PreviewOption("previewIcon")
            w.action:SetWidth(width-(canPreview and 67 or 43))
            if canPreview then
                w.preview:ClearAllPoints()
                w.preview:SetPoint("TOPRIGHT",self.mapContent,"TOPRIGHT",-28,y-3)
                w.preview.entry=e
                w.preview:Show()
            end
            w.favorite:ClearAllPoints()
            w.favorite:SetPoint("TOPRIGHT",self.mapContent,"TOPRIGHT",-4,y-3)
            -- Pick an initial usable action. PreClick chooses another
            -- randomly when the player uses this shared hearthstone row.
            local target=e
            if e.hearthstoneGroup then
                target=self:ChooseHearthstoneVariant(e,false)
            end
            if target then setTeleportAction(w.action,target) end
            w.action.entry=e; w.favorite.entry=e
            w.image:SetTexture(self:Icon(e))
            local available=self:IsAvailable(e)
            w.image:SetDesaturated(not available)
            -- Show the actual destination instead of the spell/item name.
            -- Variable and unclassified destinations retain their source
            -- names, since their real arrival zone cannot be inferred.
            local destination=e.destinationName or e.zoneName
            if not destination or destination==L.UNCLASSIFIED
                or destination==L.VARIABLE or destination==L.HOME_GROUP then
                destination=self:Name(e)
            end
            w.text:SetText(destination)
            w.text:SetTextColor(available and 1 or .55, available and .85 or .55, available and .25 or .55)
            w.favorite:SetChecked(self.db.favorites[e.key] and true or false)
            w.action:Show(); w.favorite:Show()
        elseif data.kind=="empty" then
            w.heading:ClearAllPoints()
            w.heading:SetPoint("TOPLEFT",self.mapContent,"TOPLEFT",0,y)
            w.heading:SetWidth(width)
            w.heading:SetText(data.text)
            w.heading.CollapseButton:Hide()
            w.heading:Show()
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
        local w=self.mapRows[n]; w.heading:Hide(); w.action:Hide(); w.favorite:Hide(); w.preview:Hide(); w.preview.entry=nil
    end
    self:UpdateMapCooldowns()
    self.mapContent:SetHeight(math.max(1,#rows*30))
    scroll:SetVerticalScroll(math.min(oldScroll,math.max(0,#rows*30-scroll:GetHeight())))
end

function WG:UpdateMapCooldowns()
    if not self.mapPanel or not self.mapPanel:IsVisible() then return end
    for _,row in ipairs(self.mapRows or {}) do
        if row.action:IsShown() and row.action.entry then
            local e=row.action.entry
            local remaining=self:Remaining(e)
            local cooling=remaining and remaining>0
            row.remaining:SetText(self:FormatRemaining(remaining))
            row.image:SetDesaturated(cooling and true or false)
            if cooling then row.text:SetTextColor(.65,.65,.65)
            else row.text:SetTextColor(1,.85,.25) end
            local start,duration,rate=self:Cooldown(e)
            if cooling then row.cd:SetCooldown(start,duration,rate or 1)
            else row.cd:Clear() end
        end
    end
end
