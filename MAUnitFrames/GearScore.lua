local _,M=...
local cache,request={},nil
local inspected
local lastInspect=-10
local slots={1,2,3,5,6,7,8,9,10,11,12,13,14,15,16,17,18}
-- MA weighted equipment score, not a clone of another addon's numeric scale.
local weights={[1]=1,[2]=.55,[3]=.75,[5]=1,[6]=.75,[7]=1,[8]=.75,[9]=.55,[10]=.75,[11]=.55,[12]=.55,[13]=.70,[14]=.70,[15]=.55,[16]=1,[17]=1,[18]=.6}
local qualityWeights={[0]=.5,[1]=.75,[2]=1,[3]=1.2,[4]=1.4,[5]=1.6,[6]=1.6,[7]=1}
local function read(v)if issecretvalue and issecretvalue(v)then return nil end return v end
local function safe(fn,...)if type(fn)~="function"then return end local ok,v=pcall(fn,...);if ok then return read(v)end end
local function score(unit)
 local total=0
 local _,class=UnitClass(unit);class=read(class)
 local twoHand=false
 for _,slot in ipairs(slots)do
  if not (slot==17 and twoHand) then
   local link=safe(GetInventoryItemLink,unit,slot)
   local texture=safe(GetInventoryItemTexture,unit,slot)
   if link then
    local api=C_Item and C_Item.GetItemInfo or GetItemInfo
    if type(api)~="function" then return nil end
    local ok,_,_,quality,level,_,_,_,_,equip=pcall(api,link)
    level,quality,equip=read(level),read(quality),read(equip)
    if not ok or type(level)~="number" or not qualityWeights[quality] or type(equip)~="string" then return nil end
    local weight=weights[slot]
    if slot==16 or slot==17 then weight=class=="HUNTER" and .6 or 1 end
    if slot==18 and class=="HUNTER" then weight=2 end
    if slot==16 and equip=="INVTYPE_2HWEAPON" then twoHand=true;weight=weight*2 end
    total=total+level*qualityWeights[quality]*weight
   elseif texture then return nil end
  end
 end
 return math.floor(total+.5)
end
local function inspectingManually()return InspectFrame and InspectFrame:IsShown() end
local function queue(unit,guid,now)
 if request and now-request.time<10 then return end
 if now-lastInspect<5 or InCombatLockdown() or inspectingManually() then return end
 if safe(CanInspect,unit,true)~=true or type(NotifyInspect)~="function" then return end
 lastInspect=now;request={unit=unit,guid=guid,time=now}
 local ok=pcall(NotifyInspect,unit)
 if not ok then request=nil;M.inspectStatus="Inspection request failed" else M.inspectStatus="Requested "..unit end
end
function M.GearScore(unit)
 if inspected then inspected() end
 if safe(UnitIsPlayer,unit)~=true then return "—" end
 local guid=safe(UnitGUID,unit);if not guid then return "—"end
 local now=GetTime();local entry=cache[guid]
 if safe(UnitIsUnit,unit,"player")==true then
  if not entry or now-entry.time>2 then entry={value=score("player"),time=now};cache[guid]=entry end
 elseif not entry or now-entry.time>=120 then queue(unit,guid,now) end
 if entry and now-entry.time<120 and entry.value then return tostring(entry.value) end
 return "—"
end
local events=CreateFrame("Frame")
events:RegisterEvent("INSPECT_READY");events:RegisterEvent("PLAYER_EQUIPMENT_CHANGED");events:RegisterEvent("GET_ITEM_INFO_RECEIVED")
if hooksecurefunc and NotifyInspect then hooksecurefunc("NotifyInspect",function(unit)
 local guid=safe(UnitGUID,unit)
 lastInspect=GetTime()
 request=guid and {unit=unit,guid=guid,time=lastInspect} or nil
end)end
inspected=function()
 if request and request.ready and GetTime()-request.time<10 and safe(UnitGUID,request.unit)==request.guid then
  local value=score(request.unit)
  if value then cache[request.guid]={value=value,time=GetTime()};request=nil;M.inspectStatus="Score ready" end
 end
end
events:SetScript("OnEvent",function(_,event,guid)
 if event=="PLAYER_EQUIPMENT_CHANGED"then local self=safe(UnitGUID,"player");if self then cache[self]=nil end
 elseif event=="INSPECT_READY"then guid=read(guid);if request and guid==request.guid then request.ready=true;M.inspectStatus="Gear arrived; waiting for item details";inspected()end
 else inspected() end
end)

function M.DebugInspect()
 print("MA Unit Frames: "..(M.inspectStatus or "No inspection requested").."; target inspectable="..tostring(safe(CanInspect,"target",true)).."; combat="..tostring(InCombatLockdown()).."; inspect window="..tostring(inspectingManually() or false))
end
