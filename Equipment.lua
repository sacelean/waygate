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
function WG:IsTeleportEquipment(id)
    if not C_Item or not C_Item.GetItemInfoInstant then return false end
    local _,_,_,location=C_Item.GetItemInfoInstant(id)
    return slots[location]~=nil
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

function WG:RestoreTeleportEquipment()
    local p=pending(self)
    if not p or not p.restore or InCombatLockdown() then return end
    if not matches(p) then clear(self); return end
    if not p.original then
        if not p.warned then say(L.EMPTY_SLOT); p.warned=true end
        return
    end
    if p.warned then return end
    local equip=C_Item and C_Item.EquipItemByName or EquipItemByName
    local bag,slot=originalBag(p)
    if bag and C_Container.PickupContainerItem and PickupInventoryItem and not CursorHasItem() then
        pcall(function() C_Container.PickupContainerItem(bag,slot); PickupInventoryItem(p.slot); if CursorHasItem() then C_Container.PickupContainerItem(bag,slot) end end)
    elseif not p.originalGUID and equip then pcall(equip,p.original,p.slot) end
    C_Timer.After(0.5,function()
        if pending(self)~=p then return end
        if not matches(p) then clear(self)
        else
            p.warned=true
            say(L.RESTORE_FAIL)
        end
    end)
end
function WG:PrepareEquipmentClick(button,entry)
    if not entry or not entry.item or InCombatLockdown() or not self:IsTeleportEquipment(entry.item) then return end
    local p=pending(self)
    if p then
        if p.restore then
            if not matches(p) then clear(self)
            elseif p.original and entry.item==p.item then
                button:SetAttribute("type","macro")
                local bag,slot=originalBag(p)
                if p.originalGUID and not bag then button:SetAttribute("type",nil); say(L.RESTORE_FAIL); return end
                button:SetAttribute("macrotext","/equipslot "..p.slot.." "..(bag and (bag.." "..slot) or p.original))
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
        elseif equipped(p.slot)==p.item then
            local remaining=self:Remaining(entry)
            if remaining and remaining>0 then button:SetAttribute("type",nil); return end
            p.attempted=true
            return
        else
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
    local _,spell=C_Item.GetItemSpell(entry.item)
    if not spell then return end
    self.db.equipmentTransactions[character()]={character=character(),slot=slot,item=entry.item,original=original,originalGUID=guid(slot),spell=spell}
    button:SetAttribute("type","macro")
    button:SetAttribute("macrotext","/equipslot "..slot.." item:"..entry.item)
    say(L.EQUIP_READY)
end
local frame=CreateFrame("Frame")
for _,event in ipairs({"UNIT_SPELLCAST_SUCCEEDED","UNIT_SPELLCAST_FAILED","UNIT_SPELLCAST_INTERRUPTED","PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","PLAYER_EQUIPMENT_CHANGED"}) do frame:RegisterEvent(event) end
frame:SetScript("OnEvent",function(_,event,unit,cast,spell)
    local p=pending(WG)
    if not p then return end
    if event=="PLAYER_EQUIPMENT_CHANGED" then
        if unit==p.slot then
            if not matches(p) then clear(WG) else p.teleportGUID=guid(p.slot) end
        end
    elseif event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_REGEN_ENABLED" then
        if event=="PLAYER_ENTERING_WORLD" and p.attempted then p.restore=true end
        if p.restore then p.warned=nil; WG:RestoreTeleportEquipment() end
    elseif unit=="player" and spell==p.spell and p.attempted then
        p.restore=true
        C_Timer.After(1,function() WG:RestoreTeleportEquipment() end)
    end
end)
