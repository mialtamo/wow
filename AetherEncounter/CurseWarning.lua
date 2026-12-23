local _,NS=...
local container
local function paint(button)
 button:SetSize(540,66);button:SetCancelAuraButtons(nil)
 if button.SetMouseClickEnabled then button:SetMouseClickEnabled(false) end
 if button.SetMouseMotionEnabled then button:SetMouseMotionEnabled(false) end
 local bg=button:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints();bg:SetColorTexture(.075,.01,.12,.90)
 local top=button:CreateTexture(nil,"BORDER");top:SetColorTexture(.78,.28,1,1);top:SetHeight(2);top:SetPoint("TOPLEFT");top:SetPoint("TOPRIGHT")
 local bottom=button:CreateTexture(nil,"BORDER");bottom:SetColorTexture(.78,.28,1,1);bottom:SetHeight(2);bottom:SetPoint("BOTTOMLEFT");bottom:SetPoint("BOTTOMRIGHT")
 local text=button:CreateFontString(nil,"OVERLAY");text:SetFont("Fonts\\FRIZQT__.TTF",32,"OUTLINE");text:SetPoint("CENTER");text:SetTextColor(1,.65,1);text:SetShadowColor(0,0,0,1);text:SetShadowOffset(2,-2);text:SetText("YOU ARE CURSED")
end
function NS.SetCurseWarning(enabled)
 AetherEncounterDB=AetherEncounterDB or {};AetherEncounterDB.curseWarning=enabled
 if container then container:SetShown(enabled) end
end
local events=CreateFrame("Frame");events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent",function()
 local ok,err=pcall(function()
  container=CreateFrame("AuraContainer",nil,UIParent,"CustomAuraContainerTemplate")
  container:SetFrameStrata("HIGH");container:SetPoint("TOP",UIParent,"TOP",0,-145);container:SetSize(540,66)
  container:SetFlowLayoutAnchorPoint("TOPLEFT");container:SetFlowLayoutMaximumLineSize(540)
  container:SetEditModePreviewEnabled(false)
  -- Native filtering and visibility handle restricted combat aura values.
  container:AddAuraGroup("PlayerCurse","HARMFUL",{maxFrameCount=1,candidateFilters={includeDispelTypes={Curse=true}},initializeFrame=paint,layout={elementWidth=540,elementHeight=66,elementSpacing=0,lineSpacing=0}})
  container:SetUnit("player");container:UpdateAllAuras()
  NS.SetCurseWarning(not AetherEncounterDB or AetherEncounterDB.curseWarning~=false)
 end)
 if not ok then if container then container:Hide() end;print("MA Encounter: curse warning setup failed: "..tostring(err)) end
end)
