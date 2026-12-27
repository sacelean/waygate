local _, TC = ...
local function txt(parent,size,template)
    local f=parent:CreateFontString(nil,"OVERLAY",template or "GameFontNormal")
    if f.SetFont and size then local path,_,flags=f:GetFont(); if path then f:SetFont(path,size,flags) end end
    return f
end
local function button(parent,label,width,height,click)
    local b=CreateFrame("Button",nil,parent,"UIPanelButtonTemplate")
    b:SetSize(width,height); b:SetText(label); b:SetScript("OnClick",click)
    return b
end
local function match(text,query) return (text or ""):lower():find(query,1,true) ~= nil end
function TC:InitializeUI()
    local f=CreateFrame("Frame","WaygateFrame",UIParent,"BackdropTemplate")
    self.frame=f; f:SetSize(535,590); f:SetClampedToScreen(true)
    f:SetScale(self.db.scale or 1)
    f:SetBackdrop({bgFile="Interface\\DialogFrame\\UI-DialogBox-Background",edgeFile="Interface\\DialogFrame\\UI-DialogBox-Border",tile=true,tileSize=32,edgeSize=32,insets={left=10,right=10,top=10,bottom=10}})
    if self.db.pos then f:SetPoint(self.db.pos.point or "CENTER",UIParent,"BOTTOMLEFT",self.db.pos.x or 0,self.db.pos.y or 0)
    else f:SetPoint("CENTER") end
    f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(frame) if not TC.db.locked then frame:StartMoving() end end)
    f:SetScript("OnDragStop",function(frame)
        frame:StopMovingOrSizing()
        local cx,cy=frame:GetCenter(); local ux,uy=UIParent:GetBottomLeft()
        if cx and cy and ux and uy then TC.db.pos={point="CENTER",x=cx-ux-UIParent:GetWidth()/2,y=cy-uy-UIParent:GetHeight()/2} end
    end)
    f:SetFrameStrata("DIALOG")
    local title=txt(f,16,"GameFontNormalLarge"); title:SetPoint("TOP",0,-18); title:SetText("Waygate")
    local close=CreateFrame("Button",nil,f,"UIPanelCloseButton"); close:SetPoint("TOPRIGHT",-4,-4)
    local search=CreateFrame("EditBox",nil,f,"SearchBoxTemplate")
    self.search=search; search:SetSize(298,25); search:SetPoint("TOPLEFT",25,-52)
    search:SetAutoFocus(false)
    search:SetScript("OnTextChanged",function(box,user)
        if SearchBoxTemplate_OnTextChanged then SearchBoxTemplate_OnTextChanged(box) end
        if user then TC:Refresh() end
    end)
    search:SetScript("OnEscapePressed",function(box) box:ClearFocus() end)
    local settings=button(f,"Opciones",86,24,function() TC:ToggleSettings() end)
    settings:SetPoint("TOPRIGHT",-22,-52)
    local opts=CreateFrame("Frame",nil,f,"BackdropTemplate")
    self.options=opts; opts:SetSize(485,110); opts:SetPoint("TOP",0,-83)
    opts:SetBackdrop({bgFile="Interface\\DialogFrame\\UI-DialogBox-Background"}); opts:Hide()
    local function optCheck(label,key,x,y)
        local c=CreateFrame("CheckButton",nil,opts,"UICheckButtonTemplate")
        c:SetPoint("TOPLEFT",x,y); c:SetChecked(TC.db[key])
        local text=txt(c,12,"GameFontHighlightSmall"); text:SetPoint("LEFT",c,"RIGHT",0,0); text:SetText(label)
        c:SetScript("OnClick",function(cb) TC.db[key]=cb:GetChecked() and true or false; TC:Refresh(); TC:AttachIntegration() end)
    end
    optCheck("Ocultar bloqueados","hideMissing",10,-6)
    optCheck("Tooltips","showTooltips",210,-6)
    optCheck("Botón en PvE","showPVEButton",10,-39)
    optCheck("Pestaña del mapa","showMapButton",210,-39)
    optCheck("Bloquear posición","locked",10,-72)
    local collapse=button(f,"Plegar todo",100,22,function()
        TC.db.collapseAll=not TC.db.collapseAll
        TC.db.collapsed={}
        TC:Refresh()
    end)
    collapse:SetPoint("TOPLEFT",25,-85)
    local favorites=button(f,"Favoritos",105,22,function()
        TC.favoritesOnly=not TC.favoritesOnly; TC:Refresh()
    end)
    favorites:SetPoint("LEFT",collapse,"RIGHT",7,0)
    local all=button(f,"Todos",75,22,function() TC.favoritesOnly=false; TC.search:SetText(""); TC:Refresh() end)
    all:SetPoint("LEFT",favorites,"RIGHT",7,0)
    self.scroll=CreateFrame("ScrollFrame","WaygateScroll",f,"UIPanelScrollFrameTemplate")
    self.scroll:SetPoint("TOPLEFT",25,-117); self.scroll:SetPoint("BOTTOMRIGHT",-48,36)
    local content=CreateFrame("Frame",nil,self.scroll); self.content=content
    content:SetSize(447,1); self.scroll:SetScrollChild(content)
    local hint=txt(f,11,"GameFontDisableSmall"); hint:SetPoint("BOTTOMLEFT",25,17)
    hint:SetText("Clic para teleportar - marcar favoritos - /tp para abrir")
    self.widgets={}
    f:Hide()
end
function TC:ToggleSettings()
    if not self.frame then return end
    if not self.frame:IsShown() then self.frame:Show() end
    if self.options:IsShown() then self.options:Hide() else self.options:Show() end
end
function TC:Toggle()
    if not self.frame then return end
    if self.frame:IsShown() then self.frame:Hide() else self.frame:Show(); self:Refresh() end
end
function TC:MakeWidget(index)
    local root=self.content
    local group=CreateFrame("Button",nil,root)
    group:SetSize(440,30)
    local bg=group:CreateTexture(nil,"BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(0.2,0.3,0.42,0.45)
    local heading=txt(group,13,"GameFontNormal"); heading:SetPoint("LEFT",8,0)
    local action=CreateFrame("Button",nil,root,"SecureActionButtonTemplate")
    action:SetSize(390,29); action:RegisterForClicks("LeftButtonUp")
    local icon=action:CreateTexture(nil,"ARTWORK"); icon:SetSize(24,24); icon:SetPoint("LEFT",5,0)
    local name=txt(action,12,"GameFontHighlight"); name:SetPoint("LEFT",icon,"RIGHT",7,0); name:SetWidth(286); name:SetJustifyH("LEFT"); name:SetWordWrap(false)
    local cd=CreateFrame("Cooldown",nil,action,"CooldownFrameTemplate"); cd:SetAllPoints(icon); cd:SetDrawEdge(false)
    local star=CreateFrame("CheckButton",nil,root,"UICheckButtonTemplate")
    star:SetSize(25,25)
    star:SetScript("OnClick",function(b)
        local e=b.entry; if not e then return end
        TC.db.favorites[e.key]=b:GetChecked() and true or nil
        TC:Refresh()
    end)
    action:SetScript("OnEnter",function(b)
        if not TC.db.showTooltips or not b.entry then return end
        GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
        local e=b.entry
        if e.spell then GameTooltip:SetSpellByID(e.spell)
        elseif e.item or e.toy then GameTooltip:SetItemByID(e.item or e.toy) end
        GameTooltip:AddLine(e.zoneName or "Destino variable",0.6,0.8,1)
        if not TC:IsAvailable(e) then GameTooltip:AddLine("No desbloqueado / no disponible",1,0.45,0.45) end
        GameTooltip:Show()
    end)
    action:SetScript("OnLeave",function() GameTooltip:Hide() end)
    local w={group=group,heading=heading,action=action,icon=icon,label=name,star=star,cd=cd}
    self.widgets[index]=w
    return w
end
function TC:Refresh()
    if not self.db or not self.frame then return end
    if InCombatLockdown() then self.needsRefresh=true; return end
    self.needsRefresh=false
    self:PrepareEntries()
    local q=self.search:GetText():lower(); q=q:gsub("^%s+",""):gsub("%s+$","")
    local byContinent={}; local continents={}
    for _,e in ipairs(self.entries) do
        local visible=(not self.db.hideMissing or self:IsAvailable(e)) and (not self.favoritesOnly or self.db.favorites[e.key])
        local itemName=self:Name(e)
        if visible and (q=="" or match(itemName,q) or match(e.continent,q) or match(e.zoneName,q)) then
            local c=byContinent[e.continentKey]
            if not c then c={name=e.continent,zones={},zoneKeys={}}; byContinent[e.continentKey]=c; table.insert(continents,c) end
            local z=c.zones[e.zoneName]
            if not z then z={}; c.zones[e.zoneName]=z; table.insert(c.zoneKeys,e.zoneName) end
            table.insert(z,e)
        end
    end
    table.sort(continents,function(a,b) return a.name<b.name end)
    local rows={}
    for _,c in ipairs(continents) do
        local cKey="c:"..c.name
        table.insert(rows,{type="continent",label=c.name,key=cKey})
        if q~="" or (not self.db.collapseAll and not self.db.collapsed[cKey]) then
            table.sort(c.zoneKeys)
            for _,zone in ipairs(c.zoneKeys) do
                local zKey="z:"..c.name..":"..zone
                table.insert(rows,{type="zone",label=zone,key=zKey})
                if q~="" or not self.db.collapsed[zKey] then
                    table.sort(c.zones[zone],function(a,b)
                        local af=self.db.favorites[a.key] and 1 or 0
                        local bf=self.db.favorites[b.key] and 1 or 0
                        if af~=bf then return af>bf end
                        return self:Name(a)<self:Name(b)
                    end)
                    for _,e in ipairs(c.zones[zone]) do table.insert(rows,{type="entry",e=e}) end
                end
            end
        end
    end
    if #rows==0 then table.insert(rows,{type="empty",label="No se encontraron teletransportes"}) end
    local initial=self.scroll:GetVerticalScroll()
    for index,row in ipairs(rows) do
        local w=self.widgets[index] or self:MakeWidget(index)
        local y=-(index-1)*31
        w.group:Hide(); w.action:Hide(); w.star:Hide()
        if row.type=="entry" then
            local e=row.e
            w.action:ClearAllPoints(); w.action:SetPoint("TOPLEFT",self.content,"TOPLEFT",17,y)
            w.star:ClearAllPoints(); w.star:SetPoint("TOPRIGHT",self.content,"TOPRIGHT",-7,y)
            w.action:SetAttribute("type",e.spell and "spell" or "item")
            if e.spell then w.action:SetAttribute("spell",e.spell); w.action:SetAttribute("item",nil)
            else w.action:SetAttribute("spell",nil); w.action:SetAttribute("item","item:"..(e.item or e.toy)) end
            w.action.entry=e; w.star.entry=e
            w.icon:SetTexture(self:Icon(e))
            local available=self:IsAvailable(e)
            w.icon:SetDesaturated(not available)
            w.label:SetText(self:Name(e))
            w.label:SetTextColor(available and 1 or 0.53,available and 1 or 0.53,available and 1 or 0.53)
            w.star:SetChecked(self.db.favorites[e.key] and true or false)
            local start,duration,modRate=self:Cooldown(e)
            if type(start)=="number" and type(duration)=="number" and duration>1 then
                w.cd:SetCooldown(start,duration,modRate or 1)
            else w.cd:Clear() end
            w.action:Show(); w.star:Show()
        else
            w.group:ClearAllPoints(); w.group:SetPoint("TOPLEFT",self.content,"TOPLEFT",row.type=="zone" and 10 or 0,y)
            w.heading:SetText((row.type=="continent" and (self.db.collapsed[row.key] and "+ " or "- ") or row.type=="zone" and (self.db.collapsed[row.key] and "  + " or "  - ") or "")..row.label)
            if row.type=="zone" then w.heading:SetTextColor(0.77,0.84,0.95)
            else w.heading:SetTextColor(1,0.82,0.2) end
            w.group:SetScript("OnClick",function()
                if row.key then TC.db.collapsed[row.key]=not TC.db.collapsed[row.key] or nil; TC:Refresh() end
            end)
            w.group:Show()
        end
    end
    for i=#rows+1,#self.widgets do
        local w=self.widgets[i]; w.group:Hide(); w.action:Hide(); w.star:Hide()
    end
    self.content:SetHeight(math.max(1,#rows*31))
    self.scroll:SetVerticalScroll(math.min(initial,math.max(0,#rows*31-self.scroll:GetHeight())))
    if self.RefreshMapPanel then self:RefreshMapPanel() end
end
function TC:AttachIntegration()
    if not self.db then return end
    local function attach(frame,key,label,x)
        if not frame then return end
        local prop="WaygateButton"
        local b=frame[prop]
        if not b then
            b=button(frame,label,54,22,function() TC:Toggle() end)
            b:SetPoint("TOPRIGHT",frame,"TOPRIGHT",x,-30)
            frame[prop]=b
        end
        b:SetShown(self.db[key])
    end
    attach(PVEFrame,"showPVEButton","TP",-85)
    if self.InitializeMapPanel then self:InitializeMapPanel() end
    if self.SyncMapPanel then self:SyncMapPanel() end
end
