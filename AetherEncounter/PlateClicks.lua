local _,NS=...
function NS.UpdatePlateClickArea(p,host)
 if not p or not host then return end
 local plate=p:GetParent()
 if not plate or type(plate.SetHitTestPoints)~="function" then return end
 if plate.CanChangeHitTestPoints then
  local ok,allowed=pcall(plate.CanChangeHitTestPoints,plate)
  if not ok or (issecretvalue and issecretvalue(allowed)) or not allowed then return end
 end
 -- Only the painted name/health region targets units; badges and aura rows remain outside it.
 local ok=pcall(plate.SetHitTestPoints,plate,{
  {point="TOPLEFT",relativeTo=host,relativePoint="TOPLEFT",offsetX=0,offsetY=0},
  {point="BOTTOMRIGHT",relativeTo=host,relativePoint="TOPRIGHT",offsetX=0,offsetY=-55},
 })
 if ok then p.maClickHost=host end
 if not p.maClickHooked and p.nativeUF and type(p.nativeUF.UpdateHitTestArea)=="function" then
  p.maClickHooked=true
  hooksecurefunc(p.nativeUF,"UpdateHitTestArea",function()
   if p.maClickHost and p.maClickHost:IsShown() then NS.UpdatePlateClickArea(p,p.maClickHost) end
  end)
 end
end
function NS.RestorePlateClickArea(p)
  if p and NS.HidePlateMenu then NS.HidePlateMenu(p) end
 if not p or not p.maClickHost then return end
 p.maClickHost=nil
 if p.nativeUF and type(p.nativeUF.UpdateHitTestArea)=="function" and NamePlateSetupOptions then pcall(p.nativeUF.UpdateHitTestArea,p.nativeUF,NamePlateSetupOptions) end
end
