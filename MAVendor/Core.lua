local f=CreateFrame("Frame","MAVendorPanel",UIParent,"BackdropTemplate")
f:Hide()
f:SetSize(410,488)
f:SetFrameStrata("DIALOG")
f:SetClampedToScreen(true)
f:SetMovable(true)
f:EnableMouse(true)
f:RegisterForDrag("LeftButton")
f:SetScript("OnDragStart",f.StartMoving)
f:SetScript("OnDragStop",function(self) self:StopMovingOrSizing();self.moved=true end)
f:SetBackdrop({bgFile="Interface/Buttons/WHITE8X8",edgeFile="Interface/Tooltips/UI-Tooltip-Border",edgeSize=12})
f:SetBackdropColor(.075,.055,.11,.98)
f:SetBackdropBorderColor(.9,.72,.4)
local function label(parent,x,y,w,font)
 local t=parent:CreateFontString(nil,"OVERLAY",font or "GameFontHighlightSmall")
 t:SetPoint("TOPLEFT",x,-y);t:SetWidth(w);t:SetJustifyH("LEFT");t:SetWordWrap(false)
 return t
end
label(f,15,13,270,"GameFontNormalLarge"):SetText("MA Vendor")
local close=CreateFrame("Button",nil,f,"UIPanelCloseButton")
close:SetPoint("TOPRIGHT",-3,-3)
local strip=CreateFrame("Frame",nil,UIParent,"BackdropTemplate")
strip:Hide();strip:SetSize(330,34);strip:SetFrameStrata("DIALOG");strip:SetClampedToScreen(true)
strip:SetBackdrop({bgFile="Interface/Buttons/WHITE8X8"});strip:SetBackdropColor(.075,.055,.11,.98)
local search=CreateFrame("EditBox",nil,strip,"InputBoxTemplate")
search:SetSize(186,24);search:SetPoint("LEFT",12,0);search:SetAutoFocus(false)
search:SetScript("OnEscapePressed",search.ClearFocus)
search:SetScript("OnEnterPressed",search.ClearFocus)
local function button(x,y,w,text,fn)
 local b=CreateFrame("Button",nil,f,"UIPanelButtonTemplate")
 b:SetSize(w,24);b:SetPoint("TOPLEFT",x,-y);b:SetText(text);b:SetScript("OnClick",fn)
 return b
end
local hint=label(strip,17,11,175,"GameFontDisableSmall");hint:SetText("Search vendor items")
local clear=CreateFrame("Button",nil,strip,"UIPanelButtonTemplate")
clear:SetSize(25,24);clear:SetPoint("LEFT",202,0);clear:SetText("X")
clear:SetScript("OnClick",function()search:SetText("");search:ClearFocus();f:Hide()end)
local browse=CreateFrame("Button",nil,strip,"UIPanelButtonTemplate")
browse:SetSize(96,24);browse:SetPoint("RIGHT",-5,0);browse:SetText("Filter / Sort")
label(f,16,44,380):SetText("Hover for details. Click to find the original vendor slot.")
local rows,items={},{}
local offset,sort,filter=0,1,1
local sorts={"Vendor order","Name A-Z","Price low","Price high","Rarity high"}
local filters={"All items","In stock","Usable","Gear","Recipes","Consumables","Materials","Limited stock"}
local status=label(f,16,105,380,"GameFontNormalSmall")
local footer=label(f,94,459,220)
local function draw()
 offset=math.max(0,math.min(offset,#items-10))
 status:SetText(#items.." matches     |     Search by name, type or rarity")
 footer:SetText(#items==0 and "No matches" or ((offset+1).." - "..math.min(offset+10,#items).." of "..#items))
 for n,b in ipairs(rows) do
  local v=items[offset+n];b.item=v
  if v then
   b.icon:SetTexture(v.texture or 134400)
   b.title:SetText(v.name..(v.qty>1 and " x"..v.qty or ""))
   local c=ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[v.q]
   if c then b.title:SetTextColor(c.r,c.g,c.b) else b.title:SetTextColor(1,1,1) end
   b.info:SetText("Page "..math.ceil(v.i/(MERCHANT_ITEMS_PER_PAGE or 10)).."  "..(v.stock>=0 and v.stock.." left  " or "")..v.kind)
   b.cost:SetText((v.price>0 and GetCoinTextureString(v.price) or "")..(v.extra and (v.price>0 and " +" or "Other cost") or (v.price==0 and "Free" or "")))
   b:SetAlpha(v.stock==0 and .5 or 1);b:Show()
   if b:IsMouseOver() then b:GetScript("OnEnter")(b) end
  else b:Hide() end
 end
end
for n=1,10 do
 local b=CreateFrame("Button",nil,f);rows[n]=b
 b:SetSize(382,31);b:SetPoint("TOPLEFT",14,-125-(n-1)*32)
 local bg=b:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints();bg:SetColorTexture(.38,.28,.52,n%2==1 and .38 or .16)
 b:SetHighlightTexture("Interface/QuestFrame/UI-QuestTitleHighlight","ADD")
 b.icon=b:CreateTexture(nil,"ARTWORK");b.icon:SetSize(27,27);b.icon:SetPoint("LEFT",3,0)
 b.title=label(b,36,2,222,"GameFontHighlight");b.info=label(b,36,17,222,"GameFontNormalSmall")
 b.cost=label(b,260,9,119);b.cost:SetJustifyH("RIGHT")
 b:SetScript("OnEnter",function(self)
  if self.item then GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetMerchantItem(self.item.i);GameTooltip:Show() end
 end)
 b:SetScript("OnLeave",function() GameTooltip:Hide() end)
 b:SetScript("OnClick",function(self)
  local size=MERCHANT_ITEMS_PER_PAGE or 10
  print("MA Vendor - Buy "..self.item.name.." on vendor page "..math.ceil(self.item.i/size)..", slot "..((self.item.i-1)%size+1)..".")
 end)
end
local function refresh()
 if not f.open or not f:IsShown() then return end
 items={}
 local query=search:GetText():lower()
 local info=C_Item and C_Item.GetItemInfo or GetItemInfo
 for i=1,GetMerchantNumItems() do
  local m=C_MerchantFrame and C_MerchantFrame.GetItemInfo and C_MerchantFrame.GetItemInfo(i)
  if not m and GetMerchantItemInfo then
   local name,texture,price,qty,stock,usable,extra=GetMerchantItemInfo(i)
   m={name=name,texture=texture,price=price,stackCount=qty,numAvailable=stock,isUsable=usable,hasExtendedCost=extra}
  end
  if m and m.name then
   local link=GetMerchantItemLink(i)
   local q,kind,sub,id
   if link and info then
    local _,_,quality,_,_,class,subclass,_,_,_,_,classID=info(link)
    q,kind,sub,id=quality,class,subclass,classID
   end
   local stock=m.numAvailable or -1
   local match=({true,stock~=0,m.isUsable==true,id==2 or id==4,id==9,id==0,id==7,stock>=0})[filter]
   local key=table.concat({m.name,kind or "",sub or "",_G["ITEM_QUALITY"..(q or -1).."_DESC"] or ""}," "):lower()
   if match and key:find(query,1,true) then
    items[#items+1]={i=i,name=m.name,texture=m.texture,qty=m.stackCount or 1,stock=stock,price=m.price or 0,extra=m.hasExtendedCost,kind=sub or kind or "",q=q or -1}
   end
  end
 end
 table.sort(items,function(a,b)
  if sort==2 and a.name~=b.name then return a.name<b.name end
  if sort==3 or sort==4 then
   if (not a.extra)~=(not b.extra) then return not a.extra end
   if a.price~=b.price then return (sort==3 and a.price<b.price) or (sort==4 and a.price>b.price) end
  end
  if sort==5 and a.q~=b.q then return a.q>b.q end
  return a.i<b.i
 end)
 draw()
end
button(14,72,188,filters[1],function(b)filter=filter%#filters+1;b:SetText(filters[filter]);offset=0;refresh()end)
button(207,72,188,sorts[1],function(b)sort=sort%#sorts+1;b:SetText(sorts[sort]);offset=0;refresh()end)
button(14,452,74,"Prev",function()offset=offset-10;draw()end)
button(320,452,75,"Next",function()offset=offset+10;draw()end)
f:EnableMouseWheel(true)
f:SetScript("OnMouseWheel",function(_,delta)offset=offset-delta;draw()end)

local function show()
 if not f.moved then f:ClearAllPoints();f:SetPoint("TOPLEFT",MerchantFrame,"TOPRIGHT",6,-36) end
 f:Show();refresh()
end
browse:SetScript("OnClick",function()if f:IsShown() then f:Hide() else show() end end)
search:SetScript("OnTextChanged",function()
 offset=0
 local empty=search:GetText()==""
 hint:SetShown(empty)
 if not f.open or empty then f:Hide() else show() end
end)
for _,event in ipairs({"MERCHANT_SHOW","MERCHANT_CLOSED","MERCHANT_UPDATE","GET_ITEM_INFO_RECEIVED"}) do f:RegisterEvent(event) end
f:SetScript("OnEvent",function(_,event)
 if event=="MERCHANT_CLOSED" then f.open=false;strip:Hide();f:Hide();search:SetText("");return end
 if event=="MERCHANT_SHOW" then f.open=true;offset=0
  strip:ClearAllPoints()
  if MerchantFrame:GetTop() and MerchantFrame:GetTop()+36<UIParent:GetHeight() then
   strip:SetPoint("BOTTOMLEFT",MerchantFrame,"TOPLEFT",0,2)
  else strip:SetPoint("TOPLEFT",MerchantFrame,"TOPRIGHT",6,0) end
  strip:Show();return end
 if f.open and f:IsShown() and not f.waiting then f.waiting=true;C_Timer.After(.15,function()f.waiting=false;refresh()end) end
end)
SLASH_MAVENDOR1="/mavendor"
SlashCmdList.MAVENDOR=function()
 if not f.open then print("MA Vendor - Visit a merchant to browse stock.") elseif f:IsShown() then f:Hide() else show() end
end
