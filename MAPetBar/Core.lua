local root, hidden, native, originalParent, dragHandle
local buttons, pending = {}, false
local movingButton
local function layoutButtons()
 local order=MAPetBarDB.order or {}
 local used={}
 for slot=1,30 do
  local id=order[slot]
  if type(id)~="number" or id<1 or id>30 or used[id] then
   id=1;while used[id] do id=id+1 end
  end
  used[id]=true;order[slot]=id
  local b=buttons[id];b:SetAttribute("maSlot",slot);b:ClearAllPoints();b:SetPoint("TOPLEFT",4+((slot-1)%10)*30,-13-math.floor((slot-1)/10)*30)
 end
 MAPetBarDB.order=order
end
local function safe(fn,...)
 if type(fn)~="function" then return end
 local ok,a,b,c,d,e,f,g=pcall(fn,...)
 if ok then return a,b,c,d,e,f,g end
end
local function public(v)return not issecretvalue or not issecretvalue(v)end
local function pointerOver(frame)
 -- Geometry is independent of mouse capture during a drag.
 local x,y=safe(GetCursorPosition)
 local scale=safe(frame.GetEffectiveScale,frame)
 local left,bottom,width,height=safe(frame.GetRect,frame)
 local values={x,y,scale,left,bottom,width,height};local measurable=true
 for i=1,7 do if not public(values[i]) or type(values[i])~="number" then measurable=false;break end end
 if measurable and scale>0 then
  x,y=x/scale,y/scale
  return x>=left and x<=left+width and y>=bottom and y<=bottom+height
 end
 local value=safe(frame.IsMouseOver,frame)
 if public(value) and type(value)=="boolean" then return value end
 value=safe(MouseIsOver,frame)
 return public(value) and value==true
end
local function updateEditOverlays()
 if not MAPetBarDB or InCombatLockdown() then return end
 local editing=(IsShiftKeyDown and IsShiftKeyDown()) or movingButton~=nil
 for _,b in ipairs(buttons) do if editing then b.edit:Show() else b.edit:Hide() end end
end
local function enabled(v)return public(v) and (v==true or v==1) end
local function spellAuto(entry)
 if entry.playerSpell then return false,false end
 local api=C_SpellBook
 if entry.bank~=nil and api and api.GetSpellBookItemAutoCast then return safe(api.GetSpellBookItemAutoCast,entry.index,entry.bank) end
 return safe(GetSpellAutocast,entry.index,BOOKTYPE_PET or "pet")
end
local function showAuto(b,allowed,on)
 b.autoAllowed=enabled(allowed);b.autoEnabled=b.autoAllowed and enabled(on)
 b.auto:SetText(b.autoEnabled and "AUTO" or "")
 b.autoGlow:SetShown(b.autoEnabled)
end
local function label(parent,size)
 local t=parent:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
 t:SetFont(STANDARD_TEXT_FONT,size,"OUTLINE");return t
end
local function spellKey(name)
 return name:lower():gsub("%s*%(rank%s*%d+%)%s*$",""):gsub("%s+$","")
end
local function extras(seen)
 local list={};if UnitExists and not UnitExists("pet") then return list end;local api=C_SpellBook
 local bank=Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Pet
 local modern=api and bank~=nil and api.GetSpellBookItemName
 local n=safe(modern and api.HasPetSpells or HasPetSpells)
 if not public(n) or type(n)~="number" then return list end
 for i=1,math.min(n,100) do
  local name=safe(modern and api.GetSpellBookItemName or GetSpellBookItemName or GetSpellName,i,modern and bank or (BOOKTYPE_PET or "pet"))
  local passive=safe(modern and api.IsSpellBookItemPassive or IsPassiveSpell,i,modern and bank or (BOOKTYPE_PET or "pet"))
  if public(name) and type(name)=="string" and name~="" and public(passive) and passive==false and not seen[spellKey(name)] then
   local texture=safe(modern and api.GetSpellBookItemTexture or GetSpellBookItemTexture,i,modern and bank or (BOOKTYPE_PET or "pet"))
   list[#list+1]={name=name,texture=texture,index=i,bank=modern and bank or nil};seen[spellKey(name)]=true;seen[name]=true
  end
 end
 return list
end
-- Known player spells only; pet spellbook entries keep priority.
local mendPetRanks={136,3111,3661,3662,13542,13543,13544}
local mendPetIDs={}
for _,id in ipairs(mendPetRanks) do mendPetIDs[id]=true end
local careSpells={
 {19577}, {19574},
 {883}, {2641}, mendPetRanks, {982}, {6991}, {5149}, {1462}, {1002},
 }
local manual
local function lookup(query)
 if C_Spell and C_Spell.GetSpellInfo then
  local info=safe(C_Spell.GetSpellInfo,query)
  if info then return info.name,info.iconID,info.spellID end
 else
  local name,_,icon,_,_,_,id=safe(GetSpellInfo,query)
  return name,icon,id
 end
end
local function appendCare(list,seen)
 local added=false
 for _,ranks in ipairs(careSpells) do
  if #list>=20 then break end
  for r=#ranks,1,-1 do
   local id=ranks[r]
   local known=enabled(safe(IsPlayerSpell,id)) or enabled(safe(IsSpellKnown,id))
   if not known and C_SpellBook and C_SpellBook.IsSpellKnown then known=enabled(safe(C_SpellBook.IsSpellKnown,id)) end
   if known then
    local name,texture
    if C_Spell and C_Spell.GetSpellInfo then
     local info=safe(C_Spell.GetSpellInfo,id)
     if type(info)=="table" then name,texture=info.name,info.iconID end
    else local n,_,icon=safe(GetSpellInfo,id);name,texture=n,icon end
    if public(name) and type(name)=="string" and name~="" and not seen[name] then
     list[#list+1]={name=name,texture=texture,spellID=id,playerSpell=true,feed=id==6991}
     seen[name]=true;added=true
    end
    break
   end
  end
 end
 for _,id in ipairs(manual) do
  if #list>=20 then break end
  local name,texture=lookup(id)
  if name and not seen[name] and (enabled(safe(IsPlayerSpell,id)) or enabled(safe(IsSpellKnown,id)) or enabled(safe(C_SpellBook and C_SpellBook.IsSpellKnown,id))) then
   list[#list+1]={name=name,texture=texture,spellID=id,playerSpell=true}
   seen[name]=true;added=true
  end
 end
 return added
end
-- Movement alone can change range. Only the visible Mend Pet icon needs polling.
local function updateMendRange(b,elapsed)
 if elapsed then
  b.mendElapsed=b.mendElapsed+elapsed
  if b.mendElapsed<.15 then return end
 end
 b.mendElapsed=0
 local id=b.entry.spellID
 local inRange=safe(C_Spell and C_Spell.IsSpellInRange,id,"pet")
 if public(inRange) and inRange==nil and C_SpellBook and C_SpellBook.IsSpellBookItemInRange then
  local slot,bank=safe(C_SpellBook.FindSpellBookSlotForSpell,id)
  if slot and bank then inRange=safe(C_SpellBook.IsSpellBookItemInRange,slot,bank,"pet") end
 end
 if public(inRange) and inRange==nil then inRange=safe(IsSpellInRange,b.entry.name,"pet") end
 -- Unknown range should never look like a confirmed out-of-range pet.
 local dim=public(inRange) and (inRange==false or inRange==0)
 if b.mendDim~=dim then
  b.mendDim=dim
  local shade=dim and .35 or 1
  b.icon:SetVertexColor(shade,shade,shade)
 end
end
local function playerCooldown(button)
 local api=C_Spell
 if api and type(api.GetSpellCooldownDuration)=="function" and type(button.cooldown.SetCooldownFromDurationObject)=="function" then
  local duration=safe(api.GetSpellCooldownDuration,button.entry.spellID)
  if duration then
   local ok=pcall(button.cooldown.SetCooldownFromDurationObject,button.cooldown,duration)
   if ok then return true end
  end
 end
 return false
end
local function pulse(b)
 local now=GetTime()
 if b.lastPulse and now-b.lastPulse<.5 then return end
 b.lastPulse=now
 b.flash:SetAlpha(1);b.flash:Show()
end
local function drawBite(b)
 local remaining=(b.biteEnd or 0)-GetTime()
 if remaining<=0 or b.hideKey~="bite" then
  b.biteEnd=nil;b.biteTimer:Hide();b.cooldown:Clear();b.cooldown:SetHideCountdownNumbers(false)
  return
 end
 b.biteText:SetText(tostring(math.ceil(remaining)))
end
local function timeBite(b,start,duration)
 local finish=start+duration
 if b.biteEnd==finish and b.biteStart==start then return end
 b.biteEnd=finish;b.biteStart=start
 b.cooldown:SetCooldown(start,duration)
 b.cooldown:Show()
 b.cooldown:SetHideCountdownNumbers(true)
 b.biteTimer:Show()
 drawBite(b)
end
local function setCooldown(button,start,duration)
 if type(start)=="table" and public(start) then duration=start.duration;start=start.startTime end
 if GetTime and button.flash and (not button.entry or not button.entry.playerSpell)
  and public(start) and public(duration) and type(start)=="number" and type(duration)=="number"
  and start>0 and duration>1.6 and start~=button.lastStart then
  button.lastStart=start
  local age=GetTime()-start
  if age>=0 and age<.75 then pulse(button) end
 end
 if button.biteEnd and button.hideKey~="bite" then drawBite(button) end
 if button.hideKey=="bite" and GetTime and public(start) and public(duration)
  and type(start)=="number" and type(duration)=="number" and duration>1.6 and start>0 and start+duration>GetTime() then
  timeBite(button,start,duration)
 end
 -- Empty slot reports must not clear an active spellbook or cast sweep.
 if button.biteEnd and button.hideKey=="bite" and button.biteEnd>GetTime() then return end
 -- Forward timer values to the native renderer without comparing or calculating them.
 if type(start)=="number" and type(duration)=="number" then
  safe(button.cooldown.SetCooldown,button.cooldown,start,duration)
 end
end
-- A spellbook cooldown can update without a pet-bar cooldown event.
local biteSource="waiting"
local function sampleBite(b,i)
 local api=C_SpellBook
 local bank=Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Pet
 local function check(source,start,duration)
  if not public(start) then return end
  if type(start)=="table" then duration=start.duration;start=start.startTime end
  if not public(start) or not public(duration) or type(start)~="number" or type(duration)~="number" then return end
  if duration<=1.6 or start<=0 or start+duration<=GetTime() then return end
  biteSource=source
  if b.biteEnd~=start+duration or b.lastStart~=start then setCooldown(b,start,duration) end
  return true
 end
 if i<=10 and check("pet slot",safe(GetPetActionCooldown,i)) then return end
 local index=b.entry and b.entry.index or b.biteIndex
 if index then
  if api and bank and check("pet book",safe(api.GetSpellBookItemCooldown,index,bank)) then return end
  if check("legacy book",safe(GetSpellCooldown,index,BOOKTYPE_PET or "pet")) then return end
 end
 local sid=b.biteID
 if sid and C_Spell then
  if check("spell",safe(C_Spell.GetSpellCooldown,sid)) then return end
  if not b.biteEnd and C_Spell.GetSpellCooldownDuration then
   local obj=safe(C_Spell.GetSpellCooldownDuration,sid)
   if obj then safe(b.cooldown.SetCooldownFromDurationObject,b.cooldown,obj) end
  end
 end
end
-- Forever can return empty rank text while the spellbook is loading.
local biteRanks={[17253]=1,[17255]=2,[17256]=3,[17257]=4,[17258]=5,[17259]=6,[17260]=7,[17261]=8}
local function biteSpellName(id,name,subName)
 local rank=public(subName) and type(subName)=="string" and subName or ""
 if rank=="" and name then rank=name:match("%(([^()]+)%)%s*$") or "" end
 if rank=="" and id then
  local text=safe(C_Spell and C_Spell.GetSpellSubtext,id)
  if public(text) and type(text)=="string" then rank=text end
 end
 if rank=="" and biteRanks[id] then rank="Rank "..biteRanks[id] end
 if rank=="" then return "Bite" end
 return "Bite("..rank..")"
end
local function trackBite()
 local bite,number
 for i,b in ipairs(buttons) do
  if b.hideKey=="bite" then bite=b;number=i;break end
 end
 if not bite then root:SetScript("OnUpdate",nil);return end
 local api=C_SpellBook
 local bank=Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Pet
 local modern=bank and api and api.GetSpellBookItemName
 local count=safe(modern and api.HasPetSpells or HasPetSpells)
 bite.biteIndex=nil
 local sid,bookName,subName
 if number<=10 then sid=select(7,safe(GetPetActionInfo,number)) end
 bite.biteID=public(sid) and type(sid)=="number" and sid or nil
 if public(count) and type(count)=="number" then
  for j=1,math.min(count,100) do
   local name,rank=safe(modern and api.GetSpellBookItemName or GetSpellBookItemName or GetSpellName,j,modern and bank or (BOOKTYPE_PET or "pet"))
   if public(name) and type(name)=="string" and spellKey(name)=="bite" and (not bite.entry or j==bite.entry.index) then
    bite.biteIndex=j
    bookName,subName=name,rank
    local info=modern and safe(api.GetSpellBookItemInfo,j,bank)
    if public(info) and type(info)=="table" then
     if public(info.spellID) and type(info.spellID)=="number" then bite.biteID=info.spellID end
     if not public(subName) or not subName or subName=="" then subName=info.subName end
    end
    break
   end
  end
 end
 -- A generic secure "action" uses the slot. Only the Blizzard button's own
 -- OnClick intercepts a right-click for autocast. Never use a player slot here.
 if not bite.nativeButton then
  local ref=biteSpellName(bite.biteID,bookName or bite.name,subName)
  bite:SetAttribute("type2","macro")
  bite:SetAttribute("macrotext2","/petautocasttoggle "..ref)
 end
 local elapsed=0
 root:SetScript("OnUpdate",function(_,dt)
  elapsed=elapsed+dt
  if elapsed>=.15 then elapsed=0;sampleBite(bite,number) end
 end)
end
local function refreshVisuals()
 for i,b in ipairs(buttons) do
  if i<=10 then
   local name,texture,token,active,allowed,auto= safe(GetPetActionInfo,i)
   if public(name) and public(texture) and public(token) and name and texture then
    b.name=token and _G[name or ""] or name
    local resolved=token and _G[texture] or texture
    b.icon:SetTexture(resolved)
   elseif public(name) and public(texture) then
    b.name=nil
    b.icon:SetTexture(nil)
   end
   if public(active) then
    b.selected=enabled(active);b.active:SetShown(b.selected);b.selectedLabel:SetShown(b.selected)
    for _,edge in ipairs(b.selectedEdges) do edge:SetShown(b.selected) end
   end
   showAuto(b,allowed,auto)
   local start,duration=safe(GetPetActionCooldown,i)
   setCooldown(b,start,duration)
  elseif b.entry then
   local allowed,on=spellAuto(b.entry);showAuto(b,allowed,on)
   local api=C_SpellBook
   local start,duration
   if b.entry.playerSpell then
    if playerCooldown(b) then
     -- Duration object owns this refresh; do not overwrite it with numeric values.
    elseif C_Spell and C_Spell.GetSpellCooldown then
     local cd=safe(C_Spell.GetSpellCooldown,b.entry.spellID)
     if type(cd)=="table" then start,duration=cd.startTime,cd.duration end
    else start,duration=safe(GetSpellCooldown,b.entry.spellID) end
   elseif b.entry.bank~=nil and api and api.GetSpellBookItemCooldown then
    start,duration=safe(api.GetSpellBookItemCooldown,b.entry.index,b.entry.bank)
   else start,duration=safe(GetSpellCooldown,b.entry.index,BOOKTYPE_PET or "pet") end
   setCooldown(b,start,duration)
  end
 end
end
local function showAbilityTooltip(b,owner,index,editing)
 GameTooltip:SetOwner(owner,"ANCHOR_TOP")
 local function populate(method,...)
  if type(method)~="function" then return false end
  return pcall(method,GameTooltip,...)
 end
 local loaded=false
 if index<=10 then
  loaded=populate(GameTooltip.SetPetAction,index)
 elseif b.entry then
  if b.entry.playerSpell then loaded=populate(GameTooltip.SetSpellByID,b.entry.spellID)
  else loaded=populate(GameTooltip.SetSpellBookItem,b.entry.index,b.entry.bank or (BOOKTYPE_PET or "pet")) end
 end
 if not loaded then GameTooltip:SetText(b.name or "Empty pet slot") end
 if b.name and spellKey(b.name)=="bite" then GameTooltip:AddLine("Left-click sends your pet to attack your enemy target and attempts Bite.",1,.85,.4,true) end
 if b.selected then GameTooltip:AddLine("SELECTED - currently active",1,.82,.15) end
 if b.autoAllowed then GameTooltip:AddLine(b.autoEnabled and "Autocast: ON - right-click to disable." or "Autocast: OFF - right-click to enable.",.3,1,.4,true) end
 if b.entry and b.entry.feed then GameTooltip:AddLine("Click, then select suitable food in your bags.",1,1,1,true) end
 GameTooltip:AddLine(InCombatLockdown() and "Hold Shift and left-click two icons to swap." or editing and "Shift-left-click to move. Shift-right-click to hide." or "Shift-left-click to move. Shift-right-click to hide.",.8,.8,.8,true)
 GameTooltip:Show()
end
local traceUntil=0
local function diagnosticValue(value)
 if not public(value) then return "restricted" end
 local kind=type(value)
 if kind=="string" or kind=="number" or kind=="boolean" then return tostring(value) end
 return kind=="nil" and "unavailable" or kind
end
local function recordMountTrace(text)
 if not MAPetBarDB or not GetTime or GetTime()>traceUntil then return end
 MAPetBarDB.mountTrace=MAPetBarDB.mountTrace or {}
 local log=MAPetBarDB.mountTrace;log[#log+1]=text
 if #log>16 then table.remove(log,1) end
end
local function traceButton(button,phase)
 if not GetTime or GetTime()>traceUntil then return end
 recordMountTrace(phase.." "..diagnosticValue(button.name).."; mounted="..diagnosticValue(safe(IsMounted))..
  "; type="..diagnosticValue(safe(button.GetAttribute,button,"type1"))..
  "; action="..diagnosticValue(safe(button.GetAttribute,button,"action1"))..
  "; state="..diagnosticValue(safe(button.GetAttribute,button,"state-mount"))..
  "; native enabled="..diagnosticValue(button.nativeButton and safe(button.nativeButton.IsEnabled,button.nativeButton)))
end
local function mountCheck()
 print("MA Pet Bar 0.1.43: mounted="..diagnosticValue(safe(IsMounted)).."; pet="..diagnosticValue(safe(UnitExists,"pet")).."; editing="..tostring(not MAPetBarDB.locked))
 for _,line in ipairs(MAPetBarDB.mountTrace or {}) do print("MA Pet Bar: "..line) end
 if GetTime then traceUntil=GetTime()+120 end
 print("MA Pet Bar: Recording clicks and client errors for 2 minutes. Click Attack/Prowl while mounted, then /mapet mountcheck to report.")
end
local function findActionSlot(entry)
 -- Reuse an existing Blizzard action slot for extra pet spells when available.
 for slot=1,180 do
  local kind,id=safe(GetActionInfo,slot)
  if public(kind) and public(id) and kind=="spell" and type(id)=="number" then
   local name
   if C_Spell and C_Spell.GetSpellInfo then
    local info=safe(C_Spell.GetSpellInfo,id);if type(info)=="table" then name=info.name end
   else name=safe(GetSpellInfo,id) end
   if public(name) and type(name)=="string" and spellKey(name)==spellKey(entry.name) then return slot end
  end
 end
end
local function mountedRoute(button,normalType,mountedType,action)
 button:SetAttribute("normalType",normalType)
 button:SetAttribute("mountedType",mountedType)
 button:SetAttribute("mountedAction",action)
 button:SetAttribute("_onstate-mount",[[
  if newstate == "mounted" then
   self:SetAttribute("type1",self:GetAttribute("mountedType"))
   self:SetAttribute("action1",self:GetAttribute("mountedAction"))
  else
   self:SetAttribute("type1",self:GetAttribute("normalType"))
   self:SetAttribute("action1",self:GetAttribute("normalAction"))
  end
 ]])
 RegisterStateDriver(button,"mount","[mounted] mounted; normal")
 -- Refresh attributes even if the state driver is already in this state.
 if IsMounted and IsMounted() then
  button:SetAttribute("type1",mountedType);button:SetAttribute("action1",action)
 else button:SetAttribute("type1",normalType);button:SetAttribute("action1",button:GetAttribute("normalAction")) end
end
local modes={PET_MODE_DEFENSIVE="/petdefensive",PET_MODE_PASSIVE="/petpassive",PET_MODE_AGGRESSIVE="/petaggressive"}
local function stance(name)
 if not public(name) or not name then return end
 for key,command in pairs(modes) do
  if name==key or name==_G[key] or name:lower()==command:sub(5) then return command end
 end
end
local apply,removed
local function iconKey(name)
 if public(name) and type(name)=="string" and name~="" then return (spellKey(name)) end
end
local function biteCommand(name)
 if iconKey(name)=="bite" then
  return "/petattack [@target,harm,nodead]\n/cast [@target,harm,nodead][@pettarget,harm,nodead] Bite"
 end
end
local biteHistory={}
local function noteBite(text)
 biteHistory[#biteHistory+1]=math.floor(GetTime()).." "..text
 if #biteHistory>10 then table.remove(biteHistory,1) end
end
local lastToggle,clickNumber=nil,0
local function biteState(b)
 local allowed,on
 if b.entry then allowed,on=spellAuto(b.entry)
 else local _,_,_,_,a,v=safe(GetPetActionInfo,b.petSlot);allowed,on=a,v end
 local text="AUTO="..diagnosticValue(on).." allowed="..diagnosticValue(allowed)
 if b.biteID and C_Spell and C_Spell.GetSpellAutoCast then
  local _,byID=safe(C_Spell.GetSpellAutoCast,b.biteID)
  text=text.." byID="..diagnosticValue(byID)
 end
 return text
end
local function biteClick(b,key)
 if b.hideKey~="bite" or not GetTime then return end
 if key=="RightButton" then
  clickNumber=clickNumber+1
  lastToggle={button=b,spell=b.biteID,time=GetTime(),updates=0}
  noteBite("#"..clickNumber.." pressed combat="..tostring(not not InCombatLockdown()).." "..biteState(b))
  return
 end
 local left=math.max(0,(b.biteEnd or 0)-GetTime())
 noteBite(key.." AUTO="..tostring(b.autoEnabled).." focus="..diagnosticValue(safe(UnitPower,"pet",2)).." timer="..math.ceil(left).."s target="..diagnosticValue(safe(UnitCanAttack,"player","target")))
end
local function afterBiteClick(b,key)
 local click=lastToggle
 if key~="RightButton" or not click or click.button~=b or click.released then return end
 click.released=true
 noteBite("#"..clickNumber.." released "..(b:GetAttribute("macrotext2") or "Blizzard pet button"))
 if not C_Timer then return end
 local function check(final)
  if lastToggle~=click or b.hideKey~="bite" or b.biteID~=click.spell then return end
  refreshVisuals()
  if final then
   noteBite("#"..clickNumber.." after "..biteState(b).." pet updates="..click.updates)
   lastToggle=nil
  end
 end
 C_Timer.After(.15,function()check(false)end)
 C_Timer.After(.65,function()check(true)end)
end
local profiles
local function petKey()
 if UnitExists and not safe(UnitExists,"pet") then return end
 local name=safe(UnitName,"pet")
 if not public(name) or type(name)~="string" or name=="" or name==UNKNOWNOBJECT then return end
 local family=safe(UnitCreatureFamily,"pet")
 return name.."|"..(public(family) and family or "")
end
local function rememberLayout(initial)
 local key=petKey()
 if not key or not profiles or (initial and profiles[key]) then return end
 local order=MAPetBarDB.order
 local saved={ids={},keys={}}
 for slot,id in ipairs(order) do
  saved.ids[slot]=id
  saved.keys[slot]=buttons[id].hideKey
 end
 profiles[key]=saved
end
local function restoreLayout()
 local key=petKey()
 local profile=key and profiles and profiles[key]
 if not profile or #profile.ids~=30 then return end
 local order=MAPetBarDB.order
 local positions={}
 for slot,id in ipairs(profile.ids) do
  order[slot]=id
  local name=buttons[id].hideKey
  if name then positions[name]=slot end
 end
 for slot=1,30 do
  local name=profile.keys[slot]
  local from=name and positions[name]
  if from and from~=slot then
   local displaced=buttons[order[slot]].hideKey
   order[slot],order[from]=order[from],order[slot]
   positions[name]=slot
   if displaced then positions[displaced]=from end
  end
 end
 layoutButtons()
end
local slots={}
local function dropSpell(slot)
 if InCombatLockdown() then return end
 local kind,index,bank,id=safe(GetCursorInfo)
 if kind~="spell" and kind~="petaction" then return end
 local name
 if kind=="petaction" then
  -- petaction returns spell ID and pet book index, not a pet bar slot.
  local spellID,bookIndex=index,bank
  local petBank=Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Pet
  if public(bookIndex) and type(bookIndex)=="number" and bookIndex>0 then
   if petBank then name=safe(C_SpellBook and C_SpellBook.GetSpellBookItemName,bookIndex,petBank) end
   name=name or safe(GetSpellBookItemName or GetSpellName,bookIndex,BOOKTYPE_PET or "pet")
  end
  if not iconKey(name) and public(spellID) and type(spellID)=="number" and spellID>4 then name=lookup(spellID) end
  if not iconKey(name) and public(spellID) and type(spellID)=="number" then
   for i=1,10 do
    local raw,_,token,_,_,_,sid=safe(GetPetActionInfo,i)
    if public(sid) and sid==spellID and public(raw) and public(token) and raw then
     name=token and _G[raw] or raw
     break
    end
   end
  end
 else
  if id and id>0 then name=lookup(id) end
  if not name then name=safe(C_SpellBook and C_SpellBook.GetSpellBookItemName,index,bank) or safe(GetSpellBookItemName,index,bank) end
 end
 local key=iconKey(name)
 if not key then print("MA Pet Bar: Could not identify this spell.");return end
 local order=MAPetBarDB.order
 local function find()
  for pos,num in ipairs(order) do if buttons[num].hideKey==key then return pos end end
 end
 local pos=find()
 if not pos and kind=="petaction" then
  apply()
  pos=find()
  if not pos then print("MA Pet Bar: "..name.." is not active in the current pet spellbook or action bar.");return end
 end
 if pos then
  removed[key]=nil
 else
  SlashCmdList.MAPETBAR("add "..(id and id>0 and tostring(id) or name))
  pos=find()
 end
 if not pos then return end
 order[slot],order[pos]=order[pos],order[slot]
 rememberLayout()
 ClearCursor()
 apply()
end
local catcher,ghost
local function finishMove(drop)
 local from=movingButton
 if not from then return end
 movingButton=nil
 catcher:Hide();ghost:Hide()
 buttons[from]:SetAlpha(1)
 if InCombatLockdown() then return end
 if drop then
  local order=MAPetBarDB.order
  local source
  for pos,id in ipairs(order) do if id==from then source=pos;break end end
  for pos,cell in ipairs(slots) do
   if source and pointerOver(cell) then
    order[source],order[pos]=order[pos],order[source]
     rememberLayout()
    layoutButtons()
    break
   end
  end
 end
 updateEditOverlays()
 if pending then apply() end
end
local function follow()
 if InCombatLockdown() or not root:IsShown() or (WorldMapFrame and WorldMapFrame:IsVisible()) then finishMove(false);return end
 local x,y=GetCursorPosition()
 local scale=UIParent:GetEffectiveScale()
 ghost:ClearAllPoints()
 ghost:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",x/scale+6,y/scale-6)
end
local function pickup(i,click)
 local b=buttons[i]
 if movingButton or InCombatLockdown() or not b.hideKey or safe(GetCursorInfo) then return end
 if not ghost then
  catcher=CreateFrame("Button","MAPetBarDropTarget",UIParent)
  catcher:Hide();catcher:SetAllPoints(UIParent);catcher:SetFrameStrata("FULLSCREEN_DIALOG")
  catcher:RegisterForClicks("AnyUp")
  catcher:SetScript("OnClick",function(_,key)finishMove(key=="LeftButton")end)
  ghost=CreateFrame("Frame","MAPetBarCursor",UIParent)
  ghost:SetSize(30,30);ghost:SetFrameStrata("TOOLTIP");ghost:EnableMouse(false)
  local rim=ghost:CreateTexture(nil,"BACKGROUND");rim:SetAllPoints();rim:SetColorTexture(1,.8,.25,1)
  ghost.image=ghost:CreateTexture(nil,"ARTWORK");ghost.image:SetPoint("TOPLEFT",1,-1);ghost.image:SetPoint("BOTTOMRIGHT",-1,1)
  ghost.image:SetTexCoord(.08,.92,.08,.92)
  ghost:SetScript("OnUpdate",follow)
 end
 GameTooltip:Hide()
 movingButton=i;b:SetAlpha(.35)
 ghost.image:SetTexture(b.icon:GetTexture() or 134400)
 ghost:Show()
 if click then catcher:Show() end
 follow()
end
local function build()
 if root then return end
 hidden=CreateFrame("Frame",nil,UIParent);hidden:Hide()
 root=CreateFrame("Frame","MAPetBarMain",UIParent,"SecureHandlerStateTemplate,BackdropTemplate")
 root:SetAttribute("_onstate-editcombat",[[ self:SetAttribute("maPick",nil) ]])
 RegisterStateDriver(root,"editcombat","[combat,mod:shift] swap; idle")
 function root:RememberSwap(a,z)
  local order=MAPetBarDB.order
  order[a],order[z]=order[z],order[a]
  rememberLayout()
 end
 function root:Picked(id)
  if id then print("MA Pet Bar: "..(buttons[id].name or "Slot "..id).." selected. Shift-click another icon to swap or the same icon to cancel.") end
 end
 -- Keep the secure actions below the world map even in combat, without
 -- hiding or reparenting protected buttons when the map opens.
 root:SetSize(306,105);root:SetPoint("BOTTOM",UIParent,"BOTTOM",0,180);root:EnableMouse(true);root:SetFrameStrata("LOW");root:SetMovable(true);root:SetClampedToScreen(true)
 root:SetBackdrop({bgFile="Interface/Buttons/WHITE8X8",edgeFile="Interface/Tooltips/UI-Tooltip-Border",edgeSize=8})
 root:SetBackdropColor(.04,.03,.06,.72);root:SetBackdropBorderColor(.8,.66,.35,1)
 local title=label(root,8);title:SetPoint("TOP",0,-3);title:SetText("MA PET")
 dragHandle=CreateFrame("Button","MAPetBarDragHandle",root,"BackdropTemplate")
 dragHandle:SetPoint("BOTTOMLEFT",root,"TOPLEFT",0,2);dragHandle:SetPoint("BOTTOMRIGHT",root,"TOPRIGHT",0,2)
 dragHandle:SetFrameLevel(root:GetFrameLevel()+4);dragHandle:SetHeight(22);dragHandle:EnableMouse(true);dragHandle:RegisterForDrag("LeftButton")
 dragHandle:SetBackdrop({bgFile="Interface/Buttons/WHITE8X8"});dragHandle:SetBackdropColor(.25,.15,.4,.95)
 local dragText=label(dragHandle,11);dragText:SetPoint("CENTER");dragText:SetText("Drag to move � /mapet lock")
 local function startMoving()
  if not root.dragging and not InCombatLockdown() and not MAPetBarDB.locked then root.dragging=true;root:StartMoving() end
 end
 local function stopMoving()
  if not root.dragging then return end
  root:StopMovingOrSizing();root.dragging=false
  if not InCombatLockdown() then local point,_,relative,x,y=root:GetPoint();MAPetBarDB.position={point,relative,x,y} end
 end
 dragHandle:SetScript("OnMouseDown",function(_,button)if button=="LeftButton" then startMoving() end end)
 dragHandle:SetScript("OnMouseUp",function(_,button)if button=="LeftButton" then stopMoving() end end)
 dragHandle:SetScript("OnDragStart",startMoving)
 dragHandle:SetScript("OnDragStop",stopMoving)
 dragHandle:SetScript("OnHide",stopMoving)
 for i=1,30 do
  local cell=CreateFrame("Button","MAPetBarSlot"..i,root)
  slots[i]=cell
  cell:SetSize(28,28);cell:SetPoint("TOPLEFT",4+((i-1)%10)*30,-13-math.floor((i-1)/10)*30)
  local rim=cell:CreateTexture(nil,"BACKGROUND");rim:SetAllPoints();rim:SetColorTexture(.58,.46,.28,.85)
  local fill=cell:CreateTexture(nil,"BORDER");fill:SetPoint("TOPLEFT",1,-1);fill:SetPoint("BOTTOMRIGHT",-1,1);fill:SetColorTexture(.09,.07,.13,1)
  cell:SetScript("OnReceiveDrag",function()dropSpell(i)end)
  cell:SetScript("OnClick",function()dropSpell(i)end)
  local b=CreateFrame("Button","MAPetBarButton"..i,root,"SecureActionButtonTemplate,SecureHandlerStateTemplate")
  b:SetFrameLevel((root:GetFrameLevel() or 1)+3)
  buttons[i]=b;b:SetSize(28,28);b:SetPoint("TOPLEFT",4+((i-1)%10)*30,-13-math.floor((i-1)/10)*30)
  b:SetScript("OnMouseDown",function(self,key)traceButton(self,"Before");biteClick(self,key)end)
  b:SetScript("PostClick",function(self,key)
   traceButton(self,"After")
   afterBiteClick(self,key)
   if key~="LeftButton" or not self.modeCommand or not C_Timer then return end
   local command=self.modeCommand
   MAPetBarDB.lastStance=command.." click received"
   C_Timer.After(.6,function()
    local name,_,_,active=safe(GetPetActionInfo,i)
    MAPetBarDB.lastStance=command.." slot "..i.." active="..diagnosticValue(active)
    refreshVisuals()
   end)
  end)
  b:RegisterForClicks("LeftButtonDown","LeftButtonUp","RightButtonUp");b:SetAttribute("useOnKeyDown",false)
  b.icon=b:CreateTexture(nil,"ARTWORK");b.icon:SetAllPoints();b.icon:SetTexCoord(.08,.92,.08,.92)
  b:SetHighlightTexture("Interface/Buttons/ButtonHilight-Square","ADD");b.active=b:CreateTexture(nil,"OVERLAY");b.active:SetAllPoints();b.active:SetTexture("Interface/Buttons/CheckButtonHilight");b.active:SetBlendMode("ADD");b.active:SetAlpha(.12);b.active:Hide()
  b.iconEdges={}
  b.selectedEdges={}
  for _,side in ipairs({"TOP","BOTTOM","LEFT","RIGHT"}) do
   local edge=b:CreateTexture(nil,"OVERLAY",nil,7)
   local trim=b:CreateTexture(nil,"OVERLAY",nil,5)
   edge:SetColorTexture(1,.8,.08,1)
   trim:SetColorTexture(.91,.76,.49,.88)
   for _,line in ipairs({trim,edge}) do
    local thickness=line==trim and 1 or 2
    if side=="TOP" or side=="BOTTOM" then
     line:SetPoint(side.."LEFT",b,side.."LEFT");line:SetPoint(side.."RIGHT",b,side.."RIGHT");line:SetHeight(thickness)
    else
     line:SetPoint("TOP"..side,b,"TOP"..side);line:SetPoint("BOTTOM"..side,b,"BOTTOM"..side);line:SetWidth(thickness)
    end
   end
   b.iconEdges[#b.iconEdges+1]=trim
   edge:Hide();b.selectedEdges[#b.selectedEdges+1]=edge
  end
  b.selectedLabel=label(b,8);b.selectedLabel:SetPoint("TOP",0,-2);b.selectedLabel:SetText("ON");b.selectedLabel:SetTextColor(1,.85,.15);b.selectedLabel:Hide()
  b.cooldown=CreateFrame("Cooldown",nil,b,"CooldownFrameTemplate");b.cooldown:SetAllPoints();b.cooldown:SetHideCountdownNumbers(false);b.cooldown:SetDrawSwipe(true);b.cooldown:SetDrawEdge(true);b.cooldown:SetSwipeColor(0,0,0,.65)
  local timer=CreateFrame("Frame",nil,b)
  timer:SetFrameLevel((b:GetFrameLevel() or 1)+6)
  timer:SetAllPoints(b);timer:EnableMouse(false);timer:Hide()
  b.biteTimer=timer;b.biteText=label(timer,13)
  b.biteText:SetPoint("CENTER",b,"CENTER",0,2)
  b.biteText:SetTextColor(1,.92,.52,1)
  timer:SetScript("OnUpdate",function()drawBite(b)end)
  local flash=CreateFrame("Frame",nil,b)
  flash:SetFrameLevel((b:GetFrameLevel() or 1)+5)
  b.flash=flash;flash:SetAllPoints(b);flash:EnableMouse(false);flash:Hide()
  local glow=flash:CreateTexture(nil,"OVERLAY");glow:SetAllPoints();glow:SetColorTexture(1,.80,.22,.55)
  local ring=flash:CreateTexture(nil,"OVERLAY");ring:SetTexture("Interface/Buttons/UI-ActionButton-Border")
  ring:SetPoint("CENTER");ring:SetSize(48,48);ring:SetBlendMode("ADD");ring:SetVertexColor(1,.78,.15,1)
  flash:SetScript("OnUpdate",function(self)
   local left=1-(GetTime()-b.lastPulse)/.48
   if left<=0 then self:Hide() else self:SetAlpha(left) end
  end)
  -- Editing uses an overlay so a drag cannot cast or pick up a native pet action.
  local edit=CreateFrame("Button",nil,b,"SecureHandlerClickTemplate");b.edit=edit;edit:SetAllPoints();edit:EnableMouse(true);edit:RegisterForDrag("LeftButton")
  root:SetAttribute("_frame-maButton"..i,b)
  local function receive()
   if not movingButton then dropSpell(b:GetAttribute("maSlot")) end
  end
  b:SetScript("OnReceiveDrag",receive)
  edit:SetScript("OnReceiveDrag",receive)
  edit:SetAttribute("maID",i)
  edit:RegisterForClicks("LeftButtonUp")
  edit:SetAttribute("_onclick",[[
   local bar=self:GetParent():GetParent()
   if bar:GetAttribute("state-editcombat")~="swap" then return end
   local id=self:GetAttribute("maID")
   local first=bar:GetAttribute("maPick")
   if not first then
    bar:SetAttribute("maPick",id)
    bar:CallMethod("Picked",id)
    return
   end
   bar:SetAttribute("maPick",nil)
   if first==id then return end
   local a=bar:GetFrameRef("maButton"..first)
   if not a then return end
   local b=self:GetParent()
   local x=a:GetAttribute("maSlot")
   local y=b:GetAttribute("maSlot")
   a:ClearAllPoints()
   a:SetPoint("TOPLEFT",bar,"TOPLEFT",4+((y-1)%10)*30,-13-((y-1)-(y-1)%10)*3)
   b:ClearAllPoints()
   b:SetPoint("TOPLEFT",bar,"TOPLEFT",4+((x-1)%10)*30,-13-((x-1)-(x-1)%10)*3)
   a:SetAttribute("maSlot",y)
   b:SetAttribute("maSlot",x)
   bar:CallMethod("RememberSwap",x,y)
  ]])
  local pressed,dragging
  edit:SetScript("OnMouseDown",function(_,key)
   pressed=nil
   if not InCombatLockdown() and IsShiftKeyDown() and not safe(GetCursorInfo) then pressed=key end
  end)
  edit:SetScript("OnDragStart",function()
   if pressed~="LeftButton" then return end
   pressed=nil
   pickup(i,false)
   dragging=movingButton==i
  end)
  local function stop()
   if dragging and movingButton==i then finishMove(true) end
   dragging=nil
  end
  edit:SetScript("OnDragStop",stop)
  edit:SetScript("OnMouseUp",function(_,key)
   local start=pressed;pressed=nil
   if dragging then stop();return end
   if start~=key or InCombatLockdown() or not IsShiftKeyDown() or not b.hideKey then return end
   if key=="LeftButton" then pickup(i,true)
   elseif key=="RightButton" then
    removed[b.hideKey]=true
    print("MA Pet Bar: Hidden "..(b.name or b.hideKey)..". /mapet restore brings back all hidden icons.")
    GameTooltip:Hide();apply()
   end
  end)
  edit:SetScript("OnHide",function()
   pressed=nil
   if dragging then dragging=nil;finishMove(false) end
  end)
  edit:SetScript("OnEnter",function(self)showAbilityTooltip(b,self,i,true)end)
  edit:SetScript("OnLeave",function()GameTooltip:Hide()end)
  b.autoGlow=b:CreateTexture(nil,"OVERLAY");b.autoGlow:SetAllPoints();b.autoGlow:SetTexture("Interface/Buttons/UI-ActionButton-Border");b.autoGlow:SetBlendMode("ADD");b.autoGlow:SetVertexColor(.2,1,.3,.8);b.autoGlow:Hide()
  b.auto=label(b,8);b.auto:SetPoint("BOTTOM",0,1);b.auto:SetTextColor(.3,1,.4)
  b:SetScript("OnEnter",function(self)showAbilityTooltip(self,self,i,false)end)
  b:SetScript("OnLeave",function()GameTooltip:Hide()end)
 end
end
local recovery
local function updateRecovery()
 if not recovery then
  recovery=CreateFrame("Frame","MAPetBarRecovery",UIParent,"SecureHandlerStateTemplate")
  recovery:SetPoint("BOTTOM",root,"BOTTOM",0,0)
  recovery:SetFrameStrata(root:GetFrameStrata())
  local bg=recovery:CreateTexture(nil,"BACKGROUND")
  bg:SetAllPoints();bg:SetColorTexture(.07,.045,.10,.94)
  local title=label(recovery,8);title:SetPoint("TOP",0,-3);title:SetText("MA PET")
  recovery.actions={}
 end
 local count=0
 for _,id in ipairs({883,982}) do
  local b=recovery.actions[id]
  local name,texture=lookup(id)
  if name and (enabled(safe(IsPlayerSpell,id)) or enabled(safe(IsSpellKnown,id)) or enabled(safe(C_SpellBook and C_SpellBook.IsSpellKnown,id))) then
   if not b then
    b=CreateFrame("Button","MAPetRecovery"..id,recovery,"SecureActionButtonTemplate")
    recovery.actions[id]=b
    b:SetSize(28,28);b:RegisterForClicks("AnyDown","AnyUp")
    b:SetAttribute("useOnKeyDown",false);b:SetAttribute("type1","spell")
    local rim=b:CreateTexture(nil,"BACKGROUND");rim:SetAllPoints();rim:SetColorTexture(.91,.76,.49,1)
    b.icon=b:CreateTexture(nil,"ARTWORK");b.icon:SetPoint("TOPLEFT",1,-1);b.icon:SetPoint("BOTTOMRIGHT",-1,1)
    b:SetHighlightTexture("Interface/Buttons/ButtonHilight-Square","ADD")
    b:SetScript("OnEnter",function(self)GameTooltip:SetOwner(self,"ANCHOR_TOP");GameTooltip:SetSpellByID(id);GameTooltip:Show()end)
    b:SetScript("OnLeave",function()GameTooltip:Hide()end)
   end
   b:SetAttribute("spell1",name);b.icon:SetTexture(texture or 134400)
   b:ClearAllPoints();b:SetPoint("TOPLEFT",recovery,"TOPLEFT",4+30*count,-14)
   b:Show();count=count+1
  elseif b then b:Hide() end
 end
 recovery:SetSize(count==1 and 36 or 66,46)
 RegisterStateDriver(recovery,"visibility",count>0 and "[possessbar] hide; [@pet,exists,nodead] hide; show" or "hide")
end
apply=function()
 if InCombatLockdown() then pending=true;return end
 if movingButton or (root and root.dragging) then pending=true;return end
 pending=false;build()
 layoutButtons()
 for _,b in ipairs(buttons) do
  RegisterStateDriver(b.edit,"visibility","[mod:shift] show; hide")
 end
 updateEditOverlays()
 if MAPetBarDB.locked then dragHandle:Hide() else dragHandle:Show() end
 native=native or PetActionBar or PetActionBarFrame
 if MAPetBarDB.enabled then
  if not native then
   MAPetBarDB.enabled=false;print("MA Pet Bar: Native pet bar not found; replacement left off.")
  else
   originalParent=originalParent or native:GetParent()
   native:SetParent(hidden)
  end
 end
 if not MAPetBarDB.enabled then
  RegisterStateDriver(root,"visibility","hide")
  if recovery then RegisterStateDriver(recovery,"visibility","hide") end
  if native and originalParent then native:SetParent(originalParent);originalParent=nil end
  return
 end
 local pos=MAPetBarDB.position
 if pos and not root.positionLoaded then root:ClearAllPoints();root:SetPoint(pos[1],UIParent,pos[2],pos[3],pos[4]) end
 root.positionLoaded=true
 local seen={}
 for i=1,10 do
  local b=buttons[i];local name,_,token=safe(GetPetActionInfo,i)
  b.modeCommand=stance(name)
  if public(name) and public(token) then name=token and _G[name or ""] or name;if name then seen[name]=true;seen[spellKey(name)]=true end end
  local nativeButton=(native.actionButtons and native.actionButtons[i]) or _G["PetActionButton"..i]
  b.nativeButton=nativeButton;b.petSlot=i
  local command=b.modeCommand or biteCommand(name)
  local route=command and "macro" or "pet"
  b:SetAttribute("macrotext1",command)
  b:SetAttribute("type1",route)
  b:SetAttribute("clickbutton1",nil);b:SetAttribute("action1",i)
  b:SetAttribute("type2",nativeButton and "click" or "macro")
  b:SetAttribute("clickbutton2",nativeButton)
  b:SetAttribute("macrotext2",not nativeButton and name and not token and ("/petautocasttoggle "..name) or nil)
  b:SetAttribute("normalAction",i)
  mountedRoute(b,route,route,i)
  b.hideKey=iconKey(name)
  if removed[b.hideKey] then b:Hide() else b:Show() end
 end
 local list=extras(seen)
 appendCare(list,seen)
 for i=11,30 do
  local b=buttons[i];local entry=list[i-10];b.entry=entry;b.name=entry and entry.name
  local command=entry and not entry.playerSpell and biteCommand(entry.name) or nil
  local route=command and "macro" or (entry and "spell" or nil)
  b:SetAttribute("macrotext1",command)
  b:SetAttribute("type1",route);b:SetAttribute("spell1",entry and entry.name)
  local allowed=entry and select(1,spellAuto(entry))
  b:SetAttribute("type2",enabled(allowed) and "macro" or nil)
  b:SetAttribute("macrotext2",enabled(allowed) and ("/petautocasttoggle "..entry.name) or nil)
  b:SetAttribute("checkselfcast",false);b:SetAttribute("checkfocuscast",false)
  local action=entry and not command and not entry.playerSpell and findActionSlot(entry) or nil
  b:SetAttribute("normalAction",nil)
  mountedRoute(b,route,command and "macro" or (action and "action" or route),action)
  b.hideKey=iconKey(b.name)
  if entry and not removed[b.hideKey] then b.icon:SetTexture(entry.texture or 134400);b:Show() else b:Hide() end
  if entry and entry.playerSpell and mendPetIDs[entry.spellID] and not removed[b.hideKey] then
   if b.mendDim==nil then b:SetScript("OnUpdate",updateMendRange) end
   updateMendRange(b)
  elseif b.mendDim~=nil then
   b:SetScript("OnUpdate",nil)
   b.mendDim=nil
   b.icon:SetVertexColor(1,1,1)
  end
 end
 restoreLayout()
 trackBite()
 RegisterStateDriver(root,"visibility","[possessbar] hide; [@pet,exists,nodead] show; hide")
 updateRecovery()
 refreshVisuals()
end
local events=CreateFrame("Frame")
for _,event in ipairs({"PLAYER_LOGIN","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","PET_BAR_UPDATE","PET_BAR_UPDATE_COOLDOWN","PET_BAR_UPDATE_USABLE","PET_UI_UPDATE","UNIT_PET","SPELLS_CHANGED","SPELL_UPDATE_COOLDOWN","ACTIONBAR_SLOT_CHANGED","PLAYER_MOUNT_DISPLAY_CHANGED","UI_ERROR_MESSAGE","ADDON_ACTION_BLOCKED","ADDON_ACTION_FORBIDDEN","MODIFIER_STATE_CHANGED"}) do events:RegisterEvent(event) end
local casts=CreateFrame("Frame")
if casts.RegisterUnitEvent then casts:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED","pet")
else casts:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED") end
casts:SetScript("OnEvent",function(_,_,unit,_,id)
 if unit~="pet" or not removed or not MAPetBarDB.enabled or not public(id) or type(id)~="number" then return end
 local key=iconKey(lookup(id))
 for i,b in ipairs(buttons) do
  local sid
  if i<=10 then sid=select(7,safe(GetPetActionInfo,i)) end
  if (public(sid) and sid==id) or (key and b.hideKey==key and (not b.entry or not b.entry.playerSpell)) then
   pulse(b)
   if b.hideKey=="bite" then
    local ms=safe(GetSpellBaseCooldown,id)
    local seconds=public(ms) and type(ms)=="number" and ms>0 and ms/1000 or 10
    noteBite("Bite cast confirmed");biteSource="cast";timeBite(b,GetTime(),seconds)
   end
  end
 end
 refreshVisuals()
end)
local generation=0
local function settlePet()
 generation=generation+1
 local current=generation
 for _,delay in ipairs({.25,1,3}) do
  C_Timer.After(delay,function()
   if current==generation and MAPetBarDB and MAPetBarDB.enabled then apply();if delay==3 and not pending then rememberLayout(true) end end
  end)
 end
end
events:SetScript("OnEvent",function(_,event,unit,detail)
 if event~="PLAYER_LOGIN" and not removed then return end
 if lastToggle then
  if event=="UNIT_PET" and unit=="player" or GetTime()-lastToggle.time>2 then lastToggle=nil
  elseif event=="PET_BAR_UPDATE" then lastToggle.updates=lastToggle.updates+1
  elseif event=="UI_ERROR_MESSAGE" or event=="ADDON_ACTION_BLOCKED" or event=="ADDON_ACTION_FORBIDDEN" then
   noteBite(event.." "..diagnosticValue(unit).." "..diagnosticValue(detail))
  end
 end
 if event=="UNIT_PET" and unit=="player" then for _,b in ipairs(buttons) do if b.biteEnd then b.biteEnd=nil;drawBite(b) end end end
 if movingButton and (event=="UNIT_PET" or event=="PLAYER_REGEN_DISABLED") then finishMove(false) end
 if C_Timer and (event=="PLAYER_LOGIN" or (event=="UNIT_PET" and unit=="player")) then settlePet() end
 if event=="MODIFIER_STATE_CHANGED" then updateEditOverlays();return end
 if event=="UI_ERROR_MESSAGE" then recordMountTrace("Client error: "..diagnosticValue(detail));return end
 if event=="ADDON_ACTION_BLOCKED" or event=="ADDON_ACTION_FORBIDDEN" then recordMountTrace(event..": "..diagnosticValue(unit).." / "..diagnosticValue(detail));return end
 if event=="PLAYER_MOUNT_DISPLAY_CHANGED" then recordMountTrace("Mount state changed: "..diagnosticValue(safe(IsMounted))) end
 if event=="PLAYER_LOGIN" then
  MAPetBarDB=type(MAPetBarDB)=="table" and MAPetBarDB or {enabled=false,locked=true}
  local owner=safe(UnitGUID,"player")
  if not public(owner) or not owner then owner="default" end
  MAPetBarDB.petLayouts=MAPetBarDB.petLayouts or {}
  profiles=MAPetBarDB.petLayouts[owner] or {}
  MAPetBarDB.petLayouts[owner]=profiles
  MAPetBarDB.hiddenIcons=MAPetBarDB.hiddenIcons or {}
  removed=MAPetBarDB.hiddenIcons[owner] or {}
  MAPetBarDB.hiddenIcons[owner]=removed
  MAPetBarDB.manual=MAPetBarDB.manual or {}
  manual=MAPetBarDB.manual[owner] or {}
  MAPetBarDB.manual[owner]=manual
  MAPetBarDB.lastStance=nil
  SLASH_MAPETBAR1="/mapet";SLASH_MAPETBAR2="/mapetbar"
  SlashCmdList.MAPETBAR=function(msg)
   local query=(msg or ""):match("^add%s+(.+)")
   if query then
    if InCombatLockdown() then print("MA Pet Bar: Add abilities outside combat.");return end
    local key=iconKey(query)
    if removed[key] then removed[key]=nil;apply();return end
    local name,_,id=lookup(tonumber(query) or query)
    if not name or not id or not (enabled(safe(IsPlayerSpell,id)) or enabled(safe(IsSpellKnown,id)) or enabled(safe(C_SpellBook and C_SpellBook.IsSpellKnown,id))) then
     print("MA Pet Bar: Use /mapet add followed by a learned ability name or spell ID.");return
    end
    removed[iconKey(name)]=nil
    for _,b in ipairs(buttons) do if b.name==name then apply();return end end
    if buttons[30].entry then print("MA Pet Bar: No free slots.");return end
    for _,v in ipairs(manual) do if v==id then apply();return end end
    table.insert(manual,id);apply();return
   end
   msg=(msg or ""):lower()
   if msg=="on" then MAPetBarDB.enabled=true;apply()
   elseif msg=="off" then MAPetBarDB.enabled=false;apply()
   elseif msg=="unlock" then MAPetBarDB.locked=false;apply()
   elseif msg=="lock" then MAPetBarDB.locked=true;apply()
   elseif msg=="restore" then
    for key in pairs(removed) do removed[key]=nil end
    apply()
   elseif msg=="refresh" then apply()
   elseif msg=="mountcheck" then mountCheck();return
   elseif msg=="bite" then
    for _,line in ipairs(biteHistory) do print("MA Pet Bar: "..line) end
    print("MA Pet Bar 0.1.46 - Bite timer "..biteSource)
    for i,b in ipairs(buttons) do if b.hideKey=="bite" then
     local macro=b:GetAttribute("macrotext2")
     print("Right click",macro or "Blizzard pet button",biteState(b))
     if macro then
      local resolve=C_Spell and C_Spell.GetSpellIDForSpellIdentifier
      print("Spell lookup, plain",diagnosticValue(safe(resolve,"Bite")),"bound",diagnosticValue(safe(resolve,macro:match("^%S+ (.+)$"))))
     end
     print("Bite button",i,"book",b.biteIndex or "-","spell",b.biteID or "-","timer",b.biteTimer:IsShown())
    end end
    return
   elseif msg=="stance" then
    print("MA Pet Bar: "..(MAPetBarDB.lastStance or "No stance click recorded."))
    for i=1,10 do
     local b=buttons[i]
     local name,_,_,active=safe(GetPetActionInfo,i)
     if b.modeCommand or i>=8 then print(i,diagnosticValue(name),b.modeCommand or "slot",diagnosticValue(active),"editing",b.edit:IsShown()) end
    end
    return
   elseif msg=="check" then
    print("MA Pet Bar 0.1.46: "..(MAPetBarDB.locked and "casting" or "editing"))
    refreshVisuals()
    for i,b in ipairs(buttons) do if b.name then print("Slot "..i.." "..b.name..": "..(b.autoAllowed and (b.autoEnabled and "autocast ON" or "autocast OFF") or "no autocast reported")) end end
   end
   if msg=="unlock" then print("MA Pet Bar: Unlocked. Drag the purple handle to move the bar, or Shift-drag icons to swap. /mapet lock fixes the bar in place.") end
   print("MA Pet Bar: "..(MAPetBarDB.enabled and "ON" or "OFF")..(pending and " (change queued until combat ends)" or "")..". /mapet on, off, unlock, lock, refresh.")
  end
  apply();print("|cffcfa8ffMA Pet Bar:|r Optional replacement ready. /mapet on to enable; /mapet off restores Blizzard's bar.")
 elseif MAPetBarDB then
  if event=="SPELL_UPDATE_COOLDOWN" or event=="PET_BAR_UPDATE_COOLDOWN" or event=="PET_BAR_UPDATE_USABLE" then refreshVisuals()
  elseif event~="UNIT_PET" or unit=="player" then apply();refreshVisuals() end
 end
end)
