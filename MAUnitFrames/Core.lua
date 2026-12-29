local _,MAUF=...
local frames, previews = {}, {}
local units={"player","pet","target","targettarget","focus","focustarget","party1","party2","party3","party4"}
local defaults={player={-330,-160},pet={-330,-275},target={330,-160},targettarget={330,-275},focus={330,80},focustarget={330,-35}}
local db, panel
local partyAnchor=CreateFrame("Frame",nil,UIParent)
local partyPreviewAnchor=CreateFrame("Frame",nil,UIParent)
partyAnchor:SetSize(300,740);partyPreviewAnchor:SetSize(300,740)
partyPreviewAnchor:SetMovable(true)
local function partyIndex(unit)return tonumber(unit:match("^party(%d)$"))end
local function positionParty()
 local pos=db.positions.party or {-530,0}
 for _,anchor in ipairs({partyAnchor,partyPreviewAnchor})do
  anchor:ClearAllPoints();anchor:SetScale(db.scale*.8);anchor:SetPoint("CENTER",UIParent,"CENTER",pos[1],pos[2])
 end
end
local function public(v) if issecretvalue and issecretvalue(v) then return nil end return v end
local function call(fn,...) if type(fn)~="function" then return nil end local ok,a,b,c,d,e,f,g,h=pcall(fn,...);if ok then return a,b,c,d,e,f,g,h end end
local function text(parent,size)
 local t=parent:CreateFontString(nil,"OVERLAY");t:SetFont("Fonts\\FRIZQT__.TTF",size,"OUTLINE");t:SetTextColor(1,.94,.81);return t
end
local function bar(parent,y,height,r,g,b)
 local bfr=CreateFrame("StatusBar",nil,parent);bfr:SetPoint("TOPLEFT",78,y);bfr:SetPoint("TOPRIGHT",-9,y);bfr:SetHeight(height)
 bfr:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar");bfr:SetStatusBarColor(r,g,b)
 local bg=bfr:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints();bg:SetColorTexture(.04,.03,.07,.95)
 bfr.value=text(bfr,10);bfr.value:SetPoint("CENTER");return bfr
end
local function position(f)
 local index=partyIndex(f.unit)
 if index then
  positionParty();f:SetParent(f.isPreview and partyPreviewAnchor or partyAnchor);f:SetScale(1);f:ClearAllPoints();f:SetPoint("TOPLEFT",f:GetParent(),"TOPLEFT",0,-(index-1)*190);return
 end
 local pos=db.positions[f.unit] or defaults[f.unit];f:ClearAllPoints();f:SetPoint("CENTER",UIParent,"CENTER",pos[1],pos[2]);f:SetScale(db.scale)
end
local function nativeAuras(parent,unit)
 local container
 local ok,err=pcall(function()
  container=CreateFrame("AuraContainer",nil,parent,"CustomAuraContainerTemplate")
  if container.SetEditModePreviewEnabled then container:SetEditModePreviewEnabled(false) end
  container:SetPoint("TOPLEFT",parent,"BOTTOMLEFT",8,-1)
  container:SetSize(284,80)
  container:SetFlowLayoutAnchorPoint("TOPLEFT")
  container:SetFlowLayoutMaximumLineSize(284)
  local function initialize(button,allowCancel)
   -- Use the native secure click handler; never cancel secret auras from addon Lua.
   button:SetCancelAuraButtons(allowCancel and "RightButtonUp" or nil)
   button:SetSize(20,32)
   local backing=button:CreateTexture(nil,"BACKGROUND");backing:SetPoint("TOPLEFT",-1,1);backing:SetPoint("BOTTOMRIGHT",1,-1);backing:SetColorTexture(.035,.025,.055,.96)
   local icon=button:CreateTexture(nil,"ARTWORK");icon:SetSize(20,20);icon:SetPoint("TOP",button,"TOP",0,0);icon:SetTexCoord(.06,.94,.06,.94)
   button:SetIcon(icon)
   local cooldown=CreateFrame("Cooldown",nil,button,"CooldownFrameTemplate");cooldown:SetAllPoints(icon);cooldown:SetHideCountdownNumbers(true);button:SetDurationCooldown(cooldown)
   local duration=text(button,8);duration:SetWordWrap(false);duration:SetPoint("TOP",icon,"BOTTOM",0,-1);duration:SetWidth(23);duration:SetJustifyH("CENTER");button:SetDurationText(duration)
   local count=text(button,9);count:SetPoint("BOTTOMRIGHT",icon,"BOTTOMRIGHT",0,0);button:SetApplicationCount(count)
  end
  for order,filter in ipairs({"HELPFUL","HARMFUL"}) do
   local allowCancel=unit=="player" and filter=="HELPFUL"
   container:AddAuraGroup(filter,filter,{maxFrameCount=partyIndex(unit) and 10 or 12,initializeFrame=function(button) initialize(button,allowCancel) end,
    layout={layoutIndex=order,elementWidth=20,elementHeight=32,elementSpacing=3,lineSpacing=6,groupSpacing=3,forceNewLine=order==2}})
  end
  container:SetUnit(unit);container:UpdateAllAuras()
 end)
 if ok then
  -- Unit tokens stay the same when the target changes. Native UNIT_AURA
  -- updates alone do not guarantee a full rebuild for the new occupant.
  local watcher=CreateFrame("Frame",nil,parent)
  for _,event in ipairs({"PLAYER_TARGET_CHANGED","PLAYER_FOCUS_CHANGED","UNIT_TARGET","UNIT_PET","GROUP_ROSTER_UPDATE","PLAYER_ENTERING_WORLD"}) do watcher:RegisterEvent(event) end
  local function refresh()
   container:SetUnit(unit)
   container:UpdateAllAuras()
  end
  watcher:SetScript("OnEvent",refresh)
  parent:HookScript("OnShow",refresh)
  return container
 end
 if container then container:Hide() end
 print("MA Unit Frames: native aura setup failed for "..unit..": "..tostring(err))
end
local function bindCast(f)
 if not f.castButton or InCombatLockdown() then return end
 local spell=db.clickSpell
 f.castButton:SetAttribute("type1",spell and "spell" or nil)
 f.castButton:SetAttribute("spell1",spell)
 f.castButton:SetAttribute("unit",f.unit)
 f.castButton:SetAttribute("checkselfcast",false)
 f.castButton:SetAttribute("checkfocuscast",false)
 RegisterStateDriver(f.castButton,"visibility",spell and ("[@"..f.unit..",exists,harm,nodead] show; hide") or "hide")
 f.cast:SetParent(f.castLabelLayer);f.cast:ClearAllPoints()
 f.cast:SetPoint("TOPLEFT",f,"BOTTOMLEFT",11,-3)
end
local function bindHeal(f)
 if not f.healButton or InCombatLockdown() then return end
 local b=f.healButton
 local spell=db.playerHealSpell;if f.unit=="pet" then spell=db.petHealSpell end
 -- With no healing binding, or on hostile units, preserve normal targeting.
 b:SetAttribute("unit",f.unit);b:SetAttribute("type1","target")
 b:SetAttribute("helpbutton1",spell and "maheal" or nil)
 b:SetAttribute("type-maheal",spell and "spell" or nil)
 b:SetAttribute("spell-maheal",spell)
 b:SetAttribute("checkselfcast",false);b:SetAttribute("checkfocuscast",false)
end

local function addPartyPet(f)
 local index=partyIndex(f.unit);if not index then return end
 local pet=CreateFrame("Button",nil,f,f.isPreview and "BackdropTemplate" or "SecureUnitButtonTemplate,BackdropTemplate")
 pet.unit="partypet"..index
 pet:SetSize(150,40);pet:SetPoint("TOPLEFT",f,"TOPRIGHT",6,-24)
 pet:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=10})
 pet:SetBackdropColor(.09,.07,.14,.96);pet:SetBackdropBorderColor(.65,.53,.78,1)
 pet.name=text(pet,10);pet.name:SetPoint("TOPLEFT",6,-5);pet.name:SetWidth(138);pet.name:SetJustifyH("LEFT")
 pet.hp=CreateFrame("StatusBar",nil,pet);pet.hp:SetPoint("TOPLEFT",6,-21);pet.hp:SetPoint("BOTTOMRIGHT",-6,5)
 pet.hp:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar");pet.hp:SetStatusBarColor(.20,.75,.55)
 local bg=pet.hp:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints();bg:SetColorTexture(.04,.03,.07,1)
 pet.value=text(pet.hp,9);pet.value:SetPoint("CENTER")
 if f.isPreview then
  pet.name:SetText("Pet • companion");pet.hp:SetMinMaxValues(0,100);pet.hp:SetValue(80);pet.value:SetText("800 / 1000")
 else
  pet:SetAttribute("unit",pet.unit);pet:SetAttribute("type1","target");pet:RegisterForClicks("AnyUp")
  pet:SetScript("OnEnter",function(self)GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetUnit(self.unit);GameTooltip:AddLine("Click to target this party member's pet.",1,.82,.45);GameTooltip:Show()end)
  pet:SetScript("OnLeave",function()GameTooltip:Hide()end)
  local heal=CreateFrame("Button",nil,pet,"SecureActionButtonTemplate")
  heal:SetAllPoints(pet.hp);heal:SetFrameLevel(pet:GetFrameLevel()+5)
  heal:RegisterForClicks("AnyUp");heal:SetAttribute("useOnKeyDown",false)
  pet.healButton=heal;bindHeal(pet)
  heal:SetScript("OnEnter",function(self)
   GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetUnit(pet.unit)
   GameTooltip:AddLine(db.playerHealSpell and ("Health click: "..db.playerHealSpell) or "Health click: select pet",1,.82,.45,true);GameTooltip:Show()
  end)
  heal:SetScript("OnLeave",function()GameTooltip:Hide()end)
  RegisterUnitWatch(pet)
 end
 f.partyPet=pet
end
local function updatePartyPet(f)
 local pet=f.partyPet;if not pet or f.isPreview then return end
 pcall(pet.name.SetFormattedText,pet.name,"Pet • %s",call(UnitName,pet.unit))
 local current,maximum=call(UnitHealth,pet.unit),call(UnitHealthMax,pet.unit)
 pcall(pet.hp.SetMinMaxValues,pet.hp,0,maximum);pcall(pet.hp.SetValue,pet.hp,current)
 pcall(pet.value.SetFormattedText,pet.value,"%s / %s",current,maximum)
end

local lowHealthCurve
if C_CurveUtil and C_CurveUtil.CreateColorCurve and UnitHealthPercent then
 local ok,curve=pcall(function()
  local c=C_CurveUtil.CreateColorCurve();c:SetType(Enum.LuaCurveType.Step)
  c:AddPoint(0,CreateColor(1,.04,.02,0))
  c:AddPoint(.000001,CreateColor(1,.04,.02,1))
  c:AddPoint(.30,CreateColor(1,.04,.02,0))
  c:AddPoint(1,CreateColor(1,.04,.02,0));return c
 end)
 if ok then lowHealthCurve=curve end
end
local function addPartyGlow(f)
 if not partyIndex(f.unit) then return end
 local glow=CreateFrame("Frame",nil,f);glow:SetAllPoints(f);glow:EnableMouse(false)
 glow:SetFrameLevel(f:GetFrameLevel()+3);glow:SetAlpha(0)
 local halo=glow:CreateTexture(nil,"OVERLAY")
 halo:SetTexture("Interface\\AddOns\\MAUnitFrames\\Media\\PartyHealthGlow.tga")
 halo:SetPoint("TOPLEFT",f,"TOPLEFT",-18,18);halo:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",18,-18)
 halo:SetBlendMode("ADD");halo:SetVertexColor(1,.04,.02,1)
 f.lowHealthEdges={halo};f.lowHealthGlow=glow
 -- Health gates the parent opacity; the pulse only changes the child texture.
 -- Never animate the unit button, its text, or the shared party anchor.
 glow:SetScript("OnUpdate",function()
  halo:SetAlpha(.35+.65*(.5-.5*math.cos(GetTime()*2*math.pi/1.2)))
 end)
end
local function updatePartyGlow(f,sample)
 if not f.lowHealthGlow then return end
 local r,g,b,a=1,.04,.02,0
 if sample then a=f.unit=="party2" and 1 or 0
 else
  -- Let the native curve handle restricted combat health; never compare it in Lua.
  local ok=false
  if lowHealthCurve then
   ok=pcall(function()
    local color=UnitHealthPercent(f.unit,false,lowHealthCurve)
    local _,_,_,alpha=color:GetRGBA()
    f.lowHealthGlow:SetAlpha(alpha)
   end)
  end
  if ok then return end
  local hp,maxHP=public(call(UnitHealth,f.unit)),public(call(UnitHealthMax,f.unit))
  if type(hp)=="number" and type(maxHP)=="number" and maxHP>0 and hp>0 and hp/maxHP<.30 then a=1 end
 end
 f.lowHealthGlow:SetAlpha(a)
end

-- Separate native opacity gates keep restricted health and mana out of Lua arithmetic.
local lowManaCurve,healthyManaGateCurve
if C_CurveUtil and C_CurveUtil.CreateColorCurve then
 local ok,mana,health=pcall(function()
  local m=C_CurveUtil.CreateColorCurve();m:SetType(Enum.LuaCurveType.Step)
  m:AddPoint(0,CreateColor(1,1,1,1));m:AddPoint(.30,CreateColor(1,1,1,0));m:AddPoint(1,CreateColor(1,1,1,0))
  local h=C_CurveUtil.CreateColorCurve();h:SetType(Enum.LuaCurveType.Step)
  h:AddPoint(0,CreateColor(1,1,1,0));h:AddPoint(.30,CreateColor(1,1,1,1));h:AddPoint(1,CreateColor(1,1,1,1))
  return m,h
 end)
 if ok then lowManaCurve,healthyManaGateCurve=mana,health end
end
local function addPartyManaGlow(f)
 if not partyIndex(f.unit) then return end
 local gate=CreateFrame("Frame",nil,f);gate:SetAllPoints(f);gate:EnableMouse(false);gate:SetAlpha(0)
 gate:SetFrameLevel(f:GetFrameLevel()+2)
 local glow=CreateFrame("Frame",nil,gate);glow:SetAllPoints(gate);glow:EnableMouse(false);glow:SetAlpha(0)
 local halo=glow:CreateTexture(nil,"OVERLAY")
 halo:SetTexture("Interface\\AddOns\\MAUnitFrames\\Media\\PartyHealthGlow.tga")
 halo:SetPoint("TOPLEFT",f,"TOPLEFT",-18,18);halo:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",18,-18)
 halo:SetBlendMode("ADD");halo:SetVertexColor(.08,.40,1,1)
 glow:SetScript("OnUpdate",function()halo:SetAlpha(.35+.65*(.5-.5*math.cos(GetTime()*2*math.pi/1.2)))end)
 f.lowManaGate=gate;f.lowManaGlow=glow
end
local function updatePartyManaGlow(f,sample)
 if not f.lowManaGlow then return end
 f.lowManaGate:SetAlpha(0);f.lowManaGlow:SetAlpha(0)
 if sample then
  if f.unit=="party3" then f.lowManaGate:SetAlpha(1);f.lowManaGlow:SetAlpha(1) end
  return
 end
 if public(call(UnitIsDeadOrGhost,f.unit))==true or public(call(UnitIsConnected,f.unit))==false then return end
 -- Only the active resource counts; hidden shapeshift mana is not a warning.
 local activePower=public(call(UnitPowerType,f.unit))
 if activePower~=0 then return end
 local maximum=public(call(UnitPowerMax,f.unit,0))
 if type(maximum)=="number" and maximum<=0 then return end
 if lowManaCurve and healthyManaGateCurve and UnitPowerPercent and UnitHealthPercent then
  local ok=pcall(function()
   local _,_,_,manaAlpha=UnitPowerPercent(f.unit,0,false,lowManaCurve):GetRGBA()
   local _,_,_,healthAlpha=UnitHealthPercent(f.unit,false,healthyManaGateCurve):GetRGBA()
   f.lowManaGlow:SetAlpha(manaAlpha);f.lowManaGate:SetAlpha(healthAlpha)
  end)
  if ok then return end
  f.lowManaGate:SetAlpha(0);f.lowManaGlow:SetAlpha(0)
 end
 local mana=public(call(UnitPower,f.unit,0))
 local hp,maxHP=public(call(UnitHealth,f.unit)),public(call(UnitHealthMax,f.unit))
 if type(mana)=="number" and type(maximum)=="number" and maximum>0 and mana/maximum<.30
  and type(hp)=="number" and type(maxHP)=="number" and maxHP>0 and hp/maxHP>=.30 then
  f.lowManaGate:SetAlpha(1);f.lowManaGlow:SetAlpha(1)
 end
end

local petMoods={
 [1]={name="Unhappy",atlas="UI-PetMad",hint="Feed your pet suitable food to improve happiness."},
 [2]={name="Content",atlas="UI-PetNeutral",hint="Your pet is content. Feeding can make it happy."},
 [3]={name="Happy",atlas="UI-PetHappiness",hint="Your pet is happy."},
}
local function updatePetHappiness(f,sample)
 local button=f.happiness;if not button then return end
 local mood,damage
 if sample then mood,damage=3,125
 else mood,damage=call(C_PetInfo and C_PetInfo.GetPetHappiness or GetPetHappiness) end
 mood,damage=public(mood),public(damage)
 local state=type(mood)=="number" and petMoods[mood] or nil
 if not state then button.state=nil;button:Hide();return end
 button.state=state;button.damage=type(damage)=="number" and damage or nil
 if button.mood~=mood then
  local ok=button.icon.SetAtlas and pcall(button.icon.SetAtlas,button.icon,state.atlas)
  if not ok then
   button.icon:SetTexture("Interface\\PetPaperDollFrame\\UI-PetHappiness")
   local left=(3-mood)*.1875;button.icon:SetTexCoord(left,left+.1875,0,.359375)
  end
  button.mood=mood
 end
 button:Show()
end
local function showXPTooltip(f,owner)
 local current,maximum
 if f.isPreview then current,maximum=640,1000
 elseif f.unit=="pet" then current,maximum=call(GetPetExperience)
 else current,maximum=call(UnitXP,"player"),call(UnitXPMax,"player")end
 current,maximum=public(current),public(maximum)
 GameTooltip:SetOwner(owner,"ANCHOR_RIGHT")
 if type(current)~="number" or type(maximum)~="number" or maximum<=0 then
  GameTooltip:SetText("Experience");GameTooltip:AddLine("Experience details unavailable.",1,1,1);GameTooltip:Show();return
 end
 local usedNative=false
 if f.unit=="player" and not f.isPreview and ExhaustionTickMixin and ExhaustionTickMixin.ExhaustionToolTipText then
  -- Invoke Blizzard's tooltip builder with only the level-data interface it needs.
  local parent={GetLevelData=function()return current,maximum,public(call(UnitLevel,"player")),0 end}
  local proxy={GetParent=function()return parent end}
  local ok=pcall(ExhaustionTickMixin.ExhaustionToolTipText,proxy)
  usedNative=ok and GameTooltip:NumLines()>0
 end
 if not usedNative then
  GameTooltip:SetText(f.unit=="pet" and "Pet experience" or "Experience")
  GameTooltip:AddLine(string.format("%s / %s (%.0f%%)",current,maximum,100*current/maximum),1,1,1)
  if f.unit=="player" and not f.isPreview then
   local _,state,multiplier=call(GetRestState);state,multiplier=public(state),public(multiplier)
   if type(state)=="string" and type(multiplier)=="number" then
    if EXHAUST_TOOLTIP1 then GameTooltip:AddLine(string.format(EXHAUST_TOOLTIP1,state,multiplier*100),1,1,1,true)
    else GameTooltip:AddLine(string.format("%s: %.0f%% XP rate",state,multiplier*100),1,1,1,true)end
   end
  end
 end
 GameTooltip:AddLine(string.format("%s XP to next level",math.max(0,maximum-current)),1,.82,.45)
 if f.unit=="player" and not f.isPreview then
  local rested=public(call(GetXPExhaustion))
  if type(rested)=="number" and rested>0 then GameTooltip:AddLine(string.format("Rested XP available: %s",rested),.4,.7,1,true)end
 end
 GameTooltip:ClearAllPoints();GameTooltip:SetPoint("BOTTOMLEFT",owner,"TOPRIGHT",8,4);GameTooltip:Show()
end
local function updatePartyRole(f)
 if not f.partyRoleTag then return end
 local role
 if f.isPreview then role=({"TANK","HEALER","DAMAGER","DAMAGER"})[partyIndex(f.unit)]
 else role=public(call(UnitGroupRolesAssigned,f.unit)) end
 local names={TANK="TANK",HEALER="HEALER",DAMAGER="DPS"}
 local colors={TANK={.45,.75,1},HEALER={.4,1,.55},DAMAGER={1,.72,.35}}
 local color=colors[role or "NONE"] or {.7,.7,.7}
 f.partyRoleTag:SetText(names[role or "NONE"] or "UNASSIGNED")
 f.partyRoleTag:SetTextColor(color[1],color[2],color[3],1)
end
local function make(unit,preview)
 local frameName;if not preview then frameName="MAUF_"..unit end
 local f=CreateFrame("Button",frameName,UIParent,preview and "BackdropTemplate" or "SecureUnitButtonTemplate,BackdropTemplate")
 f:SetFrameStrata("MEDIUM")
 f.isPreview=preview
 local labels={party1="PARTY",target="TARGET",targettarget="TARGET OF TARGET",focus="FOCUS",focustarget="FOCUS TARGET"}
 if labels[unit] then
  f.roleLabel=text(f,10);f.roleLabel:SetText(labels[unit]);f.roleLabel:SetTextColor(1,.82,.45,1)
  f.roleLabel:SetPoint("BOTTOMLEFT",f,"TOPLEFT",9,3)
  f.roleLabel:SetShadowColor(0,0,0,1);f.roleLabel:SetShadowOffset(1,-1)
 end
 f.unit=unit
 MAUF.CreateComboDisplay(f)
 if partyIndex(unit) then
  f.partyRoleTag=text(f,11);f.partyRoleTag:SetPoint("BOTTOMRIGHT",f,"TOPRIGHT",-9,3)
  f.partyRoleTag:SetShadowColor(0,0,0,1);f.partyRoleTag:SetShadowOffset(1,-1)
  updatePartyRole(f)
 end
 f:SetSize(300,88);f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=12,insets={left=3,right=3,top=3,bottom=3}})
 f:SetBackdropColor(.10,.065,.16,.93);f:SetBackdropBorderColor(.88,.68,.30)
 f.portrait=f:CreateTexture(nil,"ARTWORK");f.portrait:SetSize(62,70);f.portrait:SetPoint("TOPLEFT",8,-9);f.portrait:SetTexCoord(.08,.92,.02,.98)
 f.name=text(f,11);f.name:SetPoint("TOPLEFT",78,-9);f.name:SetWidth(176);f.name:SetJustifyH("LEFT")
 f.level=text(f,12);f.level:SetPoint("TOPRIGHT",-10,-9);f.level:SetTextColor(1,.82,.45)
 f.hp=bar(f,-29,22,.13,.84,.62);f.power=bar(f,-54,18,.18,.43,.95)
 if not preview then
  local b=CreateFrame("Button",nil,f,"SecureActionButtonTemplate")
  b:SetAllPoints(f.hp);b:SetFrameLevel(f:GetFrameLevel()+5);b:RegisterForClicks("AnyUp");b:SetAttribute("useOnKeyDown",false)
  b:SetAttribute("type2","togglemenu")
  b:SetScript("OnEnter",function(self)
   local spell=db.playerHealSpell;if unit=="pet" then spell=db.petHealSpell end
   GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetUnit(unit)
   GameTooltip:AddLine(spell and ("Health click: "..spell.." (friendly units)") or "Health click: select unit",1,.82,.45,true);GameTooltip:Show()
  end)
  b:SetScript("OnLeave",function()GameTooltip:Hide()end)
  f.healButton=b;bindHeal(f)
 end
 if unit=="player" or unit=="pet" then
  f.xp=bar(f,-76,14,.65,.34,.95);f:SetHeight(98);f.portrait:SetHeight(80)
  if unit=="player" then
   local extension=f.xp:CreateTexture(nil,"ARTWORK",nil,2)
   extension:SetTexture("Interface\\TargetingFrame\\UI-StatusBar");extension:SetVertexColor(.25,.58,1,.65);extension:Hide()
   local tick=f.xp:CreateTexture(nil,"ARTWORK",nil,3);tick:SetColorTexture(.65,.85,1,.95);tick:SetWidth(2);tick:Hide()
   f.xp.restedExtension=extension;f.xp.restedTick=tick
  end
  f.xp:EnableMouse(true)
  f.xp:SetScript("OnEnter",function(self)showXPTooltip(f,self)end)
  f.xp:SetScript("OnLeave",function()GameTooltip:Hide()end)
  f.xp:SetScript("OnHide",function(self)if GameTooltip:IsOwned(self)then GameTooltip:Hide()end end)
 end
 if unit=="pet" then
  local b=CreateFrame("Button",nil,f);b:SetSize(20,20);b:SetPoint("TOPRIGHT",f,"TOPRIGHT",-38,-5)
  b.icon=b:CreateTexture(nil,"ARTWORK");b.icon:SetAllPoints()
  f.name:SetWidth(150);f.happiness=b
  b:SetScript("OnEnter",function(self)
   if not self.state then return end
   GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetText("Pet happiness: "..self.state.name)
   if self.damage then GameTooltip:AddLine(string.format("Damage: %.0f%%",self.damage),1,.82,.45)end
   GameTooltip:AddLine(self.state.hint,.9,.9,.9,true);GameTooltip:Show()
  end)
  b:SetScript("OnLeave",function()GameTooltip:Hide()end)
  updatePetHappiness(f,preview)
 end
 f.castLabelLayer=CreateFrame("Frame",nil,f);f.castLabelLayer:SetAllPoints(f);f.castLabelLayer:EnableMouse(false)
 f.cast=text(f.castLabelLayer,10);f.cast:SetPoint("TOPLEFT",f,"BOTTOMLEFT",8,-3);f.cast:SetWidth(284);f.cast:SetJustifyH("LEFT")
 if not preview and unit~="player" and unit~="pet" and not partyIndex(unit) then
  local b=CreateFrame("Button",nil,f,"SecureActionButtonTemplate")
  b:SetPoint("TOPLEFT",f,"BOTTOMLEFT",8,-1);b:SetSize(284,17)
  b:RegisterForClicks("AnyUp");b:SetAttribute("useOnKeyDown",false)
  local bg=b:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints();bg:SetColorTexture(.035,.025,.055,1);b.castBackground=bg
  b:SetScript("OnEnter",function(self)
   GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetText("Use "..(db.clickSpell or "None"))
   GameTooltip:AddLine("Left-click attempts this ability on this frame's unit. Range, cooldown and pet requirements still apply.",1,.85,.6,true)
   GameTooltip:Show()
  end)
  b:SetScript("OnLeave",function()GameTooltip:Hide()end)
  f.castButton=b
  f.cast:SetParent(f.castLabelLayer);f.cast:ClearAllPoints();f.cast:SetPoint("LEFT",b,"LEFT",3,0);f.cast:SetWidth(278)
  bindCast(f)
 end
 addPartyPet(f)
 MAUF.CreateCleanseAlerts(f)
 MAUF.CreateBuffMaintenance(f)
 f.nativeAuras=not preview and nativeAuras(f,unit) or nil
 f.auras={};for i=1,(f.nativeAuras and 0 or 24) do local a=CreateFrame("Button",nil,f);a:SetSize(20,20);a:SetPoint("TOPLEFT",f,"BOTTOMLEFT",8+(i-1)*24,-4);a.icon=a:CreateTexture(nil,"ARTWORK");a.icon:SetAllPoints();a:SetScript("OnEnter",function(self)if self.index then GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetUnitAura(unit,self.index,self.filter) end end);a:SetScript("OnLeave",function()GameTooltip:Hide()end);f.auras[i]=a end
 if not preview then
  f:SetAttribute("unit",unit);f:RegisterForClicks("AnyUp");f:SetAttribute("type1","target");f:SetAttribute("type2","togglemenu")
  f:SetScript("OnEnter",function(self)GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetUnit(unit);GameTooltip:AddLine("MA GS: item level × quality × slot weight.",1,.82,.45,true);GameTooltip:AddLine("Automatic inspection outside combat; manual Inspect takes priority. Missing data shows —.",.8,.8,.8,true);GameTooltip:Show()end);f:SetScript("OnLeave",function()GameTooltip:Hide()end)
 else
  f:SetFrameStrata("DIALOG");f:SetMovable(true);f:RegisterForDrag("LeftButton");f:SetScript("OnDragStart",function(self)if not InCombatLockdown() then (partyIndex(unit) and partyPreviewAnchor or self):StartMoving()end end)
  f:SetScript("OnDragStop",function(self)
   local moving=partyIndex(unit) and partyPreviewAnchor or self;moving:StopMovingOrSizing();if InCombatLockdown()then return end
   local x,y=moving:GetCenter();local scale=moving:GetEffectiveScale()/UIParent:GetEffectiveScale();local cx,cy=UIParent:GetCenter()
   db.positions[partyIndex(unit) and "party" or unit]={(x*scale-cx)/scale,(y*scale-cy)/scale}
   if partyIndex(unit) then positionParty()else position(frames[unit]);position(self)end
  end)
 end
 f.castMeter=CreateFrame("StatusBar",nil,f)
 local meter=f.castMeter;meter:SetPoint("TOPLEFT",f,"BOTTOMLEFT",8,-1);meter:SetSize(284,17)
 meter:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar");meter:SetStatusBarColor(.9,.58,.12)
 meter:SetFrameLevel(f:GetFrameLevel()+2);meter:EnableMouse(false)
 local bg=meter:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints();bg:SetColorTexture(.12,.07,.03,.95)
 meter.label=text(meter,10);meter.label:SetPoint("LEFT",3,0);meter.label:SetWidth(225);meter.label:SetJustifyH("LEFT")
 meter.timer=text(meter,10);meter.timer:SetPoint("RIGHT",-3,0);meter.timer:SetWidth(49);meter.timer:SetJustifyH("RIGHT");meter:Hide()
 if f.castButton then f.castButton:SetFrameLevel(meter:GetFrameLevel()+2) end
 f.castLabelLayer:SetFrameLevel(meter:GetFrameLevel()+3)
 if unit=="player" then MAUF.CreateHawks(f,preview) end
 addPartyGlow(f);addPartyManaGlow(f);position(f);f:Hide();return f
end
local nativeParents={}
local hiddenParent=CreateFrame("Frame",nil,UIParent);hiddenParent:Hide()
local function replaceNative(enabled)
 if InCombatLockdown() then return end
 for _,name in ipairs({"PlayerFrame","PetFrame","TargetFrame","FocusFrame","TargetFrameToT","FocusFrameToT","PartyFrame","CompactPartyFrame","PartyMemberFrame1","PartyMemberFrame2","PartyMemberFrame3","PartyMemberFrame4"})do
  local native=_G[name]
  if native then
   if enabled then
    if not nativeParents[native] then nativeParents[native]=native:GetParent() end
    native:SetParent(hiddenParent)
   elseif nativeParents[native] then native:SetParent(nativeParents[native]);nativeParents[native]=nil end
  end
 end
end
local function updateRestedExtension(f,current,maximum,sample)
 local xp=f.xp;local extension=xp.restedExtension
 if not extension then return end
 local rested=sample and 240 or public(call(GetXPExhaustion))
 if type(current)~="number" or type(maximum)~="number" or maximum<=0 or type(rested)~="number" or rested<=0 then
  extension:Hide();xp.restedTick:Hide();return
 end
 local start=math.max(0,math.min(1,current/maximum))
 local finish=math.max(start,math.min(1,(current+rested)/maximum))
 local width=xp:GetWidth()
 if finish<=start or width<=0 then extension:Hide();xp.restedTick:Hide();return end
 extension:ClearAllPoints();extension:SetPoint("TOPLEFT",xp,"TOPLEFT",width*start,0)
 extension:SetPoint("BOTTOMLEFT",xp,"BOTTOMLEFT",width*start,0);extension:SetWidth(width*(finish-start));extension:Show()
 xp.restedTick:ClearAllPoints();xp.restedTick:SetPoint("TOP",xp,"TOPLEFT",math.min(width-1,width*finish),0)
 xp.restedTick:SetPoint("BOTTOM",xp,"BOTTOMLEFT",math.min(width-1,width*finish),0);xp.restedTick:Show()
end
local function updateXP(f,sample)
 if not f.xp then return end
 local current,maximum
 if sample then current,maximum=640,1000
 elseif f.unit=="pet" then current,maximum=call(GetPetExperience)
 else current=call(UnitXP,"player");maximum=call(UnitXPMax,"player") end
 current,maximum=public(current),public(maximum)
 if type(current)=="number" and type(maximum)=="number" and maximum>0 then
  f.xp:SetMinMaxValues(0,maximum);f.xp:SetValue(current);f.xp.value:SetFormattedText("XP %s / %s (%.0f%%)",current,maximum,100*current/maximum);f.xp:Show()
 else f.xp:Hide() end
end
local function auraData(unit,index,filter)
 local api=C_UnitAuras
 local data=api and call(api.GetAuraDataByIndex,unit,index,filter)
 if data then return data end
 local fn=filter=="HELPFUL" and UnitBuff or UnitDebuff
 local name,icon,count,dispel,duration,expires=call(fn,unit,index)
 if public(name) then return {icon=icon,applications=count,duration=duration,expirationTime=expires} end
end
local function updateCastMeter(f,unit)
 local name,_,_,startMS,endMS=call(UnitCastingInfo,unit)
 local channel=false
 if public(name)==nil then name,_,_,startMS,endMS=call(UnitChannelInfo,unit);channel=true end
 name=public(name)
 if not name then f.castMeter:Hide();f.cast:Show();if f.castButton and f.castButton.castBackground then f.castButton.castBackground:SetAlpha(1)end;return end
 local meter=f.castMeter;meter.label:SetText(name)
 local start,finish=public(startMS),public(endMS)
 local valid=false
 if type(start)=="number" and type(finish)=="number" and finish>start then
  local duration=(finish-start)/1000;local remaining=math.max(0,finish/1000-GetTime())
  meter:SetMinMaxValues(0,duration);meter:SetValue(channel and remaining or duration-remaining)
  meter.timer:SetFormattedText("%.1fs",remaining);valid=true
 else
  -- Let native widgets handle restricted duration values without arithmetic.
  local getDuration=channel and UnitChannelDuration or UnitCastingDuration
  local ok=pcall(function()
   local duration=getDuration(unit)
   meter:SetTimerDuration(duration)
   meter.timer:SetFormattedText("%.1fs",duration:GetRemainingDuration())
  end)
  valid=ok
 end
 if f.castButton and f.castButton.castBackground then f.castButton.castBackground:SetAlpha(valid and 0 or 1)end
 if valid then meter:Show();f.cast:Hide()else meter:Hide();f.cast:Show()end
end
local function canClickEnemy(f)
 return f.castButton and db.clickSpell and public(call(UnitCanAttack,"player",f.unit))==true
  and public(call(UnitIsDeadOrGhost,f.unit))~=true
end
local function refresh(f)
 updatePartyRole(f)
 updatePartyPet(f)
 MAUF.RefreshCleanseAlerts(f)
 local u=f.unit
 updatePartyGlow(f);updatePartyManaGlow(f)
 updatePetHappiness(f)
 updateXP(f)
 -- Restricted values are sent straight to supported display widgets.
 local name=call(UnitName,u)
 local class=public(call(UnitIsPlayer,u))==true and public(call(UnitClass,u)) or nil
 if type(class)=="string" and class~="" then
  pcall(f.name.SetFormattedText,f.name,"%s | %s | GS: %s",name,class,MAUF.GearScore(u))
 else pcall(f.name.SetText,f.name,name) end
 local level=public(call(UnitLevel,u));f.level:SetText(type(level)=="number" and (level>0 and tostring(level) or "??") or "")
 local hp,mhp=call(UnitHealth,u),call(UnitHealthMax,u)
 do pcall(f.hp.SetMinMaxValues,f.hp,0,mhp);pcall(f.hp.SetValue,f.hp,hp);pcall(f.hp.value.SetFormattedText,f.hp.value,"%s / %s",hp,mhp) end
 local power,maxPower=call(UnitPower,u),call(UnitPowerMax,u)
 do pcall(f.power.SetMinMaxValues,f.power,0,maxPower);pcall(f.power.SetValue,f.power,power);pcall(f.power.value.SetFormattedText,f.power.value,"%s / %s",power,maxPower) end
 call(SetPortraitTexture,f.portrait,u)
 local cast=public(call(UnitCastingInfo,u)) or public(call(UnitChannelInfo,u));f.cast:SetText(cast and ("Casting: "..cast) or (canClickEnemy(f) and ("Use "..db.clickSpell) or ""))
 local prompt=not cast and canClickEnemy(f) and true or false
 if f.usePromptStyle~=prompt then
  f.usePromptStyle=prompt
  f.cast:SetFont("Fonts\\FRIZQT__.TTF",prompt and 12 or 10,"OUTLINE")
  f.cast:SetTextColor(1,prompt and .84 or .94,prompt and .25 or .81,1)
  f.cast:SetShadowColor(0,0,0,1);f.cast:SetShadowOffset(1,-1)
 end
 updateCastMeter(f,u)
 -- Native container owns combat updates, filters, textures and cooldowns.
 if f.nativeAuras then
  local gap=(cast or canClickEnemy(f)) and -20 or -1
  if f.auraGap~=gap then
   f.nativeAuras:ClearAllPoints();f.nativeAuras:SetPoint("TOPLEFT",f,"BOTTOMLEFT",8,gap);f.auraGap=gap
  end
  return
 end
 local displayed=0
 for i,a in ipairs(f.auras) do
  local filter=i<=12 and "HELPFUL" or "HARMFUL";local idx=i<=12 and i or i-12
  local info=auraData(u,idx,filter)
  if info then
   -- Pass restricted icon values directly to the texture, never filter them out.
   a.icon:SetTexture(info.icon);a.index=idx;a.filter=filter
   a:ClearAllPoints();a:SetPoint("TOPLEFT",f,"BOTTOMLEFT",8+(displayed%12)*24,(cast and -20 or -4)-math.floor(displayed/12)*24)
   displayed=displayed+1;a:Show()
  else a.index=nil;a:Hide()end
 end
end
local function apply()
 if InCombatLockdown() then print("MA Unit Frames: change live mode after combat.");return end
 replaceNative(db.enabled)
 for _,f in pairs(frames)do
  position(f);bindCast(f);bindHeal(f)
  if f.partyPet then bindHeal(f.partyPet) end
  if partyIndex(f.unit) then
   if db.enabled then RegisterStateDriver(f,"visibility","[group:raid] hide; [@"..f.unit..",exists] show; hide")
   else UnregisterStateDriver(f,"visibility");f:Hide()end
  elseif db.enabled then RegisterUnitWatch(f)else UnregisterUnitWatch(f);f:Hide()end
 end
end
local function preview()
 if InCombatLockdown() then print("MA Unit Frames: preview is available outside combat.");return end
 local show=true
 for _,u in ipairs(units)do local f=previews[u];position(f);updatePetHappiness(f,true);updateXP(f,true);updatePartyGlow(f,true);updatePartyManaGlow(f,true);f:SetShown(show);f.name:SetText("PREVIEW • "..u);f.hp:SetMinMaxValues(0,100);f.hp:SetValue(72);f.hp.value:SetText("720 / 1000");f.power:SetMinMaxValues(0,100);f.power:SetValue(64);f.power.value:SetText("640 / 1000");f.level:SetText("30");f.cast:SetText("Example cast • drag to position");f.portrait:SetTexture("Interface\\Icons\\Ability_Hunter_BeastTaming");for i,a in ipairs(f.auras)do a:ClearAllPoints();a:SetPoint("TOPLEFT",f,"BOTTOMLEFT",8+((i-1)%12)*24,-20-math.floor((i-1)/12)*24);a.icon:SetTexture("Interface\\Icons\\Spell_Nature_Rejuvenation");a:Show()end end
end
local function button(parent,label,y,fn)
 local b=CreateFrame("Button",nil,parent,"UIPanelButtonTemplate");b:SetSize(310,28);b:SetPoint("TOP",0,y);b:SetText(label);b:SetScript("OnClick",fn);return b
end
local rolePanel
local function roleSettings()
 if InCombatLockdown() then print("MA Unit Frames: change your role outside combat.");return end
 if not rolePanel then
  rolePanel=CreateFrame("Frame",nil,UIParent,"BackdropTemplate");rolePanel:SetSize(360,300);rolePanel:SetPoint("CENTER");rolePanel:SetFrameStrata("TOOLTIP")
  rolePanel:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=16});rolePanel:SetBackdropColor(.12,.08,.18,.98)
  local title=text(rolePanel,18);title:SetPoint("TOP",0,-20);title:SetText("MY GROUP ROLE")
  rolePanel.status=text(rolePanel,12);rolePanel.status:SetPoint("TOP",0,-50)
  local function update()
   local role=public(call(UnitGroupRolesAssigned,"player"))
   rolePanel.status:SetText("Current: "..(({TANK="Tank",HEALER="Healer",DAMAGER="Damage",NONE="Unassigned"})[role or "NONE"] or "Unassigned"))
  end
  for i,entry in ipairs({{"Tank","TANK"},{"Healer","HEALER"},{"Damage","DAMAGER"},{"Clear role","NONE"}})do
   button(rolePanel,entry[1],-75-(i-1)*34,function()
    if InCombatLockdown() then print("MA Unit Frames: change roles outside combat.");return end
    if type(UnitSetRole)~="function" then print("MA Unit Frames: role assignment is unavailable in this client.");return end
    local ok=pcall(UnitSetRole,"player",entry[2])
    if not ok then print("MA Unit Frames: the game did not accept that role change.");return end
    C_Timer.After(.2,function()update();local actual=public(call(UnitGroupRolesAssigned,"player"));if actual==entry[2] then print("MA Unit Frames: your group role is now "..entry[1]..".")else print("MA Unit Frames: role not confirmed. Join a group and check whether role changes are allowed.")end end)
   end)
  end
  local note=text(rolePanel,10);note:SetPoint("TOP",0,-215);note:SetWidth(315);note:SetText("Sets your Blizzard group role. This is separate from the raid Main Tank assignment and MA Encounter's assist selection.")
  button(rolePanel,"Close",-260,function()rolePanel:Hide()end)
  rolePanel:SetScript("OnShow",update)
  rolePanel:RegisterEvent("PLAYER_ROLES_ASSIGNED");rolePanel:RegisterEvent("GROUP_ROSTER_UPDATE");rolePanel:RegisterEvent("PLAYER_REGEN_DISABLED")
  rolePanel:SetScript("OnEvent",function(_,event)if event=="PLAYER_REGEN_DISABLED" then rolePanel:Hide()else update()end end)
 end
 rolePanel:Show()
end
local function settings()
 if InCombatLockdown() then print("MA Unit Frames: open layout settings outside combat.");return end
 if not panel then
 panel=CreateFrame("Frame","MAUnitFramesSettings",UIParent,"BackdropTemplate");panel:SetSize(400,710);panel:SetPoint("CENTER");panel:SetFrameStrata("FULLSCREEN_DIALOG");panel:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=16});panel:SetBackdropColor(.12,.08,.18,.98)
 local title=text(panel,22);title:SetPoint("TOP",0,-22);title:SetText("MA UNIT FRAMES • 0.1.58")
 local note=text(panel,12);note:SetPoint("TOP",0,-58);note:SetWidth(350);note:SetText("Player, pet, target, focus and four party members.\nDrag any party sample to move the whole group.\nRed glow: below 30% health (party 2 sample).")
 panel.live=button(panel,"",-122,function()if InCombatLockdown()then return end db.enabled=not db.enabled;apply();panel.live:SetText(db.enabled and "Live frames: On" or "Live frames: Off")end)
 local hint=text(panel,12);hint:SetPoint("TOP",0,-166);hint:SetText("Layout unlocked • drag any sample frame")
 button(panel,"Cycle size: 85% / 100% / 115%",-196,function()if InCombatLockdown()then return end db.scale=db.scale==1 and 1.15 or db.scale==1.15 and .85 or 1;apply();for _,f in pairs(previews)do position(f)end end)
 button(panel,"Reset positions",-233,function()if InCombatLockdown()then return end db.positions={};apply();for _,f in pairs(previews)do position(f)end end)
 panel:SetScript("OnHide",function()partyPreviewAnchor:StopMovingOrSizing();for _,f in pairs(previews)do f:StopMovingOrSizing();f:Hide()end end)
 local title=text(panel,12);title:SetPoint("TOP",0,-275);title:SetText("Click ability — exact spell name or spell ID")
 local input=CreateFrame("EditBox",nil,panel,"InputBoxTemplate");input:SetSize(290,24);input:SetPoint("TOP",0,-298);input:SetAutoFocus(false);panel.spellInput=input
 button(panel,"Save click ability",-330,function()
  if InCombatLockdown()then return end
  local query=input:GetText():match("^%s*(.-)%s*$")
  local info=C_Spell and call(C_Spell.GetSpellInfo,tonumber(query) or query)
  local name=info and public(info.name)
  if not name then name=public(call(GetSpellInfo,tonumber(query) or query)) end
  if not name then print("MA Unit Frames: spell not found. Enter its exact name or spell ID.");return end
  db.clickSpell=name;input:SetText(name);input:ClearFocus();apply()
  print("MA Unit Frames: cast-area left-click set to "..name..". You must know the ability to use it.")
 end)
 button(panel,"Clear click ability",-365,function()if InCombatLockdown()then return end db.clickSpell=nil;input:SetText("");apply()end)
 local function healOption(label,key,y)
  local title=text(panel,12);title:SetPoint("TOP",0,y);title:SetText(label.." — spell name or ID")
  local box=CreateFrame("EditBox",nil,panel,"InputBoxTemplate");box:SetSize(290,23);box:SetPoint("TOP",0,y-23);box:SetAutoFocus(false)
  panel[key]=box
  button(panel,"Save / clear "..label:lower(),y-51,function()
   if InCombatLockdown()then return end
   local query=box:GetText():match("^%s*(.-)%s*$")
   if query=="" then db[key]=nil
   else
    local info=C_Spell and call(C_Spell.GetSpellInfo,tonumber(query) or query)
    local name=info and public(info.name) or public(call(GetSpellInfo,tonumber(query) or query))
    if not name then print("MA Unit Frames: spell not found. Enter an exact name or ID.");return end
    db[key]=name;box:SetText(name)
   end
   box:ClearFocus();apply();print("MA Unit Frames: "..label.." set to "..(db[key] or "none")..".")
  end)
 end
 healOption("Player heal","playerHealSpell",-405)
 healOption("Pet heal","petHealSpell",-495)
 button(panel,"My group role: Tank / Healer / Damage",-590,roleSettings)
 button(panel,"Party & pet audio alerts",-630,MAUF.ShowAudioSettings)
 button(panel,"Close / lock layout",-670,function()panel:Hide()end)
 end
 panel.live:SetText(db.enabled and "Live frames: On" or "Live frames: Off");panel.spellInput:SetText(db.clickSpell or "");panel.playerHealSpell:SetText(db.playerHealSpell or "");panel.petHealSpell:SetText(db.petHealSpell or "");panel:Show();preview()
end
local ev=CreateFrame("Frame");ev:RegisterEvent("PLAYER_LOGIN");ev:RegisterEvent("PLAYER_REGEN_DISABLED")
ev:SetScript("OnEvent",function(_,event)
 if event=="PLAYER_REGEN_DISABLED"then if panel then panel:Hide() end;for _,f in pairs(previews)do f:StopMovingOrSizing();f:Hide()end return end
 MAUnitFramesDB=MAUnitFramesDB or {};db=MAUnitFramesDB;db.positions=db.positions or {};db.scale=db.scale or 1
 for _,u in ipairs(units)do frames[u]=make(u,false);previews[u]=make(u,true)end
 apply();print("|cffffd58aMA Unit Frames 0.1.58:|r /mauf opens setup. Preview first; live frames start off.")
end)
local elapsed=0;ev:SetScript("OnUpdate",function(_,dt)if not db or not db.enabled then return end elapsed=elapsed+dt;if elapsed<.15 then return end elapsed=0;for _,f in pairs(frames)do if f:IsShown()then refresh(f)end end end)
SLASH_MAUNITFRAMES1="/mauf";SlashCmdList.MAUNITFRAMES=function(msg)if msg=="nativeaudio" then MAUF.ToggleNativePartyAudio()elseif msg=="audiohistory" then MAUF.AudioHistory()elseif msg=="audiocheck" then MAUF.AudioDiagnostic()elseif msg=="audio" then MAUF.ShowAudioSettings()elseif msg=="gsdebug" then MAUF.DebugInspect()elseif msg=="role" then roleSettings()else settings()end end






