local _,NS=...
local function public(v)return not (issecretvalue and issecretvalue(v))end
local function shown(region)
 if not region then return false end
 local value=region:IsShown()
 return public(value) and value==true
end
-- This is the explicit upper-stack order established by UpdateTargetPulse.
-- Do not measure nameplate regions: even GetPoint/GetTop can be forbidden.
function NS.RaidMarkerAnchor(host)
 local assist=host.mtAssistFrame
 if shown(assist) and shown(assist.label) then return assist.label end
 if shown(host.killOnSight) then return host.killOnSight end
 if shown(host.targetArrow) then return host.targetArrow end
 if shown(host.badge) then return host.badge end
 local guild=host.guildName or host.guild
 if shown(guild) then return guild end
 return host
end
local function position(marker,host)
 marker:ClearAllPoints()
 marker:SetPoint("BOTTOM",NS.RaidMarkerAnchor(host),"TOP",0,8)
 marker:SetSize(32,32)
 marker:SetFrameStrata(host:GetFrameStrata())
 marker:SetFrameLevel(host:GetFrameLevel()+100)
 if marker.RaidTargetIcon then marker.RaidTargetIcon:SetDrawLayer("OVERLAY",7)end
end
function NS.RestoreRaidMarker(p)
 local active=p.maRaidHost~=nil
 p.maRaidHost=nil
 if p.maRaidMarker then p.maRaidMarker:Hide()end
 local uf=p.nativeUF
 local native=uf and uf.RaidTargetFrame
 if active and native then
  -- Restore the documented native health-bar anchor without reading restricted
  -- geometry. Blizzard's next layout applies any name-only/level adjustments.
  p.maPlacingRaidMarker=true
  native:ClearAllPoints()
  native:SetPoint("RIGHT",uf.HealthBarsContainer or uf,"LEFT",0,0)
  native:SetSize(22,22)
  native:SetFrameLevel(uf:GetFrameLevel()+2)
  native:SetFrameStrata(uf:GetFrameStrata())
  p.maPlacingRaidMarker=nil
 end
end
function NS.UpdateRaidMarker(p,host,unit)
 p.maRaidHost=host
 local native=p.nativeUF and p.nativeUF.RaidTargetFrame
 if native then
  -- Use Blizzard's own marker for both public and restricted raid indices.
  -- It owns icon selection and visibility; we change only anchor/size/layer.
  if p.maRaidMarker then p.maRaidMarker:Hide()end
  if not p.maRaidPlacementHooks then
   p.maRaidPlacementHooks=true
   local function reanchor()
    if p.maPlacingRaidMarker or not p.maRaidHost then return end
    p.maPlacingRaidMarker=true
    local ok,err=pcall(position,native,p.maRaidHost)
    p.maPlacingRaidMarker=nil
    p.maMarkerError=not ok and tostring(err) or nil
   end
   hooksecurefunc(native,"SetPoint",reanchor)
   hooksecurefunc(native,"SetAllPoints",reanchor)
  end
  p.maPlacingRaidMarker=true
  local ok,err=pcall(position,native,host)
  p.maPlacingRaidMarker=nil
  if not ok then error(err)end
  return true
 end
 -- Compatibility fallback for clients with no native RaidTargetFrame.
 local ok,index=pcall(GetRaidTargetIndex,unit)
 if not ok or not public(index) or type(index)~="number" or index<1 or index>8 then
  if p.maRaidMarker then p.maRaidMarker:Hide()end
  return false
 end
 if not p.maRaidMarker then
  local marker=CreateFrame("Frame",nil,host);marker:EnableMouse(false)
  if marker.SetIgnoreParentAlpha then marker:SetIgnoreParentAlpha(true)end
  marker.icon=marker:CreateTexture(nil,"OVERLAY");marker.icon:SetAllPoints()
  marker.icon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
  p.maRaidMarker=marker
 end
 local marker=p.maRaidMarker
 if marker:GetParent()~=host then marker:SetParent(host)end
 position(marker,host);SetRaidTargetIconTexture(marker.icon,index);marker:Show()
 return true
end
