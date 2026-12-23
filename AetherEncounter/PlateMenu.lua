local _,NS=...
local passThrough
local openUnitMenu
local menuDelegateError
-- Construct the menu context INSIDE the native secure delegate. Passing an
-- addon-created {unit=...} table to the native opener contaminates its action
-- closures, including SetRaidTarget and SetFocus. Only a public token crosses
-- this boundary; marking itself remains Blizzard's menu action.
if type(CreateSecureDelegate)=="function" then
 local ok,delegate=pcall(CreateSecureDelegate,function(unit)
  UnitPopup_OpenMenu("TARGET",{unit=unit})
 end)
 if ok and type(delegate)=="function" then openUnitMenu=delegate
 else menuDelegateError=tostring(delegate) end
end
function NS.OpenPlateUnitMenu(unit)
 if (issecretvalue and issecretvalue(unit)) or type(unit)~="string" then return false,"Unit reference unavailable." end
 if not unit:match("^nameplate%d+$") then return false,"Not an active nameplate token." end
 if not openUnitMenu then return false,menuDelegateError or "Secure menu delegate unavailable on this client." end
 if type(UnitPopup_OpenMenu)~="function" then return false,"Blizzard's unit menu is unavailable." end
 return pcall(openUnitMenu,unit)
end
function NS.UpdatePlateMenu(p,host,unit)
 if not host or not unit then return end
 local b=p.maUnitMenu
 if not b then
  b=CreateFrame("Button",nil,host)
  b:RegisterForClicks("RightButtonUp")
  b:EnableMouse(true)
  if b.SetMouseMotionEnabled then b:SetMouseMotionEnabled(false)end
  -- Forever exposes this native delegate for the restricted passthrough setter.
  -- Never intercept left clicks unless we can pass them to native targeting.
  local ok=false
  if type(CreateSecureDelegate)=="function" and b.SetPassThroughButtons then
   if not passThrough then passThrough=CreateSecureDelegate(b.SetPassThroughButtons)end
   ok=pcall(passThrough,b,"LeftButton","MiddleButton","Button4","Button5")
  elseif b.SetPassThroughButtons and not InCombatLockdown() then
   ok=pcall(b.SetPassThroughButtons,b,"LeftButton","MiddleButton","Button4","Button5")
  end
  if not ok then
   b:EnableMouse(false);b:Hide()
   p.maMenuError="Native mouse passthrough unavailable; left-click targeting preserved."
   p.maUnitMenu=b;p.maMenuUnsupported=true;return
  end
  b:SetScript("OnClick",function(self,mouseButton)
   if mouseButton~="RightButton" or not self.unit then return end
   -- Open Blizzard's menu for the actual plate token, never the current target.
   -- Blizzard decides which actions are permitted for this unit/combat state.
   local success,err=NS.OpenPlateUnitMenu(self.unit)
   p.maMenuError=not success and tostring(err) or nil
   if not success then
    print("MA Encounter: nameplate menu unavailable. Use the target unit frame menu for now.")
   end
  end)
  p.maUnitMenu=b
 end
 if p.maMenuUnsupported then return end
 if b:GetParent()~=host then b:SetParent(host)end
 b.unit=unit
 b:ClearAllPoints();b:SetPoint("TOPLEFT",host,"TOPLEFT",0,0)
 b:SetPoint("BOTTOMRIGHT",host,"TOPRIGHT",0,-55)
 b:SetFrameStrata(host:GetFrameStrata());b:SetFrameLevel(host:GetFrameLevel()+110)
 b:Show()
end
function NS.HidePlateMenu(p)
 if p.maUnitMenu then p.maUnitMenu.unit=nil;p.maUnitMenu:Hide()end
end
