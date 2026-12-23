local _, A = ...
function A.EnableCharacterView(model)
  local facing, distance = 0, 1.1
  local dragging, lastX
  local function apply()
    if model.SetFacing then model:SetFacing(facing) end
    if model.SetCamDistanceScale then model:SetCamDistanceScale(distance) end
  end
  model.maApplyView=apply
  model:EnableMouse(true)
  model:EnableMouseWheel(true)
  model:SetScript("OnMouseDown",function(self,button)
    if button=="LeftButton" then
      dragging=true;lastX=GetCursorPosition();GameTooltip:Hide()
    elseif button=="RightButton" then
      dragging=false;facing=0;distance=1.1;apply()
    end
  end)
  model:SetScript("OnMouseUp",function() dragging=false end)
  model:SetScript("OnHide",function() dragging=false end)
  model:SetScript("OnUpdate",function(self)
    if not dragging then return end
    if not IsMouseButtonDown("LeftButton") then dragging=false;return end
    local x=GetCursorPosition()
    facing=(facing+(x-lastX)/self:GetEffectiveScale()*.012)%(2*math.pi)
    lastX=x;apply()
  end)
  model:SetScript("OnMouseWheel",function(self,delta)
    distance=math.max(.35,math.min(1.6,distance-delta*.1));apply()
  end)
  model:SetScript("OnEnter",function(self)
    GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
    GameTooltip:SetText("Character preview")
    GameTooltip:AddLine("Left-drag to rotate",1,1,1)
    GameTooltip:AddLine("Mouse wheel to zoom",1,1,1)
    GameTooltip:AddLine("Right-click to reset view",1,1,1)
    GameTooltip:Show()
  end)
  model:SetScript("OnLeave",function() GameTooltip:Hide() end)
  apply()
end
