return function(ns,test)
 local function mockClient(saved,bags,tooltipBySlot,config)
  config=config or {}
  local timers,frames={},{}
  local client={bags=bags or {[0]={{itemID=5523,stackCount=1}}},tooltipBySlot=tooltipBySlot or {},tooltipFrames=0,scanCalls=0,combat=false,alt=false,keyDown=false,now=10,level=config.level or 60,printed={},auras=config.auras or {},questInfo=config.questInfo or {},onQuest=config.onQuest or {},completed=config.completed or {},talentPoints=config.talentPoints or {0,0,0},className=config.className or "WARRIOR",localizedClass=config.localizedClass or "Warrior",classIDs=config.classIDs or {},mainHandID=config.mainHandID,enchantActive=config.enchantActive or false,enchantMS=config.enchantMS or 0,weaponSubclass=config.weaponSubclass or 7,weaponRole=config.weaponRole or "auto"}
  local function itemClass(id)if config.unknownClassIDs and config.unknownClassIDs[id] then return nil end;return client.classIDs[id] or 0 end
  client.names={}
  for itemID,data in pairs(ns.ScrollItemIDs)do client.names[itemID]=data.name:gsub(" I$","")end
  for itemID,data in pairs(ns.ElixirItemIDs)do client.names[itemID]=data.name end
  local env=setmetatable({},{__index=_G})
  env._G=env;env.unpack=unpack;env.ClickablesDB=saved;env.NUM_BAG_SLOTS=config.numBagSlots or 0
  if saved and config.weaponRole then saved.weaponRole=config.weaponRole end
  env.UIParent={GetWidth=function()return 800 end,GetHeight=function()return 600 end}
  env.GetTime=function()return client.now end
  env.GetCVar=function()return client.keyDown and "1" or "0" end
  env.GetCVarBool=function()return client.keyDown end
  env.IsAltKeyDown=function()return client.alt end
  env.InCombatLockdown=function()return client.combat end
  env.print=function(...)client.printed[#client.printed+1]=table.concat({...}," ")end
  env.wipe=function(t)for k in pairs(t)do t[k]=nil end end
  env.C_Timer={After=function(delay,fn)timers[#timers+1]={delay=delay,fn=fn} end}
  env.C_EventUtils={IsEventValid=function()return true end}
  env.C_Item={
   GetItemNameByID=function(id)return client.names and client.names[id] end,
   GetItemInfo=function(id)return client.names[id],nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,itemClass(id) end,
   GetItemInfoInstant=function(id)
    local classID=itemClass(id)
    return id,classID==0 and "Consumable" or "Item",classID==0 and "Food & Drink" or "Recipe",nil,nil,classID,id==client.mainHandID and client.weaponSubclass or 0
   end,
   RequestLoadItemDataByID=function(id)client.requested=client.requested or {};client.requested[id]=true end
  }
  env.GetItemInfo=nil;env.GetItemInfoInstant=nil
  env.Enum={ItemClass={Consumable=0,Recipe=9}}
  env.C_Container={
   GetContainerNumSlots=function(bag)return #(client.bags[bag] or {})end,
   GetContainerItemInfo=function(bag,slot)return client.bags[bag] and client.bags[bag][slot]end,
   GetContainerItemQuestInfo=function(bag,slot)return client.questInfo[bag] and client.questInfo[bag][slot] end,
   GetContainerItemLink=function()return nil end,
  }
  env.C_UnitAuras={GetAuraDataByIndex=function(unit,index)
   if unit~="player" then return nil end
   local aura=client.auras[index]
   if aura then return {name=aura.name,spellId=aura.spellID,icon=aura.icon}end
  end}
  env.C_QuestLog={IsOnQuest=function(questID)return client.onQuest[questID] or false end,IsQuestFlaggedCompleted=function(questID)return client.completed[questID] or false end}
  env.GetTalentTabInfo=function(tab)return "Tree "..tab,"icon",client.talentPoints[tab] or 0,"background" end
  env.UnitClass=function()return client.localizedClass,client.className end
  env.UnitLevel=function()return client.level end
  env.GetInventoryItemID=function(unit,slot)if unit=="player" and slot==16 then return client.mainHandID end end
  env.GetWeaponEnchantInfo=function()return client.enchantActive,client.enchantMS,0,false,0,0 end
  env.C_Item.GetItemIconByID=function()return 134400 end
  env.ITEM_OPENABLE="Right Click to Open";env.ITEM_STARTS_QUEST="This Item Begins a Quest";env.ITEM_LOCKED="Locked"
  env.SlashCmdList={};env.InterfaceOptions_AddCategory=function()end
  local function widget(kind,name)
   local obj={kind=kind,name=name,scripts={},attributes={},events={},clicks={},lines={},text="",shown=false}
   local methods={
    SetScript=function(self,key,fn)self.scripts[key]=fn end,
    RegisterEvent=function(self,event)self.events[event]=true end,
    RegisterForClicks=function(self,...)self.clicks={...}end,
    GetRegisteredClicks=function(self)return unpack(self.clicks)end,
    SetAttribute=function(self,key,value)self.attributes[key]=value end,
    GetAttribute=function(self,key)return self.attributes[key]end,
    SetText=function(self,value)self.text=value end,
    GetText=function(self)return self.text end,
    SetChecked=function(self,value)self.checked=value end,
    GetChecked=function(self)return self.checked end,
    Show=function(self)self.shown=true end,
    Hide=function(self)self.shown=false end,
    SetShown=function(self,value)self.shown=value end,
    GetWidth=function()return 420 end,
    GetHeight=function()return 320 end,
    GetPoint=function()return "CENTER",nil,"CENTER",0,-120 end,
    SetSize=function()end,SetMovable=function()end,EnableMouse=function()end,RegisterForDrag=function()end,
    SetBackdrop=function()end,SetBackdropColor=function()end,SetAllPoints=function()end,SetPoint=function()end,
    SetAlpha=function()end,SetScale=function()end,ClearAllPoints=function()end,StartMoving=function()end,
    StopMovingOrSizing=function()end,SetMinMaxValues=function()end,SetValueStep=function()end,SetValue=function()end,
    SetWidth=function()end,SetHeight=function()end,SetJustifyH=function()end,SetScrollChild=function()end,
    SetVerticalScroll=function()end,
    SetOwner=function()end,SetHyperlink=function()end,AddLine=function()end,
    SetTexture=function(self,value)self.texture=value end,
    CreateTexture=function(self) return widget("Texture") end,
    CreateFontString=function(self,_,_,template)
     local fs=widget("FontString");fs.template=template
     if template=="NumberFontNormal" then self.countWidget=fs end
     return fs
    end,
    NumLines=function(self)return #self.lines end,
    SetBagItem=function(self,bag,slot)
     client.scanCalls=client.scanCalls+1;self.lines={}
     local source=client.tooltipBySlot[bag] and client.tooltipBySlot[bag][slot] or {}
     for i,lineText in ipairs(source)do
      local line=env["ClickablesScanTooltipTextLeft"..i]
      if not line then line=widget("TooltipLine");env["ClickablesScanTooltipTextLeft"..i]=line end
      line.text=lineText;self.lines[i]=line
     end
    end,
   }
   setmetatable(obj,{__index=function(self,key)
    if methods[key]then return methods[key]end
     error("unknown mock widget method: "..tostring(key).." on "..tostring(self.kind),2)
   end})
   return obj
  end
  env.CreateFrame=function(kind,name,parent,template)
   local frame=widget(kind,name);frame.template=template;frames[#frames+1]=frame
   if kind=="GameTooltip"then client.tooltipFrames=client.tooltipFrames+1 end
   if kind=="CheckButton"or kind=="Slider"then frame.Text=widget("FontString")end
   if name then env[name]=frame end
   return frame
  end
  local core=assert(loadfile("ClickablesCore.lua"));setfenv(core,env);core("Clickables",ns)
  local chunk=assert(loadfile("Clickables.lua"));setfenv(chunk,env);chunk("Clickables",ns)
  client.frames=frames
  client.button=env.ClickablesButton
  for _,frame in ipairs(frames)do if frame.kind=="Frame"and frame.events.ADDON_LOADED then client.eventFrame=frame end end
  client.fire=function(self,event,...)
   assert(client.eventFrame and client.eventFrame.scripts.OnEvent,"addon event frame missing")
   client.eventFrame.scripts.OnEvent(client.eventFrame,event,...)
  end
  client.flush=function()
   while true do
    local pending,keep={},{}
    for _,timer in ipairs(timers)do if timer.delay<=1 then pending[#pending+1]=timer else keep[#keep+1]=timer end end
    timers=keep
    if #pending==0 then break end
    for _,timer in ipairs(pending)do timer.fn()end
   end
  end
  client.pendingLongTimers=function()local n=0;for _,timer in ipairs(timers)do if timer.delay>1 then n=n+1 end end;return n end
  client.runTimer=function(delay)
   for i,timer in ipairs(timers)do if timer.delay==delay then table.remove(timers,i);timer.fn();client.flush();return true end end
   return false
  end
  client.load=function()
   client:fire("ADDON_LOADED","Clickables");client.flush()
  end
  client.setCombat=function(value)client.combat=value end
  client.frames=frames
  return client,env
 end

 test("clickable key binding uses once for either CVar setting and mouse click uses once",function()
  for _,keyDown in ipairs({false,true})do
   local c=mockClient(nil,{[0]={{itemID=5523,stackCount=1},{itemID=5524,stackCount=1}}});c:load()
   assert(table.concat(c.button.clicks,",")=="AnyUp,AnyDown")
   assert(c.button:GetAttribute("type1")=="item"and c.button:GetAttribute("item1")=="item:5523", "button item="..tostring(c.button:GetAttribute("item1")).." errors="..table.concat(c.printed," | "))
   assert(c.button:GetAttribute("type")==nil and c.button:GetAttribute("type2")==nil and c.button:GetAttribute("item2")==nil)
   c.keyDown=keyDown
   local keyUses=0
   for _,down in ipairs({true,false})do
    local phase=down and "AnyDown" or "AnyUp"
    local registered=false;for _,click in ipairs(c.button.clicks)do if click==phase then registered=true end end
    if registered and down==keyDown and c.button:GetAttribute("type1")=="item" then keyUses=keyUses+1 end
   end
   assert(keyUses==1,"a CLICK binding press must dispatch its configured key phase once")
   local mouseUses=0
   for _,down in ipairs({true,false})do
    local phase=down and "AnyDown" or "AnyUp"
    local registered=false;for _,click in ipairs(c.button.clicks)do if click==phase then registered=true end end
    if registered and not down and c.button:GetAttribute("type1")=="item" then mouseUses=mouseUses+1 end
   end
   assert(mouseUses==1,"a mouse click must use once on release")
  end
 end)
 test("ignore binding ignores only shown item once and never uses it",function()
  for _,keyDown in ipairs({false,true})do
   local c,env=mockClient(nil,{[0]={{itemID=5523,stackCount=1},{itemID=5524,stackCount=1}}});c:load();c.keyDown=keyDown
   local binding=env.ClickablesIgnoreButton
   assert(binding and table.concat(binding.clicks,",")=="AnyUp,AnyDown")
   for _,down in ipairs({true,false})do binding.scripts.PreClick(binding,"LeftButton",down) end
   local ignoredCount=0;for _,id in ipairs({5523,5524})do if env.ClickablesDB.ignored[id]then ignoredCount=ignoredCount+1 end end
   assert(ignoredCount==1 and env.ClickablesDB.ignored[5523]and not env.ClickablesDB.ignored[5524],"ignore binding must ignore only the displayed item once")
   assert(c.button:GetAttribute("item1")=="item:5524","ignore binding should advance the displayed item")
   assert(binding:GetAttribute("type1")==nil and binding:GetAttribute("type")==nil,"ignore target must not have a secure item action")
  end
 end)
 test("ignore binding does nothing in combat",function()
  local c,env=mockClient(nil,{[0]={{itemID=5523,stackCount=1},{itemID=5524,stackCount=1}}});c:load()
  c.combat=true;local binding=env.ClickablesIgnoreButton
  binding.scripts.PreClick(binding,"LeftButton",true);binding.scripts.PreClick(binding,"LeftButton",false)
  assert(not env.ClickablesDB.ignored[5523] and not env.ClickablesDB.ignored[5524])
 end)
 test("Alt right-click keeps toggling only the shown item once",function()
  for _,keyDown in ipairs({false,true})do
   local c,env=mockClient(nil,{[0]={{itemID=5523,stackCount=1},{itemID=5524,stackCount=1}}});c:load()
   c.alt=true;c.keyDown=keyDown
   for _,down in ipairs({true,false})do c.button.scripts.PreClick(c.button,"RightButton",down) end
   assert(env.ClickablesDB.ignored[5523] and not env.ClickablesDB.ignored[5524],"Alt+right-click must still ignore the displayed item once")
   c.combat=true
   for _,down in ipairs({true,false})do c.button.scripts.PreClick(c.button,"RightButton",down) end
   assert(env.ClickablesDB.ignored[5523] and not env.ClickablesDB.ignored[5524],"Alt+right-click must remain blocked in combat")
  end
 end)

 test("priority setting controls mixed-kind rebuild order",function()
  local c=mockClient({priority={"food","quest","openable","elixir","scroll"}},
   {[0]={{itemID=2454,stackCount=1},{itemID=2888,stackCount=1}}},
   {[0]={[2]={"Use: Eat to become Well Fed and gain 1 Strength for 15 min."}}})
  c:load();assert(c.button:GetAttribute("item1")=="item:2888","saved priority should put food before elixir")
 end)

 test("recipe tooltip cannot become food and Blood Sausage remains eligible",function()
  local c,env=mockClient(nil,{[0]={{itemID=3679,stackCount=1},{itemID=3220,stackCount=1}}},
   {[0]={[1]={"Use: Eat to become Well Fed and gain 3 Strength for 15 min."},[2]={"Use: Eat to become Well Fed and gain 2 Strength for 15 min."}}},
   {classIDs={[3679]=9,[3220]=0}})
  c:load()
  assert(env.GetItemInfo==nil and env.GetItemInfoInstant==nil,"Forever mock should expose class APIs only on C_Item")
  assert(c.button:GetAttribute("item1")=="item:3220","Blood Sausage should win while recipe is excluded")
  c.bags[0][3]={itemID=100001,stackCount=1};c.bags[0][4]={itemID=5758,stackCount=1}
  c.bags[0][5]={itemID=6948,stackCount=1};c.bags[0][6]={itemID=2454,stackCount=1}
  c.classIDs[100001]=4;c.classIDs[5758]=1;c.classIDs[6948]=0;c.classIDs[2454]=0
  c.tooltipBySlot[0][3]={"Equip: Increases Strength by 7."}
  c.tooltipBySlot[0][5]={"Use: Returns you to your home."}
  c.tooltipBySlot[0][6]={"Use: Increases Strength by 5."}
  c.names[3679]="Recipe: Blood Sausage"
  env.SlashCmdList.CLICKABLES("debug");c:fire("BAG_UPDATE_DELAYED");c:flush()
  local found,unexpectedSkipped= false,{}
  for _,line in ipairs(c.printed)do
   if line:find("Clickables Recipe: Blood Sausage (3679): skipped, recipe",1,true) then found=true end
   if line:find("skipped",1,true) and (line:find("100001",1,true) or line:find("5758",1,true) or line:find("6948",1,true) or line:find("2454",1,true)) then unexpectedSkipped[#unexpectedSkipped+1]=line end
  end
  assert(found,"debug should report recipe exclusion")
  assert(#unexpectedSkipped==0,"gear and openable lockbox should not produce skipped lines: "..table.concat(unexpectedSkipped," | "))

  local unknown,unknownEnv=mockClient(nil,{[0]={{itemID=3679,stackCount=1},{itemID=3220,stackCount=1}}},
   {[0]={[1]={"Use: Eat to become Well Fed and gain 3 Strength for 15 min."},[2]={"Use: Eat to become Well Fed and gain 2 Strength for 15 min."}}},
   {unknownClassIDs={[3679]=true}})
  unknown.names[3679]="Recipe: Blood Sausage"
  unknown:load()
  assert(unknown.button:GetAttribute("item1")=="item:3220","unknown-class recipe name should be excluded while Blood Sausage remains eligible")
  assert(unknownEnv.GetItemInfo==nil and unknownEnv.GetItemInfoInstant==nil)
 end)

 test("recipe tooltip cannot enter elixir or scroll candidates",function()
  local c=mockClient(nil,{[0]={{itemID=2454,stackCount=1},{itemID=954,stackCount=1}}},
   {[0]={[1]={"Use: Teaches Elixir of Lion's Strength. Use: Increases Strength by 5."},[2]={"Use: Teaches Scroll of Strength I. Increases Strength by 5."}}},
   {classIDs={[2454]=9,[954]=9}})
  c:load()
  assert(c.button:GetAttribute("item1")==nil,"recipe must not enter elixir or scroll candidates")
 end)

 test("ignored food and scroll items are skipped by rebuild",function()
  for _,itemID in ipairs({2888,954})do
   local c=mockClient({ignored={[itemID]=true}}, {[0]={{itemID=itemID,stackCount=1}}},
    {[0]={[1]={"Use: Eat to become Well Fed and gain 1 Strength for 15 min."}}})
   c:load();assert(c.button:GetAttribute("item1")==nil,"ignored item must not enter queue: "..itemID)
  end
 end)

 test("event bursts coalesce; combat updates count and regen rebuilds once",function()
  local c=mockClient();c:load();local baseline=c.scanCalls
  for i=1,25 do
   if i%4==0 then c:fire("UNIT_AURA","player")
   elseif i%4==1 then c:fire("QUEST_LOG_UPDATE")
   elseif i%4==2 then c:fire("QUEST_ACCEPTED",1)
   else c:fire("BAG_UPDATE_DELAYED")end
  end
  c:flush();assert(c.scanCalls==baseline+1,"25 refresh events should rebuild once baseline="..baseline.." actual="..c.scanCalls)
  baseline=c.scanCalls;c.combat=true;c.bags[0][1].stackCount=7
  for i=1,25 do c:fire(i%2==0 and "BAG_UPDATE_DELAYED"or "UNIT_AURA","player")end
  c:flush();assert(c.scanCalls==baseline,"combat must not rebuild")
  assert(c.button.count.text==7,"combat count should update live after the event burst")
  c.combat=false;c:fire("PLAYER_REGEN_ENABLED");c:flush();assert(c.scanCalls==baseline+1)
  baseline=c.scanCalls;c:fire("BAG_UPDATE_DELAYED");c.combat=true;c:flush()
  assert(c.scanCalls==baseline,"queued timer must respect combat lockdown")
  c.combat=false;c:fire("PLAYER_REGEN_ENABLED");c:flush();assert(c.scanCalls==baseline+1)
 end)

 test("item info refreshes only carried or pending item IDs",function()
  local c=mockClient();c:load();local baseline=c.scanCalls
  c:fire("GET_ITEM_INFO_RECEIVED",99999,true);c:flush();assert(c.scanCalls==baseline,"unrelated item must not rebuild")
  c:fire("GET_ITEM_INFO_RECEIVED",5523,true);c:flush();assert(c.scanCalls==baseline+1,"carried item should rebuild")
  local pending,env=mockClient({ignored={[999]=true}});pending:load();baseline=pending.scanCalls
  assert(pending.requested and pending.requested[999],"ignored list item load should be pending")
  pending:fire("GET_ITEM_INFO_RECEIVED",999,true);pending:flush();assert(pending.scanCalls==baseline+1,"pending item should rebuild")
 end)

 test("repeated scans reuse one tooltip and read picked lockboxes by bag slot",function()
  local c=mockClient(nil,{[0]={{itemID=5758,stackCount=1}}},{[0]={[1]={"Locked"}}});c:load()
  assert(c.tooltipFrames==1 and c.button:GetAttribute("item1")==nil,"locked box should be skipped")
  c.tooltipBySlot[0][1]={};c:fire("BAG_UPDATE_DELAYED");c:flush()
  assert(c.button:GetAttribute("item1")=="item:5758","picked box should not inherit the locked tooltip")
  c.tooltipBySlot[0][1]={"Locked"};c:fire("BAG_UPDATE_DELAYED");c:flush()
  assert(c.button:GetAttribute("item1")==nil,"locked box should be skipped on a cached item scan")
  for i=1,5 do c:fire("BAG_UPDATE_DELAYED");c:flush()end
  assert(c.tooltipFrames==1,"only one scan tooltip frame may be created")
 end)

 test("v1.2.0 saved settings migrate without losing user values",function()
  local oldIgnore={[12345]=true};local saved={ignored=oldIgnore,point="TOPLEFT",x=45,y=67,scale=1.6}
  local c,env=mockClient(saved);c:load()
  assert(env.ClickablesDB.ignored==oldIgnore and env.ClickablesDB.ignored[12345])
  assert(env.ClickablesDB.point=="TOPLEFT"and env.ClickablesDB.x==45 and env.ClickablesDB.y==67 and env.ClickablesDB.scale==1.6)
  assert(env.ClickablesDB.settingsVersion==2 and #env.ClickablesDB.priority==6)
  assert(table.concat(env.ClickablesDB.priority,",")=="quest,openable,elixir,scroll,food,weapon")
 end)

 test("rebuild deduplicates a three-slot item ID and keeps the summed count",function()
  local c=mockClient(nil,{[0]={{itemID=5523,stackCount=1},{itemID=5523,stackCount=1},{itemID=5523,stackCount=1}}});c:load()
  assert(c.button:GetAttribute("item1")=="item:5523","deduplicated current item should remain selectable")
  assert(c.button.count.text==3,"dedupe real rebuild should report total count 3")
  assert(c.button.remain.text=="","duplicate stacks must not add queued actions")
 end)

 test("rebuild chooses highest carried scroll and suppresses buffed rank IV by ID",function()
  local c=mockClient(nil,{[0]={{itemID=954,stackCount=1},{itemID=2289,stackCount=1}}});c:load()
  assert(c.button:GetAttribute("item1")=="item:2289","Rank I should be hidden when only Rank II is also carried")
  assert(c.button.remain.text=="","only Rank II should remain queued")
  local buffed=mockClient(nil,{[0]={{itemID=10309,stackCount=1}}},nil,{auras={{name="Agility",spellID=12174}}});buffed:load()
  assert(buffed.button:GetAttribute("item1")==nil,"Rank IV agility aura should suppress Scroll of Agility IV by spell ID")
 end)

 test("Alt right-click during combat does not change ignore list",function()
  local c,env=mockClient(nil,{[0]={{itemID=5523,stackCount=1},{itemID=5524,stackCount=1}}});c:load()
  c.combat=true;c.alt=true;c.keyDown=true;c.button.scripts.PreClick(c.button,"RightButton",true)
  assert(not env.ClickablesDB.ignored[5523] and not env.ClickablesDB.ignored[5524])
 end)

 test("non-player UNIT_AURA does not schedule rebuild",function()
  local c=mockClient();c:load();local baseline=c.scanCalls
  c:fire("UNIT_AURA","target");c:flush();assert(c.scanCalls==baseline)
 end)

 test("debug output omits secure attributes and count hides one",function()
  local c,env=mockClient();c:load()
  assert(c.button.count.text=="")
  env.SlashCmdList.CLICKABLES("debug")
  for _,line in ipairs(c.printed)do assert(not line:find("type1=",1,true) and not line:find("item1=",1,true),"debug must omit plain secure attributes") end
 end)

 test("mock widgets reject unknown API methods",function()
  local c=mockClient();local ok,err=pcall(function()c.button.SetWidht(c.button,10)end)
  assert(not ok and tostring(err):find("unknown mock widget method",1,true))
 end)

 test("errors clear slash command empties the error history",function()
  local c,env=mockClient(nil,{[0]={{itemID=5523,stackCount=1}}});c:load();c.alt=true;c.keyDown=true
  local original=env.C_Item.GetItemNameByID;env.C_Item.GetItemNameByID=function()error("lookup failure")end
  c.button.scripts.PreClick(c.button,"RightButton",true);env.C_Item.GetItemNameByID=original
  env.SlashCmdList.CLICKABLES("errors clear")
  local before=#c.printed;env.SlashCmdList.CLICKABLES("errors");assert(#c.printed==before,"cleared errors should print nothing")
 end)

 test("rebuild suppresses matching elixir spell ID but ignores unrelated intellect and fortitude buffs",function()
  local unrelated=mockClient(nil,{[0]={{itemID=2454,stackCount=1}}},nil,{auras={{name="Arcane Intellect",spellID=1459},{name="Fortitude",spellID=3593}}});unrelated:load()
  assert(unrelated.button:GetAttribute("item1")=="item:2454","unrelated buffs must not suppress Lion's Strength")
  local matching=mockClient(nil,{[0]={{itemID=2454,stackCount=1}}},nil,{auras={{name="Lion's Strength",spellID=2367}}});matching:load()
  assert(matching.button:GetAttribute("item1")==nil,"matching elixir buff ID should suppress the item; got="..tostring(matching.button:GetAttribute("item1")))
 end)

 test("rebuild skips quest starters already active or completed",function()
  local tooltip={[0]={[1]={"This Item Begins a Quest"}}}
  local cases={
   {"active item flag",{questInfo={[0]={[1]={isQuestItem=true,questID=41,isActive=true}}}},nil},
   {"quest already active",{questInfo={[0]={[1]={isQuestItem=true,questID=41,isActive=false}}},onQuest={[41]=true}},nil},
   {"completed quest",{questInfo={[0]={[1]={isQuestItem=true,questID=41,isActive=false}}},completed={[41]=true}},nil},
  }
  for _,case in ipairs(cases)do
   local c=mockClient(nil,{[0]={{itemID=18000,stackCount=1}}},tooltip,case[2]);c:load()
   c:fire("QUEST_LOG_UPDATE");c:flush()
   assert(c.button:GetAttribute("item1")==nil,case[1].." quest starter should be skipped")
  end
 end)

 test("rebuild skips buff food while Well Fed or eating aura is active",function()
  for _,aura in ipairs({{name="Well Fed",spellID=19705},{name="Food",icon=133950}})do
   local c=mockClient(nil,{[0]={{itemID=2888,stackCount=1}}},nil,{auras={aura}});c:load()
   assert(c.button:GetAttribute("item1")==nil,"active food aura must suppress food")
  end
 end)

 test("Forever XP food ranks useful meals first and offers off-stat fallback",function()
  local xp="Use: If you spend at least 10 sec eating, you will become well fed and gain 1 Intellect for 15 min. Additionally, experience gained from kills is increased by 5%."
  local ap="Use: If you spend at least 10 sec eating, you will become well fed and gain 2 Attack Power for 15 min. Additionally, experience gained from kills is increased by 5%."
  local stew,env=mockClient(nil,{[0]={{itemID=5477,stackCount=1},{itemID=6290,stackCount=1}}},{[0]={[1]={xp},[2]={ap}}},{className="WARLOCK",localizedClass="Warlock"})
  stew:load();assert(stew.button:GetAttribute("item1")=="item:5477","useful Intellect food must beat off-stat XP food")
  local only=mockClient(nil,{[0]={{itemID=6290,stackCount=1}}},{[0]={[1]={ap}}},{className="WARLOCK",localizedClass="Warlock"})
  only:load();assert(only.button:GetAttribute("item1")=="item:6290","XP food should remain as a tier 2 fallback")
  local warrior=mockClient(nil,{[0]={{itemID=5477,stackCount=1},{itemID=6290,stackCount=1}}},{[0]={[1]={xp},[2]={ap}}},{className="WARRIOR",localizedClass="Warrior"})
  warrior:load();assert(warrior.button:GetAttribute("item1")=="item:6290","Attack Power food should be useful to warriors")
  assert(env.ClickablesDB~=nil)
 end)

 test("Rainbow Fin Albacore beats melee food for warlock; warrior keeps Mackerel",function()
  local albacore="Use: Eat to become Well Fed and gain 1 Spell Damage for 15 min. Additionally, experience gained from kills is increased by 5%."
  local mackerel="Use: Eat to become Well Fed and gain 1 Attack Power for 15 min. Additionally, experience gained from kills is increased by 5%."
  local warlock,warlockEnv=mockClient(nil,{[0]={{itemID=5095,stackCount=1},{itemID=787,stackCount=1},{itemID=6290,stackCount=1}}},{[0]={[1]={albacore}}},{className="WARLOCK",localizedClass="Warlock"})
  warlock:load();assert(warlock.button:GetAttribute("item1")=="item:5095","Spell Damage Albacore should be useful tier 1 over Mackerel and Smallfish")
  warlockEnv.SlashCmdList.CLICKABLES("debug")
  local tierOne=false;for _,line in ipairs(warlock.printed)do if line:find("5095",1,true) and line:find("tier 1",1,true)then tierOne=true end end
  assert(tierOne,"Albacore must be explicitly ranked tier 1")
  local warrior=mockClient(nil,{[0]={{itemID=5095,stackCount=1},{itemID=787,stackCount=1}}},{[0]={[1]={albacore},[2]={mackerel}}},{className="WARRIOR",localizedClass="Warrior"})
  warrior:load();assert(warrior.button:GetAttribute("item1")=="item:787","Warrior should prefer Attack Power Mackerel")
 end)

 test("priest values healing food and unknown Well Fed food stays tier 2 with raw phrase",function()
  local healing="Use: Eat to become Well Fed and gain 1 Healing for 15 min."
  local priest=mockClient(nil,{[0]={{itemID=17197,stackCount=1},{itemID=5527,stackCount=1}}},{[0]={[1]={"Use: Eat to become Well Fed and gain 2 Strength for 15 min."},[2]={healing}}},{className="PRIEST",localizedClass="Priest"})
  priest:load();assert(priest.button:GetAttribute("item1")=="item:5527","Priest should choose healing food")
  local unknown,env=mockClient(nil,{[0]={{itemID=77777,stackCount=1}}},{[0]={[1]={"Use: Eat to become Well Fed and gain 7 Nature Resistance for 15 min."}}},{className="WARLOCK",localizedClass="Warlock"})
  unknown:load();assert(unknown.button:GetAttribute("item1")=="item:77777","unknown Well Fed stat should remain eligible")
  env.SlashCmdList.CLICKABLES("debug")
  local found=false
  for _,line in ipairs(unknown.printed)do if line:find("tier 2",1,true) and line:find("unknown stat phrase: nature resistance",1,true)then found=true end end
  assert(found,"unknown tier 2 Well Fed food should log its raw stat phrase")
 end)

 test("food elixir and scroll above player level are skipped with debug reason",function()
  local cases={
   {id=2888,name="food",use="Use: Eat to become Well Fed and gain 1 Strength for 15 min."},
   {id=2454,name="elixir",use="Use: Increases Strength by 5."},
   {id=954,name="scroll",use="Use: Increases Strength by 5."},
  }
  for _,case in ipairs(cases)do
   local c,env=mockClient(nil,{[0]={{itemID=case.id,stackCount=1}}},{[0]={[1]={case.use,"Requires Level 50"}}},{className="WARRIOR",localizedClass="Warrior",level=20})
   c:load();assert(c.button:GetAttribute("item1")==nil,case.name.." above-level requirement must be skipped")
   env.SlashCmdList.CLICKABLES("debug")
   local found=false;for _,line in ipairs(c.printed)do if line:find("level 50 required",1,true) and line:find("Clickables "..case.name,1,true)then found=true end end
   assert(found,case.name.." debug should state level 50 required")
  end
  local allowed=mockClient(nil,{[0]={{itemID=2888,stackCount=1}}},{[0]={[1]={"Use: Eat to become Well Fed and gain 1 Strength for 15 min.","Requires Level 20"}}},{level=20})
  allowed:load();assert(allowed.button:GetAttribute("item1")=="item:2888","requirement equal to player level should be allowed")
  local leveling=mockClient(nil,{[0]={{itemID=2888,stackCount=1}}},{[0]={[1]={"Use: Eat to become Well Fed and gain 1 Strength for 15 min.","Requires Level 30"}}},{level=20})
  leveling:load();assert(leveling.button:GetAttribute("item1")==nil)
  assert(leveling.eventFrame.events.PLAYER_LEVEL_UP and not leveling.eventFrame.events.BANKFRAME_OPENED and not leveling.eventFrame.events.BANKFRAME_CLOSED)
  leveling.level=30;leveling:fire("PLAYER_LEVEL_UP");leveling:flush()
  assert(leveling.button:GetAttribute("item1")=="item:2888","level-up should refresh newly eligible food")
 end)

 test("duplicate food stacks choose smallest carried stack then bag and slot",function()
  local use="Use: Eat to become Well Fed and gain 1 Strength for 15 min."
  local c,env=mockClient(nil,{[0]={{itemID=2888,stackCount=4},{itemID=2888,stackCount=2}},[1]={{itemID=2888,stackCount=2}}},{[0]={[1]={use},[2]={use}},[1]={[1]={use}}},{numBagSlots=1})
  c:load();env.SlashCmdList.CLICKABLES("debug")
  local selected
  for _,line in ipairs(c.printed)do if line:find("2888",1,true) and line:find("selected",1,true)then selected=line end end
  assert(selected and selected:find("2888 at 0 2",1,true),"equal smallest stacks should select the lower bag then slot: "..table.concat(c.printed," | "))
  local bankOnly=mockClient(nil,{[-1]={{itemID=2888,stackCount=1}}},{[-1]={[1]={use}}})
  bankOnly:load();assert(bankOnly.button:GetAttribute("item1")==nil,"bank items must not be scanned into the usable queue")
 end)

 test("food debug combines scan and selection into one line per stack",function()
  local use="Use: Eat to become Well Fed and gain 1 Strength for 15 min."
  local c,env=mockClient(nil,{[0]={{itemID=2888,stackCount=1},{itemID=5477,stackCount=1}}},{[0]={[1]={use},[2]={"Use: Eat to become Well Fed and gain 1 Intellect for 15 min."}}},{className="MAGE",localizedClass="Mage"})
  c:load();env.SlashCmdList.CLICKABLES("debug")
  local lines={};for _,line in ipairs(c.printed)do if line:find("Clickables food",1,true)then lines[#lines+1]=line end end
  assert(#lines==2,"each food stack should have exactly one debug line")
  local selected=0;for _,line in ipairs(lines)do if line:find("selected",1,true)then selected=selected+1 end end
  assert(selected==1,"the selected result should be included on its scan line")
 end)

 test("debug toggle dumps immediately, identical scans stay quiet, changed scans dump again",function()
  local use="Use: If you spend at least 10 sec eating, you will become well fed and gain 1 Strength for 15 min. Additionally, experience gained from kills is increased by 5%."
  local c,env=mockClient(nil,{[0]={{itemID=2888,stackCount=1},{itemID=954,stackCount=1},{itemID=2454,stackCount=1}}},{[0]={[1]={use}}});c:load()
  local start=#c.printed;env.SlashCmdList.CLICKABLES("debug")
  local first,firstScroll,firstElixir=0,0,0
  for i=start+1,#c.printed do local line=c.printed[i];if line:find("Clickables food",1,true)then first=first+1 elseif line:find("Clickables scroll",1,true)then firstScroll=firstScroll+1 elseif line:find("Clickables elixir",1,true)then firstElixir=firstElixir+1 end end
  assert(first>0 and firstScroll>0 and firstElixir>0,"enabling debug should dump all categories without a bag event")
  c:fire("BAG_UPDATE_DELAYED");c:flush()
  local totalFood,totalOther=0,0;for _,line in ipairs(c.printed)do if line:find("Clickables food",1,true)then totalFood=totalFood+1 elseif line:find("Clickables scroll",1,true)or line:find("Clickables elixir",1,true)then totalOther=totalOther+1 end end
  assert(totalFood==first and totalOther==firstScroll+firstElixir,"identical result should not repeat category diagnostics")
  c.bags[0][1].stackCount=2;c:fire("BAG_UPDATE_DELAYED");c:flush()
  local changedFood,changedScroll,changedElixir=0,0,0
  for _,line in ipairs(c.printed)do if line:find("Clickables food",1,true)then changedFood=changedFood+1 elseif line:find("Clickables scroll",1,true)then changedScroll=changedScroll+1 elseif line:find("Clickables elixir",1,true)then changedElixir=changedElixir+1 end end
  assert(changedFood>totalFood and changedScroll>firstScroll and changedElixir>firstElixir,"changed queue should print every category again")
 end)

 test("class-filtered non-XP food reports its skip reason",function()
  local use="Use: Eat to become Well Fed and gain 2 Attack Power for 15 min."
  local c,env=mockClient(nil,{[0]={{itemID=5477,stackCount=1}}},{[0]={[1]={use}}},{className="WARLOCK",localizedClass="Warlock"});c:load()
  assert(c.button:GetAttribute("item1")==nil,"non-XP food with a useless stat should stay filtered")
  env.SlashCmdList.CLICKABLES("debug")
  local found=false
  for _,line in ipairs(c.printed)do if line:find("tier 2",1,true) and line:find("class filter",1,true)then found=true end end
  assert(found,"full debug dump should include class-filter skip reason and food tier")
 end)

 test("itemID fallback XP food queues Smallfish for a warlock",function()
  local c,env=mockClient(nil,{[0]={{itemID=6290,stackCount=1}}},nil,{className="WARLOCK",localizedClass="Warlock"});c:load()
  assert(c.button:GetAttribute("item1")=="item:6290","fallback-only Smallfish should remain eligible at tier 2")
  env.SlashCmdList.CLICKABLES("debug")
  local found=false
  for _,line in ipairs(c.printed)do
   if line:find("tier 2 (xp, off-stat)",1,true) and line:find("source itemID fallback",1,true)then found=true end
  end
  assert(found,"debug should identify the fallback XP tier and source")
 end)

 test("empty consumable tooltip is retried and later parsed",function()
  local c,env=mockClient(nil,{[0]={{itemID=6290,stackCount=1}}},{[0]={[1]={}}},{className="WARLOCK",localizedClass="Warlock"});c:load()
  assert(c.button:GetAttribute("item1")=="item:6290","XP itemID fallback should cover the initially empty tooltip")
  env.SlashCmdList.CLICKABLES("debug")
  c.tooltipBySlot[0][1]={"Use: Eat to become well fed and gain 5 Attack Power for 15 min. Additionally, experience gained from kills is increased by 5%."}
  c:fire("BAG_UPDATE_DELAYED");c:flush()
  local found=false
  for _,line in ipairs(c.printed)do
   if line:find("source tooltip",1,true) and line:find("Eat to become well fed and gain 5 Attack Power",1,true)then found=true end
  end
  assert(found,"a later tooltip scan should parse the fresh Use text and report its source")
 end)

 test("incomplete catfish tooltip is not cached and retry finds it without item-info event",function()
  local partial={"Bristle Whisker Catfish","Item Level 25","Requires Level 15"}
  local full={"Bristle Whisker Catfish","Item Level 25","Requires Level 15","Use: If you spend at least 10 sec eating, you will become well fed and gain 8 Fishing Skill for 15 min. Additionally, experience gained from kills is increased by 5%."}
  local hog="Use: Eat to become Well Fed and gain 2 Strength for 15 min."
  local c,env=mockClient(nil,{[0]={{itemID=4593,stackCount=1},{itemID=3771,stackCount=1}}},{[0]={[1]=partial,[2]={hog}}},{className="WARLOCK",localizedClass="Warlock",level=31})
  c.names[4593]="Bristle Whisker Catfish";c.names[3771]="Wild Hog Shank";c:load()
  assert(c.button:GetAttribute("item1")~="item:4593","incomplete food must not be classified from partial item info")
  env.SlashCmdList.CLICKABLES("debug")
  local incompleteLines=0
  for _,line in ipairs(c.printed)do if line:find("4593",1,true) and line:find("tooltip incomplete, retrying",1,true)then incompleteLines=incompleteLines+1 end end
  assert(incompleteLines==1,"incomplete item should produce one explicit debug line")
  assert(c.pendingLongTimers()==1,"an incomplete item should have one deduplicated retry timer")
  c.tooltipBySlot[0][1]=full
  assert(c.runTimer(1.5),"retry timer should fire after 1.5 seconds")
  assert(c.button:GetAttribute("item1")=="item:4593","retry scan should show catfish after the tooltip finishes loading without GET_ITEM_INFO_RECEIVED")
 end)

 test("incomplete tooltip retries stop after the maximum attempts",function()
  local c,env=mockClient(nil,{[0]={{itemID=4593,stackCount=1}}},{[0]={[1]={"Bristle Whisker Catfish","Item Level 25","Requires Level 15"}}},{className="WARLOCK",localizedClass="Warlock",level=31})
  c.names[4593]="Bristle Whisker Catfish";c:load();env.SlashCmdList.CLICKABLES("debug")
  for attempt=1,3 do assert(c.runTimer(1.5),"retry timer "..attempt.." should be scheduled") end
  assert(c.pendingLongTimers()==0,"retry must give up after three attempts")
  assert(not c.runTimer(1.5),"a permanently incomplete tooltip must not loop")
 end)

 test("food debug only says selected when food is the button item",function()
  local c,env=mockClient(nil,{[0]={{itemID=2888,stackCount=1},{itemID=954,stackCount=1}}},{[0]={[1]={"Use: Eat to become Well Fed and gain 1 Strength for 15 min."},[2]={"Use: Increases Strength by 5."}}})
  c:load();env.SlashCmdList.CLICKABLES("debug")
  local line
  for _,entry in ipairs(c.printed)do if entry:find("Clickables food",1,true)and entry:find("2888",1,true)then line=entry end end
  assert(c.button:GetAttribute("item1")=="item:954","scroll should remain ahead of food in category order")
  assert(line and line:find("best food (button shows Scroll of Strength)",1,true),"food should identify the actual button item")
  assert(not line:find(", selected",1,true),"food must not be labeled selected when it is not on the button")
 end)

 test("both talent-change events rebuild and rerank hybrid scrolls",function()
  local c=mockClient(nil,{[0]={{itemID=954,stackCount=1},{itemID=955,stackCount=1}}},nil,{className="PALADIN",localizedClass="Paladin",talentPoints={0,5,0}});c:load()
  assert(c.button:GetAttribute("item1")=="item:954","melee spec should queue Strength")
  assert(c.eventFrame.events.PLAYER_TALENT_UPDATE and c.eventFrame.events.CHARACTER_POINTS_CHANGED)
  c.talentPoints={5,0,0};local before=c.scanCalls;c:fire("PLAYER_TALENT_UPDATE");c:flush()
  assert(c.scanCalls==before+2 and c.button:GetAttribute("item1")=="item:955","talent update should queue Intellect for caster spec")
  c.talentPoints={0,5,0};before=c.scanCalls;c:fire("CHARACTER_POINTS_CHANGED");c:flush()
  assert(c.scanCalls==before+2 and c.button:GetAttribute("item1")=="item:954","character points change should restore melee ranking")
 end)

 test("slash clear requires a second call within five seconds",function()
  local c,env=mockClient({ignored={[5523]=true}});c:load()
  env.SlashCmdList.CLICKABLES("clear");assert(env.ClickablesDB.ignored[5523])
  c.now=14.9;env.SlashCmdList.CLICKABLES("clear");assert(next(env.ClickablesDB.ignored)==nil,"second clear within five seconds should empty the ignore list")
  env.ClickablesDB.ignored[5523]=true;c.now=20;env.SlashCmdList.CLICKABLES("clear")
  c.now=25.1;env.SlashCmdList.CLICKABLES("clear");assert(env.ClickablesDB.ignored[5523],"an expired confirmation must only arm a new window")
 end)

 test("weapon imbues skip an already enchanted main hand",function()
  local c=mockClient(nil,{[0]={{itemID=12404,stackCount=1}}},nil,{mainHandID=90001,weaponSubclass=7,enchantActive=true});c:load()
  assert(c.button:GetAttribute("item1")==nil)
 end)
 test("weapon imbues match sharp stones to edged and weightstones to blunt weapons",function()
  local c=mockClient(nil,{[0]={{itemID=12404,stackCount=1},{itemID=12643,stackCount=1}}},nil,{mainHandID=90001,weaponSubclass=4});c:load()
  assert(c.button:GetAttribute("item1")=="item:12643","mace should select dense weightstone")
  c.weaponSubclass=7;c:fire("PLAYER_EQUIPMENT_CHANGED");c:flush()
  assert(c.button:GetAttribute("item1")=="item:12404","sword should select dense sharpening stone")
 end)
 test("caster prefers the highest-tier carried oil",function()
  local c=mockClient(nil,{[0]={{itemID=20744,stackCount=1},{itemID=20749,stackCount=1},{itemID=12404,stackCount=1}}},nil,{mainHandID=90001,weaponSubclass=7,className="MAGE",localizedClass="Mage"});c:load()
  assert(c.button:GetAttribute("item1")=="item:20749")
 end)
 test("weapon action sets target slot sixteen",function()
  local c=mockClient(nil,{[0]={{itemID=12404,stackCount=1}}},nil,{mainHandID=90001,weaponSubclass=7});c:load()
  assert(c.button:GetAttribute("type1")=="item" and c.button:GetAttribute("item1")=="item:12404")
  assert(c.button:GetAttribute("target-slot")==16)
 end)
 test("weapon imbue is unavailable without a main-hand weapon",function()
  local c=mockClient(nil,{[0]={{itemID=12404,stackCount=1}}},nil,{weaponSubclass=7});c:load()
  assert(c.button:GetAttribute("item1")==nil)
 end)
 test("weapon equipment events defer updates until combat ends",function()
  local c=mockClient(nil,{[0]={{itemID=12404,stackCount=1}}},nil,{mainHandID=90001,weaponSubclass=7});c.combat=true;c:load();c:flush()
  assert(c.button:GetAttribute("item1")==nil)
  c.combat=false;c:fire("PLAYER_REGEN_ENABLED");c:flush()
  assert(c.button:GetAttribute("item1")=="item:12404")
  assert(c.eventFrame.events.PLAYER_EQUIPMENT_CHANGED and c.eventFrame.events.UNIT_INVENTORY_CHANGED)
 end)
 test("Retribution paladin auto role prefers stones",function()
  local c=mockClient(nil,{[0]={{itemID=12404,stackCount=1},{itemID=20749,stackCount=1}}},nil,{mainHandID=90001,weaponSubclass=7,className="PALADIN",localizedClass="Paladin",talentPoints={0,0,20}});c:load()
  assert(c.button:GetAttribute("item1")=="item:12404")
 end)
 test("Holy paladin prefers mana oil over wizard oil",function()
  local c=mockClient(nil,{[0]={{itemID=20749,stackCount=1},{itemID=20748,stackCount=1}}},nil,{mainHandID=90001,weaponSubclass=7,className="PALADIN",localizedClass="Paladin",talentPoints={20,0,0}});c:load()
  assert(c.button:GetAttribute("item1")=="item:20748")
 end)
 test("Elemental shaman prefers wizard oil",function()
  local c=mockClient(nil,{[0]={{itemID=20749,stackCount=1},{itemID=20748,stackCount=1}}},nil,{mainHandID=90001,weaponSubclass=7,className="SHAMAN",localizedClass="Shaman",talentPoints={20,0,0}});c:load()
  assert(c.button:GetAttribute("item1")=="item:20749")
 end)
 test("Feral druid role none skips carried stone and oil",function()
  local c,env=mockClient(nil,{[0]={{itemID=12643,stackCount=1},{itemID=20749,stackCount=1}}},nil,{mainHandID=90001,weaponSubclass=10,className="DRUID",localizedClass="Druid",talentPoints={0,20,0}});c:load()
  assert(c.button:GetAttribute("item1")==nil)
  env.SlashCmdList.CLICKABLES("debug");c:fire("BAG_UPDATE_DELAYED");c:flush()
  local found=false;for _,line in ipairs(c.printed)do if line:find("role none",1,true) and line:find("no imbue for role",1,true)then found=true end end
  assert(found,"Feral debug should show role none and the skip reason")
 end)
 test("zero-talent druid role none skips weapon imbues",function()
  local c=mockClient(nil,{[0]={{itemID=12643,stackCount=1},{itemID=20749,stackCount=1}}},nil,{mainHandID=90001,weaponSubclass=10,className="DRUID",localizedClass="Druid",talentPoints={0,0,0}});c:load()
  assert(c.button:GetAttribute("item1")==nil)
 end)
 test("Feral druid manual Physical role enables staff weightstone",function()
  local c=mockClient({weaponRole="physical"},{[0]={{itemID=12404,stackCount=1},{itemID=12643,stackCount=1}}},nil,{mainHandID=90001,weaponSubclass=10,className="DRUID",localizedClass="Druid",talentPoints={0,20,0}});c:load()
  assert(c.button:GetAttribute("item1")=="item:12643")
 end)
 test("Protection paladin auto role stays physical",function()
  local c=mockClient(nil,{[0]={{itemID=12404,stackCount=1},{itemID=20748,stackCount=1}}},nil,{mainHandID=90001,weaponSubclass=7,className="PALADIN",localizedClass="Paladin",talentPoints={0,20,0}});c:load()
  assert(c.button:GetAttribute("item1")=="item:12404")
 end)
 test("Balance druid auto role prefers wizard oil",function()
  local c=mockClient(nil,{[0]={{itemID=20749,stackCount=1},{itemID=20748,stackCount=1}}},nil,{mainHandID=90001,weaponSubclass=7,className="DRUID",localizedClass="Druid",talentPoints={20,0,0}});c:load()
  assert(c.button:GetAttribute("item1")=="item:20749")
 end)
 test("Restoration druid auto role prefers mana oil",function()
  local c=mockClient(nil,{[0]={{itemID=20749,stackCount=1},{itemID=20748,stackCount=1}}},nil,{mainHandID=90001,weaponSubclass=7,className="DRUID",localizedClass="Druid",talentPoints={0,0,20}});c:load()
  assert(c.button:GetAttribute("item1")=="item:20748")
 end)
 test("zero-talent hybrid defaults to physical",function()
  local c=mockClient(nil,{[0]={{itemID=12404,stackCount=1},{itemID=20749,stackCount=1}}},nil,{mainHandID=90001,weaponSubclass=7,className="PALADIN",localizedClass="Paladin",talentPoints={0,0,0}});c:load()
  assert(c.button:GetAttribute("item1")=="item:12404")
 end)
 test("manual weapon role overrides talent detection",function()
  local c=mockClient({weaponRole="healing"},{[0]={{itemID=20749,stackCount=1},{itemID=20748,stackCount=1}}},nil,{mainHandID=90001,weaponSubclass=7,className="PALADIN",localizedClass="Paladin",talentPoints={0,0,20}});c:load()
  assert(c.button:GetAttribute("item1")=="item:20748")
 end)
 test("talent respec event changes automatic weapon role",function()
  local c=mockClient(nil,{[0]={{itemID=12404,stackCount=1},{itemID=20748,stackCount=1}}},nil,{mainHandID=90001,weaponSubclass=7,className="PALADIN",localizedClass="Paladin",talentPoints={0,0,20}});c:load()
  assert(c.button:GetAttribute("item1")=="item:12404")
  c.talentPoints={20,0,0};c:fire("PLAYER_TALENT_UPDATE");c:flush()
  assert(c.button:GetAttribute("item1")=="item:20748")
 end)
 test("repeated rebuilds keep one pending weapon expiry timer",function()
  local c=mockClient(nil,{[0]={{itemID=20749,stackCount=1}}},nil,{mainHandID=90001,weaponSubclass=7,enchantActive=true,enchantMS=500000,classIDs={[20749]=4}});c:load()
  assert(c.pendingLongTimers()==1)
  for _=1,4 do c:fire("PLAYER_EQUIPMENT_CHANGED");c:flush();assert(c.pendingLongTimers()==1) end
 end)
 test("weapon role option cycles and persists setting",function()
  local c,env=mockClient();c:load()
  local roleButton
  for _,frame in ipairs(c.frames)do if frame.kind=="Button" and frame.text:find("Weapon imbue role:",1,true)then roleButton=frame;break end end
  assert(roleButton,"weapon role cycle control should be visible")
  roleButton.scripts.OnClick(roleButton);assert(env.ClickablesDB.weaponRole=="physical")
  roleButton.scripts.OnClick(roleButton);assert(env.ClickablesDB.weaponRole=="damage")
 end)
 test("weapon debug reports resolved role and automatic talent source",function()
  local c,env=mockClient(nil,{[0]={{itemID=20748,stackCount=1}}},nil,{mainHandID=90001,weaponSubclass=7,className="PALADIN",localizedClass="Paladin",talentPoints={18,0,0}});c:load()
  env.SlashCmdList.CLICKABLES("debug");c:fire("BAG_UPDATE_DELAYED");c:flush()
  local found=false;for _,line in ipairs(c.printed)do if line:find("role caster healing (auto talents 18/0/0)",1,true)then found=true end end
  assert(found,"weapon debug should include resolved role and talent-point source")
 end)
end
