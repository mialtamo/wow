local _, NS = ...
-- Keep Blizzard responsible for aura selection, secret combat values, cast
-- progression, healing/absorb calculation and raid markers. Only layout and
-- redundant decoration change; no native update scripts or parents change.
local saved=setmetatable({},{__mode="k"})
local function remember(p,region)
  if not region or not region.GetNumPoints then return end
  local state=saved[p]
  if not state then state={};saved[p]=state end
  if state[region] then return end
  local points={}
  for i=1,region:GetNumPoints() do points[i]={region:GetPoint(i)} end
  state[region]={points=points,width=region:GetWidth(),height=region:GetHeight(),
    level=region.GetFrameLevel and region:GetFrameLevel()}
end
local function place(p,region,anchor,point,relativePoint,x,y,w,h)
  if not region then return end
  remember(p,region)
  region:ClearAllPoints();region:SetPoint(point,anchor,relativePoint,x,y)
  if w and h then region:SetSize(w,h) end
  if region.SetFrameLevel then region:SetFrameLevel(anchor:GetFrameLevel()+16) end
end
function NS.LayoutAuraIcons(p,visual,auras)
  if p.maFullAuraActive then p.maNativeAurasBelow=nil;p.maOtherAuraBottom=nil;return end
  local icons={}
  p.maOtherAuraBottom=nil
  p.maAuraVisual=visual
  if not auras then return end
  if not auras.maLayoutHook then
    auras.maLayoutHook=true
    for _,method in ipairs({"RefreshAuras","RefreshExplicitAuras"}) do
      if type(auras[method])=="function" then hooksecurefunc(auras,method,function()
        if p.maAuraVisual then pcall(NS.LayoutAuraIcons,p,p.maAuraVisual,auras) end
      end) end
    end
  end
  for _,key in ipairs({"DebuffListFrame","BuffListFrame","CrowdControlListFrame"}) do
    local row=(key~="DebuffListFrame" or not p.maDebuffRow) and auras and auras[key]
    if row and row.GetChildren then
      -- GridLayout can run after RefreshAuras and overwrite individual anchors.
      if not row.maLayoutHook and type(row.Layout)=="function" then
        row.maLayoutHook=true
        hooksecurefunc(row,"Layout",function()
          if p.maAuraVisual and not p.maAuraLayoutQueued then
            p.maAuraLayoutQueued=true
            C_Timer.After(0,function()
              p.maAuraLayoutQueued=nil
              if p.maAuraVisual then
                local ok,err=pcall(NS.LayoutAuraIcons,p,p.maAuraVisual,auras)
                p.maAuraLayoutError=not ok and tostring(err) or nil
              end
            end)
          end
        end)
      end
      for _,child in ipairs({row:GetChildren()}) do
        if child:IsShown() and (child.Icon or child.icon or child.IconTexture) then icons[#icons+1]=child end
      end
    end
  end
  local top=visual==p and -110 or -88
  for i,icon in ipairs(icons) do
    local row=math.floor((i-1)/10)
    local count=math.min(10,#icons-row*10)
    local x=(294-(count*22+(count-1)*5))/2+((i-1)%10)*27
    -- Anchor to the visible health bar, independent of fancy-art offsets.
    local hp=visual.hp or visual
    local gap=visual==p and 54 or (visual.hasClassTag and 48 or 28)
    if p.maDebuffRow then
      local ok,n=pcall(p.maDebuffRow.GetAuraGroupFrameCount,p.maDebuffRow,"Debuffs")
      if ok and not (issecretvalue and issecretvalue(n)) and type(n)=="number" and n>0 then gap=gap+math.ceil(n/10)*38+4 end
    end
    p.maOtherAuraBottom=gap+row*29+26
    place(p,icon,hp,"TOP","BOTTOM",x+11-147,-gap-row*29,22,22)
    icon:SetFrameLevel(visual:GetFrameLevel()+30)
    icon:SetScale(1)
    icon.maAuraContainer=auras
    if not icon.maHoverHook then
      icon.maHoverHook=true
      if not auras.maTooltipRefreshPending then
        auras.maTooltipRefreshPending=true
        C_Timer.After(0,function()
          auras.maTooltipRefreshPending=nil
          if p.maAuraVisual and auras.unitToken then auras:RefreshAuras() end
        end)
      end
      if type(icon.SetAura)=="function" then hooksecurefunc(icon,"SetAura",function(self,data) self.maAuraData=data end) end
      icon:EnableMouse(true)
      if icon.SetMouseClickEnabled then icon:SetMouseClickEnabled(false) end
      if icon.SetMouseMotionEnabled then icon:SetMouseMotionEnabled(true) end
      icon:HookScript("OnEnter",function(self)
        local data=self.maAuraData
        local container=self.maAuraContainer
        if data and container and container.unitToken and GameTooltip.SetUnitAuraByAuraInstanceID then
          GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
          local ok=pcall(GameTooltip.SetUnitAuraByAuraInstanceID,GameTooltip,container.unitToken,data.auraInstanceID)
          if ok then GameTooltip:Show() else GameTooltip:Hide() end
        end
      end)
      icon:HookScript("OnLeave",function(self)if GameTooltip:IsOwned(self) then GameTooltip:Hide()end end)
      icon:HookScript("OnHide",function(self)if GameTooltip:IsOwned(self) then GameTooltip:Hide()end;self.maAuraData=nil end)
    end
  end
  p.detailAuraBottom=top-math.max(1,math.ceil(#icons/10))*27-3
  p.maNativeAurasBelow=true
end
function NS.RestoreNativeDetails(p)
  NS.RestoreRaidMarker(p)
  p.maNativeAurasBelow=nil
  p.maAuraVisual=nil
  if p.maThreat then p.maThreat:Hide() end
  if InCombatLockdown() then p.restoreDetailsPending=true;return end
  for region,state in pairs(saved[p] or {}) do
    pcall(function()
      region:ClearAllPoints()
      for _,point in ipairs(state.points) do region:SetPoint(unpack(point)) end
      region:SetSize(state.width,state.height)
      if state.level then region:SetFrameLevel(state.level) end
    end)
  end
  saved[p]=nil;p.restoreDetailsPending=nil
end
function NS.FlushNativeDetails()
  if InCombatLockdown() then return end
  for p in pairs(saved) do
    if p.restoreDetailsPending then NS.RestoreNativeDetails(p) end
  end
end
local function publicCall(fn,...)
  if type(fn)~="function" then return nil end
  local ok,value=pcall(fn,...)
  if not ok or (issecretvalue and issecretvalue(value)) then return nil end
  return value
end
local function updateThreat(p,visual,unit)
  if not unit then if p.maThreat then p.maThreat:Hide() end;return end
  if not p.maThreat then
    local f=CreateFrame("Frame",nil,p:GetParent())
    f:SetSize(110,14);f:EnableMouse(false)
    local text=f:CreateFontString(nil,"OVERLAY")
    text:SetFont("Fonts\\FRIZQT__.TTF",10,"OUTLINE");text:SetAllPoints()
    text:SetJustifyH("RIGHT")
    f.text=text;p.maThreat=f
  end
  local f=p.maThreat
  if not f then return end
  NS.AnchorThreat(f,p,visual)
  f:SetFrameStrata(visual:GetFrameStrata())
  f:SetFrameLevel(visual:GetFrameLevel()+75)
  local value=publicCall(UnitThreatSituation,"player",unit)
  if type(value)~="number" or value<1 then f:Hide();return end
  if value>=2 then
    f.text:SetText("AGGRO ON YOU");f.text:SetTextColor(1,.28,.18)
  else
    f.text:SetText("HIGH THREAT");f.text:SetTextColor(1,.75,.15)
  end
  f:Show()
end
function NS.AnchorThreat(label,p,visual)
  local hp=visual.hp or visual
  if label==p.maThreat then
    -- A dedicated right-hand status line stays close to the plate regardless
    -- of restricted aura counts. Class labels occupy the left-hand side.
    label:ClearAllPoints()
    label:SetPoint("TOPRIGHT",hp,"BOTTOMRIGHT",-2,-8)
    return
  end
  local function visible(region)
    return region and publicCall(region.IsVisible,region)==true
  end
  local gap=9
  if visible(visual.classTag) then gap=24 end
  local uf=p.nativeUF
  local cast=uf and (uf.CastBarsContainer and uf.CastBarsContainer.castBar or uf.castBar)
  if visible(cast) or (not cast and visible(visual.castFrame)) then gap=math.max(gap,44) end
  if label==visual.maQuestText then
    -- Follow the actual threat label instead of guessing its vertical position.
    label:ClearAllPoints()
    if p.maThreat and p.maThreat:IsShown() then
      label:SetPoint("TOP",p.maThreat,"BOTTOM",0,-4)
    else
      label:SetPoint("TOP",hp,"BOTTOM",0,-math.max(gap,28))
    end
    return
  end
  local count=0
  for _,icon in ipairs(visual.auraIcons or {}) do
    if visible(icon) then count=count+1 end
  end
  if count>0 then gap=math.max(gap,55+math.ceil(count/10)*27) end
  if p.maFullAuraActive then
    local height=NS.AuraStackHeight(p)
    if height>0 then gap=math.max(gap,48+height+8) end
  end
  count=0
  if uf and p.maNativeAurasBelow then
    for _,key in ipairs({"DebuffListFrame","BuffListFrame","CrowdControlListFrame"}) do
      local row=(key~="DebuffListFrame" or not p.maDebuffRow) and uf.AurasFrame and uf.AurasFrame[key]
      if row and row.GetChildren then
        for _,icon in ipairs({row:GetChildren()}) do
          if (icon.Icon or icon.icon or icon.IconTexture) and visible(icon) then count=count+1 end
        end
      end
    end
  end
  if count>0 then gap=math.max(gap,p.maOtherAuraBottom or (42+math.ceil(count/10)*27)) end
  -- Never inspect native screen coordinates: these can be restricted in combat.
  -- Only visible detail rows reserve space; move our noninteractive text alone.
  if visual.maQuestText and label~=visual.maQuestText and visible(visual.maQuestText) then gap=gap+28 end
  label:ClearAllPoints()
  -- Keep all anchors on our own health bar. Native aura children are managed
  -- and recycled by the client, so they must not own our label's geometry.
  label:SetPoint("TOP",hp,"BOTTOM",0,-gap)

end
function NS.NativeDetailsParts(uf)
  -- Do NOT hide HealthBarsContainer: it owns heal/absorb and aggro visuals.
  local parts={}
  local function add(region) if region then parts[#parts+1]=region end end
  add(uf.name);add(uf.ClassificationFrame);add(uf.PlayerLevelDiffFrame)
  add(uf.LevelFrame)
  local bar=uf.HealthBarsContainer and uf.HealthBarsContainer.healthBar or uf.healthBar
  if bar then
    add(bar.GetStatusBarTexture and bar:GetStatusBarTexture())
    for _,key in ipairs({"barTexture","bgTexture","Text","LeftText","RightText"}) do add(bar[key]) end
  end
  return parts
end
function NS.UpdateNativeDetails(p,visual,enabled,unit)
  if not enabled then NS.RestoreNativeDetails(p);return end
  local uf=p.nativeUF
  if not uf then return end
  p.restoreDetailsPending=nil
  p.maAuraVisual=visual
  -- Native indicators remain visible even when a plate is discovered in
  -- combat. Their placement is deferred, never their data or update events.
  if not InCombatLockdown() then
    local ok,err=pcall(function()
      -- Raid mark placement is refreshed independently above.
      local auras=uf.AurasFrame
      if auras and not p.maFullAuraActive then
        place(p,auras,visual,"TOPLEFT","TOPLEFT",14,-88)
        place(p,auras.DebuffListFrame,visual,"TOPLEFT","TOPLEFT",14,-88)
        place(p,auras.BuffListFrame,visual,"TOPLEFT","TOPLEFT",14,-112)
        place(p,auras.CrowdControlListFrame,visual,"TOPLEFT","TOPLEFT",14,-136)
        place(p,auras.LossOfControlFrame,visual,"LEFT","TOPRIGHT",8,-24)
        NS.LayoutAuraIcons(p,visual,auras)
      end
      local cast=uf.CastBarsContainer and uf.CastBarsContainer.castBar or uf.castBar
      if cast then
        local fancy=visual==p
        place(p,cast,visual,"TOPLEFT","TOPLEFT",fancy and 90 or (visual.hasClassTag and 130 or 90),fancy and -88 or -64,154,12)
      end
      local bar=uf.HealthBarsContainer and uf.HealthBarsContainer.healthBar or uf.healthBar
      if bar and visual.hp then
        remember(p,bar);bar:ClearAllPoints();bar:SetAllPoints(visual.hp)
        bar:SetFrameLevel(visual:GetFrameLevel()+45)
        for _,region in ipairs({bar.selectedBorder,uf.selectionHighlight}) do
          if region then remember(p,region);region:ClearAllPoints();region:SetPoint("TOPLEFT",visual,"TOPLEFT",-2,2);region:SetPoint("BOTTOMRIGHT",visual.hp,"BOTTOMRIGHT",2,-3) end
        end
      end
      -- These textures are not all children of the health bar. Preserve
      -- Blizzard's threat animations and place them on our actual bar.
      for _,key in ipairs({"aggroHighlightBase","aggroHighlightAdditive","aggroHighlightMask"}) do
        local region=uf[key]
        if region then remember(p,region);region:ClearAllPoints();region:SetPoint("BOTTOMLEFT",visual.hp,"TOPLEFT",0,1);region:SetPoint("BOTTOMRIGHT",visual.hp,"TOPRIGHT",0,1) end
      end
    end)
    p.nativeDetailsError=not ok and tostring(err) or nil
  end
  -- Aura frames are normally unprotected; refresh newly acquired icons in combat too.
  if uf.AurasFrame then pcall(NS.LayoutAuraIcons,p,visual,uf.AurasFrame) end
  local threatOK,threatError=pcall(updateThreat,p,visual,unit)
  p.threatLayoutError=not threatOK and tostring(threatError) or nil
  if not threatOK and p.maThreat then p.maThreat:Hide() end
  if visual.maQuestText and visual.maQuestText:IsShown() then
    NS.AnchorThreat(visual.maQuestText,p,visual)
  end
  local nativeCast=uf.CastBarsContainer and uf.CastBarsContainer.castBar or uf.castBar
  if nativeCast then
    -- Native channel direction, interrupt shield and interrupt feedback win
    -- over our legacy approximation, including restricted combat casts.
    if p.castFrame then p.castFrame:Hide() end
    if p.simpleFrame and p.simpleFrame.castFrame then p.simpleFrame.castFrame:Hide() end
  end
end

