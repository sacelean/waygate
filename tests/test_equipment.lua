local WG={db={},L=setmetatable({},{__index=function(_,k) return k end})}
local equippedID,equippedGUID,equippedLink
local bagID,bagGUID,bagLink
local cursor
local messages={}
local realPrint=print
function print(message) messages[#messages+1]=message end
local events,timers={},{}
function CreateFrame() return {RegisterEvent=function() end,SetScript=function(_,_,fn) events.handler=fn end} end
function UnitGUID() return "player-test" end
local combat=false
function InCombatLockdown() return combat end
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
local before=#messages
WG:RestoreTeleportEquipment(newer); flush()
assert(pending()==newer and equippedGUID=="travel" and #messages==before,"no premature failure")
for i=1,3 do flush() end
assert(pending()==newer and newer.warned and #messages==before+1,"full bag must retain pending transaction and warn after verification")
-- Another copy of the original item is not proof of correct restoration.
local wrong={slot=11,item=10,teleportGUID="travel",original="item:20",originalGUID="original",restore=true}
equippedID,equippedGUID,equippedLink=20,"different-copy","item:20"
transaction(wrong); WG:RestoreTeleportEquipment(wrong); for i=1,4 do flush() end
assert(equippedGUID=="different-copy" and not pending(),"preserve manual replacement")
-- Restoration may have succeeded before the equipped item's GUID is available.
p={slot=11,item=10,teleportGUID="travel",original="item:20",originalGUID="original",restore=true}
equippedID,equippedGUID,equippedLink=10,"travel","item:10"
bagID,bagGUID,bagLink=20,"original","item:20"
transaction(p)
before=#messages
WG:RestoreTeleportEquipment(p)
equippedGUID=nil
events.handler(nil,"PLAYER_EQUIPMENT_CHANGED",11)
flush()
assert(pending()==p and #messages==before and equippedID==20,"missing GUID must not cause a false failure")
equippedGUID="original"
flush()
assert(not pending() and #messages==before and bagGUID=="travel","late GUID confirms restoration without swapping again")
-- Do not restore or warn while the world is loading.
p={slot=11,item=10,teleportGUID="travel",original="item:20",originalGUID="original",restore=true,attempted=true}
equippedID,equippedGUID,equippedLink=10,"travel","item:10"
bagID,bagGUID,bagLink=20,"original","item:20"
transaction(p)
before=#messages
events.handler(nil,"LOADING_SCREEN_ENABLED")
events.handler(nil,"PLAYER_ENTERING_WORLD",false,false)
WG:RestoreTeleportEquipment(p)
flush()
assert(pending()==p and equippedID==10 and #messages==before,"wait for world loading")
events.handler(nil,"LOADING_SCREEN_DISABLED")
flush()
assert(not pending() and equippedGUID=="original" and #messages==before,"restore after world loading")
-- A first click prepares the item without attempting its use. The second
-- click must wait for the real equipped-item cooldown and a settled swap.
local button={attributes={}}
function button:SetAttribute(k,v) self.attributes[k]=v end
local entry={item=10}
equippedID,equippedGUID,equippedLink=nil,nil,nil
bagID,bagGUID,bagLink=10,"travel","item:10"
WG:PrepareEquipmentClick(button,entry)
p=pending()
assert(p and not p.attempted and button.attributes.type=="macro","first click equips")
assert(WG:EquipmentTravelState(entry,0)=="equipping")
equippedID,equippedGUID,equippedLink=10,"travel","item:10"
bagID,bagGUID,bagLink=nil,nil,nil
flush()
assert(WG:TeleportEquipmentSlot(entry)==11)
assert(WG:EquipmentTravelState(entry,nil)=="waiting")
assert(WG:EquipmentTravelState(entry,30)=="cooling")
function WG:Remaining() return 30 end
button:SetAttribute("type","item")
WG:PrepareEquipmentClick(button,entry)
assert(not button.attributes.type and not p.attempted,"early click must not cast")
function WG:Remaining() return 0 end
assert(WG:EquipmentTravelState(entry,0)=="ready")
button:SetAttribute("type","item")
WG:PrepareEquipmentClick(button,entry)
assert(button.attributes.type=="item" and p.attempted,"second click casts")
assert(WG:EquipmentTravelState(entry,0)=="casting","immediate duplicate click blocked")
WG:PrepareEquipmentClick(button,entry)
assert(not button.attributes.type)
flush()
assert(WG:EquipmentTravelState(entry,0)=="ready","rejected click can be retried")
button:SetAttribute("type","item")
WG:PrepareEquipmentClick(button,entry)
assert(button.attributes.type=="item")
events.handler(nil,"UNIT_SPELLCAST_START","player","cast-b",99)
assert(WG:EquipmentTravelState(entry,0)=="casting")
events.handler(nil,"UNIT_SPELLCAST_SUCCEEDED","player","cast-b",99)
assert(WG:EquipmentTravelState(entry,0)=="restoring")
combat=true; flush()
assert(pending()==p and equippedID==10,"restore deferred in combat")
combat=false
events.handler(nil,"PLAYER_REGEN_ENABLED")
flush()
assert(not pending() and not equippedID and bagGUID=="travel","successful cast restores original empty slot")
-- Abandoned temporary equipment must also be restored after logging in.
p={slot=11,item=10,teleportGUID="travel"}
equippedID,equippedGUID,equippedLink=10,"travel","item:10"
bagID,bagGUID,bagLink=nil,nil,nil
transaction(p)
events.handler(nil,"PLAYER_ENTERING_WORLD",true,false)
flush()
assert(not pending() and not equippedID,"recover abandoned equipment on login")
assert(not WG:EquipmentTravelState(entry,0),"green indicator clears")
print=realPrint
print("Waygate equipment tests passed")
