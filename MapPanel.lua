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
    return b,caption
end

local function contains(source, query)
    return tostring(source or ""):lower():find(query, 1, true) ~= nil
end

-- Shared geometry for icon placement, label alignment and truncation.
local ICON_INSET,ICON_SIZE,ICON_TEXT_GAP,TEXT_RIGHT=6,24,8,4
local TEXT_LEFT=ICON_INSET+ICON_SIZE+ICON_TEXT_GAP
local LINE_OFFSET=6

local function positionLabels(row,hasPlace)
    local text,place,action=row.text,row.place,row.action
    local offset=hasPlace and LINE_OFFSET or 0
    text:ClearAllPoints()
    text:SetPoint("LEFT",action,"LEFT",TEXT_LEFT,offset)
    text:SetPoint("RIGHT",action,"RIGHT",-TEXT_RIGHT,offset)
    place:ClearAllPoints()
    place:SetPoint("LEFT",action,"LEFT",TEXT_LEFT,-LINE_OFFSET)
    place:SetPoint("RIGHT",action,"RIGHT",-TEXT_RIGHT,-LINE_OFFSET)
    place:SetShown(hasPlace)
end

-- Fit one line using real font metrics without splitting UTF-8 characters.
local function fitLabel(fontString, value, maxWidth)
    value=value or ""
    fontString:SetText(value)
    if fontString:GetUnboundedStringWidth()<=maxWidth then return end
    local short=value
    while #short>0 do
        short=short:gsub("[^\128-\191][\128-\191]*$","")
        fontString:SetText(short.."...")
        if fontString:GetUnboundedStringWidth()<=maxWidth then return value end
    end
    fontString:SetText("...")
    return value
end

-- Native menus keep ignored destinations recoverable even when every
-- appearance or every destination has been hidden.
function WG:BuildIgnoreMenu(root)
    if not self.db then return end
    if root.SetScrollMode then root:SetScrollMode(320) end
    local entries={}
    for key,name in pairs(type(self.db.ignored)=="table" and self.db.ignored or {}) do
        if type(key)=="string" then entries[#entries+1]={key=key,name=type(name)=="string" and name or key} end
    end
    table.sort(entries,function(a,b)
        if a.name~=b.name then return a.name<b.name end
        return a.key<b.key
    end)
    if #entries==0 then
        local empty=root:CreateButton(L.IGNORE_EMPTY)
        empty:SetEnabled(false)
    end
    for _,entry in ipairs(entries) do
        local key=entry.key
        root:CreateButton(entry.name,function()
            if WG:SetIgnored(key,false) and MenuResponse then return MenuResponse.Refresh end
        end)
    end
end

function WG:BuildHearthstoneAppearanceMenu(root)
    if root.SetScrollMode then root:SetScrollMode(320) end
    local appearances={}
    for _,entry in ipairs(self.hearthstoneAppearances or {}) do
        appearances[#appearances+1]={entry=entry,name=self:Name(entry)}
    end
    table.sort(appearances,function(a,b)
        if a.name~=b.name then return a.name<b.name end
        return a.entry.key<b.entry.key
    end)
    if #appearances==0 then
        local empty=root:CreateButton(L.IGNORE_EMPTY)
        empty:SetEnabled(false)
    end
    for _,appearance in ipairs(appearances) do
        local entry=appearance.entry
        root:CreateCheckbox(appearance.name,function() return not WG:IsIgnored(entry) end,function()
            if WG:SetIgnored(entry,not WG:IsIgnored(entry)) and MenuResponse then return MenuResponse.Refresh end
        end)
    end
end

-- Right-click is not a registered secure action. Only the left button
-- may activate a teleport or prepare temporary equipment.
function WG:OpenTeleportMenu(button)
    local entry=button.entry
    if InCombatLockdown() or not entry or not self.db or not MenuUtil then return end
    GameTooltip:Hide()
    MenuUtil.CreateContextMenu(button,function(_,root)
        local favorite=WG.db.favorites[entry.key]
        root:CreateButton(favorite and L.FAVORITE_REMOVE or L.FAVORITE_ADD,function()
            if InCombatLockdown() then return end
            WG.db.favorites[entry.key]=not WG.db.favorites[entry.key] or nil
            WG:RefreshMapPanel(true)
        end)
        local preview=root:CreateButton(L.PREVIEW_SHOW,function()
            if not InCombatLockdown() then WG:ShowDestination(entry) end
        end)
        preview:SetEnabled(WG:FixedDestination(entry) and true or false)
        if entry.hearthstoneGroup then
            WG:BuildHearthstoneAppearanceMenu(root:CreateButton(L.HOME_APPEARANCES))
            if WG.BuildInventoryMenu then WG:BuildInventoryMenu(root:CreateButton(L.INVENTORY_SETTINGS)) end
        end
        if entry.inventoryState=="absent" and WG.ForgetTeleportItem then
            root:CreateButton(L.INVENTORY_FORGET,function() WG:ForgetTeleportItem(entry.item) end)
        end
        local hide=root:CreateButton(L.IGNORE_ADD,function()
            WG:SetIgnored(entry,true)
        end)
        if entry.item and WG.EquipmentTravelState and WG:EquipmentTravelState(entry,nil) then
            hide:SetEnabled(false)
        end
    end)
end

-- Optional shortcut: direct map navigation on right-click. Shift preserves
-- access to favorites and the context menu; variable destinations also
-- keep their menu because they have no fixed map to navigate to.
function WG:HandleTeleportRightClick(button)
    local entry=button.entry
    if InCombatLockdown() or not entry or not self.db then return end
    if self.db.previewDirectRight==true
        and not (IsShiftKeyDown and IsShiftKeyDown())
        and self:FixedDestination(entry) then
        GameTooltip:Hide()
        self:ShowDestination(entry)
    else
        self:OpenTeleportMenu(button)
    end
end

-- Secure teleport buttons must already be configured when clicked in
-- combat. Outside combat, hearthstone buttons can choose an owned variant
-- during PreClick and update the action before Blizzard executes it.
local function setTeleportAction(button, entry)
    local actionType=entry.housing and (entry.housingReturn and "returnhome" or "teleporthome")
        or entry.spell and "spell" or entry.toy and "toy" or "item"
    button:SetAttribute("macrotext",nil)
    button:SetAttribute("type",not entry.inventoryState and actionType or nil)
    button:SetAttribute("spell",entry.spell)
    button:SetAttribute("toy",entry.toy)
    button:SetAttribute("item",not entry.inventoryState and entry.item and ("item:"..entry.item) or nil)
    -- Blizzard secure housing actions (12.x). Clear attributes on recycled rows.
    button:SetAttribute("house-neighborhood-guid",entry.neighborhoodGUID)
    button:SetAttribute("house-guid",entry.houseGUID)
    button:SetAttribute("house-plot-id",entry.plotID)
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
    -- Limit the clickable label to its actual width, so it does not
    -- intercept the nearby return arrow or preview status.
    star:SetHitRectInsets(0,-math.ceil(starText:GetStringWidth()+4),0,0)
    star:SetChecked(self.mapFavoritesOnly and true or false)
    star:SetScript("OnClick",function(button)
        WG.mapFavoritesOnly=button:GetChecked() and true or false
        WG:RefreshMapPanel()
    end)
    self.mapFavoritesButton=star
    local refresh,refreshText=smallButton(panel,L.REFRESH,112,function()
        WG.requestedItemNames={}
        WG.itemInfoSeen={}
        WG.mapInfoCache=nil
        WG.journalEntrancesCache=nil
        WG:ScheduleDiscovery()
    end)
    refresh:SetWidth(math.ceil(refreshText:GetStringWidth()+12))
    refresh:SetPoint("RIGHT",panel,"TOPRIGHT",-10,-60)
    refresh:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetText(L.REFRESH_TIP)
        GameTooltip:Show()
    end)
    refresh:SetScript("OnLeave",function() GameTooltip:Hide() end)
    -- Compact native undo arrow, shown only while a preview can be undone.
    local back=CreateFrame("Button",nil,panel)
    back:SetSize(18,18)
    back:SetPoint("LEFT",starText,"RIGHT",6,0)
    local backIcon=back:CreateTexture(nil,"ARTWORK")
    backIcon:SetAllPoints()
    backIcon:SetAtlas("common-icon-undo")
    back:SetNormalTexture(backIcon)
    local backHighlight=back:CreateTexture(nil,"HIGHLIGHT")
    backHighlight:SetAllPoints()
    backHighlight:SetAtlas("common-icon-undo")
    backHighlight:SetBlendMode("ADD")
    backHighlight:SetAlpha(.4)
    back:SetScript("OnClick",function() WG:ReturnFromDestination() end)
    back:SetScript("OnEnter",function(b)
        GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
        GameTooltip:SetText(L.PREVIEW_BACK)
        GameTooltip:Show()
    end)
    back:SetScript("OnLeave",function() GameTooltip:Hide() end)
    back:Disable()
    back:Hide()
    self.previewBack=back

    -- Reuse the exact native quest-log settings dropdown template.
    local options=CreateFrame("DropdownButton",nil,panel,"UIPanelIconDropdownButtonTemplate")
    options:SetupMenu(function(_,root)
            if InCombatLockdown() then return end
            root:SetTag("MENU_WAYGATE_SETTINGS")
            WG:BuildMapOrderMenu(root:CreateButton(L.SORT_SECTIONS))
            WG:BuildIgnoreMenu(root:CreateButton(L.IGNORE_LIST))
            WG:BuildHearthstoneAppearanceMenu(root:CreateButton(L.HOME_APPEARANCES))
            root:CreateDivider()
            root:CreateTitle(L.PREVIEW_OPTIONS)
            local function toggle(key,title,default)
                root:CreateCheckbox(title,function()
                    return WG.db[key]==nil and default or WG.db[key]==true
                end,function()
                    if InCombatLockdown() then return end
                    local enabled=WG.db[key]==nil and default or WG.db[key]==true
                    WG.db[key]=not enabled
                    if key=="previewLearn" and enabled then WG:ClearArrivalObservation() end
                    WG:RefreshMapPanel()
                    WG:UpdateDestinationPin()
                end)
            end
            toggle("previewMapIcon",L.PREVIEW_MAP_ICON,true)
            toggle("previewDirectRight",L.PREVIEW_DIRECT_RIGHT,false)
            toggle("previewLearn",L.PREVIEW_LEARN,true)
            root:CreateButton(L.PREVIEW_EXPORT,function() WG:ShowArrivalExport() end)
    end)
    -- Match the actual quest-log gear position, not an estimated center.
    -- The native control stays anchored even when its quest page is hidden.
    local questScroll=log.QuestsFrame and log.QuestsFrame.ScrollFrame
    local questSettings=questScroll and questScroll.SettingsDropdown
    if questSettings then
        options:SetPoint("CENTER",questSettings,"CENTER",0,0)
    else
        -- Retail QuestMapFrame.xml uses this exact TOPRIGHT offset.
        options:SetPoint("TOPRIGHT",panel,"TOPRIGHT",19,25)
    end
    options:SetFrameLevel(border:GetFrameLevel()+1)
    options:SetScript("OnEnter",function(b)
        GameTooltip:SetOwner(b,"ANCHOR_RIGHT"); GameTooltip:SetText(L.SETTINGS); GameTooltip:Show()
    end)
    options:SetScript("OnLeave",function() GameTooltip:Hide() end)
    local status=label(panel,"GameFontHighlightSmall")
    status:SetPoint("LEFT",back,"RIGHT",3,0)
    status:SetPoint("RIGHT",refresh,"LEFT",-3,0)
    status:SetJustifyH("CENTER")
    status:SetWordWrap(false)
    -- The complete localized precision label remains accessible even if
    -- a long translation is truncated in the compact sidebar.
    local statusHit=CreateFrame("Frame",nil,panel)
    statusHit:SetAllPoints(status)
    statusHit:EnableMouseMotion(true)
    statusHit:SetScript("OnEnter",function(frame)
        if not WG.previewDestination then return end
        GameTooltip:SetOwner(frame,"ANCHOR_RIGHT")
        GameTooltip:SetText(WG:PreviewPrecision(WG.previewDestination))
        GameTooltip:Show()
    end)
    statusHit:SetScript("OnLeave",function(frame)
        if GameTooltip:IsOwned(frame) then GameTooltip:Hide() end
    end)
    self.previewStatus=status
    self:AttachPreviewMap(map)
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
        -- Keep the original full-height scrollbar track independent of
        -- the header controls, as in the original Waygate sidebar.
        scroll.ScrollBar:SetPoint("TOPLEFT",panel,"TOPRIGHT",8,2)
        scroll.ScrollBar:SetPoint("BOTTOMLEFT",panel,"BOTTOMRIGHT",8,-4)
    end
    local content=CreateFrame("Frame",nil,scroll)
    content:SetSize(260,1)
    scroll:SetScrollChild(content)
    self.mapScroll=scroll
    self.mapContent=content
    scroll:HookScript("OnSizeChanged",function() WG:RefreshMapPanel() end)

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
    if type(log.ValidateTabs)=="function" then
        hooksecurefunc(log,"ValidateTabs",function() WG:PositionMapTab() end)
    end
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
    action:SetHeight(35)
    -- Secure actions must agree with the registered click phase, regardless
    -- of the player's global ActionButtonUseKeyDown setting.
    action:EnableMouse(true)
    action:RegisterForClicks("LeftButtonUp")
    action:SetAttribute("useOnKeyDown",false)
    action:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight","ADD")
    action:SetScript("PreClick",function(button)
        local entry=button.entry
        if not entry or InCombatLockdown() then return end
        if entry.inventoryState then
            button:SetAttribute("type",nil)
            WG:ClearArrivalObservation()
            return
        end
        if entry.hearthstoneGroup then
            local chosen=WG:ChooseHearthstoneVariant(entry,true)
            if chosen then setTeleportAction(button,chosen)
            else button:SetAttribute("type",nil) end
        else
            setTeleportAction(button,entry)
            if entry.housing then
                WG:ClearArrivalObservation()
                return
            end
            WG:PrepareEquipmentClick(button,entry)
            local actionType=button:GetAttribute("type")
            if actionType and actionType~="macro" then
                WG:BeginArrivalObservation(entry)
            else
                WG:ClearArrivalObservation()
            end
        end
    end)
    -- Never leave a temporary equipment macro armed if combat starts.
    -- The next out-of-combat PreClick prepares the correct action again.
    action:HookScript("PostClick",function(button)
        local entry=button.entry
        if not InCombatLockdown() and entry and entry.item and WG:IsTeleportEquipment(entry.item) then
            button:SetAttribute("type",nil)
            button:SetAttribute("macrotext",nil)
        end
    end)
    action:HookScript("OnMouseUp",function(b,mouseButton)
        if mouseButton=="RightButton" and b:IsMouseOver() then
            WG:HandleTeleportRightClick(b)
        end
    end)
    local image = action:CreateTexture(nil, "ARTWORK")
    image:SetSize(ICON_SIZE,ICON_SIZE)
    image:SetPoint("LEFT",action,"LEFT",ICON_INSET,0)
    local readyBorder=action:CreateTexture(nil,"BACKGROUND")
    readyBorder:SetPoint("TOPLEFT",image,"TOPLEFT",-2,2)
    readyBorder:SetPoint("BOTTOMRIGHT",image,"BOTTOMRIGHT",2,-2)
    readyBorder:SetColorTexture(.15,1,.25,1)
    readyBorder:Hide()
    local text = label(action, "GameFontNormalSmall")
    local place=label(action,"GameFontHighlightSmall")
    place:SetTextColor(.85,.85,.85)
    place:SetJustifyH("LEFT")
    place:SetWordWrap(false)
    text:SetJustifyH("LEFT")
    text:SetWordWrap(false)
    local cd = CreateFrame("Cooldown", nil, action, "CooldownFrameTemplate")
    cd:SetAllPoints(image)
    cd:SetDrawEdge(false)
    if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(false) end
    cd:EnableMouse(false)
    -- Explicit countdown for temporarily equipped items, independent of the
    -- player's global cooldown-number option. Other rows keep native numbers.
    local equipmentCountdown=label(cd,"GameFontHighlightSmall")
    equipmentCountdown:SetPoint("CENTER")
    equipmentCountdown:Hide()
    action:SetScript("OnEnter", function(b)
        if not WG.db.showTooltips or not b.entry then return end
        GameTooltip:SetOwner(b, "ANCHOR_LEFT")
        local target=b.entry.hearthstoneGroup and
            (b.entry.activeVariant or b.entry.variants[1]) or b.entry
        if target.housing then
            GameTooltip:SetText(WG:Name(target))
            if not target.housingReturn then
                GameTooltip:AddLine((L.HOUSING_PLOT or "Plot %d"):format(target.plotID),.85,.85,.85,true)
            end
        elseif target.spell then GameTooltip:SetSpellByID(target.spell)
        elseif target.toy and GameTooltip.SetToyByItemID then GameTooltip:SetToyByItemID(target.toy)
        else GameTooltip:SetItemByID(target.item or target.toy) end
        if b.entry.hearthstoneGroup then
            GameTooltip:AddLine(L.HOME_RANDOM,0.9,0.75,0.2)
            GameTooltip:AddLine(L.HOME_COUNT:format(#b.entry.variants),0.7,0.7,0.7)
        else
            GameTooltip:AddLine(b.entry.zoneName or L.VARIABLE,0.6,0.8,1,true)
        end
        if b.fullZone and b.fullZone~=b.entry.zoneName then
            GameTooltip:AddLine(b.fullZone,1,.85,.25,true)
        end
        if b.fullPlace then GameTooltip:AddLine(b.fullPlace,.85,.85,.85,true) end
        if b.entry.item and not b.entry.inventoryState and WG:IsTeleportEquipment(b.entry.item) then
            GameTooltip:AddLine(L.EQUIP_TIP,0.7,0.7,0.7,true)
        end
        if WG.db.previewDirectRight==true and WG:FixedDestination(b.entry) then
            GameTooltip:AddLine(L.PREVIEW_RIGHT_HINT,.7,.7,.7,true)
        end
        if b.entry.inventoryState then
            GameTooltip:AddLine(WG:AbsentTeleportLabel(b.entry),1,.8,.25,true)
            if b.entry.inventoryOwner then GameTooltip:AddLine(b.entry.inventoryOwner,.85,.85,.85,true) end
            if b.entry.inventoryState~="absent" then GameTooltip:AddLine(L.INVENTORY_CACHED,.7,.7,.7,true) end
            GameTooltip:AddLine(L.INVENTORY_TIP,.7,.7,.7,true)
        elseif not WG:IsAvailable(b.entry) then GameTooltip:AddLine(L.UNAVAILABLE, 1, 0.4, 0.4) end
        GameTooltip:Show()
    end)
    action:SetScript("OnLeave", function() GameTooltip:Hide() end)
    local row = {heading=heading,headingText=headingText,action=action,image=image,text=text,cd=cd,readyBorder=readyBorder,equipmentCountdown=equipmentCountdown,place=place}
    self.mapRows[index]=row
    return row
end

-- Use map IDs rather than localized names for faction and expansion ordering.
-- Include independent zones which may be parented to the old continents
-- instead of the expansion's overview map. Extend this table for new content.
-- Sources: https://warcraft.wiki.gg/wiki/UiMapID
-- https://www.wowhead.com/guide/list-of-zone-map-id-number-for-navigation-in-wow-and-tomtom-19501
local expansionMaps={
    [10]={[2274]=true,[2248]=true,[2214]=true,[2215]=true,[2255]=true,
        [2339]=true,[2346]=true,[2369]=true,[2371]=true,[2472]=true},
    [11]={[2537]=true,[2393]=true,[2395]=true,[2405]=true,[2406]=true,
        [2413]=true,[2424]=true,[2437]=true,[2444]=true,[2509]=true,
        [2512]=true,[2536]=true,[2541]=true,[2576]=true,[2587]=true,
        [2599]=true,[2605]=true},
}

local function currentExpansion()
    return GetClientDisplayExpansionLevel and GetClientDisplayExpansionLevel() or 11
end

local function expansionName(level)
    -- Blizzard exposes translated expansion names as global strings.
    -- GetExpansionDisplayInfo returns art assets, not a localized name.
    local name=_G["EXPANSION_NAME"..level]
    if type(name)=="string" and name~="" then return name end
    return L.CURRENT_EXPANSION
end

local function isExpansionDestination(wg,entry,maps,cache)
    if not maps or entry.home or entry.hearthstoneGroup then return false end
    if maps[tonumber(entry.continentKey)] then return true end
    local id=entry.zone or entry.continentMap
    if not id then return false end
    if cache[id]~=nil then return cache[id] end
    local first=id
    for _=1,16 do
        if maps[id] then cache[first]=true; return true end
        local info=wg:MapInfo(id)
        local parent=info and info.parentMapID
        if not parent or parent==0 or parent==id then break end
        id=parent
    end
    cache[first]=false
    return false
end

local olderContinentOrder={
    [2274]=40, [2371]=41, -- The War Within
    [1978]=50,            -- Dragon Isles
    [1550]=60,            -- Shadowlands
    [875]=70, [876]=71,   -- Zandalar / Kul Tiras (faction-adjusted below)
    [619]=80, [905]=81,   -- Broken Isles / Argus
    [572]=90,            -- Draenor
    [424]=100,           -- Pandaria
    [101]=110,           -- Outland
}

local function groupRank(key,faction)
    if key=="favorites" then return 0 end
    if key=="current" then return 1 end
    local id=tonumber(key)
    if id==12 then return faction=="Horde" and 10 or 11 end -- Kalimdor
    if id==13 then return faction=="Horde" and 11 or 10 end -- Eastern Kingdoms
    if id==113 then return 20 end -- Northrend
    if key=="housing" then return 21 end
    if id==875 or id==876 then
        local preferred=faction=="Horde" and 875 or 876
        return id==preferred and 70 or 71
    end
    if key=="~" or key=="other" then return 1000 end
    return olderContinentOrder[id] or 500
end

function WG:MapSortMode()
    local mode=self.db and self.db.mapSortMode
    if mode=="alphabetical" or mode=="custom" then return mode end
    return "smart"
end

function WG:SetMapSortMode(mode)
    if InCombatLockdown() or not self.db then return end
    if mode~="smart" and mode~="alphabetical" and mode~="custom" then return end
    self.db.mapSortMode=mode
    self:RefreshMapPanel(true)
end

-- Shared by the visible list and the ordering menu. The menu deliberately
-- ignores search and the favorites-only filter so it can reorder all
-- sections available to this character.
function WG:GetMapSections(query,favoritesOnly,faction,expansion)
    query=query or ""
    faction=faction or (UnitFactionGroup and UnitFactionGroup("player"))
    expansion=expansion or currentExpansion()
    local mode=self:MapSortMode()
    local ranks={}
    if mode=="custom" and type(self.db.mapSectionOrder)=="table" then
        for index,key in ipairs(self.db.mapSectionOrder) do
            if type(key)=="string" and not ranks[key] then ranks[key]=index end
        end
    end
    local continents, byContinent = {}, {}
    local maps,expansionCache=expansionMaps[expansion],{}
    local currentName=maps and expansionName(expansion)
    for _, entry in ipairs(self.entries or {}) do
        local available = self:IsAvailable(entry)
        local matching = query == "" or contains(entry.displayName,query) or contains(entry.destinationName,query) or contains(entry.displayZone,query) or contains(entry.zoneName,query) or contains(entry.continent,query)
        if matching and (available or entry.inventoryState) and (not favoritesOnly or self.db.favorites[entry.key]) then
            -- A favorite is promoted, not duplicated: it returns to its
            -- normal geographical group immediately when unfavorited.
            local key,name=tostring(entry.continentKey),entry.continent
            if self.db.favorites[entry.key] then
                key,name="favorites",L.FAVORITES
            elseif currentName and isExpansionDestination(self,entry,maps,expansionCache) then
                key,name="current",currentName
            end
            local group = byContinent[key]
            if not group then
                group={key=key,name=name,zones={},zoneNames={}}
                byContinent[key]=group
                table.insert(continents,group)
            end
            if not group.zones[entry.zoneName] then
                group.zones[entry.zoneName]={}
                table.insert(group.zoneNames,entry.zoneName)
            end
            table.insert(group.zones[entry.zoneName],entry)
        end
    end
    table.sort(continents,function(a,b)
        if mode=="custom" then
            local ar,br=ranks[a.key] or math.huge,ranks[b.key] or math.huge
            if ar~=br then return ar<br end
        end
        if mode=="alphabetical" then
            if a.key=="favorites" then return b.key~="favorites" end
            if b.key=="favorites" then return false end
        else
            local ar,br=groupRank(a.key,faction),groupRank(b.key,faction)
            if ar~=br then return ar<br end
        end
        if a.name~=b.name then return a.name<b.name end
        return a.key<b.key
    end)
    return continents
end

-- Preserve saved positions for sections not available on the current
-- character. Newly discovered sections are appended in smart order.
function WG:MoveMapSection(key,delta)
    if InCombatLockdown() or not self.db or (delta~=-1 and delta~=1) then return end
    local groups=self:GetMapSections("",false)
    local visible,index={},nil
    for i,group in ipairs(groups) do
        visible[i]=group.key
        if group.key==key then index=i end
    end
    if not index or not visible[index+delta] then return end
    visible[index],visible[index+delta]=visible[index+delta],visible[index]
    local result,seen,active={}, {}, {}
    for _,id in ipairs(visible) do active[id]=true end
    local previous=self.db.mapSectionOrder
    local nextVisible=1
    if self:MapSortMode()=="custom" and type(previous)=="table" then
        for _,id in ipairs(previous) do
            if type(id)=="string" and not seen[id] then
                seen[id]=true
                if active[id] then
                    result[#result+1]=visible[nextVisible]
                    nextVisible=nextVisible+1
                else
                    result[#result+1]=id
                end
            end
        end
    end
    for i=nextVisible,#visible do result[#result+1]=visible[i] end
    self.db.mapSectionOrder=result
    self:SetMapSortMode("custom")
end

function WG:BuildMapOrderMenu(root)
    local modes={{"smart",L.SORT_SMART},{"alphabetical",L.SORT_ALPHABETICAL},{"custom",L.SORT_CUSTOM}}
    for _,option in ipairs(modes) do
        local mode,title=option[1],option[2]
        root:CreateRadio(title,function() return WG:MapSortMode()==mode end,
            function() WG:SetMapSortMode(mode) end)
    end
    root:CreateDivider()
    local edit=root:CreateButton(L.SORT_EDIT)
    local groups=self:GetMapSections("",false)
    for i,group in ipairs(groups) do
        local key=group.key
        local section=edit:CreateButton(i..". "..group.name)
        section:CreateButton(L.SORT_UP,function() WG:MoveMapSection(key,-1) end):SetEnabled(i>1)
        section:CreateButton(L.SORT_DOWN,function() WG:MoveMapSection(key,1) end):SetEnabled(i<#groups)
    end
    edit:SetEnabled(#groups>1)
    root:CreateButton(L.SORT_RESET,function()
        if InCombatLockdown() then return end
        WG.db.mapSectionOrder=nil
        WG:SetMapSortMode("smart")
    end)
end

function WG:RefreshMapPanel(force)
    if not self.mapPanel or not self.mapPanel:IsShown() then return end
    if InCombatLockdown() then self.mapNeedsRefresh = true; return end
    force=force or self.mapNeedsRefresh
    self.mapNeedsRefresh = false
    local scroll = self.mapScroll
    local width = math.max(210, math.floor(scroll:GetWidth() - 12))
    self.mapContent:SetWidth(width)
    local query = (self.mapSearch:GetText() or ""):lower():match("^%s*(.-)%s*$")
    local faction=UnitFactionGroup and UnitFactionGroup("player") or nil
    local expansion=currentExpansion()
    local mode=self:MapSortMode()
    local view=self.mapView
    if not force and view and view.entries==self.entries and view.width==width
        and view.query==query and view.favorites==self.mapFavoritesOnly
        and view.faction==faction and view.expansion==expansion and view.sortMode==mode then
        self:UpdateMapCooldowns()
        return
    end
    local continents=self:GetMapSections(query,self.mapFavoritesOnly,faction,expansion)
    local rows={}
    for _,continent in ipairs(continents) do
        local ck=continent.key=="favorites" and "section:favorites"
            or continent.key=="current" and "section:expansion:"..expansion
            or continent.key=="housing" and "section:housing"
            or "c:"..continent.name
        table.insert(rows,{kind="continent",key=ck,text=continent.name})
        if query ~= "" or (not self.db.collapseAll and not self.db.collapsed[ck]) then
            table.sort(continent.zoneNames)
            for _,zone in ipairs(continent.zoneNames) do
                table.sort(continent.zones[zone],function(a,b)
                    local an,bn=a.displayName or "",b.displayName or ""
                    if an~=bn then return an<bn end
                    return tostring(a.key)<tostring(b.key)
                end)
                for _,e in ipairs(continent.zones[zone]) do table.insert(rows,{kind="teleport",entry=e}) end
            end
        end
    end
    if #rows == 0 then table.insert(rows,{kind="empty",text=L.EMPTY}) end
    local oldScroll = scroll:GetVerticalScroll()
    -- A continent header spans both columns. Every new group starts
    -- on the left, even after an odd number of teleports.
    local rowHeight,headerHeight,gap,inset=36,29,4,4
    local cellWidth=math.floor((width-2*inset-gap)/2)
    local y,column=0,0
    for index,data in ipairs(rows) do
        local w = self.mapRows[index] or self:MakeMapRow(index)
        w.heading:Hide(); w.action:Hide()
        w.action.entry=nil; w.action.fullZone=nil; w.action.fullPlace=nil
        if data.kind ~= "teleport" and column~=0 then
            y=y+rowHeight
            column=0
        end
        if data.kind == "teleport" then
            local e=data.entry
            w.action:ClearAllPoints()
            w.action:SetPoint("TOPLEFT",self.mapContent,"TOPLEFT",inset+column*(cellWidth+gap),-y)
            w.action:SetWidth(cellWidth)
            -- Pick an initial usable action. PreClick chooses another
            -- randomly when the player uses this shared hearthstone row.
            local target=e
            if e.hearthstoneGroup then
                target=self:ChooseHearthstoneVariant(e,false)
            end
            if target then
                setTeleportAction(w.action,target)
                if target.item and self:IsTeleportEquipment(target.item) then
                    w.action:SetAttribute("type",nil)
                end
            end
            w.action.entry=e
            w.image:SetTexture(e.displayIcon or self:Icon(e))
            w.cooling=nil
            w.cooldownStart,w.cooldownDuration,w.cooldownRate=nil,nil,nil
            local placeText=e.inventoryState and self:AbsentTeleportLabel(e) or e.displayPlace
            local hasPlace=placeText~=nil and placeText~=""
            positionLabels(w,hasPlace)
            local labelWidth=math.max(1,cellWidth-TEXT_LEFT-TEXT_RIGHT)
            w.action.fullZone=fitLabel(w.text,e.displayZone or e.zoneName,labelWidth)
            w.action.fullPlace=fitLabel(w.place,placeText,labelWidth)
            if e.inventoryState then
                w.action.fullPlace=e.displayPlace
                w.text:SetTextColor(.65,.65,.65)
                w.place:SetTextColor(.65,.65,.65)
            else
                w.text:SetTextColor(1,.85,.25)
                w.place:SetTextColor(.85,.85,.85)
            end
            w.action:Show()
            column=column+1
            if column==2 then y=y+rowHeight; column=0 end
        elseif data.kind=="empty" then
            w.heading:ClearAllPoints()
            w.heading:SetPoint("TOPLEFT",self.mapContent,"TOPLEFT",0,-y)
            w.heading:SetWidth(width)
            w.heading:SetText(data.text)
            w.heading.CollapseButton:Hide()
            w.heading:SetScript("OnClick",nil)
            w.heading:Show()
            y=y+headerHeight
        else
            -- Only continent rows use the Blizzard quest-group header.
            w.heading:ClearAllPoints()
            w.heading:SetPoint("TOPLEFT",self.mapContent,"TOPLEFT",0,-y)
            w.heading:SetWidth(width)
            w.heading:SetHeight(25)
            w.heading:SetText(data.text)
            w.heading:SetNormalFontObject("Game15Font_Shadow")
            w.headingText:SetTextColor(0.90,0.84,0.72)
            w.heading.CollapseButton:Show()
            w.heading.CollapseButton:UpdateCollapsedState(query=="" and self.db.collapsed[data.key] and true or false)
            w.heading:SetScript("OnClick",function()
                WG.db.collapsed[data.key]=not WG.db.collapsed[data.key] or nil
                WG:RefreshMapPanel(true)
            end)
            w.heading:Show()
            y=y+headerHeight
        end
    end
    if column~=0 then y=y+rowHeight end
    for n=#rows+1,#self.mapRows do
        local w=self.mapRows[n]; w.heading:Hide(); w.action:Hide()
        w.action.entry=nil; w.action.fullZone=nil; w.action.fullPlace=nil
    end
    self:UpdateMapCooldowns()
    self.mapContent:SetHeight(math.max(1,y))
    scroll:SetVerticalScroll(math.min(oldScroll,math.max(0,y-scroll:GetHeight())))
    self.mapView={entries=self.entries,width=width,query=query,favorites=self.mapFavoritesOnly,
        faction=faction,expansion=expansion,sortMode=mode}
end

function WG:UpdateMapCooldowns()
    if not self.mapPanel or not self.mapPanel:IsVisible() then return end
    for _,row in ipairs(self.mapRows or {}) do
        if row.action:IsShown() and row.action.entry then
            local e=row.action.entry
            local start,duration,rate
            if not e.inventoryState then start,duration,rate=self:Cooldown(e) end
            local remaining=self:RemainingFromCooldown(start,duration,rate)
            local cooling=remaining~=nil and remaining>0
            local state=not e.inventoryState and self.EquipmentTravelState and self:EquipmentTravelState(e,remaining) or nil
            if row.equipmentState~=state then
                if row.readyBorder then row.readyBorder:SetShown(state=="ready") end
                if row.equipmentCountdown then
                    local show=state=="cooling"
                    if row.cd.SetHideCountdownNumbers then row.cd:SetHideCountdownNumbers(show) end
                    row.equipmentCountdown:SetShown(show)
                end
                row.equipmentState=state
            end
            if state=="cooling" and row.equipmentCountdown then
                local countdown=self:FormatRemaining(remaining)
                if row.equipmentCountdownText~=countdown then
                    row.equipmentCountdown:SetText(countdown)
                    row.equipmentCountdownText=countdown
                end
            end
            -- Don't compare secret values or reset Blizzard's countdown every tick.
            local desaturated=cooling or e.inventoryState~=nil
            if row.desaturated~=desaturated then
                row.image:SetDesaturated(desaturated)
                row.desaturated=desaturated
            end
            if row.cooling~=cooling then
                if not cooling then row.cd:Clear() end
                row.cooling=cooling
            end
            if cooling then
                rate=rate or 1
                if row.cooldownStart~=start or row.cooldownDuration~=duration or row.cooldownRate~=rate then
                    row.cd:SetCooldown(start,duration,rate)
                    row.cooldownStart,row.cooldownDuration,row.cooldownRate=start,duration,rate
                end
            else
                row.cooldownStart,row.cooldownDuration,row.cooldownRate=nil,nil,nil
            end
        end
    end
end
