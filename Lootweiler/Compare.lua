local _, L = ...
L.slots={
    HEAD={1},NECK={2},SHOULDER={3},CHEST={5},ROBE={5},WAIST={6},LEGS={7},
    FEET={8},WRIST={9},HAND={10},FINGER={11,12},TRINKET={13,14},CLOAK={15},
    WEAPON={16},WEAPONMAINHAND={16},WEAPONOFFHAND={17},["2HWEAPON"]={16},
    SHIELD={17},HOLDABLE={17},RANGED={18},RANGEDRIGHT={18},THROWN={18},RELIC={18}
}
local function score(item,slot,weights)
    if not item then return 0 end
    local n=0
    for k,v in pairs(item.stats) do
        local scale=k=="DPS" and slot==17 and .5 or 1
        n=n+(weights[k] or 0)*v*scale
    end
    return n
end
local function uncertain(reason) return {state="check",reason=reason} end
local function conflicts(a,b)
    if not b then return false end
    if a.id==b.id and (a.unique or b.unique) then return true end
    return a.limit and a.limit==b.limit and (a.max or 1)==1
end
-- 'false' means empty. A missing value means equipment data is still loading.
function L.compare(item,read,spec,dual)
    if not item then return uncertain("loading") end
    if item.blocked or not item.gear then return {state="skip"} end
    local slots=L.slots[item.loc]
    if not slots then return {state="skip"} end
    if not spec then return uncertain("spec") end
    if item.reason then return uncertain(item.reason) end
    local main,off
    local weapon=slots[1]==16 or slots[1]==17
    if weapon then
        main,off=read(16),read(17)
        if main==nil or off==nil then return uncertain("loading") end
        if item.loc=="WEAPONOFFHAND" and not dual then return {state="skip"} end
        if slots[1]==17 and (not main or main.loc=="2HWEAPON") then return uncertain("pair") end
        if item.loc=="WEAPON" and dual and main and main.loc~="2HWEAPON" then slots={16,17} end
    end
    local best
    for _,slot in ipairs(slots) do
        local old=read(slot)
        if old==nil then return uncertain("loading") end
        local other=false
        if weapon then
            if slot==17 then other=main elseif item.loc~="2HWEAPON" then other=off end
        elseif #slots==2 then
            other=read(slot==slots[1] and slots[2] or slots[1])
            if other==nil then return uncertain("loading") end
        end
        local second=item.loc=="2HWEAPON" and off or false
        if not conflicts(item,other) then
            if (old and (old.blocked or not old.gear)) or (second and (second.blocked or not second.gear)) then
                return uncertain("unscored")
            end
            if old and old.reason then return uncertain(old.reason) end
            if second and second.reason then return uncertain(second.reason) end
            local before=score(old,slot,spec.w)+score(second,17,spec.w)
            local after=score(item,slot,spec.w)
            local diff=after-before
            local delta=(diff<0 and -1 or 1)*math.floor(math.abs(diff)+.5)
            if not best or delta>best.delta then
                best={state=delta>0 and "upgrade" or delta<0 and "downgrade" or "same",delta=delta,old=old,second=second,
                      slot=slot,before=before,after=after}
            end
        end
    end
    return best or uncertain("unique")
end
function L.rank(rows)
    local high,price,complete,prices=0,0,true,true
    for _,r in ipairs(rows) do
        r.best,r.vendor=false,false
        if r.state=="check" then complete=false end
        if not r.price then prices=false end
        high=math.max(high,r.delta or 0)
        price=math.max(price,r.price or 0)
    end
    if not complete then return end
    for _,r in ipairs(rows) do
        r.best=high>0 and r.delta==high
        r.vendor=high==0 and prices and price>0 and r.price==price
    end
end
function L.number(tenths)
    local n=math.abs(tenths)
    local s=string.format("%.1f",n/10):gsub("[.,]0$","")
    return (tenths>0 and "+" or tenths<0 and "-" or "")..s
end
