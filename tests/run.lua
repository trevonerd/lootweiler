-- Lua 5.1. No game installation or third party Lua library required.
local tests=0
local function eq(got,expected,what)
    assert(got==expected,what.." expected "..tostring(expected)..", got "..tostring(got))
    tests=tests+1
end
local class,active,skill="DRUID",1,574
function UnitClass() return "Druid",class end
function UnitLevel() return 40 end
function GetLocale() return TEST_LOCALE or "enUS" end
function IsShiftKeyDown() return true end
function InCombatLockdown() return false end
function issecretvalue(v) return v=="restricted" end
local lock=false
function CanDualWield() return true end
C_SpecializationInfo={GetActiveSpecGroup=function() return active end,GetCombatConfigIDForSpecGroup=function(g) return g+100 end}
C_Traits={
    GetConfigInfo=function(id) return {treeIDs={1089}} end,
    GetGroupDisplayInfoByTreeID=function() return {{skillLineID=skill,groupID=4},{skillLineID=134,groupID=5},{skillLineID=573,groupID=6}} end,
    GetGroupCurrencyInfo=function() return {{traitNodeGroupID=5,currencyInfos={{spent=1}}},{traitNodeGroupID=4,currencyInfos={{spent=17}}},{traitNodeGroupID=6,currencyInfos={{spent=0}}}} end
}
local link=function(id) return "item:"..id end
local defs={
 [1]={"Boots","FEET",12,6,170},[2]={"Old boots","FEET",6,6,100},
 [3]={"Ring","FINGER",4,12,100},[4]={"Ash","FINGER",4,4,50},
 [5]={"Ruby","FINGER",10,10,55},[6]={"Cloth","",0,0,85,7,0},
 [7]={"Axe","2HWEAPON",2,4,240,2,1},[8]={"Mystery","TRINKET",7,8,90},
 [9]={"Cape","CLOAK",1,1,77},[10]={"High","HEAD",40,40,120},
 [11]={"Set","WAIST",15,15,0},[12]={"Weak","FEET",1,3,200},
 [13]={"Unavailable","HEAD",5,6,60}
}
local function info(k) return defs[tonumber(k:match("item:(%d+)"))] end
C_Item={
    GetItemInfo=function(k)
        local d=info(k)
        if not d then return end
        return d[1],k,3,38,d[1]=="High" and 60 or 12,"","",1,"INVTYPE_"..d[2],0,d[5],d[6] or 4,d[7] or 1,1,0,d[1]=="Set" and 800 or nil
    end,
    GetItemStats=function(k) local d=info(k) return {ITEM_MOD_AGILITY_SHORT=d[3],ITEM_MOD_STAMINA_SHORT=d[4]} end,
    GetItemSpell=function(k) if k=="item:8" then return "Ward",11 end end,
    GetItemUniqueness=function() end,RequestLoadItemDataByID=function() end
}
C_TooltipInfo={GetHyperlink=function(k)
    return {lines={{leftText="item"},{leftText="stat",leftColor=k=="item:13" and {r=1,g=0,b=0} or nil}}}
end}
local equipped={[8]=2,[11]=4,[12]=5}
function GetInventoryItemID(_,s) return equipped[s] end
function GetInventoryItemLink(_,s) if equipped[s] then return link(equipped[s]) end end
local ns={}
local function load(name) assert(loadfile("Lootweiler/"..name..".lua"))("Lootweiler",ns) end
local initialStats=C_Item.GetItemStats
local suppliedStats=initialStats
C_Item.GetItemStats=function(k) return suppliedStats(k) end
load("Profiles") load("Compare") load("Items")
LootweilerDB={}
ns.resolve()
eq(ns.spec.name,"Balance","active tree")
skill=134 ns.resolve() eq(ns.spec,nil,"ambiguous feral")
LootweilerDB[1]="Feral Cat" ns.resolve()
eq(ns.spec.name,"Feral Cat","manual")
active=2 ns.resolve() eq(ns.spec,nil,"other group")
active=1 ns.resolve()
local total=0
for c,list in pairs(ns.classes) do
    for _,p in ipairs(list) do
        local d={{skillLineID=p.id,groupID=1},{skillLineID=0,groupID=2},{skillLineID=0,groupID=3}}
        local s=ns.detect(list,d,{10,2,0})
        if p.id==134 then eq(s,nil,c) else eq(s,p,c) end
        eq(ns.detect(list,d,{4,4,2}),nil,"tie")
        eq(ns.detect(list,d,{0,0,0}),nil,"no points")
        eq(ns.detect(list,d,{20,19,0}),nil,"mixed")
        eq(ns.detect(list,d,{6,2}),nil,"missing")
        total=total+1
    end
end
eq(total,28,"profile count")
local function eval(id) return (ns.evaluate(link(id))) end
eq(eval(1).delta,120,"boots")
eq(eval(3).delta,24,"ring")
eq(eval(3).slot,11,"weaker ring")
eq(eval(6).state,"skip","trade goods")
eq(eval(7).state,"skip","class")
local oldStats=initialStats
local oldTooltip=C_TooltipInfo.GetHyperlink
local function readFixture(id,stats,lines)
    suppliedStats=function(k) if k==link(id) then return stats end return oldStats(k) end
    C_TooltipInfo.GetHyperlink=function(k)
        if k~=link(id) then return oldTooltip(k) end
        return {lines=lines}
    end
    ns.flush()
    return eval(id)
end
local function lines(...)
    local t={{leftText="Boots"}}
    for _,s in ipairs({...}) do t[#t+1]={leftText=s} end
    return t
end
local r=readFixture(1,nil,lines("+12 Agility","+6 Stamina"))
eq(r.delta,120,"missing stat table, English tooltip")
eq(readFixture(1,{},lines("+12 Agilità","+6 Tempra")).delta,120,"Italian stat lines")
eq(readFixture(1,{ITEM_MOD_AGILITY_SHORT=12},lines("+12 Agility","+6 Stamina")).delta,120,"merge absent stats without double counting")
eq(readFixture(2,{},lines("+6 Agility","+6 Stamina")).state,"same","unchanged item")
eq(eval(1).delta,120,"tooltip fallback for equipped gear")
eq(readFixture(1,nil,lines("Use: Gain +120 Agility for 12 sec.")).delta,nil,"no temporary stats")
eq(readFixture(1,nil,lines("Equip: +12 Agility","+6 Stamina")).delta,120,"passive tooltip")
eq(readFixture(1,nil,lines("+12 Agility","+6 Stamina","(2) Set: +50 Agility")).delta,120,"no set bonus counted")
eq(readFixture(1,{},lines("+12 Agility","+6 Stamina","Equip: Chance on hit: Gain +200 Agility")).delta,120,"effect does not veto stats")
eq(readFixture(2,{ITEM_MOD_AGILITY_SHORT=6,ITEM_MOD_STAMINA_SHORT=6},lines("Use: Gain 500 Strength")).state,"same","effect on worn gear")
eq(eval(1).delta,120,"worn effect does not prevent comparison")
suppliedStats=oldStats
C_TooltipInfo.GetHyperlink=oldTooltip
ns.flush()
eq(eval(8).delta,164,"stat-bearing proc")
eq(eval(9).delta,23,"empty slot")
eq(eval(10).state,"skip","level")
eq(eval(11).delta,345,"set effect")
eq(eval(13).state,"skip","red tooltip")
eq(eval(666).reason,"loading","cold cache")
eq(ns.read("restricted"),nil,"secret")
eq(ns.number(-33),"-3.3","negative decimal")
eq(ns.number(120),"+12","integer")
local a,b=eval(1),eval(3)
ns.rank({a,b}) eq(a.best,true,"best") eq(b.best,false,"runner up")
ns.rank({a,b,eval(666)}) eq(a.best,false,"pending")
a.delta=b.delta ns.rank({a,b}) eq(a.best,true,"tie 1") eq(b.best,true,"tie 2")
a,b=eval(6),eval(12)
a.price,b.price=85*3,200 ns.rank({a,b}) eq(a.vendor,true,"stack") eq(b.vendor,false,"second")
b.price=nil ns.rank({a,b}) eq(a.vendor,false,"missing price")
b.price=200 ns.rank({a,b,eval(666)}) eq(a.vendor,false,"pending blocks coin")
local cat=ns.spec
ns.spec=ns.list[3] ns.flush() eq(eval(1).delta,84,"bear boots") eq(eval(3).delta,176,"bear ring")
ns.spec=cat ns.flush()
local function piece(loc,n,id) return {gear=true,loc=loc,id=id,stats={AGI=n}} end
local gear={[16]=piece("WEAPON",10,90),[17]=piece("SHIELD",5,91)}
local function compare(x) return ns.compare(x,function(s) return gear[s] end,cat,true) end
eq(compare(piece("2HWEAPON",14,92)).delta,-20,"both hands")
eq(compare(piece("WEAPON",6,92)).slot,17,"dual wield")
gear[16]=piece("2HWEAPON",14,92) gear[17]=false
eq(compare(piece("SHIELD",10,98)).reason,"pair","missing main")
eq(compare(piece("WEAPON",4,93)).delta,-200,"no invented off hand")
gear[11],gear[12]=piece("FINGER",1,99),piece("FINGER",9,100)
local unique=piece("FINGER",5,100) unique.unique=true
eq(compare(unique).delta,-80,"unique item")
gear[12]=nil eq(compare(unique).reason,"loading","unloaded second")
local norm=ns.normalize({RESISTANCE0_NAME=75,ITEM_MOD_ATTACK_POWER_SHORT=10,ITEM_MOD_CRIT_MELEE_RATING_SHORT=6,ITEM_MOD_CRIT_RATING_SHORT=6,ITEM_MOD_DAMAGE_PER_SECOND_SHORT=8},false,cat)
eq(norm.ARMOR,75,"armor") eq(norm.CRIT,6,"crit") eq(norm.AP,10,"AP") eq(norm.DPS,8,"DPS")
-- Minimal simulated frames exercise native button lifecycles and profile interaction.
local noop=function() end
local events,callbacks,widgets,timers,logs={},{},{},{},{}
local frame={}
function frame:CreateTexture()
    local t=setmetatable({scripts={},shown=true},{__index=frame})
    self.parts=self.parts or {}
    table.insert(self.parts,t)
    self.texture=t
    return t
end
frame.CreateFontString=frame.CreateTexture
function frame:SetColorTexture(...) self.color={...} end
function frame:SetPoint(point,anchor,side,x,y) self.anchor=point end
function frame:SetTexture(t) self.tex=t end
function frame:SetText(t) self.text=t end
function frame:GetFrameLevel() return 1 end
function frame:GetHeight() return 140 end
frame.GetWidth=frame.GetHeight
function frame:GetID() return self.index end
function frame:GetBagID() return 0 end
function frame:SetScript(k,v) self.scripts[k]=v end
function frame:IsShown() return self.shown end
frame.IsVisible=frame.IsShown
function frame:Show() self.shown=true end
function frame:Hide() self.shown=false end
function frame:SetShown(v) self.shown=v end
function frame:IsProtected() return lock end
function frame:RegisterEvent(k) events[k]=self end
function frame:AddLine(v) logs[#logs+1]=v end
function frame:AddDoubleLine(k,v) self.tip=k..v end
function frame:GetOwner() return self.owner end
function frame:EnumerateValidItems() return ipairs(self.buttons) end
for k in string.gmatch("SetSize SetAllPoints SetShadowOffset SetShadowColor SetTextColor SetFrameStrata SetFrameLevel RegisterForDrag SetHighlightTexture ClearAllPoints EnableMouse SetWidth SetBackdrop SetBackdropColor SetBackdropBorderColor SetNormalFontObject SetHighlightFontObject SetOwner","%S+") do frame[k]=noop end
function CreateFrame(kind,n,parent,template)
    local self=setmetatable({scripts={},shown=true,parent=parent},{__index=frame})
    widgets[#widgets+1]=self
    if n then _G[n]=self end
    if template=="BasicFrameTemplateWithInset" then self.TitleText=self:CreateFontString() end
    return self
end
local function fire(e) events[e].scripts.OnEvent(events[e],e) end
C_Timer={After=function(_,cb) timers[#timers+1]=cb end}
local function tick()
    local rounds=0
    while #timers>0 do
        assert(rounds<15,"unbounded retry")
        rounds=rounds+1
        table.remove(timers,1)()
    end
end
Enum={TooltipDataType={Item=0}}
TooltipDataProcessor={AddTooltipPostCall=function(_,cb) callbacks.post=cb end}
Minimap=CreateFrame()
GameTooltip=CreateFrame()
SlashCmdList={} UISpecialFrames={}
function hooksecurefunc(k,cb) callbacks[k]=cb end
function QuestInfo_ShowRewards() end
local rewards=CreateFrame()
local function btn(i)
    local b=CreateFrame()
    b.index=i b.type="choice" b.objectType="item"
    return b
end
local q1,q2,q3=btn(1),btn(2),btn(3)
q3.type="reward"
rewards.RewardButtons={q1,q2,q3}
QuestInfoFrame={rewardsFrame=rewards}
local loot={1,3,7}
function GetQuestItemLink(_,i) return link(loot[i]) end
function GetQuestItemInfo(_,i) return "Test",0,loot[i]==6 and 3 or 1 end
local bagBtn=btn(1)
ContainerFrame1=CreateFrame()
ContainerFrame1.buttons={bagBtn}
C_Container={GetContainerItemLink=function() return link(loot[1]) end}
GroupLootFrame1=CreateFrame()
GroupLootFrame1.IconFrame=CreateFrame()
GroupLootFrame1.rollID=1
function GetLootRollItemLink(id) return link(id) end
local output=print
print=function(s) logs[#logs+1]=s end
load("Interface") fire("PLAYER_LOGIN") tick()
eq(#logs,0,"no error logs")
eq(q1.parts[2].text,"+12","quest value")
eq(q2.parts[2].text,"+2.4","runner up")
eq(q3.texture,nil,"ignore fixed rewards")
eq(bagBtn.texture.text,"+12","bag upgrade points")
eq(GroupLootFrame1.IconFrame.texture.text,"+12","active roll")
callbacks.post(GameTooltip,{hyperlink=link(1)})
eq(GameTooltip.tip:find("Feral Cat",1,true)~=nil,true,"tooltip profile")
eq(GameTooltip.tip:find("+12 pt",1,true)~=nil,true,"tooltip delta")
SlashCmdList.LOOTWEILER()
eq(LootweilerProfileFrame.shown,true,"open via slash")
local function choose(title)
    for _,w in ipairs(widgets) do
        if w.text==title and w.scripts.OnClick then w.scripts.OnClick() tick() return end
    end
    error("missing choice "..title)
end
choose("Feral Bear")
eq(LootweilerDB[1],"Feral Bear","saved role")
eq(q2.parts[2].text,"+17.6","updated quest")
eq(q1.parts[2].text,"+8.4","updated boots")
skill=574
fire("TRAIT_CONFIG_UPDATED") tick()
eq(ns.spec.name,"Feral Bear","farming override survives respec")
choose("Auto")
eq(LootweilerDB[1],nil,"reset override")
eq(ns.spec.name,"Balance","back to auto")
choose("Feral Cat")
loot={6,12,1}
callbacks.QuestInfo_ShowRewards() tick()
local sell=ns.it and "VENDI" or "SELL"
local bestSale=ns.it and "Miglior prezzo di vendita" or "Highest vendor price"
eq(q1.parts[2].shown,false,"hide stale points")
eq(q1.parts[4] and q1.parts[4].text,sell,"quest badge says sell")
eq(q1.parts[4].shown,true,"sale label visible")
eq(q1.parts[3].shown,true,"sale ribbon visible")
eq(q1.parts[4].anchor,"TOP","label avoids stack count")
eq(q1.parts[1].anchor,"BOTTOMLEFT","bag avoids stack count")
GameTooltip.owner=q1
callbacks.post(GameTooltip,{hyperlink=link(6)})
eq(logs[#logs]:find(bestSale,1,true)~=nil,true,"vendor tooltip")
eq(logs[#logs]:find("2s 55c",1,true)~=nil,true,"stack total fallback")
eq(logs[#logs]:find(sell,1,true)~=nil,true,"sale action in tooltip")
local function money(n) return "price="..n end
GetMoneyString=money
callbacks.post(GameTooltip,{hyperlink="|cffaaff00|Hitem:6|h[Cloth]|h|r"})
eq(logs[#logs]:find("price=255",1,true)~=nil,true,"stack total with link formatting")
GetMoneyString=nil
local before=#logs
callbacks.post(GameTooltip,{hyperlink="item:6:123"})
eq(#logs,before,"different item variant has no sale tip")
GroupLootFrame1.rollID=12
fire("START_LOOT_ROLL") tick()
eq(GroupLootFrame1.IconFrame.texture.shown,false,"reused roll")
loot={9999,3,1}
fire("QUEST_COMPLETE") tick()
defs[9999]=defs[1]
fire("ITEM_DATA_LOAD_RESULT") tick()
eq(q1.parts[4].shown,false,"clear stale sell")
eq(q1.parts[3].shown,false,"clear stale ribbon")
eq(q1.parts[1].anchor,"TOPLEFT","restore arrow position")
eq(q1.parts[2].text,"+12","async completion")
eq(q1.parts[2].shown,true,"recovered icon")
local function markOf(button)
    local icon=button.parts and button.parts[1]
    if icon and icon.shown then return icon.tex:match("([^\\]+)$") end
end
local function hover(id,owner)
    GameTooltip.owner=owner
    GameTooltip.tip=nil
    local prev=#logs
    callbacks.post(GameTooltip,{hyperlink=link(id)})
    return GameTooltip.tip,#logs-prev
end
local function refresh(id,other)
    loot={id,other or 1,1}
    GroupLootFrame1.rollID=id
    fire("BAG_UPDATE_DELAYED") tick()
end
refresh(12)
eq(markOf(q1),"Poop","worse reward")
eq(markOf(q2),"Best","best beats poop")
eq(markOf(bagBtn),"Poop","bag downgrade")
eq(markOf(GroupLootFrame1.IconFrame),"Poop","roll downgrade")
eq(bagBtn.texture.shown,false,"clear stale upgrade number")
local bad=hover(12,bagBtn)
eq(bad:find("Poop:",1,true)~=nil,true,"poop texture in tooltip")
eq(bad:find("-10.9 pt",1,true)~=nil,true,"signed downgrade")
eq(bad:find("*",1,true),nil,"no asterisk")
eq(bad:find("Manual",1,true),nil,"no label")
local function silent(id,why)
    refresh(id,3)
    eq(markOf(q1),nil,"silent quest "..why)
    eq(markOf(bagBtn),nil,"silent bag "..why)
    eq(markOf(GroupLootFrame1.IconFrame),nil,"silent roll "..why)
    local tip,count=hover(id,bagBtn)
    eq(tip,nil,"silent tooltip "..why)
    eq(count,0,"no reminder "..why)
end
silent(2,"tie")
silent(7,"wrong class")
silent(10,"required level")
silent(13,"red requirement")
silent(6,"non-equipment")
silent(7777,"unloaded")
C_Item.IsEquippableItem=function(k) return k~="item:1" end
ns.flush()
silent(1,"not equippable")
C_Item.IsEquippableItem=nil
ns.flush()
refresh(1,3)
eq(markOf(q1),"Best","quest winner after skip")
eq(markOf(q2),"Upgrade","quest runner up")
eq(markOf(bagBtn),"Upgrade","bag shows arrow")
eq(markOf(GroupLootFrame1.IconFrame),"Upgrade","roll shows arrow")
eq(hover(1,q1):find("Best:",1,true)~=nil,true,"quest winner tooltip")
eq(hover(1,bagBtn):find("Upgrade:",1,true)~=nil,true,"normal tooltip")
refresh(12,2)
eq(markOf(q1),"Vendor","vendor takes priority over poop")
eq(q1.parts[4].text,sell,"sell badge on single item")
eq(q1.parts[4].shown,true,"restore single sell label")
eq(q1.parts[2].shown,false,"no points behind sale badge")
eq(q2.parts[4].shown,false,"cheaper item stays clear")
local _,saleCount=hover(12,q1)
eq(saleCount,1,"sale replaces downgrade tooltip")
eq(logs[#logs]:find("2s",1,true)~=nil,true,"single item payout")
eq(hover(12,bagBtn):find("Poop:",1,true)~=nil,true,"bag does not inherit sale")
refresh(2,2)
eq(q1.parts[4].shown,true,"vendor tie first")
eq(q2.parts[4].shown,true,"vendor tie second")
refresh(12,2)
eq(markOf(bagBtn),"Poop","vendor limited to quest")
refresh(8,3)
eq(markOf(q1),"Best","usable proc item still ranked")
eq(markOf(bagBtn),"Upgrade","on-use item has readable stats")
refresh(11,3)
eq(markOf(q1),"Best","set still ranked")
suppliedStats=function(k) if k~="item:1" then return initialStats(k) end end
ns.flush()
silent(1,"missing stats")
eq(markOf(q2),"Upgrade","other upgrade kept with pending data")
suppliedStats=initialStats
fire("ITEM_DATA_LOAD_RESULT") tick()
eq(markOf(bagBtn),"Upgrade","stat retry without cache flush")
eq(markOf(q1),"Best","winner after data load")
choose("Auto")
local auto=hover(3)
choose("Balance")
eq(hover(3),auto,"identical tooltip in Auto and manual")
local n=#logs
LootweilerMinimapButton.scripts.OnEnter(LootweilerMinimapButton)
eq(logs[n+2],"Balance","minimap spec only")
choose("Feral Cat")
local unavailable=readFixture(1,{ITEM_MOD_AGILITY_SHORT=90},{{leftText="Name"},{leftText="Chest",rightText="Plate",rightColor={r=1,g=0,b=0}}})
eq(unavailable.state,"skip","red right-hand proficiency")
eq(readFixture(1,{},lines("|cff00ff00+12 Agilità|r","+6 Tempra","Usa: +200 Agilità")).delta,120,"localized colored tooltip")
eq(readFixture(1,{},lines("Equip: Increases attack power by 30.","+6 Stamina")).delta,90,"passive AP fallback")
eq(readFixture(1,{},lines("Equip: Increases attack power by 30 for 20 sec.")).delta,nil,"no temporary passive")
eq(readFixture(1,{ITEM_MOD_AGILITY_SHORT=12},lines("+60 Agility","+6 Stamina")).delta,120,"API takes precedence")
eq(readFixture(1,{ITEM_MOD_AGILITY_SHORT=12},lines("+6 Stamina","(2) Set: +70 Strength")).delta,120,"ignore inactive set bonus")
suppliedStats=initialStats C_TooltipInfo.GetHyperlink=oldTooltip ns.flush()
defs[14]={"Plain","HEAD",0,0,20}
eq(readFixture(14,{},lines("50 Armor")).delta,10,"plain armor")
eq(readFixture(14,{RESISTANCE0_NAME=50},lines("50 Armatura")).delta,10,"armor without double count")
eq(readFixture(14,{ITEM_MOD_AGILITY_SHORT=0},lines("+5 Agility")).delta,100,"zero API field")
eq(readFixture(14,{["Agilità"]=5},lines("+5 Agilità")).delta,100,"localized stat table")
eq(readFixture(14,nil,lines("Use: Restores 250 mana.")).delta,nil,"no measurable stats")
suppliedStats=function() error("client could not read item stats") end
C_TooltipInfo.GetHyperlink=function(k) return {lines=lines("+5 Agility")} end
ns.flush()
eq(eval(14).delta,100,"client stat error recovers")
defs[15]={"Mace","WEAPON",0,0,20,2,4}
ns.spec=ns.list[3]
eq(readFixture(15,nil,lines("(12,5 danni al secondo)","+5 Agilità")).delta,70,"bear ignores weapon damage")
ns.spec=ns.classes.WARRIOR[1]
eq(readFixture(15,nil,lines("(12,5 danni al secondo)","+5 Agilità")).delta,725,"weapon damage Italian")
eq(readFixture(15,nil,lines("(12.5 damage per second)","+5 Agility")).delta,725,"weapon damage English")
eq(readFixture(15,nil,lines("+5 Agility")).delta,nil,"unknown weapon DPS")
suppliedStats=initialStats C_TooltipInfo.GetHyperlink=oldTooltip ns.spec=cat ns.flush()
for i=1,20 do fire("BAG_UPDATE_DELAYED") end
eq(#timers,1,"batched updates")
tick()
for c,list in pairs(ns.classes) do
    ns.list=list
    for _,spec in ipairs(list) do
        LootweilerDB[1]=spec.name ns.resolve()
        eq(ns.spec,spec,"manual "..spec.name)
        ns.flush()
        eq(eval(9).state,"upgrade","empty slot "..spec.name)
        eq(eval(12).state,"downgrade","downgrade "..spec.name)
        eq(eval(2).state,"same","tie "..spec.name)
    end
end
print=output
print(tests.." assertions passed")
