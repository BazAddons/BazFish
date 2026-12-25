-- SPDX-License-Identifier: MIT
local _, private = ...
local host, theme = BazFish, BazFish.Theme
local readable = private.BazHost.Readable
local floor = math.floor

local function duration(seconds)
    local mins = floor(seconds / 60)
    return ("%d:%02d"):format(mins, floor(seconds % 60))
end

local sea = {r=.22,g=.78,b=.84}
local function skill(...)
    for i=1,select("#",...) do
        local index = readable(select(i,...))
        if index then
            local _,_,rank,cap,_,_,line,bonus = GetProfessionInfo(index)
            if readable(line)==356 and readable(rank) and readable(cap) and cap>0 then
                return rank,cap,readable(bonus) or 0
            end
        end
    end
end

local function updateGuide(f, rows, page)
    if f.rows == rows and f.page == page then return end
    f.rows, f.page = rows, page
    local seen = 0
    for _,row in ipairs(rows) do if row.count then seen=seen+1 end end
    theme.SetText(f.total, ("%d recorded"):format(seen))
    f.more:SetShown(#rows>6)
    theme.SetText(f.pages, ("%d / %d  >"):format(page,math.ceil(#rows/6)))
    f.empty:SetShown(#rows==0)
    f.legend:SetShown(#rows>0)
    theme.SetText(f.legend, host:Get("estimates") and "Classic estimates  ·  |cff7ae6efSeen here|r" or "Recorded across all characters")
    for i,cell in ipairs(f.cells) do
        local row = rows[(page-1)*6+i]
        cell.row = row
        cell:SetShown(row~=nil)
        if row then
            cell.icon:SetTexture(row.icon or 136245)
            theme.SetText(cell.nameText, host:Get("shortNames") and row.name:gsub("^Raw ", "") or row.name)
            theme.SetText(cell.detail, row.count and ("Seen here  ×"..row.count) or row.water)
            if row.count then cell.detail:SetTextColor(.48,.9,.94)
            else cell.detail:SetTextColor(.86,.76,.59) end
            if GameTooltip:IsOwned(cell) then cell:GetScript("OnEnter")(cell) end
        end
    end
end

local function updateHaul(f, s)
    local h = f.haul
    if h.session ~= s or h.total ~= s.total then
        h.session,h.total,h.page = s,s.total,1
        h.names = {}
        for name in pairs(s.items) do h.names[#h.names+1] = name end
        local byName = host:Get("haulOrder")=="name"
        table.sort(h.names,function(a,b)
            if byName or s.items[a]==s.items[b] then return a<b end
            return s.items[a]>s.items[b]
        end)
        h.shownPage = nil
    end
    if h.shownPage == h.page then return end
    h.shownPage = h.page
    local n = #h.names
    theme.SetText(h.summary, ("%d items  ·  %d types"):format(s.total,n))
    h.empty:SetShown(n==0)
    h.more:SetShown(n>5)
    theme.SetText(h.pages, ("%d / %d  >"):format(h.page,math.ceil(n/5)))
    for i,row in ipairs(h.list) do
        local name = h.names[(h.page-1)*5+i]
        row:SetShown(name~=nil)
        if name then
            local count = s.items[name]
            row.icon:SetTexture(s.icons[name] or 136245)
            theme.SetText(row.title,name)
            theme.SetText(row.amount, host:Get("percentages") and
                ("×%d   %.0f%%"):format(count,100*count/s.total) or ("×"..count))
            row.bar:SetProgress(count/s.total,nil,nil,sea)
        end
    end
end

local gold = {r=1,g=.72,b=.22}
local function castProgress(f, cast)
    local left = math.max(0,cast.finish-GetTime())
    theme.SetText(f.skillTitle,"Line in water")
    theme.SetText(f.skill,host:Get("tenths") and ("%.1f s"):format(left) or ("%d s"):format(math.ceil(left)))
    local remaining = left/cast.length
    f.progress:SetProgress(host:Get("castDirection")=="fill" and 1-remaining or remaining,nil,nil,gold)
    f.fraction = nil
end

local function lureStatus(f)
    local enchanted, ms = GetWeaponEnchantInfo()
    local now = GetTime()
    if readable(enchanted) and readable(ms) and ms>0 then
        host.lureEnd, host.expiredUntil = now + ms/1000, nil
        local low = host:Get("lureAlerts") and ms<=host:Get("warnSeconds")*1000
        theme.SetText(f.lure,(low and "Lure!  " or "Lure  ")..duration(math.ceil(ms/1000)))
        f.lure:SetTextColor(1,low and .32 or .82,.22)
    else
        if host:Get("lureAlerts") and host.lureEnd and now>=host.lureEnd-1 then
            host.expiredUntil = now + host:Get("expirySeconds")
        end
        host.lureEnd = nil
        local expired = host.expiredUntil and now<host.expiredUntil
        theme.SetText(f.lure,expired and "Lure expired" or "No lure")
        f.lure:SetTextColor(1,expired and .25 or .52,.22)
    end
end

function host:Refresh()
    local f = self.panel
    if not f or not (self.active or self.preview) then return end
    local s, seconds = self.session, self:Elapsed()
    local itemRate = self:Get("rateUnit")=="items"
    local units = itemRate and s.total or s.catches
    local pace = units > 0 and seconds >= 1 and floor(units * 3600 / seconds + .5) or nil
    if self.active then
        lureStatus(f)
    else
        theme.SetText(f.lure, BazFishGear and BazFishGear.restoring and "Restore gear" or "Equip pole")
        f.lure:SetTextColor(1,.82,.22)
    end
    local rows, zone = self:LocalGuide()
    theme.SetText(f.zone, zone or "Fishing")
    if not f.compact then updateGuide(f, rows, self.page) end
    local h = f.haul
    local totals = not f.compact and h.lifetime and self.life or s
    if not f.compact then updateHaul(f,totals) end
    if self:Get("castTimer") and self.cast and self.cast.finish then
        castProgress(f,self.cast)
    else
        theme.SetText(f.skillTitle,"Fishing skill")
        local rank,cap,bonus
        if GetProfessions and GetProfessionInfo then rank,cap,bonus = skill(GetProfessions()) end
        theme.SetText(f.skill, rank and ("%d / %d"):format(rank,cap)
            .. (bonus>0 and ("  |cff88ebbc+%d|r"):format(bonus) or "") or "—")
        local fraction = rank and rank/cap or 0
        if f.fraction ~= fraction then
            f.progress:SetProgress(fraction,nil,nil,sea)
            f.fraction = fraction
        end
    end
    theme.SetText(f.count,tostring(totals.catches))
    if h:IsShown() then
        local completed = totals.catches + totals.misses
        theme.SetText(f.time,tostring(totals.casts))
        theme.SetText(f.rate,completed>0 and ("%.0f%%"):format(100*totals.catches/completed) or "—")
        theme.SetText(h.misses,("Missed casts   %d"):format(totals.misses))
    else
        theme.SetText(f.rateTitle,itemRate and "Items / hour" or "Per hour")
        theme.SetText(f.time, duration(seconds))
        theme.SetText(f.rate, pace and tostring(pace) or "—")
    end
    if f.compact then return end
    f.lastIcon:SetTexture(s.lastIcon or 136245)
    f.topIcon:SetTexture(s.topIcon or 136245)
    f.lastIcon:SetAlpha(s.lastIcon and 1 or .35)
    f.topIcon:SetAlpha(s.topIcon and 1 or .35)
    if f.displayedAmount ~= s.lastAmount then
        f.displayedAmount = s.lastAmount
        f.last:SetWidth(s.lastAmount and s.lastAmount>1 and 172 or 212)
    end
    theme.SetText(f.last, s.last or "Waiting for a bite")
    theme.SetText(f.lastAmount, s.last and s.lastAmount>1 and ("×"..s.lastAmount) or "")
    theme.SetText(f.top, s.favorite or "—")
    theme.SetText(f.topAmount, s.favorite and ("×"..s.best) or "")
end

local fullHeight, compactHeight = 470, 190
-- Save positions in full-window coordinates so the portrait stays put.
local function anchorShift(f, point)
    if not f.compact or point:find("TOP") then return 0 end
    return (fullHeight - compactHeight) * (point:find("BOTTOM") and 1 or .5)
end

local function moved(f)
    local point, _, relative, x, y = f:GetPoint()
    host:Set("position", {point, relative, x, y - anchorShift(f,point)})
end

-- The profession card has a baked-in bevel and drop shadow. Sample
-- only the illustration, using the window's existing background bounds.
local function fishingBackground(f)
    if not host:Get("artwork") then
        f.bg:SetColorTexture(.07,.07,.08,1)
        return
    end
    local atlas = "Profession-overview-card-generic-fishing"
    local tile = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas)
    if not tile or not tile.leftTexCoord then return end
    local source = tile.file or tile.filename
    if not source then return end
    local dx = (tile.rightTexCoord - tile.leftTexCoord) * .065
    local dy = (tile.bottomTexCoord - tile.topTexCoord) * .055
    local bottom = tile.bottomTexCoord-dy
    local top = tile.topTexCoord+dy
    if f.compact then
        top = bottom - (bottom-top)*(compactHeight-21)/(fullHeight-21)
    end
    f.bg:SetTexture(source)
    f.bg:SetTexCoord(tile.leftTexCoord+dx, tile.rightTexCoord-dx,
        top, bottom)
end

-- Only explicit closes restore gear. The combat driver also hides the panel.
function host:ClosePanel()
    if self:Get("restoreOnClose") and BazFishGear and (self:HasPole() or BazFishGear.restoring) then
        self:SwapGear()
    end
    self.preview = nil
    self.dismissed = self.active
    self:SyncPanel()
    self:SyncSpace()
end

local function build()
    local f = host:CreateWindow({
        name = "BazFishPanel", titleBar = true, title = "BazFish", icon = 136245,
        width = 372, height = fullHeight, close = true,
        onClose = function() host:ClosePanel() end,
        portraitActions = {
            tooltip = function(tip)
                tip:AddLine("Left-click to toggle compact mode", 1,1,1)
            end,
            click = function(mouse)
                if mouse=="LeftButton" then host:Set("compact",not host:Get("compact")) end
            end,
        },
        strata = "MEDIUM", escape = false, opacity = .92, onMove = moved,
    })
    local body = f.content
    local function label(parent, x, y, width, align, font, text)
        local fs = theme.FontString(parent, "OVERLAY", font)
        fs:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
        fs:SetWidth(width)
        fs:SetWordWrap(false)
        fs:SetJustifyH(align)
        if text then theme.SetText(fs, text) end
        return fs
    end
    local drag = f:GetScript("OnDragStart")
    f:SetScript("OnDragStart",function(...)
        if not host:Get("locked") and not InCombatLockdown() then drag(...) end
    end)
    local inset, top, iconSize, gap = 6, 6, 32, 8
    local rowY = -(top + iconSize/2)
    f.zone = label(body, 6, -rowY-9, 184, "LEFT", "GameFontNormalLarge")
    -- Anchor both centers to the content frame. Secure buttons cannot
    -- anchor to a font string, even outside combat.
    f.lure = theme.FontString(body, "OVERLAY", "GameFontHighlight")
    f.lure:SetPoint("RIGHT", body, "TOPRIGHT", -inset-iconSize-gap, rowY)
    f.lure:SetWidth(109)
    f.lure:SetWordWrap(false)
    f.lure:SetJustifyH("RIGHT")
    local function rule(y,parent)
        local line = host:CreateWindowDivider(parent or body, f.NineSlice.TopEdge)
        line:SetPoint("TOPLEFT", -7, -y)
        line:SetPoint("TOPRIGHT", 7, -y)
        return line
    end
    f.skillTitle = label(body, 6, 47, 140, "LEFT", "GameFontNormal", "Fishing skill")
    f.skill = label(body, 158, 47, 184, "RIGHT", "GameFontHighlight")
    f.progress = private.BazSkin.CreateProgressBar(body,336,{thin=true,height=12})
    f.progress:SetPoint("TOPLEFT",6,-67)
    local titles = {}
    local captions = {"Catches", "Session", "Per hour"}
    for i, field in ipairs({"count", "time", "rate"}) do
        local x = 12 + (i-1)*108
        f[field] = label(body, x, 100, 108, "CENTER", "GameFontHighlightLarge")
        titles[i] = label(body, x, 124, 108, "CENTER", "GameFontNormal", captions[i])
    end
    f.rateTitle = titles[3]
    f.count:SetTextColor(.48, .9, .94)
    local divider = rule(149)

    local overview = CreateFrame("Frame",nil,body)
    overview:SetAllPoints(body)
    local function catchRow(y, title, width)
        local icon = overview:CreateTexture(nil, "ARTWORK")
        icon:SetSize(30,30)
        icon:SetPoint("TOPLEFT",6,-y)
        label(overview, 45,y+8,84,"LEFT","GameFontNormal",title)
        local name = label(overview,130,y+8,width,"RIGHT","GameFontHighlight")
        local amount = label(overview,303,y+8,39,"RIGHT","GameFontNormal")
        return name, icon, amount
    end
    f.last, f.lastIcon, f.lastAmount = catchRow(164, "Last catch", 212)
    f.top, f.topIcon, f.topAmount = catchRow(204, "Most caught", 172)
    rule(248,overview)
    label(overview, 6,263,194,"LEFT","GameFontNormalLarge","Local catches")
    f.total = label(overview, 208,266,134,"RIGHT","GameFontHighlightSmall")
    f.empty = label(overview, 6,328,336,"CENTER","GameFontHighlight","Fish here to start a local record.")
    f.cells = {}
    local function hideTip(cell)
        if GameTooltip:IsOwned(cell) then GameTooltip:Hide() end
    end
    local function showTip(cell)
        if not host:Get("guideTips") then hideTip(cell); return end
        local row = cell.row
        GameTooltip:SetOwner(cell,"ANCHOR_RIGHT")
        GameTooltip:SetText(row.name)
        if row.count then
            GameTooltip:AddLine("Fishing loot seen in this zone: "..row.count,.48,.9,.94)
        else
            GameTooltip:AddLine(row.water,1,.82,0)
            GameTooltip:AddLine("Classic estimate. Forever catches may vary.",1,1,1,true)
        end
        GameTooltip:Show()
    end
    for i=1,6 do
        local cell = CreateFrame("Frame",nil,overview)
        cell:SetSize(164,34)
        cell:SetPoint("TOPLEFT",6+((i-1)%2)*172,-290-floor((i-1)/2)*40)
        cell:EnableMouse(true)
        cell.icon = cell:CreateTexture(nil,"ARTWORK")
        cell.icon:SetSize(28,28)
        cell.icon:SetPoint("LEFT")
        for _,key in ipairs({"nameText","detail"}) do
            local text = theme.FontString(cell,"OVERLAY","GameFontHighlightSmall")
            text:SetPoint("TOPLEFT",35,key=="detail" and -18 or -3)
            text:SetWidth(129)
            text:SetJustifyH("LEFT")
            text:SetWordWrap(false)
            cell[key] = text
        end
        cell:SetScript("OnEnter",showTip)
        cell:SetScript("OnLeave",hideTip)
        cell:SetScript("OnHide",hideTip)
        f.cells[i] = cell
    end
    f.more = CreateFrame("Button",nil,overview)
    f.more:SetSize(64,22)
    f.more:SetPoint("BOTTOMRIGHT",-4,1)
    f.pages = theme.FontString(f.more,"OVERLAY","GameFontNormalSmall")
    f.pages:SetPoint("CENTER")
    f.more:SetScript("OnClick",function()
        host.page = host.page % math.ceil(#host.guide/6) + 1
        host:Refresh()
    end)
    f.legend = label(overview, 6,410,245,"LEFT","GameFontHighlightSmall")

    local h = CreateFrame("Frame",nil,body)
    h:SetAllPoints(body)
    f.haul = h
    h.misses = label(h,6,410,235,"LEFT","GameFontNormalSmall")
    h.heading = label(h, 6,165,154,"LEFT","GameFontNormalLarge","Session haul")
    h.summary = label(h, 170,168,172,"RIGHT","GameFontHighlightSmall")
    h.empty = label(h, 6,261,336,"CENTER","GameFontHighlight","Your first catch will appear here.")
    h.list = {}
    for i=1,5 do
        local row = CreateFrame("Frame",nil,h)
        row:SetSize(336,36)
        row:SetPoint("TOPLEFT",6,-194-(i-1)*42)
        row.icon = row:CreateTexture(nil,"ARTWORK")
        row.icon:SetSize(32,32)
        row.icon:SetPoint("LEFT")
        row.title = label(row, 42,1,200,"LEFT","GameFontHighlight")
        row.amount = label(row, 245,1,91,"RIGHT","GameFontNormal")
        row.bar = private.BazSkin.CreateProgressBar(row,294,{thin=true,height=12})
        row.bar:SetPoint("TOPLEFT",42,-21)
        h.list[i] = row
    end
    h.more = CreateFrame("Button",nil,h)
    h.more:SetSize(72,22)
    h.more:SetPoint("BOTTOMRIGHT",-4,1)
    h.pages = theme.FontString(h.more,"OVERLAY","GameFontNormalSmall")
    h.pages:SetPoint("CENTER")
    h.more:SetScript("OnClick",function()
        h.page = h.page % math.ceil(#h.names/5) + 1
        updateHaul(f,h.session)
    end)
    h:Hide()
    local function showView(_,id)
        f.fullView = id
        local guide = f.compact or id=="guide"
        overview:SetShown(not f.compact and guide)
        h.lifetime = id=="life"
        h:SetShown(not guide)
        theme.SetText(h.heading,h.lifetime and "Lifetime haul" or "Session haul")
        theme.SetText(titles[2],guide and "Session" or "Casts")
        theme.SetText(titles[3],guide and "Per hour" or "Success")
        host:Refresh()
    end
    host:AttachWindowSideTabs(f,{
        {id="guide",title="Local catches",icon=136245},
        {id="haul",title="Session haul",icon=133887},
        {id="life",title="Lifetime haul · All characters",icon=133743},
    },showView,{side="right", leftIconOffsetX=4}):SetSelected("guide")
    function f:ShowView(id)
        self.bazSideTabs:SetSelected(id)
        showView(self,id)
    end

    function f:SetCompact(compact)
        if self.compact == compact then return end
        self.compact = compact
        local view = self.fullView or "guide"
        self.bazSideTabs:SetVisible(compact and {} or {"guide","haul","life"})
        divider:SetShown(not compact)
        self:SetHeight(compact and compactHeight or fullHeight)
        fishingBackground(self)
        self:ShowView(view)
    end

    -- Keep the secure template's own click handler. Each cast requires a click.
    local cast = theme.CreateButton(f, {
        template = "SecureActionButtonTemplate", width = iconSize, height = iconSize,
    })
    cast:SetPoint("RIGHT", body, "TOPRIGHT", -inset, rowY)
    cast:SetFrameLevel(f:GetFrameLevel()+5)
    cast.face = host:CreateWindowPortrait(cast,136245,iconSize)
    cast.face:SetPoint("CENTER")
    cast.face:EnableMouse(false)
    cast.face.portrait:SetAlpha(.88)
    cast:RegisterForClicks("LeftButtonDown", "LeftButtonUp")
    cast:SetAttribute("type1", "spell")
    cast:SetAttribute("spell1", host:FishingSpell())
    f.castIcon = cast
    cast:SetScript("OnEnter", function(self)
        self.face.portrait:SetAlpha(1)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Cast line")
        if host.spaceMode then
            GameTooltip:AddLine(host.spaceMode == "reel" and "Space to reel in at the splash." or "Space to cast.", 1, .82, 0)
        end
        GameTooltip:Show()
    end)
    local function leave(self)
        self.face.portrait:SetAlpha(.88)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end
    local swap = CreateFrame("Button",nil,f)
    swap:SetSize(iconSize,iconSize)
    swap:SetPoint("RIGHT",body,"TOPRIGHT",-inset,rowY)
    swap:SetFrameLevel(f:GetFrameLevel()+5)
    swap.face = host:CreateWindowPortrait(swap,136245,iconSize)
    swap.face:SetPoint("CENTER")
    swap.face:EnableMouse(false)
    swap.face.portrait:SetAlpha(.88)
    swap:SetScript("OnClick",function() host:SwapGear() end)
    swap:SetScript("OnEnter",function(self)
        self.face.portrait:SetAlpha(1)
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetText(self.restore and "Restore weapons" or "Equip fishing pole")
        GameTooltip:AddLine(self.restore and "Return to your previous main hand and off-hand."
            or "Save your weapons and equip the first fishing pole in your bags.",1,.82,0,true)
        GameTooltip:Show()
    end)
    swap:SetScript("OnLeave",leave)
    swap:SetScript("OnHide",leave)
    f.swapIcon = swap
    function f:UpdateGearButtons()
        local saved = BazFishGear
        local restore = saved and (host.active or saved.restoring)
        local both = host.active and restore
        swap.restore = restore
        swap.face.portrait:SetTexture(restore and saved.main.icon or (restore and 135274 or 136245))
        swap:SetShown(not host.active or not not restore)
        cast:SetShown(host.active)
        local right = -inset - (both and iconSize+gap or 0)
        cast:ClearAllPoints()
        cast:SetPoint("RIGHT",body,"TOPRIGHT",right,rowY)
        self.lure:ClearAllPoints()
        self.lure:SetPoint("RIGHT",body,"TOPRIGHT",right-iconSize-gap,rowY)
        self.zone:SetWidth(both and 144 or 184)
        if swap:IsShown() and GameTooltip:IsOwned(swap) then swap:GetScript("OnEnter")(swap) end
    end
    cast:SetScript("OnLeave", leave)
    cast:SetScript("OnHide", leave)
    local tick, animation = 0, 0
    f:SetScript("OnUpdate", function(_, dt)
        if host.cast and host.cast.finish and host:Get("castTimer") then
            animation = animation + dt
            if animation >= .033 then
                animation = 0
                castProgress(f,host.cast)
            end
        end
        tick = tick + dt
        if tick >= 1 then tick = 0; host:Refresh() end
    end)
    return f
end

-- The cast button protects its parent. Defer layout changes in combat and
-- have the secure visibility driver hide the panel for the fight.
local function sync()
    local f = host.panel
    if host.dismissed or (not host.active and not host.preview) then
        if f then
            f.reopening = true
            if UnregisterStateDriver then UnregisterStateDriver(f, "visibility") end
            f:Hide()
        end
        return
    end
    if not f then f = build(); host.panel = f; f.reopening = true end
    f.bazSideTabs:SetSide(host:Get("tabSide"))
    f:SetCompact(host:Get("compact"))
    if f.reopening then
        f.reopening = nil
        local tab = host:Get("startTab")
        if tab ~= "remember" then f:ShowView(tab) end
    end
    local pole = GetInventoryItemTexture and readable(GetInventoryItemTexture("player", INVSLOT_MAINHAND or 16))
    f.castIcon.face.portrait:SetTexture(pole or 136245)
    f:UpdateGearButtons()
    f.bg:SetAlpha(host:Get("opacity"))
    f:SetScale(host:Get("scale"))
    local pos = host:Get("position")
    f:ClearAllPoints()
    if pos then f:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4]+anchorShift(f,pos[1]))
    else f:SetPoint("CENTER", UIParent, "CENTER", 310, -100+anchorShift(f,"CENTER")) end
    if RegisterStateDriver then RegisterStateDriver(f, "visibility", "[combat] hide; show") end
    f:Show()
    host:Refresh()
end

function host:SyncPanel()
    private.BazHost.AfterCombat(sync)
end

host:OnSettingChanged(function(key)
    local all = key=="*"
    if all or key=="estimates" or key=="guideOrder" or key=="shortNames" then
        host.guide = nil
    end
    if all or key=="lureAlerts" or key=="expirySeconds" then host.expiredUntil = nil end
    local f = host.panel
    if not f then return end
    if key=="compact" or key=="tabSide" then host:SyncPanel(); return end
    if key=="scale" or key=="position" or key=="enabled" or key=="locked" then return end
    if all or key=="artwork" then fishingBackground(f) end
    if all or key=="opacity" then f.bg:SetAlpha(host:Get("opacity")) end
    if key=="opacity" or key=="artwork" then return end
    if all or key=="haulOrder" or key=="percentages" then f.haul.session = nil end
    if key=="guideTips" and not host:Get("guideTips") then
        for _,cell in ipairs(f.cells) do
            if GameTooltip:IsOwned(cell) then GameTooltip:Hide() end
        end
    end
    if all or key=="startTab" then
        local tab = host:Get("startTab")
        if tab~="remember" then f:ShowView(tab) end
    end
    host:Refresh()
end)
