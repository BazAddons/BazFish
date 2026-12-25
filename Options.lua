-- SPDX-License-Identifier: MIT
local _, private = ...
local host = BazFish
local Section, Add, Button = host:NewSettingsSpec()
Section("panel", "Panel", 1)
Add("panel", "enabled", "Show fishing panel", "toggle", true, {
    desc = "Appears when a fishing pole is equipped. Hides in combat. Turning this off pauses tracking and releases Space.",
})
Add("panel", "compact", "Compact mode", "toggle", false, {
    desc = "Keep the fishing controls and session stats. Left-click the title portrait to switch views.",
})
Add("panel", "locked", "Lock panel position", "toggle", false, {
    desc = "Prevent dragging while keeping the buttons and tabs usable.",
})
Add("panel", "tabSide", "Side tab position", "select", "right", {
    values = { left="Left", right="Right" }, sorting = {"left","right"},
    desc = "Move all three tabs to the selected edge of the fishing panel.",
})
Add("panel", "startTab", "Opening tab", "select", "remember", {
    values = { remember="Last used this session", guide="Local catches", haul="Session haul", life="Lifetime haul" },
    sorting = {"remember","guide","haul","life"},
    desc = "Choose the view to show when you equip your pole.",
})
Button("panel", "center", "Reset position", function() host:Set("position", nil) end)

Section("appearance", "Appearance", 2)
Add("appearance", "scale", "Panel size", "slider", 1, {
    min = .75, max = 1.5, step = .05, format = "percent", live = true,
})
Add("appearance", "opacity", "Background opacity", "slider", .92, {
    min = .2, max = 1, step = .01, format = "percent", live = true,
    desc = "Adjust the background without fading the text or icons.",
})
Add("appearance", "artwork", "Fishing artwork", "toggle", true, {
    desc = "Turn off for a plain dark background.",
})
Add("appearance", "fontFace", "Font", "select", "baz", {
    values = function() return host:FontChoices() end,
    sorting = function() return host:FontOrder() end,
})

Section("casting", "Casting", 3)
Add("casting", "autoEquipPole", "Equip pole when opening BazFish", "toggle", false, {
    desc = "Opening the panel with the macro outside combat saves your weapons and equips the first unlocked pole in your bags. Click the weapon icon to switch back.",
    disabled = function() return not host:Get("enabled") end,
})
Add("casting", "restoreOnClose", "Restore weapons when closing BazFish", "toggle", false, {
    desc = "Close with the macro or title-bar X outside combat to re-equip the main hand and off-hand saved by BazFish. Finish your cast first. Temporary hides leave gear alone.",
    disabled = function() return not host:Get("enabled") end,
})
Add("casting", "spaceFishing", "Fish with Space", "toggle", true, {
    desc = "With a pole equipped outside combat, press Space to cast. Press again at the splash to reel in. Unequip the pole to restore your normal key.",
    disabled = function() return not host:Get("enabled") end,
})
Add("casting", "castTimer", "Show cast countdown", "toggle", true, {
    desc = "Show time left on the line in place of the skill bar while fishing.",
})
local function timerOff() return not host:Get("castTimer") end
Add("casting", "tenths", "Show tenths of a second", "toggle", true, { disabled=timerOff })
Add("casting", "castDirection", "Cast bar direction", "select", "drain", {
    values = {drain="Drain as time runs out", fill="Fill as time passes"},
    sorting = {"drain","fill"}, disabled=timerOff,
})

Section("lures", "Lure reminders", 4)
Add("lures", "lureAlerts", "Show visual lure warnings", "toggle", true, {
    desc = "Highlight the timer before the main-hand enchant expires and briefly show an expiration message. The normal timer stays visible either way.",
})
local function alertsOff() return not host:Get("lureAlerts") end
Add("lures", "warnSeconds", "Warn before expiry (seconds)", "slider", 30, {
    min=5, max=120, step=5, disabled=alertsOff,
})
Add("lures", "expirySeconds", "Show expired message (seconds)", "slider", 12, {
    min=0, max=60, step=1, disabled=alertsOff, desc="Set to zero to skip the expired message.",
})

Section("guide", "Local catches", 5)
Add("guide", "estimates", "Include Classic estimates", "toggle", true, {
    desc = "Turn off to show only loot your characters have seen in this zone.",
})
Add("guide", "guideOrder", "Sort recorded catches by", "select", "count", {
    values={count="Most caught", name="Item name"}, sorting={"count","name"},
})
Add("guide", "guideTips", "Show local catch tooltips", "toggle", true)
Add("guide", "shortNames", "Hide the Raw prefix in the guide", "toggle", true)

Section("haul", "Session and lifetime hauls", 6)
Add("haul", "haulOrder", "Sort haul by", "select", "count", {
    values={count="Most caught", name="Item name"}, sorting={"count","name"},
})
Add("haul", "percentages", "Show each item's percentage", "toggle", true, {
    desc = "Show each item's share of the haul beside its quantity.",
})
Add("haul", "rateUnit", "Hourly rate", "select", "catches", {
    values={catches="Catches per hour",items="Items per hour"}, sorting={"catches","items"},
    desc="One catch may yield several items. This only changes the rate on the local catches tab.",
})
Button("haul", "restart", "Start a new session", function() host:Restart() end, {
    desc = "Clear current session statistics. Keep lifetime totals and zone history.",
})

function host:ShowOptions()
    self:OpenOptionsPanel(self.name)
end

host:OnInitialize(function()
    host:RegisterOptionsTable(host.name, { name = host.title, type = "group", args = {} })
    host:AddToSettings(host.name, host.title)
    local function page(name, order, sections)
        local key = host.name .. "-" .. name
        host:RegisterOptionsTable(key, function()
            return host:BuildOptionsTableFromSpec(host.name, {name=name, headers=true, only=sections})
        end)
        host:AddToSettings(key, name, host.name, order)
    end
    page("General", 1, {panel=true, appearance=true})
    page("Fishing", 2, {casting=true, lures=true})
    page("Catches", 3, {guide=true, haul=true})
end)
