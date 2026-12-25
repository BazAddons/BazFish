-- SPDX-License-Identifier: MIT
local _, private = ...
local host, readable = BazFish, private.BazHost.Readable

-- Selected Classic possibilities, not Forever drop tables. See README for sources.
local fish = {
    [6291]={"Brilliant Smallfish",133894,"Inland"},
    [6289]={"Longjaw Mud Snapper",133918,"Inland"},
    [6308]={"Bristle Whisker Catfish",133916,"Inland"},
    [6303]={"Slitherskin Mackerel",133910,"Coast"},
    [6358]={"Oily Blackmouth",134302,"Open water or pools"},
    [6359]={"Firefin Snapper",134299,"Look for pools"},
    [6361]={"Rainbow Fin Albacore",133911,"Coast"},
    [6362]={"Rockscale Cod",133890,"Coast"},
    [8365]={"Mithril Head Trout",133888,"Inland"},
    [12238]={"Darkshore Grouper",133912,"Coast or inland"},
    [13422]={"Stonescale Eel",133897,"Coast"},
    [4603]={"Spotted Yellowtail",133887,"Coast"},
    [13754]={"Glossy Mightfish",134301,"Coast"},
    [13759]={"Nightfin Snapper",133909,"Inland, best at night"},
    [13760]={"Sunscale Salmon",133905,"Inland, daytime"},
    [21071]={"Sagefish",133906,"Inland pools"},
    [21153]={"Greater Sagefish",133907,"Inland pools"},
}
local zones = {}
local function group(maps, ...)
    local ids = {...}
    for _, map in ipairs(maps) do zones[map] = ids end
end
group({1453,1454,1455,1456,1457,1458},6291,6289,6308)
group({1411,1438},6291,6303)
group({1412,1420,1426,1429},6291,6289)
group({1439},12238,6358,6361,6289,6303,6291)
group({1413,1421,1436},6358,6361,6289,6308)
group({1432},6358,21071,6289,6308)
group({1431,1433},6308,6289)
group({1424,1437,1442},6308,6359,21071)
group({1440},6308,21071)
group({1416},8365,21153)
group({1417,1443,1445},8365,6362)
group({1434},8365,6362,21153,4603,13422)
group({1435},6362)
group({1441},8365)
group({1444,1447,1425},4603,13754,13422,13759,13760)
group({1446},4603,13754,13422)
group({1422,1423,1448,1449,1450,1452},13759,13760)

local function location()
    local id = C_Map and C_Map.GetBestMapForUnit and readable(C_Map.GetBestMapForUnit("player"))
    local name = readable(GetRealZoneText())
    if name == "" then name = nil end
    return id or name, name
end

function host:IsKnownFish(id)
    return fish[id] ~= nil
end

function host:RecordLocalCatch(link, name, icon, amount)
    local zone = location()
    if not zone then return end
    local key = link and tonumber(link:match("item:(%d+)")) or name
    BazFishJournal = BazFishJournal or {}
    local log = BazFishJournal[zone] or {}
    BazFishJournal[zone] = log
    local row = log[key] or {name=name, icon=icon, count=0}
    log[key] = row
    row.count = row.count + amount
    self.guideZone = nil
end

function host:LocalGuide()
    local zone, name = location()
    if not self.guide or self.guideZone ~= zone then
        local rows = {}
        local log = BazFishJournal and BazFishJournal[zone] or {}
        for _, row in pairs(log) do rows[#rows+1] = row end
        local byName = self:Get("guideOrder")=="name"
        table.sort(rows, function(a,b)
            if byName or a.count == b.count then return a.name < b.name end
            return a.count > b.count
        end)
        local estimates = self:Get("estimates") and zones[zone]
        for _, id in ipairs(estimates or {}) do
            local info = fish[id]
            if not log[id] and not log[info[1]] and not log["Raw "..info[1]] then
                rows[#rows+1] = {name=info[1], icon=info[2], water=info[3]}
            end
        end
        self.guide, self.guideZone, self.page = rows, zone, 1
    end
    return self.guide, name
end
