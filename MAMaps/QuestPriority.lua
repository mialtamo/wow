local _,M=...

-- MA draws above the whole canvas, including the game's quest buttons. A
-- higher level within the canvas cannot bring those buttons through it.
-- Leave room at their real positions without changing any foreign frame.
local goal="ShortestPathForeverGoalPinTemplate"
local templates={"QuestPinTemplate","QuestOfferPinTemplate","QuestHubPinTemplate",goal}
local hbd
local cell=48
local function readable(v)
 if issecretvalue and issecretvalue(v) then return nil end
 return v
end

-- Bucket MA buttons by horizontal position. A quest only needs to check
-- nearby columns, even on a city map with hundreds of service buttons.
local function indexPins(self)
 local columns=self.questColumns or {}
 self.questColumns=columns
 for k in pairs(columns) do columns[k]=nil end
 for i=1,M.visibleCount do
  local pin=self.pins[i]
  pin.mapX,pin.mapY=pin.x*self.width,pin.y*self.height
  pin.radius=pin:GetWidth()/2+2 -- include the outer shadow
  local col=math.floor(pin.mapX/cell)
  pin.columnNext=columns[col]
  columns[col]=pin
 end
end

local function reserve(self,icon,x,y)
 x,y=readable(x),readable(y)
 if type(x)~="number" or type(y)~="number" or not (x>=0 and x<=1 and y>=0 and y<=1) then return end
 if not readable(icon:IsVisible()) or (icon.GetEffectiveAlpha and readable(icon:GetEffectiveAlpha())==0) then return end
 local scale=readable(icon:GetEffectiveScale())
 local w,h=readable(icon:GetWidth()),readable(icon:GetHeight())
 if not scale or not w or not h or scale<=0 or w<=0 or h<=0 then return end
 local factor=scale/(2*self.questScale)
 local halfW,halfH=w*factor,h*factor
 x,y=x*self.width,y*self.height
 local reach=halfW+M.db.pinSize/2+3 -- dungeon markers are two units wider
 for col=math.floor(math.max(0,x-reach)/cell),math.floor(math.min(self.width,x+reach)/cell) do
  local pin=self.questColumns[col]
  while pin do
   if math.abs(x-pin.mapX)<halfW+pin.radius and math.abs(y-pin.mapY)<halfH+pin.radius then
    pin.questOverlap=true
   end
   pin=pin.columnNext
  end
 end
end

local function mapQuest(self,icon,template)
 if icon.IsForbidden and icon:IsForbidden() then return end
 if template==goal and not readable(icon.stopQuests) then return end
 if icon.GetGlobalPosition then reserve(self,icon,icon:GetGlobalPosition()) end
end

local function mapQuests(self,map,template)
 for icon in map:EnumeratePinsByTemplate(template) do
  pcall(mapQuest,self,icon,template)
 end
end

local function questieQuests(self)
 if not hbd and QuestieLoader and QuestieLoader.ImportModule then
  hbd=QuestieLoader:ImportModule("HBDPins")
 end
 if not (hbd and hbd.EnumerateWorldMapIcons and hbd.EnumerateRegisteredWorldMapIcons) then return end
 -- Only iterate buttons placed on this map. Their registration holds the
 -- projected coordinates, including Questie's zone transformations.
 local _,registrations=hbd.EnumerateRegisteredWorldMapIcons()
 if type(registrations)~="table" then return end
 for icon in hbd.EnumerateWorldMapIcons() do
  local data=registrations[icon]
  if data and not (icon.IsForbidden and icon:IsForbidden()) and not icon.isManualIcon and not icon.hidden then
   pcall(reserve,self,icon,data.layerX,data.layerY)
  end
 end
end

function M.PrioritizeQuests(self,map,refresh,elapsed,scale)
 if M.visibleCount==0 then M.questHidden=0;return end
 -- Providers also add and remove icons after the map has finished opening.
 -- Check on redraw and zoom, then five times a second on a stationary map.
 if refresh or self.questWidth~=self.width or self.questHeight~=self.height or self.questScale~=scale then
  self.questWidth,self.questHeight,self.questScale=self.width,self.height,scale
  indexPins(self)
 elseif elapsed then
  self.questWait=(self.questWait or 0)-elapsed
  if self.questWait>0 then return end
 end
 self.questWait=.2
 -- Isolate optional providers so a missing or unavailable one never breaks
 -- map rendering or leaves its old locations blocked.
 if map.EnumeratePinsByTemplate then
  for _,template in ipairs(templates) do pcall(mapQuests,self,map,template) end
 end
 pcall(questieQuests,self)
 local hidden=0
 for i=1,M.visibleCount do
  local pin=self.pins[i]
  if pin.questOverlap then
   hidden=hidden+1
   if pin:IsShown() then pin:Hide() end
   pin.questOverlap=nil
  elseif not pin:IsShown() then pin:Show() end
 end
 M.questHidden=hidden
end
