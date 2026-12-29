local _, M = ...
-- Split native exploration pieces without stretching the padded texture edges.
function M.Tiles(key, files, tileW, tileH)
 local w,h,x,y=key:match("^(%d+):(%d+):(%d+):(%d+)$")
 if not w then return {} end
 w,h,x,y=tonumber(w),tonumber(h),tonumber(x),tonumber(y)
 local ids={};for id in files:gmatch("%d+") do ids[#ids+1]=tonumber(id) end
 local result={};local cols=math.ceil(w/tileW)
 for row=0,math.ceil(h/tileH)-1 do for col=0,cols-1 do
  local width,height=math.min(tileW,w-col*tileW),math.min(tileH,h-row*tileH)
  local fw,fh=16,16
  while fw<width do fw=fw*2 end;while fh<height do fh=fh*2 end
  local id=ids[row*cols+col+1]
  if id then result[#result+1]={id=id,x=x+col*tileW,y=y+row*tileH,w=width,h=height,u=width/fw,v=height/fh} end
 end end
 return result
end

-- Read map geometry only from our own update loop. Never attach a provider,
-- register pins or change the scroll container's zoom table.
function M.Paused()
 if InCombatLockdown and InCombatLockdown() then return "combat" end
 local manager=EditModeManagerFrame
 if manager then
  if manager.IsEditModeActive then
   if manager:IsEditModeActive() then return "Edit Mode" end
  elseif manager:IsShown() then return "Edit Mode" end
 end
end

local function view(map)
 local paused=M.Paused()
 if paused then return nil,paused end
 if not map or not map:IsVisible() then return nil,"world map closed" end
 if not map:GetMapID() then return nil,"waiting for map ID" end
 local viewport=map:GetCanvasContainer()
 local canvas=viewport and map:GetCanvas()
 if not canvas then return nil,"waiting for map canvas" end
 return viewport,canvas
end

-- Only terrain and exploration art require Blizzard's zoom table. Pins
-- and controls can draw as soon as the canvas has usable geometry.
local function hasZoom(viewport)
 return viewport and type(viewport.zoomLevels)=="table" and #viewport.zoomLevels>0
end
function M.MapReady(map)
 local viewport=view(map)
 return hasZoom(viewport)
end

local function renderReveal(self,id,layerIndex)
 M.revealAvailable=false
 for _,t in ipairs(self.textures) do t:Hide() end
 if layerIndex~=1 or not M.db or not M.db.reveal then return end
 -- HFWM handles exploration art itself; avoid painted tiles above terrain.
 if M.TerrainAddon and M.TerrainAddon() then return end
 local art=C_Map.GetMapArtID(id)
 local pieces=M.MapReveal[art]
 M.revealAvailable=pieces~=nil
 if not pieces then return end
 local layers=C_Map.GetMapArtLayers(id)
 -- The dataset is the surface layer, never an interior/floor overlay.
 if not layers or not layers[1] then return end
 local layer=layers[1]
 local explored={}
 for _,e in ipairs(C_MapExplorationInfo.GetExploredMapTextures(id) or {}) do
  explored[e.textureWidth..":"..e.textureHeight..":"..e.offsetX..":"..e.offsetY]=true
 end
 local count=0
 for key,files in pairs(pieces) do if not explored[key] then
  for _,tile in ipairs(M.Tiles(key,files,layer.tileWidth or 256,layer.tileHeight or 256)) do
   count=count+1
   local t=self.textures[count]
   if not t then
    t=self:CreateTexture(nil,"ARTWORK",nil,-1);self.textures[count]=t
   end
   t:ClearAllPoints();t:SetPoint("TOPLEFT",self,"TOPLEFT",tile.x,-tile.y)
   t:SetSize(tile.w,tile.h);t:SetTexCoord(0,tile.u,0,tile.v)
   t:SetTexture(tile.id,nil,nil,"TRILINEAR")
   if M.db.tint then t:SetVertexColor(.73,.80,.92) else t:SetVertexColor(1,1,1) end
   t:Show()
  end
 end end
end

-- TravelIcons.tga contains four opaque 64px tiles. Use the boarding name
-- since the dataset shares the same description for ships and zeppelins.
local travelTiles={
 ["boat boarding point"]={0,"B"},
 ["zeppelin boarding point"]={1,"Z"},
 ["Deeprun Tram"]={3,"T"},
}
local liftTile={2,"L"}
local function setTravelIcon(pin,record)
 local tile=travelTiles[record.name] or liftTile
 -- A readable initial under the image also covers a missing media file.
 if not pin.travelLabel then
  pin.travelLabel=pin:CreateFontString(nil,"BORDER","GameFontNormalSmall")
  pin.travelLabel:SetPoint("CENTER")
  pin.travelLabel:SetTextColor(.03,.07,.14)
 end
 pin.travelLabel:SetText(tile[2])
 pin.travelLabel:Show()
 pin.icon:SetTexture("Interface\\AddOns\\MAMaps\\TravelIcons.tga")
 local x=tile[1]*64
 pin.icon:SetTexCoord((x+1)/256,(x+63)/256,1/64,63/64)
end

local pinPriority={questMap=7,quest=5,dungeon=3}
local function setService(self,point)
 self.record=point.record
 local c=M.categoryByKey[self.record.category]
 local dungeon=self.record.category=="dungeon"
 local size=M.db.pinSize+(dungeon and 2 or 0)
 self:SetSize(size,size)
 self:SetFrameLevel(M.provider.layer:GetFrameLevel()+(pinPriority[self.record.category] or 1))
 if not self.icon then
  self.shadow=self:CreateTexture(nil,"BACKGROUND");self.shadow:SetTexture("Interface\\Buttons\\WHITE8X8");self.shadow:SetVertexColor(.02,.02,.04,.95)
  self.shadow:SetPoint("TOPLEFT",-2,2);self.shadow:SetPoint("BOTTOMRIGHT",2,-2)
  self.rim=self:CreateTexture(nil,"BORDER");self.rim:SetAllPoints();self.rim:SetTexture("Interface\\Buttons\\WHITE8X8")
  self.icon=self:CreateTexture(nil,"ARTWORK");self.icon:SetPoint("TOPLEFT",2,-2);self.icon:SetPoint("BOTTOMRIGHT",-2,2)
  self:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square","ADD")
 end
 self.rim:SetVertexColor(unpack(c.color))
 if self.questSymbol then self.questSymbol:Hide() end
 self.icon:Show()
 if self.record.symbol then
  if not self.questSymbol then
   self.questSymbol=self:CreateFontString(nil,"OVERLAY","GameFontNormal")
   self.questSymbol:SetPoint("CENTER",0,0)
   self.questSymbol:SetTextColor(1,.88,.2)
  end
  self.questSymbol:SetFont(STANDARD_TEXT_FONT,size-3,"OUTLINE")
  self.questSymbol:SetText(self.record.symbol)
  self.questSymbol:Show()
  self.icon:Hide()
  self.rim:SetVertexColor(.19,.11,.05)
  if self.travelLabel then self.travelLabel:Hide() end
 elseif self.record.category=="travel" then
  setTravelIcon(self,self.record)
 else
  -- Pins are pooled. Restore the normal crop after displaying a travel tile.
  if self.travelLabel then self.travelLabel:Hide() end
  self.icon:SetTexture("Interface\\Icons\\"..c.icon)
  self.icon:SetTexCoord(.08,.92,.08,.92)
 end
end

local function enterPin(self)
 M.ServiceTooltip(self.record,self)
end
local function leavePin(self)
 if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
end
local function clickPin(self,button)
 if M.Paused() then return end
 if button=="RightButton" then M.TogglePanel() else M.ShowService(self.record) end
end

local function clipToViewport(viewport,level)
 local clip=CreateFrame("Frame",nil,M.root)
 clip:SetAllPoints(viewport)
 clip:SetClipsChildren(true)
 clip:EnableMouse(false)
 clip:SetFrameLevel(level)
 return clip
end

-- A full-screen map can render its entire canvas as a single surface.
-- Frame levels inside that surface cannot order an independent overlay.
local order={"BACKGROUND","LOW","MEDIUM","HIGH","DIALOG","FULLSCREEN","FULLSCREEN_DIALOG"}
local ranks={}
for index,name in ipairs(order) do ranks[name]=index end
local function rank(frame)
 return frame and frame.GetFrameStrata and ranks[frame:GetFrameStrata()] or 0
end
local function syncLayers(self,map,viewport,canvas)
 local index=math.max(3,rank(map),rank(viewport),rank(canvas),rank(HFWMForeverOverlay))
 local strata=order[math.min(index+1,#order)]
 if self.strata~=strata then
  self.strata=strata
  M.root:SetFrameStrata(strata)
  self.pinClip:SetFrameStrata(strata)
  self.layer:SetFrameStrata(strata)
  M.mapButton:SetFrameStrata(strata)
  M.panel:SetFrameStrata(strata)
  if M.locations then M.locations:SetFrameStrata(strata) end
  if M.serviceDetails then M.serviceDetails:SetFrameStrata(strata) end
 end
 -- Keep the optional exploration art at the original map depth.
 local artStrata=map:GetFrameStrata()
 local artLevel=canvas:GetFrameLevel()+1
 if self.artStrata~=artStrata or self.artLevel~=artLevel then
  self.artStrata,self.artLevel=artStrata,artLevel
  self.artClip:SetFrameStrata(artStrata)
  self.artClip:SetFrameLevel(artLevel)
 end
 if self.viewport~=viewport then
  self.viewport=viewport
  for _,clip in ipairs({self.artClip,self.pinClip}) do
   clip:ClearAllPoints();clip:SetAllPoints(viewport)
  end
  M.dirty=true
 end
end

local function createOverlay(map,viewport,canvas)
 local root=CreateFrame("Frame",nil,UIParent)
 M.root=root
 root:Hide()
 root:EnableMouse(false)
 root:SetAllPoints(map)
 local self={pins={},viewport=viewport}
 M.provider=self
 -- Separate clipped layers keep the exploration tiles below the service buttons.
 local level=canvas:GetFrameLevel()
 self.artClip=clipToViewport(viewport,level+1)
 self.reveal=CreateFrame("Frame",nil,self.artClip,"MAMapsRevealPinTemplate")
 self.reveal.textures={}
 self.pinClip=clipToViewport(viewport,20)
 self.layer=CreateFrame("Frame",nil,self.pinClip)
 self.layer:EnableMouse(false)
 M.BuildUI()
end

local function refreshServices(self,id)
 if self.cachedMap~=id or self.cachedRecords~=M.records then
  self.projected={};self.cachedMap=id;self.cachedRecords=M.records
  local info=C_Map.GetMapInfo(id);local broad=info and info.mapType<=2
  local function add(r)
   if broad and r.category~="dungeon" and r.category~="flight" and r.category~="travel" and r.category~="portal" then return end
   local ok,x,y=pcall(M.Project,r,id,broad)
   if ok and x and y then self.projected[#self.projected+1]={record=r,x=x,y=y} end
  end
  for _,r in ipairs(M.TravelPoints) do add(r) end
  for _,r in ipairs(M.entrances) do add(r) end
  for _,r in ipairs(M.records) do
   -- Keep database-only flight masters too, deduplicating known bundled stations.
   if r.category=="flight" then
    local ok,x,y=pcall(M.Project,r,id);local duplicate=false
    if ok and x then for _,p in ipairs(self.projected) do
     if p.record.category=="flight" and math.abs(x-p.x)<.004 and math.abs(y-p.y)<.004 then duplicate=true;break end
    end end
    if not duplicate then add(r) end
   else add(r) end
  end
  table.sort(self.projected,function(a,b) return a.record.name<b.record.name end)
  self.atlasCount=#self.projected
 end
 -- Reuse the expensive atlas projection when only the quest log changes.
 for i=#self.projected,self.atlasCount+1,-1 do self.projected[i]=nil end
 for _,point in ipairs(self.questPoints) do self.projected[#self.projected+1]=point end
 local count,dungeons=0,0
 for _,point in ipairs(self.projected) do
  if M.Matches(point.record) then
   count=count+1
   if point.record.category=="dungeon" then dungeons=dungeons+1 end
   local pin=self.pins[count]
   if not pin then
    pin=CreateFrame("Button",nil,self.layer,"MAMapsServicePinTemplate")
    self.pins[count]=pin
    pin:RegisterForClicks("LeftButtonUp","RightButtonUp")
    pin:SetScript("OnEnter",enterPin)
    pin:SetScript("OnLeave",leavePin)
    pin:SetScript("OnHide",leavePin)
    pin:SetScript("OnClick",clickPin)
   end
   if pin.record~=point.record then leavePin(pin) end
   setService(pin,point)
   pin.x,pin.y=point.x,point.y
   -- PrioritizeQuests sets visibility after positioning every matching pin.
  end
 end
 for i=count+1,#self.pins do self.pins[i]:Hide();self.pins[i].record=nil end
 M.visibleCount=count
 M.visibleEntrances=dungeons
end

function M.HideOverlay()
 if not M.root or not M.root:IsShown() then return end
 M.root:Hide()
 M.panel:Hide()
 if M.locations then M.locations:Hide() end
 if M.serviceDetails then M.serviceDetails:Hide() end
 M.dirty=true
end

-- Scroll offsets are in unscaled canvas units. Move the parent on pan and
-- recompute button centers only when the scale, dimensions or records change.
local function layout(self,w,h,scale,x,y,refresh)
 local width,height=w*scale,h*scale
 if refresh or self.width~=width or self.height~=height or self.scale~=scale then
  self.width,self.height,self.scale=width,height,scale
  self.reveal:SetSize(w,h)
  self.reveal:SetScale(scale)
  self.layer:SetSize(width,height)
  for i=1,M.visibleCount do
   local pin=self.pins[i]
   pin:ClearAllPoints()
   pin:SetPoint("CENTER",self.layer,"TOPLEFT",pin.x*width,-pin.y*height)
  end
  refresh=true
 end
 if refresh or self.x~=x or self.y~=y then
  self.x,self.y=x,y
  self.reveal:ClearAllPoints()
  self.reveal:SetPoint("TOPLEFT",self.artClip,"TOPLEFT",-x,y)
  self.layer:ClearAllPoints()
  self.layer:SetPoint("TOPLEFT",self.pinClip,"TOPLEFT",-x*scale,y*scale)
 end
end

-- A character's first quest update can arrive after the map opens.
-- Coalesce log events and retry once after opening even if no event fires.
local function updateQuests(self,id,opening,elapsed)
 if opening then
  self.retryQuests=2
 elseif self.retryQuests then
  self.retryQuests=self.retryQuests-(elapsed or 0)
  if self.retryQuests<=0 then self.retryQuests=nil;M.questDirty=true end
 end
 self.focusWait=(self.focusWait or 0)-(elapsed or 0)
 if M.db.categories.questMap and (opening or M.questDirty or self.focusWait<=0) then
  self.focusWait=.2
  local focus=M.FocusedQuest()
  if self.questFocus~=focus then self.questFocus=focus;M.questDirty=true end
 end
 if not opening and not M.questDirty then return false end
 M.questDirty=nil
 local points={}
 local info=C_Map.GetMapInfo(id)
 if M.db.categories.questMap and info and info.mapType>2 then
  points=M.CharacterQuests(id,self.questFocus,opening or not self.questsEnabled)
 end
 self.questsEnabled=M.db.categories.questMap
 local old=self.questPoints
 if not opening and old and #points==#old then
  local same=true
  for i,p in ipairs(points) do
   local r,s=p.record,old[i].record
   if r.questID~=s.questID or r.name~=s.name or r.detail~=s.detail or r.x~=s.x or r.y~=s.y then
    same=false;break
   end
  end
  if same then return false end
 end
 self.questPoints=points
 return true
end

function M.PollMap(_,elapsed)
 local map=WorldMapFrame
 local viewport,canvas=view(map)
 if not viewport then M.pauseReason=canvas;M.HideOverlay();return end
 local zoomReady=hasZoom(viewport)
 local scale=zoomReady and map:GetCanvasScale() or canvas:GetScale()
 local w,h=canvas:GetWidth(),canvas:GetHeight()
 if not scale or scale<=0 or w<=0 or h<=0 then
  M.pauseReason="waiting for canvas size";M.HideOverlay();return
 end
 M.pauseReason=nil
 if not M.root then createOverlay(map,viewport,canvas) end
 local self=M.provider
 syncLayers(self,map,viewport,canvas)
 local id=map:GetMapID()
 local layer
 if zoomReady then
  -- HD terrain owns the art when present. Its layer number never
  -- determines whether the independent service pins can be displayed.
  if HFWMForeverOverlay or not M.db.reveal then layer=0
  else layer=viewport:GetCurrentLayerIndex() end
 end
 local opening=not M.root:IsShown() or self.id~=id or self.mapLayer~=layer
 local refresh=M.dirty or opening
 local questsChanged=updateQuests(self,id,opening,elapsed)
 if refresh then
  if self.id and self.id~=id then
   if M.locations then M.locations:Hide() end
   if M.serviceDetails then M.serviceDetails:Hide() end
  end
  M.dirty=false
  self.id,self.mapLayer=id,layer
  M.QueueTerrainSetup()
  renderReveal(self.reveal,id,layer)
 end
 refresh=refresh or questsChanged
 if refresh then
  refreshServices(self,id)
  M.UpdateStatus()
 end
 local viewportScale=viewport:GetEffectiveScale()
 local frameScale=viewportScale/UIParent:GetEffectiveScale()
 if self.frameScale~=frameScale then M.root:SetScale(frameScale);self.frameScale=frameScale end
 local alpha=map:GetGlobalAlpha()
 if self.alpha~=alpha then self.reveal:SetAlpha(alpha);self.alpha=alpha end
 layout(self,w,h,scale,viewport:GetHorizontalScroll(),viewport:GetVerticalScroll(),refresh)
 local previousHidden=M.questHidden
 M.PrioritizeQuests(self,map,refresh,elapsed,viewportScale)
 if not M.root:IsShown() then M.root:Show() end
 if refresh or M.lastLayer~=self.strata or previousHidden~=M.questHidden then
  M.lastLayer=self.strata
  M.lastView=string.format("map %d, pins %d, entrances %d, layer %s%s%s",
    id,M.visibleCount,M.visibleEntrances,self.strata,
    M.search and M.search~="" and ", search active" or "",
    M.db.categories.dungeon and "" or ", dungeon filter off")
  if M.questHidden>0 then M.lastView=M.lastView..", "..M.questHidden.." hidden for quests" end
 end
 if M.openPending then M.openPending=nil;M.panel:Show() end
end

function M.Refresh()
 M.dirty=true
 if M.UpdateStatus then M.UpdateStatus() end
end

function M.Waypoint(record,currentMap)
 local map=record.uiMapID or currentMap
 if not record.uiMapID then
  local resolved=C_Map.GetMapPosFromWorldPos(record.map,CreateVector2D(record.x,record.y))
  map=resolved or currentMap
 end
 local x,y=M.Project(record,map)
 if not x then print("|cffcfa8ffMA Maps:|r No usable waypoint for this location.");return end
 if TomTom and TomTom.AddWaypoint then
  TomTom:AddWaypoint(map,x,y,{title=record.name,persistent=false,minimap=true,world=true})
 elseif C_Map.SetUserWaypoint and UiMapPoint and (not C_Map.CanSetUserWaypointOnMap or C_Map.CanSetUserWaypointOnMap(map)) then
  C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(map,x,y))
  if C_SuperTrack then C_SuperTrack.SetSuperTrackedUserWaypoint(true) end
 else
  print(string.format("|cffcfa8ffMA Maps:|r %s — %.1f, %.1f. Install TomTom for waypoint navigation.",record.name,x*100,y*100));return
 end
 print("|cffcfa8ffMA Maps:|r Waypoint set: "..record.name)
end
