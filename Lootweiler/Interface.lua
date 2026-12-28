local name,L=...
local T=L.text
local f=CreateFrame("Frame")
local art=L.path
local add=hooksecurefunc
local chooseSpec=T("Choose a spec with /lwo","Scegli una spec con /lwo")
local sell=T("SELL","VENDI")
local function salePrice(total)
    local formatMoney=GetMoneyString or GetCoinTextureString
    if formatMoney then return formatMoney(total) end
    local gold,silver,copper=math.floor(total/10000),math.floor(total/100)%100,total%100
    local parts={}
    if gold>0 then parts[#parts+1]=gold.."g" end
    if silver>0 then parts[#parts+1]=silver.."s" end
    if copper>0 then parts[#parts+1]=copper.."c" end
    return table.concat(parts," ")
end
-- Keep the full item payload so different variants are never merged.
local function itemKey(link)
    return link and (link:match("|H(item:[^|]+)|h") or link)
end
local function symbolFor(r)
    if r.vendor then return "Vendor" end
    if r.best then return "Best" end
    if r.state=="upgrade" then return "Upgrade" end
    if r.state=="downgrade" then return "Poop" end
end
local marks=setmetatable({},{__mode="k"})
local quest,rolls,bags={},{},{}
local needData,pending,refresh,retries=false,false,nil,0
local function schedule()
    if pending then return end
    pending=true
    C_Timer.After(.07,function() pending=false refresh() end)
end
local function clear(bucket)
    for frame in pairs(bucket) do
        local m=marks[frame]
        if m then
            m.icon:Hide()
            m.label:Hide()
            if m.sale then m.sale:Hide() m.ribbon:Hide() end
            m.vendor,m.link,m.best=nil,nil,nil
        end
        bucket[frame]=nil
    end
end
local function decorate(bucket,b,anchor,r)
    if r.reason=="loading" or r.reason=="unscored" then needData=true end
    local symbol=symbolFor(r)
    if not symbol then return end
    local m=marks[b]
    if not m then
        if InCombatLockdown() and b:IsProtected() then return end
        m={icon=b:CreateTexture(nil,"OVERLAY",nil,7),label=b:CreateFontString(nil,"OVERLAY","NumberFontNormalSmall")}
        marks[b]=m
        m.label:SetPoint("BOTTOM",anchor,"BOTTOM",0,1)
        m.label:SetShadowOffset(1,-1)
        m.label:SetShadowColor(0,0,0,1)
        m.label:SetTextColor(.61,1,.36)
        m.label:Hide()
        if bucket==quest then
            m.ribbon=b:CreateTexture(nil,"OVERLAY",nil,5)
            m.ribbon:SetColorTexture(.10,.055,.015,.96)
            m.sale=b:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
            m.sale:SetText(sell)
            m.sale:SetTextColor(1,.84,.24)
            m.sale:SetPoint("TOP",anchor,"TOP",0,3)
            m.ribbon:SetPoint("TOPLEFT",m.sale,"TOPLEFT",-2,1)
            m.ribbon:SetPoint("BOTTOMRIGHT",m.sale,"BOTTOMRIGHT",2,-1)
            m.sale:Hide()
            m.ribbon:Hide()
        end
    end
    bucket[b]=true
    m.vendor=r.vendor and r.price or nil
    m.link=itemKey(r.link)
    m.best=r.best
    m.icon:ClearAllPoints()
    if m.vendor then
        -- Leave the native stack count in the bottom right uncovered.
        m.icon:SetSize(20,20)
        m.icon:SetPoint("BOTTOMLEFT",anchor,"BOTTOMLEFT",-3,-2)
        m.ribbon:Show()
        m.sale:Show()
    else
        m.icon:SetSize(18,18)
        m.icon:SetPoint("TOPLEFT",anchor,"TOPLEFT",-2,2)
    end
    m.icon:SetTexture(art..symbol)
    m.icon:Show()
    local points=r.state=="upgrade" and L.number(r.delta)
    if points and #points<=(bucket==bags and 4 or 5) and (r.count or 1)==1 then
        m.label:SetText(points)
        m.label:Show()
    end
end
local function rewards()
    clear(quest)
    local q=QuestInfoFrame
    local rf=q and q.rewardsFrame
    if not rf or not rf.RewardButtons or not rf:IsVisible() then return end
    local rows={}
    for _,button in ipairs(rf.RewardButtons) do
        if button:IsShown() and button.type=="choice" then
            local row
            if button.objectType=="currency" then
                row={state="check",reason="currency"}
            else
                local index=button:GetID()
                local link,count
                if q.questLog then
                    link=GetQuestLogItemLink("choice",index)
                    count=select(3,GetQuestLogChoiceInfo(index))
                else
                    link=GetQuestItemLink("choice",index)
                    count=select(3,GetQuestItemInfo("choice",index))
                end
                local item
                row,item=L.evaluate(link)
                row.link=link
                row.count=count
                if item and item.price and count and count>0 then row.price=item.price*count end
                row.button=button
            end
            rows[#rows+1]=row
        end
    end
    if L.spec then L.rank(rows) end
    for _,row in ipairs(rows) do
        local b=row.button
        if b then decorate(quest,b,b.Icon or b.icon or b,row) end
    end
end
local function roll()
    clear(rolls)
    for i=1,4 do
        local b=_G["GroupLootFrame"..i]
        if b and b:IsVisible() and b.rollID and GetLootRollItemLink then
            local anchor=b.IconFrame or b
            local result=L.evaluate(GetLootRollItemLink(b.rollID))
            decorate(rolls,anchor,anchor.Icon or anchor,result)
        end
    end
end
local function bag(frame)
    if not frame or not frame:IsVisible() or not frame.EnumerateValidItems then return end
    for _,button in frame:EnumerateValidItems() do
        if button and button:IsShown() then
            local id=button:GetBagID()
            if id and id>=0 and id<=(NUM_BAG_SLOTS or 4) then
                local link=C_Container.GetContainerItemLink(id,button:GetID())
                if link then
                    local result=L.evaluate(link)
                    decorate(bags,button,button.icon or button.Icon or button,result)
                end
            end
        end
    end
end
local function inventory()
    clear(bags)
    if not L.spec then return end
    if ContainerFrameUtil_EnumerateContainerFrames then
        for _,frame in ContainerFrameUtil_EnumerateContainerFrames() do
            if frame~=ContainerFrameCombinedBags then bag(frame) end
        end
    else
        for i=1,5 do bag(_G["ContainerFrame"..i]) end
    end
    bag(ContainerFrameCombinedBags)
end
local function title()
    return L.spec and L.spec.name or chooseSpec
end
local function tooltip(tip,data)
    if tip~=GameTooltip and tip~=ItemRefTooltip then return end
    if tip.IsForbidden and tip:IsForbidden() then return end
    local link=data and data.hyperlink
    if not L.safe(link) then return end
    if not link and tip.GetItem then link=select(2,tip:GetItem()) end
    if not L.safe(link) or type(link)~="string" then return end
    local owner=tip.GetOwner and tip:GetOwner()
    local mark=owner and quest[owner] and marks[owner]
    if mark and (not mark.icon:IsShown() or mark.link~=itemKey(link)) then mark=nil end
    if mark and mark.vendor then
        local why=T("Highest vendor price","Miglior prezzo di vendita")
        tip:AddLine("|T"..art.."Vendor:18:18|t |cffffd54a"..sell.."|r  "..why.."  "..salePrice(mark.vendor),1,.86,.48,true)
        return
    end
    local r,x=L.evaluate(link)
    if not x or not L.spec or (r.state~="upgrade" and r.state~="downgrade") then return end
    local good=r.state=="upgrade"
    local symbol=symbolFor(r)
    if good and mark and mark.best then symbol="Best" end
    local icon="|T"..art..symbol..":17:17|t "
    local color=good and "|cff9dff65" or "|cffff9d85"
    tip:AddDoubleLine(icon.."|cffd59affLootweiler|r  "..L.spec.name,color..L.number(r.delta).." pt|r",1,.94,.76,1,1,1)
    if good then
        local old=r.old and r.old.name or T("Empty slot","Slot vuoto")
        if r.second then old=old.." + "..r.second.name end
        tip:AddLine(T("Replaces ","Sostituisce ")..old,.78,.76,.87,true)
    end
    if IsShiftKeyDown() then
        tip:AddLine(T("Equipped ","In uso ")..L.number(r.before).."   /   "..T("New ","Nuovo ")..L.number(r.after),.82,.8,.93)
    end
end

local panel,choice,button,head,menu
local function updateChoice()
    if choice then
        choice:SetText((L.spec and title() or T("Choose profile","Scegli spec")).."  |TInterface\\Buttons\\Arrow-Down-Up:14|t")
        head:SetText(T("Gear profile","Spec per il bottino").."  ·  "..T("Group ","Gruppo ")..L.group)
    end
end
local function choose(value)
    LootweilerDB[L.group]=value
    L.resolve()
    L.flush()
    updateChoice()
    schedule()
end
local function options()
    if panel then return end
    panel=CreateFrame("Frame","LootweilerProfileFrame",UIParent,"BasicFrameTemplateWithInset")
    panel:SetSize(320,168)
    panel:SetPoint("CENTER")
    panel:SetFrameStrata("DIALOG")
    panel:EnableMouse(true)
    panel:Hide()
    panel.TitleText:SetText("Lootweiler")
    table.insert(UISpecialFrames,"LootweilerProfileFrame")
    head=panel:CreateFontString(nil,"OVERLAY","GameFontNormal")
    head:SetPoint("TOP",0,-46)
    head:SetText(T("Active talent group","Gruppo talenti attivo"))
    choice=CreateFrame("Button",nil,panel,"UIPanelButtonTemplate")
    choice:SetSize(256,28)
    choice:SetPoint("TOP",0,-70)
    local help=panel:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    help:SetPoint("TOP",choice,"BOTTOM",0,-10)
    help:SetWidth(280)
    help:SetText(T("Auto follows your talents. Choose any spec to farm its gear.","Auto segue i talenti. Scegli una spec per cercare il suo equip."))
    menu=CreateFrame("Frame",nil,panel,"BackdropTemplate")
    menu:SetFrameLevel(choice:GetFrameLevel()+5)
    menu:SetPoint("TOP",choice,"BOTTOM",0,0)
    menu:SetSize(256,26*(#L.list+1)+8)
    menu:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    menu:SetBackdropColor(.08,.05,.13,1)
    menu:SetBackdropBorderColor(.65,.48,.28)
    menu:Hide()
    for i=0,#L.list do
        local value=L.list[i] and L.list[i].name
        local row=CreateFrame("Button",nil,menu)
        row:SetSize(248,26)
        row:SetPoint("TOP",0,-4-i*26)
        row:SetNormalFontObject("GameFontHighlight")
        row:SetHighlightFontObject("GameFontNormal")
        row:SetText(value or "Auto")
        row:SetScript("OnClick",function() choose(value) menu:Hide() end)
    end
    choice:SetScript("OnClick",function() menu:SetShown(not menu:IsShown()) end)
    panel:SetScript("OnHide",function() menu:Hide() end)
end
local function toggle()
    options()
    updateChoice()
    panel:SetShown(not panel:IsShown())
    if panel:IsShown() then menu:Show() end
end
local function minimap()
    if not Minimap then return end
    button=CreateFrame("Button","LootweilerMinimapButton",Minimap)
    button:SetSize(32,32)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(Minimap:GetFrameLevel()+10)
    local dog=button:CreateTexture(nil,"ARTWORK")
    dog:SetTexture(art.."Dog")
    dog:SetSize(22,22)
    dog:SetPoint("CENTER")
    if button.CreateMaskTexture then
        local mask=button:CreateMaskTexture()
        mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask")
        mask:SetAllPoints(dog)
        dog:AddMaskTexture(mask)
    end
    local rim=button:CreateTexture(nil,"OVERLAY")
    rim:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    rim:SetSize(54,54)
    rim:SetPoint("TOPLEFT",0,0)
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    local function place()
        local a=LootweilerDB.angle
        if type(a)~="number" or a~=a or math.abs(a)>7 then a=3.65 end
        button:ClearAllPoints()
        button:SetPoint("CENTER",Minimap,"CENTER",math.cos(a)*Minimap:GetWidth()/2,math.sin(a)*Minimap:GetHeight()/2)
    end
    place()
    button:RegisterForDrag("LeftButton")
    button:SetScript("OnDragStart",function(self)
        self:SetScript("OnUpdate",function()
            local x,y=GetCursorPosition()
            local cx,cy=Minimap:GetCenter()
            local scale=Minimap:GetEffectiveScale()
            if cx and cy and math.atan2 then
                LootweilerDB.angle=math.atan2(y/scale-cy,x/scale-cx)
                place()
            end
        end)
    end)
    local function stop(self) self:SetScript("OnUpdate",nil) end
    button:SetScript("OnDragStop",stop)
    button:SetScript("OnHide",stop)
    button:SetScript("OnClick",toggle)
    button:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_LEFT")
        GameTooltip:AddLine("Lootweiler",.83,.56,1)
        GameTooltip:AddLine(title(),1,.87,.55,true)
        GameTooltip:AddLine(T("Click for profile • Drag to move","Clic per la spec • Trascina per spostare"),1,1,1)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave",function() GameTooltip:Hide() end)
end
local warned={}
local function run(fn,...)
    local ok,err=pcall(fn,...)
    if not ok and not warned[fn] then
        warned[fn]=true
        if L.safe(err) and type(err)=="string" then print("|cffd59affLootweiler|r "..err) end
    end
end
refresh=function()
    needData=false
    run(rewards)
    run(roll)
    run(inventory)
    if needData and retries<3 then
        retries=retries+1
        C_Timer.After(.35*retries,schedule)
    end
end
local function profile()
    L.resolve()
    L.flush()
    updateChoice()
    schedule()
end
local function init()
    if type(LootweilerDB)~="table" then LootweilerDB={} end
    profile()
    SLASH_LOOTWEILER1="/lootweiler"
    SLASH_LOOTWEILER2="/lwo"
    SlashCmdList.LOOTWEILER=toggle
    run(minimap)
    local reading=false
    local function post(t,d)
        if reading then return end
        reading=true
        run(tooltip,t,d)
        reading=false
    end
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum.TooltipDataType then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item,post)
    else
        for _,tip in ipairs({GameTooltip,ItemRefTooltip}) do
            if tip:HasScript("OnTooltipSetItem") then tip:HookScript("OnTooltipSetItem",post) end
        end
    end
    for _,hook in ipairs({"QuestInfo_ShowRewards","QuestInfo_Display","GroupLootContainer_OpenNewFrame","ContainerFrame_GenerateFrame"}) do
        if type(_G[hook])=="function" then add(hook,schedule) end
    end
    for _,event in ipairs({"PLAYER_ENTERING_WORLD","BAG_UPDATE_DELAYED","PLAYER_EQUIPMENT_CHANGED","PLAYER_LEVEL_UP",
        "PLAYER_REGEN_ENABLED","QUEST_COMPLETE","QUEST_DETAIL","QUEST_FINISHED","START_LOOT_ROLL","CANCEL_LOOT_ROLL",
        "GET_ITEM_INFO_RECEIVED","ITEM_DATA_LOAD_RESULT","TRAIT_CONFIG_UPDATED","ACTIVE_TALENT_GROUP_CHANGED",
        "PLAYER_TALENT_UPDATE","SPELLS_CHANGED","SKILL_LINES_CHANGED"}) do
        pcall(f.RegisterEvent,f,event)
    end
    if not L.spec then print("|cffd59affLootweiler|r  "..chooseSpec) end
end
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent",function(_,event)
    if event=="PLAYER_LOGIN" then init() return end
    if event=="GET_ITEM_INFO_RECEIVED" or event=="ITEM_DATA_LOAD_RESULT" then
        if needData then schedule() end
        return
    end
    retries=0
    if event=="TRAIT_CONFIG_UPDATED" or event=="ACTIVE_TALENT_GROUP_CHANGED" or event=="PLAYER_TALENT_UPDATE"
        or event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_LEVEL_UP" or event=="SKILL_LINES_CHANGED" or event=="SPELLS_CHANGED" then
        profile()
    else
        schedule()
    end
end)
