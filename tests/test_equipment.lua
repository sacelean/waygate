local WG={db={},L=setmetatable({},{__index=function(_,k) return k end})}
local equippedID,equippedGUID,equippedLink
local bagID,bagGUID,bagLink
local cursor
local events,timers={},{}
function CreateFrame() return {RegisterEvent=function() end,SetScript=function(_,_,fn) events.handler=fn end} end
function UnitGUID() return "player-test" end
function InCombatLockdown() return false end
function GetInventoryItemID(_,slot) if slot==11 then return equippedID end end
function GetInventoryItemLink(_,slot) if slot==11 then return equippedLink end end
function CursorHasItem() return cursor~=nil end
function GetCursorInfo() if cursor then return "item" end end
function PickupInventoryItem(slot)
    assert(slot==11)
    local old=equippedID and {equippedID,equippedGUID,equippedLink}
    equippedID,equippedGUID,equippedLink=nil,nil,nil
    if cursor then equippedID,equippedGUID,equippedLink=table.unpack(cursor) end
    cursor=old
end
ItemLocation={CreateFromEquipmentSlot=function(_,slot) return {equipment=true,slot=slot} end,
    CreateFromBagAndSlot=function(_,bag,slot) return {bag=bag,slot=slot} end}
C_Item={DoesItemExist=function(loc) if loc.equipment then return equippedID~=nil end return bagID~=nil end,
    GetItemGUID=function(loc) if loc.equipment then return equippedGUID end return bagGUID end,
    GetItemInfoInstant=function() return nil,nil,nil,"INVTYPE_FINGER" end,
    GetItemSpell=function() return "Travel",99 end}
C_Container={GetContainerNumSlots=function(bag) return bag==0 and 1 or 0 end,
    GetContainerItemID=function() return bagID end,
    PickupContainerItem=function()
        local old=bagID and {bagID,bagGUID,bagLink}
        bagID,bagGUID,bagLink=nil,nil,nil
        if cursor then bagID,bagGUID,bagLink=table.unpack(cursor) end
        cursor=old
    end}
C_Timer={After=function(delay,fn) timers[#timers+1]={delay=delay,fn=fn} end}
function WG:Remaining() return 0 end
assert(loadfile("Equipment.lua"))("Waygate",WG)
local function transaction(p) WG.db.equipmentTransactions={["player-test"]=p} end
local function pending() return WG.db.equipmentTransactions["player-test"] end
local function flush()
    local q=timers; timers={}
    for _,v in ipairs(q) do v.fn() end
end
local p={slot=11,item=10,teleportGUID="travel",restore=true}
equippedID,equippedGUID,equippedLink=10,"travel","item:10"
transaction(p)
WG:RestoreTeleportEquipment(p); flush()
assert(not pending() and not equippedID and bagGUID=="travel" and not cursor,"restore empty slot")
p={slot=11,item=10,teleportGUID="travel",original="item:20",originalGUID="original",restore=true}
equippedID,equippedGUID,equippedLink=10,"travel","item:10"
bagID,bagGUID,bagLink=20,"original","item:20"
transaction(p); WG:RestoreTeleportEquipment(p); flush()
assert(not pending() and equippedGUID=="original" and bagGUID=="travel" and not cursor,"restore exact item")
-- A delayed cast callback must not restore a later transaction.
p={slot=11,item=10,teleportGUID="travel",spell=99,attempted=true}
equippedID,equippedGUID,equippedLink=10,"travel","item:10"
transaction(p)
events.handler(nil,"UNIT_SPELLCAST_SUCCEEDED","player","cast-a",99)
assert(p.restore and #timers==1)
local newer={slot=11,item=10,teleportGUID="travel",restore=true}
transaction(newer); flush()
assert(pending()==newer and equippedGUID=="travel","stale restore must not touch newer transaction")
-- An occupied bag/cursor must not lose the equipped item or clear the transaction.
WG:RestoreTeleportEquipment(newer); flush()
assert(pending()==newer and equippedGUID=="travel","full bag must preserve pending transaction")
-- Another copy of the original item is not proof of correct restoration.
local wrong={slot=11,item=10,teleportGUID="travel",original="item:20",originalGUID="original",restore=true}
equippedID,equippedGUID,equippedLink=20,"different-copy","item:20"
transaction(wrong); WG:RestoreTeleportEquipment(wrong); flush()
assert(equippedGUID=="different-copy" and not pending(),"preserve manual replacement")
print("Waygate equipment tests passed")
