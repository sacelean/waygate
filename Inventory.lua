local _, WG = ...
local L = WG.L or {}

-- Store only confirmed teleport IDs, not a second copy of the inventory.
local function history(self,create)
    local who=UnitGUID and UnitGUID("player")
    if not who or not self.db then return end
    if type(self.db.teleportHistory)~="table" then
        if not create then return end
        self.db.teleportHistory={}
    end
    local h=self.db.teleportHistory[who]
    if type(h)~="table" and create then h={}; self.db.teleportHistory[who]=h end
    return type(h)=="table" and h or nil
end

function WG:RememberTeleportItems(items)
    if not self.db or self.db.rememberTeleports==false then return end
    local h=history(self,true)
    if not h then return end
    for id,meta in pairs(items) do
        -- Keep the shared hearthstone row limited to usable appearances.
        if not meta.home then h[id]=true end
    end
end

function WG:ForgetTeleportItem(id)
    if not self.db or InCombatLockdown() then return end
    local h=history(self,false)
    if h then h[id]=nil end
    self:ScheduleDiscovery("inventory")
end

local function call(api,name,...)
    local fn=api and api[name]
    if type(fn)~="function" then return end
    local ok,result=pcall(fn,...)
    if ok then return result end
end

local function positive(n) return type(n)=="number" and n>0 end

-- Public Syndicator API (not its SavedVariables). Locations are cached reports,
-- never evidence that a secure action can be armed or the item transferred.
local function location(api,current,id,alts)
    local info=call(api,"GetInventoryInfoByItemID",id,false,false)
    if type(info)~="table" then return end
    local personal,mail,other
    if type(info.characters)=="table" then
        for _,c in pairs(info.characters) do
            if type(c)=="table" and type(c.character)=="string" and type(c.realmNormalized)=="string" then
                local full=c.character.."-"..c.realmNormalized
                if full==current then
                    personal=personal or positive(c.bank)
                    mail=mail or positive(c.mail)
                elseif alts and (positive(c.bags) or positive(c.bank) or positive(c.equipped) or positive(c.mail)) then
                    if not other or full<other then other=full end
                end
            end
        end
    end
    if personal then return "bank" end
    if type(info.warband)=="table" then
        for _,count in pairs(info.warband) do
            if positive(count) then return "warband" end
        end
    end
    if mail then return "mail" end
    if other then return "alt",other end
end

function WG:AbsentTeleportItems(registry,live,eligible)
    local result={}
    if not self.db or self.db.showAbsentTeleports==false then return result end
    local ids={}
    local h=self.db.rememberTeleports~=false and history(self,false)
    for id in pairs(h or {}) do ids[id]=true end
    local api=self.db.useSyndicator~=false and Syndicator and Syndicator.API
    local current=call(api,"GetCurrentCharacter")
    if type(current)~="string" or call(api,"IsReady")~=true then api=nil end
    if api then for id in pairs(registry) do ids[id]=true end end
    for id in pairs(ids) do
        if not live[id] and eligible(id) then
            local meta=registry[id] or {}
            if not meta.home then
                local state,owner
                if api then state,owner=location(api,current,id,self.db.showAltTeleports==true) end
                if state or (h and h[id]) then
                    result[id]={metadata=meta,state=state or "absent",owner=owner}
                end
            end
        end
    end
    return result
end

function WG:AbsentTeleportLabel(entry)
    local keys={bank="INVENTORY_BANK",warband="INVENTORY_WARBAND",mail="INVENTORY_MAIL",alt="INVENTORY_ALT",absent="INVENTORY_ABSENT"}
    return L[keys[entry.inventoryState] or "INVENTORY_ABSENT"]
end

function WG:BuildInventoryMenu(root)
    local function toggle(key,title,default)
        root:CreateCheckbox(title,function()
            local value=WG.db[key]
            if value==nil then return default end
            return value==true
        end,function()
            if InCombatLockdown() then return end
            local value=WG.db[key]
            if value==nil then value=default end
            WG.db[key]=not value
            WG:ScheduleDiscovery("inventory")
        end)
    end
    toggle("showAbsentTeleports",L.INVENTORY_SHOW,true)
    toggle("rememberTeleports",L.INVENTORY_REMEMBER,true)
    toggle("useSyndicator",L.INVENTORY_SYNDICATOR,true)
    toggle("showAltTeleports",L.INVENTORY_ALTS,false)
end
