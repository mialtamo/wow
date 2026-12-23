local _,NS=...
local function read(fn,...)
 if type(fn)~="function" then return nil end
 local ok,value=pcall(fn,...)
 if not ok or (issecretvalue and issecretvalue(value)) then return nil end
 return value
end
function NS.PlayerPvPBadgeState(unit)
 if read(UnitIsPlayer,unit)~=true then return nil end
 local ffa=read(UnitIsPVPFreeForAll,unit)
 local flagged=read(UnitIsPVP,unit)
 if ffa~=true and flagged~=true then return nil end
 if ffa==true then return "FFA",1,.35,.12 end
 if read(UnitCanAttack,"player",unit)==true then return "PvP",1,.18,.20 end
 if read(UnitIsFriend,"player",unit)==true then return "PvP",.25,.65,1 end
 return "PvP",1,.78,.25
end
function NS.PlayerPvPCountdown(unit)
 if unit~="player" and read(UnitIsUnit,unit,"player")~=true then return nil end
 if read(UnitIsPVP,"player")~=true or read(UnitIsPVPFreeForAll,"player")==true then return nil end
 if read(IsPVPTimerRunning)~=true then return nil end
 local ms=read(GetPVPTimer)
 if type(ms)~="number" or ms<=0 or ms>300000 then return nil end
 local seconds=math.ceil(ms/1000)
 return string.format("%d:%02d",math.floor(seconds/60),seconds%60)
end
function NS.UpdatePlayerPvPBadge(host,unit)
 if not host then return end
 local label,r,g,b=NS.PlayerPvPBadgeState(unit)
 if not label then if host.maPvPBadge then host.maPvPBadge:Hide() end;return end
 local badge=host.maPvPBadge
 if not badge then
  badge=CreateFrame("Frame",nil,host,"BackdropTemplate");badge:SetSize(33,17);badge:EnableMouse(false)
  badge:SetPoint("TOPLEFT",host,"TOPRIGHT",4,-2);badge:SetFrameLevel(host:GetFrameLevel()+12)
  if badge.SetIgnoreParentAlpha then badge:SetIgnoreParentAlpha(true) end
  badge:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
  badge:SetBackdropColor(.025,.02,.04,.95)
  badge.text=badge:CreateFontString(nil,"OVERLAY");badge.text:SetFont("Fonts\\FRIZQT__.TTF",11,"OUTLINE")
  badge.text:SetPoint("CENTER");badge.text:SetShadowColor(0,0,0,1);badge.text:SetShadowOffset(1,-1)
  host.maPvPBadge=badge
 end
 local countdown=NS.PlayerPvPCountdown(unit)
 if countdown then label=label.." "..countdown end
 badge:SetWidth(countdown and 76 or 33)
 badge.text:SetText(label);badge.text:SetTextColor(r,g,b,1);badge:SetBackdropBorderColor(r,g,b,1);badge:Show()
end

function NS.PvPCountdownDiagnostic()
 return "PvP timer: running="..tostring(read(IsPVPTimerRunning)).."; milliseconds="..tostring(read(GetPVPTimer)).."; display="..tostring(NS.PlayerPvPCountdown("player"))
end
