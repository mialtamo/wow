local _,MAUF=...
local keys={"CAAEnabled","CAAPartyHealthPercent","CAAPartyHealthVolume"}
local function get(key)
 local fn=C_CVar and C_CVar.GetCVar or GetCVar
 if not fn then return nil end
 local ok,v=pcall(fn,key);if ok then return v end
end
local function set(key,value)
 local fn=C_CVar and C_CVar.SetCVar or SetCVar
 if not fn then return false end
 local ok=pcall(fn,key,value)
 return ok and tostring(get(key))==tostring(value)
end
function MAUF.NativePartyAudioEnabled()
 return get("CAAEnabled")=="1" and (tonumber(get("CAAPartyHealthPercent")) or 0)>0
end
function MAUF.ToggleNativePartyAudio()
 if InCombatLockdown()then print("MAUF: configure native audio outside combat.");return end
 MAUnitFramesDB=MAUnitFramesDB or {}
 local backup=MAUnitFramesDB.nativePartyAudioBackup
 if backup then
  local all=true
  for _,key in ipairs(keys)do if backup[key] and not set(key,backup[key])then all=false end end
  if all then MAUnitFramesDB.nativePartyAudioBackup=nil;print("MAUF: previous native audio settings restored.")else print("MAUF: native settings could not all be restored; check Blizzard Audio settings.")end
  return
 end
 if not C_CombatAudioAlert then print("MAUF: native combat audio API unavailable.");return end
 local util=CombatAudioAlertUtil
 if not util or type(util.EnumeratePartyHealthPercentInfo)~="function"then
  print("MAUF: native party-health settings helper unavailable. Open Blizzard's Combat Audio Alerts settings to configure party health.");return
 end
 local threshold
 local ok=pcall(function()for index,info in util.EnumeratePartyHealthPercentInfo()do if info.percentVal==30 then threshold=index-1;break end end end)
 if not ok or threshold==nil then print("MAUF: client does not expose a verified 30% party-health option.");return end
 backup={}
 for _,key in ipairs(keys)do backup[key]=get(key);if backup[key]==nil then print("MAUF: native setting unavailable: "..key);return end end
 local values={CAAEnabled="1",CAAPartyHealthPercent=tostring(threshold),CAAPartyHealthVolume="100"}
 for _,key in ipairs(keys)do
  if not set(key,values[key])then
   for _,restore in ipairs(keys)do set(restore,backup[restore])end
   print("MAUF: client rejected "..key.."; previous settings restored. Use Blizzard Combat Audio Alerts settings.");return
  end
 end
 MAUnitFramesDB.nativePartyAudioBackup=backup
 print("MAUF: native party-health settings verified: below 30%, volume 100. Uses Blizzard's native voice and announcement format.")
 print("MAUF: native positions: 1 = you; 2–5 = MAUF party1–party4. Party mana, pets and custom name phrases are not supported by this path.")
end
