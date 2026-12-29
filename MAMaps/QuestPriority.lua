local _,M=...

-- MA draws above the whole canvas, including the game's quest buttons. A
-- higher level within the canvas cannot bring those buttons through it.
-- Leave room at their real positions without changing any foreign frame.
local goal="ShortestPathForeverGoalPinTemplate"
local templates={"QuestPinTemplate","QuestOfferPinTemplate","QuestHubPinTemplate",goal}
local hbd,loader
local cell=48
local function readable(v)
 if issecretvalue and issecretvalue(v) then return nil end
 if type(v)=="table" and issecrettable and issecrettable(v) then return nil end
 return v
end

-- Live quest points are per character and never go into saved atlas data.
local function read(fn,...)
 if type(fn)~="function" then return end
 local ok,value=pcall(fn,...)
 if ok then return readable(value) end
end

function M.FocusedQuest()
 return read(QuestMapFrame_GetFocusedQuestID)
end

function M.CharacterQuests(id,focus,request)
 local points,seen={},{}
 local log=C_QuestLog or {}
 local starts={}
 local function add(info,offer)
  if type(readable(info))~="table" then return end
  local q,x,y=readable(info.questID),readable(info.x),readable(info.y)
  if type(q)~="number" or q<=0 or seen[q] or (focus and focus>0 and focus~=q) then return end
  if type(x)~="number" or type(y)~="number" or not (x>0 and x<=1 and y>0 and y<=1) then return end
  local onQuest=read(log.IsOnQuest,q)
  local start=readable(info.isQuestStart)
  if start and onQuest==false then offer=true end
  if offer then
   if readable(info.inProgress) or readable(info.isHidden) or onQuest
       or read(log.IsQuestFlaggedCompleted,q) then return end
  elseif readable(info.isMapIndicatorQuest) or onQuest==false then return end
  local complete=not offer and read(log.IsComplete,q)
  local name=readable(info.questName) or read(log.GetTitleForQuestID,q)
  if type(name)~="string" or name=="" then name="Quest #"..q end
  local record={category="questMap",questID=q,uiMapID=id,x=x,y=y,name=name,
   symbol=offer and "!" or (complete and "?" or nil),
   detail=offer and "Available quest" or (complete and "Quest turn-in" or "Quest objective")}
  -- Some active quests have a start and a destination on the same map.
  -- Prefer the destination even when the giver appears first in the list.
  local point={record=record,x=x,y=y}
  if start and not offer then starts[q]=point;return end
  points[#points+1]=point
  seen[q]=true
 end
 local function collect(fn,offer)
  local list=read(fn,id)
  if type(list)=="table" then
   for _,info in ipairs(list) do pcall(add,info,offer) end
  end
 end
 collect(log.GetQuestsOnMap,false)
 for q,point in pairs(starts) do
  if not seen[q] then
   if not point.record.symbol then point.record.detail="Quest starting location" end
   points[#points+1]=point;seen[q]=true
  end
 end
 if C_QuestLine then
  if request then read(C_QuestLine.RequestQuestLinesForMap,id) end
  collect(C_QuestLine.GetAvailableQuestLines,true)
 end
 return points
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
 return true
end

local function mapQuest(self,icon,template)
 if icon.IsForbidden and icon:IsForbidden() then return end
 if template==goal and not readable(icon.stopQuests) then return end
 if icon.GetGlobalPosition and reserve(self,icon,icon:GetGlobalPosition()) then
  if template==goal then
   for _,q in ipairs(icon.stopQuests) do if readable(q) then self.marked[q]=true end end
  else
   local q=readable(icon.questID) or read(icon.GetQuestID,icon)
   if q then self.marked[q]=true end
  end
 end
end

local function mapQuests(self,map,template)
 for icon in map:EnumeratePinsByTemplate(template) do
  pcall(mapQuest,self,icon,template)
 end
end

local function questieQuests(self)
 if loader~=QuestieLoader then loader,hbd=QuestieLoader,nil end
 if not (hbd and hbd.EnumerateWorldMapIcons) and QuestieLoader and QuestieLoader.ImportModule then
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
   local ok,visible=pcall(reserve,self,icon,data.layerX,data.layerY)
   if ok and visible then
    local info=readable(icon.data)
    local q=type(info)=="table" and readable(info.Id)
    if q then self.marked[q]=true end
   end
  end
 end
end

function M.PrioritizeQuests(self,map,refresh,elapsed,scale)
 if M.visibleCount==0 then M.questHidden,M.questFallback=0,0;return end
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
 self.marked=self.marked or {}
 for q in pairs(self.marked) do self.marked[q]=nil end
 -- Isolate optional providers so a missing or unavailable one never breaks
 -- map rendering or leaves its old locations blocked.
 if map.EnumeratePinsByTemplate then
  for _,template in ipairs(templates) do pcall(mapQuests,self,map,template) end
 end
 pcall(questieQuests,self)
 local hidden,fallback=0,0
 for i=1,M.visibleCount do
  local pin=self.pins[i]
  local q=pin.record.questID
  if pin.questOverlap or (q and self.marked[q]) then
   hidden=hidden+1
   if pin:IsShown() then pin:Hide() end
   pin.questOverlap=nil
  else
   if q then fallback=fallback+1 end
   if not pin:IsShown() then pin:Show() end
  end
 end
 M.questHidden,M.questFallback=hidden,fallback
end
