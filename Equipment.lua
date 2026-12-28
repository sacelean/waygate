local _, WG = ...
-- Character-specific transaction, persisted across loading screens/reloads.
local slots={INVTYPE_HEAD={1},INVTYPE_NECK={2},INVTYPE_SHOULDER={3},INVTYPE_BODY={4},INVTYPE_CHEST={5},INVTYPE_ROBE={5},INVTYPE_WAIST={6},INVTYPE_LEGS={7},INVTYPE_FEET={8},INVTYPE_WRIST={9},INVTYPE_HAND={10},INVTYPE_FINGER={11,12},INVTYPE_TRINKET={13,14},INVTYPE_CLOAK={15}}
local function say(msg) print("|cffffd060Waygate:|r "..msg) end
local function character()
    return UnitGUID("player")
end
local function pending(self)
    local p=self.db and self.db.temporaryEquipment
    return p and p.character==character() and p or nil
end
local function clear(self) self.db.temporaryEquipment=nil end
local function equipped(slot) return GetInventoryItemID("player",slot) end
local function link(slot) return GetInventoryItemLink("player",slot) end
function WG:RestoreTeleportEquipment()
    local p=pending(self)
    if not p or not p.restore or InCombatLockdown() then return end
    if equipped(p.slot)~=p.item then clear(self); return end
    if not p.original then
        say("La ranura estaba vacía. Retira el objeto de teletransporte manualmente.")
        clear(self); return
    end
    if p.warned then return end
    local equip=C_Item and C_Item.EquipItemByName or EquipItemByName
    if equip then pcall(equip,p.original,p.slot) end
    C_Timer.After(0.5,function()
        if pending(self)~=p then return end
        if equipped(p.slot)~=p.item then clear(self)
        else
            p.warned=true
            say("No se pudo restaurar el equipo automáticamente. Pulsa de nuevo el destino para restaurarlo.")
        end
    end)
end
function WG:PrepareEquipmentClick(button,entry)
    if not entry or not entry.item or InCombatLockdown() then return end
    local p=pending(self)
    if p then
        if p.restore then
            if equipped(p.slot)~=p.item then clear(self)
            elseif p.original and entry.item==p.item then
                button:SetAttribute("type","macro")
                button:SetAttribute("macrotext","/equipslot "..p.slot.." "..p.original)
                return
            else
                button:SetAttribute("type",nil)
                say("Restaura primero el equipo del teletransporte anterior.")
                return
            end
        elseif entry.item~=p.item then
            button:SetAttribute("type",nil)
            say("Termina el teletransporte anterior o restaura su equipo manualmente.")
            return
        elseif equipped(p.slot)==p.item then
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
        say("Espera a que se cargue la información del equipo.")
        return
    end
    local _,spell=C_Item.GetItemSpell(entry.item)
    if not spell then return end
    self.db.temporaryEquipment={character=character(),slot=slot,item=entry.item,original=original,spell=spell}
    button:SetAttribute("type","macro")
    button:SetAttribute("macrotext","/equipslot "..slot.." item:"..entry.item)
    say("Objeto preparado. Cuando termine su reutilización, pulsa otra vez para viajar.")
end
local frame=CreateFrame("Frame")
for _,event in ipairs({"UNIT_SPELLCAST_SUCCEEDED","UNIT_SPELLCAST_FAILED","UNIT_SPELLCAST_INTERRUPTED","PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","PLAYER_EQUIPMENT_CHANGED"}) do frame:RegisterEvent(event) end
frame:SetScript("OnEvent",function(_,event,unit,cast,spell)
    local p=pending(WG)
    if not p then return end
    if event=="PLAYER_EQUIPMENT_CHANGED" then
        if unit==p.slot and equipped(p.slot)~=p.item then clear(WG) end
    elseif event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_REGEN_ENABLED" then
        if p.restore then WG:RestoreTeleportEquipment() end
    elseif unit=="player" and spell==p.spell and p.attempted then
        p.restore=true
        C_Timer.After(1,function() WG:RestoreTeleportEquipment() end)
    end
end)
