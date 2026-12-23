local _,MAUF=...
local state={};local lastSound=-100;local panel
local function config()
 MAUnitFramesDB=MAUnitFramesDB or {};local db=MAUnitFramesDB
 db.audioAlerts=db.audioAlerts or {health=true,mana=true,pets=true,combatOnly=true}
 if db.audioAlerts.enabled==nil then db.audioAlerts.enabled=true end
 db.audioAlerts.voice=db.audioAlerts.voice or "effects"
 return db.audioAlerts
end
local function read(fn,...)
 if type(fn)~="function"then return nil end
 local ok,v=pcall(fn,...);if not ok or (issecretvalue and issecretvalue(v))then return nil end;return v
end
local warnedSpeech=false
local playbackResult="No playback requested"
local function speakName(kind,unit,gender)
 local api=C_VoiceChat
 if not api or type(api.SpeakText)~="function" or type(api.GetTtsVoices)~="function" then return false end
 local voices=read(api.GetTtsVoices);if type(voices)~="table" then return false end
 local voice
 for _,v in ipairs(voices)do
  local name=type(v.name)=="string" and v.name:lower() or ""
  if (gender=="female" and (name:find("zira") or name:find("hazel"))) or
     (gender=="male" and (name:find("david") or name:find("mark") or name:find("george")))then voice=v.voiceID;break end
 end
 if voice==nil then return false end
 local who=read(UnitName,unit or "player")
 if type(who)~="string" then return false end
 who=who:gsub("[<>&]","")
 if unit and unit:find("pet")then who=who..", pet"end
 local phrase="Low "..kind.." on "..who
 -- A legacy client can accept the new argument list but interpret false as
 -- zero volume. Choose by its destination enum before making any request.
 local destinations=Enum and Enum.VoiceTtsDestination
 local ok,err
 if destinations and destinations.LocalPlayback~=nil then
  ok,err=pcall(api.SpeakText,voice,phrase,destinations.LocalPlayback,0,100)
  playbackResult="Named speech: legacy format, volume 100, voice "..tostring(voice)
 else
  ok,err=pcall(api.SpeakText,voice,phrase,0,100,false)
  playbackResult="Named speech: current format, volume 100, voice "..tostring(voice)
 end
 if not ok then playbackResult="Speech failed: "..tostring(err)end
 return ok
end
local function sound(kind,unit)
 local c=config()
 if c.voice=="male" or c.voice=="female" then
  if speakName(kind,unit,c.voice)then return end
  if not warnedSpeech then warnedSpeech=true;print("MAUF: named speech is unavailable; using recorded alerts. Test your voice in /mauf audio.")end
  local who=unit and unit:find("pet") and "pet" or "party"
  local accepted=PlaySoundFile("Interface\\AddOns\\MAUnitFrames\\Media\\Voice\\"..c.voice.."-"..who.."-"..kind..".wav","Master")
  playbackResult="Recorded voice on Master: "..tostring(accepted)
  return
 end
 local id=SOUNDKIT and (kind=="health" and SOUNDKIT.RAID_WARNING or SOUNDKIT.TELL_MESSAGE)
 if id and PlaySound then local accepted=PlaySound(id,"Master");playbackResult="Sound effect on Master: "..tostring(accepted)else playbackResult="Sound effect unavailable"end
end
function MAUF.TestAudio(kind)
 sound(kind)
 print("MAUF audio test: "..playbackResult)
 print("MAUF audio: sound enabled="..tostring(read(GetCVar,"Sound_EnableAllSound")).."; master volume="..tostring(read(GetCVar,"Sound_MasterVolume")))
end
local function check(unit,kind,now)
 if kind=="health" and unit:match("^party%d$") and MAUF.NativePartyAudioEnabled() then return end
 if config().combatOnly and not InCombatLockdown() and read(UnitAffectingCombat,unit)~=true then return end
 if read(UnitExists,unit)~=true or read(UnitIsDeadOrGhost,unit)==true or read(UnitIsConnected,unit)==false then return end
 if kind=="mana" and read(UnitPowerType,unit)~=0 then return end
 local current=read(kind=="health" and UnitHealth or UnitPower,unit)
 local maximum=read(kind=="health" and UnitHealthMax or UnitPowerMax,unit)
 if type(current)~="number" or type(maximum)~="number" or maximum<=0 then return end
 local guid=read(UnitGUID,unit);if type(guid)~="string" then return end
 local key=guid..kind;local s=state[key] or {last=-100};state[key]=s
 local ratio=current/maximum
 if ratio>=.4 then s.low=false end
 if ratio<.3 and not s.low and now-s.last>=20 and now-lastSound>=3 then
  s.low=true;s.last=now;lastSound=now;sound(kind,unit)
  local name=read(UnitName,unit) or unit
  print("|cffffd58aMAUF:|r Low "..kind.." — "..name.." ("..math.floor(ratio*100).."%).")
  return true
 end
end
local lastDiagnostic={}
local function captureAudioHistory()
 local c=config();if not c.enabled or not MAUnitFramesDB.enabled then return end
 MAUnitFramesDB.audioHistory=MAUnitFramesDB.audioHistory or {}
 local history=MAUnitFramesDB.audioHistory
 local function band(unit,fn,maxfn)
  local value,maximum=read(fn,unit),read(maxfn,unit)
  if type(value)~="number" or type(maximum)~="number"then return "restricted/unavailable"end
  if maximum<=0 then return "no resource"end
  return value/maximum<.3 and "LOW (<30%)" or value/maximum<.4 and "30-39%" or "40%+"
 end
 for _,u in ipairs({"party1","party2","party3","party4","pet","partypet1","partypet2","partypet3","partypet4"})do
  if read(UnitExists,u)==true then
   local name=read(UnitName,u)or u
   local summary="health="..band(u,UnitHealth,UnitHealthMax).."; power="..band(u,UnitPower,UnitPowerMax).."; resource="..tostring(read(UnitPowerType,u)).."; dead="..tostring(read(UnitIsDeadOrGhost,u)).."; combat="..tostring(InCombatLockdown() or read(UnitAffectingCombat,u))
   local key=name..": "..summary
   if lastDiagnostic[u]~=key then
    lastDiagnostic[u]=key
    history[#history+1]=(date and date("%H:%M:%S") or tostring(GetTime())).." "..key
    while #history>80 do table.remove(history,1)end
   end
  else lastDiagnostic[u]=nil end
 end
end
function MAUF.AudioHistory()
 local history=MAUnitFramesDB and MAUnitFramesDB.audioHistory or {}
 print("MAUF: recent automatic audio diagnostics (saved through reload):")
 for i=math.max(1,#history-11),#history do print(history[i])end
 if #history==0 then print("No party/pet diagnostic transitions captured yet.")end
end
function MAUF.ScanAudioAlerts()
 captureAudioHistory()
 local c=config();if not c.enabled or not MAUnitFramesDB.enabled then return end
 local units={"party1","party2","party3","party4"}
 if c.pets then for _,u in ipairs({"pet","partypet1","partypet2","partypet3","partypet4"})do units[#units+1]=u end end
 local now=GetTime()
 for _,kind in ipairs({"health","mana"})do if c[kind]then for _,unit in ipairs(units)do if check(unit,kind,now)then return end end end end
end
function MAUF.AudioDiagnostic()
 local c=config()
 print("MAUF audio: enabled="..tostring(c.enabled).."; live frames="..tostring(MAUnitFramesDB.enabled).."; combat only="..tostring(c.combatOnly).."; threshold below 30%")
 local function describe(fn,unit)
  if type(fn)~="function"then return "unavailable"end
  local ok,v=pcall(fn,unit)
  if not ok then return "API error"end
  if issecretvalue and issecretvalue(v)then return "restricted"end
  return tostring(v)
 end
 for _,unit in ipairs({"party1","party2","party3","party4","pet","partypet1","partypet2","partypet3","partypet4"})do
  if read(UnitExists,unit)==true then
   local guid=read(UnitGUID,unit);local latch=type(guid)=="string" and state[guid.."health"]
   print("MAUF "..(read(UnitName,unit)or unit)..": health="..describe(UnitHealth,unit).."/"..describe(UnitHealthMax,unit).."; resource="..describe(UnitPowerType,unit).."; power="..describe(UnitPower,unit).."/"..describe(UnitPowerMax,unit).."; combat="..describe(UnitAffectingCombat,unit).."; health already warned="..tostring(latch and latch.low or false))
  end
 end
end
function MAUF.ShowAudioSettings()
 if not panel then
  panel=CreateFrame("Frame",nil,UIParent,"BackdropTemplate");panel:SetSize(370,430);panel:SetPoint("CENTER");panel:SetFrameStrata("FULLSCREEN_DIALOG")
  panel:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=16});panel:SetBackdropColor(.1,.06,.15,.98)
  local title=panel:CreateFontString(nil,"OVERLAY","GameFontNormalLarge");title:SetPoint("TOP",0,-20);title:SetText("Party & pet audio alerts")
  local labels={{"enabled","Enable audio alerts"},{"health","Low health sound"},{"mana","Low mana sound"},{"pets","Include pets"},{"combatOnly","Combat only"}}
  panel.options={}
  for i,entry in ipairs(labels)do
   local b=CreateFrame("CheckButton",nil,panel,"UICheckButtonTemplate");b:SetPoint("TOPLEFT",24,-48-(i-1)*32);local label=b.text or b.Text;if not label then label=b:CreateFontString(nil,"OVERLAY","GameFontNormal");label:SetPoint("LEFT",b,"RIGHT",3,0)end;label:SetText(entry[2]);b:SetScript("OnClick",function(self)config()[entry[1]]=self:GetChecked()end);panel.options[entry[1]]=b
  end
  local hint=panel:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall");hint:SetPoint("TOP",0,-220);hint:SetWidth(330);hint:SetText("Below 30%; rearms after recovery to 40%.\n20-second cooldown per member/type; 3 seconds between sounds.\nMana only when mana is the active resource.\nVoices announce names when client speech is available.")
  local voice=CreateFrame("Button",nil,panel,"UIPanelButtonTemplate");voice:SetSize(300,26);voice:SetPoint("BOTTOM",0,55);panel.voice=voice
  voice:SetScript("OnClick",function()
   local c=config();c.voice=c.voice=="effects" and "male" or c.voice=="male" and "female" or "effects"
   voice:SetText("Audio: "..c.voice);sound("health")
  end)
  local native=CreateFrame("Button",nil,panel,"UIPanelButtonTemplate");native:SetSize(320,26);native:SetPoint("BOTTOM",0,94);native:SetText("Native party health: enable / restore");native:SetScript("OnClick",MAUF.ToggleNativePartyAudio)
  for i,kind in ipairs({"health","mana"})do local b=CreateFrame("Button",nil,panel,"UIPanelButtonTemplate");b:SetSize(145,25);b:SetPoint("BOTTOMLEFT",24+(i-1)*160,18);b:SetText("Test "..kind);b:SetScript("OnClick",function()MAUF.TestAudio(kind)end)end
  local close=CreateFrame("Button",nil,panel,"UIPanelCloseButton");close:SetPoint("TOPRIGHT")
 end
 for key,b in pairs(panel.options)do b:SetChecked(config()[key])end;panel.voice:SetText("Audio: "..config().voice);panel:Show()
end
local events=CreateFrame("Frame");local elapsed=0
 events:SetScript("OnUpdate",function(_,dt)elapsed=elapsed+dt;if elapsed>=.5 then elapsed=0;MAUF.ScanAudioAlerts()end end)
events:RegisterEvent("PLAYER_ENTERING_WORLD");events:RegisterEvent("GROUP_ROSTER_UPDATE")
events:RegisterEvent("UNIT_HEALTH");events:RegisterEvent("PLAYER_REGEN_DISABLED");events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent",function(_,event)
 if event=="PLAYER_ENTERING_WORLD" or event=="GROUP_ROSTER_UPDATE" then state={} end
 captureAudioHistory()
end)



