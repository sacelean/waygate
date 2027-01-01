local WG={}
function WG:PrepareEntries() end
function InCombatLockdown() return false end
local queued={}
C_Timer={After=function(delay,fn) queued[#queued+1]={delay=delay,fn=fn} end}
local function flush()
    local q=queued; queued={}
    for _,v in ipairs(q) do v.fn() end
end
WG.candidates={{spell=1},{item=2},{toy=3}}
local spellScans,itemScans,toyScans=0,0,0
Enum={SpellBookSpellBank={Player=1}}
C_SpellBook={IsSpellKnown=function() spellScans=spellScans+1; return true end}
C_Container={GetContainerNumSlots=function() itemScans=itemScans+1; return 0 end,GetContainerItemID=function() end}
function PlayerHasToy() toyScans=toyScans+1; return true end
assert(loadfile("Discovery.lua"))("Waygate",WG)
WG:ScheduleDiscovery(); flush()
local entries=WG.entries
local s,i,t=spellScans,itemScans,toyScans
WG:ScheduleDiscovery("items"); WG:ScheduleDiscovery("items")
assert(#queued==1)
flush()
assert(spellScans==s and toyScans==t and itemScans>i,"inventory-only scan")
assert(WG.entries==entries,"unchanged scan should preserve entries")
i=itemScans
WG:ScheduleDiscovery("spells"); WG:ScheduleDiscovery("toys"); flush()
assert(spellScans>s and toyScans>t and itemScans==i,"merge dirty categories")
-- Cooldowns: no duplicate queries or widget updates for unchanged values.
local W={L={}}
local function load(path) assert(loadfile(path))("Waygate",W) end
function CreateFrame() return {RegisterEvent=function() end,SetScript=function() end} end
load("Core.lua"); load("MapPanel.lua")
local calls,sets,clears=0,0,0
local now=100
function GetTime() return now end
function W:Cooldown() calls=calls+1; return 100,10,1 end
W.mapPanel={IsVisible=function() return true end}
W.mapRows={{action={IsShown=function() return true end,entry={spell=1}},
    image={SetDesaturated=function() end},
    cd={SetCooldown=function() sets=sets+1 end,Clear=function() clears=clears+1 end}}}
W:UpdateMapCooldowns(); W:UpdateMapCooldowns()
assert(calls==2 and sets==1 and clears==0)
now=111; W:UpdateMapCooldowns(); W:UpdateMapCooldowns()
assert(calls==4 and sets==1 and clears==1)
-- Equipped items must use the real slot cooldown instead of an item-ID
-- lookup, including while the equip delay is still running.
local Q={}
assert(loadfile("Core.lua"))("Waygate",Q)
function Q:TeleportEquipmentSlot() return 11 end
function GetInventoryItemCooldown(unit,slot)
    assert(unit=="player" and slot==11)
    return 111,30,1
end
C_Item={GetItemCooldown=function() error("equipped cooldown should use slot") end}
assert(Q:Remaining({item=10})==30)
now=141
assert(Q:Remaining({item=10})==0)
assert(Q:RemainingFromCooldown(nil,nil)==nil)
-- Map indicator follows the transaction without rebuilding the rows.
local green,visible,countdown,nativeHidden
local row=W.mapRows[1]
row.action.entry={item=10}
row.readyBorder={SetShown=function(_,v) green=v end}
row.equipmentCountdown={SetShown=function(_,v) visible=v end,SetText=function(_,v) countdown=v end}
row.cd.SetHideCountdownNumbers=function(_,v) nativeHidden=v end
function W:Cooldown() return 141,30,1 end
local pending=true
function W:EquipmentTravelState(_,remaining)
    if pending then return remaining>0 and "cooling" or "ready" end
end
W:UpdateMapCooldowns()
assert(not green and visible and countdown=="0:30" and nativeHidden)
now=156; W:UpdateMapCooldowns()
assert(countdown=="0:15" and visible and not green)
now=171; W:UpdateMapCooldowns()
assert(green and not visible and not nativeHidden)
pending=false; W:UpdateMapCooldowns()
assert(not green and not visible,"clear indicator after restore")
print("Waygate optimization tests passed")

-- Compact map grid and native context-menu regression checks.
local function widget()
    local w={}
    return setmetatable(w,{__index=function(_,k)
        if k=="GetUnboundedStringWidth" then
            return function(self)
                local _,n=self.value:gsub("[^\128-\191]","")
                return n*7
            end
        end
        if k=="SetText" then return function(self,v) self.value=v end end
        if k=="SetPoint" then
            return function(self,point,_,_,x,y)
                self.x,self.y=x,y
                self.points=self.points or {}
                self.points[point]={x=x,y=y}
            end
        end
        if k=="ClearAllPoints" then return function(self) self.points={} end end
        if k=="SetShown" then return function(self,v) self.shown=v end end
        if k=="SetWidth" then return function(self,v) self.width=v end end
        if k=="SetHeight" then return function(self,v) self.height=v end end
        if k=="Show" then return function(self) self.shown=true end end
        if k=="Hide" then return function(self) self.shown=false end end
        if k=="SetScript" then return function(self,_,fn) self.click=fn end end
        if k:match("^Set") or k=="ClearAllPoints" or k=="UpdateCollapsedState" then return function() end end
    end})
end
W.L.FAVORITES="Favorites"; W.L.FAVORITE_ADD="Add"; W.L.FAVORITE_REMOVE="Remove"; W.L.PREVIEW_SHOW="Map"
W.mapPanel={IsShown=function() return true end}
W.mapRows={}
W.mapScroll={GetWidth=function() return 260 end,GetHeight=function() return 75 end,
    GetVerticalScroll=function() return 200 end,SetVerticalScroll=function(self,v) self.offset=v end}
W.mapContent=widget()
W.mapSearch={GetText=function() return "" end}
W.db={favorites={},collapsed={}}
function W:UpdateMapCooldowns() end
function W:IsAvailable() return true end
function W:Icon() return 1 end
function W:MakeMapRow(index)
    local row={heading=widget(),headingText=widget(),action=widget(),image=widget(),text=widget(),place=widget()}
    row.heading.CollapseButton=widget()
    self.mapRows[index]=row
    return row
end
local function entry(i,continent,zone,place)
    return {spell=i,key="s:"..i,continentKey=continent,continent=continent,zoneName=zone,
        displayName=zone,displayZone=zone,displayPlace=place,zone=i}
end
local a=entry(1,"A","A","非常非常非常非常非常非常非常长")
a.displayZone="ÁÁÁÁÁÁÁÁÁÁÁÁÁÁÁÁ"
local b=entry(2,"A","B","City")
local c=entry(3,"A","C","")
local d=entry(4,"B","D","")
local e=entry(5,"B","E","")
W.entries={a,b,c,d,e}
W:RefreshMapPanel(true)
local r=W.mapRows
assert(r[1].heading.width==248 and r[1].heading.y==0)
assert(r[2].action.x==4 and r[2].action.y==-29)
assert(r[3].action.x==126 and r[3].action.y==-29)
assert(r[2].action.width==118 and r[4].action.x==4 and r[4].action.y==-65)
assert(r[5].heading.y==-101 and r[6].action.x==4 and r[7].action.x==126)
assert(W.mapContent.height==166 and W.mapScroll.offset==91)
assert(r[2].text.value=="ÁÁÁÁÁÁÁ..." and r[2].action.fullZone==a.displayZone)
assert(r[2].place.value=="非常非常非常非..." and r[2].action.fullPlace==a.displayPlace)
-- 24px icon at x=6 leaves an 8px gap before the two centered lines.
assert(r[2].text.points.LEFT.x==38 and r[2].text.points.RIGHT.x==-4)
assert(r[2].text.points.LEFT.y==6 and r[2].place.points.LEFT.y==-6)
assert(r[2].place.shown)
assert(r[4].text.points.LEFT.y==0 and not r[4].place.shown)
assert(r[3].text.value=="B" and r[3].action.fullZone==nil)
W.db.collapsed["c:A"]=true; W:RefreshMapPanel(true)
assert(r[2].heading.shown and r[2].heading.y==-29 and r[3].action.y==-58)
assert(not r[7].action.shown and r[7].action.entry==nil)
W.db.collapsed["c:A"]=nil
W.mapFavoritesOnly=true; W.db.favorites[b.key]=true; W:RefreshMapPanel(true)
assert(r[2].action.entry==b and W.mapContent.height==65 and W.mapScroll.offset==0)
W.mapFavoritesOnly=false; W:RefreshMapPanel(true)
local menu
GameTooltip={Hide=function() end}
MenuUtil={CreateContextMenu=function(owner,build)
    menu={}
    build(owner,{CreateButton=function(_,title,click)
        local option={title=title,click=click,enabled=true}
        function option:SetEnabled(v) self.enabled=v end
        menu[#menu+1]=option; return option
    end})
end}
function W:FixedDestination(v) return not v.variable end
local shown
function W:ShowDestination(v) shown=v end
W:OpenTeleportMenu({entry=a})
assert(#menu==3 and menu[1].title=="Add" and menu[2].title=="Map" and menu[2].enabled)
menu[1].click(); assert(W.db.favorites[a.key])
W:OpenTeleportMenu({entry=a}); assert(menu[1].title=="Remove")
menu[1].click(); assert(not W.db.favorites[a.key])
menu[2].click(); assert(shown==a)
a.variable=true; W:OpenTeleportMenu({entry=a}); assert(not menu[2].enabled)
-- Right-click defaults to the context menu. Direct navigation is opt-in,
-- and Shift + right-click (or variable destinations) still opens favorites.
local shift=false
function IsShiftKeyDown() return shift end
shown=nil
W:HandleTeleportRightClick({entry=b})
assert(menu[2].enabled and shown==nil)
W.db.previewDirectRight=true
local oldMenu=menu
W:HandleTeleportRightClick({entry=b})
assert(shown==b and menu==oldMenu)
shift=true; shown=nil
W:HandleTeleportRightClick({entry=b})
assert(menu~=oldMenu and shown==nil)
shift=false
W:HandleTeleportRightClick({entry=a})
assert(not menu[2].enabled and shown==nil)
oldMenu=menu; function InCombatLockdown() return true end
W:OpenTeleportMenu({entry=b}); assert(menu==oldMenu)
W:HandleTeleportRightClick({entry=b}); assert(menu==oldMenu and shown==nil)
menu[1].click(); assert(not W.db.favorites[a.key])
W.db.previewDirectRight=nil
print("Waygate compact grid and context menu tests passed")

-- Faction-aware section ordering is independent of translated names.
function InCombatLockdown() return false end
local faction="Horde"
function UnitFactionGroup() return faction end
function GetClientDisplayExpansionLevel() return 11 end
EXPANSION_NAME11="Midnight"
local function destination(i,key,name,zone)
    local v=entry(i,name,name,"")
    v.continentKey=tostring(key); v.zone=zone or i
    return v
end
local kalimdor=destination(11,12,"Zulu Kalimdor")
local eastern=destination(12,13,"Alpha Eastern")
local north=destination(13,113,"Beta North")
local current=destination(14,2537,"Quel'Thalas",2393)
local independent=destination(15,13,"Alpha Eastern",2509)
local twar=destination(16,2274,"Khaz Algar")
local dragon=destination(17,1978,"Dragon Isles")
local favorite=destination(18,101,"Outland")
local unknown=destination(19,"~","Unclassified")
local child=destination(20,13,"Alpha Eastern",99999)
function W:MapInfo(id)
    if id==99999 then return {parentMapID=2512} end
end
W.entries={north,dragon,eastern,unknown,current,independent,twar,favorite,kalimdor,child}
W.db.favorites={[favorite.key]=true}
W.db.collapsed={}
local function sections()
    local headers,counts={},{}
    for _,v in ipairs(W.mapRows) do
        if v.heading.shown then headers[#headers+1]=v.heading.value end
        if v.action.shown and v.action.entry then
            local k=v.action.entry.key
            counts[k]=(counts[k] or 0)+1
        end
    end
    return table.concat(headers,"|"),counts
end
W:RefreshMapPanel(true)
local order,counts=sections()
assert(order=="Favorites|Midnight|Zulu Kalimdor|Alpha Eastern|Beta North|Khaz Algar|Dragon Isles|Unclassified",order)
for _,v in ipairs(W.entries) do assert(counts[v.key]==1,"each teleport shown exactly once") end
assert(W.mapRows[2].action.entry==favorite)
faction="Alliance"; W:RefreshMapPanel()
assert(sections()=="Favorites|Midnight|Alpha Eastern|Zulu Kalimdor|Beta North|Khaz Algar|Dragon Isles|Unclassified")
W.db.favorites[favorite.key]=nil; W:RefreshMapPanel(true)
assert(sections()=="Midnight|Alpha Eastern|Zulu Kalimdor|Beta North|Khaz Algar|Dragon Isles|Outland|Unclassified")
W.db.favorites[current.key]=true
W.mapFavoritesOnly=true; W:RefreshMapPanel()
order,counts=sections()
assert(order=="Favorites" and counts[current.key]==1 and not counts[independent.key])
W.mapFavoritesOnly=false
W.mapSearch.GetText=function() return "alpha eastern" end
W:RefreshMapPanel()
order,counts=sections()
assert(order=="Midnight|Alpha Eastern" and counts[independent.key]==1 and counts[eastern.key]==1 and counts[child.key]==1)
print("Waygate faction and expansion ordering tests passed")

-- Selectable presets and manual order, saved by stable section ID.
W.mapSearch.GetText=function() return "" end
W.db.favorites={[favorite.key]=true}
W:SetMapSortMode("alphabetical")
assert(sections()=="Favorites|Alpha Eastern|Beta North|Dragon Isles|Khaz Algar|Midnight|Unclassified|Zulu Kalimdor")
W:MoveMapSection("12",-1)
assert(W:MapSortMode()=="custom")
assert(sections()=="Favorites|Alpha Eastern|Beta North|Dragon Isles|Khaz Algar|Midnight|Zulu Kalimdor|Unclassified")
W:MoveMapSection("favorites",1)
assert(sections()=="Alpha Eastern|Favorites|Beta North|Dragon Isles|Khaz Algar|Midnight|Zulu Kalimdor|Unclassified")
local saved=table.concat(W.db.mapSectionOrder,"|")
W:MoveMapSection("13",-1)
assert(table.concat(W.db.mapSectionOrder,"|")==saved,"top cannot move up")
W:SetMapSortMode("smart")
assert(sections()=="Favorites|Midnight|Alpha Eastern|Zulu Kalimdor|Beta North|Khaz Algar|Dragon Isles|Unclassified")
W:SetMapSortMode("custom")
assert(sections()=="Alpha Eastern|Favorites|Beta North|Dragon Isles|Khaz Algar|Midnight|Zulu Kalimdor|Unclassified")
W.mapFavoritesOnly=true; W:RefreshMapPanel()
assert(sections()=="Favorites")
W:MoveMapSection("12",-1)
W.mapFavoritesOnly=false; W:RefreshMapPanel()
assert(sections()=="Alpha Eastern|Favorites|Beta North|Dragon Isles|Khaz Algar|Zulu Kalimdor|Midnight|Unclassified")
-- Temporarily absent section keeps its saved position.
local all=W.entries
W.entries={north,dragon,eastern,unknown,current,independent,twar,favorite,child}
W:RefreshMapPanel()
W:MoveMapSection("favorites",-1)
W.entries=all; W:RefreshMapPanel()
assert(sections()=="Favorites|Alpha Eastern|Beta North|Dragon Isles|Khaz Algar|Zulu Kalimdor|Midnight|Unclassified")
-- A newly discovered region is appended in custom mode.
local pandaria=destination(21,424,"Pandaria")
W.entries={north,dragon,eastern,unknown,current,independent,twar,favorite,kalimdor,child,pandaria}
W:RefreshMapPanel()
assert(sections()=="Favorites|Alpha Eastern|Beta North|Dragon Isles|Khaz Algar|Zulu Kalimdor|Midnight|Unclassified|Pandaria")
-- Menu integration, disabled movement at boundaries and resetting.
local function menuNode(title,click)
    local n={title=title,click=click,children={},enabled=true}
    function n:SetEnabled(v) self.enabled=v end
    function n:CreateButton(label,fn)
        local child=menuNode(label,fn); self.children[#self.children+1]=child; return child
    end
    function n:CreateRadio(label,selected,fn)
        local child=self:CreateButton(label,fn); child.selected=selected; return child
    end
    function n:CreateDivider() self:CreateButton("divider") end
    return n
end
for _,k in ipairs({"SORT_SMART","SORT_ALPHABETICAL","SORT_CUSTOM","SORT_EDIT","SORT_UP","SORT_DOWN","SORT_RESET"}) do W.L[k]=k end
local root=menuNode("root")
W:BuildMapOrderMenu(root)
assert(root.children[3].selected())
local edit=root.children[5]
assert(edit.enabled and #edit.children==9)
assert(not edit.children[1].children[1].enabled and not edit.children[9].children[2].enabled)
root.children[6].click()
assert(W:MapSortMode()=="smart" and W.db.mapSectionOrder==nil)
print("Waygate selectable section order tests passed")

-- Expansion headers use the client's translated name and a localized fallback.
EXPANSION_NAME11="Localized expansion"
W:RefreshMapPanel(true)
assert(sections():find("Localized expansion",1,true))
EXPANSION_NAME11=nil
W.L.CURRENT_EXPANSION="Current expansion (localized)"
W:RefreshMapPanel(true)
assert(sections():find("Current expansion (localized)",1,true))

-- Housing actions use Blizzard secure types and recycled rows clear house attributes.
local oldMake=W.MakeMapRow
function W:MakeMapRow(index)
    local row=oldMake(self,index)
    row.action.attributes={}
    row.action.SetAttribute=function(button,key,value) button.attributes[key]=value end
    return row
end
W.mapRows={}
W.db.favorites={}; W.db.collapsed={}; W.db.collapseAll=nil; W.db.mapSortMode="smart"
W.mapFavoritesOnly=false
W.mapSearch.GetText=function() return "" end
local home={housing=true,houseGUID="house-a",neighborhoodGUID="neighborhood-a",plotID=3,
    key="housing:house-a",continentKey="housing",continent="Housing",zoneName="Example",
    displayName="Home",displayZone="Example",displayPlace="Home"}
W.entries={home}
W:RefreshMapPanel(true)
local attrs=W.mapRows[2].action.attributes
assert(attrs.type=="teleporthome" and attrs["house-guid"]=="house-a" and attrs["house-plot-id"]==3)
local back={housing=true,housingReturn=true,key="housing:return",continentKey="housing",continent="Housing",
    zoneName="Housing",displayName="Return",displayZone="Return"}
W.entries={back}; W:RefreshMapPanel(true)
assert(attrs.type=="returnhome" and attrs["house-guid"]==nil and attrs["house-plot-id"]==nil)
W.entries={a}; W:RefreshMapPanel(true)
assert(attrs.type=="spell" and attrs["house-neighborhood-guid"]==nil)
print("Waygate housing secure action tests passed")

-- Context and settings menu actions restore hidden entries, and all owned
-- hearthstone appearances remain selectable even when disabled.
W.L.IGNORE_ADD="Hide"; W.L.IGNORE_EMPTY="Empty"; W.L.HOME_APPEARANCES="Appearances"
W.db.ignored={}
function W:IsIgnored(v) return self.db.ignored[type(v)=="table" and v.key or v]~=nil end
function W:SetIgnored(v,hide)
    local k=type(v)=="table" and v.key or v
    self.db.ignored[k]=hide and k or nil
    return true
end
W:OpenTeleportMenu({entry=a})
assert(menu[3].title=="Hide"); menu[3].click(); assert(W:IsIgnored(a))
local ignoredMenu=menuNode("ignored")
W:BuildIgnoreMenu(ignoredMenu)
assert(#ignoredMenu.children==1)
ignoredMenu.children[1].click(); assert(not W:IsIgnored(a))
function W:Name(v) return v.key end
W.hearthstoneAppearances={{key="i:6948"},{key="t:64488"}}
local appearanceMenu=menuNode("appearances")
function appearanceMenu:CreateCheckbox(title,selected,click)
    local n=self:CreateButton(title,click); n.selected=selected; return n
end
W:BuildHearthstoneAppearanceMenu(appearanceMenu)
assert(#appearanceMenu.children==2 and appearanceMenu.children[1].selected())
appearanceMenu.children[1].click()
assert(not appearanceMenu.children[1].selected())
appearanceMenu.children[1].click()
assert(appearanceMenu.children[1].selected())
print("Waygate ignore menu tests passed")

-- An absent row remains visible and supports map preview, but never arms an
-- item action (including when recycling a previously available row).
function W:IsAvailable(v) return v.available~=false end
function W:AbsentTeleportLabel() return "Item absent" end
function W:IsTeleportEquipment() return false end
W.db.ignored={}; W.db.favorites={}; W.db.collapsed={}; W.db.mapSortMode="smart"
W.entries={{item=103678,key="i:103678",zone=554,continentKey="424",continent="Pandaria",
    zoneName="Timeless Isle",displayZone="Timeless Isle",displayName="Artifact",available=true}}
W:RefreshMapPanel(true)
local absentRow=W.mapRows[2]
assert(absentRow.action.attributes.type=="item")
W.entries[1].available=false; W.entries[1].inventoryState="absent"
W:RefreshMapPanel(true)
assert(absentRow.action.shown and absentRow.action.attributes.type==nil and absentRow.action.attributes.item==nil)
assert(absentRow.place.shown and absentRow.place.value:find("Item",1,true))
W.entries[1].available=true; W.entries[1].inventoryState=nil
W:RefreshMapPanel(true)
assert(absentRow.action.attributes.type=="item")
print("Waygate absent row secure action tests passed")
