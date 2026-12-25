-- SPDX-License-Identifier: MIT
local _, private = ...
local host, readable = BazFish, private.BazHost.Readable
local main, off = INVSLOT_MAINHAND or 16, INVSLOT_OFFHAND or 17

-- Prefer the exact instance, including when two weapons have the same ID.
local function guid(slot, bag)
    if not (ItemLocation and ItemLocation.CreateFromBagAndSlot and ItemLocation.CreateFromEquipmentSlot
        and C_Item and C_Item.GetItemGUID) then return end
    local loc = bag and ItemLocation:CreateFromBagAndSlot(bag,slot)
        or ItemLocation:CreateFromEquipmentSlot(slot)
    return readable(C_Item.GetItemGUID(loc))
end

local function equipped(slot)
    local id = readable(GetInventoryItemID("player",slot))
    if id then
        return {id=id, guid=guid(slot),
            link=GetInventoryItemLink and readable(GetInventoryItemLink("player",slot)),
            icon=GetInventoryItemTexture and readable(GetInventoryItemTexture("player",slot))}
    end
end

local function matches(saved, item)
    if not saved or not item then return saved == item end
    if saved.id ~= item.id then return false end
    if saved.guid and item.guid then return saved.guid == item.guid end
    return not saved.link or not item.link or saved.link == item.link
end

-- With no saved weapon, look for the first available pole.
local function find(saved, skip)
    for bag=0,NUM_BAG_SLOTS or 4 do
        for slot=1,C_Container.GetContainerNumSlots(bag) do
            local info = C_Container.GetContainerItemInfo(bag,slot)
            if info and not info.isLocked and not (skip and skip.bag==bag and skip.slot==slot) then
                local id = readable(info.itemID)
                if (saved and saved.id==id) or (not saved and host:IsPole(id)) then
                    local item = {id=id,bag=bag,slot=slot,icon=info.iconFileID,
                        link=readable(info.hyperlink),guid=guid(slot,bag)}
                    if not saved or matches(saved,item) then return item end
                end
            end
        end
    end
end

-- Only run equipment actions from a player click or explicit open command.
local function equip(item, slot)
    C_Container.PickupContainerItem(item.bag,item.slot)
    if not CursorHasItem() then return false end
    EquipCursorItem(slot)
    if CursorHasItem() then ClearCursor() end
    return true
end

function host:CheckSwap()
    if not self:Get("enabled") then self.preview = nil; return end
    if self.active then self.preview, self.equipping = nil, nil; return end
    if self.equipping then return end
    local saved = BazFishGear
    if not saved then return end
    local current = equipped(main)
    if saved.restoring and (not current or (matches(saved.main,current) and saved.off and not equipped(off))) then
        -- A locked off-hand can require another click after the main hand settles.
        self.preview = true
        return
    end
    if saved.restoring then self.preview = nil end
    BazFishGear = nil
end

function host:SwapGear()
    if InCombatLockdown() or not self:Get("enabled") then return end
    if GetCursorInfo() then return self:Print("Clear your cursor before swapping gear.") end
    if self.equipping then return end
    if self.cast then return self:Print("Finish your cast before swapping gear.") end
    local saved = BazFishGear
    if saved and (self:HasPole() or saved.restoring) then
        local weapon, secondary
        if not matches(saved.main,equipped(main)) then
            weapon = find(saved.main)
            if not weapon then return self:Print("Your saved weapon is missing or locked.") end
        end
        if saved.off and not matches(saved.off,equipped(off)) then
            secondary = find(saved.off,weapon)
            if not secondary then return self:Print("Your saved off-hand is missing or locked.") end
        end
        saved.restoring = true
        if weapon and not equip(weapon,main) then return self:Print("Could not equip your weapon. Try again.") end
        if secondary then equip(secondary,off) end
    elseif self:HasPole() then
        return self:Print("No previous weapon saved. Equip your weapon manually.")
    else
        local pole = find()
        if not pole then return self:Print("No available fishing pole in your bags.") end
        local weapon = equipped(main)
        if not weapon then return self:Print("Equip a main-hand weapon first so BazFish can restore it.") end
        local secondary = equipped(off)
        if secondary and C_Container.GetContainerNumFreeSlots then
            local space = false
            for bag=0,NUM_BAG_SLOTS or 4 do
                local free, family = C_Container.GetContainerNumFreeSlots(bag)
                if free and free>0 and (not family or family==0) then space=true; break end
            end
            if not space then return self:Print("Free a bag slot for your off-hand before fishing.") end
        end
        BazFishGear = {main=weapon,off=secondary}
        self.equipping = BazFishGear
        local attempt = self.equipping
        C_Timer.After(2,function()
            if host.equipping ~= attempt then return end
            host.equipping = nil
            host:GearChanged()
            if not host:HasPole() then host:Print("Pole not equipped. Check item requirements and bag space.") end
        end)
        if not equip(pole,main) then
            BazFishGear, self.equipping = nil, nil
            return self:Print("Could not equip the pole. Check your bags.")
        end
    end
end

local function togglePanel()
    if InCombatLockdown() then return host:Print("Toggle BazFish outside combat.") end
    if not host:Get("enabled") then return host:Print("Enable the fishing panel in /bazfish first.") end
    if host.panel and host.panel:IsShown() then return host:ClosePanel() end
    host.dismissed = nil
    if not host.active then
        host.preview = true
        -- Only equip on an explicit open. A refresh or a pending off-hand
        -- restore must never trigger a second equipment swap.
        if host:Get("autoEquipPole") and not BazFishGear and not host:HasPole() then
            host:SwapGear()
        end
    end
    host:SyncPanel()
    host:SyncSpace()
end

host:AddCommand("toggle", "show or close BazFish", togglePanel)
host:AddCommand("open", "alias for /bazfish toggle", togglePanel)
