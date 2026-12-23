-- MA Encounter 0.3.140 - starred large critical hits.
-- This addon DOES NOT alter Blizzard's XP/status manager, action bars, or protected click target widgets.
-- Combat-restricted values are passed directly to Blizzard widgets, never compared or calculated in Lua.
local ADDON, NS = ...
-- Read the installed addon's TOC version so the /ae window reports the actual package.
local function AddonVersion()
  local getter = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
  if type(getter)=="function" then
    local ok,version = pcall(getter,ADDON,"Version")
    if ok and type(version)=="string" and version~="" then return version end
  end
  return "0.3.140"
end
local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
local TIERS = {
  normal = {label="NORMAL", rgb={.73,.84,.95}, aura="normal", badge="badge_chevrons"},
  rare   = {label="RARE", rgb={.41,.93,.90}, aura="rare", badge="badge_crown_gold"},
  elite  = {label="ELITE", rgb={1,.71,.30}, aura="elite", badge="badge_rare"},
  boss   = {label="BOSS", rgb={.88,.57,1}, aura="boss", badge="badge_crown_arcane"},
  epic   = {label="WORLD BOSS", rgb={1,.79,.43}, aura="epic", badge="badge_crown_epic"},
  player = {label="", rgb={.67,.87,1}, aura="player", badge=nil},
  pet    = {label="", rgb={.95,.78,.51}, aura="pet", badge=nil},
}
local DEFAULTS={scale=1, plateScale=.58, locked=true, showPlayer=false, showPet=false,
  showXP=true, showImplied=true, showList=true, showHUD=true, showNameplates=false, showFriendlyPlates=false,
  showSkinningIndicator=true, compactPlates=true, inactivePlateAlpha=.40, stackPlates=true,
  glow=true, simpleGlow=true, ambient=true, combatPulse=true, lowHealth=true, showBadges=true, cleanNative=true, plateInterior=false, cinematic=true,
  grayTapDenied=true, showPlayerClass=true, showFloatingText=true, sidewaysDamage=true, damageTextScale=1.3, showPvpStatus=true, intensity=.7,
  plateStyle=0, simpleValue=1,
  simpleColor={r=.05,g=.78,b=1},
  targetPos={x=20,y=176}, impliedPos={x=322,y=78}, listPos={x=340,y=-115},
  playerPos={x=-310,y=-176}, petPos={x=-352,y=-269}, pvpPos={x=0,y=250}}
local db
local frames, plateByToken, units = {}, {}, {}
local nativeHistory = setmetatable({}, {__mode="k"})
local nativeAlphaGuard = setmetatable({}, {__mode="k"})
local nativeAlphaHooked = setmetatable({}, {__mode="k"})
local nativePartOwner = setmetatable({}, {__mode="k"})
local eventFrame=CreateFrame("Frame")
local showTest=false
local previewTier="epic"
local panels={}
local rows={}
local optionsFrame, optionsControls
local refreshTimer=0
local MAX_ROWS=5

local function Say(msg) DEFAULT_CHAT_FRAME:AddMessage("|cffc787ffMA Encounter|r: "..msg) end
local function Secret(v) return issecretvalue and issecretvalue(v) or false end
local function Public(v) if Secret(v) then return nil end return v end
local function NPCReaction(unit)
  local reaction=UnitReaction and Public(UnitReaction(unit,"player"))
  if type(reaction)=="number" and reaction<=2 then
    local guid=UnitGUID and Public(UnitGUID(unit))
    if type(guid)=="string" and guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-10303%-") then return 4 end
    if not guid and UnitName and Public(UnitName(unit))=="Storm Shadowhoof" then return 4 end
  end
  return reaction
end
local function IsNumber(n) return type(n)=="number" and n==n end
local function IsCombat() return InCombatLockdown and InCombatLockdown() end
local function MakeText(frame,size,align)
  local t=frame:CreateFontString(nil,"OVERLAY")
  t:SetFont("Fonts\\FRIZQT__.TTF",size,"OUTLINE")
  t:SetJustifyH(align or "LEFT")
  t:SetShadowColor(0,0,0,1);t:SetShadowOffset(1,-1)
  t:SetWordWrap(false)
  return t
end
local function CopyPosition(p) return {x=p.x,y=p.y} end
local function LoadDB()
  if type(AetherEncounterDB)~="table" then AetherEncounterDB={} end
  db=AetherEncounterDB
  for k,v in pairs(DEFAULTS) do
    if db[k]==nil then db[k]=type(v)=="table" and CopyPosition(v) or v end
  end
  for _,k in ipairs({"targetPos","impliedPos","listPos","playerPos","petPos","pvpPos"}) do
    local p=db[k]
    if type(p)~="table" or not IsNumber(p.x) or not IsNumber(p.y) then db[k]=CopyPosition(DEFAULTS[k]) end
  end
  if not IsNumber(db.scale) then db.scale=1 end
  if not IsNumber(db.plateScale) then db.plateScale=.58 end
  -- Migrate only the old untouched default, not a player's custom setting.
  if (tonumber(db.settingsVersion) or 0)<3 then
    if db.plateScale==.9 then db.plateScale=.58 end
    db.settingsVersion=3
  end
  if not IsNumber(db.intensity) then db.intensity=.7 end
  if not IsNumber(db.inactivePlateAlpha) then db.inactivePlateAlpha=.40 end
  db.inactivePlateAlpha=math.max(.35,math.min(1,db.inactivePlateAlpha))
  if not db.clarityRevision2 then
    if math.abs(db.inactivePlateAlpha-.65)<.001 then db.inactivePlateAlpha=.40 end
    db.clarityRevision2=true
  end
  if not IsNumber(db.plateStyle) then db.plateStyle=0 end
  db.plateStyle=math.max(0,math.min(3,math.floor(db.plateStyle)))
  if not IsNumber(db.simpleValue) then db.simpleValue=1 end
  db.simpleValue=math.max(.25,math.min(1,db.simpleValue))
  if type(db.simpleColor)~="table" or not IsNumber(db.simpleColor.r) or not IsNumber(db.simpleColor.g) or not IsNumber(db.simpleColor.b) then
    db.simpleColor={r=.05,g=.78,b=1}
  else
    db.simpleColor={r=math.max(0,math.min(1,db.simpleColor.r)),g=math.max(0,math.min(1,db.simpleColor.g)),b=math.max(0,math.min(1,db.simpleColor.b))}
  end
  db.scale=math.max(.65,math.min(1.5,db.scale))
  db.plateScale=math.max(.4,math.min(1.2,db.plateScale))
  db.intensity=math.max(0,math.min(1,db.intensity))
end
local FLOATING_TEXT_CVARS={
  "floatingCombatTextCombatDamage_v2",
  "floatingCombatTextCombatDamageAllAutos_v2",
  "floatingCombatTextCombatHealing_v2",
  "floatingCombatTextCombatLogPeriodicSpells_v2",
  "floatingCombatTextPetMeleeDamage_v2",
  "floatingCombatTextPetSpellDamage_v2",
  "floatingCombatTextDodgeParryMiss_v2",
  "floatingCombatTextDamageReduction_v2",
}
local function SetCVarSafe(name,value)
  local setter=C_CVar and C_CVar.SetCVar or SetCVar
  if type(setter)~="function" then return false end
  return pcall(setter,name,value and "1" or "0")
end
local SIDEWAYS_DAMAGE_CVARS={
  classicStyleWorldText="1",
  floatingCombatTextCombatDamageDirectionalScale_v2="2",
  floatingCombatTextCombatDamageDirectionalOffset_v2="3",
}
local function ApplySidewaysDamage(enabled)
  if not db then return end
  local getter=C_CVar and C_CVar.GetCVar or GetCVar
  local setter=C_CVar and C_CVar.SetCVar or SetCVar
  if type(getter)~="function" or type(setter)~="function" then return end
  if type(db.previousDamageMovement)~="table" then db.previousDamageMovement={} end
  for name,preset in pairs(SIDEWAYS_DAMAGE_CVARS) do
    local ok,current=pcall(getter,name)
    if ok and not Secret(current) and current~=nil and current~="" then
      current=tostring(current)
      local previous=db.previousDamageMovement[name]
      if enabled then
        if previous==nil then db.previousDamageMovement[name]=current end
        if tonumber(current)~=tonumber(preset) then pcall(setter,name,preset) end
      elseif previous~=nil then
        -- Do not undo another addon's or the user's later change.
        if tonumber(current)==tonumber(preset) then
          local restored,result=pcall(setter,name,previous)
          if restored and result~=false then db.previousDamageMovement[name]=nil end
        else db.previousDamageMovement[name]=nil end
      end
    end
  end
end
local function SideDamageHost(unit)
  local p=plateByToken[unit]
  if not p or not db or not db.showNameplates then return nil end
  local ok,attack=pcall(UnitCanAttack,"player",unit)
  if not ok or Public(attack)~=true then return nil end
  return db.plateStyle==0 and p or p.simpleFrame
end
local function ApplyFloatingText(enabled)
  -- Retire the ineffective native-motion preset and restore previous movement.
  ApplySidewaysDamage(false)
  NS.SetSideDamageScale(db.damageTextScale)
  local custom=NS.ConfigureSideDamage(enabled and db.sidewaysDamage and db.showNameplates,SideDamageHost)
  SetCVarSafe("enableFloatingCombatText",enabled)
  for _,name in ipairs(FLOATING_TEXT_CVARS) do
    local outgoing=name=="floatingCombatTextCombatDamage_v2" or name=="floatingCombatTextCombatDamageAllAutos_v2"
      or name=="floatingCombatTextCombatLogPeriodicSpells_v2" or name=="floatingCombatTextPetMeleeDamage_v2"
      or name=="floatingCombatTextPetSpellDamage_v2" or name=="floatingCombatTextDodgeParryMiss_v2"
    SetCVarSafe(name,enabled and not (custom and outgoing))
  end
end
local function ApplyPlateStacking()
  if not db or IsCombat() then return end
  local getter=C_CVar and C_CVar.GetCVar or GetCVar
  local setter=C_CVar and C_CVar.SetCVar or SetCVar
  if type(getter)~="function" or type(setter)~="function" then return end
  local ok,current=pcall(getter,"nameplateMotion")
  if not ok or current==nil then return end
  current=tostring(current)
  if db.stackPlates and db.showNameplates then
    if db.previousNameplateMotion==nil then db.previousNameplateMotion=current end
    if current~="1" then pcall(setter,"nameplateMotion","1") end
  elseif db.previousNameplateMotion~=nil then
    -- Restore only our own change, preserving later changes by the user.
    if current=="1" then pcall(setter,"nameplateMotion",db.previousNameplateMotion) end
    db.previousNameplateMotion=nil
  end
end
local function Classification(unit)
  if not UnitExists(unit) then return "normal" end
  local c=Public(UnitClassification(unit))
  if c=="worldboss" then return "epic" end
  if c=="boss" then return "boss" end
  -- Dungeon trash often reports elite. Reserve crowns for actual boss tokens
  -- and rare classifications; entering a dungeon never promotes a unit.
  for i=1,5 do
    local boss="boss"..i
    if UnitExists(boss) and UnitIsUnit and Public(UnitIsUnit(unit,boss))==true then return "boss" end
  end
  if c=="rare" or c=="rareelite" then return "rare" end
  if c=="elite" then return "elite" end
  return "normal"
end
local function LevelText(unit)
  local n=Public(UnitLevel(unit))
  if type(n)~="number" then return "?" end
  return n<0 and "??" or tostring(n)
end
local function MakeBar(parent,width,height,x,y,tex)
  local bg=parent:CreateTexture(nil,"BORDER")
  bg:SetPoint("TOPLEFT",parent,"TOPLEFT",x-2,y+2)
  bg:SetSize(width+4,height+4)
  bg:SetColorTexture(.014,.026,.034,.96)
  local bar=CreateFrame("StatusBar",nil,parent)
  bar:SetSize(width,height)
  bar:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
  bar:SetStatusBarTexture(MEDIA.."bar_"..(tex or "hp")..".tga")
  bar:SetStatusBarColor(1,1,1,1)
  bar:SetMinMaxValues(0,100);bar:SetValue(100)
  bar.aetherBackground=bg
  return bar
end
-- Health-percent labels must render in a frame ABOVE the StatusBar's fill.
-- Text created on a sibling/parent frame can be covered by the StatusBar as
-- its colored fill moves behind the numeral. The child overlay never captures
-- mouse input and does not alter health-bar values or the native nameplate.
local function MakeHealthPercent(bar,size,width,inset)
  local textLayer=CreateFrame("Frame",nil,bar)
  textLayer:SetAllPoints(bar)
  textLayer:SetFrameLevel(bar:GetFrameLevel()+5)
  textLayer:EnableMouse(false)
  local pct=MakeText(textLayer,size,"RIGHT")
  pct:SetFont("Fonts\\FRIZQT__.TTF",size,"THICKOUTLINE")
  pct:SetTextColor(1,1,1,1)
  pct:SetShadowColor(0,0,0,1)
  pct:SetShadowOffset(1,-1)
  pct:SetPoint("RIGHT",textLayer,"RIGHT",-(inset or 4),0)
  pct:SetWidth(width or 54)
  return pct
end
local function SetUnitName(label,unit,fallback)
  local name=UnitName(unit)
  if Secret(name) then label:SetText(name)
  elseif name then label:SetText(name)
  else label:SetText(fallback or "Unknown") end
end
local function HealthPercent(unit,text)
  if text.maHealthValues then
    -- Pass raw values directly to the widget; no Lua arithmetic or branching
    -- on health values, which may be protected during combat.
    text:SetFormattedText("%.0f/%.0f",UnitHealth(unit),UnitHealthMax(unit))
    return
  end
  if UnitHealthPercent and CurveConstants and CurveConstants.ScaleTo100 then
    text:SetFormattedText("%.0f%%",UnitHealthPercent(unit,true,CurveConstants.ScaleTo100))
  else
    local curr,maxv=UnitHealth(unit),UnitHealthMax(unit)
    if not Secret(curr) and not Secret(maxv) and type(maxv)=="number" and maxv>0 then
      text:SetFormattedText("%.0f%%",curr/maxv*100)
    else text:SetText("HP") end
  end
end
-- When another player owns a mob's tap, Forever's UnitIsTapDenied reports
-- that this character does not qualify for kill/loot credit. It also respects
-- shared taps, unlike guessing from the mob's threat target or health value.
-- Do not treat player-controlled units as gray tapped monsters.
local function IsTapDenied(unit)
  if not db or not db.grayTapDenied or not UnitIsTapDenied then return false end
  local isPlayer = UnitIsPlayer and Public(UnitIsPlayer(unit))
  if isPlayer==true then return false end
  local isControlled = UnitPlayerControlled and Public(UnitPlayerControlled(unit))
  if isControlled==true then return false end
  return Public(UnitIsTapDenied(unit))==true
end
local function UpdateTapAppearance(bar,unit)
  if not bar then return end
  local denied=IsTapDenied(unit)
  if bar.aetherTapDenied==denied then return end
  bar.aetherTapDenied=denied
  -- Separate grayscale texture, rather than tinting the cyan-green original.
  -- Changing only this status bar avoids affecting its parent art/level text.
  bar:SetStatusBarTexture(MEDIA..(denied and "bar_tapped.tga" or "bar_hp.tga"))
  bar:SetStatusBarColor(1,1,1,1)
end
local function UpdateHealth(bar,text,unit)
  -- Widget setters are secret-safe; no comparisons or arithmetic with protected values.
  bar:SetMinMaxValues(0,UnitHealthMax(unit))
  bar:SetValue(UnitHealth(unit))
  UpdateTapAppearance(bar,unit)
  if text then HealthPercent(unit,text) end
end
-- The client exposes hostile/neutral reaction, not each creature's server-side
-- aggro radius. Do not infer safety from quest-trivial level: trivial mobs can
-- still aggro at close range. Red therefore means hostile at every level;
-- green means neutral reaction; gray retains the tapped-by-another cue.
local function UpdatePlateDisposition(bar,unit)
  if not bar then return end
  if IsTapDenied(unit) then
    if bar.aetherDisposition=="tapped" then return end
    bar.aetherDisposition="tapped"
    bar.aetherTextureMode="tapped"
    bar:SetStatusBarTexture(MEDIA.."bar_tapped.tga")
    bar:SetStatusBarColor(1,1,1,1)
    return
  end
  local isPlayer=UnitIsPlayer and Public(UnitIsPlayer(unit))
  local controlled=UnitPlayerControlled and Public(UnitPlayerControlled(unit))
  if isPlayer==true or controlled==true then
    local textureMode=bar.aetherRound and "round" or "default"
    if bar.aetherDisposition=="default" and bar.aetherTextureMode==textureMode then return end
    bar.aetherDisposition="default"
    bar.aetherTextureMode=textureMode
    bar:SetStatusBarTexture(bar.aetherRound and MEDIA.."bar_round.tga" or MEDIA.."bar_hp.tga")
    bar:SetStatusBarColor(1,1,1,1)
    return
  end
  -- Unfriendly (3) alone does not imply aggression. Everlook's quest
  -- giver can also report a hostile faction despite remaining passive.
  local reaction=NPCReaction(unit)
  if type(reaction)=="number" and reaction>=1 and reaction<=2 then
    local disposition="hostile"
    local textureMode=bar.aetherRound and "round" or "square"
    if bar.aetherDisposition==disposition and bar.aetherTextureMode==textureMode then return end
    bar.aetherDisposition=disposition
    bar.aetherTextureMode=textureMode
    bar:SetStatusBarTexture(bar.aetherRound and MEDIA.."bar_round.tga" or "Interface\\Buttons\\WHITE8X8")
    bar:SetStatusBarColor(1,.18,.20,1)
  elseif reaction==4 or reaction==3 then
    local textureMode=bar.aetherRound and "round" or "square"
    if bar.aetherDisposition=="neutral" and bar.aetherTextureMode==textureMode then return end
    bar.aetherDisposition="neutral"
    bar.aetherTextureMode=textureMode
    bar:SetStatusBarTexture(bar.aetherRound and MEDIA.."bar_round.tga" or "Interface\\Buttons\\WHITE8X8")
    bar:SetStatusBarColor(.28,.92,.38,1)
  else
    local textureMode=bar.aetherRound and "round" or "default"
    if bar.aetherDisposition=="default" and bar.aetherTextureMode==textureMode then return end
    bar.aetherDisposition="default"
    bar.aetherTextureMode=textureMode
    bar:SetStatusBarTexture(bar.aetherRound and MEDIA.."bar_round.tga" or MEDIA.."bar_hp.tga")
    bar:SetStatusBarColor(1,1,1,1)
  end
end
local lowCurve
local function SetupLowCurve()
  if not (C_CurveUtil and C_CurveUtil.CreateColorCurve and Enum and Enum.LuaCurveType and CreateColor) then return end
  local ok,c=pcall(function()
    local curve=C_CurveUtil.CreateColorCurve()
    curve:SetType(Enum.LuaCurveType.Step)
    curve:AddPoint(0,CreateColor(1,.21,.32,1))
    curve:AddPoint(.25,CreateColor(1,.21,.32,0))
    curve:AddPoint(1,CreateColor(1,.21,.32,0))
    return curve
  end)
  if ok then lowCurve=c end
end
local function UpdateLow(frame,unit)
  if not frame.lowGlow then return end
  if not db.lowHealth then frame.lowGlow:SetAlpha(0);return end
  if lowCurve and UnitHealthPercent then
    local color=UnitHealthPercent(unit,true,lowCurve)
    if color then frame.lowGlow:SetAlpha(select(4,color:GetRGBA())) end
  else
    local h,m=UnitHealth(unit),UnitHealthMax(unit)
    if not Secret(h) and not Secret(m) and type(m)=="number" and m>0 then
      frame.lowGlow:SetAlpha(h/m<.25 and .7 or 0)
    else frame.lowGlow:SetAlpha(0) end
  end
end
local function AnimateAlpha(texture,low,high,speed)
  local ag=texture:CreateAnimationGroup()
  ag:SetLooping("BOUNCE")
  local a=ag:CreateAnimation("Alpha")
  a:SetFromAlpha(low);a:SetToAlpha(high);a:SetDuration(speed)
  a:SetSmoothing("IN_OUT");a:SetOrder(1)
  ag:Play()
  return ag
end
local function AddEffects(frame)
  local ambient=frame:CreateTexture(nil,"BACKGROUND",nil,0)
  ambient:SetAllPoints(frame)
  ambient:SetBlendMode("ADD")
  frame.ambient=ambient
  frame.ambientAnimation=AnimateAlpha(ambient,.08,.48,2.0)
  local flash=frame:CreateTexture(nil,"OVERLAY",nil,4)
  flash:SetAllPoints(frame)
  flash:SetBlendMode("ADD")
  flash:SetTexture(MEDIA.."glow_silver.tga")
  flash:SetAlpha(0)
  local ag=flash:CreateAnimationGroup()
  local rise=ag:CreateAnimation("Alpha")
  rise:SetOrder(1);rise:SetFromAlpha(0);rise:SetToAlpha(.92);rise:SetDuration(.08)
  local fall=ag:CreateAnimation("Alpha")
  fall:SetOrder(2);fall:SetFromAlpha(.92);fall:SetToAlpha(0);fall:SetDuration(.30)
  frame.flashAnimation=ag;frame.flashTexture=flash;frame.lastFlash=0
  local low=CreateFrame("Frame",nil,frame)
  low:SetAllPoints(frame);low:SetAlpha(0);low:EnableMouse(false)
  local lowArt=low:CreateTexture(nil,"OVERLAY",nil,3)
  lowArt:SetAllPoints(low);lowArt:SetBlendMode("ADD")
  lowArt:SetTexture(MEDIA.."glow_red.tga")
  frame.lowGlow=low
  frame.lowAnimation=AnimateAlpha(lowArt,.05,.72,.8)
  -- This silhouette mask is generated from the ornate metal frame artwork,
  -- not a rectangular border. Only the opacity is animated, not the texture.
  local combat=frame:CreateTexture(nil,"OVERLAY",nil,5)
  combat:SetAllPoints(frame);combat:SetBlendMode("ADD")
  combat:SetAlpha(0)
  frame.combatGlow=combat
  frame.combatAnimation=AnimateAlpha(combat,.05,.70,1.15)
  frame.combatAnimation:Stop()
  combat:SetAlpha(0)
end
local function UpdateCombatGlow(frame,unit)
  if not frame or not frame.combatGlow then return end
  if frame.simpleActive then
    if frame.combatAnimation:IsPlaying() then frame.combatAnimation:Stop() end
    frame.combatGlow:SetAlpha(0)
    return
  end
  -- These flags can become protected/secret on newer clients. Ignore safely.
  local active=UnitAffectingCombat and Public(UnitAffectingCombat(unit))
  if not db.combatPulse or not db.glow or db.intensity<=0 or active~=true then
    if frame.combatAnimation:IsPlaying() then frame.combatAnimation:Stop() end
    frame.combatGlow:SetAlpha(0)
    return
  end
  if frame.lastCombatIntensity~=db.intensity then
    local a=frame.combatAnimation:GetAnimations()
    if a then
      a:SetFromAlpha(.05*db.intensity)
      a:SetToAlpha(.82*db.intensity)
    end
    frame.lastCombatIntensity=db.intensity
  end
  if not frame.combatAnimation:IsPlaying() then frame.combatAnimation:Play() end
end
local function Flash(frame)
  if not frame or not db or not db.glow or not frame:IsShown() then return end
  if frame.simpleActive then return end
  local now=GetTime()
  if now-(frame.lastFlash or 0)<.16 then return end
  frame.lastFlash=now
  frame.flashAnimation:Stop();frame.flashAnimation:Play()
end
local function MakePanel(compact)
  local w,h=compact and 336 or 470,compact and 84 or 118
  local f=CreateFrame("Frame",nil,UIParent)
  f:SetSize(w,h);f:SetFrameStrata("MEDIUM")
  local inside=f:CreateTexture(nil,"BACKGROUND",nil,0)
  inside:SetPoint("TOPLEFT",f,"TOPLEFT",compact and 104 or 139,compact and -19 or -26)
  inside:SetSize(compact and 201 or 281,compact and 54 or 68)
  inside:SetColorTexture(.012,.018,.035,.73)
  f.inside=inside
  local port=f:CreateTexture(nil,"ARTWORK",nil,0)
  port:SetSize(compact and 49 or 69,compact and 49 or 69)
  port:SetPoint("LEFT",f,"LEFT",compact and 39 or 53,0)
  port:SetTexCoord(.1,.9,.1,.9)
  f.portrait=port
  local shell=f:CreateTexture(nil,"ARTWORK",nil,1)
  shell:SetAllPoints(f)
  f.shell=shell
  local name=MakeText(f,compact and 13 or 17)
  name:SetPoint("TOPLEFT",f,"TOPLEFT",compact and 109 or 150,compact and -17 or -29)
  name:SetWidth(compact and 146 or 202)
  f.name=name
  local tierLabel=MakeText(f,compact and 9 or 11,"RIGHT")
  tierLabel:SetPoint("TOPRIGHT",f,"TOPRIGHT",-25,compact and -17 or -28)
  tierLabel:SetWidth(compact and 70 or 85)
  f.tierLabel=tierLabel
  local hp=MakeBar(f,compact and 196 or 275,compact and 12 or 16,
    compact and 109 or 150,compact and -38 or -53,"hp")
  f.health=hp
  -- Above the bar fill so the percent stays legible at all health values.
  f.hpPct=MakeHealthPercent(hp,compact and 10 or 12,85,5)
  local level=MakeText(f,compact and 10 or 11)
  level:SetPoint("TOPLEFT",f,"TOPLEFT",compact and 109 or 150,compact and -58 or -77)
  f.level=level
  local marker=f:CreateTexture(nil,"OVERLAY",nil,2)
  marker:SetSize(compact and 67 or 104,compact and 36 or 54)
  marker:SetPoint("BOTTOM",f,"TOP",compact and 65 or 77,compact and -9 or -12)
  f.marker=marker
  local cast=CreateFrame("Frame",nil,f)
  cast:SetSize(compact and 196 or 275,14)
  cast:SetPoint("TOPLEFT",f,"TOPLEFT",compact and 109 or 150,compact and -66 or -94)
  cast.bg=cast:CreateTexture(nil,"BACKGROUND");cast.bg:SetAllPoints();cast.bg:SetColorTexture(.13,.06,.08,.65)
  cast.text=MakeText(cast,compact and 9 or 10)
  cast.text:SetPoint("LEFT",cast,"LEFT",3,0);cast.text:SetWidth(compact and 188 or 266)
  cast.text:SetTextColor(1,.78,.46)
  cast:Hide();f.cast=cast
  AddEffects(f)
  f:Hide()
  return f
end
local function ApplySkin(f,tier)
  local t=TIERS[tier] or TIERS.normal
  local artKey=tier..(db.cinematic and ":cinematic" or ":classic")
  if f.skin~=artKey then
    f.skin=artKey
    f.shell:SetTexture(MEDIA..(db.cinematic and "shell_cinematic_" or "shell_")..tier..".tga")
    f.ambient:SetTexture(MEDIA..(db.cinematic and "aura_cinematic_" or "aura_")..tier..".tga")
    f.marker:SetTexture(t.badge and (MEDIA..t.badge..".tga") or nil)
    local glow=(tier=="elite") and "gold" or ((tier=="boss" or tier=="epic") and "purple" or (tier=="rare" and "teal" or "silver"))
    -- The animation remains on the same texture object when switching styles.
    f.flashTexture:SetTexture(MEDIA.."glow_"..glow..".tga")
    f.combatGlow:SetTexture(MEDIA..(db.cinematic and "edgeglow_cinematic_" or "edgeglow_")..tier..".tga")
  end
  f.tierLabel:SetText(t.label)
  f.tierLabel:SetTextColor(unpack(t.rgb))
  f.level:SetTextColor(unpack(t.rgb))
  f.marker:SetShown(db.showBadges and t.badge~=nil)
  local strong=(tier=="elite" or tier=="boss" or tier=="epic")
  if strong and db.ambient and db.intensity>0 then
    if f.lastIntensity~=db.intensity then
      local anim=f.ambientAnimation:GetAnimations()
      if anim then
        anim:SetFromAlpha(.05*db.intensity)
        anim:SetToAlpha(.66*db.intensity)
      end
      f.lastIntensity=db.intensity
    end
    if not f.ambientAnimation:IsPlaying() then f.ambientAnimation:Play() end
  else
    f.ambientAnimation:Stop()
    f.ambient:SetAlpha(0)
  end
end
local function UpdateCast(f,unit)
  if not UnitCastingInfo then f.cast:Hide();return end
  local name=UnitCastingInfo(unit)
  if Secret(name) then f.cast:Hide();return end
  if not name and UnitChannelInfo then name=UnitChannelInfo(unit) end
  if Secret(name) then f.cast:Hide();return end
  if name then f.cast.text:SetText("CAST  "..name);f.cast:Show()
  else f.cast:Hide() end
end
local function Portrait(f,unit)
  if SetPortraitTexture then SetPortraitTexture(f.portrait,unit)
  else f.portrait:SetTexture("Interface\\Icons\\Ability_Hunter_Pet_Cat") end
  f.portrait:SetTexCoord(.10,.90,.10,.90)
end
local function UpdatePower(f,unit)
  local p=f.power
  if not p then return end
  p:SetMinMaxValues(0,UnitPowerMax(unit))
  p:SetValue(UnitPower(unit))
  local typ=Public(UnitPowerType(unit))
  if typ==0 then p:SetStatusBarTexture(MEDIA.."bar_mana.tga")
  elseif typ==2 or typ==3 then p:SetStatusBarTexture(MEDIA.."bar_focus.tga")
  else p:SetStatusBarTexture(MEDIA.."bar_cast.tga") end
  if f.xp then
    if db.showXP then
      f.xp:SetMinMaxValues(0,UnitXPMax("player"))
      f.xp:SetValue(UnitXP("player"));f.xp:Show()
    else f.xp:Hide() end
  end
end
local function UpdatePanel(f,unit,forced)
  if not UnitExists(unit) then f:Hide();return end
  ApplySkin(f,forced or Classification(unit))
  SetUnitName(f.name,unit,"Unknown")
  f.level:SetText("LV "..LevelText(unit))
  NS.UpdatePlayerPvPBadge(f,unit)
  Portrait(f,unit);UpdateHealth(f.health,f.hpPct,unit)
  UpdatePower(f,unit)
  if unit=="target" or unit=="targettarget" or unit=="focus" then UpdateCast(f,unit)
  else f.cast:Hide() end
  UpdateLow(f,unit)
  UpdateCombatGlow(f,unit)
  f:Show()
end
local function DemoPanel(f,title,tier,level,pct,icon)
  if f.maPvPBadge then f.maPvPBadge:Hide() end
  ApplySkin(f,tier)
  f.name:SetText(title);f.level:SetText("LV "..tostring(level))
  f.portrait:SetTexture(icon or "Interface\\Icons\\Ability_Hunter_Pet_Wolf")
  f.portrait:SetTexCoord(0,1,0,1)
  f.health:SetMinMaxValues(0,100);f.health:SetValue(pct)
  f.hpPct:SetFormattedText("%d%%",pct)
  if f.power then f.power:SetMinMaxValues(0,100);f.power:SetValue(84) end
  if f.xp then f.xp:SetMinMaxValues(0,100);f.xp:SetValue(69);f.xp:SetShown(db.showXP) end
  if f==frames.target or f==frames.implied then
    f.cast.text:SetText(f==frames.target and "CAST  Wrath of the Ancients" or "Guarding")
    f.cast:Show()
  else f.cast:Hide() end
  f.lowGlow:SetAlpha(0)
  f:Show()
end
local function MakeDraggable(f,key,label)
  f:SetMovable(true);f:SetClampedToScreen(true);f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart",function(self) if not db.locked and not IsCombat() then self:StartMoving() end end)
  f:SetScript("OnDragStop",function(self)
    self:StopMovingOrSizing()
    local x,y=self:GetCenter();local cx,cy=UIParent:GetCenter()
    if x and cx then db[key].x=(x-cx)/db.scale;db[key].y=(y-cy)/db.scale end
  end)
  local labelText=MakeText(f,11,"CENTER")
  labelText:SetText("DRAG "..label);labelText:SetTextColor(1,.86,.48)
  labelText:SetPoint("BOTTOM",f,"TOP",0,19)
  labelText:Hide();f.dragLabel=labelText
end
local function PlaceAll()
  for _,a in ipairs({{frames.target,"targetPos"},{frames.implied,"impliedPos"},
    {frames.list,"listPos"},{frames.player,"playerPos"},{frames.pet,"petPos"},
    {frames.pvpStatus,"pvpPos"}}) do
    local f,k=a[1],a[2]
    f:ClearAllPoints();f:SetPoint("CENTER",UIParent,"CENTER",db[k].x,db[k].y)
    f:SetScale(db.scale)
    f:EnableMouse(not db.locked)
    f.dragLabel:SetShown(not db.locked)
  end
end
local function MakeRow(i)
  local f=CreateFrame("Frame",nil,frames.list)
  f:SetSize(378,52)
  f:SetPoint("TOP",frames.list,"TOP",0,-45-(i-1)*53)
  local art=f:CreateTexture(nil,"BACKGROUND");art:SetAllPoints(f);f.art=art
  local icon=f:CreateTexture(nil,"OVERLAY")
  icon:SetPoint("LEFT",f,"LEFT",12,1);icon:SetSize(40,40);f.icon=icon
  local n=MakeText(f,12);n:SetPoint("TOPLEFT",f,"TOPLEFT",63,-7);n:SetWidth(212);f.name=n
  local badge=f:CreateTexture(nil,"OVERLAY",nil,2)
  badge:SetSize(47,24);badge:SetPoint("TOPRIGHT",f,"TOPRIGHT",-18,6);f.badge=badge
  local hp=MakeBar(f,263,10,63,-27,"hp");f.hp=hp
  f.pct=MakeHealthPercent(hp,10,55,2)
  f:Hide();return f
end
local function RowStyle(f,tier)
  local t=TIERS[tier] or TIERS.normal
  f.art:SetTexture(MEDIA.."row_"..(tier=="epic" and "boss" or tier)..".tga")
  f.badge:SetTexture(t.badge and MEDIA..t.badge..".tga" or nil)
  f.badge:SetShown(db.showBadges and t.badge~=nil)
  f.name:SetTextColor(unpack(t.rgb))
end
local function UpdateRow(f,unit)
  if not UnitExists(unit) then f:Hide();return end
  RowStyle(f,Classification(unit))
  SetUnitName(f.name,unit,"Enemy")
  if SetPortraitTexture then SetPortraitTexture(f.icon,unit) end
  f.icon:SetTexCoord(.1,.9,.1,.9)
  UpdateHealth(f.hp,f.pct,unit);f:Show()
end
local function DemoRow(f,n,t,pct)
  RowStyle(f,t);f.name:SetText(n)
  f.icon:SetTexture("Interface\\Icons\\Ability_Hunter_Pet_Wolf")
  f.icon:SetTexCoord(0,1,0,1)
  f.hp:SetMinMaxValues(0,100);f.hp:SetValue(pct)
  f.pct:SetFormattedText("%d%%",pct);f:Show()
end
local function Hostile(unit)
  if not UnitExists(unit) then return false end
  local a=Public(UnitCanAttack("player",unit))
  return a==true
end
local function RefreshList()
  local f=frames.list
  if not f then return end
  if not showTest and db.locked and not db.showHUD then f:Hide();return end
  if showTest or not db.locked then
    local demo={{"World Boss","epic",92},{"Ancient Guardian","boss",74},
      {"Ravenback Brute","elite",78},{"Blackmoss the Fetid","rare",91},
      {"Gnarlpine Warrior","normal",42}}
    for i=1,MAX_ROWS do DemoRow(rows[i],unpack(demo[i])) end
    f.counter:SetText("5 SAMPLE ENEMIES")
    f:Show();return
  end
  if not db.showList then f:Hide();return end
  local found={}
  for unit in pairs(units) do if Hostile(unit) then found[#found+1]=unit end end
  table.sort(found)
  for i=1,MAX_ROWS do if found[i] then UpdateRow(rows[i],found[i]) else rows[i]:Hide() end end
  f.counter:SetFormattedText("%d VISIBLE",#found)
  f:SetShown(#found>0)
end
local function PvPRulesetState()
  local gameRules=C_GameRules
  local gameRule=Enum and Enum.GameRule and Enum.GameRule.PvPRuleset
  if type(gameRules)=="table" and type(gameRules.IsGameRuleActive)=="function" and gameRule~=nil then
    local ok,value=pcall(gameRules.IsGameRuleActive,gameRule)
    if ok then return Public(value) end
  end
  return nil
end
local function RefreshPvPStatus()
  local f=frames.pvpStatus
  if not f then return end
  if not db.showPvpStatus then f:Hide();return end
  f:Show()
  local zoneType,subzonePvP,factionName
  local zoneGetter=(C_PvP and C_PvP.GetZonePVPInfo) or GetZonePVPInfo
  if type(zoneGetter)=="function" then
    local ok,kind,subzone,faction=pcall(zoneGetter)
    if ok then zoneType=Public(kind);subzonePvP=Public(subzone);factionName=Public(faction) end
  end
  local flagged=nil
  if type(UnitIsPVP)=="function" then
    local ok,value=pcall(UnitIsPVP,"player");if ok then flagged=Public(value) end
  end
  local freeForAll=nil
  if type(UnitIsPVPFreeForAll)=="function" then
    local ok,value=pcall(UnitIsPVPFreeForAll,"player");if ok then freeForAll=Public(value) end
  end
  local inInstance,instanceType=false,nil
  if type(IsInInstance)=="function" then
    local ok,inside,kind=pcall(IsInInstance)
    inInstance=ok and Public(inside)==true;instanceType=ok and Public(kind) or nil
  end
  local pvpRuleset=PvPRulesetState()
  local label,detail,color
  if zoneType=="sanctuary" then
    label="SANCTUARY";detail=flagged and "World PvP is suppressed here" or "Protected from world PvP";color={.35,1,.55,1}
  elseif inInstance and instanceType=="pvp" then
    label="BATTLEGROUND PvP";detail="PvP is active in this instance";color={1,.24,.22,1}
  elseif freeForAll then
    label="FREE-FOR-ALL PvP";detail="Nearby players may attack you";color={1,.18,.20,1}
  elseif flagged then
    label="PvP FLAGGED";detail="Opposing players can attack you";color={1,.25,.22,1}
  elseif zoneType=="hostile" then
    label="ENEMY TERRITORY";detail=factionName and ("Controlled by "..factionName..(pvpRuleset==false and " • Normal rules" or " • PvP risk")) or (pvpRuleset==false and "Enemy territory • normal rules" or "Enemy territory • PvP risk");color={1,.48,.18,1}
  elseif zoneType=="contested" or subzonePvP==true then
    label=zoneType=="contested" and "CONTESTED ZONE" or "PvP SUBZONE"
    detail=pvpRuleset==false and "Normal ruleset • PvP flag required" or "Open-world PvP rules may allow attacks";color={1,.68,.20,1}
  elseif zoneType=="friendly" then
    label="FRIENDLY TERRITORY";detail="Unflagged: protected from attacks";color={.35,1,.55,1}
  elseif flagged==false then
    if pvpRuleset==true and not inInstance then
      label="PvP RULESET";detail="Zone type unavailable • assume PvP risk";color={1,.48,.18,1}
    elseif pvpRuleset==false then
      label="NOT PvP FLAGGED";detail="Normal ruleset • no player flag active";color={.65,.9,.72,1}
    else
      label="NOT PvP FLAGGED";detail="Zone PvP status is not reported";color={.92,.76,.40,1}
    end
  else
    label="PvP STATUS UNKNOWN";detail="Client did not report flag or zone data";color={.82,.82,.86,1}
  end
  local countdown=NS.PlayerPvPCountdown("player")
  if countdown then
    detail="Flag expires in "..countdown
  elseif flagged==true and freeForAll~=true and label=="PvP FLAGGED" then
    detail="No active countdown reported"
  end
  f.status:SetText(label);f.status:SetTextColor(unpack(color))
  f.detail:SetText(detail)
end
local function RefreshAll()
  if not frames.target or not db then return end
  if frames.pvpStatus then RefreshPvPStatus() end
  if showTest or not db.locked then
    DemoPanel(frames.target,"Overseer Gor'vak",previewTier,60,94,"Interface\\Icons\\INV_Misc_Head_Dragon_01")
    DemoPanel(frames.implied,"Sam (implied)","normal",11,100,"Interface\\Icons\\Ability_Hunter_Pet_Cat")
    DemoPanel(frames.player,"Isabella Naishe","player",11,100,"Interface\\Icons\\Ability_Hunter_BeastTaming")
    DemoPanel(frames.pet,"Sam","pet",11,100,"Interface\\Icons\\Ability_Hunter_Pet_Cat")
  else
    if db.showHUD then
      UpdatePanel(frames.target,"target")
      if db.showImplied then UpdatePanel(frames.implied,"targettarget") else frames.implied:Hide() end
    else
      frames.target:Hide();frames.implied:Hide()
    end
    if db.showPlayer then UpdatePanel(frames.player,"player","player") else frames.player:Hide() end
    if db.showPet then UpdatePanel(frames.pet,"pet","pet") else frames.pet:Hide() end
  end
  RefreshList()
end
local function CreateAll()
  if frames.target then return end
  frames.target=MakePanel(false)
  frames.implied=MakePanel(true)
  frames.player=MakePanel(false)
  frames.pet=MakePanel(true)
  local pvp=CreateFrame("Frame",nil,UIParent)
  pvp:SetSize(238,42);pvp:SetFrameStrata("MEDIUM");pvp:SetClampedToScreen(true)
  local pvpBg=pvp:CreateTexture(nil,"BACKGROUND")
  pvpBg:SetAllPoints(pvp);pvpBg:SetColorTexture(.025,.018,.045,.94);pvp.background=pvpBg
  local function Edge(point1,point2)
    local edge=pvp:CreateTexture(nil,"BORDER")
    edge:SetColorTexture(.78,.58,.28,.92)
    if point2 then edge:SetPoint(point1,pvp,point1,0,0);edge:SetPoint(point2,pvp,point2,0,0)
    else edge:SetPoint(point1,pvp,point1,0,0) end
    return edge
  end
  local top=Edge("TOPLEFT","TOPRIGHT");top:SetHeight(1)
  local bottom=Edge("BOTTOMLEFT","BOTTOMRIGHT");bottom:SetHeight(1)
  local left=Edge("TOPLEFT","BOTTOMLEFT");left:SetWidth(1)
  local right=Edge("TOPRIGHT","BOTTOMRIGHT");right:SetWidth(1)
  local pvpTitle=MakeText(pvp,9);pvpTitle:SetPoint("TOPLEFT",pvp,"TOPLEFT",9,-4)
  pvpTitle:SetText("PVP AWARENESS");pvpTitle:SetTextColor(.92,.72,.38,1)
  local pvpStatus=MakeText(pvp,12);pvpStatus:SetPoint("TOPLEFT",pvp,"TOPLEFT",9,-17);pvpStatus:SetWidth(220)
  pvpStatus:SetTextColor(.75,.9,.76,1)
  local pvpDetail=MakeText(pvp,9);pvpDetail:SetPoint("TOPLEFT",pvp,"TOPLEFT",9,-30);pvpDetail:SetWidth(220)
  pvpDetail:SetTextColor(.78,.76,.84,1)
  pvp.status=pvpStatus;pvp.detail=pvpDetail;frames.pvpStatus=pvp
  frames.player.power=MakeBar(frames.player,275,9,150,-75,"focus")
  frames.player.xp=MakeBar(frames.player,275,5,150,-93,"xp")
  frames.player.cast:Hide()
  frames.pet.power=MakeBar(frames.pet,196,6,109,-61,"focus")
  for _,pair in ipairs({{frames.target,"targetPos","TARGET"},{frames.implied,"impliedPos","IMPLIED"},
      {frames.player,"playerPos","PLAYER"},{frames.pet,"petPos","PET"},{frames.pvpStatus,"pvpPos","PVP STATUS"}}) do
    MakeDraggable(pair[1],pair[2],pair[3])
  end
  local list=CreateFrame("Frame",nil,UIParent)
  list:SetSize(390,345);list:SetFrameStrata("MEDIUM")
  local shade=list:CreateTexture(nil,"BACKGROUND")
  shade:SetAllPoints(list);shade:SetColorTexture(.012,.018,.030,.79)
  local title=MakeText(list,16)
  title:SetPoint("TOPLEFT",list,"TOPLEFT",18,-13)
  title:SetText("NEARBY ENEMIES");title:SetTextColor(1,.81,.51)
  list.counter=MakeText(list,10,"RIGHT")
  list.counter:SetPoint("TOPRIGHT",list,"TOPRIGHT",-14,-17);list.counter:SetWidth(142)
  local foot=MakeText(list,10,"CENTER")
  foot:SetPoint("BOTTOM",list,"BOTTOM",0,8)
  foot:SetText("Visible nameplates only  |  No EQ2 encounter linking")
  foot:SetTextColor(.73,.76,.83)
  frames.list=list
  MakeDraggable(list,"listPos","ENEMY LIST")
  for i=1,MAX_ROWS do rows[i]=MakeRow(i) end
  PlaceAll()
end

-- Optional overhead unit-frame shells: these are children of the *individual* Blizzard
-- nameplate UnitFrame, not UIParent or the shared nameplate base. This matters on Forever:
-- anchors to nameplate base frames can break native anchoring and cause overlays to drift.
-- No secure targeting widget or Blizzard clickable frame is changed by this addon.
local SafePublicCall
local skinningSkillCache,skinningSkillCacheReady
local function PlateSkinFor(unit)
  -- Players and their pets must never inherit NPC elite/boss crown artwork,
  -- even on clients where UnitCanAttack/UnitIsFriend briefly misreport.
  if SafePublicCall(UnitIsPlayer,unit)==true then return "player" end
  if SafePublicCall(UnitPlayerControlled,unit)==true then return "pet" end
  if Public(UnitCanAttack("player",unit))==true then return Classification(unit) end
  if UnitIsFriend and Public(UnitIsFriend("player",unit))==true then return "player" end
  -- UnitCanAttack can be secret in combat; classify NPCs without branching on secrets.
  return Classification(unit)
end
local function PlateEligible(unit)
  if type(unit)~="string" or not unit:match("^nameplate%d+$") then return false end
  if not UnitExists(unit) then return false end
  if UnitIsUnit and Public(UnitIsUnit(unit,"player"))==true then return false end
  -- Prefer reliable public flags, but don't silently discard a hostile creature if
  -- UnitCanAttack is protected/secret in this client. This caused missing enemies.
  local attack=Public(UnitCanAttack("player",unit))
  if attack==true then return true end
  local friend=UnitIsFriend and Public(UnitIsFriend("player",unit))
  if friend==true then
    return db.showFriendlyPlates and UnitIsPlayer and Public(UnitIsPlayer(unit))==true
  end
  if attack==false and UnitIsPlayer and Public(UnitIsPlayer(unit))==true then
    return db.showFriendlyPlates
  end
  return true -- unknown reaction: keep the plate visible rather than dropping it
end
SafePublicCall=function(fn,...)
  if type(fn)~="function" then return nil end
  local ok,value=pcall(fn,...)
  if ok then return Public(value) end
  return nil
end
local function IsGroupPlayer(unit)
  local party=SafePublicCall(UnitInParty,unit)
  if party==true or party==1 then return true end
  local raidIndex=SafePublicCall(UnitInRaid,unit)
  if type(raidIndex)=="number" and raidIndex>0 then return true end
  -- Compare identity even if nameplate membership or subgroup counts are
  -- unavailable. Never infer group membership from a display name.
  local guid=SafePublicCall(UnitGUID,unit)
  for _,prefix in ipairs({"party","raid"}) do
    local limit=prefix=="party" and 4 or 40
    for i=1,limit do
      local member=prefix..i
      if SafePublicCall(UnitExists,member)==true then
        if SafePublicCall(UnitIsUnit,unit,member)==true then return true end
        local memberGUID=SafePublicCall(UnitGUID,member)
        if type(guid)=="string" and guid~="" and type(memberGUID)=="string" and guid==memberGUID then return true end
      end
    end
  end
  return false
end
-- Creature family is not enough to establish skinning: for example, a spider
-- family member may have no SkinningLootId. The client does not expose that
-- server-side field, so only explicitly listed NPC IDs are marked. Unknown
-- creatures stay unmarked instead of producing a false positive.
local SKINNABLE_NPC_IDS=(NS and NS.SkinnableNPCIDs) or {}
local function CreatureTemplateID(unit)
  -- UnitCreatureID is not part of the Forever client API. The NPC entry ID is
  -- the sixth field in Creature/Vehicle GUIDs when UnitGUID is public.
  local creatureID=SafePublicCall(UnitCreatureID,unit)
  if type(creatureID)=="number" then return creatureID end
  local guid=SafePublicCall(UnitGUID,unit)
  if type(guid)~="string" or type(strsplit)~="function" then return nil end
  local unitType,_,_,_,_,npcID=strsplit("-",guid)
  if unitType~="Creature" and unitType~="Vehicle" then return nil end
  return tonumber(npcID)
end
local function IsKnownSkinnableKind(unit)
  if SafePublicCall(UnitIsPlayer,unit)==true or SafePublicCall(UnitPlayerControlled,unit)==true then return false end
  local creatureID=CreatureTemplateID(unit)
  return type(creatureID)=="number" and SKINNABLE_NPC_IDS[creatureID]==true
end
local function IsSkinningSkillName(name)
  if type(name)~="string" then return false end
  local lowered=name:lower()
  if lowered=="skinning" then return true end
  local localized=TRADE_SKILL_NAME_SKINNING
  if type(localized)=="string" and localized~="" and lowered==localized:lower() then return true end
  localized=GetSpellInfo and SafePublicCall(GetSpellInfo,8613)
  if type(localized)=="string" and localized~="" and lowered==localized:lower() then return true end
  return false
end
local function ReadPlayerSkinningSkill()
  local skillInfo=C_SkillInfo
  local count=skillInfo and SafePublicCall(skillInfo.GetNumSkillLines)
  if type(count)=="number" and skillInfo.GetSkillLineInfo then
    for i=1,count do
      local row=SafePublicCall(skillInfo.GetSkillLineInfo,i)
      if type(row)=="table" and (Public(row.skillID)==393 or IsSkinningSkillName(Public(row.name))) then
        local rank,modifier=Public(row.rank),Public(row.modifier)
        if type(rank)=="number" then return rank+(type(modifier)=="number" and modifier or 0) end
      end
    end
    return 0 -- Skill API is available and Skinning is not learned.
  end
  local legacyCount=SafePublicCall(GetNumSkillLines)
  if type(legacyCount)=="number" and type(GetSkillLineInfo)=="function" then
    for i=1,legacyCount do
      local ok,name,isHeader,isExpanded,rank,tempPoints,modifier=pcall(GetSkillLineInfo,i)
      if ok and (IsSkinningSkillName(Public(name)) or Public(name)=="Skinning") then
        rank,tempPoints,modifier=Public(rank),Public(tempPoints),Public(modifier)
        if type(rank)=="number" then
          return rank+(type(tempPoints)=="number" and tempPoints or 0)+(type(modifier)=="number" and modifier or 0)
        end
      end
    end
    return 0
  end
  return nil
end
local function PlayerSkinningSkill()
  if not skinningSkillCacheReady then
    skinningSkillCache=ReadPlayerSkinningSkill()
    skinningSkillCacheReady=true
  end
  return skinningSkillCache
end
local function SkinningSkillIsEnough(unit)
  local skill=PlayerSkinningSkill()
  local level=SafePublicCall(UnitLevel,unit)
  if type(skill)~="number" or type(level)~="number" or level<1 then return nil end
  -- Classic skinning threshold: skill is 10 points per creature level from
  -- 11-19, then 5 points per level from 20 onward. Levels 1-10 need only 1.
  local required
  if level<=10 then required=1
  elseif level<20 then required=(level-10)*10
  else required=level*5 end
  return skill>=required
end
-- Nameplate unit tokens can be secret during combat. Compare nameplate frames
-- when possible, using the same GetNamePlateForUnit("target") API verified in-game.
-- Do not scan names: two different units can have identical display names.
local function IsCurrentTargetPlate(p,unit)
  local targetPlate = C_NamePlate and C_NamePlate.GetNamePlateForUnit
    and C_NamePlate.GetNamePlateForUnit("target")
  if targetPlate then
    return p:GetParent()==targetPlate or p.nativeUF==targetPlate.UnitFrame
  end
  -- Fallback for clients returning nil for "target"; never branch on a secret.
  local same=UnitIsUnit and Public(UnitIsUnit(unit,"target"))
  return same==true
end
local function UpdatePlateBadge(p,unit,tier)
  tier=tier or PlateSkinFor(unit)
  if SafePublicCall(UnitIsPlayer,unit)==true then tier="player"
  elseif SafePublicCall(UnitPlayerControlled,unit)==true then tier="pet" end
  local t=TIERS[tier] or TIERS.normal
  p.badge:SetSize(tier=="elite" and 26 or 46,tier=="elite" and 14 or 24)
  local visible=db.showBadges and t.badge~=nil
  if tier=="player" or tier=="pet" then visible=false end
  -- Selection has its own arrow for every unit type, independent of rank.
  if tier=="normal" then visible=false end
  p.badge:SetShown(visible)
  if tier=="normal" then
    local playerCombat=UnitAffectingCombat and Public(UnitAffectingCombat("player"))==true
    local petCombat=UnitAffectingCombat and Public(UnitAffectingCombat("pet"))==true
    if playerCombat or petCombat then p.badge:SetVertexColor(1,.69,.20,1)
    else p.badge:SetVertexColor(.78,.84,.94,1) end
  else
    p.badge:SetVertexColor(1,1,1,1)
  end
end
-- A separate selection layer keeps the pulse independent of combat, low-health
-- effects, and the optional idle glow. Match each style's existing silhouette.
local function UpdatePlateClarity(p,unit)
  -- Scale the entire artwork uniformly so rounded borders and fills stay aligned.
  -- Only our decorative overlays change; native targeting geometry is untouched.
  local scale=db.plateScale*(db.compactPlates and .75 or 1)
  local alpha=IsCurrentTargetPlate(p,unit) and 1 or db.inactivePlateAlpha
  for _,host in ipairs({p,p.simpleFrame}) do
    if host:GetScale()~=scale then host:SetScale(scale) end
    host:SetAlpha(alpha)
    -- Names stay legible while artwork retains the selected plate opacity.
    if host.name then
      if host.name.SetIgnoreParentAlpha then host.name:SetIgnoreParentAlpha(true) end
      host.name:SetTextColor(1,1,1,1)
      host.name:SetShadowColor(0,0,0,1)
      host.name:SetShadowOffset(1,-1)
    end
  end
end
local tankCacheTime,tankCacheUnit=0,nil
local function TankRoster()
  local roster={}
  if SafePublicCall(IsInRaid)==true then
    for i=1,40 do roster[#roster+1]="raid"..i end
  elseif SafePublicCall(IsInGroup)==true then
    roster={"player","party1","party2","party3","party4"}
  end
  return roster
end
local function MainTankUnit()
  local now=GetTime()
  if now<tankCacheTime then return tankCacheUnit end
  tankCacheTime=now+.25;tankCacheUnit=nil
  local roster=TankRoster()
  if db and db.assistTankGUID then
    for _,token in ipairs(roster)do
      if SafePublicCall(UnitGUID,token)==db.assistTankGUID then tankCacheUnit=token;break end
    end
    return tankCacheUnit -- Never silently switch away from the user's selected tank.
  end
  local assigned,tank;local assignments,tanks=0,0
  for _,token in ipairs(roster)do
    if SafePublicCall(UnitExists,token)==true then
      if SafePublicCall(GetPartyAssignment,"MAINTANK",token)==true then assigned=token;assignments=assignments+1 end
      if SafePublicCall(UnitGroupRolesAssigned,token)=="TANK" then tank=token;tanks=tanks+1 end
    end
  end
  if assignments==1 then tankCacheUnit=assigned
  elseif assignments==0 and tanks==1 then tankCacheUnit=tank end
  return tankCacheUnit
end
local function SameAssistUnit(a,b)
  if SafePublicCall(UnitIsUnit,a,b)==true then return true end
  local ga,gb=SafePublicCall(UnitGUID,a),SafePublicCall(UnitGUID,b)
  return type(ga)=="string" and ga~="" and ga==gb
end
local function TankTargetCandidates(tank)
  local candidates={}
  if not tank then return candidates end
  -- Focus remains stable while the player switches their own enemy target.
  if SameAssistUnit(tank,"focus") then candidates[#candidates+1]="focustarget" end
  if SameAssistUnit(tank,"target") then candidates[#candidates+1]="targettarget" end
  candidates[#candidates+1]=tank.."target"
  return candidates
end
local function TankTargetToken(tank)
  local first
  local candidates=TankTargetCandidates(tank)
  for _,token in ipairs(candidates)do
    if SafePublicCall(UnitExists,token)==true then
      first=first or token
      if SafePublicCall(UnitGUID,token) or SafePublicCall(UnitName,token) then return token end
    end
  end
  -- A unit token is public even when its existence/identity is display-only.
  return first or candidates[1]
end
local function AssistMatchValue(unit,tank)
  local restricted,hasRestricted,hasFalse=nil,false,false
  local candidates=TankTargetCandidates(tank)
  for _,token in ipairs(TankTargetCandidates(tank))do
    do
      -- Let UnitIsUnit evaluate the route; a readable UnitExists is not required.
      local ok,value=pcall(UnitIsUnit,unit,token)
      if ok then
        if Secret(value) then
          if not hasRestricted then restricted=value;hasRestricted=true end
        elseif value==true or value==1 then return true
        elseif value==false or value==0 then hasFalse=true end
      end
      -- Public GUIDs provide an additional identity route, never name matching.
      local ga,gb=SafePublicCall(UnitGUID,unit),SafePublicCall(UnitGUID,token)
      if type(ga)=="string" and ga~="" and ga==gb then return true end
    end
  end
  if hasRestricted then return restricted end
  if hasFalse then return false end
  return nil
end
local function IsMainTankTarget(unit)
  local target=TankTargetToken(MainTankUnit())
  return target~=nil and SameAssistUnit(unit,target)
    and SafePublicCall(UnitCanAttack,"player",unit)==true
    and SafePublicCall(UnitIsDeadOrGhost,unit)==false
end
local function AssistBooleanAlpha(value,yes,no)
  if Secret(value) then
    if C_CurveUtil and C_CurveUtil.EvaluateColorValueFromBoolean then
      return C_CurveUtil.EvaluateColorValueFromBoolean(value,yes,no)
    end
    return 0
  end
  -- Legacy unit predicates can return 1/nil rather than true/false.
  -- Only protected booleans need native evaluation; nil is never sent to it.
  if value==true or value==1 then return yes end
  if value==false or value==nil or value==0 then return no end
  return 0
end
local function AssistResultDescription(fn,...)
  if type(fn)~="function" then return "API unavailable" end
  local ok,value=pcall(fn,...)
  if not ok then return "API error" end
  if Secret(value) then return "restricted ("..type(value)..")" end
  return type(value)..":"..tostring(value)
end
local function UpdateAssistLabel(host,unit,selected,enabled)
  local target=enabled and TankTargetToken(MainTankUnit()) or nil
  if not target then
    if host.mtAssistFrame then host.mtAssistFrame:Hide()end
    if host.killOnSight then host.killOnSight:SetAlpha(1)end
    return
  end
  if not host.mtAssistFrame then
    local gate=CreateFrame("Frame",nil,host);gate:SetAllPoints(host);gate:EnableMouse(false)
    gate:SetFrameLevel(host:GetFrameLevel()+4)
    if gate.SetIgnoreParentAlpha then gate:SetIgnoreParentAlpha(true)end
    local alive=CreateFrame("Frame",nil,gate);alive:SetAllPoints(gate);alive:EnableMouse(false)
    local label=alive:CreateFontString(nil,"OVERLAY");label:SetFont("Fonts\\FRIZQT__.TTF",12,"THICKOUTLINE");label:SetText("MT Assist")
    label:SetShadowColor(0,0,0,1);label:SetShadowOffset(1,-1)
    gate.alive=alive;gate.label=label;host.mtAssistFrame=gate
  end
  local gate=host.mtAssistFrame;local label=gate.label
  label:SetFont("Fonts\\FRIZQT__.TTF",selected and 14 or 12,"THICKOUTLINE")
  label:ClearAllPoints()
  if selected and host.targetArrow then label:SetPoint("BOTTOM",host.targetArrow,"TOP",0,2)
  elseif host.badge and host.badge:IsShown()then label:SetPoint("BOTTOM",host.badge,"TOP",0,3)
  else local guild=host.guildName or host.guild
    if guild and guild:IsShown()then label:SetPoint("BOTTOM",guild,"TOP",0,3)
    else label:SetPoint("BOTTOM",host,"TOP",0,3)end
  end
  -- Restricted booleans go directly through native evaluation into display opacity.
  -- Do not branch, compare GUIDs, or read resulting alpha back into Lua.
  local ok,err=pcall(function()
    local match=AssistMatchValue(unit,MainTankUnit())
    gate:SetAlpha(AssistBooleanAlpha(match,1,0))
    gate.alive:SetAlpha(AssistBooleanAlpha(UnitIsDeadOrGhost(unit),0,1))
    label:SetTextColor(.30,.85,1,AssistBooleanAlpha(UnitCanAttack("player",unit),1,0))
    if host.killOnSight then host.killOnSight:SetAlpha(AssistBooleanAlpha(match,0,1))end
  end)
  host.mtAssistError=not ok and tostring(err) or nil
  if ok then gate:Show()else gate:Hide();if host.killOnSight then host.killOnSight:SetAlpha(1)end end
end
local function AssistCheck()
  tankCacheTime=0
  local tank=MainTankUnit();local target=TankTargetToken(tank)
  Say("MT Assist "..AddonVersion()..": selected="..tostring(db.assistTankName or "automatic").."; resolved tank="..tostring(tank or "NOT FOUND"))
  if not tank then Say("The selected tank must be in your current party/raid. Select them again in /ae options if needed.");return end
  Say("Tank target="..tostring(target or "NOT AVAILABLE").."; name="..tostring(target and SafePublicCall(UnitName,target) or "unknown"))
  if not target then Say("No tank-target route is available. This can mean missing or restricted game data.");return end
  Say("Focus is selected tank="..tostring(SameAssistUnit(tank,"focus")))
  for _,alias in ipairs(TankTargetCandidates(tank))do Say("Route "..alias..": exists="..AssistResultDescription(UnitExists,alias).."; identity="..AssistResultDescription(UnitGUID,alias))end
  local total,matches=0,0
  for token,p in pairs(plateByToken)do
    total=total+1
    local display=(tonumber(db.plateStyle) or 0)==0 and p or p.simpleFrame
    Say("Native marker "..token..": "..(display and display.mtAssistError or (display and display.mtAssistFrame and "display configured (visibility evaluated natively)" or "not configured")))
    Say(token..": match="..AssistResultDescription(UnitIsUnit,token,target).."; attack="..AssistResultDescription(UnitCanAttack,"player",token).."; dead="..AssistResultDescription(UnitIsDeadOrGhost,token))
    Say("Combined route match "..token.."="..AssistResultDescription(AssistMatchValue,token,tank))
    local same=SameAssistUnit(token,target)
    if same then
      matches=matches+1
      local host=(tonumber(db.plateStyle) or 0)==0 and p or p.simpleFrame
      local label=host and host.killOnSight
      Say("Matched "..token..": attackable="..tostring(SafePublicCall(UnitCanAttack,"player",token)).."; dead="..tostring(SafePublicCall(UnitIsDeadOrGhost,token)).."; label="..tostring(label and label:IsShown() or false))
    end
  end
  Say("Tracked nameplates="..total.."; public tank-target matches="..matches.."; your target matches="..tostring(SameAssistUnit("target",target)))
  Say("Tank-target identity public="..tostring(SafePublicCall(UnitGUID,target)~=nil).."; your target identity check="..tostring(SafePublicCall(UnitIsUnit,"target",target)))
end
local function UpdateTargetPulse(p,unit,style)
  local active=IsCurrentTargetPlate(p,unit) and (style==0 and p or p.simpleFrame) or nil
  for _,host in ipairs({p,p.simpleFrame}) do
    local pulse=host.targetPulse
    if host==active then
      if host.name then
        if not host.targetNameAnimation then
          host.targetNameAnimation=AnimateAlpha(host.name,.90,1,.75)
        elseif not host.targetNameAnimation:IsPlaying() then host.targetNameAnimation:Play() end
      end
      if not host.targetMarkerLayer then
        host.targetMarkerLayer=CreateFrame("Frame",nil,host)
        host.targetMarkerLayer:SetAllPoints(host);host.targetMarkerLayer:EnableMouse(false)
      end
      host.targetMarkerLayer:SetFrameLevel(host:GetFrameLevel()+85)
      if not host.targetArrow then
        host.targetArrow=host.targetMarkerLayer:CreateTexture(nil,"OVERLAY",nil,7)
        host.targetArrow:SetTexture(MEDIA.."badge_chevrons.tga")
        host.targetArrow:SetSize(92,48)
        if host.targetArrow.SetIgnoreParentAlpha then host.targetArrow:SetIgnoreParentAlpha(true) end
      end
      local arrow=host.targetArrow
      arrow:ClearAllPoints()
      if host.badge and host.badge:IsShown() then
        arrow:SetPoint("BOTTOM",host.badge,"TOP",0,4)
      else
        local guild=host.guildName or host.guild
        arrow:SetPoint("BOTTOM",host,"TOP",0,guild and guild:IsShown() and 12 or 0)
      end
      local fighting=UnitAffectingCombat and (Public(UnitAffectingCombat("player"))==true or Public(UnitAffectingCombat("pet"))==true)
      if fighting then arrow:SetVertexColor(1,.80,.25,1)
      else arrow:SetVertexColor(1,1,1,1) end
      arrow:Show()
      local source=style==0 and p.combatGlow or host.styleGlow
      if source then
        if not pulse then
          pulse=host:CreateTexture(nil,"OVERLAY",nil,6)
          pulse:SetBlendMode("ADD");pulse:SetAlpha(1)
          host.targetPulse=pulse
          host.targetPulseAnimation=AnimateAlpha(pulse,.12,.72,.75)
        end
        pulse:ClearAllPoints();pulse:SetAllPoints(source)
        pulse:SetTexture(source:GetTexture());pulse:SetTexCoord(source:GetTexCoord())
        pulse:SetVertexColor(1,.78,.32,1);pulse:Show()
        if not host.targetPulseAnimation:IsPlaying() then host.targetPulseAnimation:Play() end
      end
    else
      if pulse then host.targetPulseAnimation:Stop();pulse:Hide() end
      if host.targetNameAnimation then host.targetNameAnimation:Stop() end
      if host.name then host.name:SetAlpha(1) end
      if host.targetArrow then host.targetArrow:Hide() end
      if host.killOnSight then host.killOnSight:Hide() end
    end
    -- Hostility is a disposition indicator, not an aggro-radius measurement.
    local reaction=NPCReaction(unit)
    local hostile=type(reaction)=="number" and reaction>=1 and reaction<=2
      and SafePublicCall(UnitIsPlayer,unit)==false
      and SafePublicCall(UnitPlayerControlled,unit)==false
      and SafePublicCall(UnitIsDeadOrGhost,unit)==false
    local displayHost=style==0 and p or p.simpleFrame
    local mtAssist=false -- Separate native-opacity label handles combat-restricted matching.
    local ready=hostile and SafePublicCall(UnitCanAttack,unit,"player")==true and SafePublicCall(UnitAffectingCombat,unit)==false
    if host==displayHost and (mtAssist or ready) then
      if not host.killOnSight then
        host.killOnSight=host:CreateFontString(nil,"OVERLAY")
        host.killOnSight:SetShadowColor(0,0,0,1)
        host.killOnSight:SetShadowOffset(1,-1)
        if host.killOnSight.SetIgnoreParentAlpha then host.killOnSight:SetIgnoreParentAlpha(true) end
      end
      local label=host.killOnSight
      local selected=host==active
      label:SetFont("Fonts\\FRIZQT__.TTF",selected and 13 or 10,selected and "THICKOUTLINE" or "OUTLINE")
      label:SetText(mtAssist and "MT Assist" or (selected and "READY TO ATTACK YOU" or "Ready to Attack"))
      if mtAssist then label:SetTextColor(.30,.85,1,1)
      else label:SetTextColor(1,selected and .30 or .64,selected and .08 or .30,1)end
      label:ClearAllPoints()
      if selected then label:SetPoint("BOTTOM",host.targetArrow,"TOP",0,2)
      elseif host.badge and host.badge:IsShown() then label:SetPoint("BOTTOM",host.badge,"TOP",0,3)
      else
        local guild=host.guildName or host.guild
        if guild and guild:IsShown() then label:SetPoint("BOTTOM",guild,"TOP",0,3)
        else label:SetPoint("BOTTOM",host,"TOP",0,3) end
      end
      label:Show()
    elseif host.killOnSight then host.killOnSight:Hide() end
    UpdateAssistLabel(host,unit,host==active,host==displayHost)
  end
end
local function UpdatePlateAuras(p,unit)
  if not p.auraIcons then return end
  if p.nativeUF and p.nativeUF.AurasFrame then
    for _,slot in ipairs(p.auraIcons) do slot:Hide() end
    return -- Preserve the complete native buffs/debuffs/CC display.
  end
  local nativeAuras=p.nativeUF and p.nativeUF.AurasFrame
  local function ActuallyVisible(frame)
    if not frame then return false end
    if frame.IsVisible then
      local ok,value=pcall(frame.IsVisible,frame)
      if not ok or Public(value)~=true then return false end
    end
    if frame.GetEffectiveAlpha then
      local ok,value=pcall(frame.GetEffectiveAlpha,frame)
      if ok and not Secret(value) and type(value)=="number" and value<=.01 then return false end
    elseif frame.GetAlpha then
      local ok,value=pcall(frame.GetAlpha,frame)
      if ok and not Secret(value) and type(value)=="number" and value<=.01 then return false end
    end
    return true
  end
  local function NativeAuraIconShown(frame,depth)
    if not frame or depth>3 or not frame.GetChildren or not ActuallyVisible(frame) then return false end
    if frame.IsShown then local stateOK,state=pcall(frame.IsShown,frame);if not stateOK or Public(state)~=true then return false end end
    local ok,children=pcall(function() return {frame:GetChildren()} end)
    if not ok then return false end
    for _,child in ipairs(children) do
      local shown=false
      if child and child.IsShown then
        local stateOK,state=pcall(child.IsShown,child)
        shown=stateOK and Public(state)==true
      end
      if shown==true then
        local icon=child.Icon or child.icon or child.IconTexture or child.texture
        if icon and icon.GetTexture and ActuallyVisible(icon) then
          local textureOK,rawTexture=pcall(icon.GetTexture,icon)
          if textureOK and Public(rawTexture) then return true end
        end
        if NativeAuraIconShown(child,depth+1) then return true end
      end
    end
    return false
  end
  local nativeAuraVisible=NativeAuraIconShown(nativeAuras,0)
  if nativeAuraVisible and not p.forceCustomAuraIcons then
    for _,slot in ipairs(p.auraIcons) do slot:Hide() end
    return
  end
  local api=C_UnitAuras
  local getter=api and api.GetAuraDataByIndex
  for i,slot in ipairs(p.auraIcons) do
    local data,icon,stacks,hasAura
    if type(getter)=="function" then
      local ok,value=pcall(getter,unit,i,"HARMFUL")
      if ok and not Secret(value) and value~=nil then
        data=value
        local fieldOK,rawIcon=pcall(function() return data.icon end)
        if fieldOK then icon=rawIcon;hasAura=true end
        local countOK,rawStacks=pcall(function() return data.applications end)
        if countOK then stacks=Public(rawStacks) end
      end
    end
    -- WoW Forever's Wrath-era client exposes harmful auras through UnitDebuff,
    -- not the modern C_UnitAuras table. Keep the modern path, then use the
    -- compatible legacy tuple when unavailable. Aura texture handles may be
    -- restricted during combat: pass them straight to SetTexture instead of
    -- branching on or converting the protected value in addon Lua.
    if not hasAura and type(UnitDebuff)=="function" then
      local ok,name,_,legacyIcon,legacyCount=pcall(UnitDebuff,unit,i)
      local publicName=ok and Public(name)
      if type(publicName)=="string" and publicName~="" then
        icon=legacyIcon;stacks=Public(legacyCount);hasAura=true
      end
    end
    if hasAura then
      local textureOK=pcall(slot.icon.SetTexture,slot.icon,icon)
      if textureOK then slot:Show() else slot:Hide() end
    else slot.icon:SetTexture(nil);slot:Hide() end
    if type(stacks)=="number" and stacks>1 then slot.count:SetText(tostring(stacks));slot.count:Show()
    else slot.count:SetText("");slot.count:Hide() end
  end
end
local function UpdatePlateCast(p,unit)
  if not p.castFrame then return false end
  local name,icon,startMS,endMS,uninterruptible
  if type(UnitCastingInfo)=="function" then
    local ok,n,_,_,texture,startTime,endTime,_,_,notInterruptible=pcall(UnitCastingInfo,unit)
    local publicName=ok and Public(n)
    if type(publicName)=="string" and publicName~="" then
      name,icon,startMS,endMS,uninterruptible=publicName,texture,startTime,endTime,notInterruptible
    end
  end
  if not name and type(UnitChannelInfo)=="function" then
    local ok,n,_,_,texture,startTime,endTime,_,notInterruptible=pcall(UnitChannelInfo,unit)
    local publicName=ok and Public(n)
    if type(publicName)=="string" and publicName~="" then
      name,icon,startMS,endMS,uninterruptible=publicName,texture,startTime,endTime,notInterruptible
    end
  end
  if type(name)~="string" or name=="" then
    p.castFrame:Hide()
    p.castFrame.castStartMS=nil;p.castFrame.castEndMS=nil
    if p.classTag then p.classTag:SetShown(p.hasClassTag==true) end
    return false
  end
  p.castFrame.text:SetText("CAST  "..name)
  local publicIcon=Public(icon)
  p.castFrame.icon:SetTexture(publicIcon or "Interface\\Icons\\Spell_Nature_WispSplode")
  if Public(uninterruptible)==true then p.castFrame.bar:SetStatusBarColor(.95,.27,.22,1)
  else p.castFrame.bar:SetStatusBarColor(1,.72,.28,1) end
  local from,to=Public(startMS),Public(endMS)
  if type(from)=="number" and type(to)=="number" and to>from then
    p.castFrame.castStartMS=from;p.castFrame.castEndMS=to
    p.castFrame.bar:SetMinMaxValues(from,to)
    local now=GetTime()*1000
    p.castFrame.bar:SetValue(math.max(from,math.min(to,now)))
    local seconds=math.max(0,(to-now)/1000)
    p.castFrame.remaining:SetText(string.format("%.1fs",seconds))
  else
    p.castFrame.castStartMS=nil;p.castFrame.castEndMS=nil
    p.castFrame.bar:SetMinMaxValues(0,1);p.castFrame.bar:SetValue(.55)
    p.castFrame.remaining:SetText("")
  end
  p.castFrame:Show()
  if p.classTag then p.classTag:SetShown(p.hasClassTag==true) end
  return true
end
local function AddSimpleEdge(parent,x,y,w,h)
  local t=parent:CreateTexture(nil,"BORDER",nil,2)
  t:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y);t:SetSize(w,h);t:Hide()
  return t
end
local function CreateSimplePlate(parent,reference)
  -- Keep simplified art on a sibling frame. Fancy artwork remains on its
  -- original frame and is shown only when the style selector is Fancy.
  local s=CreateFrame("Frame",nil,parent)
  -- Keep the artwork's top edge locked to the original plate while leaving
  -- dedicated room underneath for class, debuff, and cast rows.
  s:SetSize(294,100);s:SetPoint("TOP",reference,"TOP")
  s:SetFrameLevel(reference:GetFrameLevel()+2);s:EnableMouse(false)
  local bg=s:CreateTexture(nil,"BACKGROUND",nil,1)
  bg:SetPoint("TOPLEFT",s,"TOPLEFT",4,-5);bg:SetSize(286,65);s.bg=bg
  local frameArt=s:CreateTexture(nil,"ARTWORK",nil,-5)
  frameArt:SetPoint("TOPLEFT",s,"TOPLEFT",0,0);frameArt:SetSize(294,55);frameArt:Hide();s.frameArt=frameArt
  local titlePanel=s:CreateTexture(nil,"BACKGROUND",nil,5)
  titlePanel:SetPoint("TOPLEFT",s,"TOPLEFT",28,-9);titlePanel:SetSize(202,16)
  titlePanel:SetColorTexture(.055,.012,.09,.99);titlePanel:Hide();s.titlePanel=titlePanel
  local healthPanel=s:CreateTexture(nil,"BACKGROUND",nil,4)
  healthPanel:SetPoint("TOPLEFT",s,"TOPLEFT",28,-24);healthPanel:SetSize(238,20)
  healthPanel:SetColorTexture(.012,.05,.055,.45);healthPanel:Hide();s.healthPanel=healthPanel
  local styleGlow=s:CreateTexture(nil,"BACKGROUND",nil,0)
  styleGlow:SetPoint("TOPLEFT",s,"TOPLEFT",-6,6);styleGlow:SetPoint("BOTTOMRIGHT",s,"BOTTOMRIGHT",6,-6)
  styleGlow:SetTexture(MEDIA.."glow_teal.tga");styleGlow:SetBlendMode("ADD");styleGlow:SetAlpha(0);s.styleGlow=styleGlow
  s.outer={AddSimpleEdge(s,4,-4,286,2),AddSimpleEdge(s,4,-69,286,2),
    AddSimpleEdge(s,4,-4,2,65),AddSimpleEdge(s,288,-4,2,65)}
  s.inner={AddSimpleEdge(s,7,-7,280,1),AddSimpleEdge(s,7,-66,280,1),
    AddSimpleEdge(s,7,-7,1,59),AddSimpleEdge(s,286,-7,1,59)}
  s.rails={AddSimpleEdge(s,4,-4,286,2),AddSimpleEdge(s,4,-55,286,2),
    AddSimpleEdge(s,4,-4,2,14),AddSimpleEdge(s,288,-4,2,14),
    AddSimpleEdge(s,4,-55,2,6),AddSimpleEdge(s,288,-55,2,6)}
  local header= s:CreateTexture(nil,"BACKGROUND",nil,2)
  header:SetPoint("TOPLEFT",s,"TOPLEFT",4,-4);header:SetSize(286,22);header:Hide();s.headerBg=header
  local accent=s:CreateTexture(nil,"ARTWORK",nil,1)
  accent:SetPoint("TOPLEFT",s,"TOPLEFT",5,-5);accent:SetSize(3,57);accent:Hide();s.styleAccent=accent
  local divider=s:CreateTexture(nil,"ARTWORK",nil,1)
  divider:SetPoint("TOPLEFT",s,"TOPLEFT",10,-30);divider:SetSize(274,1);divider:Hide();s.styleDivider=divider
  local gem=s:CreateTexture(nil,"OVERLAY",nil,3)
  gem:SetTexture("Interface\\Buttons\\WHITE8X8");gem:SetSize(9,9);gem:SetPoint("BOTTOM",s,"BOTTOM",0,7)
  if gem.SetRotation then gem:SetRotation(math.pi/4) end
  s.gem=gem
  local leftTip=s:CreateTexture(nil,"OVERLAY",nil,3)
  leftTip:SetTexture("Interface\\Buttons\\WHITE8X8");leftTip:SetSize(10,10);leftTip:SetPoint("CENTER",s,"TOPLEFT",8,-43)
  if leftTip.SetRotation then leftTip:SetRotation(math.pi/4) end
  leftTip:Hide();s.leftTip=leftTip
  local rightTip=s:CreateTexture(nil,"OVERLAY",nil,3)
  rightTip:SetTexture("Interface\\Buttons\\WHITE8X8");rightTip:SetSize(10,10);rightTip:SetPoint("CENTER",s,"TOPLEFT",286,-43)
  if rightTip.SetRotation then rightTip:SetRotation(math.pi/4) end
  rightTip:Hide();s.rightTip=rightTip
  local levelPlate=s:CreateTexture(nil,"BACKGROUND",nil,2)
  levelPlate:SetPoint("TOPRIGHT",s,"TOPRIGHT",-9,-5);levelPlate:SetSize(36,19);levelPlate:SetColorTexture(.018,.012,.035,.98);levelPlate:Hide();s.levelPlate=levelPlate
  s.levelBorder={AddSimpleEdge(s,249,-5,36,1),AddSimpleEdge(s,249,-23,36,1),
    AddSimpleEdge(s,249,-5,1,18),AddSimpleEdge(s,284,-5,1,18)}
  s.bevels={}
  for i=1,4 do
    local bevel=s:CreateTexture(nil,"BORDER",nil,3)
    bevel:SetTexture("Interface\\Buttons\\WHITE8X8");bevel:SetSize(13,2);bevel:Hide()
    if i==1 then bevel:SetPoint("CENTER",s,"TOPLEFT",12,-5);bevel:SetRotation(-.38)
    elseif i==2 then bevel:SetPoint("CENTER",s,"TOPLEFT",282,-5);bevel:SetRotation(.38)
    elseif i==3 then bevel:SetPoint("CENTER",s,"TOPLEFT",12,-68);bevel:SetRotation(.38)
    else bevel:SetPoint("CENTER",s,"TOPLEFT",282,-68);bevel:SetRotation(-.38) end
    s.bevels[i]=bevel
  end
  local badge=s:CreateTexture(nil,"OVERLAY",nil,4)
  badge:SetSize(46,24);badge:SetPoint("BOTTOM",s,"TOP",0,-11);s.badge=badge
  s.name=MakeText(s,13);s.name:SetFont("Fonts\\FRIZQT__.TTF",13,"THICKOUTLINE");s.name:SetPoint("TOPLEFT",s,"TOPLEFT",14,-7);s.name:SetWidth(218)
  s.level=MakeText(s,11,"CENTER");s.level:SetFont("Fonts\\FRIZQT__.TTF",11,"THICKOUTLINE");s.level:SetPoint("TOPRIGHT",s,"TOPRIGHT",-9,-8);s.level:SetSize(36,16);s.level:SetJustifyH("CENTER")
  local guildLayer=CreateFrame("Frame",nil,s);guildLayer:SetAllPoints(s);guildLayer:SetFrameLevel(s:GetFrameLevel()+12);guildLayer:EnableMouse(false);s.guildLayer=guildLayer
  s.guild=MakeText(guildLayer,10);s.guild:SetFont("Fonts\\FRIZQT__.TTF",10,"THICKOUTLINE");s.guild:SetPoint("TOPLEFT",s,"TOPLEFT",14,7);s.guild:SetWidth(190);s.guild:SetTextColor(.98,.82,.54,1)
  s.hp=MakeBar(s,262,12,16,-37,"hp")
  s.pct=MakeHealthPercent(s.hp,10,220,0);s.pct:ClearAllPoints();s.pct:SetPoint("CENTER",s.hp,"CENTER",0,0);s.pct:SetWidth(220);s.pct:SetJustifyH("CENTER")
  s.pct.maHealthValues=true
  local roundCap=s.hp:CreateTexture(nil,"OVERLAY",nil,7)
  roundCap:SetTexture(MEDIA.."bar_round.tga");roundCap:SetTexCoord(.82,1,0,1)
  roundCap:SetSize(8,8);roundCap:Hide();s.roundHealthCap=roundCap
  local classTag=CreateFrame("Frame",nil,s)
  classTag:SetSize(110,15);classTag:SetPoint("TOPLEFT",s,"TOPLEFT",14,-56);classTag:SetFrameLevel(s:GetFrameLevel()+13);classTag:EnableMouse(false)
  local accent=classTag:CreateTexture(nil,"ARTWORK")
  accent:SetPoint("TOPLEFT",classTag,"TOPLEFT",0,-1);accent:SetSize(3,12);classTag.accent=accent
  local class=MakeText(classTag,10);class:SetPoint("LEFT",classTag,"LEFT",8,0);class:SetSize(98,14)
  s.classTag,s.className=classTag,class;classTag:Hide()
  s.auraIcons={}
  s.forceCustomAuraIcons=true
  for i=1,3 do
    local slot=CreateFrame("Frame",nil,s);slot:SetSize(16,16)
    slot:SetPoint("TOPLEFT",s,"TOPLEFT",126+(i-1)*17,-78);slot:SetFrameLevel(s:GetFrameLevel()+8);slot:EnableMouse(false)
    local icon=slot:CreateTexture(nil,"ARTWORK");icon:SetPoint("TOPLEFT",slot,"TOPLEFT",1,-1);icon:SetPoint("BOTTOMRIGHT",slot,"BOTTOMRIGHT",-1,1)
    local count=MakeText(slot,8,"RIGHT");count:SetPoint("BOTTOMRIGHT",slot,"BOTTOMRIGHT",0,0);count:SetWidth(12)
    slot.icon,slot.count=icon,count;slot:Hide();s.auraIcons[i]=slot
  end
  local cast=CreateFrame("Frame",nil,s)
  cast:SetSize(180,15);cast:SetPoint("TOPLEFT",s,"TOPLEFT",57,-60);cast:SetFrameLevel(s:GetFrameLevel()+9);cast:EnableMouse(false)
  local castBg=cast:CreateTexture(nil,"BACKGROUND");castBg:SetAllPoints();castBg:SetColorTexture(.08,.055,.10,.88)
  for i=1,4 do
    local line=cast:CreateTexture(nil,"BORDER");line:SetColorTexture(.88,.66,.34,.95)
    if i==1 then line:SetPoint("TOPLEFT",cast,"TOPLEFT");line:SetPoint("TOPRIGHT",cast,"TOPRIGHT");line:SetHeight(1)
    elseif i==2 then line:SetPoint("BOTTOMLEFT",cast,"BOTTOMLEFT");line:SetPoint("BOTTOMRIGHT",cast,"BOTTOMRIGHT");line:SetHeight(1)
    elseif i==3 then line:SetPoint("TOPLEFT",cast,"TOPLEFT");line:SetPoint("BOTTOMLEFT",cast,"BOTTOMLEFT");line:SetWidth(1)
    else line:SetPoint("TOPRIGHT",cast,"TOPRIGHT");line:SetPoint("BOTTOMRIGHT",cast,"BOTTOMRIGHT");line:SetWidth(1) end
  end
  local icon=cast:CreateTexture(nil,"ARTWORK");icon:SetPoint("TOPLEFT",cast,"TOPLEFT",1,-1);icon:SetSize(12,12)
  local bar=CreateFrame("StatusBar",nil,cast);bar:SetPoint("BOTTOMLEFT",cast,"BOTTOMLEFT",14,1);bar:SetSize(163,4)
  bar:SetStatusBarTexture(MEDIA.."bar_cast.tga");bar:SetMinMaxValues(0,1);bar:SetValue(.5)
  local text=MakeText(cast,8);text:SetPoint("TOPLEFT",cast,"TOPLEFT",15,-1);text:SetPoint("RIGHT",cast,"RIGHT",-3,0);text:SetHeight(10);text:SetTextColor(1,.82,.46,1)
  local remaining=MakeText(cast,8,"RIGHT");remaining:SetPoint("TOPRIGHT",cast,"TOPRIGHT",-3,-1);remaining:SetSize(27,10);remaining:SetTextColor(1,.92,.72,1)
  cast.icon,cast.bar,cast.text,cast.remaining=icon,bar,text,remaining
  cast:Hide();s.castFrame=cast;s.hasClassTag=false
  s.lowGlow=s:CreateTexture(nil,"OVERLAY",nil,4);s.lowGlow:SetAllPoints(s);s.lowGlow:SetTexture(MEDIA.."glow_red.tga");s.lowGlow:SetBlendMode("ADD");s.lowGlow:SetAlpha(0)
  s:Hide();return s
end
local function StyleSimplePlate(s,style,isGroup)
  s.hp.aetherRound=style==2
  local c=db.simpleColor or {r=.05,g=.78,b=1}
  local r,g,b=c.r or .05,c.g or .78,c.b or 1
  if isGroup then r,g,b=1,.42,.10 end
  local key=table.concat({style,string.format("%.3f",r),string.format("%.3f",g),string.format("%.3f",b)},":")
  if s.simpleSkinKey==key then return end
  s.simpleSkinKey=key
  for _,lines in ipairs({s.outer,s.inner,s.rails,s.levelBorder,s.bevels}) do for _,line in ipairs(lines) do line:Hide() end end
  s.bg:Hide();s.headerBg:Hide();s.styleAccent:Hide();s.styleDivider:Hide();s.gem:Hide();s.leftTip:Hide();s.rightTip:Hide();s.levelPlate:Hide();s.titlePanel:Hide();s.healthPanel:Hide();s.styleGlow:SetAlpha(0);s.roundHealthCap:Hide()
  if s.hp.aetherBackground then s.hp.aetherBackground:SetColorTexture(.012,.018,.028,.96) end
  if style==1 then
    -- Mockup 1: slim angular metal trim, dark plum name rail, inset health rail,
    -- tapered end jewels, and the small center diamond from the selected mockup.
    s.bg:ClearAllPoints();s.bg:SetPoint("TOPLEFT",s,"TOPLEFT",4,-4);s.bg:SetSize(286,65)
    s.bg:SetColorTexture(.018+.02*r,.012+.015*g,.035+.02*b,.98);s.bg:Show()
    s.headerBg:ClearAllPoints();s.headerBg:SetPoint("TOPLEFT",s,"TOPLEFT",7,-7);s.headerBg:SetSize(280,22)
    s.headerBg:SetColorTexture(.035+.055*r,.012+.025*g,.045+.04*b,.98);s.headerBg:Show()
    for _,line in ipairs(s.outer) do line:SetColorTexture(.98,.69,.31,1);line:Show() end
    for _,line in ipairs(s.inner) do line:SetColorTexture(.72+.28*r,.78+.18*g,.82+.18*b,.96);line:Show() end
    for _,line in ipairs(s.bevels) do line:SetColorTexture(.80,.84,.88,1);line:Show() end
    for _,line in ipairs(s.levelBorder) do line:SetColorTexture(.98,.69,.31,1);line:Show() end
    s.levelPlate:Show()
    s.styleDivider:SetColorTexture(.90,.63,.28,.82);s.styleDivider:Show()
    s.leftTip:SetSize(10,10);s.leftTip:SetColorTexture(.98,.69,.31,1);s.leftTip:Show()
    s.rightTip:SetSize(10,10);s.rightTip:SetColorTexture(.98,.69,.31,1);s.rightTip:Show()
    s.gem:SetColorTexture(.98,.69,.31,1);s.gem:Show()
    s.styleGlow:SetVertexColor(r,g,b,1);s.styleGlow:SetAlpha(.07)
  elseif style==2 then
    -- Mockup 2: smooth inset glass panel with luminous color-wheel edge and
    -- restrained gold center and level accents.
    s.bg:ClearAllPoints();s.bg:SetPoint("TOPLEFT",s,"TOPLEFT",4,-4);s.bg:SetSize(286,65)
    s.bg:SetColorTexture(.022+.025*r,.015+.02*g,.048+.025*b,.94);s.bg:Show()
    s.headerBg:ClearAllPoints();s.headerBg:SetPoint("TOPLEFT",s,"TOPLEFT",7,-7);s.headerBg:SetSize(280,22)
    s.headerBg:SetColorTexture(.08*r,.05*g,.12*b,.98);s.headerBg:Show()
    for _,line in ipairs(s.outer) do line:SetColorTexture(r,g,b,.98);line:Show() end
    for _,line in ipairs(s.bevels) do line:SetColorTexture(r,g,b,1);line:Show() end
    for _,line in ipairs(s.levelBorder) do line:SetColorTexture(.98,.69,.31,1);line:Show() end
    s.levelPlate:Show()
    s.styleDivider:SetColorTexture(.98,.69,.31,.60);s.styleDivider:Show()
    s.gem:SetColorTexture(.98,.69,.31,1);s.gem:Show()
    s.styleGlow:SetVertexColor(r,g,b,1);s.styleGlow:SetAlpha(.02)
  else
    -- Mockup 3: transparent name row and bar with only compact color-wheel
    -- runes at the bar ends. No box, no top/bottom rules, no spare bracket.
    if s.hp.aetherBackground then s.hp.aetherBackground:SetColorTexture(.01*r,.012*g,.014*b,.96) end
    s.leftTip:SetSize(8,8);s.leftTip:SetColorTexture(r,g,b,1);s.leftTip:Show()
    s.rightTip:SetSize(8,8);s.rightTip:SetColorTexture(r,g,b,1);s.rightTip:Show()
    s.styleGlow:SetVertexColor(r,g,b,1);s.styleGlow:SetAlpha(.08)
  end
  -- The approved styles rely on their own detailed alpha artwork. The
  -- procedural rectangles above are legacy scaffolding; keeping even the
  -- interior panels visible makes dark square corners leak past the frame art.
  for _,lines in ipairs({s.outer,s.inner,s.rails,s.levelBorder,s.bevels}) do for _,line in ipairs(lines) do line:Hide() end end
  s.bg:Hide();s.headerBg:Hide();s.styleAccent:Hide();s.styleDivider:Hide();s.gem:Hide();s.leftTip:Hide();s.rightTip:Hide();s.levelPlate:Hide();s.titlePanel:Hide();s.healthPanel:Hide()
  s.frameArt:SetTexture(MEDIA.."simple_frame_"..style..".tga")
  s.simpleStyle=style
  s.frameArt:ClearAllPoints()
  if style==3 then
    s.frameArt:SetTexCoord(0,1,.10,.90)
    s.frameArt:SetPoint("TOPLEFT",s,"TOPLEFT",0,-27)
    s.frameArt:SetSize(294,30)
  elseif style==2 then
    -- This concept is the slim glass capsule. The prior 55-unit drawing
    -- squeezed its tall source artwork into a chunky frame; flatten the art
    -- while keeping the rounded rails and level badge intact.
    s.frameArt:SetTexCoord(0,1,.125,.875)
    s.frameArt:SetPoint("TOPLEFT",s,"TOPLEFT",0,0)
    s.frameArt:SetSize(294,44)
  else
    s.frameArt:SetTexCoord(0,1,.125,.875)
    s.frameArt:SetPoint("TOPLEFT",s,"TOPLEFT",0,0)
    s.frameArt:SetSize(294,55)
  end
  s.frameArt:Show()
  -- Use the exact selected frame silhouette for every halo. This keeps the
  -- wrapper proportional to each style instead of stretching a generic glow.
  s.styleGlow:ClearAllPoints()
  s.styleGlow:SetTexture(MEDIA.."simple_frame_"..style..".tga")
  if style==3 then s.styleGlow:SetTexCoord(0,1,.10,.90)
  else s.styleGlow:SetTexCoord(0,1,.125,.875) end
  s.styleGlow:SetPoint("TOPLEFT",s.frameArt,"TOPLEFT",-2,2)
  s.styleGlow:SetPoint("BOTTOMRIGHT",s.frameArt,"BOTTOMRIGHT",2,-2)
  s.titlePanel:Hide();s.healthPanel:Hide()
  if style==1 then
    -- The reference uses a rich plum name rail; make it opaque so the game
    -- world cannot wash the text background out. Tint the health trough's
    -- backing toward the live bar disposition so the frame and bar coordinate.
    -- Carry the plum field beneath the level jewel so there is no exposed gap
    -- between the name rail and the frame's right end.
    s.titlePanel:ClearAllPoints();s.titlePanel:SetPoint("TOPLEFT",s,"TOPLEFT",28,-9);s.titlePanel:SetSize(222,16)
    s.titlePanel:SetColorTexture(.055,.012,.09,.99);s.titlePanel:Show()
    s.healthPanel:SetColorTexture(.015,.05,.055,.55);s.healthPanel:Show()
  elseif style==2 then
    -- Give the rounded glass style a clean plum title field and a dark teal
    -- trough, matching its bright live health fill without adding another box.
    s.titlePanel:ClearAllPoints();s.titlePanel:SetPoint("TOPLEFT",s,"TOPLEFT",6,-9);s.titlePanel:SetSize(282,18)
    s.titlePanel:SetColorTexture(.055,.012,.09,.99);s.titlePanel:Show()
    s.healthPanel:ClearAllPoints();s.healthPanel:SetPoint("TOPLEFT",s,"TOPLEFT",5,-23);s.healthPanel:SetSize(284,12)
    s.healthPanel:SetColorTexture(.012,.055,.06,.88);s.healthPanel:Show()
  end
  local function PlaceHealth(x,y,w,h,br,bg,bb,ba)
    s.hp:ClearAllPoints();s.hp:SetPoint("TOPLEFT",s,"TOPLEFT",x,y);s.hp:SetSize(w,h)
    s.hp.aetherConfiguredWidth=w
    if s.hp.aetherBackground then
      s.hp.aetherBackground:ClearAllPoints()
      s.hp.aetherBackground:SetPoint("TOPLEFT",s,"TOPLEFT",x,y)
      s.hp.aetherBackground:SetSize(w,h)
      s.hp.aetherBackground:SetColorTexture(br,bg,bb,ba)
    end
  end
  if style==1 then
    PlaceHealth(30,-30,234,12,.01,.01,.02,.94)
    s.name:ClearAllPoints();s.name:SetPoint("TOPLEFT",s,"TOPLEFT",30,-9);s.name:SetWidth(196)
    s.guild:ClearAllPoints();s.guild:SetPoint("TOPLEFT",s,"TOPLEFT",30,7);s.guild:SetWidth(190)
  elseif style==2 then
    -- Keep the live fill inside the rail with visible cyan clearance and use
    -- the rounded status texture even when reaction data is unavailable.
    PlaceHealth(7,-25,280,8,.012,.055,.06,.88)
    local fill=s.hp:GetStatusBarTexture()
    if fill then
      s.roundHealthCap:ClearAllPoints()
      local ok=pcall(s.roundHealthCap.SetPoint,s.roundHealthCap,"CENTER",fill,"RIGHT",-6,0)
      if ok then s.roundHealthCap:Show() end
    end
    s.name:ClearAllPoints();s.name:SetPoint("TOPLEFT",s,"TOPLEFT",31,-8);s.name:SetWidth(196)
    s.guild:ClearAllPoints();s.guild:SetPoint("TOPLEFT",s,"TOPLEFT",31,7);s.guild:SetWidth(190)
  else
    -- Keep the short bar clear of the gold end arcs; previously it ran beneath
    -- them, making the ornaments look detached from the health rail.
    PlaceHealth(34,-37,226,12,.008*r,.01*g,.012*b,.96)
    s.name:ClearAllPoints();s.name:SetPoint("TOPLEFT",s,"TOPLEFT",30,-7);s.name:SetWidth(200)
    s.guild:ClearAllPoints();s.guild:SetPoint("TOPLEFT",s,"TOPLEFT",30,7);s.guild:SetWidth(190)
  end
  s.level:ClearAllPoints()
  if style==2 then
    -- The gold capsule is near the right edge of the artwork; center the level
    -- in that capsule instead of using the shared inset used by styles 1 and 3.
    s.level:SetPoint("TOPRIGHT",s,"TOPRIGHT",-8,-8);s.level:SetSize(36,16)
  else
    s.level:SetPoint("TOPRIGHT",s,"TOPRIGHT",-18,-8);s.level:SetSize(40,16)
  end
end
local function UpdateSimpleGlow(s,unit,fancy)
  if fancy and not s.styleGlow then
    s.styleGlow=s:CreateTexture(nil,"BACKGROUND",nil,1)
  end
  if not s or not s.styleGlow then return end
  local isGroup=IsGroupPlayer(unit)
  local isPlayer=SafePublicCall(UnitIsPlayer,unit)==true
  local disposition=s.hp and s.hp.aetherDisposition
  local tier=PlateSkinFor(unit)
  local r,g,b=1,1,1
  if isGroup then
    r,g,b=1,.42,.10
  elseif SafePublicCall(UnitCanAttack,"player",unit)==true and isPlayer then
    r,g,b=1,.08,.06
  elseif isPlayer then
    r,g,b=.12,.38,1
  elseif disposition=="hostile" then
    -- Hostile NPCs stay unmistakably red at every level and rarity.
    r,g,b=1,.08,.06
  elseif disposition=="neutral" then
    r,g,b=.35,1,.48
  elseif disposition=="tapped" then
    r,g,b=.72,.72,.72
  elseif tier=="rare" then
    r,g,b=.25,1,.87
  elseif tier=="elite" then
    r,g,b=1,.64,.18
  elseif tier=="boss" or tier=="epic" then
    r,g,b=.85,.52,1
  elseif tier=="player" then
    r,g,b=.30,.86,1
  end
  -- The frame's own alpha silhouette is used for all three styles; colorize
  -- it with the same category cue so the halo hugs the frame artwork.
  s.styleGlow:ClearAllPoints()
  if fancy then
    s.styleGlow:SetTexture(s.combatGlow:GetTexture())
    s.styleGlow:SetTexCoord(s.combatGlow:GetTexCoord())
    s.styleGlow:SetPoint("TOPLEFT",s,"TOPLEFT",-2,2)
    s.styleGlow:SetPoint("BOTTOMRIGHT",s,"BOTTOMRIGHT",2,-2)
  else
    s.styleGlow:SetTexture(MEDIA.."simple_frame_"..tostring(s.simpleStyle or 1)..".tga")
    if s.simpleStyle==3 then s.styleGlow:SetTexCoord(0,1,.10,.90)
    else s.styleGlow:SetTexCoord(0,1,.125,.875) end
    s.styleGlow:SetPoint("TOPLEFT",s.frameArt,"TOPLEFT",-3,3)
    s.styleGlow:SetPoint("BOTTOMRIGHT",s.frameArt,"BOTTOMRIGHT",3,-3)
  end
  -- Remove baked cyan/gold before tinting. BLEND retains saturated color in
  -- bright scenery where additive light washes out; fading the plate must
  -- not also erase its identity cue.
  s.styleGlow:SetDesaturated(true)
  -- Capsule/minimal styles have child health widgets above the base artwork.
  -- Their identity edge needs its own frame above those widgets, while still
  -- below the name/percent/guild text layers. Preserve the working 1/Fancy path.
  if not fancy and (s.simpleStyle==2 or s.simpleStyle==3) then
    if not s.identityEdgeLayer then
      s.identityEdgeLayer=CreateFrame("Frame",nil,s)
      s.identityEdgeLayer:SetAllPoints(s)
      s.identityEdgeLayer:EnableMouse(false)
      if s.identityEdgeLayer.SetIgnoreParentAlpha then s.identityEdgeLayer:SetIgnoreParentAlpha(true) end
    end
    s.identityEdgeLayer:SetFrameLevel(s:GetFrameLevel()+2)
    s.styleGlow:SetParent(s.identityEdgeLayer)
    s.identityEdgeLayer:Show()
  else
    s.styleGlow:SetParent(s)
    if s.identityEdgeLayer then s.identityEdgeLayer:Hide() end
  end
  s.styleGlow:Show()
  -- Render the colored silhouette above the baked teal artwork, rather than
  -- behind it. Health/name widgets retain their own higher child layers.
  s.styleGlow:SetDrawLayer("ARTWORK",7)
  s.styleGlow:SetBlendMode("BLEND")
  if s.styleGlow.SetIgnoreParentAlpha then s.styleGlow:SetIgnoreParentAlpha(true) end
  s.styleGlow:SetVertexColor(r,g,b,1)
  -- Keep the thin, frame-shaped halo legible against the cyan artwork.
  local glowAlpha=min(1,1.5*(db.intensity or 0))
  local enabled=fancy and db.glow or (not fancy and db.simpleGlow)
  s.styleGlow:SetAlpha(enabled and glowAlpha or 0)
end
local function UpdateSimplePlate(p,unit,style)
  local s=p.simpleFrame
  if not s or style<=0 then return end
  StyleSimplePlate(s,style,IsGroupPlayer(unit))
  local name=p.name:GetText();s.name:SetText(name or "Unknown")
  local r,g,b=p.name:GetTextColor();s.name:SetTextColor(r,g,b,1)
  s.badge:SetTexture(p.badge:GetTexture())
  s.badge:SetSize(p.badge:GetSize())
  local br,bg,bb,ba=p.badge:GetVertexColor();s.badge:SetVertexColor(br,bg,bb,ba)
  s.badge:SetShown(p.badge:IsShown())
  s.level:SetText(p.level:GetText());local lr,lg,lb=p.level:GetTextColor();s.level:SetTextColor(lr,lg,lb,1)
  s.guild:SetText(p.guildName:GetText() or "");s.guild:SetShown(p.guildName:IsShown())
  s.hasClassTag=p.hasClassTag==true
  s.className:SetText(p.className:GetText() or "")
  local cr,cg,cb=p.className:GetTextColor();s.className:SetTextColor(cr,cg,cb,1);s.classTag.accent:SetColorTexture(cr,cg,cb,1)
  UpdateHealth(s.hp,s.pct,unit);UpdatePlateDisposition(s.hp,unit);UpdateSimpleGlow(s,unit)
  if style==2 and s.roundHealthCap then
    local bar=s.hp
    local valueOK,value=pcall(bar.GetValue,bar)
    local rangeOK,minValue,maxValue=pcall(bar.GetMinMaxValues,bar)
    valueOK=valueOK and Public(value)~=nil
    rangeOK=rangeOK and Public(minValue)~=nil and Public(maxValue)~=nil
    if valueOK and rangeOK and type(Public(value))=="number" and
        type(Public(minValue))=="number" and type(Public(maxValue))=="number" and Public(maxValue)>Public(minValue) then
      local fraction=math.max(0,math.min(1,(Public(value)-Public(minValue))/(Public(maxValue)-Public(minValue))))
      s.roundHealthCap:ClearAllPoints()
      s.roundHealthCap:SetPoint("CENTER",bar,"LEFT",(bar.aetherConfiguredWidth or 266)*fraction-4,0)
      s.roundHealthCap:Show()
    else
      -- If health is protected, try to follow the StatusBar's live fill region
      -- directly without reading its value or calculating with protected data.
      local fill=bar:GetStatusBarTexture()
      if fill then
        s.roundHealthCap:ClearAllPoints()
        local anchored=pcall(s.roundHealthCap.SetPoint,s.roundHealthCap,"CENTER",fill,"RIGHT",-4,0)
        s.roundHealthCap:SetShown(anchored)
      else
        s.roundHealthCap:Hide()
      end
    end
    local disposition=s.hp.aetherDisposition
    if disposition=="hostile" then s.roundHealthCap:SetVertexColor(1,.18,.20,1)
    elseif disposition=="neutral" then s.roundHealthCap:SetVertexColor(.28,.92,.38,1)
    elseif disposition=="tapped" then s.roundHealthCap:SetVertexColor(.58,.58,.58,1)
    else s.roundHealthCap:SetVertexColor(.05,.78,.72,1) end
  end
  if style==1 and s.healthPanel then
    local hr,hg,hb=.05,.78,.72
    if s.hp.aetherDisposition=="hostile" then hr,hg,hb=1,.18,.20
    elseif s.hp.aetherDisposition=="neutral" then hr,hg,hb=.28,.92,.38
    elseif s.hp.aetherDisposition=="tapped" then hr,hg,hb=.58,.58,.58 end
    s.healthPanel:SetColorTexture(hr*.30,hg*.30,hb*.30,.55)
    -- The status bar background sits above healthPanel, so tint the actual
    -- trough as well; match the empty portion to the active health color.
    if s.hp.aetherBackground then
      if s.hp.aetherDisposition=="hostile" then s.hp.aetherBackground:SetColorTexture(.15,.018,.03,.96)
      elseif s.hp.aetherDisposition=="neutral" then s.hp.aetherBackground:SetColorTexture(.025,.14,.045,.96)
      elseif s.hp.aetherDisposition=="tapped" then s.hp.aetherBackground:SetColorTexture(.09,.09,.09,.96)
      else s.hp.aetherBackground:SetColorTexture(.012,.075,.065,.96) end
    end
  end
  s.nativeUF=p.nativeUF
  UpdatePlateAuras(s,unit)
  -- Put debuffs below the player frame, away from the relocated guild label.
  -- Casts retain their separate row below the class label.
  for i,slot in ipairs(s.auraIcons or {}) do
    slot:ClearAllPoints()
    if s.hasClassTag then slot:SetPoint("TOPLEFT",s,"TOPLEFT",14+(i-1)*18,-78)
    else slot:SetPoint("TOPLEFT",s,"TOPLEFT",126+(i-1)*17,-78) end
  end
  s.castFrame:ClearAllPoints()
  if s.hasClassTag then
    s.castFrame:SetSize(154,15);s.castFrame:SetPoint("TOPLEFT",s,"TOPLEFT",130,-60)
    s.castFrame.bar:SetSize(137,4)
  else
    s.castFrame:SetSize(180,15);s.castFrame:SetPoint("TOPLEFT",s,"TOPLEFT",57,-60)
    s.castFrame.bar:SetSize(163,4)
  end
  UpdatePlateCast(s,unit)
  -- The legacy low-health full-frame glow is a square overlay and spills past
  -- the sculpted simplified artwork. Keep simplified frames clean at low HP.
  s.lowGlow:SetAlpha(0)
  s:SetShown(true)
end
local function PlaceCastFrame(frame,enemy)
  if not frame then return end
  local key=enemy and "enemy" or "friendly"
  if frame.aetherPosition==key then return end
  frame.aetherPosition=key
  frame:ClearAllPoints()
  frame:SetSize(180,15)
  frame:SetPoint("TOPLEFT",frame:GetParent(),"TOPLEFT",enemy and 100 or 87,enemy and -60 or -53)
  if frame.bar then
    frame.bar:ClearAllPoints()
    frame.bar:SetPoint("BOTTOMLEFT",frame,"BOTTOMLEFT",14,1)
    frame.bar:SetSize(163,4)
  end
end
local function PlaceFancyAuraRow(p)
  -- Keep Blizzard's own aura icons and preserve their in-combat rendering.
  -- Re-anchor them only out of combat because the native nameplate container
  -- may be protected while combat is active.
  if not p or InCombatLockdown() then return end
  local aura=p.nativeUF and p.nativeUF.AurasFrame
  if not aura or p.nativeAuraRowMoved==aura then return end
  local ok=pcall(function()
    aura:ClearAllPoints()
    aura:SetPoint("TOPLEFT",p,"TOPLEFT",93,-78)
  end)
  if ok then p.nativeAuraRowMoved=aura end
end
local function PlateStyle(p,unit)
  local tier=PlateSkinFor(unit)
  local t=TIERS[tier]
  local groupPlayer=IsGroupPlayer(unit)
  local enemy=Public(UnitCanAttack("player",unit))==true
  PlaceCastFrame(p.castFrame,enemy)
  if p.simpleFrame then PlaceCastFrame(p.simpleFrame.castFrame,enemy) end
  local groupSuffix=(groupPlayer and tier=="player") and "_group" or ""
  local artKey=tier..(db.cinematic and ":cinematic" or ":classic")..groupSuffix
  if p.tier~=artKey then
    p.tier=artKey
    p.shell:SetTexture(MEDIA..(db.cinematic and "plate_cinematic_" or "plate_")..tier..groupSuffix..".tga")
    p.badge:SetTexture(t.badge and MEDIA..t.badge..".tga" or nil)
  end
  UpdatePlateBadge(p,unit,tier)
  if p.skinningMarker then
    local markerParent=((tonumber(db.plateStyle) or 0)>0 and p.simpleFrame) or p
    if markerParent and p.skinningMarker:GetParent()~=markerParent then p.skinningMarker:SetParent(markerParent) end
    if markerParent then
      p.skinningMarker:ClearAllPoints()
      p.skinningMarker:SetPoint("TOPLEFT",markerParent,"TOPLEFT",274,-48)
      p.skinningMarker:SetFrameLevel(markerParent:GetFrameLevel()+24)
    end
    local enoughSkill=SkinningSkillIsEnough(unit)
    if p.skinningMarkerBorder then
      if enoughSkill==true then p.skinningMarkerBorder:SetColorTexture(.20,1,.34,.98)
      elseif enoughSkill==false then p.skinningMarkerBorder:SetColorTexture(1,.20,.18,.98)
      else p.skinningMarkerBorder:SetColorTexture(.98,.69,.31,.95) end
    end
    p.skinningMarker:SetShown(db.showSkinningIndicator and IsKnownSkinnableKind(unit)==true)
  end
  -- Add a compact class tag only to actual players (not NPCs or pets).
  -- Share the existing class lane so casts and threat keep their spacing.
  if p.classTag then
    local playerFlag=UnitIsPlayer and UnitIsPlayer(unit)
    local localized,token
    if db.showPlayerClass and not Secret(playerFlag) then
      if playerFlag and UnitClass then
        local rawName,rawToken=UnitClass(unit)
        localized,token=Public(rawName),Public(rawToken)
      elseif not playerFlag and UnitCreatureType then
        local ok,kind=pcall(UnitCreatureType,unit)
        if ok then localized=Public(kind) end
      end
    end
    if type(localized)=="string" and localized~="" then
      p.className:SetText(localized)
      local color=type(token)=="string" and RAID_CLASS_COLORS and RAID_CLASS_COLORS[token]
      local r,g,b=1,.82,.42
      if color then r,g,b=color.r,color.g,color.b end
      p.className:SetTextColor(r,g,b,1)
      if p.classBg then p.classBg:SetColorTexture(r,g,b,.11) end
      p.classAccent:SetColorTexture(r,g,b,.95)
      if p.classRule then p.classRule:SetColorTexture(r,g,b,.52) end
      p.hasClassTag=true;p.classTag:Show()
    else
      p.hasClassTag=false;p.className:SetText("");p.classTag:Hide()
    end
  end
  if p.guildName then
    local isPlayer=UnitIsPlayer and Public(UnitIsPlayer(unit))
    local guild
    if isPlayer==true and type(GetGuildInfo)=="function" then
      local ok,name=pcall(GetGuildInfo,unit)
      if ok then guild=Public(name) end
    end
    if type(guild)=="string" and guild~="" then
      p.guildName:SetText("<"..guild..">")
      p.guildName:SetTextColor(.98,.82,.54,1)
      p.guildName:Show()
    else
      p.guildName:SetText("")
      p.guildName:Hide()
    end
  end
  if p.interior then p.interior:SetShown(db.plateInterior) end
  if p.ambient then
    if p.auraTier~=artKey then
      p.ambient:SetTexture(MEDIA..(db.cinematic and "aura_cinematic_" or "aura_")..tier..".tga")
      local flavor=(tier=="elite") and "gold" or ((tier=="boss" or tier=="epic") and "purple" or (tier=="rare" and "teal" or "silver"))
      p.flashTexture:SetTexture(MEDIA.."glow_"..flavor..".tga")
      p.combatGlow:SetTexture(MEDIA..(db.cinematic and "edgeglow_cinematic_" or "edgeglow_")..tier..groupSuffix..".tga")
      p.auraTier=artKey
    end
    local stronger=(tier=="elite" or tier=="boss" or tier=="epic")
    if stronger and db.ambient and db.intensity>0 then
      if not p.ambientAnimation:IsPlaying() then p.ambientAnimation:Play() end
    else
      p.ambientAnimation:Stop();p.ambient:SetAlpha(0)
    end
  end
  SetUnitName(p.name,unit,"Enemy")
  -- Some friendly nameplates include an RP/full display name not in UnitName().
  -- Reuse Blizzard's formatted name when it is public, before suppressing the art.
  if p.nativeUF and p.nativeUF.name and p.nativeUF.name.GetText then
    local native=Public(p.nativeUF.name:GetText())
    if type(native)=="string" and native~="" then p.name:SetText(native) end
  end
  if tier=="player" then p.name:SetTextColor(.77,.97,1)
  elseif tier=="normal" then p.name:SetTextColor(.91,.95,1)
  elseif tier=="elite" then p.name:SetTextColor(1,.90,.68)
  else p.name:SetTextColor(.97,.94,.88) end
  p.level:SetText(LevelText(unit))
  p.level:SetTextColor(unpack(t.rgb))
  UpdateHealth(p.hp,p.pct,unit)
  UpdatePlateDisposition(p.hp,unit)
  UpdatePlateAuras(p,unit)
  UpdatePlateCast(p,unit)
  UpdateLow(p,unit)
  p.simpleActive=(tonumber(db.plateStyle) or 0)>0
  UpdateCombatGlow(p,unit)
  local style=math.max(0,math.min(3,math.floor(tonumber(db.plateStyle) or 0)))
  local ornate=style==0
  -- NativeDetails places all native aura rows for every style.
  if ornate then UpdateSimpleGlow(p,unit,true) end
  p:SetShown(ornate)
  if p.simpleFrame then
    p.simpleFrame:SetShown(not ornate)
    if not ornate then UpdateSimplePlate(p,unit,style) end
  end
  if not ornate then
    p.ambientAnimation:Stop();p.ambient:SetAlpha(0)
    p.flashAnimation:Stop();p.flashTexture:SetAlpha(0)
    p.lowGlow:SetAlpha(0)
    p.combatAnimation:Stop();p.combatGlow:SetAlpha(0)
  end
  UpdateTargetPulse(p,unit,style)
  UpdatePlateClarity(p,unit)
  NS.UpdateQuestDropText(p,ornate and p or p.simpleFrame,unit,IsCurrentTargetPlate(p,unit))
  local auraOK,auraError=pcall(NS.UpdateDebuffRow,p,ornate and p or p.simpleFrame,unit,true)
  p.maDebuffError=not auraOK and tostring(auraError) or nil
  NS.UpdatePlateClickArea(p,ornate and p or p.simpleFrame)
  NS.UpdatePlateMenu(p,ornate and p or p.simpleFrame,unit)
  NS.UpdatePlayerPvPBadge(ornate and p or p.simpleFrame,unit)
  NS.UpdateNativeDetails(p,ornate and p or p.simpleFrame,db.cleanNative,unit)
  -- Raid markers are independent of native-art cleanup and follow all upper labels.
  local markerOK,markerError=pcall(NS.UpdateRaidMarker,p,ornate and p or p.simpleFrame,unit)
  p.maMarkerError=not markerOK and tostring(markerError) or nil
end
local function CreatePlate(plate,unitFrame)
  if not unitFrame or (unitFrame.IsForbidden and unitFrame:IsForbidden()) then return end
  -- Parent custom art to the world-anchored outer nameplate, NOT the native
  -- UnitFrame. This allows native Blizzard artwork to be transparent while
  -- keeping its click-to-target HitTestFrame and our ornate replacement visible.
  -- Still anchor to the corresponding UnitFrame's health-bar region.
  local p=CreateFrame("Frame",nil,plate)
  p:SetSize(294,75)
  -- Keep the overlay above Blizzard's extra nameplate visual layers.
  p:SetFrameLevel(math.max(unitFrame:GetFrameLevel(),plate:GetFrameLevel())+30)
  p:EnableMouse(false)
  local anchor=unitFrame.HealthBarsContainer or unitFrame.healthBar or unitFrame.HealthBar or unitFrame
  p:SetPoint("CENTER",anchor,"CENTER",-5,2)
  -- No large rectangular matte! The shell texture uses alpha around its
  -- sculpted silhouette, and an opaque backing produced black squares behind
  -- the ornate edges. An optional subtle inset is confined to the shell opening.
  local interior=p:CreateTexture(nil,"BACKGROUND")
  interior:SetPoint("TOPLEFT",p,"TOPLEFT",85,-17)
  interior:SetSize(181,35)
  interior:SetColorTexture(.012,.018,.035,.38)
  interior:SetShown(db.plateInterior)
  p.interior=interior
  local shell=p:CreateTexture(nil,"ARTWORK",nil,1)
  shell:SetAllPoints();p.shell=shell
  local portrait=p:CreateTexture(nil,"ARTWORK",nil,0)
  -- The cinematic TGA has its circular portrait opening at (51,31), measured
  -- from the top-left of the 294x75 plate. Center against that opening rather
  -- than the middle of the plate (the former anchor sat low and to the left).
  portrait:SetSize(45,45)
  portrait:SetPoint("CENTER",p,"TOPLEFT",51,-31)
  portrait:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
  -- Crop the square unit portrait to the round silver medallion. Use the
  -- client's built-in circular mask if available; gracefully skip otherwise.
  if p.CreateMaskTexture and portrait.AddMaskTexture then
    pcall(function()
      local mask=p:CreateMaskTexture()
      mask:SetPoint("CENTER",portrait,"CENTER")
      mask:SetSize(45,45)
      mask:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
      portrait:AddMaskTexture(mask)
      p.portraitMask=mask
    end)
  end
  p.portrait=portrait
  local n=MakeText(p,12)
  n:SetFont("Fonts\\FRIZQT__.TTF",12,"THICKOUTLINE")
  -- Keep names clear of the portrait ring and the level plaque.
  n:SetPoint("TOPLEFT",p,"TOPLEFT",93,-13);n:SetWidth(143);p.name=n
  local guild=MakeText(p,10,"LEFT")
  guild:SetFont("Fonts\\FRIZQT__.TTF",10,"THICKOUTLINE")
  guild:SetPoint("TOPLEFT",p,"TOPLEFT",93,5)
  guild:SetSize(190,14);guild:SetJustifyV("MIDDLE");guild:SetTextColor(.98,.82,.54,1)
  guild:Hide();p.guildName=guild
  local lvl=MakeText(p,10,"CENTER")
  -- The level-medallion center is near x=255, y=24 in the cinematic artwork.
  -- Center a fixed box there, rather than right-justifying from the panel edge.
  lvl:SetSize(24,16)
  lvl:SetPoint("CENTER",p,"TOPLEFT",255,-24)
  lvl:SetJustifyV("MIDDLE")
  p.level=lvl
  -- The health window in the shell art is centered slightly above the old
  -- baseline; move the fill up three UI units without changing its dimensions.
  p.hp=MakeBar(p,177,12,87,-37,"hp")
  -- The overhead percentage is layered above the colored StatusBar texture.
  p.pct=MakeHealthPercent(p.hp,10,169,0)
  p.pct.maHealthValues=true
  p.pct:ClearAllPoints();p.pct:SetPoint("CENTER",p.hp,"CENTER",0,0);p.pct:SetJustifyH("CENTER")
  -- Light class tag near the frame's lower-left edge. Its glass tint, accent,
  -- and rule all follow Blizzard's class color without adding an opaque matte.
  local classTag=CreateFrame("Frame",nil,p)
  classTag:SetPoint("TOPLEFT",p,"TOPLEFT",92,-56)
  classTag:SetSize(110,17)
  classTag:EnableMouse(false)
  classTag:SetFrameLevel(p:GetFrameLevel()+7)
  local classBg=classTag:CreateTexture(nil,"BACKGROUND")
  classBg:SetAllPoints(classTag)
  classBg:SetColorTexture(.08,.07,.10,.11)
  local classAccent=classTag:CreateTexture(nil,"ARTWORK")
  classAccent:SetPoint("TOPLEFT",classTag,"TOPLEFT",1,-2)
  classAccent:SetSize(3,13)
  classAccent:SetColorTexture(.80,.66,1,.95)
  local classRule=classTag:CreateTexture(nil,"ARTWORK")
  classRule:SetPoint("BOTTOMLEFT",classTag,"BOTTOMLEFT",6,1)
  classRule:SetPoint("BOTTOMRIGHT",classTag,"BOTTOMRIGHT",-2,1)
  classRule:SetHeight(1)
  classRule:SetColorTexture(.80,.66,1,.52)
  local className=MakeText(classTag,11,"LEFT")
  className:SetFont("Fonts\\FRIZQT__.TTF",11,"THICKOUTLINE")
  className:SetPoint("LEFT",classTag,"LEFT",9,0)
  className:SetSize(98,16)
  className:SetJustifyV("MIDDLE")
  p.classTag,p.className,p.classAccent,p.classBg,p.classRule=classTag,className,classAccent,classBg,classRule
  classTag:Hide()
  -- Up to three harmful auras sit below the player frame, clear of the guild
  -- and name rows. They never intercept targeting.
  p.auraIcons={}
  for i=1,3 do
    local slot=CreateFrame("Frame",nil,p)
    slot:SetSize(14,14)
    slot:SetPoint("TOPLEFT",p,"TOPLEFT",93+(i-1)*17,-78)
    slot:SetFrameLevel(p:GetFrameLevel()+8)
    slot:EnableMouse(false)
    local bg=slot:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints();bg:SetColorTexture(.95,.30,.24,1)
    local texture=slot:CreateTexture(nil,"ARTWORK")
    texture:SetPoint("TOPLEFT",slot,"TOPLEFT",1,-1);texture:SetPoint("BOTTOMRIGHT",slot,"BOTTOMRIGHT",-1,1)
    local count=MakeText(slot,8,"RIGHT")
    count:SetFont("Fonts\\FRIZQT__.TTF",8,"THICKOUTLINE")
    count:SetPoint("BOTTOMRIGHT",slot,"BOTTOMRIGHT",0,0);count:SetWidth(12)
    slot.icon,slot.count=texture,count
    slot:Hide();p.auraIcons[i]=slot
  end
  local castFrame=CreateFrame("Frame",nil,p)
  castFrame:SetSize(180,18)
  castFrame:SetPoint("TOPLEFT",p,"TOPLEFT",87,-53)
  castFrame:SetFrameLevel(p:GetFrameLevel()+9)
  castFrame:EnableMouse(false)
  local castBg=castFrame:CreateTexture(nil,"BACKGROUND")
  castBg:SetAllPoints();castBg:SetColorTexture(.12,.065,.13,.88)
  local castBorder={}
  for i=1,4 do
    castBorder[i]=castFrame:CreateTexture(nil,"BORDER")
    castBorder[i]:SetColorTexture(.88,.66,.34,.95)
  end
  castBorder[1]:SetPoint("TOPLEFT",castFrame,"TOPLEFT");castBorder[1]:SetPoint("TOPRIGHT",castFrame,"TOPRIGHT");castBorder[1]:SetHeight(1)
  castBorder[2]:SetPoint("BOTTOMLEFT",castFrame,"BOTTOMLEFT");castBorder[2]:SetPoint("BOTTOMRIGHT",castFrame,"BOTTOMRIGHT");castBorder[2]:SetHeight(1)
  castBorder[3]:SetPoint("TOPLEFT",castFrame,"TOPLEFT");castBorder[3]:SetPoint("BOTTOMLEFT",castFrame,"BOTTOMLEFT");castBorder[3]:SetWidth(1)
  castBorder[4]:SetPoint("TOPRIGHT",castFrame,"TOPRIGHT");castBorder[4]:SetPoint("BOTTOMRIGHT",castFrame,"BOTTOMRIGHT");castBorder[4]:SetWidth(1)
  local castIcon=castFrame:CreateTexture(nil,"ARTWORK")
  castIcon:SetPoint("TOPLEFT",castFrame,"TOPLEFT",1,-1);castIcon:SetSize(12,12)
  local castBar=CreateFrame("StatusBar",nil,castFrame)
  castBar:SetPoint("BOTTOMLEFT",castFrame,"BOTTOMLEFT",14,1);castBar:SetSize(163,4)
  castBar:SetStatusBarTexture(MEDIA.."bar_cast.tga")
  castBar:SetMinMaxValues(0,1);castBar:SetValue(.55)
  local castText=MakeText(castFrame,8,"LEFT")
  castText:SetFont("Fonts\\FRIZQT__.TTF",8,"THICKOUTLINE")
  castText:SetPoint("TOPLEFT",castFrame,"TOPLEFT",15,-1);castText:SetPoint("RIGHT",castFrame,"RIGHT",-30,0);castText:SetHeight(10)
  castText:SetTextColor(1,.82,.46,1)
  local remaining=MakeText(castFrame,8,"RIGHT")
  remaining:SetFont("Fonts\\FRIZQT__.TTF",8,"THICKOUTLINE")
  remaining:SetPoint("TOPRIGHT",castFrame,"TOPRIGHT",-3,-1);remaining:SetSize(27,10)
  remaining:SetTextColor(1,.92,.72,1)
  castFrame.icon,castFrame.bar,castFrame.text,castFrame.remaining=castIcon,castBar,castText,remaining
  castFrame:Hide();p.castFrame=castFrame
  p.simpleFrame=CreateSimplePlate(plate,p)
  -- Separate sibling keeps the marker visible for both Fancy (p) and
  -- Simplified (p.simpleFrame) styles, without intercepting nameplate clicks.
  local skinningMarker=CreateFrame("Frame",nil,p)
  skinningMarker:SetSize(16,16)
  skinningMarker:SetPoint("TOPLEFT",p,"TOPLEFT",274,-48)
  skinningMarker:SetFrameLevel(p:GetFrameLevel()+24)
  skinningMarker:EnableMouse(false)
  local markerBorder=skinningMarker:CreateTexture(nil,"BACKGROUND")
  markerBorder:SetAllPoints();markerBorder:SetColorTexture(.98,.69,.31,.95)
  local markerBack=skinningMarker:CreateTexture(nil,"BORDER")
  markerBack:SetPoint("TOPLEFT",skinningMarker,"TOPLEFT",1,-1)
  markerBack:SetPoint("BOTTOMRIGHT",skinningMarker,"BOTTOMRIGHT",-1,1)
  markerBack:SetColorTexture(.018,.012,.035,.96)
  local markerIcon=skinningMarker:CreateTexture(nil,"ARTWORK")
  markerIcon:SetPoint("TOPLEFT",skinningMarker,"TOPLEFT",2,-2)
  markerIcon:SetPoint("BOTTOMRIGHT",skinningMarker,"BOTTOMRIGHT",-2,2)
  markerIcon:SetTexture("Interface\\Icons\\INV_Misc_Pelt_Wolf_01")
  skinningMarker:Hide();p.skinningMarker=skinningMarker;p.skinningMarkerBorder=markerBorder
  local badge=p:CreateTexture(nil,"OVERLAY",nil,2)
  -- Center marker horizontally above the actual overhead frame (no hard-coded x drift).
  badge:SetSize(46,24)
  badge:SetPoint("BOTTOM",p,"TOP",0,-11)
  p.badge=badge
  AddEffects(p)
  p:Hide()
  p.nativeUF=unitFrame
  unitFrame.aetherPlate=p
  return p
end
-- Keep Blizzard's native aura and cast containers visible: the Forever client
-- may make their data secret to addon Lua during combat. Suppress only native
-- name/health/rank visuals that duplicate the ornate overlay. Do not Hide() the
-- UnitFrame or its input regions; that preserves click-to-target behavior.
function NS.CreateElementPreviewPlate(host,uf)
  return CreatePlate(host,uf)
end
function NS.StyleElementPreview(p,style)
  local v=style==0 and p or p.simpleFrame
  p:SetShown(style==0);p.simpleFrame:SetShown(style~=0)
  p.shell:SetTexture(MEDIA.."plate_cinematic_player.tga")
  p.portrait:SetTexture("Interface\\Icons\\Ability_Hunter_BeastTaming")
  if style>0 then StyleSimplePlate(v,style,false) end
  v.name:SetText("Preview Hunter");v.level:SetText("60")
  local guild=v.guild or v.guildName;guild:SetText("<MA Preview Guild>");guild:Show()
  v.className:SetText("Hunter");v.className:SetTextColor(.65,1,.4);v.classTag:Show();v.hasClassTag=true
  v.hp:SetMinMaxValues(0,1000);v.hp:SetValue(600);v.hp:SetStatusBarColor(.1,.85,.6)
  v.pct:SetText("600 / 1000")
  v.badge:SetTexture(MEDIA.."badge_crown_gold.tga");v.badge:Show()
  for _,icon in ipairs(v.auraIcons) do icon:Hide() end
  p.skinningMarker:SetParent(v);p.skinningMarker:ClearAllPoints();p.skinningMarker:SetPoint("TOPRIGHT",v,"TOPRIGHT",0,-80);p.skinningMarker:Show()
  return v
end
local function NativeAlpha(uf)
  if not uf then return nil end
  local ok,alpha=pcall(function() return uf:GetAlpha() end)
  if ok and not Secret(alpha) and type(alpha)=="number" then return alpha end
  return nil
end
local function SetNativeAlpha(uf,alpha)
  if not uf or nativeAlphaGuard[uf] then return false end
  nativeAlphaGuard[uf]=true
  local ok=pcall(function() uf:SetAlpha(alpha) end)
  nativeAlphaGuard[uf]=nil
  return ok
end
local function NativeVisualParts(uf,p)
  return NS.NativeDetailsParts(uf)
end
local function HookNativeAlpha(region)
  if nativeAlphaHooked[region] or not hooksecurefunc then return end
  nativeAlphaHooked[region]=true
  -- Blizzard may reset child alpha while reusing a nameplate. Reapply only to
  -- the specific native decoration (including AurasFrame only in simplified
  -- styles), never to CastBarsContainer.
  local ok=pcall(function()
    hooksecurefunc(region,"SetAlpha",function(frame)
      if nativeAlphaGuard[frame] or not db or not db.cleanNative or not db.showNameplates then return end
      local p=nativePartOwner[frame] or frame.aetherPlate
      if not p or not p.nativeWantsHidden or not (p:IsShown() or (p.simpleFrame and p.simpleFrame:IsShown())) then return end
      if not p.nativeOriginalParts or p.nativeOriginalParts[frame]==nil then return end
      local current=NativeAlpha(frame)
      if current and current>0.001 then
        SetNativeAlpha(frame,0)
      end
    end)
  end)
  if not ok then nativeAlphaHooked[region]=nil end
end
local function SuppressNative(p,uf)
  if not p or not uf or not db.cleanNative then return end
  p.nativeWantsHidden=true
  p.nativeOriginalParts=p.nativeOriginalParts or {}
  local parts=NativeVisualParts(uf,p)
  local failed=#parts==0
  for _,part in ipairs(parts) do
    nativePartOwner[part]=p
    HookNativeAlpha(part)
    local current=NativeAlpha(part)
    if p.nativeOriginalParts[part]==nil and current~=nil then
      p.nativeOriginalParts[part]=current
    end
    if current==nil then
      -- Do not change alpha if we cannot read its original value; otherwise
      -- there would be no safe way to restore it when the option is disabled.
      failed=true
    elseif current>0.001 then
      local ok=SetNativeAlpha(part,0)
      local after=NativeAlpha(part)
      if not ok or (after~=nil and after>0.001) then failed=true end
    end
  end
  p.nativeSuppressed=not failed
  p.nativeSuppressError=failed
  if p.nativeSuppressed then nativeHistory[p]=true end
end
local function RestoreNative(p)
  if not p then return end
  p.nativeWantsHidden=false
  local failed=false
  for part,alpha in pairs(p.nativeOriginalParts or {}) do
    local current=NativeAlpha(part)
    if current==nil or math.abs(current-alpha)>0.001 then
      local ok=SetNativeAlpha(part,alpha)
      local after=NativeAlpha(part)
      if not ok or (after~=nil and math.abs(after-alpha)>0.001) then
        failed=true
      else
        p.nativeOriginalParts[part]=nil
        if nativePartOwner[part]==p then nativePartOwner[part]=nil end
      end
    else
      p.nativeOriginalParts[part]=nil
      if nativePartOwner[part]==p then nativePartOwner[part]=nil end
    end
  end
  if failed then
    p.nativeSuppressError=true
    nativeHistory[p]=true
    return
  end
  p.nativeOriginalParts=nil
  p.nativeSuppressed=false
  p.nativeSuppressError=false
  nativeHistory[p]=nil
end
local function AddPlate(unit)
  if not db.showNameplates or not C_NamePlate or not C_NamePlate.GetNamePlateForUnit then return end
  if not PlateEligible(unit) then return end
  local plate=C_NamePlate.GetNamePlateForUnit(unit)
  if not plate then return end
  local assigned=plate.GetUnit and Public(plate:GetUnit())
  if type(assigned)=="string" and assigned~=unit then return end
  local uf=plate.UnitFrame
  if not uf or (uf.IsForbidden and uf:IsForbidden()) then return end
  local p=uf.aetherPlate
  if p and p.aetherBuild~=AddonVersion() then
    RestoreNative(p);p:Hide()
    if p.simpleFrame then p.simpleFrame:Hide() end
    uf.aetherPlate=nil;p=nil
  end
  if not p then p=CreatePlate(plate,uf) end
  if not p then return end
  p.aetherBuild=AddonVersion()
  -- Nameplates are pooled; reconnect the existing overlay when reused.
  if p:GetParent()~=plate and not IsCombat() then
    p:SetParent(plate)
    if p.simpleFrame then p.simpleFrame:SetParent(plate) end
  end
  p.nativeUF=uf
  if plateByToken[unit] and plateByToken[unit]~=p then
    RestoreNative(plateByToken[unit]);plateByToken[unit]:Hide()
    if plateByToken[unit].simpleFrame then plateByToken[unit].simpleFrame:Hide() end
  end
  if SetPortraitTexture then SetPortraitTexture(p.portrait,unit) end
  p.portrait:SetTexCoord(.1,.9,.1,.9)
  PlateStyle(p,unit)
  plateByToken[unit]=p
  if db.cleanNative then SuppressNative(p,uf) else RestoreNative(p) end
end
local function RemovePlate(unit)
  NS.ClearSideDamage(unit)
  local p=plateByToken[unit]
  if p then
    RestoreNative(p)
    NS.RestorePlateClickArea(p)
    NS.RestoreNativeDetails(p)
    NS.UpdateDebuffRow(p,nil,nil,false)
    p:Hide()
    if p.simpleFrame then p.simpleFrame:Hide() end
  end
  plateByToken[unit]=nil
end
local function RefreshPlates()
  if not db then return end
  for token,p in pairs(plateByToken) do
    if not db.showNameplates or not PlateEligible(token) then RemovePlate(token)
    else
      -- Options such as the style selector must redraw plates that are already
      -- attached, even if a recent token scan did not include them.
      PlateStyle(p,token)
      -- Rebuild the native visibility set after a style switch: simplified
      -- owns the debuff row, while Fancy restores Blizzard's native aura row.
      RestoreNative(p)
      if db.cleanNative then SuppressNative(p,p.nativeUF) end
    end
  end
  if not db.showNameplates then return end
  for unit in pairs(units) do AddPlate(unit) end
end
local function UpdateNameplate(unit)
  if db and db.showNameplates and plateByToken[unit] then PlateStyle(plateByToken[unit],unit) end
end
local function RefreshNameplateTokens()
  wipe(units)
  if C_NamePlate and C_NamePlate.GetNamePlates then
    for _,plate in ipairs(C_NamePlate.GetNamePlates() or {}) do
      local token=Public(plate.namePlateUnitToken) or Public(plate.unitToken)
      if not token and plate.GetUnit then token=Public(plate:GetUnit()) end
      if type(token)=="string" and token:match("^nameplate%d+$") then units[token]=true end
    end
  end
  RefreshPlates()
end
local function ApplyOption(key,value)
  if IsCombat() and (key=="compactPlates" or key=="stackPlates") then
    Say("Resize nameplates outside combat.")
    return false
  end
  if IsCombat() and (key=="showNameplates" or key=="showFriendlyPlates" or key=="cleanNative") then
    Say("Change nameplate options outside combat.")
    return false
  end
  -- Keep the selector's saved value in the actual 0..3 style range. A previous
  -- increment formula could save 4 after Simplified 3, show the fallback label
  -- "Fancy", and still render Simplified 3 after the renderer clamped it.
  if key=="plateStyle" then
    value=math.floor(tonumber(value) or 0)%4
  end
  db[key]=value
  if key=="stackPlates" or key=="showNameplates" then ApplyPlateStacking() end
  if key=="scale" then PlaceAll()
  elseif key=="damageTextScale" then NS.SetSideDamageScale(value)
  elseif key=="sidewaysDamage" then ApplyFloatingText(db.showFloatingText)
  elseif key=="showFloatingText" then ApplyFloatingText(value)
  elseif key=="showNameplates" or key=="showFriendlyPlates" then RefreshNameplateTokens();ApplyFloatingText(db.showFloatingText)
  elseif key=="showSkinningIndicator" then
    for token,p in pairs(plateByToken) do if p and p:IsShown() then PlateStyle(p,token) end end
  elseif key=="plateScale" or key=="compactPlates" or key=="inactivePlateAlpha" or key=="plateInterior" or key=="showPlayerClass" or key=="plateStyle" or key=="simpleColor" or key=="simpleGlow" then RefreshPlates()
  elseif key=="grayTapDenied" then
    for token,p in pairs(plateByToken) do if p and p:IsShown() then PlateStyle(p,token) end end
  elseif key=="cinematic" then
    for _,f in pairs(frames) do if f and f.skin then f.skin=nil end end
    for _,p in pairs(plateByToken) do if p then p.tier=nil;p.auraTier=nil end end
    RefreshPlates();RefreshAll()
  elseif key=="cleanNative" then
    for _,p in pairs(plateByToken) do
      if value then SuppressNative(p,p.nativeUF) else RestoreNative(p) end
    end
  end
  RefreshAll()
  return true
end
local function RGBToHSV(r,g,b)
  local mx=math.max(r,g,b);local mn=math.min(r,g,b);local d=mx-mn;local h=0
  if d>0 then
    if mx==r then h=((g-b)/d)%6 elseif mx==g then h=(b-r)/d+2 else h=(r-g)/d+4 end
    h=h/6
  end
  return h,mx>0 and d/mx or 0,mx
end
local function HSVToRGB(h,s,v)
  local i=math.floor(h*6);local f=h*6-i
  local p=v*(1-s);local q=v*(1-f*s);local t=v*(1-(1-f)*s);i=i%6
  if i==0 then return v,t,p elseif i==1 then return q,v,p elseif i==2 then return p,v,t
  elseif i==3 then return p,q,v elseif i==4 then return t,p,v else return v,p,q end
end
local simpleColorPicker
local function CreateSimpleColorPicker()
  if simpleColorPicker then return simpleColorPicker end
  local frame=CreateFrame("Frame","AetherEncounterSimpleColorPicker",UIParent)
  frame:SetSize(390,390);frame:SetPoint("CENTER",UIParent,"CENTER",0,0)
  frame:SetFrameStrata("DIALOG");frame:SetToplevel(true);frame:EnableMouse(true)
  local bg=frame:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints();bg:SetColorTexture(.025,.025,.055,.98)
  local title=MakeText(frame,18);title:SetPoint("TOPLEFT",frame,"TOPLEFT",20,-18)
  title:SetText("SIMPLIFIED FRAME COLOR");title:SetTextColor(.90,.72,1)
  local hint=MakeText(frame,11);hint:SetPoint("TOPLEFT",title,"BOTTOMLEFT",0,-5)
  hint:SetText("Choose an accent hue, then adjust brightness.");hint:SetTextColor(.78,.78,.86)
  local wheel=CreateFrame("Button",nil,frame);wheel:SetSize(256,256);wheel:SetPoint("TOPLEFT",frame,"TOPLEFT",24,-55)
  local wheelTexture=wheel:CreateTexture(nil,"ARTWORK");wheelTexture:SetAllPoints(wheel);wheelTexture:SetTexture(MEDIA.."colorwheel.tga")
  local preview=frame:CreateTexture(nil,"ARTWORK");preview:SetSize(48,48);preview:SetPoint("TOPRIGHT",frame,"TOPRIGHT",-24,-68)
  local rgbText=MakeText(frame,11);rgbText:SetPoint("TOPRIGHT",preview,"BOTTOMRIGHT",0,-8);rgbText:SetWidth(96);rgbText:SetJustifyH("RIGHT");rgbText:SetTextColor(.88,.88,.93)
  local brightnessLabel=MakeText(frame,12);brightnessLabel:SetPoint("TOPLEFT",frame,"TOPLEFT",25,-325);brightnessLabel:SetText("Brightness");brightnessLabel:SetTextColor(1,.77,.41)
  local brightnessValue=MakeText(frame,12,"RIGHT");brightnessValue:SetPoint("TOPRIGHT",frame,"TOPRIGHT",-27,-325);brightnessValue:SetWidth(55);brightnessValue:SetTextColor(.90,.75,1)
  local slider=CreateFrame("Slider",nil,frame,"OptionsSliderTemplate");slider:SetPoint("TOPLEFT",frame,"TOPLEFT",28,-348);slider:SetSize(320,16)
  slider:SetMinMaxValues(.25,1);slider:SetValueStep(.01);if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
  local close=CreateFrame("Button",nil,frame,"UIPanelButtonTemplate");close:SetSize(80,24);close:SetPoint("BOTTOMRIGHT",frame,"BOTTOMRIGHT",-20,17)
  close:SetText("Done");close:SetScript("OnClick",function()frame:Hide()end)
  local function updateColor()
    if not db then return end
    local r,g,b=HSVToRGB(wheel.hue or 0,wheel.saturation or 0,db.simpleValue or 1)
    ApplyOption("simpleColor",{r=r,g=g,b=b});preview:SetColorTexture(r,g,b,1)
    rgbText:SetFormattedText("R %d\nG %d\nB %d",math.floor(r*255+.5),math.floor(g*255+.5),math.floor(b*255+.5))
    brightnessValue:SetFormattedText("%d%%",math.floor(db.simpleValue*100+.5))
  end
  local function pickAtCursor()
    local left,top=wheel:GetLeft(),wheel:GetTop();local w,h=wheel:GetWidth(),wheel:GetHeight()
    if not left or not top or not GetCursorPosition then return end
    local cx,cy=GetCursorPosition();local scale=wheel:GetEffectiveScale() or 1;cx,cy=cx/scale,cy/scale
    local dx=((cx-left)/w)-.5;local dy=((top-cy)/h)-.5;local radius=math.sqrt(dx*dx+dy*dy)
    if radius>.52 then return end
    local angle
    if math.atan2 then angle=math.atan2(dy,dx)
    elseif dx>0 then angle=math.atan(dy/dx)
    elseif dx<0 and dy>=0 then angle=math.atan(dy/dx)+math.pi
    elseif dx<0 then angle=math.atan(dy/dx)-math.pi
    elseif dy>0 then angle=math.pi/2 else angle=-math.pi/2 end
    wheel.hue=(angle/(2*math.pi))%1;wheel.saturation=math.min(1,radius/.5);updateColor()
  end
  wheel:SetScript("OnMouseDown",function(self)self.aetherDragging=true;pickAtCursor()end)
  wheel:SetScript("OnMouseUp",function(self)self.aetherDragging=false;pickAtCursor()end)
  wheel:SetScript("OnUpdate",function(self)
    if self.aetherDragging and IsMouseButtonDown and IsMouseButtonDown("LeftButton") then pickAtCursor()
    elseif self.aetherDragging then self.aetherDragging=false end
  end)
  slider:SetScript("OnValueChanged",function(self,value)
    if self.aetherLoading or not IsNumber(value) then return end
    db.simpleValue=math.max(.25,math.min(1,value));updateColor()
  end)
  frame:SetScript("OnShow",function()
    local c=db.simpleColor or {r=.05,g=.78,b=1};wheel.hue,wheel.saturation=RGBToHSV(c.r,c.g,c.b)
    slider.aetherLoading=true;slider:SetValue(db.simpleValue or 1);slider.aetherLoading=false;updateColor()
  end)
  frame:Hide();simpleColorPicker=frame;return frame
end
local function CreateOptions()
  if optionsFrame then return optionsFrame end
  local window=CreateFrame("Frame","AetherEncounterOptions",UIParent)
  window:SetSize(620,650)
  window:SetClampedToScreen(true)
  window:SetPoint("CENTER",UIParent,"CENTER",0,0)
  window:SetFrameStrata("DIALOG");window:SetToplevel(true)
  window:SetMovable(true);window:EnableMouse(true)
  window:RegisterForDrag("LeftButton")
  window:SetScript("OnDragStart",function(self) if not IsCombat() then self:StartMoving() end end)
  window:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
  local bg=window:CreateTexture(nil,"BACKGROUND")
  bg:SetAllPoints();bg:SetColorTexture(.03,.04,.075,.98)
  local edge=window:CreateTexture(nil,"BORDER")
  edge:SetPoint("TOPLEFT",window,"TOPLEFT",2,-2)
  edge:SetPoint("BOTTOMRIGHT",window,"BOTTOMRIGHT",-2,2)
  edge:SetColorTexture(.16,.12,.24,.65)
  local title=MakeText(window,22)
  title:SetPoint("TOPLEFT",window,"TOPLEFT",24,-20)
  title:SetText("MA ENCOUNTER")
  title:SetTextColor(.82,.59,1)
  local sub=MakeText(window,12)
  sub:SetPoint("TOPLEFT",title,"BOTTOMLEFT",0,-8)
  sub:SetText("Customize your nameplates and combat indicators")
  sub:SetTextColor(.79,.77,.87)
  local versionText=MakeText(window,11,"RIGHT")
  versionText:SetPoint("TOPRIGHT",window,"TOPRIGHT",-22,-56)
  versionText:SetWidth(160)
  versionText:SetTextColor(.90,.75,1)
  versionText:SetText("Version "..AddonVersion())
  window.versionText=versionText
  local close=CreateFrame("Button",nil,window,"UIPanelButtonTemplate")
  close:SetSize(78,24);close:SetPoint("TOPRIGHT",window,"TOPRIGHT",-19,-19)
  close:SetText("Close");close:SetScript("OnClick",function()window:Hide()end)
  local scroll=CreateFrame("ScrollFrame",nil,window,"UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT",window,"TOPLEFT",8,-124);scroll:SetPoint("BOTTOMRIGHT",window,"BOTTOMRIGHT",-33,30)
  local content=CreateFrame("Frame",nil,scroll);content:SetSize(580,1100);scroll:SetScrollChild(content)
  scroll:EnableMouseWheel(true)
  scroll:SetScript("OnMouseWheel",function(self,delta)self:SetVerticalScroll(math.max(0,math.min(self:GetVerticalScrollRange(),self:GetVerticalScroll()-delta*42)))end)
  for i,entry in ipairs({{"Appearance",0},{"Combat",338},{"Tank assist",648},{"Extra frames",796}})do
    local jump=CreateFrame("Button",nil,window,"UIPanelButtonTemplate");jump:SetSize(137,25);jump:SetPoint("TOPLEFT",22+(i-1)*143,-88);jump:SetText(entry[1])
    local offset=entry[2];jump:SetScript("OnClick",function()scroll:SetVerticalScroll(math.min(scroll:GetVerticalScrollRange(),offset))end)
  end
  local hint=MakeText(window,10);hint:SetPoint("BOTTOM",window,"BOTTOM",0,10);hint:SetText("Scroll for more options • Drag the header to move")
  optionsControls={}
  local function Caption(label,x,y)
    local text=MakeText(content,14)
    text:SetTextColor(1,.77,.41);text:SetText(label)
    text:SetPoint("TOPLEFT",content,"TOPLEFT",x,y)
  end
  Caption("Appearance & layout",25,-8)
  Caption("Combat & indicators",25,-346)
  Caption("Additional frames",25,-804)
  local function Check(label,key,x,y)
    local c=CreateFrame("CheckButton",nil,content,"UICheckButtonTemplate")
    c:SetSize(23,23);c:SetPoint("TOPLEFT",content,"TOPLEFT",x,y)
    local text=MakeText(content,12)
    text:SetPoint("LEFT",c,"RIGHT",7,0)
    text:SetWidth(225);text:SetText(label)
    c:SetScript("OnClick",function(self)
      if not ApplyOption(key,not not self:GetChecked()) then self:SetChecked(db[key]) end
    end)
    optionsControls[#optionsControls+1]={type="check",key=key,widget=c}
  end
  Check("Overhead frames", "showNameplates",24,-38)
  Check("Friendly players", "showFriendlyPlates",301,-38)
  Check("Hide original nameplate art", "cleanNative",24,-72)
  Check("Boss/rare crowns; elite diamonds", "showBadges",24,-378)
  Check("Fixed target HUD", "showHUD",301,-872)
  Check("Nearby enemy list", "showList",24,-906)
  Check("Subtle nameplate interior", "plateInterior",24,-106)
  Check("Cinematic frame artwork", "cinematic",301,-106)
  Check("Floating damage + outcomes", "showFloatingText",24,-514)
  Check("Simplified frame glow", "simpleGlow",24,-140)
  Check("Skinnable mob icon", "showSkinningIndicator",301,-412)
  Check("Custom player frame", "showPlayer",24,-838)
  Check("Custom pet frame", "showPet",301,-838)
  Check("Show XP in player frame", "showXP",24,-872)
  Check("Damage flash", "glow",24,-446)
  Check("Pulse edges during combat", "combatPulse",301,-446)
  Check("Elite and boss idle aura", "ambient",24,-480)
  Check("Low-health warning", "lowHealth",301,-480)
  Check("Class / creature type", "showPlayerClass",301,-378)
  Check("Gray mobs tapped by others", "grayTapDenied",24,-412)
  Check("PvP safety indicator", "showPvpStatus",24,-548)
  Check("Compact nameplates", "compactPlates",301,-72)
  local styleNames={[0]="Fancy",[1]="Simplified 1",[2]="Simplified 2",[3]="Simplified 3"}
  local styleButton=CreateFrame("Button",nil,content,"UIPanelButtonTemplate")
  styleButton:SetSize(250,24);styleButton:SetPoint("TOPLEFT",content,"TOPLEFT",25,-182)
  local function UpdateStyleButton() styleButton:SetText("Nameplate style: "..(styleNames[db.plateStyle] or styleNames[0])) end
  styleButton:SetScript("OnClick",function()
    ApplyOption("plateStyle",(math.floor(tonumber(db.plateStyle) or 0)+1)%4);UpdateStyleButton()
  end)
  window.styleButton=styleButton
  local colorButton=CreateFrame("Button",nil,content,"UIPanelButtonTemplate")
  colorButton:SetSize(250,24);colorButton:SetPoint("TOPLEFT",content,"TOPLEFT",310,-182)
  colorButton:SetText("Simplified frame color")
  colorButton:SetScript("OnClick",function()CreateSimpleColorPicker():Show()end)
  window.colorButton=colorButton
  local function Slider(label,key,min,max,step,x,y,width)
    local t=MakeText(content,12)
    t:SetPoint("TOPLEFT",content,"TOPLEFT",x,y)
    t:SetWidth(width);t:SetText(label)
    local value=MakeText(content,12,"RIGHT")
    value:SetPoint("TOPRIGHT",content,"TOPLEFT",x+width,y)
    value:SetWidth(66)
    value:SetTextColor(.9,.72,1)
    local s=CreateFrame("Slider",nil,content,"OptionsSliderTemplate")
    s:SetPoint("TOPLEFT",content,"TOPLEFT",x,y-22)
    s:SetSize(width,14);s:SetMinMaxValues(min,max)
    if s.SetValueStep then s:SetValueStep(step) end
    if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
    s:SetScript("OnValueChanged",function(self,raw)
      if not db or not IsNumber(raw) then return end
      local snapped=math.floor(raw/step+.5)*step
      snapped=math.max(min,math.min(max,snapped))
      value:SetFormattedText("%.2f",snapped)
      if self.aetherLoading or math.abs((db[key] or 0)-snapped)<.001 then return end
      if IsCombat() and key=="plateScale" then
        Say("Resize nameplates outside combat.")
        self.aetherLoading=true;self:SetValue(db[key]);self.aetherLoading=false
        return
      end
      ApplyOption(key,snapped)
    end)
    optionsControls[#optionsControls+1]={type="slider",key=key,widget=s,value=value}
  end
  Slider("Overhead nameplate size","plateScale",.4,1.2,.02,25,-228,235)
  Slider("Glow intensity","intensity",0,1,.05,301,-228,230)
  Slider("HUD frame size","scale",.6,1.5,.05,25,-948,235)
  Slider("Other plates opacity","inactivePlateAlpha",.35,1,.05,301,-288,230)
  Check("Stack overlapping plates", "stackPlates",301,-140)
  local preview=CreateFrame("Button",nil,content,"UIPanelButtonTemplate")
  preview:SetSize(250,24);preview:SetPoint("TOPLEFT",25,-288);preview:SetText("Preview all nameplate elements")
  preview:SetScript("OnClick",function()NS.OpenNameplatePreview()end)
  Caption("Tank assist",25,-656)
  local tankStatus=MakeText(content,11)
  tankStatus:SetPoint("TOPLEFT",25,-690);tankStatus:SetWidth(535)
  local function UpdateTankStatus()
    if db.assistTankGUID then
      tankStatus:SetText("Selected: "..(db.assistTankName or "Group member")..(MainTankUnit() and "" or " (not in your current group)"))
    else
      local token=MainTankUnit();local name=token and SafePublicCall(UnitName,token)
      tankStatus:SetText("Automatic: "..(type(name)=="string" and name or "assigned main tank / sole Tank-role player"))
    end
  end
  local chooseTank=CreateFrame("Button",nil,content,"UIPanelButtonTemplate")
  chooseTank:SetSize(260,25);chooseTank:SetPoint("TOPLEFT",25,-726);chooseTank:SetText("Use current target as tank")
  chooseTank:SetScript("OnClick",function()
    if SafePublicCall(UnitIsPlayer,"target")~=true then Say("Target a player in your party or raid first.");return end
    local member
    for _,token in ipairs(TankRoster())do
      if SafePublicCall(UnitIsUnit,token,"target")==true then member=token;break end
    end
    local guid=member and SafePublicCall(UnitGUID,member)
    if type(guid)~="string" then Say("Select a player in your current party or raid. If unavailable in combat, try again afterward.");return end
    db.assistTankGUID=guid;db.assistTankName=SafePublicCall(UnitName,member) or "Group member"
    tankCacheTime=0;UpdateTankStatus();RefreshPlates()
    Say("MT Assist follows "..db.assistTankName..". This changes only your nameplate indicator.")
  end)
  local clearTank=CreateFrame("Button",nil,content,"UIPanelButtonTemplate")
  clearTank:SetSize(250,25);clearTank:SetPoint("TOPLEFT",310,-726);clearTank:SetText("Clear / use automatic tank")
  clearTank:SetScript("OnClick",function()
    db.assistTankGUID=nil;db.assistTankName=nil;tankCacheTime=0;UpdateTankStatus();RefreshPlates()
    Say("MT Assist uses automatic tank detection.")
  end)
  local info=MakeText(content,11)
  Check("Side damage (all sources)", "sidewaysDamage",301,-514)
  Slider("Damage number size","damageTextScale",.75,2,.05,301,-586,230)
  info:SetPoint("TOPLEFT",content,"TOPLEFT",25,-1010)
  info:SetSize(530,65)
  info:SetWordWrap(true)
  info:SetJustifyV("MIDDLE")
  info:SetText("Red = hostile at any level; green = neutral. Gray = tapped by another player.\nSkinning icon: green = your skill meets the level requirement; red = too low; gold = skill or level data unavailable.")
  info:SetTextColor(.74,.77,.83)
  window:SetScript("OnShow",function()
    -- Refresh on every open in case a development build was replaced.
    window.versionText:SetText("Version "..AddonVersion())
    window:SetScale(math.min(1,(UIParent:GetHeight()-30)/650))
    tankCacheTime=0;UpdateTankStatus()
    UpdateStyleButton()
    for _,v in ipairs(optionsControls) do
      if v.type=="check" then v.widget:SetChecked(db[v.key])
      else
        v.widget.aetherLoading=true
        v.widget:SetValue(db[v.key])
        v.widget.aetherLoading=false
        v.value:SetFormattedText("%.2f",db[v.key])
      end
    end
  end)
  window:Hide()
  optionsFrame=window
  return window
end
local function Toggle(key)
  ApplyOption(key,not db[key])
  Say(key.." "..(db[key] and "ON" or "OFF"))
end
local function Commands(input)
  if not db then Say("Still loading, try again.");return end
  local cmd,arg=input:lower():match("^(%S*)%s*(.-)%s*$")
  if cmd=="" or cmd=="options" or cmd=="config" then
    local window=CreateOptions()
    if window:IsShown() then window:Hide() else window:Show() end
  elseif cmd=="text" or cmd=="combattext" or cmd=="numbers" then
    local value=arg=="on" and true or (arg=="off" and false or not db.showFloatingText)
    ApplyOption("showFloatingText",value)
    Say("Floating damage and outcome text "..(db.showFloatingText and "ON" or "OFF"))
  elseif cmd=="classlabels" or cmd=="tapgray" then
    local key=cmd=="classlabels" and "showPlayerClass" or "grayTapDenied"
    local value=arg=="on" and true or (arg=="off" and false or not db[key])
    ApplyOption(key,value)
    Say((cmd=="classlabels" and "Class / creature type" or "Gray tapped mobs")..(db[key] and " ON" or " OFF"))
  elseif cmd=="version" then
    Say("Running version "..AddonVersion().." (from addon metadata).")
  elseif cmd=="damagetest" then
    for unit,p in pairs(plateByToken) do
      if IsCurrentTargetPlate(p,unit) then NS.TestSideDamage(unit,SideDamageHost(unit));return end
    end
    Say("Target an enemy with a visible MA nameplate first.")
  elseif cmd=="damagecheck" then
    local active,received,rendered=NS.SideDamageStatus()
    Say("Side damage "..AddonVersion()..": "..(active and "ON" or "OFF").."; nameplate events "..received.."; numbers "..rendered.." (all sources).")
  elseif cmd=="tankauto" then
    db.assistTankGUID=nil;db.assistTankName=nil;tankCacheTime=0
    RefreshPlates()
    Say("MT Assist: automatic tank detection enabled. The single assigned tank in your current party or raid will be followed.")
  elseif cmd=="assistcheck" then
    AssistCheck()
  elseif cmd=="groupcheck" then
    Say("Target group member: "..tostring(IsGroupPlayer("target")).."; player: "..tostring(SafePublicCall(UnitIsPlayer,"target")))
    for unit,p in pairs(plateByToken) do
      if IsCurrentTargetPlate(p,unit) then
        Say("Selected plate group member: "..tostring(IsGroupPlayer(unit)).."; player: "..tostring(SafePublicCall(UnitIsPlayer,unit)))
      end
    end
  elseif cmd=="curse" then
    NS.SetCurseWarning(AetherEncounterDB.curseWarning==false)
    Say("Large curse warning "..(AetherEncounterDB.curseWarning and "ON" or "OFF"))
  elseif cmd=="questcheck" then
    Say(NS.QuestDropDiagnostic("target"))
    for unit,p in pairs(plateByToken) do
      if IsCurrentTargetPlate(p,unit) then Say("Aura setup: "..tostring(p.maDebuffError or "OK").."; layout: "..tostring(p.maAuraLayoutError or p.nativeDetailsError or "OK").."; marker: "..tostring(p.maMarkerError or "OK").."; aggro layout: "..tostring(p.threatLayoutError or "OK").."; threat: "..tostring(SafePublicCall(UnitThreatSituation,"player",unit))) end
    end
  elseif cmd=="pvpcheck" then
    Say(NS.PvPCountdownDiagnostic())
    local getter=(C_PvP and C_PvP.GetZonePVPInfo) or GetZonePVPInfo
    local ok,zoneType,subzone,faction=false,nil,nil,nil
    if type(getter)=="function" then ok,zoneType,subzone,faction=pcall(getter) end
    local flagOk,flag=pcall(UnitIsPVP,"player")
    local ffaOk,ffa=pcall(UnitIsPVPFreeForAll,"player")
    local zoneText
    if type(GetRealZoneText)=="function" then local zoneOk,value=pcall(GetRealZoneText);if zoneOk then zoneText=value end end
    local zoneTypeText=ok and tostring(Public(zoneType)) or "unavailable"
    local subzoneText=ok and tostring(Public(subzone)) or "unavailable"
    local factionText=ok and tostring(Public(faction)) or "unavailable"
    local flagText=flagOk and tostring(Public(flag)) or "unavailable"
    local ffaText=ffaOk and tostring(Public(ffa)) or "unavailable"
    Say("PvP check: zone "..tostring(zoneText or "?").."; type "..zoneTypeText.."; subzone PvP "..subzoneText.."; controller "..factionText)
    Say("Player flag "..flagText.."; free-for-all "..ffaText.."; PvP ruleset "..tostring(PvPRulesetState()).."; zone API "..(type(getter)=="function" and "available" or "missing"))
  elseif cmd=="unlock" or cmd=="test" then
    if IsCombat() then Say("Leave combat before moving frames.");return end
    showTest=true;db.locked=false;PlaceAll();RefreshAll()
    Say("Test frames visible. Drag them, then /ae lock.")
  elseif cmd=="lock" then
    if IsCombat() then Say("Leave combat before locking frames.");return end
    db.locked=true;showTest=false;PlaceAll();RefreshAll()
    Say("Frames locked and positions saved.")
  elseif cmd=="demo" then
    showTest=not showTest;RefreshAll();Say("Demo "..(showTest and "ON" or "OFF"))
  elseif cmd=="style" then
    if not TIERS[arg] or arg=="player" or arg=="pet" then
      Say("Usage: /ae style normal | rare | elite | boss | epic")
    else
      previewTier=arg;showTest=true;RefreshAll();Say("Previewing "..arg.." target. /ae lock exits test mode.")
    end
  elseif cmd=="scale" or cmd=="platescale" or cmd=="intensity" then
    local x=tonumber(arg)
    local lo,hi=cmd=="intensity" and 0 or (cmd=="platescale" and .4 or .6),
      cmd=="intensity" and 1 or (cmd=="platescale" and 1.2 or 1.5)
    if not x or x<lo or x>hi then Say("Usage: /ae "..cmd.." <number from "..lo.." to "..hi..">");return end
    if IsCombat() then Say("Change settings after combat.");return end
    if cmd=="scale" then db.scale=x;PlaceAll()
    elseif cmd=="platescale" then db.plateScale=x;RefreshPlates()
    else db.intensity=x end
    RefreshAll();Say(cmd.." "..x)
  elseif cmd=="player" then Toggle("showPlayer")
  elseif cmd=="pet" then Toggle("showPet")
  elseif cmd=="skin" or cmd=="skinning" then Toggle("showSkinningIndicator")
  elseif cmd=="xp" then Toggle("showXP")
  elseif cmd=="implied" or cmd=="tot" then Toggle("showImplied")
  elseif cmd=="list" then Toggle("showList")
  elseif cmd=="plates" or cmd=="nameplates" or cmd=="heads" or cmd=="overhead" then
    if IsCombat() then Say("Change nameplates after combat.");return end
    -- Test previews are *fixed HUD panels*. Do not leave them above the character
    -- when the user expects in-world, per-creature overhead frames.
    showTest=false;db.locked=true;PlaceAll()
    if cmd=="heads" or cmd=="overhead" then
      db.showNameplates=true;db.showHUD=false
    else
      db.showNameplates=not db.showNameplates
    end
    RefreshNameplateTokens();RefreshAll()
    Say("Per-creature overhead overlays "..(db.showNameplates and "ON" or "OFF").."; fixed preview closed.")
    if db.showNameplates then Say("Press V for enemy nameplates. /ae friendly adds other players; /ae hud toggles fixed target panel.") end
  elseif cmd=="hud" then
    if IsCombat() then Say("Change HUD after combat.");return end
    if arg=="on" then db.showHUD=true
    elseif arg=="off" then db.showHUD=false
    else db.showHUD=not db.showHUD end
    showTest=false;db.locked=true;PlaceAll();RefreshAll()
    Say("Fixed-screen target HUD "..(db.showHUD and "ON" or "OFF"))
  elseif cmd=="friendly" then
    if IsCombat() then Say("Change nameplate settings after combat.");return end
    if arg=="on" then db.showFriendlyPlates=true
    elseif arg=="off" then db.showFriendlyPlates=false
    else db.showFriendlyPlates=not db.showFriendlyPlates end
    RefreshNameplateTokens()
    Say("Other-player overhead art "..(db.showFriendlyPlates and "ON" or "OFF").." (where Blizzard permits friendly nameplates).")
  elseif cmd=="platecheck" then
    local total,attached=0,0
    for _ in pairs(units) do total=total+1 end
    local ornate,simple=0,0
    local tracked,hidden,visibleNative,unknown,failed=0,0,0,0,0
    for _,p in pairs(plateByToken) do
      if p then
        local ornateShown=p:IsShown()
        local simpleShown=p.simpleFrame and p.simpleFrame:IsShown()
        if ornateShown or simpleShown then attached=attached+1 end
        if ornateShown then ornate=ornate+1 end
        if simpleShown then simple=simple+1 end
        for part in pairs(p.nativeOriginalParts or {}) do
          tracked=tracked+1
          local alpha=NativeAlpha(part)
          if alpha==nil then unknown=unknown+1
          elseif alpha<=0.001 then hidden=hidden+1
          else visibleNative=visibleNative+1 end
        end
        if p.nativeSuppressError then failed=failed+1 end
      end
    end
    Say("Visible nameplate tokens: "..total.."; attached overlays: "..attached.." (Fancy "..ornate..", Simplified "..simple..")")
    Say("Tracked native visual parts: "..tracked.."; hidden "..hidden.."; visible "..visibleNative.."; unreadable "..unknown.."; suppression errors "..failed)
    Say("Overhead: "..tostring(db.showNameplates).."; clean native: "..tostring(db.cleanNative).."; style: "..tostring(db.plateStyle).."; demo: "..tostring(showTest))
    Say("If demo=true, use /ae lock. Use /ae heads for overhead-only frames, /ae friendly on for nearby players.")
  elseif cmd=="glow" then Toggle("glow")
  elseif cmd=="ambient" then Toggle("ambient")
  elseif cmd=="pulse" then Toggle("combatPulse")
  elseif cmd=="clean" then
    if IsCombat() then Say("Change nameplate cleanup after combat.");return end
    Toggle("cleanNative");RefreshPlates()
  elseif cmd=="low" then Toggle("lowHealth")
  elseif cmd=="badges" then Toggle("showBadges")
  elseif cmd=="reset" then
    if IsCombat() then Say("Reset only after combat.");return end
    for _,k in ipairs({"targetPos","impliedPos","listPos","playerPos","petPos","pvpPos"}) do db[k]=CopyPosition(DEFAULTS[k]) end
    db.scale=1;db.plateScale=.58
    PlaceAll();RefreshPlates();RefreshAll()
    Say("Positions and scales reset; other settings preserved.")
  else
    Say("/ae test, /ae style epic, /ae lock, /ae player, /ae pet, /ae xp, /ae implied, /ae list")
    Say("/ae heads (overhead only), /ae plates, /ae friendly on, /ae hud on/off, /ae platecheck")
    Say("/ae options opens settings; /ae version checks your build; /ae pvpcheck reports PvP API data")
    Say("/ae classlabels on/off; /ae tapgray on/off; /ae text on/off")
    Say("/ae scale 1.0, /ae platescale 0.58, /ae intensity 0.7, /ae demo, /ae reset")
  end
end
SLASH_AETHERENCOUNTER1="/ae"
SLASH_AETHERENCOUNTER2="/aether"
SlashCmdList.AETHERENCOUNTER=Commands

eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:SetScript("OnEvent",function(self,event,...)
  if event=="ADDON_LOADED" then
    if ...==ADDON then LoadDB() end
    return
  end
  if event=="PLAYER_LOGIN" then
    if not db then LoadDB() end
    SetupLowCurve();CreateAll();RefreshNameplateTokens();RefreshAll();ApplyFloatingText(db.showFloatingText);ApplyPlateStacking()
    for _,e in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_TARGET_CHANGED","PLAYER_FOCUS_CHANGED",
      "NAME_PLATE_UNIT_ADDED","NAME_PLATE_UNIT_REMOVED","UNIT_HEALTH","UNIT_MAXHEALTH","UNIT_AURA",
      "UNIT_POWER_UPDATE","UNIT_MAXPOWER","UNIT_PET","UNIT_NAME_UPDATE","UNIT_LEVEL",
      "UNIT_FLAGS","UNIT_FACTION","GROUP_ROSTER_UPDATE",
      "PLAYER_XP_UPDATE","UNIT_TARGET","UNIT_SPELLCAST_START","UNIT_SPELLCAST_STOP",
      "UNIT_SPELLCAST_CHANNEL_START","UNIT_SPELLCAST_CHANNEL_STOP","UNIT_SPELLCAST_INTERRUPTED",
      "PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","PLAYER_FLAGS_CHANGED",
      "ZONE_CHANGED","ZONE_CHANGED_INDOORS","ZONE_CHANGED_NEW_AREA","SKILL_LINES_CHANGED"}) do
      self:RegisterEvent(e)
    end
    Say("v"..AddonVersion().." loaded. /ae test is a FIXED screen preview; /ae heads follows real enemies.")
    return
  end
  if event=="GROUP_ROSTER_UPDATE" or event=="UNIT_TARGET" then tankCacheTime=0 end
  if not db or not frames.target then return end
  if event=="NAME_PLATE_UNIT_ADDED" then
    local unit=...
    if type(unit)=="string" then units[unit]=true;AddPlate(unit) end
    RefreshList()
  elseif event=="NAME_PLATE_UNIT_REMOVED" then
    local unit=...
    RemovePlate(unit);units[unit]=nil;RefreshList()
  elseif event=="PLAYER_ENTERING_WORLD" then
    ApplyPlateStacking()
    RefreshNameplateTokens();RefreshAll()
  elseif event=="GROUP_ROSTER_UPDATE" then
    RefreshPlates()
  elseif event=="SKILL_LINES_CHANGED" then
    skinningSkillCache=nil;skinningSkillCacheReady=false
    for token,p in pairs(plateByToken) do if p and p:IsShown() then PlateStyle(p,token) end end
  elseif event=="PLAYER_TARGET_CHANGED" then
    -- Reflect target swaps immediately instead of leaving markers on the old
    -- target until the next 300-ms nameplate refresh.
    for token,p in pairs(plateByToken) do
      if p and (p:IsShown() or (p.simpleFrame and p.simpleFrame:IsShown())) then PlateStyle(p,token) end
    end
    RefreshAll()
  elseif event=="PLAYER_REGEN_ENABLED" then
    NS.FlushNativeDetails()
    ApplyPlateStacking()
    for p in pairs(nativeHistory) do
      if not p:IsShown() and not (p.simpleFrame and p.simpleFrame:IsShown()) then RestoreNative(p) end
    end
    RefreshPlates()
  elseif event=="PLAYER_REGEN_DISABLED" then
    for token,p in pairs(plateByToken) do if p and p:IsShown() then UpdatePlateBadge(p,token) end end
  elseif event=="UNIT_AURA" then
    local unit=...
    if type(unit)=="string" and plateByToken[unit] then UpdatePlateAuras(plateByToken[unit],unit) end
  elseif event=="UNIT_SPELLCAST_START" or event=="UNIT_SPELLCAST_STOP" or
    event=="UNIT_SPELLCAST_CHANNEL_START" or event=="UNIT_SPELLCAST_CHANNEL_STOP" or
    event=="UNIT_SPELLCAST_INTERRUPTED" then
    local unit=...
    if type(unit)=="string" then UpdateNameplate(unit) end
  elseif event=="UNIT_FLAGS" or event=="UNIT_FACTION" then
    local unit=...
    if type(unit)=="string" then UpdateNameplate(unit) end
    RefreshAll()
  elseif event=="UNIT_HEALTH" or event=="UNIT_MAXHEALTH" then
    local unit=...
    if event=="UNIT_HEALTH" and not showTest then
      -- Indicates a health update; the WoW secrets system does not permit damage-vs-heal comparisons.
      if unit=="target" then Flash(frames.target)
      elseif unit=="targettarget" then Flash(frames.implied)
      elseif unit=="player" then Flash(frames.player)
      elseif unit=="pet" then Flash(frames.pet) end
    end
    UpdateNameplate(unit)
    if event=="UNIT_HEALTH" and plateByToken[unit] then Flash(plateByToken[unit]) end
    if unit=="target" or unit=="targettarget" or unit=="player" or unit=="pet" then
      RefreshAll()
    elseif units[unit] then
      RefreshList()
    end
  else
    RefreshAll()
  end
end)
eventFrame:SetScript("OnUpdate",function(self,dt)
  if not frames.target or not db then return end
  refreshTimer=refreshTimer+dt
  if refreshTimer<.30 then return end
  refreshTimer=0
  if not showTest then RefreshAll() end
  if db.showNameplates then
    if C_NamePlate and C_NamePlate.GetNamePlates then
      for _,plate in ipairs(C_NamePlate.GetNamePlates() or {}) do
        local token=Public(plate.namePlateUnitToken) or Public(plate.unitToken)
        if not token and plate.GetUnit then token=Public(plate:GetUnit()) end
        if type(token)=="string" and token:match("^nameplate%d+$") then units[token]=true end
      end
    end
    -- The unit can become available *after* NAME_PLATE_UNIT_ADDED. Retry those
    -- additions continuously rather than dropping hostile plates forever.
    for token in pairs(units) do
      if not plateByToken[token] then AddPlate(token) end
    end
    for token,p in pairs(plateByToken) do
      if UnitExists(token) then
        PlateStyle(p,token)
        if db.cleanNative then SuppressNative(p,p.nativeUF) end
        if not db.cleanNative and p.nativeSuppressed then RestoreNative(p) end
      else
        RemovePlate(token)
      end
    end
  end
end)


