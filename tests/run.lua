-- Lua 5.1. No game installation or third party Lua library required.
local tests=0
local function eq(got,expected,what)
    assert(got==expected,what.." expected "..tostring(expected)..", got "..tostring(got))
    tests=tests+1
end
local class,active,skill="DRUID",1,574
function UnitClass() return "Druid",class end
function UnitLevel() return 40 end
function GetLocale() return "enUS" end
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
eq(eval(8).reason,"effect","proc")
eq(eval(9).delta,23,"empty slot")
eq(eval(10).reason,"requirement","level")
eq(eval(11).reason,"set","set effect")
eq(eval(13).reason,"requirement","red tooltip")
eq(eval(666).reason,"loading","cold cache")
eq(ns.read("restricted"),nil,"secret")
eq(ns.number(-33),"-3.3","negative decimal")
eq(ns.number(120),"+12","integer")
local a,b=eval(1),eval(3)
ns.rank({a,b}) eq(a.best,true,"best") eq(b.best,false,"runner up")
ns.rank({a,b,eval(8)}) eq(a.best,false,"pending")
a.delta=b.delta ns.rank({a,b}) eq(a.best,true,"tie 1") eq(b.best,true,"tie 2")
a,b=eval(6),eval(12)
a.price,b.price=85*3,200 ns.rank({a,b}) eq(a.vendor,true,"stack") eq(b.vendor,false,"second")
b.price=nil ns.rank({a,b}) eq(a.vendor,false,"missing price")
b.price=200 ns.rank({a,b,eval(8)}) eq(a.vendor,false,"proc blocks coin")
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
    self.texture=t
    return t
end
frame.CreateFontString=frame.CreateTexture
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
for k in string.gmatch("SetSize SetPoint SetAllPoints SetShadowOffset SetShadowColor SetTextColor SetFrameStrata SetFrameLevel RegisterForDrag SetHighlightTexture ClearAllPoints EnableMouse SetWidth SetBackdrop SetBackdropColor SetBackdropBorderColor SetNormalFontObject SetHighlightFontObject SetOwner","%S+") do frame[k]=noop end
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
eq(q1.texture.text,"+12","quest value")
eq(q2.texture.text,"+2.4","runner up")
eq(q3.texture,nil,"ignore fixed rewards")
eq(bagBtn.texture.shown,false,"bags omit numbers")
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
eq(q2.texture.text,"+17.6","updated quest")
eq(q1.texture.text,"+8.4","updated boots")
skill=574
fire("TRAIT_CONFIG_UPDATED") tick()
eq(ns.spec.name,"Feral Bear","farming override survives respec")
choose("Auto")
eq(LootweilerDB[1],nil,"reset override")
eq(ns.spec.name,"Balance","back to auto")
choose("Feral Cat")
loot={6,12,1}
callbacks.QuestInfo_ShowRewards() tick()
eq(q1.texture.shown,false,"hide stale points")
GameTooltip.owner=q1
callbacks.post(GameTooltip,{hyperlink=link(6)})
eq(logs[#logs]:find("Best vendor value",1,true)~=nil,true,"vendor tooltip")
GroupLootFrame1.rollID=12
fire("START_LOOT_ROLL") tick()
eq(GroupLootFrame1.IconFrame.texture.shown,false,"reused roll")
loot={9999,3,1}
fire("QUEST_COMPLETE") tick()
defs[9999]=defs[1]
fire("ITEM_DATA_LOAD_RESULT") tick()
eq(q1.texture.text,"+12","async completion")
eq(q1.texture.shown,true,"recovered icon")
for i=1,20 do fire("BAG_UPDATE_DELAYED") end
eq(#timers,1,"batched updates")
tick()
for c,list in pairs(ns.classes) do
    ns.list=list
    for _,spec in ipairs(list) do
        LootweilerDB[1]=spec.name ns.resolve()
        eq(ns.spec,spec,"manual "..spec.name)
    end
end
print=output
print(tests.." assertions passed")
