local ADDON,NS=...
local window
local media="Interface\\AddOns\\"..ADDON.."\\Media\\"
local function label(parent,text,size)
  local t=parent:CreateFontString(nil,"OVERLAY")
  t:SetFont("Fonts\\FRIZQT__.TTF",size or 11,"OUTLINE");t:SetText(text);return t
end
local function bar(parent,w,h,r,g,b)
  local f=CreateFrame("StatusBar",nil,parent);f:SetSize(w,h)
  f:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8");f:SetStatusBarColor(r,g,b)
  f:SetMinMaxValues(0,1);f:SetValue(.6)
  local bg=f:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints();bg:SetColorTexture(.025,.02,.05,.95)
  return f
end
local function button(parent,text,x,y,w,click)
  local b=CreateFrame("Button",nil,parent,"UIPanelButtonTemplate")
  b:SetPoint("TOPLEFT",x,y);b:SetSize(w,25);b:SetText(text);b:SetScript("OnClick",click);return b
end
local function auraRow(parent,icons)
  local row=CreateFrame("Frame",nil,parent);row:SetSize(180,24);row.icons={}
  for i,texture in ipairs(icons) do
    local b=CreateFrame("Button",nil,row);b:SetSize(21,21);b:SetPoint("TOPLEFT",(i-1)*26,0)
    local icon=b:CreateTexture(nil,"ARTWORK");icon:SetAllPoints();icon:SetTexture("Interface\\Icons\\"..texture)
    b.Icon=icon
    local timer=label(b,"12",8);timer:SetPoint("BOTTOM",0,0)
    local count=label(b,i==1 and "3" or "",8);count:SetPoint("TOPRIGHT",1,1)
    b:SetScript("OnEnter",function(self)GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetText("Simulated aura");GameTooltip:AddLine("Preview only: sample duration and stacks.",1,1,1);GameTooltip:Show()end)
    b:SetScript("OnLeave",function()GameTooltip:Hide()end)
    row.icons[#row.icons+1]=timer
  end
  return row
end
function NS.OpenNameplatePreview()
  if window then window:Show();return end
  if InCombatLockdown() then print("MA Encounter: open the preview after combat.");return end
  local f=CreateFrame("Frame","MAEncounterElementsPreview",UIParent);window=f
  f:SetSize(580,540);f:SetPoint("CENTER");f:SetFrameStrata("FULLSCREEN_DIALOG");f:SetClampedToScreen(true)
  f:EnableMouse(true);f:SetMovable(true);f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart",function(self)self:StartMoving()end);f:SetScript("OnDragStop",function(self)self:StopMovingOrSizing()end)
  local bg=f:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints();bg:SetColorTexture(.035,.025,.06,.98)
  label(f,"NAMEPLATE ELEMENT PREVIEW",18):SetPoint("TOP",0,-15)
  label(f,"Simulated data • does not change live settings",11):SetPoint("TOP",0,-40)
  button(f,"Close",480,-12,80,function()f:Hide()end)
  UISpecialFrames=UISpecialFrames or {};table.insert(UISpecialFrames,"MAEncounterElementsPreview")
  local host=CreateFrame("Frame",nil,f);host:SetSize(294,100);host:SetPoint("TOP",0,-180)
  local uf=CreateFrame("Frame",nil,host);uf:SetAllPoints()
  local p=NS.CreateElementPreviewPlate(host,uf)
  p:ClearAllPoints();p:SetPoint("TOP",host,"TOP");p:SetAlpha(1)
  local skull=CreateFrame("Frame",nil,uf);skull:SetSize(22,22)
  local tex=skull:CreateTexture(nil,"OVERLAY");tex:SetAllPoints();tex:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
  SetRaidTargetIconTexture(tex,8);uf.RaidTargetFrame=skull
  uf.AurasFrame=CreateFrame("Frame",nil,uf)
  uf.AurasFrame.DebuffListFrame=auraRow(uf.AurasFrame,{"Spell_Nature_ShadowWordPain","Spell_Frost_FrostBolt02","Ability_Hunter_SniperShot","Ability_Rogue_KidneyShot"})
  uf.AurasFrame.BuffListFrame=auraRow(uf.AurasFrame,{"Spell_Holy_PowerWordShield","Spell_Holy_Renew","Spell_Nature_LightningShield"})
  uf.AurasFrame.CrowdControlListFrame=auraRow(uf.AurasFrame,{"Spell_Nature_Polymorph"})
  local cast=bar(uf,154,12,1,.7,.2);uf.CastBarsContainer={castBar=cast}
  cast.text=label(cast,"Fireball",9);cast.text:SetPoint("BOTTOMLEFT",cast,"TOPLEFT",0,2)
  cast.timer=label(cast,"2.0s",9);cast.timer:SetPoint("RIGHT",-2,0)
  local shield=bar(host,32,10,.3,.7,1);shield:SetValue(1)
  local heal=bar(host,22,10,.2,1,.55);heal:SetValue(1)
  local threat=label(f,"AGGRO ON YOU",11);threat:SetTextColor(1,.3,.15)
  local arrow=host:CreateTexture(nil,"OVERLAY");arrow:SetSize(72,38);arrow:SetPoint("BOTTOM",host,"TOP",0,32);arrow:SetTexture(media.."badge_chevrons.tga")
  local status=label(f,"",11);status:SetPoint("BOTTOM",0,67)
  label(f,"Blue = absorb shield  •  Green = incoming healing\nRows: debuffs, buffs, crowd control\nPreview demonstrates layout; live indicators depend on client data.",11):SetPoint("BOTTOM",0,17)
  local style,mode,t,paused=0,1,0,false
  local names={[0]="Fancy","Simplified 1","Simplified 2","Simplified 3"}
  local modes={"Casting","Channeling","Uninterruptible","Interrupted"}
  local visual
  local function redraw()
    visual=NS.StyleElementPreview(p,style)
    NS.UpdateNativeDetails(p,visual,true,nil)
    -- Use the same attachment layout, but never read live-unit threat/data.
    if p.maThreat then p.maThreat:Hide() end
    shield:ClearAllPoints();shield:SetPoint("LEFT",visual.hp,"LEFT",visual.hp:GetWidth()*.60,0)
    heal:ClearAllPoints();heal:SetPoint("LEFT",visual.hp,"LEFT",visual.hp:GetWidth()*.72,0)
    shield:SetFrameLevel(visual.hp:GetFrameLevel()+2);heal:SetFrameLevel(visual.hp:GetFrameLevel()+2)
    NS.AnchorThreat(threat,p,visual)
    status:SetText(names[style].."  |  "..modes[mode])
  end
  for i=0,3 do local n=i;button(f,names[n],16+i*140,-66,132,function()if not InCombatLockdown() then style=n;redraw()end end) end
  button(f,"Cast / channel",16,-104,150,function()mode=mode%4+1;t=0;status:SetText(names[style].."  |  "..modes[mode])end)
  button(f,"Pause / resume",180,-104,150,function()paused=not paused end)
  button(f,"Restart",344,-104,150,function()t=0 end)
  redraw()
  f:SetScript("OnUpdate",function(_,elapsed)
    if paused then return end
    t=t+elapsed
    local phase=(t%5)/5
    visual.hp:SetMinMaxValues(0,1000);visual.hp:SetValue(600);visual.pct:SetText("600 / 1000")
    cast:SetValue(mode==2 and 1-phase or phase)
    cast:SetStatusBarColor(1,mode>=3 and .2 or .7,.18)
    cast.text:SetText(mode==2 and "CHANNEL: Mend Pet" or mode==3 and "SHIELDED: Fireball" or mode==4 and "INTERRUPTED" or "CAST: Fireball")
    cast.timer:SetText(mode==4 and "" or string.format("%.1fs",5-phase*5))
    if mode==4 then cast:SetValue(0) end
    arrow:SetAlpha(.65+.35*math.sin(t*3)^2)
    for _,row in ipairs({uf.AurasFrame.DebuffListFrame,uf.AurasFrame.BuffListFrame,uf.AurasFrame.CrowdControlListFrame}) do
      for _,timer in ipairs(row.icons) do timer:SetText(tostring(15-math.floor(t%15))) end
    end
  end)
end
