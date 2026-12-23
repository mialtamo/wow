local _, A = ...
local function safe(fn,...)
 if type(fn)~="function" then return nil end
 local ok,v=pcall(fn,...);if ok then return v end
end
local function public(v)if issecretvalue and issecretvalue(v)then return nil end return v end
function A.CreateComboDisplay(f)
 if f.unit~="player" then return end
 local box=CreateFrame("Frame",nil,f);box:SetSize(210,24);box:SetPoint("BOTTOMRIGHT",f,"TOPRIGHT",-8,3);box:EnableMouse(false)
 local bg=box:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints();bg:SetColorTexture(.05,.025,.075,.95)
 local label=box:CreateFontString(nil,"OVERLAY");label:SetFont("Fonts\\FRIZQT__.TTF",11,"OUTLINE");label:SetPoint("LEFT",6,0);label:SetTextColor(1,.85,.4)
 box.label=label;box.pips={}
 for i=1,5 do
  local pip=CreateFrame("StatusBar",nil,box);pip:SetSize(16,12);pip:SetPoint("RIGHT",box,"RIGHT",-5-(5-i)*19,0)
  pip:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8");pip:SetStatusBarColor(1,.65,.08);pip:SetMinMaxValues(i-1,i)
  local back=pip:CreateTexture(nil,"BACKGROUND");back:SetAllPoints();back:SetColorTexture(.25,.2,.15,1)
  box.pips[i]=pip
 end
 f.comboDisplay=box
 local function update()
  local _,class=UnitClass("player")
  local power=public(safe(UnitPowerType,"player"))
  local visible=f.isPreview or class=="ROGUE" or (class=="DRUID" and power==3)
  box:SetShown(visible);if not visible then return end
  local points
  if f.isPreview then points=3 else
   points=safe(GetComboPoints,"player","target")
   if public(points)==nil and not (issecretvalue and issecretvalue(points)) then points=safe(UnitPower,"player",4) end
  end
  if type(points)=="nil" then label:SetText("Combo: ?");for _,pip in ipairs(box.pips)do pip:SetValue(0)end;return end
  label:SetFormattedText("Combo: %s / 5",points)
  for _,pip in ipairs(box.pips)do pip:SetValue(points)end
 end
 box:SetScript("OnEvent",update);box:SetScript("OnShow",update)
 for _,event in ipairs({"UNIT_POWER_UPDATE","UNIT_MAXPOWER","UNIT_DISPLAYPOWER","PLAYER_TARGET_CHANGED","UPDATE_SHAPESHIFT_FORM","PLAYER_ENTERING_WORLD"})do box:RegisterEvent(event)end
 update()
end
