local _, WG = ...

-- Discovery is driven by the live character inventory, spellbook and toy box.
-- The registry gives exact destination metadata; unknown but clearly named
-- travel abilities can appear in the "Other destinations" group.
-- No item/toy is considered owned just because its ID is in the registry.

-- Hearthstone is also a card game. These are verified non-travel items,
-- regardless of client locale or the name of their use effect.
local nonTravelItems={
    [118427]=true, -- Autographed Hearthstone Card
    [119211]=true, -- Golden Hearthstone Card: Lord Jaraxxus
    [119212]=true, -- Winning Hand
    [211946]=true, -- Hearthstone Game Table
    [212924]=true, -- Stolen Hearthstone Card
}

local function travelName(name, strict)
    if type(name) ~= "string" then return false end
    local n = name:lower()
    -- Spell names are localized by the client. Prefixes avoid classifying
    -- incidental movement spells as long-distance teleports.
    if n:find("^teleport:") or n:find("^teletransporte:") or
       n:find("^portal:") or n:find("^portal de ") or n:find("^portal a ") then
        return true
    end
    for _,prefix in ipairs({"teleportation :", "téléportation :", "téléportation:", "teleportieren:", "portal nach ", "teletrasporto:", "portale:", "teleporte:", "телепортация:", "портал:", "순간이동:", "차원문:", "传送：", "传送:", "传送门：", "傳送：", "傳送門："}) do
        if n:find(prefix,1,true)==1 then return true end
    end
    if strict then return false end
    for _,word in ipairs({"wurmloch","trou de ver","buco nero","buraco de minhoca","червоточина","웜홀","虫洞","蟲洞"}) do
        if n:find(word,1,true) then return true end
    end
    return n:find("wormhole", 1, true) or
           n:find("agujero de gusano", 1, true) or
           n:find("teleportation", 1, true) or
           n:find("teletransporte", 1, true)
end

-- Many Mythic+ portals are titled "Path of ...", not "Teleport".
-- Their localized spell descriptions explicitly mention the dungeon entrance.
local function dungeonTeleportDescription(spellID)
    if not (C_Spell and C_Spell.GetSpellDescription) then return false end
    local text=C_Spell.GetSpellDescription(spellID)
    if type(text)~="string" or text=="" then return false end
    local d=text:lower()
    local travel=d:find("teleport",1,true) or d:find("teletransport",1,true)
    local entrance=d:find("entrance",1,true) or d:find("entrada",1,true)
    if travel and entrance then return true end
    local pairsByLanguage={{"téléport","entrée"},{"teleport","eingang"},{"teletrasport","ingresso"},{"teleport","entrada"},{"телепорт","вход"},{"순간이동","입구"},{"传送","入口"},{"傳送","入口"}}
    for _,words in ipairs(pairsByLanguage) do
        if d:find(words[1],1,true) and d:find(words[2],1,true) then return true end
    end
    return false
end

local function knownSpell(spellID)
    if not spellID then return false end
    if C_SpellBook and C_SpellBook.IsSpellKnown then
        return C_SpellBook.IsSpellKnown(spellID, Enum.SpellBookSpellBank.Player) == true
    end
    return IsSpellKnown and IsSpellKnown(spellID) == true
end

local function spellName(id)
    local info=C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(id)
    return info and info.name
end

-- Some learned teleports live inside a spellbook flyout rather than a
-- standalone spellbook slot. Only include known, travel-like children.
local function scanFlyout(id,found)
    if not id or not GetFlyoutInfo or not GetFlyoutSlotInfo then return end
    local _,_,count,isKnown=GetFlyoutInfo(id)
    if not isKnown or type(count)~="number" then return end
    for i=1,count do
        local base,override,slotKnown,name=GetFlyoutSlotInfo(id,i)
        local spell=(override and override>0 and override) or base
        if slotKnown and spell and
            (travelName(name or spellName(spell),true) or dungeonTeleportDescription(spell)) then
            found[spell]=true
        end
    end
end

local function scanSpellbook(found)
    if not (C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines and
            C_SpellBook.GetSpellBookSkillLineInfo and C_SpellBook.GetSpellBookItemInfo) then
        return
    end
    local bank = Enum.SpellBookSpellBank.Player
    for lineIndex=1,C_SpellBook.GetNumSpellBookSkillLines() do
        local line=C_SpellBook.GetSpellBookSkillLineInfo(lineIndex)
        if line and not line.shouldHide and not line.isGuild then
            local first=(line.itemIndexOffset or 0)+1
            local last=first+(line.numSpellBookItems or 0)-1
            for index=first,last do
                local info=C_SpellBook.GetSpellBookItemInfo(index,bank)
                if info and not info.isOffSpec and Enum.SpellBookItemType and
                    info.itemType==Enum.SpellBookItemType.Flyout then
                    scanFlyout(info.actionID,found)
                elseif info and not info.isPassive and not info.isOffSpec and info.spellID then
                    if knownSpell(info.spellID) and
                        (travelName(info.name,true) or dungeonTeleportDescription(info.spellID)) then
                        found[info.spellID]=true
                    end
                end
            end
        end
    end
end

local function scanItems()
    local items={}
    if C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerItemID then
        local last=NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4
        for bag=BACKPACK_CONTAINER or 0,last do
            local slots=C_Container.GetContainerNumSlots(bag) or 0
            for slot=1,slots do
                local id=C_Container.GetContainerItemID(bag,slot)
                if type(id)=="number" and id>0 then items[id]=true end
            end
        end
    end
    if GetInventoryItemID then
        for slot=1,19 do
            local id=GetInventoryItemID("player",slot)
            if type(id)=="number" and id>0 then items[id]=true end
        end
    end
    return items
end

-- A use effect may have a generic name, while its spell description
-- explicitly describes a self teleport. Avoid broad "teleport" matches
-- (combat abilities, target teleports and cosmetic effects).
local function itemTravelEffect(id)
    if nonTravelItems[id] then return false end
    if not C_Item or not C_Item.GetItemSpell then return false end
    local name,spell=C_Item.GetItemSpell(id)
    if travelName(name,false) or (spell and dungeonTeleportDescription(spell)) then return true end
    local desc=spell and C_Spell and C_Spell.GetSpellDescription and C_Spell.GetSpellDescription(spell)
    if type(desc)~="string" then return false end
    local d=desc:lower()
    for _,phrase in ipairs({"teleports you to your hearthstone","teleport you to your hearthstone",
        "returns you to your hearthstone","teleports the caster to your hearthstone",
        "teletransporta a la ubicación de tu piedra de hogar","te devuelve a la ubicación de tu piedra de hogar",
        "teletransporta a la ubicación de tu piedra del hogar","te devuelve a la ubicación de tu piedra del hogar",
        "returns you to your home location","teleports you to your home location",
        "bringt euch zu eurem heimatort zurück","ramène à votre foyer",
        "ti riporta alla tua locanda","leva você de volta à sua estalagem",
        "возвращает вас в место привязки","귀환석이 지정된 장소","返回炉石绑定地点","返回爐石綁定地點"}) do
        if d:find(phrase,1,true) then return true end
    end
    return false
end

local function scanToys(registered)
    local toys={}
    for id in pairs(registered) do
        if not nonTravelItems[id] and PlayerHasToy and PlayerHasToy(id) then toys[id]=true end
    end
    -- The toy-box's filtered list is useful for discovering new toy IDs;
    -- it is deliberately not modified, so existing UI filters are preserved.
    if C_ToyBox and C_ToyBox.GetNumFilteredToys and C_ToyBox.GetToyFromIndex then
        for index=1,(C_ToyBox.GetNumFilteredToys() or 0) do
            local id=C_ToyBox.GetToyFromIndex(index)
            if type(id)=="number" and not nonTravelItems[id] and PlayerHasToy and PlayerHasToy(id) then
                local _,name
                if C_ToyBox.GetToyInfo then _,name=C_ToyBox.GetToyInfo(id) end
                if registered[id] or travelName(name,false) or itemTravelEffect(id) then toys[id]=true end
            end
        end
    end
    return toys
end

-- Housing ownership is delivered asynchronously by PLAYER_HOUSE_LIST_UPDATED.
-- Do not infer ownership from a spell ID or persist potentially stale house GUIDs.
function WG:RequestHousing()
    if not (C_Housing and C_Housing.GetPlayerOwnedHouses and C_Housing.TeleportHome) then return end
    if C_Housing.HasHousingExpansionAccess and not C_Housing.HasHousingExpansionAccess() then
        self.ownedHouses={}
        return
    end
    C_Housing.GetPlayerOwnedHouses()
end

function WG:ReceiveHousing(houses)
    if type(houses)~="table" then return end
    local owned,seen={},{}
    for _,house in ipairs(houses) do
        if type(house)=="table" and type(house.houseGUID)=="string" and house.houseGUID~=""
            and type(house.neighborhoodGUID)=="string" and house.neighborhoodGUID~=""
            and type(house.plotID)=="number" and house.plotID>0 and not seen[house.houseGUID] then
            owned[#owned+1]={
                housing=true, available=true, source="housing",
                houseGUID=house.houseGUID, neighborhoodGUID=house.neighborhoodGUID,
                plotID=house.plotID, houseName=house.houseName, neighborhoodName=house.neighborhoodName,
            }
            seen[house.houseGUID]=true
        end
    end
    self.ownedHouses=owned
    if self.PruneHousingLocations then self:PruneHousingLocations(owned) end
    self:ScheduleDiscovery("housing")
end

function WG:AppendHousingEntries(entries)
    if not (C_Housing and C_Housing.TeleportHome) then return end
    for _,house in ipairs(self.ownedHouses or {}) do
        -- Presentation fields must not mutate the cached server response.
        local entry={}
        for k,v in pairs(house) do entry[k]=v end
        entries[#entries+1]=entry
    end
    if C_Housing.ReturnAfterVisitingHouse and C_HousingNeighborhood
        and C_HousingNeighborhood.CanReturnAfterVisitingHouse
        and C_HousingNeighborhood.CanReturnAfterVisitingHouse() then
        entries[#entries+1]={housing=true,housingReturn=true,available=true,source="housing"}
    end
end

-- Preferences use stable spell/item/toy/house keys and are account-wide.
-- Store a label as well so an ignored entry can be restored even when it
-- is no longer owned by the active character.
function WG:IsIgnored(entry)
    local key=type(entry)=="table" and entry.key or entry
    local ignored=self.db and self.db.ignored
    return type(ignored)=="table" and key~=nil and ignored[key]~=nil or false
end

function WG:SetIgnored(entry, ignored)
    if not self.db or InCombatLockdown() then return false end
    local key=type(entry)=="table" and entry.key or entry
    if type(key)~="string" or key=="" then return false end
    -- Do not hide the row needed to finish a temporary equipment operation.
    if ignored and type(entry)=="table" and entry.item and self.EquipmentTravelState
        and self:EquipmentTravelState(entry,nil) then return false end
    if type(self.db.ignored)~="table" then self.db.ignored={} end
    if ignored then
        local name=type(entry)=="table" and (entry.displayName or (self.Name and self:Name(entry))) or key
        self.db.ignored[key]=name or key
    else
        self.db.ignored[key]=nil
    end
    -- Re-materialize the cached ownership immediately, rather than leaving
    -- a previously prepared secure action armed until the next scan.
    self:DiscoverTeleports({ignore=true})
    if self.mapPanel and self.mapPanel:IsShown() then self:RefreshMapPanel(true) end
    return true
end

function WG:DiscoverTeleports(dirty)
    if InCombatLockdown() then
        self.discoveryDeferred=true
        self.discoveryDirty=self.discoveryDirty or {}
        self.discoveryDirty.all=true
        return
    end
    dirty=dirty or {all=true}
    local cache=self.discoveryCache or {}
    self.discoveryCache=cache
    self.discoveryDeferred=false
    local registry=self.candidates or self.entries or {}
    -- Migrate individual hearthstone favorites exactly once. Otherwise
    -- an old favorite would turn the shared favorite back on at every rescan.
    if self.db and self.db.favorites and not self.db.hearthstoneCatalogMigrated then
        for _,candidate in ipairs(registry) do
            if candidate.home and (candidate.toy or candidate.item) then
                local oldKey=candidate.toy and ("t:"..candidate.toy) or ("i:"..candidate.item)
                if self.db.favorites[oldKey] then
                    self.db.favorites["h:hearthstone"]=true
                    self.db.favorites[oldKey]=nil
                end
            end
        end
        self.db.hearthstoneCatalogMigrated=true
    end
    if cache.registry~=registry then
        cache.registry=registry
        cache.bySpell,cache.byItem,cache.byToy={},{},{}
        for _,candidate in ipairs(registry) do
            if candidate.spell then cache.bySpell[candidate.spell]=candidate end
            if candidate.item then cache.byItem[candidate.item]=candidate end
            if candidate.toy then cache.byToy[candidate.toy]=candidate end
        end
        dirty.all=true
    end
    local bySpell,byItem,byToy=cache.bySpell,cache.byItem,cache.byToy
    if dirty.all or dirty.spells or not cache.known then
        cache.known={}
        cache.dungeons={}
        scanSpellbook(cache.known)
        for id in pairs(bySpell) do if knownSpell(id) then cache.known[id]=true end end
        for id in pairs(cache.known) do
            cache.dungeons[id]=(bySpell[id] and bySpell[id].dungeon) or dungeonTeleportDescription(id)
        end
    end
    if dirty.all or dirty.items or not cache.ownedItems then
        cache.ownedItems=scanItems()
        self.observedItems=cache.ownedItems
        cache.travelItems={}
        for id in pairs(cache.ownedItems) do
            local meta=byItem[id]
            if nonTravelItems[id] or byToy[id] or (PlayerHasToy and PlayerHasToy(id)) then meta=nil
            elseif not meta and itemTravelEffect(id) then meta={}
            elseif not meta and C_Item and C_Item.RequestLoadItemDataByID and not
                (C_Item.IsItemDataCachedByID and C_Item.IsItemDataCachedByID(id)) then
                self.requestedDiscoveryItems=self.requestedDiscoveryItems or {}
                if not self.requestedDiscoveryItems[id] then
                    self.requestedDiscoveryItems[id]=true
                    C_Item.RequestLoadItemDataByID(id)
                end
            end
            if meta then cache.travelItems[id]=meta end
        end
    end
    if dirty.all or dirty.toys or not cache.ownedToys then
        local previouslyOwned=cache.ownedToys
        cache.ownedToys=scanToys(byToy)
        for id in pairs(previouslyOwned or {}) do
            if not nonTravelItems[id] and PlayerHasToy and PlayerHasToy(id) then cache.ownedToys[id]=true end
        end
        cache.usableToys={}
        for id in pairs(cache.ownedToys) do
            if not C_ToyBox or not C_ToyBox.IsToyUsable or C_ToyBox.IsToyUsable(id)~=false then
                cache.usableToys[id]=true
            end
        end
    end
    local known=cache.known
    local entries,added={},{}
    local faction=UnitFactionGroup and UnitFactionGroup("player")
    local function add(kind,id,metadata,state,owner)
        local key=(kind=="spell" and "s:" or kind=="toy" and "t:" or "i:")..id
        if added[key] or (kind~="spell" and nonTravelItems[id]) then return end
        if metadata and metadata.faction and (faction=="Alliance" or faction=="Horde")
            and metadata.faction~=faction then return end
        local record={}
        if metadata then for k,v in pairs(metadata) do record[k]=v end end
        -- Resolve faction-specific destinations on the materialized entry,
        -- never on the shared catalog or cached metadata.
        if record.factionZones then
            record.zone=record.factionZones[faction or ""]
            record.variable=not record.zone or nil
        end
        record[kind]=id
        record.key=key
        record.available=not state
        record.inventoryState=state
        record.inventoryOwner=owner
        record.source=kind
        entries[#entries+1]=record
        added[key]=true
        return record
    end
    -- scanSpellbook has already verified spellbook entries using the
    -- localized name/description. Do not filter them a second time using
    -- C_Spell.GetSpellInfo: its name can differ from the spellbook label.
    for id in pairs(known) do
        local record=add("spell",id,bySpell[id])
        if record and cache.dungeons[id] then record.dungeon=true end
    end
    for id,meta in pairs(cache.travelItems) do add("item",id,meta) end
    if self.RememberTeleportItems and (dirty.all or dirty.items or dirty.inventory) then
        self:RememberTeleportItems(cache.travelItems)
    end
    if self.AbsentTeleportItems then
        if dirty.all or dirty.items or dirty.inventory or dirty.toys or not cache.absentItems then
            cache.absentItems=self:AbsentTeleportItems(byItem,cache.ownedItems,function(id)
                return type(id)=="number" and not nonTravelItems[id] and not byToy[id]
                    and not (PlayerHasToy and PlayerHasToy(id))
            end)
        end
        for id,info in pairs(cache.absentItems) do
            add("item",id,info.metadata,info.state,info.owner)
        end
    end
    for id in pairs(cache.usableToys) do add("toy",id,byToy[id]) end

    -- Different hearthstone animations share the same home destination.
    -- Only explicit home-marked item/toy variants are grouped; e.g.
    -- Astral Recall is a separate spell with its own cooldown.
    -- The group is stable across rescans and Favorites uses one key.
    local variants,other,appearances={},{},{}
    for _,entry in ipairs(entries) do
        if entry.home and (entry.toy or entry.item) then
            appearances[#appearances+1]=entry
            if not self:IsIgnored(entry) then variants[#variants+1]=entry end
        else
            other[#other+1]=entry
        end
    end
    table.sort(appearances,function(a,b) return a.key<b.key end)
    self.hearthstoneAppearances=appearances
    if #variants>0 then
        table.sort(variants,function(a,b) return a.key<b.key end)
        local group={
            hearthstoneGroup=true,
            home=true,
            key="h:hearthstone",
            variants=variants,
            available=true,
        }
        other[#other+1]=group
    end
    self:AppendHousingEntries(other)
    local previous=self.entries
    self.entries=other
    self:PrepareEntries()
    -- Filter after assigning keys (including Housing). Keep favorites and
    -- arrival history untouched; restoring an entry restores its preferences.
    local visible={}
    for _,entry in ipairs(other) do
        if not self:IsIgnored(entry) then visible[#visible+1]=entry end
    end
    other=visible
    self.entries=other
    -- Compare presentation and ownership, including hearthstone variants.
    -- Keep the previous rows/actions when a scan has not changed anything.
    local function signature(list)
        local result={}
        for _,e in ipairs(list or {}) do
            local parts={e.key or "",e.displayName or "",e.displayIcon or "",
                e.continentKey or "",e.continent or "",e.zoneName or "",
                e.displayZone or "",e.displayPlace or "",e.destinationName or "",
                e.zone or "",e.dungeonMap or "",e.journalInstanceID or "",e.dungeon and "dungeon" or "",
                e.houseGUID or "",e.neighborhoodGUID or "",e.plotID or "",
                e.available and "available" or "unavailable",e.inventoryState or "",e.inventoryOwner or ""}
            for _,v in ipairs(e.variants or {}) do parts[#parts+1]=v.key end
            result[#result+1]=table.concat(parts,"\31")
        end
        table.sort(result)
        return table.concat(result,"\30")
    end
    local nextSignature=signature(other)
    if self.discoverySignature==nextSignature then
        self.entries=previous
    else
        self.discoverySignature=nextSignature
    end
end

-- Choose a different known hearthstone appearance when possible. This is
-- called directly before the secure action (out of combat), so each use can
-- activate a different item/toy. In combat we keep the last prepared action.
function WG:ChooseHearthstoneVariant(group, onActivation)
    if not group or not group.hearthstoneGroup or
        not group.variants or #group.variants==0 then return nil end
    local variants={}
    for _,variant in ipairs(group.variants) do
        if not self:IsIgnored(variant) then variants[#variants+1]=variant end
    end
    local count=#variants
    if count==0 then group.activeVariant=nil; return nil end
    -- Do not count background refreshes as uses. Otherwise an intervening
    -- automatic discovery could accidentally repeat the previous animation.
    local last=self.lastUsedHearthstoneVariantKey
    local index=math.random(count)
    if count>1 and last then
        local lastIndex
        for i,variant in ipairs(variants) do
            if variant.key==last then lastIndex=i; break end
        end
        if lastIndex then
            index=math.random(count-1)
            if index>=lastIndex then index=index+1 end
        end
    end
    local selected=variants[index]
    if onActivation then self.lastUsedHearthstoneVariantKey=selected.key end
    group.activeVariant=selected
    return selected
end

function WG:ScheduleDiscovery(kind)
    self.discoveryDirty=self.discoveryDirty or {}
    if kind~="resume" then self.discoveryDirty[kind or "all"]=true end
    if InCombatLockdown() then self.discoveryDeferred=true; return end
    if self.discoveryScheduled then return end
    self.discoveryScheduled=true
    local function run()
        self.discoveryScheduled=false
        if InCombatLockdown() then self.discoveryDeferred=true; return end
        local dirty=self.discoveryDirty
        self.discoveryDirty={}
        if dirty.all then self:RequestHousing() end
        self:DiscoverTeleports(dirty)
        if (dirty.all or dirty.housing) and self.LearnHousingLocations then
            self:LearnHousingLocations()
        end
        if self.mapPanel and self.mapPanel:IsShown() then
            self:RefreshMapPanel()
        end
    end
    if C_Timer and C_Timer.After then C_Timer.After(0.2,run) else run() end
end
