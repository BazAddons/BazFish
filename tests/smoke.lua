local channel, action, driver
local interact = "2"
function UnitChannelInfo(unit) assert(unit=="player"); return channel end
function GetCVar(name) assert(name=="SoftTargetInteract"); return interact end
function SetCVar(name, value) assert(name=="SoftTargetInteract"); interact=value end
C_CVar.GetCVar, C_CVar.SetCVar = GetCVar, SetCVar
function ClearOverrideBindings(frame)
    assert(not TestCombat)
    driver, action = frame, nil
end
function SetOverrideBinding(frame,priority,key,value)
    assert(not TestCombat and frame==driver and priority and key=="SPACE")
    action=value
end
function SetOverrideBindingSpell(frame,priority,key,value)
    SetOverrideBinding(frame,priority,key,"SPELL "..value)
end
local pole, fishing = false, false
function GetInventoryItemID(_, slot) if slot == 16 then return pole and 100 or 200 end end
function GetItemInfoInstant(item) return item,nil,nil,nil,nil,2,item==100 and 20 or 7 end
C_Item.GetItemInfoInstant=GetItemInfoInstant
local map = 1439
C_Map = {GetBestMapForUnit=function() return map end}
function GetRealZoneText() return map==1439 and "Darkshore" or "Unknown coast" end
function GetProfessions() return nil,nil,nil,9 end
function GetProfessionInfo(index)
    assert(index==9)
    return "Fishing",136245,45,75,1,0,356,10
end
C_Texture.GetAtlasInfo=function(name)
    if name=="Profession-overview-card-generic-fishing" then return {file=777,leftTexCoord=.1,rightTexCoord=.5,topTexCoord=.2,bottomTexCoord=.9} end
end
function GetWeaponEnchantInfo() return true, 350000 end
function IsFishingLoot() return fishing end
function GetNumLootItems() return 1 end
function GetLootSlotInfo() return 123, 'Test fish', 2 end
BazFish.AddToSettings = function() end
BazFishJournal = {[9876]={[9001]={name="Old fish",icon=123,count=17}}}
TestFire("ADDON_LOADED", "BazFish")
assert(BazFish.life.items["Old fish"]==17 and BazFish.life.catches==0)
TestFire("PLAYER_LOGIN")
assert(BazFish:IsReady() and type(BazFishDB) == "table")
local function settings(name)
    return BazFish._optionsTables["BazFish-"..name].func().args
end
local general, controls, catches = settings("General"), settings("Fishing"), settings("Catches")
for _,entry in ipairs(BazFish.settingsSpec.entries) do
    local seen = 0
    for _,page in ipairs({general,controls,catches}) do
        if page[entry.key] then seen=seen+1 end
    end
    assert(seen==1, entry.key)
end
assert(general.enabled.get() and controls.spaceFishing.get() and catches.estimates.get())
assert(general.fontFace.values()[general.fontFace.get()])
local opened
function BazFish:OpenOptionsPanel(name) opened = name end
SlashCmdList.BAZFISH("")
assert(opened == "BazFish")
print("BazFish login, settings and /bazfish passed")

assert(not BazFish.panel and not action)
pole=true;TestFire("PLAYER_EQUIPMENT_CHANGED",16)
assert(action=="SPELL Fishing" and interact=="2")
channel="Fishing"
TestFire("UNIT_SPELLCAST_CHANNEL_START","target")
assert(action=="SPELL Fishing")
TestFire("UNIT_SPELLCAST_CHANNEL_START","player")
assert(action=="INTERACTTARGET" and interact=="3")
BazFish:Set("spaceFishing",false)
assert(not action and interact=="2")
BazFish:Set("spaceFishing",true)
assert(action=="INTERACTTARGET")
channel=nil
TestFire("UNIT_SPELLCAST_CHANNEL_STOP","player")
assert(action=="SPELL Fishing" and interact=="2")
channel="First Aid"
TestFire("UNIT_SPELLCAST_CHANNEL_START","player")
assert(not action)
channel=nil
TestFire("UNIT_SPELLCAST_CHANNEL_STOP","player")
assert(action=="SPELL Fishing")
local f=BazFish.panel
assert(f:IsShown() and f:GetWidth()==372 and f:GetHeight()==470 and not f.footer and f.castIcon and f.bazIcon)
assert(f.bg:GetTexture()==777 and f.skill:GetText():find("45 / 75") and f.skill:GetText():find("+10",1,true))
assert(#f.rows==6 and f.cells[1].icon:GetTexture()==133912 and not f.haul:IsShown())
general.opacity.set(nil,.61)
assert(f.bg:GetAlpha()==.61 and BazFishDB.opacity==.61)
general.artwork.set(nil,false)
assert(f.bg.color[1]==.07)
general.artwork.set(nil,true)
general.opacity.set(nil,.92)
local drags = 0
function f:StartMoving() drags=drags+1 end
general.locked.set(nil,true)
f:GetScript("OnDragStart")(f)
assert(drags==0)
general.locked.set(nil,false)
f:GetScript("OnDragStart")(f)
assert(drags==1)
f:GetScript("OnDragStop")(f)
general.center.func()
general.startTab.set(nil,"life")
assert(f.haul.lifetime and f.haul:IsShown())
local portrait = f.bazIcon.portraitButton
local click = portrait:GetScript("OnClick")
local originalY = select(5,f:GetPoint())
click(portrait,"LeftButton")
assert(general.compact.get() and f:GetHeight()==190 and not f.haul:IsShown())
assert(not f.cells[1]:IsVisible() and f.castIcon:IsVisible() and f.bazSideTabs.width==0)
for _,button in ipairs(f.bazSideTabs.order) do assert(not button:IsShown()) end
assert(select(5,f:GetPoint())==originalY+140)
opened=nil
click(portrait,"RightButton")
assert(opened=="BazFish" and general.compact.get())
click(portrait,"LeftButton")
assert(not general.compact.get() and f:GetHeight()==470 and f.haul:IsShown())
assert(f.bazSideTabs.selected=="life" and select(5,f:GetPoint())==originalY)
for _,button in ipairs(f.bazSideTabs.order) do assert(button:IsShown()) end
print("Compact portrait toggle, tab restoration, position and settings passed")
local tab = f.bazSideTabs.buttons.life
assert(general.tabSide.get()=="right" and tab:GetPoint()=="TOPLEFT")
general.tabSide.set(nil,"left")
assert(tab:GetPoint()=="TOPRIGHT" and f.bazSideTabs.selected=="life" and f.haul.lifetime)
assert(tab.Background:GetTexCoord()==1)
for _,button in ipairs(f.bazSideTabs.order) do
    local x,y=button:GetIconAnchorOffsetsForTabArt()
    assert(x==-3+4 and y==2)
end
TestCombat=true
general.tabSide.set(nil,"right")
assert(tab:GetPoint()=="TOPRIGHT")
TestCombat=false
TestFire("PLAYER_REGEN_ENABLED")
assert(tab:GetPoint()=="TOPLEFT" and tab.Background:GetTexCoord()==0)
assert(tab:GetIconAnchorOffsetsForTabArt()==3 and f.bazSideTabs.selected=="life")
general.startTab.set(nil,"guide")
general.startTab.set(nil,"remember")
assert(f.bazBagLayout and f.NineSlice.layoutName=="HeldBagLayout" and not f.bazIcon.rim and f.TitleText:GetText()=="BazFish", "BazLib title bar")
TestFire("LOOT_OPENED")
assert(BazFish.session.catches==0)
fishing=true
TestFire("LOOT_OPENED");TestFire("LOOT_OPENED")
assert(BazFish.session.catches==1 and BazFish.session.best==2)
TestFire("LOOT_CLOSED");TestFire("LOOT_OPENED")
assert(BazFish.session.catches==2 and BazFish.session.best==4)
assert(f.top:GetText()=="Test fish" and f.topAmount:GetText()=="×4")
assert(f.lastIcon:GetTexture()==123 and f.topIcon:GetTexture()==123)
TestAdvance(62)
assert(tonumber(f.rate:GetText())>=116 and tonumber(f.rate:GetText())<=120)
assert(f.cells[1].row.count==4 and #f.rows==7 and f.more:IsShown())
f.more:GetScript("OnClick")()
assert(f.page==2 and f.cells[1]:IsShown() and not f.cells[2]:IsShown())
local tabs=f.bazSideTabs.buttons
tabs.haul:selectTab("LeftButton",true)
assert(f.haul:IsShown() and not f.cells[1]:IsVisible())
assert(f.haul.list[1].amount:GetText():find("100%",1,true))
function GetLootSlotLink() return "item:6358:0" end
function GetLootSlotInfo() return 134302,"Oily Blackmouth",6 end
TestFire("LOOT_CLOSED");TestFire("LOOT_OPENED")
assert(#f.rows==7 and f.rows[1].count==6 and f.haul.total==10)
catches.percentages.set(nil,false)
assert(f.haul.list[1].amount:GetText()=="×6")
catches.percentages.set(nil,true)
catches.estimates.set(nil,false)
assert(#f.rows==2 and not f.more:IsShown())
catches.estimates.set(nil,true)
catches.rateUnit.set(nil,"items")
tabs.guide:selectTab("LeftButton",true)
assert(f.rateTitle:GetText()=="Items / hour" and tonumber(f.rate:GetText())>500)
catches.rateUnit.set(nil,"catches")
assert(f.haul.list[1].title:GetText()=="Oily Blackmouth" and f.haul.list[1].amount:GetText():find("60%",1,true))
tabs.guide:selectTab("LeftButton",true)
map=9999
BazFish:Refresh()
assert(#f.rows==0 and f.empty:IsVisible())
map=1439
BazFish:Refresh()
assert(f.rows[1].count==6)
pole=false;TestFire("PLAYER_EQUIPMENT_CHANGED",16)
assert(not f:IsShown())
assert(not action)
local elapsed=BazFish:Elapsed()
TestAdvance(3)
assert(BazFish:Elapsed()==elapsed)
pole=true;TestFire("PLAYER_EQUIPMENT_CHANGED",16)
assert(f:IsShown() and BazFish:Elapsed()==elapsed)
SlashCmdList.BAZFISH("reset")
assert(BazFish.session.catches==0 and f.haul.total==0 and f.rows[1].count==6)
map=9999
function GetLootSlotLink(slot) return "item:"..(6000+slot) end
function GetNumLootItems() return 6 end
function GetLootSlotInfo(slot) return 123,"Item "..slot,slot end
TestFire("LOOT_CLOSED");TestFire("LOOT_OPENED")
catches.haulOrder.set(nil,"name")
catches.guideOrder.set(nil,"name")
assert(f.haul.names[1]=="Item 1" and f.rows[1].name=="Item 1")
catches.haulOrder.set(nil,"count")
catches.guideOrder.set(nil,"count")
assert(f.haul.names[1]=="Item 6" and f.rows[1].name=="Item 6")
assert(f.haul.total==21 and f.haul.more:IsShown() and BazFish.session.catches==1)
f.haul.more:GetScript("OnClick")()
assert(f.haul.list[1].title:GetText()=="Item 1" and not f.haul.list[2]:IsShown())
BazFish:Restart()
print("Fishing art, skill, guide paging, zone history and session breakdown passed")
local prior = BazFish.life.total
assert(prior==48)
local start
function UnitChannelInfo()
    if channel then return channel,nil,nil,start,start+20000 end
end
local function castLine()
    start,channel = GetTime()*1000,"Fishing"
    TestFire("UNIT_SPELLCAST_CHANNEL_START","player")
    TestFire("UNIT_SPELLCAST_CHANNEL_UPDATE","player")
end
local function endLine()
    channel=nil
    TestFire("UNIT_SPELLCAST_CHANNEL_STOP","player")
end
BazFish:Set("spaceFishing",false)
TestFire("LOOT_CLOSED")
castLine()
assert(f.skillTitle:GetText()=="Line in water" and f.skill:GetText()=="20.0 s")
controls.castTimer.set(nil,false)
assert(controls.tenths.disabled() and f.skillTitle:GetText()=="Fishing skill")
controls.castTimer.set(nil,true)
controls.tenths.set(nil,false)
assert(f.skill:GetText()=="20 s")
controls.castDirection.set(nil,"fill")
assert(not f.progress.earned:IsShown())
controls.castDirection.set(nil,"drain")
controls.tenths.set(nil,true)
TestAdvance(.6)
assert(f.skill:GetText()~="20.0 s")
endLine()
assert(f.skillTitle:GetText()=="Fishing skill")
TestAdvance(.4)
TestFire("LOOT_OPENED")
TestFire("LOOT_CLOSED")
TestAdvance(2)
assert(BazFish.session.casts==1 and BazFish.session.catches==1 and BazFish.session.misses==0)
castLine()
endLine()
TestAdvance(2)
tabs.haul:selectTab("LeftButton",true)
assert(f.rate:GetText()=="50%" and BazFish.session.misses==1)
castLine()
TestFire("LOOT_OPENED")
TestFire("LOOT_CLOSED")
endLine()
TestAdvance(2)
assert(BazFish.session.casts==3 and BazFish.session.misses==1)
tabs.life:selectTab("LeftButton",true)
assert(f.haul.total==prior+42 and f.haul.session==BazFishLifetime)
BazFish:Restart()
assert(f.haul.total==prior+42 and BazFish.session.casts==0)
tabs.guide:selectTab("LeftButton",true)
-- Instant pickup can clear the slots before OPENED or omit it entirely.
local originalSlots, originalFlag = GetNumLootItems, IsFishingLoot
local slots=1
function GetNumLootItems() return slots end
castLine()
general.compact.set(nil,true)
assert(f.skillTitle:GetText()=="Line in water" and f.castIcon:IsVisible())
TestAdvance(10)
assert(f.time:GetText()~="0:00")
endLine()
TestFire("LOOT_READY",true,false)
assert(f.count:GetText()=="1" and tonumber(f.rate:GetText())>=350)
general.compact.set(nil,false)
assert(f.cells[1]:IsVisible() and f.last:GetText()=="Item 1")
TestFire("LOOT_READY",true,false)
TestFire("LOOT_OPENED",true,false)
assert(BazFish.session.catches==1 and BazFish.session.total==1)
castLine()
slots=0
TestFire("LOOT_READY",true,false)
assert(BazFish.session.catches==1)
slots=1
TestFire("LOOT_OPENED",true,false)
endLine()
TestFire("LOOT_CLOSED")
assert(BazFish.session.catches==2)
IsFishingLoot=nil
TestFire("LOOT_READY",true,false)
assert(BazFish.session.catches==2)
castLine()
endLine()
TestFire("LOOT_READY",true,true)
assert(BazFish.session.catches==2)
TestFire("LOOT_READY",true,false)
TestFire("LOOT_CLOSED")
TestAdvance(2)
assert(BazFish.session.catches==3 and BazFish.session.misses==0)
LOOT_ITEM_SELF, LOOT_ITEM_SELF_MULTIPLE="You receive loot: %s.", "You receive loot: %sx%d."
local fishLink="|cffffffff|Hitem:6358:0|h[Oily Blackmouth]|h|r"
castLine()
endLine()
slots=0
TestFire("LOOT_READY",true,false)
TestFire("LOOT_CLOSED")
TestFire("CHAT_MSG_LOOT","Someone receives loot: "..fishLink..".")
assert(BazFish.session.catches==3)
TestFire("CHAT_MSG_LOOT",LOOT_ITEM_SELF_MULTIPLE:format(fishLink,3))
TestFire("CHAT_MSG_LOOT",LOOT_ITEM_SELF_MULTIPLE:format(fishLink,3))
assert(BazFish.session.catches==4 and BazFish.session.items["Oily Blackmouth"]==3)
GetNumLootItems, IsFishingLoot=originalSlots,originalFlag
BazFish:Restart()
print("Instant pickup, duplicate events, delayed slots and early hourly rate passed")
local lureStart=GetTime()
function GetWeaponEnchantInfo()
    local ms=2200-(GetTime()-lureStart)*1000
    return ms>0,ms
end
BazFish:Refresh()
assert(f.lure:GetText()=="Lure!  0:03")
controls.lureAlerts.set(nil,false)
assert(controls.warnSeconds.disabled() and f.lure:GetText()=="Lure  0:03")
controls.lureAlerts.set(nil,true)
print("BazLib pages, panel preferences, catch sorting, rate, timer and alert settings passed")
TestAdvance(2.3)
BazFish:Refresh()
assert(f.lure:GetText()=="Lure expired")
TestAdvance(14)
assert(f.lure:GetText()=="No lure")
SlashCmdList.BAZFISH("trace")
SlashCmdList.BAZFISH("trace")
BazFish:Set("spaceFishing",true)
print("Cast timer, miss delay, loot ordering, lifetime stats and lure alerts passed")
BazFish:Set("enabled",false)
assert(not f:IsShown())
print("Pole gating, loot filtering, duplicate handling, pace, pause and reset passed")

local cast
for _,button in ipairs(TestFrames) do
    if button.attrs and button.attrs.type1=="spell" then cast=button end
end
assert(cast and cast.attrs.spell1=="Fishing" and cast.template:find("SecureActionButtonTemplate"))
assert(not cast:GetScript("OnClick"))
local edge, anchor, side, dx, dy = cast:GetPoint()
local textEdge, parent, origin, x, y = f.lure:GetPoint()
assert(edge=="RIGHT" and anchor==f.content and side=="TOPRIGHT" and dx==-6)
assert(textEdge==edge and parent==anchor and origin==side and y==dy)
assert(dx-cast:GetWidth()-x==8)
assert(cast.face.rim and cast.face.portrait:GetTexture()==136245)
assert(cast:GetWidth()==32 and -dy-cast:GetHeight()/2==6)
cast:GetScript("OnEnter")(cast)
cast:GetScript("OnLeave")(cast)
TestCombat=true
BazFish:Set("enabled",true)
assert(not f:IsShown())
TestCombat=false
TestFire("PLAYER_REGEN_ENABLED")
assert(f:IsShown() and f.visibility=="[combat] hide; show")
assert(action=="SPELL Fishing" and driver.combat)
TestCombat=true
assert(loadstring("return function(self,newstate) "..driver.attrs["_onstate-combat"].." end"))()({ClearBindings=function() action=nil end},"yes")
TestFire("PLAYER_REGEN_DISABLED")
assert(not action)
pole=false
TestFire("PLAYER_EQUIPMENT_CHANGED",16)
TestCombat=false
TestFire("PLAYER_REGEN_ENABLED")
assert(not f:IsShown() and not f.visibility)
print("Secure button configuration and deferred combat updates passed")

-- Macro preview never borrows Space. Simulate a pole replacing both hands.
local hands = {[16]=200,[17]=201}
function GetInventoryItemID(_,slot) return hands[slot] end
function GetInventoryItemTexture(_,slot) return hands[slot] end
local bag = TestBags[0]
local function slotItem(id)
    if id then return {itemID=id,hyperlink="item:"..id} end
end
function ClearCursor() TestCursor=nil end
function EquipCursorItem(slot)
    local index = TestCursor[2]
    local id = bag[index].itemID
    if id==100 and hands[17] then
        bag[3],hands[17]=slotItem(hands[17]),nil
        TestFire("PLAYER_EQUIPMENT_CHANGED",17)
    end
    bag[index],hands[slot]=slotItem(hands[slot]),id
    ClearCursor()
    TestFire("PLAYER_EQUIPMENT_CHANGED",slot)
end
local function swap() f.swapIcon:GetScript("OnClick")(f.swapIcon,"LeftButton") end
SlashCmdList.BAZFISH("open")
assert(f:IsShown() and f.swapIcon:IsVisible() and not f.castIcon:IsVisible() and not action)
local function closePanel() f.bazClose:GetScript("OnClick")(f.bazClose) end
assert(f.bazClose:IsVisible())
closePanel()
assert(not f:IsShown() and not BazFish.preview and not action)
SlashCmdList.BAZFISH("open")
swap()
assert(not BazFishGear and hands[16]==200)
bag[1]=slotItem(100)
TestCombat=true
swap()
TestCombat=false
assert(hands[16]==200)
swap()
assert(hands[16]==100 and not hands[17] and BazFishGear.off.id==201)
assert(action=="SPELL Fishing" and f.castIcon:IsVisible() and f.swapIcon.face.portrait:GetTexture()==200)
general.compact.set(nil,true)
closePanel()
assert(not f:IsShown() and not action and hands[16]==100 and BazFishGear.off.id==201)
TestFire("PLAYER_EQUIPMENT_CHANGED",17)
assert(not f:IsShown() and not action)
SlashCmdList.BAZFISH("open")
assert(f:IsShown() and action=="SPELL Fishing" and f.swapIcon:IsVisible())
general.compact.set(nil,false)
bag[3].isLocked=true
swap()
assert(hands[16]==100 and BazFishGear)
bag[3].isLocked=false
swap()
assert(hands[16]==200 and hands[17]==201 and not action and not BazFishGear and not f:IsShown())
hands[17]=nil
SlashCmdList.BAZFISH("open")
swap()
assert(hands[16]==100 and not BazFishGear.off)
swap()
assert(hands[16]==200 and not hands[17] and not f:IsShown())
SlashCmdList.BAZFISH("open")
SlashCmdList.BAZFISH("open")
assert(not f:IsShown())
print("Macro preview, pole, weapon and off-hand swaps passed")

assert(not controls.autoEquipPole.get())
controls.autoEquipPole.set(nil,true)
hands[17]=201
TestCombat=true
SlashCmdList.BAZFISH("open")
TestCombat=false
TestFire("PLAYER_REGEN_ENABLED")
assert(hands[16]==200 and not f:IsShown())
bag[1].isLocked=true
SlashCmdList.BAZFISH("open")
assert(f:IsShown() and not BazFishGear and hands[16]==200 and not action)
bag[1].isLocked=false
BazFish:SyncPanel()
SlashCmdList.BAZFISH("open")
assert(not f:IsShown() and hands[16]==200)
SlashCmdList.BAZFISH("open")
assert(hands[16]==100 and BazFishGear.main.id==200 and BazFishGear.off.id==201)
assert(f:IsShown() and not BazFish.preview and action=="SPELL Fishing")
closePanel()
SlashCmdList.BAZFISH("open")
assert(hands[16]==100 and f.swapIcon:IsVisible() and BazFishGear.off.id==201)
swap()
assert(hands[16]==200 and hands[17]==201 and not BazFishGear and not f:IsShown())
print("Opt-in pole equip, combat, missing pole, reopening and restoration passed")

assert(not controls.restoreOnClose.get())
controls.restoreOnClose.set(nil,true)
SlashCmdList.BAZFISH("open")
f:Hide()
assert(hands[16]==100 and BazFishGear.off.id==201)
f:Show()
general.compact.set(nil,true)
closePanel()
assert(hands[16]==200 and hands[17]==201 and not BazFishGear and not action and not f:IsShown())
controls.autoEquipPole.set(nil,false)
general.compact.set(nil,false)
SlashCmdList.BAZFISH("open")
closePanel()
assert(hands[16]==200 and not BazFishGear)
SlashCmdList.BAZFISH("open")
swap()
bag[3].isLocked=true
closePanel()
assert(hands[16]==100 and BazFishGear.off.id==201 and not action and not f:IsShown())
bag[3].isLocked=false
SlashCmdList.BAZFISH("open")
closePanel()
assert(hands[16]==200 and hands[17]==201 and not BazFishGear and not f:IsShown())
print("Independent close restoration, temporary hides, preview and locked off-hand retry passed")

controls.autoEquipPole.set(nil,true)
SlashCmdList.BAZFISH("open")
assert(f:IsShown() and hands[16]==100 and action=="SPELL Fishing")
SlashCmdList.BAZFISH("open")
assert(not f:IsShown() and hands[16]==200 and hands[17]==201 and not action)
controls.restoreOnClose.set(nil,false)
SlashCmdList.BAZFISH("toggle")
assert(f:IsShown() and hands[16]==100)
SlashCmdList.BAZFISH("toggle")
assert(not f:IsShown() and hands[16]==100 and not action and BazFishGear)
SlashCmdList.BAZFISH("open")
assert(f:IsShown() and action=="SPELL Fishing")
swap()
assert(hands[16]==200 and hands[17]==201 and not f:IsShown())
print("Macro toggles with and without automatic restoration passed")

hands[16]=100
TestFire("PLAYER_EQUIPMENT_CHANGED",16)
closePanel()
assert(not f:IsShown() and not action)
hands[16]=200
TestFire("PLAYER_EQUIPMENT_CHANGED",16)
hands[16]=100
TestFire("PLAYER_EQUIPMENT_CHANGED",16)
assert(f:IsShown() and action=="SPELL Fishing")
print("BazLib close, preview dismissal, Space release and reopening passed")
