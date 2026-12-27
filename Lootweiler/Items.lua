local _,L=...
local item=C_Item or {}
local getInfo=item.GetItemInfo or GetItemInfo
local getStats=item.GetItemStats or GetItemStats
local cache,requests,size={},{},0
local keys={
    STRENGTH="STR",AGILITY="AGI",STAMINA="STA",INTELLECT="INT",SPIRIT="SPI",
    ATTACK_POWER="AP",RANGED_ATTACK_POWER="RAP",FERAL_ATTACK_POWER="FAP",
    SPELL_POWER="SP",SPELL_DAMAGE_DONE="SP",SPELL_HEALING_DONE="HEAL",
    CRIT_RATING="CRIT",HIT_RATING="HIT",HASTE_RATING="HASTE",EXPERTISE_RATING="EXP",
    DEFENSE_SKILL_RATING="DEF",DODGE_RATING="DODGE",PARRY_RATING="PARRY",
    BLOCK_RATING="BLOCK",BLOCK_VALUE="BV",MANA_REGENERATION="MP5",
    ARMOR="ARMOR",RESISTANCE0_NAME="ARMOR",EXTRA_ARMOR="ARMOR",
    DAMAGE_PER_SECOND="DPS",DPS="DPS"
}
local schools={"HOLY","FIRE","NATURE","FROST","SHADOW","ARCANE"}
for _,school in ipairs(schools) do
    keys[school.."_DAMAGE"]=school
    keys[school.."_SPELL_DAMAGE"]=school
    keys["SPELL_DAMAGE_DONE_"..school]=school
end
local allowed={
    WARRIOR="0 1 2 3 4 5 6 7 8 10 13 15 16 18",
    HUNTER="0 1 2 3 6 7 8 10 13 15 16 18",
    PALADIN="0 1 4 5 6 7 8", ROGUE="0 2 3 4 7 13 15 16 18",
    SHAMAN="0 1 4 5 10 13 15", DRUID="4 5 6 10 13 15",
    MAGE="7 10 15 19", WARLOCK="7 10 15 19", PRIEST="4 10 15 19"
}
local armor={WARRIOR=4,PALADIN=4,HUNTER=3,SHAMAN=3,DRUID=2,ROGUE=2,MAGE=1,PRIEST=1,WARLOCK=1}
local relic={[7]="PALADIN",[8]="DRUID",[9]="SHAMAN"}
function L.safe(v) return not (issecretvalue and issecretvalue(v)) end
local function starts(s,prefix)
    return prefix and prefix~="" and s:sub(1,#prefix)==prefix
end
local function inspect(x)
    if not C_TooltipInfo or not C_TooltipInfo.GetHyperlink then return end
    local info=C_TooltipInfo.GetHyperlink(x.link)
    if not info or not info.lines or #info.lines<2 then x.reason="loading" return end
    for i,line in ipairs(info.lines) do
        local s=line.leftText
        if not L.safe(s) then x.reason="effect" return end
        if i>1 and type(s)=="string" then
            local color=line.leftColor
            if color and color.r and color.r>.85 and color.g<.28 and color.b<.28 then
                x.reason="requirement"
            end
            if starts(s,ITEM_UNIQUE_EQUIPPABLE) or starts(s,ITEM_UNIQUE) then x.unique=true end
            if starts(s,ITEM_SPELL_TRIGGER_ONUSE) or starts(s,ITEM_SPELL_TRIGGER_ONPROC)
                or starts(s,"Chance on hit:") or starts(s,"Use:") then x.reason="effect" end
            if starts(s,ITEM_SPELL_TRIGGER_ONEQUIP) or starts(s,"Equip:") then
                -- An unmodelled passive is not worth zero. Only trust static numeric lines
                -- when the matching stat was also returned by GetItemStats.
                local lower=s:lower()
                local recognized=false
                local hints={crit="CRIT",["attack power"]="AP",["spell power"]="SP",hit="HIT",
                    haste="HASTE",dodge="DODGE",defense="DEF",healing="HEAL",parry="PARRY",
                    expertise="EXP",["mana per"]="MP5",["spell damage"]="SP"}
                for word,key in pairs(hints) do
                    if x.stats[key] and lower:find(word,1,true) then recognized=true end
                end
                if not recognized or lower:find("chance on") or lower:find("when ") or lower:find("chance to trigger") then
                    x.reason="effect"
                end
            end
            if x.weapon and not x.stats.DPS and not x.stats.RDPS then
                local amount=s:match("^%s*%((%d+[.,]?%d*)%s")
                if amount and (s:lower():find("per second") or s:lower():find("al secondo")) then
                    x.stats[x.ranged and "RDPS" or "DPS"]=tonumber((amount:gsub(",",".")))
                end
            end
        end
    end
end
function L.normalize(raw,ranged,spec)
    local result={}
    local cast=spec and (spec.w.SP or 0)>0 and not spec.w.DPS
    for key,v in pairs(raw or {}) do
        if type(key)=="string" and type(v)=="number" and L.safe(v) then
            local k=key:gsub("^ITEM_MOD_",""):gsub("^ITEM_",""):gsub("_SHORT$","")
            local wanted=ranged and "RANGED" or (cast and "SPELL" or "MELEE")
            k=k:gsub("_"..wanted.."_RATING$","_RATING")
            local target=keys[k]
            if target=="DPS" and ranged then target="RDPS" end
            if target then result[target]=math.max(result[target] or 0,v) end
        end
    end
    return result
end
local function parse(link)
    local name,resolved,quality,_,level,_,_,_,loc,_,price,class,sub,_,_,set=getInfo(link)
    if not name or not resolved then
        local id=tonumber(link:match("item:(%d+)"))
        if id and not requests[id] and item.RequestLoadItemDataByID then
            requests[id]=true
            item.RequestLoadItemDataByID(id)
        end
        return
    end
    local x={link=link,name=name,id=tonumber(resolved:match("item:(%d+)")),price=price,
        loc=(loc or ""):gsub("^INVTYPE_",""),stats={}}
    x.gear=class==2 or class==4 or L.slots[x.loc]~=nil
    if not x.gear or x.loc=="BODY" or x.loc=="TABARD" or x.loc=="" then x.gear=false return x end
    x.weapon=class==2
    x.ranged=L.slots[x.loc] and L.slots[x.loc][1]==18
    local c=L.class
    if x.weapon and allowed[c] and sub and not (" "..allowed[c].." "):find(" "..sub.." ",1,true) then x.blocked=true end
    if class==4 and sub then
        if sub<=4 and sub>(armor[c] or 4) and x.loc~="CLOAK" then x.blocked=true end
        if sub==6 and c~="WARRIOR" and c~="PALADIN" and c~="SHAMAN" then x.blocked=true end
        if relic[sub] and relic[sub]~=c then x.blocked=true end
    end
    if x.blocked then return x end
    if level and level>UnitLevel("player") then x.reason="requirement" return x end
    if not L.spec then x.reason="spec" return x end
    if item.GetItemUniqueness then x.limit,x.max=item.GetItemUniqueness(link) end
    if x.limit==0 then x.limit=nil end
    local raw=getStats and getStats(link)
    x.stats=L.normalize(raw,x.ranged,L.spec)
    if not raw then x.reason="effect" return x end
    inspect(x)
    if set and set>0 then x.reason="set" end
    if item.GetItemSpell and item.GetItemSpell(link) then x.reason="effect" end
    if x.loc=="TRINKET" and not (C_TooltipInfo and C_TooltipInfo.GetHyperlink) then x.reason="effect" end
    if not next(x.stats) or (x.weapon and not x.stats.DPS and not x.stats.RDPS and (L.spec.w.DPS or L.spec.w.RDPS or 0)>0) then
        x.reason=x.reason or "effect"
    end
    return x
end
function L.flush()
    cache,requests,size={},{},0
end
function L.read(link)
    if not L.safe(link) or type(link)~="string" or not link:find("item:",1,true) then return end
    if cache[link] then return cache[link] end
    local ok,x=pcall(parse,link)
    if ok and x then
        if x.reason~="loading" then
            if size>=512 then cache,size={},0 end
            cache[link]=x
            size=size+1
        end
        return x
    end
end
local function worn(slot)
    local link=GetInventoryItemLink("player",slot)
    if link then return L.read(link) end
    if GetInventoryItemID("player",slot) then return nil end
    return false
end
function L.evaluate(link)
    local x=L.read(link)
    local dual=CanDualWield and CanDualWield() or false
    return L.compare(x,worn,L.spec,dual),x
end
