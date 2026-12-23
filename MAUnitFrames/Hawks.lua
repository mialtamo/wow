local _,A=...
local ranks={[1293241]=true,[1293525]=true,[1293526]=true,[1293527]=true}
local lifetime,castWindow=18,1.25
local function known(v)
 if issecretvalue and issecretvalue(v) then return nil end
 return v
end
local function spellName(id)
 if C_Spell and C_Spell.GetSpellName then return known(C_Spell.GetSpellName(id)) end
 if GetSpellInfo then return known(GetSpellInfo(id)) end
end

-- Use the button Blizzard assigned to this summon. Never write its slot, replace
-- its click script, or call a protected dismissal function from addon code.
local function release(bar)
 local b=bar.dismiss
 if not b then return end
 bar.dismiss=nil
 bar.icon:Hide()
 if b:GetParent()~=bar then return end
 b:ClearAllPoints()
 b:SetAlpha(bar.savedAlpha)
 b:SetParent(TotemFrame)
 if GameTooltip:IsOwned(b) then GameTooltip:Hide() end
end
-- Put a pooled button back before Blizzard lays out the next set of summons.
local hooked={}
local function onButtonHide(button)
 local bar=button:GetParent()
 if not button:IsShown() and bar and bar.dismiss==button then release(bar) end
end
local function attach(bar,b,texture)
 if bar.dismiss~=b then
  release(bar)
  if not b or b:GetParent()~=TotemFrame or b:IsProtected() then return end
  if not hooked[b] then
   b:HookScript("OnHide",onButtonHide)
   hooked[b]=true
  end
  bar.dismiss=b
  bar.savedAlpha=b:GetAlpha()
  b:SetAlpha(0)
  b:SetParent(bar)
 end
 if b then
  -- The pool clears anchors even when it gives the same slot its old button.
  b:ClearAllPoints()
  b:SetAllPoints(bar)
  bar.icon:SetTexture(texture);bar.icon:Show()
 end
end

-- Some recasts update only time left, or do not rebuild Blizzard's buttons.
-- Read timing separately so the periodic check never touches click bindings.
local function deadline(slot,now)
 if not slot then return end
 local ok,have,_,start,duration=pcall(GetTotemInfo,slot)
 if not ok or known(have)==false then return end
 local expires
 if known(start) and known(duration) and duration>0 then expires=start+duration end
 if GetTotemTimeLeft then
  local readable,left=pcall(GetTotemTimeLeft,slot)
  if readable and known(left) and (not expires or now+left>expires+.1) then expires=now+left end
 end
 return expires
end

local function reconcile(bar,expires,otherExpires)
 if not bar.slot and bar.expires and otherExpires and math.abs(otherExpires-bar.expires)<=castWindow then
  -- A delayed update matched this cast to an existing slot.
  bar.expires=nil
 end
 if bar.beforeRefresh then
  -- A successful recast can arrive well before a new slot timestamp.
  -- Keep the reset through stale reads, unless the other slot was renewed.
  if expires and expires>=bar.expires-castWindow then
   bar.beforeRefresh=nil
  elseif otherExpires and math.abs(otherExpires-bar.expires)<=castWindow then
   bar.expires=bar.beforeRefresh
   bar.beforeRefresh=nil
  else
   return
  end
 end
 if expires then bar.expires=expires end
end

function A.CreateHawks(f,preview)
 local _,class=UnitClass("player")
 if class~="HUNTER" then return end
 local name=spellName(1293527) or "Summon Hawk"
 local icon=C_Spell and C_Spell.GetSpellTexture and known(C_Spell.GetSpellTexture(1293527))
 local defaultTexture=icon or "Interface/Icons/Ability_Hunter_AspectOfTheHawk"
 local box=CreateFrame("Frame",nil,f)
 box:SetSize(104,67);box:SetPoint("TOPLEFT",f,"TOPRIGHT",5,0);box:EnableMouse(false)
 local bg=box:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints();bg:SetColorTexture(.07,.045,.11,.94)
 local function label(parent)
  return parent:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
 end
 local title=label(box);title:SetPoint("TOP",0,-4);title:SetTextColor(1,.83,.36)
 local bars={}
 for i=1,2 do
  local bar=CreateFrame("StatusBar",nil,box);bars[i]=bar
  bar:SetSize(96,19);bar:SetPoint("TOPLEFT",4,-19-(i-1)*22)
  bar:SetStatusBarTexture("Interface/Buttons/WHITE8X8");bar:SetMinMaxValues(0,lifetime)
  local track=bar:CreateTexture(nil,"BACKGROUND");track:SetAllPoints();track:SetColorTexture(.22,.17,.29,1)
  bar.icon=bar:CreateTexture(nil,"ARTWORK");bar.icon:SetSize(17,17);bar.icon:SetPoint("LEFT",1,0);bar.icon:Hide()
  bar.text=label(bar);bar.text:SetPoint("CENTER",9,0)
 end
 local function render(now)
  local count=0
  for i,bar in ipairs(bars) do
   local left=math.max(0,(bar.expires or 0)-now)
   bar:SetValue(left)
   if left>0 then
    count=count+1
    if left<=4 then bar:SetStatusBarColor(.83,.27,.09) else bar:SetStatusBarColor(.12,.48,.47) end
    bar.text:SetText(("Hawk %d  %ds"):format(i,math.ceil(left)))
   else
    release(bar);bar.slot=nil;bar.expires=nil;bar.beforeRefresh=nil
    bar.text:SetText("Hawk "..i.."   -")
   end
  end
  box:SetShown(count>0)
  title:SetText("HAWKS  "..count.."/2")
 end
 if preview then
  for i,bar in ipairs(bars) do
   bar.expires=i==1 and 6 or 14
   bar.icon:SetTexture(defaultTexture);bar.icon:Show()
  end
  render(0);return
 end

 local function readTimers(now)
  local first,second=deadline(bars[1].slot,now),deadline(bars[2].slot,now)
  reconcile(bars[1],first,second)
  reconcile(bars[2],second,first)
 end
 local function clear()
  for _,bar in ipairs(bars) do bar.expires=nil end
  render(GetTime())
 end

 -- Keep surviving hawks in their own rows. The pool can reuse either button
 -- for a different slot on every update, including while in combat.
 local function sync()
  if not f:IsVisible() then return end
  local now=GetTime()
  local active={}
  local pool=TotemFrame and TotemFrame.totemPool
  if pool and pool.EnumerateActive then
   for b in pool:EnumerateActive() do
    local slot=known(b.slot)
    if slot and b:IsShown() then active[slot]=b end
   end
  end
  local hawks={}
  local total=GetNumTotemSlots and GetNumTotemSlots() or MAX_TOTEMS or 4
  for slot=1,total do
   local ok,have,n,start,duration,texture,_,id=pcall(GetTotemInfo,slot)
   have,n,texture,id=known(have),known(n),known(texture),known(id)
   local identified=ranks[id] or (icon and texture==icon) or n==name or (n and n:lower():find("hawk",1,true))
   -- Forever normally uses slots 2 and 3. For restricted data, require
   -- a real active button and never override a readable non-hawk identity.
   local restricted=active[slot] and not n and not id and not texture and (slot==2 or slot==3)
   if (ok and have~=false and (have or active[slot])) and (identified or restricted) then
    hawks[slot]={button=active[slot],texture=texture or defaultTexture}
   end
  end

  -- Detach both old bindings first so a recycled button can change rows.
  for _,bar in ipairs(bars) do
   local hawk=hawks[bar.slot]
   if not hawk or hawk.button~=bar.dismiss then release(bar) end
   if bar.slot and not hawk then bar.slot=nil;bar.expires=nil;bar.beforeRefresh=nil end
  end
  local added=false
  for slot,h in pairs(hawks) do
   local bar
   for _,candidate in ipairs(bars) do
    if candidate.slot==slot then bar=candidate;break end
   end
   if not bar then
    local preferred=bars[slot-1]
    if preferred and not preferred.slot then bar=preferred
    elseif not bars[1].slot then bar=bars[1]
    elseif not bars[2].slot then bar=bars[2] end
   end
   if bar then
    if not bar.slot then added=true end
    bar.expires=bar.expires or now+lifetime
    bar.slot=slot
    attach(bar,h.button,h.texture)
   end
  end
  if added then
   for _,bar in ipairs(bars) do if not bar.slot then bar.expires=nil end end
  end
  readTimers(now)
  render(now)
 end
 if TotemFrame and TotemFrame.Update and hooksecurefunc then
  hooksecurefunc(TotemFrame,"Update",sync)
 else
  box:RegisterEvent("PLAYER_TOTEM_UPDATE")
 end
 f:HookScript("OnShow",sync)
 f:HookScript("OnHide",function()
  local restore=bars[1].dismiss or bars[2].dismiss
  clear()
  if restore and TotemFrame then
   if TotemFrame.MarkDirty then TotemFrame:MarkDirty()
   elseif TotemFrame.Layout then TotemFrame:Layout() end
  end
 end)
 box:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED","player")
 box:RegisterEvent("PLAYER_DEAD")
 box:RegisterEvent("PLAYER_ENTERING_WORLD")
 box:RegisterEvent("PLAYER_REGEN_ENABLED")
 box:SetScript("OnEvent",function(_,event,unit,cast,id)
  if event=="PLAYER_DEAD" then clear();return end
  if event~="UNIT_SPELLCAST_SUCCEEDED" then sync();return end
  if unit~="player" or not known(id) or not f:IsVisible() then return end
  if not ranks[id] and spellName(id)~=name then return end
  local now=GetTime()
  readTimers(now)
  -- The summon update can also precede spell success. A just-started
  -- timer already represents this cast, so never reset both hawks.
  local first,second=bars[1],bars[2]
  local a,b=first.expires or 0,second.expires or 0
  if math.max(a,b)<now+lifetime-castWindow then
   local bar=a<=b and first or second
   if bar.slot then bar.beforeRefresh=bar.expires end
   bar.expires=now+lifetime
  end
  render(now)
 end)
 local elapsed,scan=0,0
 box:SetScript("OnUpdate",function(_,dt)
  elapsed=elapsed+dt;scan=scan+dt
  if elapsed<.1 then return end
  elapsed=0
  local now=GetTime()
  if scan>=.25 then scan=0;readTimers(now) end
  render(now)
 end)
 render(GetTime())
end
