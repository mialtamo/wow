-- MA Encounter side damage: UNIT_COMBAT reports all sources, not ownership.
local _,NS=...
local eventFrame=CreateFrame("Frame")
local enabled,resolver=false,nil
local lanes={}
-- UNIT_COMBAT includes the damage school but no spell ID or poison flag.
local PHYSICAL,NATURE,ARCANE=1,8,64
local ROW_SPACING=60 -- Allow for the initial 44 x 1.34 large critical pop.
local damageScale=1.3
function NS.SetSideDamageScale(value)
  damageScale=math.max(.75,math.min(2,tonumber(value) or 1.3))
  for _,lane in pairs(lanes) do lane:SetScale(damageScale) end
end
local received,rendered=0,0
local samples={}
local function secret(v) return issecretvalue and issecretvalue(v) end
local function clear(lane)
  for _,row in ipairs(lane.rows) do row.active=false;row:Hide() end
end
function NS.ClearSideDamage(unit)
  samples[unit]=nil
  local lane=lanes[unit]
  if lane then clear(lane);lane:Hide() end
end
function NS.ConfigureSideDamage(active,resolve)
  enabled=active;resolver=resolve
  if enabled then
    local ok=pcall(eventFrame.RegisterEvent,eventFrame,"UNIT_COMBAT")
    enabled=ok
  else eventFrame:UnregisterEvent("UNIT_COMBAT") end
  if not enabled then for _,lane in pairs(lanes) do clear(lane);lane:Hide() end end
  return enabled
end
function NS.SideDamageStatus() return enabled,received,rendered end
local function display(unit,host,amount,critical,large,schoolMask)
  local lane=lanes[unit]
  if not lane then
    lane=CreateFrame("Frame",nil,host);lane.rows={};lane.nextRow=0
    lane:EnableMouse(false)
    if lane.SetIgnoreParentAlpha then lane:SetIgnoreParentAlpha(true) end
    lane:SetScript("OnUpdate",function(self,elapsed)
      if not enabled or not resolver or resolver(unit)~=self.host or not self.host:IsShown() then clear(self);self:Hide();return end
      local active=false
      for _,row in ipairs(self.rows) do
        if row.active then
          row.age=row.age+elapsed
          if row.age>=row.lifetime then row.active=false;row:Hide()
          else
            active=true
            row:ClearAllPoints();row:SetPoint("LEFT",self,"LEFT",row.age*22,(row.index-1)*ROW_SPACING+row.age*14)
            row:SetAlpha(math.min(1,(row.lifetime-row.age)/.4))
            row:SetScale(1+row.pop*math.max(0,1-row.age/.22))
          end
        end
      end
      if not active then self:Hide() end
    end)
    lanes[unit]=lane
  end
  if lane.host~=host then clear(lane);lane:SetParent(host);lane.host=host end
  lane:ClearAllPoints();lane:SetPoint("LEFT",host,"RIGHT",14,-8);lane:SetSize(190,1)
  lane:SetScale(damageScale)
  lane:SetFrameLevel(host:GetFrameLevel()+12)
  lane.nextRow=lane.nextRow%6+1
  local row=lane.rows[lane.nextRow]
  if not row then
    row=CreateFrame("Frame",nil,lane);row:SetSize(190,48);row:EnableMouse(false)
    row.text=row:CreateFontString(nil,"OVERLAY")
    -- A single left anchor lets long starred numbers grow to their natural width.
    row.text:SetPoint("LEFT",row,"LEFT",0,0);row.text:SetWordWrap(false);row.text:SetJustifyH("LEFT");row.text:SetShadowColor(0,0,0,1);row.text:SetShadowOffset(1,-1)
    row.index=lane.nextRow;lane.rows[lane.nextRow]=row
  end
  local bigCrit=critical and large
  local size=bigCrit and 44 or (critical and 36 or (large and 32 or 28))
  row.text:SetFont("Fonts\\FRIZQT__.TTF",size,bigCrit and "THICKOUTLINE" or "OUTLINE")
  -- Pass restricted damage directly to the font string.
  if bigCrit and not secret(amount) then
    row.text:SetText("*"..amount.."*")
  else
    row.text:SetText(amount)
  end
  local school=not secret(schoolMask) and schoolMask
  -- Highlight the outcome first. Ordinary hits retain their school colors.
  if bigCrit then row.text:SetTextColor(1,.04,.04)
  elseif critical then row.text:SetTextColor(1,.24,.20)
  elseif large then row.text:SetTextColor(.76,.40,1)
  elseif school==PHYSICAL then row.text:SetTextColor(1,.53,.08)
  elseif school==NATURE then row.text:SetTextColor(.30,1,.30)
  elseif school==ARCANE then row.text:SetTextColor(.34,.53,1)
  else row.text:SetTextColor(1,.97,.85) end
  row.pop=bigCrit and .34 or (critical and .28 or (large and .18 or .08))
  row.lifetime=(critical or large) and 1.65 or 1.35
  row:SetScale(1+row.pop)
  row.age=0;row.active=true;row:SetAlpha(1);row:ClearAllPoints()
  row:SetPoint("LEFT",lane,"LEFT",0,(row.index-1)*ROW_SPACING);row:Show();lane:Show();rendered=rendered+1
end
eventFrame:SetScript("OnEvent",function(_,event,unit,kind,flags,amount,schoolMask)
  if not enabled or secret(unit) or type(unit)~="string" or not unit:match("^nameplate%d+$") then return end
  received=received+1
  if secret(kind) or kind~="WOUND" then return end
  local host=resolver and resolver(unit)
  if not host or not host:IsShown() then return end
  if not secret(amount) and (type(amount)~="number" or amount<=0) then return end
  local critical=not secret(flags) and flags=="CRITICAL"
  -- Only public amounts may be classified. Restricted amounts still display.
  local large=false
  if not secret(amount) then
    local history=samples[unit]
    if history and history.count>=5 then large=amount>=history.average*1.75 end
    if not critical then
      if not history then samples[unit]={average=amount,count=1}
      else history.average=history.average*.8+amount*.2;history.count=history.count+1 end
    end
  end
  display(unit,host,amount,critical,large,schoolMask)
end)
function NS.TestSideDamage(unit,host)
  if not enabled or not host then return end
  display(unit,host,123,false,false,PHYSICAL)
  display(unit,host,88,false,false,NATURE)
  display(unit,host,222,false,false,ARCANE)
  display(unit,host,456,true,false,PHYSICAL)
  display(unit,host,350,false,true,PHYSICAL)
  display(unit,host,700,true,true,PHYSICAL)
end
