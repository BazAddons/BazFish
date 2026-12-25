-- SPDX-License-Identifier: MIT
local _, private = ...
BazFish = private.BazHost:Create({
    title = "BazFish",
    db = "BazFishDB",
    slash = { "/bazfish" },
})

local host = BazFish
local readable = private.BazHost.Readable

function host:IsPole(item)
    if not item then return false end
    local lookup = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
    if not lookup then return false end
    local _, _, _, _, _, class, kind = lookup(item)
    local types = Enum and Enum.ItemWeaponSubclass
    local pole = types and (types.FishingPole or types.Fishingpole) or 20
    return readable(class) == 2 and readable(kind) == pole
end

function host:HasPole()
    return self:IsPole(readable(GetInventoryItemID("player", INVSLOT_MAINHAND or 16)))
end

local function stats()
    return { catches=0, casts=0, misses=0, elapsed=0, items={}, icons={}, total=0, best=0 }
end

local function addItem(s, name, icon, amount)
    local total = (s.items[name] or 0) + amount
    s.items[name] = total
    s.icons[name] = icon or s.icons[name]
    s.total = s.total + amount
    if total > s.best then
        s.favorite, s.best, s.topIcon = name, total, s.icons[name]
    end
end

-- The old journal recorded quantities, not the number of loot windows.
local function lifetime()
    if not BazFishLifetime then
        BazFishLifetime = stats()
        for _,zone in pairs(BazFishJournal or {}) do
            for _,row in pairs(zone) do
                addItem(BazFishLifetime,row.name,row.icon,row.count)
            end
        end
    end
    return BazFishLifetime
end

-- Drop incomplete observations on a reset or gear change. A cast with
-- confirmed loot has already been included in the catch totals.
local lootOpen = false
local function abandon()
    lootOpen = false
    if host.pending or (host.cast and not host.cast.caught) then
        host.session.casts = host.session.casts - 1
        host.life.casts = host.life.casts - 1
    end
    host.cast, host.pending = nil, nil
end

function host:Restart()
    abandon()
    self.session = stats()
    if self.panel then self:Refresh() end
end
host:Restart()

function host:Elapsed()
    local s = self.session
    return s.elapsed + (s.since and GetTime() - s.since or 0)
end

function host:GearChanged()
    local active = self:HasPole() and self:Get("enabled")
    local s = self.session
    if not active and s.since then
        s.elapsed, s.since = self:Elapsed(), nil
    elseif active and (s.catches > 0 or s.elapsed > 0) and not s.since then
        s.since = GetTime()
    end
    if not active then
        self.dismissed = nil
        abandon()
        self.lureEnd, self.expiredUntil = nil, nil
    end
    self.active = active
    self:CheckSwap()
    self:SyncPanel()
    self:SyncSpace()
end

-- A stop can arrive before fishing loot. Only settle a miss after
-- the grace period, and never let an old timer finish a newer cast.
local function miss(cast)
    if not cast or cast.caught then return end
    host.session.misses = host.session.misses + 1
    host.life.misses = host.life.misses + 1
end

local function channel(event)
    if not host.active then return end
    if event == "UNIT_SPELLCAST_CHANNEL_STOP" then
        local cast = host.cast
        if not cast then return end
        host.cast = nil
        if not cast.caught then
            host.pending = cast
            C_Timer.After(1.5,function()
                if host.pending ~= cast then return end
                host.pending = nil
                miss(cast)
                host:Refresh()
            end)
        end
    else
        local name,_,_,startMS,endMS = UnitChannelInfo("player")
        if readable(name) ~= host:FishingSpell() then return end
        if not host.cast then
            miss(host.pending)
            host.pending = nil
            -- Instant loot can skip LOOT_OPENED and even LOOT_CLOSED.
            lootOpen = false
            host.session.since = host.session.since or GetTime()
            host.cast = {}
            host.session.casts = host.session.casts + 1
            host.life.casts = host.life.casts + 1
        end
        if readable(startMS) and readable(endMS) and endMS>startMS then
            host.cast.finish, host.cast.length = endMS/1000, (endMS-startMS)/1000
        end
    end
    host:Refresh()
end

-- Optional diagnostic. Only print event names and elapsed time, never payloads.
local trace, traceFrame
local function stopTrace()
    if trace then
        trace:UnregisterAllEvents()
        trace:SetScript("OnEvent",nil)
        trace = nil
        host:Print("Fishing trace stopped.")
    end
end
host:AddCommand("trace","toggle a 45-second fishing event trace",function()
    if trace then stopTrace(); return end
    if not host.active then host:Print("Equip a fishing pole and enable BazFish first."); return end
    traceFrame = traceFrame or CreateFrame("Frame")
    local frame, start = traceFrame, GetTime()
    local token = {}
    frame.token = token
    trace = frame
    frame:RegisterAllEvents()
    frame:SetScript("OnEvent",function(_,event,unit)
        if event:find("FISH") or event:find("BOBBER") or event:find("SOFT_INTERACT")
            or event=="CHAT_MSG_LOOT" or event=="LOOT_READY" or event=="LOOT_OPENED" or event=="LOOT_CLOSED"
            or (event:find("^UNIT_SPELLCAST") and readable(unit)=="player") then
            host:Print(("+%.2fs  %s"):format(GetTime()-start,event))
        end
        if event=="PLAYER_REGEN_DISABLED" or not host.active then stopTrace() end
    end)
    host:Print("Fishing trace started for 45 seconds. Type /bazfish trace to stop.")
    C_Timer.After(45,function() if trace==frame and frame.token==token then stopTrace() end end)
end)

local function record(link, name, icon, amount, first)
    local s = host.session
    if first then s.last, s.lastIcon, s.lastAmount = name, icon, amount end
    addItem(s,name,icon,amount)
    addItem(host.life,name,icon,amount)
    host:RecordLocalCatch(link,name,icon,amount)
end

local function finishCatch(cast)
    local s = host.session
    lootOpen = true
    s.since = s.since or GetTime()
    if cast then
        cast.caught = true
        host.pending = nil
    else
        -- The pole may have been equipped mid-channel.
        s.casts = s.casts + 1
        host.life.casts = host.life.casts + 1
    end
    s.catches = s.catches + 1
    host.life.catches = host.life.catches + 1
    host:Refresh()
end

-- Read slots before instant-loot handlers empty them. Retry on OPENED
-- when READY fires before the slot data is available.
local function catch(fromItem)
    if lootOpen or not host.active or readable(fromItem) then return end
    local cast = host.pending or host.cast
    if cast and cast.caught then return end
    local fishing
    if IsFishingLoot then fishing = readable(IsFishingLoot()) end
    if cast and fishing then cast.fishingLoot = true end
    if fishing == false or (not fishing and not cast) then return end
    local slots = readable(GetNumLootItems()) or 0
    local first = true
    for slot = 1, slots do
        local icon, name, amount = GetLootSlotInfo(slot)
        name, amount = readable(name), readable(amount)
        if name and name ~= "" and amount and amount > 0 then
            local link = GetLootSlotLink and readable(GetLootSlotLink(slot))
            record(link,name,readable(icon),amount,first)
            first = false
        end
    end
    if not first then finishCatch(cast) end
end

-- If instant pickup beat both slot reads, match only a personal loot
-- message during this cast. Never count a party member's loot.
local function chatCatch(message)
    local cast = host.pending or host.cast
    if not cast or cast.caught or not readable(message) then return end
    local link = message:match("(|c%x+|Hitem:.-|h%[.-%]|h|r)") or message:match("(|Hitem:.-|h%[.-%]|h)")
    if not link then return end
    local id = tonumber(link:match("item:(%d+)"))
    if not id or not (cast.fishingLoot or host:IsKnownFish(id)) then return end
    local name = link:match("|h%[(.-)%]|h")
    local _, last = message:find(link,1,true)
    local qty = tonumber(message:sub(last+1):match("%d+")) or 1
    if LOOT_ITEM_SELF and message==LOOT_ITEM_SELF:format(link) then
        qty = 1
    elseif not LOOT_ITEM_SELF_MULTIPLE or message~=LOOT_ITEM_SELF_MULTIPLE:format(link,qty) then
        return
    end
    local lookup = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
    local icon = lookup and readable(select(5,lookup(id)))
    record(link,name,icon,qty,true)
    finishCatch(cast)
end

host:AddCommand("reset", "start a new fishing session", function()
    host:Restart()
    host:Print("New fishing session started.")
end)

host:OnInitialize(function()
    host.life = lifetime()
    host.life.casts = host.life.catches + host.life.misses
    local events = CreateFrame("Frame")
    for _, event in ipairs({"PLAYER_EQUIPMENT_CHANGED", "PLAYER_ENTERING_WORLD", "CHAT_MSG_LOOT", "LOOT_READY", "LOOT_OPENED", "LOOT_CLOSED",
        "UNIT_SPELLCAST_CHANNEL_START","UNIT_SPELLCAST_CHANNEL_UPDATE","UNIT_SPELLCAST_CHANNEL_STOP"}) do
        events:RegisterEvent(event)
    end
    events:SetScript("OnEvent", function(_, event, slot, fromItem)
        if event:find("^UNIT_SPELLCAST_CHANNEL") then
            if readable(slot)=="player" then channel(event) end
        elseif event == "CHAT_MSG_LOOT" then chatCatch(slot)
        elseif event == "LOOT_CLOSED" then lootOpen = false
        elseif event == "LOOT_READY" or event == "LOOT_OPENED" then catch(fromItem)
        elseif event == "PLAYER_ENTERING_WORLD" or slot == (INVSLOT_MAINHAND or 16) or slot == (INVSLOT_OFFHAND or 17) then
            host:GearChanged()
        end
    end)
    host:GearChanged()
end)
host:OnSettingChanged(function(key)
    if key == "*" or key == "enabled" then host:GearChanged()
    elseif key == "position" or key == "scale" then host:SyncPanel() end
end)
