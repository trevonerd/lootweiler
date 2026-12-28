local _, L = ...
L.class = select(2, UnitClass("player"))
L.it = GetLocale() == "itIT"
function L.text(en, it) return L.it and it or en end
L.path = "Interface\\AddOns\\Lootweiler\\Media\\"
-- SkillLine IDs from TraitNodeGroupDisplayInfo in Forever 1.60.1.71619.
-- Relative weights are intentionally editable alpha estimates, in tenths of a point.
local function mix(base, extra)
    local t = {}
    for k,v in pairs(base) do t[k]=v end
    for k,v in pairs(extra) do t[k]=v end
    return t
end
local melee = {STR=15, AGI=10, STA=3, AP=7, HIT=15, EXP=12, CRIT=11, HASTE=9, DPS=45}
local hunter = {AGI=20, STA=3, INT=5, AP=6, RAP=7, HIT=16, CRIT=12, HASTE=10, RDPS=48}
local tank = {STA=19, AGI=10, STR=7, ARMOR=.55, DEF=15, DODGE=14, PARRY=12,
    BLOCK=9, BV=6, HIT=5, EXP=5, AP=3, DPS=13}
local spell = {INT=9, STA=3, SPI=3, SP=15, HIT=17, CRIT=10, HASTE=10, MP5=7}
local heal = {INT=13, STA=2, SPI=10, SP=12, HEAL=10, MP5=18, CRIT=7, HASTE=7}
local rogue = mix(melee,{AGI=17,STR=7,HIT=18,DPS=52})
local function p(id,name,base,extra)
    local weights=mix(base,extra or {})
    -- Give plain leveling armor a small value even outside tank profiles.
    weights.ARMOR=weights.ARMOR or .2
    return {id=id,name=name,w=weights}
end
L.classes={
    WARRIOR={p(26,"Arms",melee,{STR=17,DPS=54}),p(256,"Fury",melee,{HIT=18,HASTE=12}),p(257,"Protection",tank)},
    PALADIN={p(594,"Holy",heal,{INT=16,CRIT=12,SPI=4}),p(267,"Protection",tank,{SP=8,INT=4}),p(184,"Retribution",melee,{STR=18,SP=4,HOLY=4})},
    HUNTER={p(50,"Beast Mastery",hunter,{AP=8,STA=5}),p(163,"Marksmanship",hunter,{RAP=9,RDPS=57}),p(51,"Survival",hunter,{AGI=23,CRIT=14})},
    ROGUE={p(253,"Assassination",rogue,{CRIT=15}),p(38,"Combat",rogue,{DPS=60,HIT=20}),p(39,"Subtlety",rogue,{AGI=20,AP=8})},
    PRIEST={p(613,"Discipline",heal,{INT=16}),p(56,"Holy",heal,{SPI=13}),p(78,"Shadow",spell,{SHADOW=15,SPI=6})},
    SHAMAN={p(375,"Elemental",spell,{NATURE=13,CRIT=14}),p(373,"Enhancement",melee,{INT=5,SP=5,AGI=13}),p(374,"Restoration",heal,{MP5=21})},
    MAGE={p(237,"Arcane",spell,{INT=13,ARCANE=12}),p(8,"Fire",spell,{FIRE=15,CRIT=13}),p(6,"Frost",spell,{FROST=15,HIT=14})},
    WARLOCK={p(355,"Affliction",spell,{SHADOW=13,HIT=19,CRIT=6}),p(354,"Demonology",spell,{STA=7,SHADOW=10,FIRE=6}),p(593,"Destruction",spell,{CRIT=14,FIRE=11,SHADOW=9})},
    DRUID={p(574,"Balance",spell,{ARCANE=9,NATURE=9}),p(134,"Feral Cat",melee,{AGI=20,STR=16,FAP=7,DPS=0}),
        p(134,"Feral Bear",tank,{AGI=14,STA=22,ARMOR=.9,AP=4,FAP=4,DPS=0,BLOCK=0,BV=0,PARRY=0}),
        p(573,"Restoration",heal,{SPI=14})}
}
L.list = L.classes[L.class] or {}
function L.detect(list,display,points)
    local high,second,id=0,0,nil
    for _,g in ipairs(display) do
        local n=points[g.groupID]
        if not n then return end
        if n>high then high,second,id=n,high,g.skillLineID
        elseif n>second then second=n end
    end
    if high<3 or high-second<2 then return end
    local match
    for _,spec in ipairs(list) do
        if spec.id==id then
            if match then return end -- Cat and Bear share a skill line.
            match=spec
        end
    end
    return match
end
local function active()
    local s=C_SpecializationInfo
    if s and s.GetActiveSpecGroup then return s.GetActiveSpecGroup() end
    return GetActiveTalentGroup and GetActiveTalentGroup()
end
local function talentProfile(group)
    local s=C_SpecializationInfo
    local id=s and s.GetCombatConfigIDForSpecGroup and s.GetCombatConfigIDForSpecGroup(group)
    id=id or (C_ClassTalents and C_ClassTalents.GetActiveConfigID())
    if not id or not C_Traits then return end
    local info=C_Traits.GetConfigInfo(id)
    for _,tree in ipairs(info and info.treeIDs or {}) do
        local display=C_Traits.GetGroupDisplayInfoByTreeID(tree)
        if display and #display==3 then
            local ids,points={},{}
            for i,g in ipairs(display) do ids[i]=g.groupID end
            for _,g in ipairs(C_Traits.GetGroupCurrencyInfo(id,ids) or {}) do
                local currency=g.currencyInfos and g.currencyInfos[1]
                points[g.traitNodeGroupID]=currency and currency.spent
            end
            return L.detect(L.list,display,points)
        end
    end
end
function L.resolve()
    local ok,g=pcall(active)
    L.group=ok and type(g)=="number" and g or 1
    local choice=LootweilerDB[L.group]
    L.spec=nil
    for _,spec in ipairs(L.list) do
        if choice==spec.name then L.spec=spec end
    end
    L.manual=L.spec~=nil
    if not L.manual then
        local success,detected=pcall(talentProfile,L.group)
        if success then L.spec=detected end
    end
end
