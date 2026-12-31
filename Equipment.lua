local _, WG = ...
local L = WG.L or setmetatable({}, {__index=function(_,key) return key end})
-- Character-specific transaction, persisted across loading screens/reloads.
local slots={INVTYPE_HEAD={1},INVTYPE_NECK={2},INVTYPE_SHOULDER={3},INVTYPE_BODY={4},INVTYPE_CHEST={5},INVTYPE_ROBE={5},INVTYPE_WAIST={6},INVTYPE_LEGS={7},INVTYPE_FEET={8},INVTYPE_WRIST={9},INVTYPE_HAND={10},INVTYPE_FINGER={11,12},INVTYPE_TRINKET={13,14},INVTYPE_CLOAK={15}}
local function say(msg) print("|cffffd060Waygate:|r "..msg) end
local function character()
    return UnitGUID("player")
end
local function pending(self)
    if not self.db or not character() then return end
    self.db.equipmentTransactions=self.db.equipmentTransactions or {}
    local old=self.db.temporaryEquipment
    if old and old.character then self.db.equipmentTransactions[old.character]=old; self.db.temporaryEquipment=nil end
    return self.db.equipmentTransactions[character()]
end
local function clear(self) if self.db and self.db.equipmentTransactions and character() then self.db.equipmentTransactions[character()]=nil end end
local loading=false
local function equipped(slot) return GetInventoryItemID("player",slot) end
local function link(slot) return GetInventoryItemLink("player",slot) end
local function guid(slot)
    if C_Item and C_Item.GetItemGUID and ItemLocation then
        local loc=ItemLocation:CreateFromEquipmentSlot(slot)
        if loc and C_Item.DoesItemExist(loc) then return C_Item.GetItemGUID(loc) end
    end
end
local function matches(p)
    return equipped(p.slot)==p.item and (not p.teleportGUID or guid(p.slot)==p.teleportGUID)
end
local function originalMatches(p)
    if not p.original then return not equipped(p.slot) end
    if p.originalGUID then return guid(p.slot)==p.originalGUID end
    return link(p.slot)==p.original
end
local function verify(self,p,settled)
    if pending(self)~=p then return true end
    if loading then return false end
    if originalMatches(p) then clear(self); return true end
    if settled and not matches(p) and equipped(p.slot) then
        -- Missing GUIDs can be transient after a loading screen or item swap.
        -- A confirmed different item is a manual replacement: leave it alone.
        local currentGUID=guid(p.slot)
        if (not p.originalGUID and not p.teleportGUID) or currentGUID then
            if (not p.originalGUID or currentGUID~=p.originalGUID)
                and (not p.teleportGUID or currentGUID~=p.teleportGUID) then
                clear(self)
                return true
            end
        end
    end
    return false
end
-- A successful equipment API call is not a synchronous inventory update.
-- Keep the transaction until the exact original item is visible, without
-- repeating the swap while the server/client are settling.
local function checkRestore(self,p)
    local delays={0.5,1,2,2}
    local function check(index)
        C_Timer.After(delays[index],function()
            if self.equipmentRestoreInFlight~=p then return end
            if pending(self)~=p or verify(self,p) then
                self.equipmentRestoreInFlight=nil
                return
            end
            if loading or InCombatLockdown() then
                self.equipmentRestoreInFlight=nil
                return
            end
            if index<#delays then check(index+1); return end
            self.equipmentRestoreInFlight=nil
            if verify(self,p,true) then return end
            p.warned=true
            say(p.original and L.RESTORE_FAIL or L.EMPTY_SLOT)
        end)
    end
    check(1)
end
function WG:IsTeleportEquipment(id)
    if not C_Item or not C_Item.GetItemInfoInstant then return false end
    local _,_,_,location=C_Item.GetItemInfoInstant(id)
    return slots[location]~=nil
end
-- Use the actual equipped slot: an item-ID cooldown can miss the equip delay.
function WG:TeleportEquipmentSlot(entry)
    if not entry or not entry.item then return end
    local p=pending(self)
    if p and p.item==entry.item and matches(p) then return p.slot end
    if not C_Item or not C_Item.GetItemInfoInstant then return end
    local _,_,_,location=C_Item.GetItemInfoInstant(entry.item)
    for _,slot in ipairs(slots[location] or {}) do
        if equipped(slot)==entry.item then return slot end
    end
end

-- Only a Waygate-owned temporary transaction gets the green ready indicator.
-- Keep it off while equipping, casting, restoring, or cooldown data is unknown.
function WG:EquipmentTravelState(entry,remaining)
    local p=pending(self)
    if not p or not entry or entry.item~=p.item then return end
    if p.restore then return "restoring" end
    if self.equipmentEquipInFlight==p or not matches(p) then return "equipping" end
    if p.attempted and (p.castGUID or p.awaitingCast) then return "casting" end
    if remaining==nil then return "waiting" end
    if remaining>0 then return "cooling" end
    if InCombatLockdown() then return "waiting" end
    return "ready"
end

local function originalBag(p)
    if not p.originalGUID or not C_Container or not ItemLocation or not C_Item.GetItemGUID then return end
    for bag=0,(NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4) do
        for slot=1,(C_Container.GetContainerNumSlots(bag) or 0) do
            local loc=ItemLocation:CreateFromBagAndSlot(bag,slot)
            if C_Item.DoesItemExist(loc) and C_Item.GetItemGUID(loc)==p.originalGUID then return bag,slot end
        end
    end
end

local function freeBagSlot()
    if not C_Container or not C_Container.GetContainerNumSlots or not C_Container.GetContainerItemID then return end
    for bag=0,(NUM_BAG_SLOTS or 4) do
        local family
        if C_Container.GetContainerNumFreeSlots then
            local _,bagFamily=C_Container.GetContainerNumFreeSlots(bag)
            family=bagFamily
        end
        if not family or family==0 then
            for slot=1,(C_Container.GetContainerNumSlots(bag) or 0) do
                if not C_Container.GetContainerItemID(bag,slot) then return bag,slot end
            end
        end
    end
end
function WG:RestoreTeleportEquipment(expected,manual)
    local p=pending(self)
    if not p or (expected and p~=expected) or not p.restore or loading or InCombatLockdown() then return end
    if self.equipmentRestoreInFlight==p then return end
    if verify(self,p) then return end
    if p.warned and not manual then return end
    p.warned=nil
    self.equipmentRestoreInFlight=p
    local equip=C_Item and C_Item.EquipItemByName or EquipItemByName
    local bag,slot=originalBag(p)
    if not p.original then bag,slot=freeBagSlot() end
    -- Never touch an occupied cursor or overwrite a different equipped item.
    if matches(p) and CursorHasItem and not CursorHasItem() and (not GetCursorInfo or not GetCursorInfo()) then
        if bag and C_Container.PickupContainerItem and PickupInventoryItem then
            pcall(function()
                if not p.original then
                    PickupInventoryItem(p.slot)
                    if CursorHasItem() then C_Container.PickupContainerItem(bag,slot) end
                    -- If the bag rejected the item, return it to its original slot.
                    if CursorHasItem() then PickupInventoryItem(p.slot) end
                else
                    C_Container.PickupContainerItem(bag,slot)
                    if CursorHasItem() then PickupInventoryItem(p.slot) end
                    if CursorHasItem() then C_Container.PickupContainerItem(bag,slot) end
                end
            end)
        elseif p.original and not p.originalGUID and equip then
            pcall(equip,p.original,p.slot)
        end
    end
    checkRestore(self,p)
end
function WG:PrepareEquipmentClick(button,entry)
    if not entry or not entry.item or InCombatLockdown() or not self:IsTeleportEquipment(entry.item) then return end
    local p=pending(self)
    if p then
        if p.restore then
            if verify(self,p) then
                -- The previous operation is over; proceed with a new action.
            elseif self.equipmentRestoreInFlight==p then
                button:SetAttribute("type",nil)
                return
            elseif entry.item==p.item then
                if loading or not matches(p) or not p.original then
                    button:SetAttribute("type",nil)
                    self:RestoreTeleportEquipment(p,true)
                    return
                end
                button:SetAttribute("type","macro")
                local bag,slot=originalBag(p)
                if p.originalGUID and not bag then button:SetAttribute("type",nil); say(L.RESTORE_FAIL); return end
                button:SetAttribute("macrotext","/equipslot "..p.slot.." "..(bag and (bag.." "..slot) or p.original))
                p.warned=nil
                self.equipmentRestoreInFlight=p
                checkRestore(self,p)
                return
            else
                button:SetAttribute("type",nil)
                say(L.RESTORE_FIRST)
                return
            end
        elseif entry.item~=p.item then
            button:SetAttribute("type",nil)
            say(L.FINISH_FIRST)
            return
        elseif matches(p) then
            local remaining=self:Remaining(entry)
            if self:EquipmentTravelState(entry,remaining)~="ready" then
                button:SetAttribute("type",nil)
                return
            end
            p.teleportGUID=p.teleportGUID or guid(p.slot)
            p.attempted=true
            p.castGUID=nil
            p.awaitingCast=true
            -- A rejected secure action can produce no cast event. Permit a
            -- deliberate retry after a short grace period instead of getting stuck.
            C_Timer.After(2,function()
                if pending(self)==p then p.awaitingCast=nil end
            end)
            return
        else
            if self.equipmentEquipInFlight==p then button:SetAttribute("type",nil); return end
            clear(self)
        end
    end
    if not C_Item or not C_Item.GetItemInfoInstant then return end
    local _,_,_,location=C_Item.GetItemInfoInstant(entry.item)
    local choices=slots[location]
    if not choices then return end
    for _,slot in ipairs(choices) do if equipped(slot)==entry.item then return end end
    local slot=choices[1]
    for _,candidate in ipairs(choices) do
        if not equipped(candidate) then slot=candidate; break end
    end
    local original=link(slot)
    -- Avoid replacing an item whose exact link has not loaded.
    if equipped(slot) and not original then
        button:SetAttribute("type",nil)
        say(L.LOAD_WAIT)
        return
    end
    local _,spell
    if C_Item.GetItemSpell then _,spell=C_Item.GetItemSpell(entry.item) end
    if not spell then button:SetAttribute("type",nil); say(L.LOAD_WAIT); return end
    local who=character()
    if not who or not self.db then button:SetAttribute("type",nil); return end
    self.db.equipmentTransactions=self.db.equipmentTransactions or {}
    local transaction={character=who,slot=slot,item=entry.item,original=original,originalGUID=guid(slot),spell=spell}
    self.db.equipmentTransactions[who]=transaction
    self.equipmentEquipInFlight=transaction
    C_Timer.After(1,function()
        if self.equipmentEquipInFlight==transaction then self.equipmentEquipInFlight=nil end
        if pending(self)~=transaction then return end
        if matches(transaction) then transaction.teleportGUID=guid(slot)
        elseif originalMatches(transaction) then clear(self)
        else say(L.RESTORE_FAIL); clear(self) end
    end)
    button:SetAttribute("type","macro")
    button:SetAttribute("macrotext","/equipslot "..slot.." item:"..entry.item)
    say(L.EQUIP_READY)
end
local frame=CreateFrame("Frame")
for _,event in ipairs({"UNIT_SPELLCAST_SENT","UNIT_SPELLCAST_START","UNIT_SPELLCAST_SUCCEEDED","UNIT_SPELLCAST_FAILED","UNIT_SPELLCAST_INTERRUPTED","PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","PLAYER_EQUIPMENT_CHANGED","LOADING_SCREEN_ENABLED","LOADING_SCREEN_DISABLED"}) do
    pcall(frame.RegisterEvent,frame,event)
end
frame:SetScript("OnEvent",function(_,event,unit,cast,spell,extra)
    if event=="LOADING_SCREEN_ENABLED" then loading=true; return end
    if event=="LOADING_SCREEN_DISABLED" then loading=false end
    local p=pending(WG)
    if not p then return end
    if event=="LOADING_SCREEN_DISABLED" then
        if p.restore then WG:RestoreTeleportEquipment(p,true) end
    elseif event=="PLAYER_EQUIPMENT_CHANGED" then
        if unit==p.slot then
            if matches(p) then
                p.teleportGUID=p.teleportGUID or guid(p.slot)
            elseif p.restore then
                -- An in-flight swap is checked by checkRestore, not by an
                -- intermediate equipment event.
                if WG.equipmentRestoreInFlight~=p then
                    C_Timer.After(0.5,function() verify(WG,p) end)
                end
            elseif WG.equipmentEquipInFlight~=p then
                clear(WG)
            end
        end
    elseif event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_REGEN_ENABLED" then
        if event=="PLAYER_ENTERING_WORLD" then
            -- Recover abandoned temporary equipment after a reload/disconnect.
            if p.attempted or unit or cast then p.restore=true
            elseif not p.restore and not matches(p) and not loading and WG.equipmentEquipInFlight~=p then
                clear(WG)
                return
            end
        end
        if p.restore then WG:RestoreTeleportEquipment(p,true) end
    else
        if event=="UNIT_SPELLCAST_SENT" then cast,spell=spell,extra end
        if unit~="player" or not p.attempted or p.restore
            or (issecretvalue and (issecretvalue(cast) or issecretvalue(spell))) or spell~=p.spell then return end
        if p.castGUID and p.castGUID~=cast then return end
        if event=="UNIT_SPELLCAST_SENT" or event=="UNIT_SPELLCAST_START" then
            p.castGUID=cast
            return
        end
        p.restore=true
        C_Timer.After(1,function() WG:RestoreTeleportEquipment(p) end)
    end
end)
