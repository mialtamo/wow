local _,MAUF=...
local entries={
 PALADIN={{"Might",19740,19834,19835,19836,19837,19838,25291},{"Wisdom",19742,19850,19852,19853,19854,25290},{"Kings",20217},{"Sanctuary",20911,20912,20913,20914},{"Salvation",1038}},
 DRUID={{"Mark of the Wild",1126,5232,6756,5234,8907,9884,9885},{"Gift of the Wild",21849,21850},{"Thorns",467,782,1075,8914,9756,9910}},
 PRIEST={{"Power Word: Fortitude",1243,1244,1245,2791,10937,10938},{"Divine Spirit",14752,14818,14819,27841},{"Shadow Protection",976,10957,10958}},
 MAGE={{"Arcane Intellect",1459,1460,1461,10156,10157},{"Arcane Brilliance",23028}},
 WARLOCK={{"Unending Breath",5697},{"Detect Invisibility",132,2970,11743}},
}
local equivalent={{1126,5232,6756,5234,8907,9884,9885,21849,21850},{1459,1460,1461,10156,10157,23028},{1243,1244,1245,2791,10937,10938,21562,21564},{14752,14818,14819,27841,27681},{976,10957,10958,27683},{19740,19834,19835,19836,19837,19838,25291,25782,25916},{19742,19850,19852,19853,19854,25290,25894,25918},{20217,25898},{20911,20912,20913,20914,25899},{1038,25895}}
local buttons={};local menu
local function safe(v)if issecretvalue and issecretvalue(v)then return nil end;return v end
local function read(fn,...)if type(fn)~="function"then return nil end;local ok,v=pcall(fn,...);if ok then return safe(v)end end
local function spellName(id)
 local info=read(C_Spell and C_Spell.GetSpellInfo,id)
 return info and safe(info.name) or read(GetSpellInfo,id)
end
local function known(entry)
 for i=#entry,2,-1 do local id=entry[i];if read(IsPlayerSpell,id) or read(IsSpellKnown,id) then return spellName(id),id end end
end
local function choices()
 local _,class=UnitClass("player");return entries[safe(class)] or {}
end
local function identity(unit)
 local guid=read(UnitGUID,unit);return type(guid)=="string" and guid or nil
end
local function store()
 MAUnitFramesDB=MAUnitFramesDB or {};MAUnitFramesDB.buffAssignments=MAUnitFramesDB.buffAssignments or {};return MAUnitFramesDB.buffAssignments
end
local function assignments(id)
 if not id then return {} end
 local saved=store()[id]
 if type(saved)=="number" then saved={saved};store()[id]=saved end
 return type(saved)=="table" and saved or {}
end
local function selected(id,key)
 for _,value in ipairs(assignments(id))do if value==key then return true end end
 return false
end
local function toggle(id,key)
 local list=assignments(id);local out={};local found=false
 for _,value in ipairs(list)do if value==key then found=true else out[#out+1]=value end end
 if not found then out[#out+1]=key end
 store()[id]=out
end
local function resolve(key)
 for _,entry in ipairs(choices())do if entry[2]==key then return entry end end
end
local function configure(b)
 if InCombatLockdown() then return end
 local id=identity(b.unit);local entry=resolve(assignments(id)[b.slot or 1])
 local name,spell;if entry then name,spell=known(entry)end
 b.member=id;b.entry=entry;b.spell=name;b.spellID=spell
 b:SetShown(entry~=nil or (b.slot or 1)==1)
 b:SetAttribute("unit",b.unit);b:SetAttribute("type1",name and "spell" or nil);b:SetAttribute("spell1",name)
 b.matches={};b.names={}
 if entry then
  for i=2,#entry do b.matches[entry[i]]=true end
  for _,group in ipairs(equivalent)do local match=false;for _,v in ipairs(group)do if b.matches[v]then match=true end end;if match then for _,v in ipairs(group)do b.matches[v]=true end end end
  for v in pairs(b.matches)do local n=spellName(v);if n then b.names[n]=true end end
 end
end
local colors={missing={1,.14,.12},soon={1,.8,.12},active={.2,1,.35},unknown={.6,.65,.75},none={.65,.65,.7}}
local function status(b,state,label)
 b.state=state;local c=colors[state];b.label:SetText(label);b.label:SetTextColor(c[1],c[2],c[3]);b.edge:SetVertexColor(c[1],c[2],c[3]);b.edge:SetAlpha(1)
end
local function refresh(b)
 if b.preview then status(b,"soon","Buff • expires soon");return end
 if not b.entry then status(b,"none","Assign buff  •  RMB");return end
 if not b.spell then status(b,"unknown","Buff not learned");return end
 if identity(b.unit)~=b.member then status(b,"unknown","Assignment pending");return end
 if read(UnitIsDeadOrGhost,b.unit)==true then status(b,"unknown","Dead / Ghost");return end
 if read(UnitIsConnected,b.unit)==false then status(b,"unknown","Offline");return end
 local unknown=false;local found=false;local remaining
 for i=1,80 do
  local info
  if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
   local ok,value=pcall(C_UnitAuras.GetAuraDataByIndex,b.unit,i,"HELPFUL")
   if not ok then unknown=true;break end
   if issecretvalue and issecretvalue(value)then unknown=true;break end
   info=value
  else unknown=true;break end
  if not info then break end
  if issecrettable and issecrettable(info)then unknown=true;break end
  local id=safe(info.spellId);local name=safe(info.name)
  if (type(id)=="number" and b.matches[id]) or (type(name)=="string" and b.names[name]) then
   found=true;local expiry=safe(info.expirationTime)
   if type(expiry)=="number" then remaining=expiry==0 and math.huge or math.max(0,expiry-GetTime())end
   break
  elseif id==nil and name==nil then unknown=true end
  if i==80 then unknown=true end
 end
 b.remaining=remaining
 if found then
  if remaining and remaining<=60 then status(b,"soon",b.entry[1].." • "..math.ceil(remaining).."s")
  else status(b,"active",b.entry[1].." • Active")end
 elseif unknown then status(b,"unknown",b.entry[1].." • Unknown")
 else status(b,"missing",b.entry[1].." • Missing")end
end
local function showMenu(b)
 if InCombatLockdown()then print("MA Unit Frames: assign buffs outside combat.");return end
 if menu then menu:Hide()end
 menu=CreateFrame("Frame",nil,UIParent,"BackdropTemplate");menu:SetSize(240,70+(#choices()+1)*27);menu:SetPoint("CENTER");menu:SetFrameStrata("DIALOG")
 menu:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=12});menu:SetBackdropColor(.06,.04,.09,.98);menu:EnableMouse(true)
 local title=menu:CreateFontString(nil,"OVERLAY","GameFontNormal");title:SetPoint("TOP",0,-14);title:SetText("Maintain buffs: "..(read(UnitName,b.unit) or b.unit))
 local function option(label,index,entry,enabled)
  local pick=CreateFrame("Button",nil,menu,"UIPanelButtonTemplate");pick:SetSize(214,24);pick:SetPoint("TOP",0,-38-index*27);pick:SetText(label);if not enabled then pick:Disable()end
  pick:SetScript("OnClick",function()
   if InCombatLockdown()then return end
   local id=identity(b.unit);if not id then return end
   if entry then toggle(id,entry[2]) else store()[id]={} end
   for _,other in ipairs(buttons)do if other.unit==b.unit and not other.preview then configure(other);refresh(other)end end
   showMenu(b)
  end)
 end
 option("Clear all assignments",0,nil,true)
 for i,entry in ipairs(choices())do local name=known(entry);option((selected(identity(b.unit),entry[2]) and "[x] " or "[ ] ")..entry[1]..(name and "" or " (not learned)"),i,entry,name~=nil or selected(identity(b.unit),entry[2]))end
 local close=CreateFrame("Button",nil,menu,"UIPanelCloseButton");close:SetPoint("TOPRIGHT")
end
function MAUF.CreateBuffMaintenance(f)
 if not f.unit:match("^party%d$") or #choices()==0 then return end
 for slot=1,#choices() do
 local b=CreateFrame("Button",nil,f,f.isPreview and nil or "SecureActionButtonTemplate");b.unit=f.unit;b.preview=f.isPreview;b.slot=slot
 b:SetSize(154,32);b:SetPoint("TOPRIGHT",f,"TOPLEFT",-5,-8-(slot-1)*34)
 local bg=b:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints();bg:SetColorTexture(.035,.025,.05,.96)
 b.edge=b:CreateTexture(nil,"BORDER");b.edge:SetPoint("TOPLEFT");b.edge:SetPoint("BOTTOMLEFT");b.edge:SetWidth(5);b.edge:SetColorTexture(1,1,1,1)
 b.label=b:CreateFontString(nil,"OVERLAY");b.label:SetFont("Fonts\\FRIZQT__.TTF",11,"OUTLINE");b.label:SetPoint("LEFT",9,0);b.label:SetWidth(140);b.label:SetWordWrap(true)
 if not f.isPreview then
  b:RegisterForClicks("AnyUp");b:SetAttribute("useOnKeyDown",false);configure(b)
  b:SetScript("PostClick",function(self,which)if which=="RightButton" then showMenu(self)end end)
 end
 b:SetScript("OnEnter",function(self)
  GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetText(self.entry and self.entry[1] or "Buff maintenance")
  GameTooltip:AddLine("Left-click: "..(self.spell or "assign a learned buff first"),1,1,1,true)
  GameTooltip:AddLine("Right-click: toggle this member's buffs outside combat. Red: missing. Yellow: 60 seconds or less. Green: active. Gray: unavailable data or unassigned.",.85,.85,.85,true)
  GameTooltip:AddLine("Any matching buff counts, including equivalent group buffs. Range, reagents, mana and cooldowns still apply.",.85,.85,.85,true);GameTooltip:Show()
 end)
 b:SetScript("OnLeave",function()GameTooltip:Hide()end)
 b.elapsed=0;b:SetScript("OnUpdate",function(self,dt)
  self.elapsed=self.elapsed+dt;if self.elapsed>=.5 then self.elapsed=0;refresh(self)end
  if self.state=="missing" or self.state=="soon" then
   local pulse=.4+.6*(.5+.5*math.sin(GetTime()*(self.state=="missing" and 7 or 3)));self.edge:SetAlpha(pulse);self.label:SetAlpha(pulse)
  else self.label:SetAlpha(1)end
 end)
 buttons[#buttons+1]=b;refresh(b)
 end
end
local events=CreateFrame("Frame")
for _,event in ipairs({"GROUP_ROSTER_UPDATE","SPELLS_CHANGED","PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED"})do events:RegisterEvent(event)end
events:SetScript("OnEvent",function(_,event)
 if event=="PLAYER_REGEN_DISABLED" then if menu then menu:Hide()end;return end
 for _,b in ipairs(buttons)do if not b.preview then configure(b);refresh(b)end end
end)
MAUF.BuffMaintenanceTest={entries=entries,refresh=refresh,configure=configure,assignments=assignments,toggle=toggle}
