local addonName, ns = ...
local ADDON, DB, queue = "Clickables", nil, {}
local getInstant=(C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
local getInfo=(C_Item and C_Item.GetItemInfo) or GetItemInfo
local errorState=ns.NewErrorState()
local questLogState=ns.NewQuestLogState()
local scheduleRebuild
local scanDebugLines,lastPrintedQueueSnapshot={},nil
local foodDebugRecords={}
local tooltipRetries={}
local MAX_TOOLTIP_RETRIES=3
local function retryTooltip(itemID)
    local state=tooltipRetries[itemID]
    if not state then state={attempts=0};tooltipRetries[itemID]=state end
    if state.pending or state.attempts>=MAX_TOOLTIP_RETRIES then return end
    state.attempts=state.attempts+1;state.pending=true
    C_Timer.After(1.5,function()
        if tooltipRetries[itemID]~=state then return end
        state.pending=false
        if scheduleRebuild then scheduleRebuild() end
    end)
end
local forceDebugDump=false
local function queueSnapshot(items)
    local parts={}
    for _,item in ipairs(items or {}) do parts[#parts+1]=table.concat({item.kind or "",item.itemID or "",item.tier or "",item.score or "",item.count or ""},":") end
    return table.concat(parts,"|")
end
local function debugLine(line)
    if errorState.debug then scanDebugLines[#scanDebugLines+1]=line;return #scanDebugLines end
end
local function safe(label,fn) return function(...)
    local args={...}
    return ns.SafeCall(errorState,label,function() return fn(unpack(args)) end,GetTime and GetTime() or 0,print)
end end
BINDING_HEADER_CLICKABLES = "Clickables"
_G["BINDING_NAME_CLICK ClickablesButton:LeftButton"] = "Use next Clickable"
_G["BINDING_NAME_CLICK ClickablesIgnoreButton:LeftButton"] = "Ignore current Clickable"
local frame = CreateFrame("Button", "ClickablesButton", UIParent, "SecureActionButtonTemplate,BackdropTemplate")
-- Forever's secure action uses the CVar-selected phase for keys, and release for mouse clicks.
frame:SetSize(48,48); frame:RegisterForClicks("AnyUp", "AnyDown"); frame:SetAttribute("type1", "item")
local ignoreBinding = CreateFrame("Button", "ClickablesIgnoreButton", UIParent)
ignoreBinding:RegisterForClicks("AnyUp", "AnyDown")
frame:SetMovable(true); frame:EnableMouse(true); frame:RegisterForDrag("LeftButton")
frame:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8"}); frame:SetBackdropColor(0.04,0.04,0.04,0.75)
local icon=frame:CreateTexture(nil,"ARTWORK"); icon:SetAllPoints(); frame.icon=icon
local questBadge=frame:CreateTexture(nil,"OVERLAY"); questBadge:SetAllPoints(icon); questBadge:Hide(); frame.questBadge=questBadge
local count=frame:CreateFontString(nil,"OVERLAY","NumberFontNormal"); count:SetPoint("BOTTOMRIGHT",-1,1); frame.count=count
local remain=frame:CreateFontString(nil,"OVERLAY","GameFontNormalSmall"); remain:SetPoint("TOP",frame,"BOTTOM",0,-2); frame.remain=remain
local function bagName(bag,slot) return bag.." "..slot end
local scanTooltip=CreateFrame("GameTooltip", "ClickablesScanTooltip", nil, "GameTooltipTemplate")
scanTooltip:Hide()
local itemProperties={}
local function getText(itemID,bag,slot)
    scanTooltip:SetOwner(UIParent,"ANCHOR_NONE"); scanTooltip:SetBagItem(bag,slot)
    local cached=itemProperties[itemID]
    if cached then
        local locked=false
        for i=1,scanTooltip:NumLines() do local line=_G["ClickablesScanTooltipTextLeft"..i];local s=line and line:GetText();if s and s:find(ITEM_LOCKED or "Locked",1,true) then locked=true end end
        scanTooltip:Hide();return cached.open,cached.quest,locked,cached.use,cached.requiredLevel,false
    end
    local open,quest,locked=false,false,false
    local requiredLevel
    local useParts,inUse={},false
    local openText=ITEM_OPENABLE or "Right Click to Open"; local questText=ITEM_STARTS_QUEST or "This Item Begins a Quest"
    for i=1,scanTooltip:NumLines() do
        local line=_G["ClickablesScanTooltipTextLeft"..i]
        local s=line and line:GetText()
        if s then
            local useStart=s:find("Use:",1,true)
            if useStart then
                inUse=true
                useParts[#useParts+1]=s:sub(useStart+4)
            elseif inUse then
                useParts[#useParts+1]=s
            end
            if s:find(openText,1,true) or s:find("Right Click to Open",1,true) then open=true end
            if s:find(questText,1,true) or s:find("This Item Begins a Quest",1,true) then quest=true end
            if s:find(ITEM_LOCKED or "Locked",1,true) then locked=true end
            requiredLevel=requiredLevel or ns.RequiredLevel(s)
        end
    end
    local lineCount=scanTooltip:NumLines()
    scanTooltip:Hide();local use=#useParts>0 and ns.JoinTooltipLines(useParts) or nil
    local classID
    if getInstant then classID=select(6,getInstant(itemID)) end
    if type(classID)~="number" and getInfo then classID=select(12,getInfo(itemID)) end
    local noUseConsumable=(classID==nil or classID==0) and use==nil
    local incomplete=noUseConsumable and not (ns.OpenableItemIDs[itemID] or open or quest)
    if noUseConsumable then
        retryTooltip(itemID)
    else
        tooltipRetries[itemID]=nil
    end
    if not noUseConsumable and lineCount>0 and (use~=nil or classID~=0 or requiredLevel~=nil) then itemProperties[itemID]={open=open,quest=quest,use=use,requiredLevel=requiredLevel} end
    return open,quest,locked,use,requiredLevel,incomplete
end
local function playerSpec()
    if not GetTalentTabInfo then return nil end
    local points={}
    -- Forever's vanilla FrameXML API order is name, iconTexture, pointsSpent, background.
    for tab=1,3 do local _,_,spent=GetTalentTabInfo(tab);points[tab]=tonumber(spent) or 0 end
    local best=ns.DominantTalentTab(points)
    if not best then return nil end
    local _,class=UnitClass("player")
    local rule=ns.ClassScrollRules[class]
    local caster=rule and rule.casterTabs and rule.casterTabs[best]
    return caster and "caster" or "melee"
end
local function weaponTalentPoints()
    local points={0,0,0}
    if GetTalentTabInfo then
        -- Forever/vanilla returns name, iconTexture, pointsSpent, background.
        for tab=1,3 do local _,_,spent=GetTalentTabInfo(tab);points[tab]=tonumber(spent) or 0 end
    end
    return points
end
local function resolveWeaponRole(class,setting)
    if setting~="physical" and setting~="damage" and setting~="healing" then setting="auto" end
    local points=weaponTalentPoints()
    local source=setting and setting~="auto" and "manual" or ("auto talents "..points[1].."/"..points[2].."/"..points[3])
    if setting=="physical" then return "physical",source,points end
    if setting=="damage" then return "caster damage",source,points end
    if setting=="healing" then return "caster healing",source,points end
    if class=="MAGE" or class=="WARLOCK" then return "caster damage",source,points end
    local total=points[1]+points[2]+points[3]
    if class=="PRIEST" then
        if total>0 and points[3]>points[1] and points[3]>points[2] then return "caster damage",source,points end
        return "caster healing",source,points
    end
    local physicalTree=class=="SHAMAN" and 2 or (class=="DRUID" and 2)
    if physicalTree then
        local highest=math.max(points[1],points[2],points[3])
        local ties=0;for tab=1,3 do if points[tab]==highest then ties=ties+1 end end
        if class=="DRUID" and (total==0 or ties~=1 or points[2]==highest) then return "none",source,points end
        if total==0 or ties~=1 then return "physical",source,points end
        if points[physicalTree]==highest then return "physical",source,points end
        if class=="SHAMAN" and points[1]==highest then return "caster damage",source,points end
        if class=="DRUID" and points[1]==highest then return "caster damage",source,points end
        return "caster healing",source,points
    end
    if class=="PALADIN" then
        local highest=math.max(points[1],points[2],points[3])
        local ties=0;for tab=1,3 do if points[tab]==highest then ties=ties+1 end end
        if total>0 and ties==1 and points[1]==highest then return "caster healing",source,points end
        return "physical",source,points
    end
    return "physical",source,points
end
local function auras()
    local out={}
    local function add(name,spellID)
        if not name then return end
        out[#out+1]={name=name,spellID=spellID}
        local scrollAura=spellID and ns.ScrollAuraSpellIDs[spellID]
        if scrollAura then out[#out+1]={stat=scrollAura.stat,rank=scrollAura.rank,spellID=spellID} end
        for _,d in pairs(ns.ElixirItemIDs) do
            if (d.auraSpellID and spellID==d.auraSpellID) or (not d.auraSpellID and d.aura and name==d.aura) then
                out[#out+1]={category=d.category,stat=d.stat,rank=d.rank,spellID=spellID,name=name};break
            end
        end
    end
    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        for i=1,40 do local a=C_UnitAuras.GetAuraDataByIndex("player",i,"HELPFUL");if not a then break end;local n=#out+1;add(a.name,a.spellId);if a.icon==133950 and #out>=n then out[#out].icon=133950 end end
    else
        local f=UnitBuff or UnitAura
        if f then for i=1,40 do local name,_,_,_,_,_,_,_,_,spellID=f("player",i);if not name then break end;add(name,spellID) end end
    end
    return out
end
local function inferredUse(use)
    if not use then return end
    local s=use:lower()
    local stats={"strength","agility","intellect","spirit","stamina"}
    for _,stat in ipairs(stats) do if s:find(stat,1,true) then return stat end end
    if s:find("armor",1,true) or s:find("defense",1,true) then return "armor" end
    if s:find("attack power",1,true) then return "attack_power" end
end
local function scoreText(name,stats,class,spec)
    local labels={strength="Str",agility="Agi",attack_power="AP",intellect="Int",spirit="Spirit",stamina="Sta"}
    local parts={}
    for _,entry in ipairs(stats or {}) do parts[#parts+1]=string.format("%g %s",entry.bonus or 0,labels[entry.stat] or entry.stat) end
    if #parts==0 then parts[1]="unknown" end
    return name.." "..table.concat(parts," + ").." = "..string.format("%g",ns.ItemStatScore(stats,class,spec))
end
local RECIPE_CLASS_ID=Enum and Enum.ItemClass and Enum.ItemClass.Recipe or 9
local CONSUMABLE_CLASS_ID=Enum and Enum.ItemClass and Enum.ItemClass.Consumable or 0
local function itemClassID(itemID)
    if getInstant then
        local classID=select(6,getInstant(itemID))
        if type(classID)=="number" then return classID end
    end
    if getInfo then
        local classID=select(12,getInfo(itemID))
        if type(classID)=="number" then return classID end
    end
end
local currentClass,currentSpec,activeAuras,carriedScrollRanks
local function itemData(bag,slot)
    local info=ns.GetContainerItemInfo(bag,slot)
    if not info or not info.itemID then return end
    local questInfo=ns.GetContainerItemQuestInfo(bag,slot)
    if DB.ignored and DB.ignored[info.itemID] then return nil end
    local classID=itemClassID(info.itemID)
    local open,quest,locked,use,requiredLevel,incomplete=getText(info.itemID,bag,slot)
    if incomplete then
        debugLine("Clickables item "..(ns.GetItemName(info.itemID) or tostring(info.itemID)).." ("..info.itemID.." at "..bagName(bag,slot).."): tooltip incomplete, retrying")
    end
    local consumable=classID==nil or classID==CONSUMABLE_CLASS_ID
    local itemInfo=ns.GetItemInfo(info.itemID)
    local loot=info.hasLoot or info.isLootable or (itemInfo and (itemInfo.hasLoot or itemInfo.isLootable))
    local questID=questInfo and questInfo.questID
    local questStatus={ready=questLogState.ready}
    if questID then
        questStatus.onQuest=C_QuestLog and C_QuestLog.IsOnQuest and C_QuestLog.IsOnQuest(questID) or false
        questStatus.completed=(C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted and C_QuestLog.IsQuestFlaggedCompleted(questID))
            or (IsQuestFlaggedCompleted and IsQuestFlaggedCompleted(questID)) or false
    end
    local startsQuest=ns.QuestDecision(questInfo,quest,questStatus)
    local kind=ns.Classify({itemID=info.itemID,lootable=loot,tooltipOpenable=open,allowlisted=ns.OpenableItemIDs[info.itemID],quest=startsQuest,locked=locked},DB)
    local data={bag=bag,slot=slot,itemID=info.itemID,count=info.stackCount or 1,slotCount=info.stackCount or 1,link=ns.GetContainerItemLink(bag,slot),questActive=questInfo and questInfo.isActive}
    -- The checked-in IDs come from the installed Forever LibForeverData list;
    -- verify cached client names before applying a mapping.
    local knownName
    if C_Item and C_Item.GetItemInfo then knownName=C_Item.GetItemInfo(info.itemID) else knownName=ns.GetItemName(info.itemID) end
    local normalizedName=(knownName or ns.GetItemName(info.itemID) or ""):lower()
    local recipeName=normalizedName:match("^recipe:") or normalizedName:match("^pattern:") or normalizedName:match("^plans:") or normalizedName:match("^formula:") or normalizedName:match("^schematic:") or normalizedName:match("^manual:")
    local teachesRecipe=use and use:lower():match("^%s*teaches")
    local recipe=classID==RECIPE_CLASS_ID or (classID==nil and (recipeName or teachesRecipe))
    local foodCandidate=not recipe and consumable and ns.FoodCandidate(info.itemID,use)
    local food=not recipe and consumable and ns.FoodData(info.itemID,use)
    local sd=not recipe and ns.ScrollItemIDs[info.itemID]; local ed=not recipe and ns.ElixirItemIDs[info.itemID]
    if sd and (not knownName or knownName~=(sd.name:gsub(" I$",""))) then sd=nil end
    if ed and (not knownName or knownName~=ed.name) then ed=nil end
    if sd and knownName then
        local expected=sd.name:gsub(" I$","")
        if knownName~=expected then sd=nil end
    end
    local playerLevel=UnitLevel and UnitLevel("player")
    if requiredLevel and playerLevel and requiredLevel>playerLevel and (foodCandidate or sd or ed) then
        local reason="level "..requiredLevel.." required"
        if errorState.debug then
            if foodCandidate then
                local index=debugLine("Clickables food "..(knownName or ns.GetItemName(info.itemID) or tostring(info.itemID)).." ("..info.itemID.." at "..bagName(bag,slot).."): tier n/a, "..reason)
                foodDebugRecords[#foodDebugRecords+1]={lineIndex=index}
            elseif sd then debugLine("Clickables scroll "..(knownName or sd.name).." ("..info.itemID.." at "..bagName(bag,slot).."): "..reason)
            elseif ed then debugLine("Clickables elixir "..(knownName or ed.name).." ("..info.itemID.." at "..bagName(bag,slot).."): "..reason) end
        end
        return nil
    end
    local foodActive,foodAllowed=false,true
    if foodCandidate then
        local class=currentClass;local spec=currentSpec
        foodActive=ns.FoodAuraActive(activeAuras)
        if food then
            foodAllowed=ns.FoodEligible(food,class,spec,DB.classFilterOverride)
            food.score=ns.ItemStatScore(food.stats,class,spec)
            local useful=DB.classFilterOverride or (food.score>0 and (#food.stats>1 or ns.ClassAllows(class,spec,food.stats[1].stat,false)))
            food.tier=useful and 1 or 2
            food.xpOffStat=food.tier==2
        end
        if errorState.debug then
            local reason
            if not food then reason="no Well Fed text"
            elseif foodActive then reason="Well Fed/eating aura active"
            elseif not foodAllowed then reason="class filter"
            elseif not DB.food then reason="Food disabled"
            else reason="eligible" end
            local tier=food and (food.tier==2 and "tier 2 (xp, off-stat)" or "tier 1") or "tier n/a"
            local source=food and food.source or (use and "tooltip" or "itemID fallback")
            local detail=source=="tooltip" and (": "..((food and food.useText or use or ""):sub(1,80))) or ""
            if food and food.rawStatPhrase then detail=detail..", unknown stat phrase: "..food.rawStatPhrase end
            local lineIndex=debugLine("Clickables food "..scoreText(ns.GetItemName(info.itemID) or tostring(info.itemID),food and food.stats,currentClass,currentSpec).." ("..info.itemID.." at "..bagName(bag,slot).."): "..tier..", "..reason..", source "..source..detail)
            foodDebugRecords[#foodDebugRecords+1]={food=data,lineIndex=lineIndex,eligible=food~=nil and foodAllowed and not foodActive and DB.food}
        end
    end
    if food and DB.food and not foodActive and foodAllowed then
        data.kind="food";data.bonus=food.bonus;data.score=food.score;data.tier=food.tier;data.xp=food.xp;data.xpOffStat=food.xpOffStat;data.reason="No Well Fed buff"
    elseif sd then
        local class=currentClass;local spec=currentSpec
        local best=carriedScrollRanks and carriedScrollRanks[sd.stat] or sd.rank
        local active=ns.ActiveRank(activeAuras,sd.stat)
        local score=ns.StatScore(sd.stat,sd.rank,class,spec)
        local allowed=ns.ClassAllows(class,spec,sd.stat,DB.classFilterOverride)
        local reason
        if not DB.scrolls then reason="Scrolls disabled"
        elseif best>sd.rank then reason="better rank carried"
        elseif active>=sd.rank then reason="buff active"
        elseif not allowed then reason="class filter"
        else data.kind="scroll";data.stat=sd.stat;data.score=score;data.reason=sd.name..", "..(active>0 and "weaker "..sd.stat.." buff active" or "no "..(sd.stat=="armor" and "Armor" or sd.stat:sub(1,1):upper()..sd.stat:sub(2)).." buff active");reason="eligible" end
        debugLine("Clickables scroll "..scoreText(knownName or sd.name,{{stat=sd.stat,bonus=sd.rank}},class,spec).." ("..info.itemID.." at "..bagName(bag,slot).."): "..reason)
    elseif ed then
        local class=currentClass;local spec=currentSpec
        local score=ns.StatScore(ed.stat,ed.rank,class,spec)
        local allowed=ns.ClassAllows(class,spec,ed.stat,DB.classFilterOverride)
        local conflict=ns.ElixirAuraActive(activeAuras,ed)
        local reason
        if not DB.elixirs then reason="Elixirs disabled"
        elseif not allowed then reason="class filter"
        elseif conflict then reason="this elixir buff active"
        else data.kind="elixir";data.stat=ed.stat;data.score=score;data.reason=ed.name..", buff not active";reason="eligible" end
        debugLine("Clickables elixir "..scoreText(knownName or ed.name,{{stat=ed.stat,bonus=ed.rank}},class,spec).." ("..info.itemID.." at "..bagName(bag,slot).."): "..reason)
    elseif not recipe and consumable and not sd and not ed and use then
        local stat=inferredUse(use)
        local label=(knownName or ns.GetItemName(info.itemID) or ""):lower()
        local class=currentClass;local spec=currentSpec
        if stat and label:find("scroll",1,true) then
            local active=ns.ActiveRank(activeAuras,stat)>0
            local allowed=ns.ClassAllows(class,spec,stat,DB.classFilterOverride)
            local reason
            if not DB.scrolls then reason="Scrolls disabled"
            elseif active then reason="buff active"
            elseif not allowed then reason="class filter"
            else data.kind="scroll";data.stat=stat;data.score=ns.StatScore(stat,1,class,spec);data.reason=(knownName or "Scroll")..", no matching buff active";reason="eligible" end
            debugLine("Clickables scroll "..scoreText(knownName or "Scroll",{{stat=stat,bonus=1}},class,spec).." ("..info.itemID.." at "..bagName(bag,slot).."): "..reason)
        elseif stat and label:find("elixir",1,true) then
            local category=use:lower():find("guardian",1,true) and "guardian" or (use:lower():find("battle",1,true) and "battle")
            local allowed=ns.ClassAllows(class,spec,stat,DB.classFilterOverride)
            local conflict=false
            local reason
            if not DB.elixirs then reason="Elixirs disabled"
            elseif not allowed then reason="class filter"
            elseif conflict then reason=category.." elixir active"
            elseif category then data.kind="elixir";data.stat=stat;data.score=ns.StatScore(stat,1,class,spec);data.reason=(knownName or "Elixir")..", no "..category.." elixir active";reason="eligible"
            else reason="unknown elixir category" end
            debugLine("Clickables elixir "..scoreText(knownName or "Elixir",{{stat=stat,bonus=1}},class,spec).." ("..info.itemID.." at "..bagName(bag,slot).."): "..reason)
        end
    end
    local hasRelevantUse=use~=nil or (use and use:lower():find("well fed",1,true)~=nil)
    local hasStatItemMapping=ns.ScrollItemIDs[info.itemID]~=nil or ns.ElixirItemIDs[info.itemID]~=nil
    if errorState.debug and (recipe or not consumable) and (hasRelevantUse or hasStatItemMapping) and kind~="openable" and kind~="quest" then
        local name=knownName or ns.GetItemName(info.itemID) or tostring(info.itemID)
        debugLine("Clickables "..name.." ("..info.itemID.."): skipped, "..(recipe and "recipe" or "not a consumable"))
    end
    if kind then data.kind=kind;if kind=="quest" then data.reason="Starts a quest you don't have" end end
    if data.kind then return data end
end
local function updateView()
    count:SetText(queue[1] and queue[1].count>1 and queue[1].count or "")
    ns.UpdateView(queue[1], #queue, DB, frame, icon, count, remain, InCombatLockdown(), questBadge)
end
local imbueExpiryPending=false
local function rebuild()
    if InCombatLockdown() then return end
    scanDebugLines={}
    foodDebugRecords={}
    currentClass=select(2,UnitClass("player"));currentSpec=playerSpec();activeAuras=auras();local scrolls={};local bagTotals={}
    for bag=0,NUM_BAG_SLOTS do for slot=1,ns.GetContainerNumSlots(bag) do
        local bi=ns.GetContainerItemInfo(bag,slot)
        if bi and bi.itemID then
            bagTotals[bi.itemID]=(bagTotals[bi.itemID] or 0)+(bi.stackCount or 1)
            local sd=itemClassID(bi.itemID)~=RECIPE_CLASS_ID and ns.ScrollItemIDs[bi.itemID];if sd then scrolls[#scrolls+1]=sd end
        end
    end end
    carriedScrollRanks=ns.BestCarriedRanks(scrolls)
    local fresh={}
    for bag=0,NUM_BAG_SLOTS do for slot=1,ns.GetContainerNumSlots(bag) do local d=itemData(bag,slot); if d then fresh[#fresh+1]=d end end end
    for _,item in ipairs(fresh) do
        item.count=bagTotals[item.itemID] or 0
    end
    local foods={};for i=#fresh,1,-1 do if fresh[i].kind=="food" then foods[#foods+1]=table.remove(fresh,i) end end
    local best=ns.BestFood(foods)
    if best then fresh[#fresh+1]=best end
    local imbueCandidate
    local weaponID=GetInventoryItemID and GetInventoryItemID("player",16)
    local weaponSubclass=weaponID and getInstant and select(7,getInstant(weaponID))
    local enchantActive,enchantMS=false,0
    if GetWeaponEnchantInfo then enchantActive, enchantMS = (function() local active,ms=GetWeaponEnchantInfo();return active,ms end)() end
    if enchantActive and tonumber(enchantMS) and enchantMS>0 and not imbueExpiryPending then
        imbueExpiryPending=true
        C_Timer.After(enchantMS/1000+0.1,function() imbueExpiryPending=false;if InCombatLockdown() then scheduleRebuild() else rebuild() end end)
    end
    local class=select(2,UnitClass("player"))
    local role,roleSource=resolveWeaponRole(class,DB.weaponRole)
    local allowedSubclass=weaponSubclass==0 or weaponSubclass==1 or weaponSubclass==4 or weaponSubclass==5 or weaponSubclass==6 or weaponSubclass==7 or weaponSubclass==8 or weaponSubclass==10 or weaponSubclass==13 or weaponSubclass==15
    local edgedSubclass=weaponSubclass==0 or weaponSubclass==1 or weaponSubclass==6 or weaponSubclass==7 or weaponSubclass==8 or weaponSubclass==13 or weaponSubclass==15
    local bluntSubclass=weaponSubclass==4 or weaponSubclass==5 or weaponSubclass==10
    local function familyPriority(d)
        if role=="physical" then return (d.family=="sharp" or d.family=="weight") and 2 or 0 end
        if role=="caster damage" then return d.family=="wizard" and 2 or (d.family=="mana" and 1 or 0) end
        return d.family=="mana" and 2 or (d.family=="wizard" and 1 or 0)
    end
    local function better(a,b)
        if not b then return true end
        local ap,bp=familyPriority(a.data),familyPriority(b.data)
        if ap~=bp then return ap>bp end
        if a.data.tier~=b.data.tier then return a.data.tier>b.data.tier end
        if a.slotCount~=b.slotCount then return a.slotCount<b.slotCount end
        if a.bag~=b.bag then return a.bag<b.bag end
        return a.slot<b.slot
    end
    if DB.weapon then
        for bag=0,NUM_BAG_SLOTS do for slot=1,ns.GetContainerNumSlots(bag) do
            local bi=ns.GetContainerItemInfo(bag,slot)
            local d=bi and ns.WeaponImbueItemIDs[bi.itemID]
            if d and not (DB.ignored and DB.ignored[bi.itemID]) then
                local valid=d.weaponType=="any" or (d.weaponType=="edged" and edgedSubclass) or (d.weaponType=="blunt" and bluntSubclass)
                local _,_,_,_,requiredLevel=getText(bi.itemID,bag,slot)
                local playerLevel=UnitLevel and UnitLevel("player") or 0
                local reason
                if role=="none" then reason="no imbue for role"
                elseif enchantActive then reason="imbue active"
                elseif not weaponID or not allowedSubclass or not valid then reason="wrong weapon type"
                elseif requiredLevel and requiredLevel>playerLevel then reason="level "..requiredLevel.." required"
                elseif familyPriority(d)==0 then reason="not preferred for class"
                else
                    local c={kind="weapon",itemID=bi.itemID,count=bi.stackCount or 1,slotCount=bi.stackCount or 1,bag=bag,slot=slot,targetSlot=16,data=d}
                    reason="eligible"
                    if better(c,imbueCandidate) then imbueCandidate=c end
                end
                debugLine("Clickables weapon "..d.name.." ("..bi.itemID.." at "..bagName(bag,slot).."), slot 16 subclass "..tostring(weaponSubclass)..", role "..role.." ("..roleSource.."): "..(reason or "eligible"))
            end
        end end
    end
    if imbueCandidate then
        fresh[#fresh+1]=imbueCandidate
        for i=#scanDebugLines,1,-1 do
            if scanDebugLines[i]:find("Clickables weapon ",1,true) and scanDebugLines[i]:find(" at "..bagName(imbueCandidate.bag,imbueCandidate.slot)..")",1,true) then scanDebugLines[i]=scanDebugLines[i]:gsub(": eligible$",": selected");break end
        end
    end
    local unique=ns.DedupeQueue(fresh,bagTotals);ns.SortQueue(unique,DB.priority)
    local shown=unique[1]
    for _,record in ipairs(foodDebugRecords) do
        if record.lineIndex and record.eligible then
            local suffix=", not best eligible food"
            if record.food==best then
                if shown==best then suffix=", selected"
                else suffix=", best food (button shows "..(ns.GetItemName(shown.itemID) or tostring(shown.itemID))..")" end
            end
            scanDebugLines[record.lineIndex]=scanDebugLines[record.lineIndex]..suffix
        end
    end
    queue=unique
    if errorState.debug then
        local snapshot=queueSnapshot(unique)
        if forceDebugDump or snapshot~=lastPrintedQueueSnapshot then
            for _,line in ipairs(scanDebugLines) do print(line) end
            lastPrintedQueueSnapshot=snapshot
            forceDebugDump=false
        end
    end
    updateView()
end
local refreshPending=false
local combatCountPending=false
scheduleRebuild=function()
    if InCombatLockdown() then
        if not combatCountPending then combatCountPending=true;C_Timer.After(0.1,function() combatCountPending=false;if InCombatLockdown() then ns.UpdateItemCount(queue[1],count) end end) end
        return
    end
    if refreshPending then return end
    refreshPending=true
    C_Timer.After(0.1,function() refreshPending=false;if not InCombatLockdown() then rebuild() end end)
end
local function position()
    if DB.positionVersion ~= 2 then
        if DB.x == 0 and DB.y == -120 then
            DB.x = -UIParent:GetWidth() / 4
            DB.y = 0
        end
        DB.positionVersion = 2
    end
    frame:ClearAllPoints(); frame:SetPoint(DB.point or "CENTER",UIParent,DB.point or "CENTER",DB.x or 0,DB.y or -120); frame:SetScale(DB.scale or 1)
end
local refreshIgnoredList
local function ignoreCurrent()
    if InCombatLockdown() or not queue[1] then return end
    local current=queue[1]
    local ignored=ns.ToggleIgnore(DB.ignored,current.itemID)
    local itemName=ns.GetItemName(current.itemID)
    local itemLink=current.link or (itemName and ("|Hitem:"..current.itemID.."|h["..itemName.."]|h")) or ("item:"..current.itemID)
    if ignored then print("Clickables: ignored "..itemLink) else print("Clickables: no longer ignoring "..itemLink) end
    rebuild()
    if refreshIgnoredList then refreshIgnoredList() end
end
ignoreBinding:SetScript("PreClick",safe("ignore binding",function(_,_,down)
    if ns.ShouldHandleClickPhase(down,GetCVarBool("ActionButtonUseKeyDown")) then ignoreCurrent() end
end))
frame:SetScript("OnDragStart",safe("drag start",function(self) if not DB.locked and not InCombatLockdown() then self:StartMoving() end end))
frame:SetScript("OnDragStop",safe("drag stop",function(self) self:StopMovingOrSizing(); local p,_,_,x,y=self:GetPoint(); DB.point=p;DB.x=x;DB.y=y end))
frame:SetScript("PreClick",safe("PreClick",function(self,button,down)
    if not ns.ShouldHandleClickPhase(down,GetCVarBool("ActionButtonUseKeyDown")) then return end
    if button=="RightButton" and IsAltKeyDown() and ns.ShouldHandleClickPhase(down,GetCVarBool("ActionButtonUseKeyDown")) then ignoreCurrent() end
end))
frame:SetScript("OnEnter",safe("tooltip",function(self)
    GameTooltip:SetOwner(self,"ANCHOR_RIGHT"); local d=queue[1]
    if d and d.link then GameTooltip:SetHyperlink(d.link) else GameTooltip:AddLine("No clickable items") end
    if d and d.reason then GameTooltip:AddLine(d.reason,0.7,0.9,1) end
    if d and #queue>1 then GameTooltip:AddLine((#queue-1).." more queued",0.8,0.8,0.8) end
    GameTooltip:AddLine("Click to use the next item",0.5,1,0.5); GameTooltip:AddLine("Alt+right-click to ignore",0.5,1,0.5); GameTooltip:Show()
end))
frame:SetScript("OnLeave",safe("tooltip hide",function() GameTooltip:Hide() end))
local pendingItemInfo={}
local function requestItemInfo(itemID,callback)
    pendingItemInfo[itemID]=true
    if C_Item and C_Item.RequestLoadItemDataByID then
        C_Item.RequestLoadItemDataByID(itemID)
        return true
    end
    local requested=ns.RequestItemLoad(itemID,function(...)
        pendingItemInfo[itemID]=nil
        if callback then callback(...) end
    end)
    if not requested then pendingItemInfo[itemID]=nil end
    return requested
end
local function ignoredItemText(itemID)
    local name=ns.GetItemName(itemID)
    if name then return "|Hitem:"..itemID.."|h["..name.."]|h" end
    requestItemInfo(itemID)
    return "item:"..itemID
end
local function options()
    local panel=CreateFrame("Frame",nil,UIParent); panel.name="Clickables"
    local title=panel:CreateFontString(nil,"ARTWORK","GameFontNormalLarge"); title:SetPoint("TOPLEFT",16,-16); title:SetText("Clickables")
    local y=-52
    local function check(label,key)
        local c=CreateFrame("CheckButton",nil,panel,"InterfaceOptionsCheckButtonTemplate");c:SetPoint("TOPLEFT",16,y);c.Text:SetText(label);c:SetChecked(DB[key]);c:SetScript("OnClick",safe("option toggle",function(self) DB[key]=self:GetChecked();rebuild() end));y=y-30
    end
    check("Lock position","locked"); check("Hide when empty (otherwise dim)","hideWhenEmpty"); check("Openables","openables"); check("Quest starter items","questStarters");check("Elixirs","elixirs");check("Scrolls","scrolls");check("Food","food");check("Weapon","weapon");check("Use scrolls/elixirs/food my class normally wouldn't","classFilterOverride")
    local roleNames={auto="Auto",physical="Physical",damage="Caster (damage)",healing="Caster (healing)"}
    local roleOrder={"auto","physical","damage","healing"}
    local roleButton=CreateFrame("Button",nil,panel,"UIPanelButtonTemplate");roleButton:SetSize(220,22);roleButton:SetPoint("TOPLEFT",16,y)
    local function updateRoleButton() roleButton:SetText("Weapon imbue role: "..(roleNames[DB.weaponRole] or roleNames.auto)) end
    updateRoleButton()
    roleButton:SetScript("OnClick",safe("weapon role option",function()
        local current=1;for i,value in ipairs(roleOrder) do if value==DB.weaponRole then current=i;break end end
        DB.weaponRole=roleOrder[current%#roleOrder+1];updateRoleButton();rebuild()
    end));y=y-30
    local errorsHint=panel:CreateFontString(nil,"ARTWORK","GameFontHighlightSmall");errorsHint:SetPoint("TOPLEFT",16,y);errorsHint:SetText("Show recent errors: /clickables errors    Clear: /clickables errors clear");y=y-24
    local scale=CreateFrame("Slider",nil,panel,"OptionsSliderTemplate");scale:SetPoint("TOPLEFT",20,y);scale:SetMinMaxValues(0.5,2);scale:SetValueStep(0.1);scale:SetValue(DB.scale);scale:SetWidth(180);scale.Text:SetText("Scale");scale:SetScript("OnValueChanged",safe("scale option",function(_,v) DB.scale=v;frame:SetScale(v) end))
    local listTitle=panel:CreateFontString(nil,"ARTWORK","GameFontNormal")
    listTitle:SetPoint("TOPLEFT",16,y-24)
    listTitle:SetText("Ignored items")
    y=y-52
    local clear=CreateFrame("Button",nil,panel,"UIPanelButtonTemplate")
    clear:SetSize(100,22); clear:SetPoint("TOPLEFT",16,y); clear:SetText("Clear ignore")
    clear:SetScript("OnClick",safe("clear ignore option",function(self)
        if self.confirmUntil and GetTime()<=self.confirmUntil then
            wipe(DB.ignored); self.confirmUntil=nil; self:SetText("Clear ignore"); rebuild(); refreshIgnoredList()
        else
            self.confirmUntil=GetTime()+5; self:SetText("Confirm (5s)")
        end
    end))
    local scroll=CreateFrame("ScrollFrame",nil,panel,"UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT",panel,"TOPLEFT",16,y-30)
    scroll:SetPoint("BOTTOMRIGHT",panel,"BOTTOMRIGHT",-32,16)
    local scrollChild=CreateFrame("Frame",nil,scroll)
    scrollChild:SetSize(1,1); scroll:SetScrollChild(scrollChild)
    scroll:SetScript("OnSizeChanged",safe("options resize",function(self) scrollChild:SetWidth(math.max(1,self:GetWidth())) end))
    local empty=scrollChild:CreateFontString(nil,"ARTWORK","GameFontHighlightSmall")
    empty:SetPoint("TOPLEFT",scrollChild,"TOPLEFT",4,-4)
    empty:SetText("No ignored items. Alt+right-click the Clickables button to ignore what itâ€™s showing.")
    empty:SetJustifyH("LEFT"); empty:SetWidth(360)
    local rows={}
    local function makeRow()
        local row=CreateFrame("Frame",nil,scrollChild)
        row:SetHeight(24)
        row.icon=row:CreateTexture(nil,"ARTWORK"); row.icon:SetSize(18,18); row.icon:SetPoint("LEFT",row,"LEFT",2,0)
        row.remove=CreateFrame("Button",nil,row,"UIPanelButtonTemplate"); row.remove:SetSize(64,20); row.remove:SetPoint("RIGHT",row,"RIGHT",-2,0); row.remove:SetText("Remove")
        row.label=row:CreateFontString(nil,"ARTWORK","GameFontHighlightSmall"); row.label:SetPoint("LEFT",row.icon,"RIGHT",5,0); row.label:SetPoint("RIGHT",row.remove,"LEFT",-6,0); row.label:SetJustifyH("LEFT")
        row.remove:SetScript("OnClick",safe("remove ignored item",function()
            if row.itemID then DB.ignored[row.itemID]=nil; rebuild(); refreshIgnoredList() end
        end))
        return row
    end
    refreshIgnoredList=function()
        local ids={}
        for id,isIgnored in pairs(DB.ignored) do if isIgnored then ids[#ids+1]=id end end
        table.sort(ids)
        empty:SetShown(#ids==0)
        for index,itemID in ipairs(ids) do
            local row=rows[index] or makeRow(); rows[index]=row
            row.itemID=itemID; row:ClearAllPoints(); row:SetPoint("TOPLEFT",scrollChild,"TOPLEFT",0,-((index-1)*26)); row:SetPoint("RIGHT",scrollChild,"RIGHT",0,0)
            row.icon:SetTexture(ns.GetItemIcon(itemID)); row.label:SetText(ignoredItemText(itemID)); row:Show()
        end
        for index=#ids+1,#rows do rows[index]:Hide() end
        scrollChild:SetHeight(math.max(1,#ids*26))
        scroll:SetVerticalScroll(0)
    end
    panel:SetScript("OnShow",safe("options panel",refreshIgnoredList))
    refreshIgnoredList()
    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        local category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
        Settings.RegisterAddOnCategory(category)
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(panel)
    end
end
local clearExpires
local function slashImpl(msg)
    local cmd,arg=msg:match("^(%S*)%s*(.-)$");cmd=cmd:lower()
    if cmd=="errors" then
        if arg=="clear" then errorState.errors={} else for _,e in ipairs(errorState.errors) do print("Clickables error ["..tostring(e.time).."] "..e.label..": "..e.msg.."\n"..e.stack) end end
    elseif cmd=="debug" then
        errorState.debug=not errorState.debug
        if errorState.debug then lastPrintedQueueSnapshot=nil;forceDebugDump=true end
        print("Clickables debug mode: "..tostring(errorState.debug))
        local clicks=frame.GetRegisteredClicks and table.concat({frame:GetRegisteredClicks()},", ") or "AnyUp, AnyDown (configured)"
        print("Clickables debug: ActionButtonUseKeyDown="..tostring(GetCVar and GetCVar("ActionButtonUseKeyDown"))..", clicks="..clicks)
    elseif cmd=="lock" then DB.locked=true elseif cmd=="unlock" then DB.locked=false elseif cmd=="scale" then DB.scale=tonumber(arg) or DB.scale;frame:SetScale(DB.scale) elseif cmd=="list" then
        for id in pairs(DB.ignored) do
            local itemID=id
            local name=ns.GetItemName(itemID)
            local link=name and ("|Hitem:"..itemID.."|h["..name.."]|h") or ("item:"..itemID)
            print("Clickables ignored: |T"..tostring(ns.GetItemIcon(itemID) or 134400)..":16|t "..link)
            if not name then requestItemInfo(itemID,safe("item load callback",function(loadedName,texture) if loadedName then print("Clickables ignored: |T"..tostring(texture or 134400)..":16|t |Hitem:"..itemID.."|h["..loadedName.."]|h") end end)) end
        end
    elseif cmd=="clear" then local now=GetTime(); if not clearExpires or now>clearExpires then clearExpires=now+5;print("Clickables: run /clickables clear again within 5 seconds") else wipe(DB.ignored);clearExpires=nil;print("Clickables: ignore list cleared");if refreshIgnoredList then refreshIgnoredList() end end end;rebuild()
end
local slash=safe("slash command",slashImpl)
SLASH_CLICKABLES1="/clickables";SlashCmdList.CLICKABLES=slash
local events=CreateFrame("Frame");events:RegisterEvent("ADDON_LOADED");events:RegisterEvent("BAG_UPDATE_DELAYED");events:RegisterEvent("PLAYER_ENTERING_WORLD");events:RegisterEvent("PLAYER_REGEN_ENABLED");events:RegisterEvent("QUEST_ACCEPTED");events:RegisterEvent("GET_ITEM_INFO_RECEIVED");events:RegisterEvent("PLAYER_EQUIPMENT_CHANGED");events:RegisterEvent("UNIT_INVENTORY_CHANGED")
events:RegisterEvent("UNIT_AURA");events:RegisterEvent("QUEST_LOG_UPDATE");events:RegisterEvent("QUEST_REMOVED");events:RegisterEvent("PLAYER_LEVEL_UP")
if C_EventUtils and C_EventUtils.IsEventValid and C_EventUtils.IsEventValid("PLAYER_TALENT_UPDATE") then events:RegisterEvent("PLAYER_TALENT_UPDATE") end
events:RegisterEvent("CHARACTER_POINTS_CHANGED")
events:SetScript("OnEvent",safe("event handler",function(_,event,name)
    if event=="GET_ITEM_INFO_RECEIVED" then
        local itemID=tonumber(name) or name;local relevant=pendingItemInfo[itemID]
        if not relevant then for bag=0,NUM_BAG_SLOTS do for slot=1,ns.GetContainerNumSlots(bag) do local info=ns.GetContainerItemInfo(bag,slot);if info and info.itemID==itemID then relevant=true;break end end;if relevant then break end end end
        if relevant then itemProperties[itemID]=nil;pendingItemInfo[itemID]=nil;if refreshIgnoredList then refreshIgnoredList() end;scheduleRebuild() end
    elseif event=="ADDON_LOADED" and name==addonName then DB=ns.MergeDefaults(ClickablesDB);ClickablesDB=DB;position();options();scheduleRebuild()
    elseif event=="PLAYER_REGEN_ENABLED" then scheduleRebuild()
    elseif event=="UNIT_AURA" and name=="player" then scheduleRebuild()
    elseif event=="QUEST_LOG_UPDATE" or event=="QUEST_ACCEPTED" or event=="QUEST_REMOVED" then ns.MarkQuestLogReady(questLogState);scheduleRebuild()
    elseif event=="BAG_UPDATE_DELAYED" then
        scheduleRebuild()
    elseif event=="PLAYER_EQUIPMENT_CHANGED" then scheduleRebuild()
    elseif event=="UNIT_INVENTORY_CHANGED" and name=="player" then scheduleRebuild()
    elseif event=="PLAYER_TALENT_UPDATE" or event=="CHARACTER_POINTS_CHANGED" or event=="PLAYER_LEVEL_UP" then scheduleRebuild()
    elseif event=="PLAYER_ENTERING_WORLD" then
        wipe(tooltipRetries);scheduleRebuild()
    end
end))
