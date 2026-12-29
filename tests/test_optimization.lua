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
