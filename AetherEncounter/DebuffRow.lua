local _,NS=...
local function nativeRows(p,alpha)
 local auras=p.nativeUF and p.nativeUF.AurasFrame
 if not auras then return end
 for _,key in ipairs({"BuffListFrame","DebuffListFrame","CrowdControlListFrame"})do
  if auras[key] then auras[key]:SetAlpha(alpha)end
 end
end
function NS.AuraStackHeight(p)
 if not p.maFullAuraActive or not p.maDebuffRow then return 0 end
 local lines=0
 for _,group in ipairs({"Buffs","Debuffs"})do
  local ok,count=pcall(p.maDebuffRow.GetAuraGroupFrameCount,p.maDebuffRow,group)
  if not ok or (issecretvalue and issecretvalue(count)) or type(count)~="number" then return 304 end
  lines=lines+math.ceil(count/10)
 end
 return lines*38
end
function NS.UpdateDebuffRow(p,visual,unit,enabled)
 if not enabled then
  p.maFullAuraActive=nil
  if p.maDebuffRow then p.maDebuffRow:Hide();p.maDebuffRow:SetUnit("")end
  p.maDebuffUnit=nil
  nativeRows(p,1)
  return false
 end
 if not p.maDebuffRow then
  local row=CreateFrame("AuraContainer",nil,visual,"CustomAuraContainerTemplate")
  row:SetSize(270,304);row:SetFlowLayoutAnchorPoint("TOPLEFT");row:SetFlowLayoutMaximumLineSize(270)
  if row.SetEditModePreviewEnabled then row:SetEditModePreviewEnabled(false)end
  for order,filter in ipairs({"HELPFUL","HARMFUL"})do
   local harmful=filter=="HARMFUL"
   row:AddAuraGroup(harmful and "Debuffs" or "Buffs",filter,{maxFrameCount=40,initializeFrame=function(button)
    button:SetSize(22,34);button:SetCancelAuraButtons(nil);button:SetHideTooltipInCombat(false);button:SetTooltipAnchorPoint("ANCHOR_RIGHT")
    local bg=button:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints();bg:SetColorTexture(harmful and .55 or .10,harmful and .12 or .38,harmful and .15 or .28,.95)
    local icon=button:CreateTexture(nil,"ARTWORK");icon:SetSize(22,22);icon:SetPoint("TOP");button:SetIcon(icon)
    local cooldown=CreateFrame("Cooldown",nil,button,"CooldownFrameTemplate");cooldown:SetAllPoints(icon);cooldown:SetHideCountdownNumbers(true);button:SetDurationCooldown(cooldown)
    local duration=button:CreateFontString(nil,"OVERLAY");duration:SetFont("Fonts\\FRIZQT__.TTF",8,"OUTLINE");duration:SetPoint("TOP",icon,"BOTTOM",0,-1);duration:SetWidth(25);duration:SetWordWrap(false);button:SetDurationText(duration)
    local count=button:CreateFontString(nil,"OVERLAY");count:SetFont("Fonts\\FRIZQT__.TTF",9,"OUTLINE");count:SetPoint("BOTTOMRIGHT",icon,"BOTTOMRIGHT");button:SetApplicationCount(count)
   end,layout={layoutIndex=order,elementWidth=22,elementHeight=34,elementSpacing=5,lineSpacing=4,groupSpacing=4,forceNewLine=order==2}})
  end
  p.maDebuffRow=row
 end
 local row=p.maDebuffRow
 if p.maDebuffHost~=visual then row:SetParent(visual);p.maDebuffHost=visual end
 if p.maDebuffUnit~=unit then row:SetUnit(unit);row:UpdateAllAuras();p.maDebuffUnit=unit end
 row:SetFrameStrata(visual:GetFrameStrata());row:SetFrameLevel(visual:GetFrameLevel()+60)
 -- Separate rows below the cast/class/status lines leave arrows, warnings and
 -- raid marks untouched. Never measure native nameplate screen coordinates.
 row:ClearAllPoints()
 if visual.maQuestText and visual.maQuestText:IsShown() then
  row:SetPoint("TOP",visual.maQuestText,"BOTTOM",0,-6)
 else
  row:SetPoint("TOP",visual.hp or visual,"BOTTOM",0,-48)
 end
 row:Show();p.maFullAuraActive=true
 nativeRows(p,0)
 return true
end

