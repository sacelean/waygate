local W={db={},L={}}
local who="player-a"
function UnitGUID() return who end
function InCombatLockdown() return false end
function W:ScheduleDiscovery(kind) self.lastDirty=kind end
assert(loadfile("Inventory.lua"))("Waygate",W)
local registry={[103678]={zone=554},[63207]={zone=85},[6948]={home=true},[100]={zone=10},[200]={zone=20},[300]={zone=30},[400]={zone=40}}
local function eligible(id) return id~=400 end
local function absent(live) return W:AbsentTeleportItems(registry,live or {},eligible) end
W:RememberTeleportItems({[103678]=registry[103678],[6948]=registry[6948],[888]={}})
assert(absent()[103678].state=="absent" and absent()[888].state=="absent")
assert(not absent()[6948] and not absent()[63207])
assert(not absent({[103678]=true})[103678],"live inventory wins")
who="player-b"; assert(not next(absent()),"history is per character")
who="player-a"
local reports={
 [103678]={characters={{character="Hero",realmNormalized="Realm",bank=1}}},
 [63207]={warband={1}},
 [100]={characters={{character="Hero",realmNormalized="Realm",mail=1}}},
 [200]={characters={{character="Alt",realmNormalized="Realm",bags=1}}},
 [300]={characters={{character="Hero",realmNormalized="Realm",bags=1}}},
 [400]={warband={1}},
}
Syndicator={API={
 IsReady=function() return true end,
 GetCurrentCharacter=function() return "Hero-Realm" end,
 GetInventoryInfoByItemID=function(id) return reports[id] end,
}}
local a=absent()
assert(a[103678].state=="bank" and a[63207].state=="warband" and a[100].state=="mail")
assert(not a[200] and not a[300] and not a[400],"alts opt-in, stale carried counts and excluded items ignored")
W.db.showAltTeleports=true
a=absent()
assert(a[200].state=="alt" and a[200].owner=="Alt-Realm")
assert(not absent({[63207]=true})[63207])
W.db.showAbsentTeleports=false; assert(not next(absent()))
W.db.showAbsentTeleports=true; W.db.useSyndicator=false
assert(absent()[103678].state=="absent" and not absent()[63207])
W.db.useSyndicator=true
Syndicator.API.IsReady=function() return false end
assert(absent()[103678].state=="absent")
Syndicator.API.IsReady=function() return true end
Syndicator.API.GetInventoryInfoByItemID=function() error("unsupported") end
assert(absent()[103678].state=="absent")
W:ForgetTeleportItem(103678)
assert(not absent()[103678] and W.lastDirty=="inventory")
W.db.rememberTeleports=false; assert(not next(absent()))
print("Waygate inventory history and Syndicator adapter tests passed")

-- Exercise the discovery integration, including re-materialization when only
-- availability changes, and ensure the shared hearthstone group stays usable.
W.db={}; Syndicator=nil
W.candidates={{item=103678,zone=554},{item=6948,home=true}}
local items={103678,6948}
function W:PrepareEntries() end
Enum={SpellBookSpellBank={Player=1}}
C_Container={GetContainerNumSlots=function(bag) return bag==0 and 2 or 0 end,
 GetContainerItemID=function(_,slot) return items[slot] end}
function PlayerHasToy() return false end
assert(loadfile("Discovery.lua"))("Waygate",W)
local function entry(key)
 for _,e in ipairs(W.entries) do if e.key==key then return e end end
end
W:DiscoverTeleports()
assert(entry("i:103678").available and entry("h:hearthstone").available)
items[1]=nil
W:DiscoverTeleports({items=true})
assert(entry("i:103678").inventoryState=="absent" and not entry("i:103678").available)
items[1]=103678
W:DiscoverTeleports({items=true})
assert(entry("i:103678").available and not entry("i:103678").inventoryState)
items[1]=nil; W.db.showAbsentTeleports=false
W:DiscoverTeleports({items=true})
assert(not entry("i:103678"))
W.db.showAbsentTeleports=true; W:DiscoverTeleports({inventory=true})
assert(entry("i:103678").inventoryState=="absent")
print("Waygate inventory discovery integration tests passed")
