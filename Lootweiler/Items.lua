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
-- Only parse static lines. Never turn a temporary "use", proc or set bonus
-- into a permanent stat. The client table takes precedence over tooltip text.
local labels={
    strength="STR",forza="STR",agility="AGI",["agilità"]="AGI",stamina="STA",tempra="STA",
    intellect="INT",intelligence="INT",intelletto="INT",intelligenza="INT",spirit="SPI",spirito="SPI",
    armor="ARMOR",armour="ARMOR",armatura="ARMOR",block="BV",blocco="BV",
    ["attack power"]="AP",["potenza d'attacco"]="AP",["potenza di attacco"]="AP",
    ["ranged attack power"]="RAP",["spell power"]="SP",["potenza magica"]="SP",
    ["critical strike rating"]="CRIT",["hit rating"]="HIT",["haste rating"]="HASTE",
    ["defense rating"]="DEF",["expertise rating"]="EXP",["parry rating"]="PARRY",
    ["dodge rating"]="DODGE",["block rating"]="BLOCK",["spell damage"]="SP",healing="HEAL",
    ["indice di critico"]="CRIT",["indice di celerità"]="HASTE",["indice di difesa"]="DEF"
}
for k,target in pairs(keys) do
    local global=_G["ITEM_MOD_"..k.."_SHORT"]
    if type(global)=="string" and not global:find("%%") then labels[global:lower()]=target end
end
local function clean(s)
    if not L.safe(s) or type(s)~="string" then return "" end
    return (s:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub(" "," "):gsub("’","'"):match("^%s*(.-)%s*$"))
end
local function red(c)
    return c and c.r and c.g and c.b and c.r>.85 and c.g<.28 and c.b<.28
end
local function addStat(x,key,value)
    if not key or (x.stats[key] and x.stats[key]~=0) then return end
    local n=tonumber((value:gsub(",",".")))
    if n and n~=0 then x.stats[key]=n end
end
local function staticLine(x,s)
    local l=s:lower()
    if x.weapon then
        local dps=l:match("^%((%d+[.,]?%d*)%s")
        if dps and (l:find("per second",1,true) or l:find("al secondo",1,true) or l:find("dps",1,true)) then
            addStat(x,x.ranged and "RDPS" or "DPS",dps)
            return
        end
    end
    local passive=starts(s,ITEM_SPELL_TRIGGER_ONEQUIP) or starts(l,"equip:") or starts(l,"equipaggia:")
    if passive then
        l=l:gsub("^[^:]+:%s*",""):gsub("%.$","")
        if l:find(" for ") or l:find(" per %d+ sec") or l:find("chance on") or l:find("when ") then return end
    end
    local value,label=l:match("^([%+%-]?%d+)%s+(.+)$")
    if value then addStat(x,labels[label],value) return end
    if not passive then return end
    label,value=l:match("^increases? (.-) by (%d+)$")
    if not value then label,value=l:match("^improves? your (.-) by (%d+)$") end
    if value then addStat(x,labels[label:gsub("^your ","")],value) return end
    value,label=l:match("^aumenta di (%d+) (.+)$")
    if value then addStat(x,labels[label:gsub("^la ",""):gsub("^il ",""):gsub("^l'","")],value) return end
    local amount=l:match("^increases damage and healing done by magical spells and effects by up to (%d+)$")
    if amount then addStat(x,"SP",amount) end
    local mana=l:match("^restores (%d+) mana per 5 sec") or l:match("^rigenera (%d+) mana ogni 5 sec")
    if mana then addStat(x,"MP5",mana) end
end
local function inspect(x)
    if not C_TooltipInfo or not C_TooltipInfo.GetHyperlink then return end
    local ok,info=pcall(C_TooltipInfo.GetHyperlink,x.link)
    if not ok or not info or not info.lines or #info.lines<2 then
        x.incomplete=true
        return
    end
    for i,line in ipairs(info.lines) do
        if i>1 then
            local s=clean(line.leftText)
            local right=clean(line.rightText)
            if (s~="" and red(line.leftColor)) or (right~="" and red(line.rightColor)) then
                x.blocked=true
                return
            end
            if starts(s,ITEM_UNIQUE_EQUIPPABLE) or starts(s,ITEM_UNIQUE)
                or starts(s,"Unique") or starts(s,"Unico") then x.unique=true end
            staticLine(x,s)
            if right~="" then staticLine(x,right) end
        end
    end
end
function L.normalize(raw,ranged,spec)
    local result={}
    local cast=spec and (spec.w.SP or 0)>0 and not spec.w.DPS
    for key,v in pairs(type(raw)=="table" and raw or {}) do
        if L.safe(key) and type(key)=="string" and L.safe(v) and type(v)=="number" and v~=0 then
            local k=key:gsub("^ITEM_MOD_",""):gsub("^ITEM_",""):gsub("_SHORT$","")
            local wanted=ranged and "RANGED" or (cast and "SPELL" or "MELEE")
            k=k:gsub("_"..wanted.."_RATING$","_RATING")
            local target=keys[k] or labels[key:lower()]
            if target=="DPS" and ranged then target="RDPS" end
            if target then result[target]=math.max(result[target] or v,v) end
        end
    end
    return result
end
local function parse(link)
    local name,resolved,_,_,level,_,_,_,loc,_,price,class,sub=getInfo(link)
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
    x.gear=L.slots[x.loc]~=nil
    if not x.gear then return x end
    x.weapon=class==2
    x.ranged=L.slots[x.loc][1]==18
    local c=L.class
    if x.weapon and allowed[c] and sub and not (" "..allowed[c].." "):find(" "..sub.." ",1,true) then x.blocked=true end
    if class==4 and sub then
        if sub<=4 and sub>(armor[c] or 4) and x.loc~="CLOAK" then x.blocked=true end
        if sub==6 and c~="WARRIOR" and c~="PALADIN" and c~="SHAMAN" then x.blocked=true end
        if relic[sub] and relic[sub]~=c then x.blocked=true end
    end
    if level and level>UnitLevel("player") then x.blocked=true end
    if not x.blocked and item.IsEquippableItem then
        local ok,canEquip=pcall(item.IsEquippableItem,link)
        if ok and L.safe(canEquip) and canEquip==false then x.blocked=true end
    end
    if x.blocked then return x end
    if not L.spec then x.reason="spec" return x end
    if item.GetItemUniqueness then
        local ok,limit,max=pcall(item.GetItemUniqueness,link)
        if ok and L.safe(limit) and L.safe(max) then x.limit,x.max=limit,max end
    end
    if x.limit==0 then x.limit=nil end
    if getStats then
        local ok,raw=pcall(getStats,link)
        if ok and L.safe(raw) then x.stats=L.normalize(raw,x.ranged,L.spec) end
    end
    inspect(x)
    if x.blocked then return x end
    -- Effects and set membership never invalidate readable permanent stats.
    -- Do not silently score an unknown weapon's DPS as zero.
    local damage=x.ranged and "RDPS" or "DPS"
    if not next(x.stats) or (x.weapon and (L.spec.w[damage] or 0)>0 and not x.stats[damage]) then
        x.reason=x.incomplete and "loading" or "unscored"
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
        if not x.incomplete and not x.reason then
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
