local _,M=...
local function text(parent,size,color)
 local f=parent:CreateFontString(nil,"OVERLAY")
 f:SetFont(STANDARD_TEXT_FONT,size,"OUTLINE");f:SetTextColor(unpack(color or {1,.85,.5}));f:SetJustifyH("LEFT")
 return f
end
local function skin(f)
 f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",tile=false,edgeSize=14,insets={left=3,right=3,top=3,bottom=3}})
 f:SetBackdropColor(.07,.055,.12,.97);f:SetBackdropBorderColor(.85,.69,.39,1)
 local top=f:CreateTexture(nil,"ARTWORK");top:SetTexture("Interface\\Buttons\\WHITE8X8");top:SetVertexColor(.32,.2,.46,.8)
 top:SetPoint("TOPLEFT",5,-5);top:SetPoint("TOPRIGHT",-5,-5);top:SetHeight(39)
end
local function button(parent,label,w,h,fn)
 local b=CreateFrame("Button",nil,parent,"BackdropTemplate");b:SetSize(w,h)
 b:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=10})
 b:SetBackdropColor(.23,.15,.34,1);b:SetBackdropBorderColor(.78,.64,.4,1)
 b.label=text(b,12);b.label:SetPoint("CENTER");b.label:SetText(label)
 b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square","ADD");b:SetScript("OnClick",fn)
 return b
end
local function check(parent,label,y,get,set)
 local b=CreateFrame("CheckButton",nil,parent,"UICheckButtonTemplate");b:SetSize(24,24);b:SetPoint("TOPLEFT",14,y)
 local t=text(b,12,{.94,.92,1});t:SetPoint("LEFT",b,"RIGHT",4,0);t:SetText(label)
 b:SetChecked(get());b:SetScript("OnClick",function(self) set(self:GetChecked() and true or false);M.Refresh() end)
 return b
end

function M.BuildUI()
 local p=CreateFrame("Frame","MAMapsOptions",M.root,"BackdropTemplate")
 M.panel=p;p:SetSize(318,600);p:SetPoint("TOPRIGHT",M.root,"TOPRIGHT",-16,-40)
 p:SetFrameStrata("DIALOG");p:SetFrameLevel(500);p:EnableMouse(true);p:Hide();skin(p)
 local title=text(p,20);title:SetPoint("TOPLEFT",16,-15);title:SetText("MA MAPS")
 local close=button(p,"X",25,25,function()p:Hide()end);close:SetPoint("TOPRIGHT",-10,-10)
 local sub=text(p,11,{.75,.68,.88});sub:SetPoint("TOPLEFT",16,-49);sub:SetText("EXPLORE  /  FIND  /  TRAVEL")
 local scroll=CreateFrame("ScrollFrame","MAMapsOptionsScroll",p,"UIPanelScrollFrameTemplate")
 scroll:SetPoint("TOPLEFT",5,-68);scroll:SetPoint("BOTTOMRIGHT",-29,62)
 local content=CreateFrame("Frame",nil,scroll);content:SetSize(280,680);scroll:SetScrollChild(content)
 p:SetScript("OnShow",function() p:SetHeight(math.min(600,UIParent:GetHeight()-85));M.UpdateStatus() end)
 check(content,"Reveal unexplored map",-2,function()return M.db.reveal end,function(v)M.db.reveal=v end)
 check(content,"Tint unexplored areas",-30,function()return M.db.tint end,function(v)M.db.tint=v end)
 check(content,"Show both factions",-58,function()return M.db.allFactions end,function(v)M.db.allFactions=v end)
 local search=CreateFrame("EditBox",nil,content,"InputBoxTemplate");search:SetSize(215,25);search:SetPoint("TOPLEFT",20,-98);search:SetAutoFocus(false);search:SetMaxLetters(80)
 search:SetText(M.search or "")
 search:SetScript("OnEscapePressed",function(self)self:ClearFocus()end)
 search:SetScript("OnEnterPressed",function(self)self:ClearFocus()end)
 search:SetScript("OnTextChanged",function(self) M.search=self:GetText();M.Refresh() end)
 local hint=text(content,10,{.7,.67,.78});hint:SetPoint("BOTTOMLEFT",search,"TOPLEFT",0,2);hint:SetText("Search NPC, trainer type or item sold")
 local clear=button(content,"X",24,24,function()search:SetText("");search:ClearFocus()end);clear:SetPoint("LEFT",search,"RIGHT",4,0)
 local terrain=button(content,"Terrain HD / standard",245,28,function()M.TerrainCommand("toggle")end)
 terrain:SetPoint("TOPLEFT",16,-134)
 local terrainOptions=button(content,"Terrain settings",245,28,function()M.TerrainCommand("")end)
 terrainOptions:SetPoint("TOPLEFT",16,-166)
 local y=-204
 for _,category in ipairs(M.categories) do
  local c=category
  local b=check(content,c.name,y,function()return M.db.categories[c.key] end,function(v)M.db.categories[c.key]=v;if c.key=="questMap" then M.questDirty=true end end)
  -- Small category swatches make the list a visual legend for the map pins.
  local dot=b:CreateTexture(nil,"OVERLAY");dot:SetTexture("Interface\\Buttons\\WHITE8X8");dot:SetSize(3,19);dot:SetPoint("RIGHT",b,"LEFT",-3,0);dot:SetVertexColor(unpack(c.color))
  y=y-28
 end
 local browse=button(content,"Browse this map",245,28,function()
  local records={}
  for _,point in ipairs(M.provider.projected or {}) do if M.Matches(point.record) then records[#records+1]=point.record end end
  M.ShowLocations({records=records})
 end);browse:SetPoint("TOPLEFT",16,y-8);y=y-36
 local size=button(content,"",245,28,function(self)
  M.db.pinSize=M.db.pinSize==16 and 20 or M.db.pinSize==20 and 24 or M.db.pinSize==24 and 30 or 16
  self.label:SetText("Marker size: "..M.db.pinSize);M.Refresh()
 end);size:SetPoint("TOPLEFT",16,y-8);size.label:SetText("Marker size: "..M.db.pinSize)
 y=y-38
 local zoom=text(content,11,{.75,.8,1});zoom:SetPoint("TOPLEFT",16,y-5)
 zoom:SetText("Extra zoom is in Terrain settings (HFWM).")
 local note=text(content,11,{.72,.7,.8});note:SetPoint("TOPLEFT",16,y-46);note:SetWidth(250);note:SetText("MA fills gaps using this character's quest data. All-level quest givers require QuestieDB. Zoom in or use Browse this map for covered pins.")
 content:SetHeight(-y+110)
 M.statusText=text(p,10,{.75,.73,.85});M.statusText:SetPoint("BOTTOMLEFT",16,12);M.statusText:SetWidth(282);M.statusText:SetHeight(42);M.statusText:SetJustifyV("TOP")
 local toggle=button(M.root,"MA Maps",95,25,M.TogglePanel)
 toggle:SetPoint("TOPRIGHT",M.provider.pinClip,"TOPRIGHT",-52,-8)
 toggle:SetFrameLevel(100)
 toggle:SetScript("OnEnter",function(self)GameTooltip:SetOwner(self,"ANCHOR_TOP");GameTooltip:SetText("MA Maps");GameTooltip:AddLine("Map reveal, service filters and travel waypoints",1,1,1);GameTooltip:Show()end)
 toggle:SetScript("OnLeave",function()GameTooltip:Hide()end)
 M.mapButton=toggle
end

function M.UpdateStatus()
 if M.statusText then M.statusText:SetText((M.status or "").."\n"..(M.visibleCount or 0).." matching locations · Reveal "..(M.revealAvailable and "available" or "not available on this map")) end
end
function M.TogglePanel()
 if not M.root or not M.root:IsShown() or M.Paused() then
  M.openPending=true
  print("MA Maps: Open the world map outside combat and Edit Mode to show settings.")
  return
 end
 M.panel:SetShown(not M.panel:IsShown())
end

function M.ShowLocations(group)
 if not M.locations then
  local p=CreateFrame("Frame","MAMapsLocations",M.root,"BackdropTemplate");M.locations=p
  p:SetSize(355,360);p:SetPoint("CENTER",M.root,"CENTER");p:SetFrameStrata(M.provider.strata);p:SetFrameLevel(510);p:EnableMouse(true);skin(p)
  local title=text(p,17);title:SetPoint("TOPLEFT",15,-15);title:SetText("CHOOSE A LOCATION")
  local close=button(p,"X",25,25,function()p:Hide()end);close:SetPoint("TOPRIGHT",-10,-10)
  local s=CreateFrame("ScrollFrame","MAMapsLocationsScroll",p,"UIPanelScrollFrameTemplate");s:SetPoint("TOPLEFT",12,-50);s:SetPoint("BOTTOMRIGHT",-31,18)
  p.content=CreateFrame("Frame",nil,s);p.content:SetWidth(303);s:SetScrollChild(p.content);p.scroll=s;p.rows={}
 end
 local p=M.locations
 for _,r in ipairs(p.rows) do r:Hide() end
 for i,record in ipairs(group.records) do
  local row=p.rows[i]
  if not row then
   row=button(p.content,"",298,46,function(self)p:Hide();M.ShowService(self.record)end)
   row.label:ClearAllPoints();row.label:SetPoint("TOPLEFT",10,-7);row.label:SetWidth(278);row.label:SetHeight(16)
   row.detail=text(row,10,{.8,.77,.88});row.detail:SetPoint("TOPLEFT",10,-26);row.detail:SetWidth(278);row.detail:SetHeight(14)
   p.rows[i]=row
  end
  row:SetPoint("TOPLEFT",0,-(i-1)*49);row.record=record;row.mapID=M.provider.id
  row.label:SetText(record.name);row.detail:SetText(record.detail or M.categoryByKey[record.category].name);row:Show()
 end
 p.content:SetHeight(math.max(1,#group.records*49));p.scroll:SetVerticalScroll(0);p:Show()
end

function M.ShowService(record)
 if not M.serviceDetails then
  local p=CreateFrame("Frame",nil,M.root,"BackdropTemplate");M.serviceDetails=p
  p:SetSize(390,420);p:SetPoint("CENTER");p:SetFrameStrata(M.provider.strata);p:SetFrameLevel(520);p:EnableMouse(true);skin(p)
  p.title=text(p,16);p.title:SetPoint("TOPLEFT",16,-15);p.title:SetWidth(330)
  button(p,"X",24,24,function()p:Hide()end):SetPoint("TOPRIGHT",-10,-10)
  local scroll=CreateFrame("ScrollFrame",nil,p,"UIPanelScrollFrameTemplate");p.scroll=scroll
  scroll:SetPoint("TOPLEFT",16,-55);scroll:SetPoint("BOTTOMRIGHT",-34,58)
  local content=CreateFrame("Frame",nil,scroll);content:SetWidth(330);scroll:SetScrollChild(content);p.content=content
  p.body=text(content,12,{.94,.92,1});p.body:SetPoint("TOPLEFT");p.body:SetWidth(325)
  button(p,"Set waypoint",150,30,function()M.Waypoint(p.record,M.provider.id)end):SetPoint("BOTTOM",0,16)
 end
 local p=M.serviceDetails;p.record=record;p.title:SetText(record.name)
 local lines={record.detail or M.categoryByKey[record.category].name,""}
 local stock=(M.vendorItems or {})[record.npcID]
 if record.category=="dungeon" or record.questID then
  lines[#lines+1]=M.EntranceLocation(record)
  lines[#lines+1]="Set a waypoint to navigate to this entrance."
 elseif stock and #stock>0 then
  lines[#lines+1]="KNOWN ITEMS SOLD ("..#stock..")"
  for _,item in ipairs(stock) do lines[#lines+1]=item.name end
  lines[#lines+1]="";lines[#lines+1]="Database inventory; availability may vary."
 else lines[#lines+1]="No vendor inventory recorded for this location." end
 p.body:SetText(table.concat(lines,"\n"));p.content:SetHeight(math.max(280,p.body:GetStringHeight()+20));p.scroll:SetVerticalScroll(0);p:Show()
end
