-- SPDX-License-Identifier: MIT
local _, private = ...
local host = BazFish
local readable = private.BazHost.Readable
local owner, mode, priorInteract
local interact = "SoftTargetInteract"
local any = tostring(Enum and Enum.SoftTargetEnableFlags and Enum.SoftTargetEnableFlags.Any or 3)

function host:FishingSpell()
    local spell = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(7620)
    return spell or (GetSpellInfo and GetSpellInfo(7620)) or "Fishing"
end

-- Only borrow keyboard interaction while the line is out. Respect changes
-- the player makes to the setting during the channel.
local function keyboardInteract(on)
    local get = C_CVar and C_CVar.GetCVar or GetCVar
    local set = C_CVar and C_CVar.SetCVar or SetCVar
    if not (get and set) then return end
    local current = get(interact)
    if on and current and current ~= any then
        priorInteract = current
        set(interact, any)
    elseif not on and priorInteract then
        if current == any then set(interact, priorInteract) end
        priorInteract = nil
    end
end

local function update()
    if not owner or InCombatLockdown() then return end
    local nextMode
    if host.active and not host.dismissed and host:Get("spaceFishing") then
        local channel = readable(UnitChannelInfo("player"))
        if not channel then nextMode = "cast"
        elseif channel == host:FishingSpell() then nextMode = "reel" end
    end
    if mode == nextMode then return end
    ClearOverrideBindings(owner)
    keyboardInteract(nextMode == "reel")
    if nextMode == "cast" then
        SetOverrideBindingSpell(owner, true, "SPACE", host:FishingSpell())
    elseif nextMode == "reel" then
        SetOverrideBinding(owner, true, "SPACE", "INTERACTTARGET")
    end
    mode, host.spaceMode = nextMode, nextMode
    local icon = host.panel and host.panel.castIcon
    if icon and GameTooltip:IsOwned(icon) then icon:GetScript("OnEnter")(icon) end
end

local function initialize()
    owner = CreateFrame("Frame", nil, UIParent, "SecureHandlerStateTemplate")
    -- In combat only a secure state transition can release our override.
    owner:SetAttribute("_onstate-combat", [[
        if newstate == "yes" then self:ClearBindings() end
    ]])
    RegisterStateDriver(owner, "combat", "[combat] yes; no")
    owner:RegisterEvent("PLAYER_REGEN_DISABLED")
    owner:RegisterEvent("PLAYER_REGEN_ENABLED")
    owner:RegisterEvent("PLAYER_LOGOUT")
    for _,event in ipairs({"UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_UPDATE",
                           "UNIT_SPELLCAST_CHANNEL_STOP"}) do
        owner:RegisterEvent(event)
    end
    owner:SetScript("OnEvent", function(_, event, unit)
        if event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_LOGOUT" then
            mode, host.spaceMode = nil, nil
            keyboardInteract(false)
        elseif event == "PLAYER_REGEN_ENABLED" or unit == "player" then
            update()
            -- Some clients finish updating the channel after the stop event.
            if event == "UNIT_SPELLCAST_CHANNEL_STOP" and mode == "reel" and C_Timer then
                C_Timer.After(0, update)
            end
        end
    end)
    update()
end

function host:SyncSpace()
    private.BazHost.AfterCombat(update)
end

host:OnInitialize(function() private.BazHost.AfterCombat(initialize) end)
host:OnSettingChanged(function(key)
    if key == "spaceFishing" then host:SyncSpace() end
end)
