local _,M=...
local FONT="Fonts\\FRIZQT__.TTF"
function M.Text(parent,size)
 local t=parent:CreateFontString(nil,"OVERLAY");t:SetFont(FONT,size or 12,"OUTLINE");t:SetTextColor(1,.94,.80);t:SetJustifyH("LEFT");return t
end
function M.Style(f)
 f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1});f:SetBackdropColor(.075,.05,.11,.96);f:SetBackdropBorderColor(.75,.59,.29,1)
end
function M.Button(parent,label,w,fn)
 local b=CreateFrame("Button",nil,parent,"BackdropTemplate");b:SetSize(w or 80,24);M.Style(b);b.label=M.Text(b,11);b.label:SetPoint("CENTER");b.label:SetText(label);b:SetScript("OnClick",fn)
 b:SetScript("OnEnter",function(self)self:SetBackdropColor(.30,.18,.43,1)end);b:SetScript("OnLeave",function(self)self:SetBackdropColor(.075,.05,.11,.96)end);return b
end
function M.Tip(frame,title,body)
 frame:SetScript("OnEnter",function(self)GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetText(title);GameTooltip:AddLine(body,1,1,1,true);GameTooltip:Show()end)
 frame:SetScript("OnLeave",function()GameTooltip:Hide()end)
end
function M.Dialog(title,w,h)
 local f=CreateFrame("Frame",nil,UIParent,"BackdropTemplate");M.Style(f);f:SetSize(w or 550,h or 440);f:SetPoint("CENTER");f:SetFrameStrata("DIALOG");f:SetClampedToScreen(true);f:EnableMouse(true);f:SetMovable(true);f:RegisterForDrag("LeftButton");f:SetScript("OnDragStart",f.StartMoving);f:SetScript("OnDragStop",f.StopMovingOrSizing)
 local t=M.Text(f,17);t:SetPoint("TOPLEFT",14,-12);t:SetText(title)
 local close=M.Button(f,"X",26,function()f:Hide()end);close:SetPoint("TOPRIGHT",-8,-8)
 return f
end
function M.Menu(anchor,choices)
 if M.menu then M.menu:Hide() end
 local f=CreateFrame("Frame",nil,UIParent,"BackdropTemplate");M.menu=f;M.Style(f);f:SetFrameStrata("TOOLTIP");f:SetSize(240,math.min(#choices,14)*25+10);f:SetClampedToScreen(true);f:SetPoint("TOPLEFT",anchor,"BOTTOMLEFT",0,-2);f:EnableMouse(true)
 local scroll=CreateFrame("ScrollFrame",nil,f,"UIPanelScrollFrameTemplate");scroll:SetPoint("TOPLEFT",5,-5);scroll:SetPoint("BOTTOMRIGHT",-24,5)
 local content=CreateFrame("Frame",nil,scroll);content:SetSize(208,#choices*25);scroll:SetScrollChild(content)
 for i,v in ipairs(choices) do local b=M.Button(content,v.label,208,function()f:Hide();v.fn()end);b:SetPoint("TOPLEFT",0,-(i-1)*25) end
 f:SetScript("OnUpdate",function(self)if IsMouseButtonDown("LeftButton") and not self:IsMouseOver() and not anchor:IsMouseOver() then self:Hide() end end)
end
function M.ShowText(title,content)
 if M.textDialog then M.textDialog:Hide() end
 local f=M.Dialog(title,610,460);M.textDialog=f
 local scroll=CreateFrame("ScrollFrame",nil,f,"UIPanelScrollFrameTemplate");scroll:SetPoint("TOPLEFT",15,-48);scroll:SetPoint("BOTTOMRIGHT",-34,55)
 local edit=CreateFrame("EditBox",nil,scroll);edit:SetMultiLine(true);edit:SetAutoFocus(false);edit:SetFont(FONT,12,"OUTLINE");edit:SetWidth(550);edit:SetText(content);edit:SetScript("OnEscapePressed",function()f:Hide()end);scroll:SetScrollChild(edit)
 return f,edit
end
function M.ShowComparison(w)
 M.Capture();local order=M.db.historyOrder
 if #order<2 then M.ShowText("MA DPS • Compare","Complete at least two fights with accessible personal data.\nMA DPS keeps up to 20 completed fight summaries on this character.\nComparisons are available after combat.");return end
 local choices={}
 for i=#order,1,-1 do local a=M.db.history[order[i]];choices[#choices+1]={label=a.label.." • "..a.time,fn=function()
  local other={};for j=#order,1,-1 do local b=M.db.history[order[j]];if b~=a then other[#other+1]={label=b.label.." • "..b.time,fn=function()M.ShowText("MA DPS • Fight comparison",M.Compare(a,b,w.cfg.mode))end} end end;M.Menu(w.compare,other)
 end} end
 M.Menu(w.compare,choices)
end
function M.Report(w)
 if M.preview then M.ShowText("MA DPS • Report","Preview data cannot be reported.");return end
 local session,err=M.Session(w.cfg);if not session then M.ShowText("MA DPS • Report",err);return end
 if InCombatLockdown() then M.ShowText("MA DPS • Report","Reports are available after combat, when the data is accessible.");return end
 local lines={"MA DPS • "..M.modes[w.cfg.mode+1].." • "..M.SessionLabel(w.cfg.session)}
 for i,row in ipairs(session.combatSources or {}) do
  if #lines>5 then break end
  local name=M.Public(row.name);local amount=M.Num(row.totalAmount);local rate=M.Num(row.amountPerSecond)
  if name and amount then lines[#lines+1]=i..". "..name..": "..M.Short(amount)..(rate and (" ("..M.Short(rate).."/s)") or "") end
 end
 local f,edit=M.ShowText("MA DPS • Report preview",table.concat(lines,"\n"));edit:SetHeight(320)
 local channel="PARTY";local select=M.Button(f,"Channel: PARTY",160,function(self)M.Menu(self,{{label="Party",fn=function()channel="PARTY";self.label:SetText("Channel: PARTY")end},{label="Raid",fn=function()channel="RAID";self.label:SetText("Channel: RAID")end},{label="Say",fn=function()channel="SAY";self.label:SetText("Channel: SAY")end}})end);select:SetPoint("BOTTOMLEFT",15,12)
 local send=M.Button(f,"Send report",130,function(self)
  if InCombatLockdown() then return end
  if channel=="PARTY" and not IsInGroup() or channel=="RAID" and not IsInRaid() then print("MA DPS: Join that group before sending.");return end
  for _,line in ipairs(lines) do SendChatMessage(line,channel) end;self:Disable();self.label:SetText("Sent")
 end);send:SetPoint("BOTTOMRIGHT",-20,12)
end
function M.Details(w,row)
 local source,err=M.Source(w.cfg,row);if not source then M.ShowText("MA DPS • Abilities",err or "Ability data unavailable for this unit.");return end
 if M.detail then M.detail:Hide() end
 local f=M.Dialog("MA DPS • Abilities",600,460);M.detail=f
 local name=M.Text(f,14);name:SetPoint("TOPLEFT",15,-45);name:SetText(row.name)
 local note=M.Text(f,11);note:SetPoint("TOPLEFT",15,-70);note:SetWidth(555);note:SetText("Total "..M.Short(row.totalAmount).." • "..M.Short(row.amountPerSecond).."/s • Ability snapshot; reopen to refresh.")
 local scroll=CreateFrame("ScrollFrame",nil,f,"UIPanelScrollFrameTemplate");scroll:SetPoint("TOPLEFT",15,-100);scroll:SetPoint("BOTTOMRIGHT",-32,55)
 local content=CreateFrame("Frame",nil,scroll);content:SetSize(550,math.max(32,#(source.combatSpells or {})*32));scroll:SetScrollChild(content)
 for i,s in ipairs(source.combatSpells or {}) do
  local b=CreateFrame("Button",nil,content);b:SetSize(545,30);b:SetPoint("TOPLEFT",0,-(i-1)*32)
  local icon=b:CreateTexture(nil,"ARTWORK");icon:SetSize(24,24);icon:SetPoint("LEFT",0,0)
  local title=M.Text(b,12);title:SetPoint("LEFT",icon,"RIGHT",7,0);title:SetWidth(245)
  local spell,texture=M.Spell(s.spellID);title:SetText(spell);if texture then icon:SetTexture(texture) end
  local value=M.Text(b,11);value:SetPoint("RIGHT",-2,0)
  local amount,total=M.Num(s.totalAmount),M.Num(source.totalAmount)
  local share=amount and total and total>0 and string.format(" • %.1f%%",100*amount/total) or ""
  local rate=M.Num(s.amountPerSecond)
  if amount then value:SetText(M.Short(amount)..(rate and " • "..M.Short(rate).."/s" or "")..share)
  else pcall(value.SetFormattedText,value,"%.0f",s.totalAmount) end
  local pet=M.Public(s.creatureName);if pet and pet~="" then title:SetText(spell.." • "..pet) end
  local id=M.Num(s.spellID);b:SetScript("OnEnter",function(self)if id then GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetSpellByID(id);GameTooltip:Show()end end);b:SetScript("OnLeave",function()GameTooltip:Hide()end)
 end
 local back=M.Button(f,"Back",80,function()f:Hide()end);back:SetPoint("BOTTOMLEFT",15,15)
 local foot=M.Text(f,10);foot:SetPoint("BOTTOMLEFT",110,22);foot:SetWidth(460);foot:SetText("Crit counts and uptime are not supplied by this native data source.")
end
function M.Settings(w)
 if M.settings then M.settings:Hide() end
 local f=M.Dialog("MA DPS • Window settings",440,520);M.settings=f
 local y=-50
 local function option(label,values,key)
  local function display() if key=="minimal" then return w.cfg[key] and "Minimal" or "MA Purple / Gold" end;if type(w.cfg[key])=="boolean" then return w.cfg[key] and "On" or "Off" end;return tostring(w.cfg[key]) end
  local b
  b=M.Button(f,label..": "..display(),400,function()
   local index=1;for i,v in ipairs(values) do if v==w.cfg[key] then index=i%#values+1 end end
   w.cfg[key]=values[index];b.label:SetText(label..": "..display());M.Layout(w);M.Refresh(w)
  end);b:SetPoint("TOPLEFT",18,y);y=y-29
 end
 option("Theme",{false,true},"minimal");option("Lock position",{false,true},"locked")
 option("Scale",{.75,.9,1,1.15,1.3,1.5},"scale");option("Background opacity",{.35,.55,.75,.92,1},"opacity")
 option("Font size",{10,11,12,14,16},"font");option("Bar height",{22,25,30,36},"rowHeight")
 option("Show",{"Always","In group","In combat"},"visibility");option("Pin my row",{true,false},"pin")
 if w.index>1 then option("Attach to first window",{false,true},"docked") end
 local save=M.Button(f,"Save layout profile",195,function()M.db.profile={};for k,v in pairs(w.cfg)do M.db.profile[k]=v end;print("MA DPS: Layout profile saved for this character.")end);save:SetPoint("TOPLEFT",18,y);y=y-29
 local load=M.Button(f,"Apply saved profile",195,function()if M.db.profile then for k,v in pairs(M.db.profile)do if k~="session" and k~="mode" then w.cfg[k]=v end end;M.Layout(w);M.Refresh(w);f:Hide()end end);load:SetPoint("TOPLEFT",18,y);y=y-29
 local clear=M.Button(f,"Clear MA history…",195,function()M.Menu(clear or f,{{label="Confirm: clear saved history",fn=function()M.db.history={};M.db.historyOrder={};print("MA DPS: Saved history cleared. Native fights unchanged.")end}})end);clear:SetPoint("TOPLEFT",18,y)
 local note=M.Text(f,11);note:SetPoint("BOTTOMLEFT",18,18);note:SetWidth(395);note:SetText("Drag the header to move; drag the lower-right corner to resize. Minimal theme hides decorative styling. Each window has its own settings.")
end
function M.Layout(w)
 local c=w.cfg;w:SetSize(c.width,c.height);w:SetScale(c.scale);w:SetBackdropColor(c.minimal and .025 or .075,.035,c.minimal and .035 or .11,c.opacity)
 w:SetBackdropBorderColor(c.minimal and .3 or .75,c.minimal and .3 or .59,c.minimal and .3 or .29,1)
 w:ClearAllPoints();if c.docked and M.windows[1] and w.index~=1 then w:SetPoint("TOPLEFT",M.windows[1],"TOPRIGHT",5,0) else w:SetPoint("CENTER",UIParent,"CENTER",c.x,c.y) end
 w.content:SetWidth(c.width-35);w.grip:Show();w.grip.label:SetText(c.locked and "L" or "+");w.grip:SetBackdropBorderColor(c.locked and .4 or .9,c.locked and .8 or .7,.35,1)
end
function M.Refresh(w)
 if not M.db then return end
 local c=w.cfg;local visible=not c.hidden and (M.preview or c.visibility=="Always" or c.visibility=="In group" and IsInGroup() or c.visibility=="In combat" and InCombatLockdown())
 w:SetShown(visible);if not visible then return end
 w.mode.label:SetText(M.modes[c.mode+1]);w.segment.label:SetText(M.SessionLabel(c.session))
 local session,err=M.Session(c);local rows=session and session.combatSources or {}
 w.status:SetText(M.preview and ("PREVIEW • "..M.preview) or err or ("Fight "..M.Short(session.durationSeconds).."s • Total "..M.Short(session.totalAmount)))
 local totals={"Damage","Damage","Healing","Healing","Absorbs","Interrupts","Dispels","Taken","Avoidable","Deaths","Damage"}
 local rates={[0]="DPS",[1]="DPS",[2]="HPS",[3]="HPS"}
 w.totalHeader:SetText(totals[c.mode+1] or "Total");w.rateHeader:SetText(rates[c.mode] or "Per sec")
 local healing=M.HealingLookup(c)
 local damageSession=M.Session({session=c.session,mode=0})
 local damageLookup={names={}}
 for _,dr in ipairs(damageSession and damageSession.combatSources or {})do
  local guid=M.Public(dr.sourceGUID);if type(guid)=="string" then damageLookup[guid]=dr end
  local name=M.Public(dr.name);if type(name)=="string" then if damageLookup.names[name]==nil then damageLookup.names[name]=dr else damageLookup.names[name]=false end end
  if M.Public(dr.isLocalPlayer)==true then damageLookup.self=dr end
 end
 local column=(c.width-35)*.155
 w.totalHeader:ClearAllPoints();w.totalHeader:SetPoint("TOPRIGHT",w,"TOPRIGHT",-32-column*3,-80)
 w.rateHeader:ClearAllPoints();w.rateHeader:SetPoint("TOPRIGHT",w,"TOPRIGHT",-32-column*2,-80)
 w.healHeader:ClearAllPoints();w.healHeader:SetPoint("TOPRIGHT",w,"TOPRIGHT",-32-column,-80)
 w.content:SetHeight(math.max(1,#rows*c.rowHeight));local localRow
 for _,b in ipairs(w.rows) do b:Hide() end
 for i,row in ipairs(rows) do
  local b=w.rows[i]
  if not b then
   b=CreateFrame("Button",nil,w.content);w.rows[i]=b
   b.bar=CreateFrame("StatusBar",nil,b);b.bar:SetAllPoints();b.bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
   b.bg=b:CreateTexture(nil,"BACKGROUND");b.bg:SetAllPoints();b.bg:SetColorTexture(.15,.12,.20,.7)
   b.icon=b.bar:CreateTexture(nil,"OVERLAY");b.icon:SetSize(18,18);b.icon:SetPoint("LEFT",3,0)
   b.name=M.Text(b.bar,12);b.name:SetPoint("LEFT",25,0)
   b.heal=M.Text(b.bar,11);b.heal:SetJustifyH("RIGHT");b.heal:SetTextColor(.45,1,.65)
   b.rate=M.Text(b.bar,11);b.rate:SetJustifyH("RIGHT");b.share=M.Text(b.bar,11);b.share:SetJustifyH("RIGHT")
   b.value=M.Text(b.bar,11);b.value:SetPoint("RIGHT",-5,0);b.value:SetJustifyH("RIGHT")
   b:RegisterForClicks("LeftButtonUp","RightButtonUp")
   b:SetScript("OnClick",function(self,mouse)
    if mouse=="RightButton" then
     if self.healing then M.Details({cfg={session=c.session,mode=2}},self.healing)else M.ShowText("MA DPS • Healing","Healing cannot be matched to this player right now. Select the Healing view to see its native rows.")end
    else M.Details(w,self.data)end
   end)
   b:SetScript("OnEnter",function(self)GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetText("MA DPS • Player details");GameTooltip:AddLine("Left-click for abilities. Right-click for healing abilities. Columns: total • per second • healing • damage share / healing share. Healing shows N/A when the client does not expose a reliable identity match. Use the Healing view for native healing rankings.\nPer-second values come from Blizzard's meter. Restricted values cannot be calculated or reported until available.",1,1,1,true);GameTooltip:Show()end);b:SetScript("OnLeave",function()GameTooltip:Hide()end)
  end
  b.data=row;b:ClearAllPoints();b:SetPoint("TOPLEFT",0,-(i-1)*c.rowHeight);b:SetSize(c.width-35,c.rowHeight-2)
  local cls=M.Public(row.classFilename);local color=RAID_CLASS_COLORS and cls and RAID_CLASS_COLORS[cls];b.bar:SetStatusBarColor(color and color.r or .45,color and color.g or .30,color and color.b or .65,.7)
  b.icon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES");local coords=CLASS_ICON_TCOORDS and cls and CLASS_ICON_TCOORDS[cls];if coords then b.icon:SetTexCoord(unpack(coords));b.icon:Show()else b.icon:Hide()end
  b.name:SetFont(FONT,c.font,"OUTLINE");b.value:SetFont(FONT,math.max(10,c.font-1),"OUTLINE");b.name:SetWidth((c.width-35)*.36-25)
  for _,label in ipairs({b.value,b.rate,b.heal,b.share})do label:SetFont(FONT,math.max(10,c.font-1),"OUTLINE");label:SetWidth(column-2);label:ClearAllPoints()end
  b.value:SetPoint("RIGHT",-5-column*3,0);b.rate:SetPoint("RIGHT",-5-column*2,0);b.heal:SetPoint("RIGHT",-5-column,0);b.share:SetPoint("RIGHT",-5,0)
  b.name:SetText(row.name)
  local amount=M.Num(row.totalAmount);local rate=M.Num(row.amountPerSecond);local total=M.Num(session.totalAmount)
  b.healing=M.MatchHealing(row,healing);b.heal:SetText("N/A")
  if b.healing then local h=M.Num(b.healing.totalAmount);if h then b.heal:SetText(M.Short(h))else pcall(b.heal.SetFormattedText,b.heal,"%.0f",b.healing.totalAmount)end end
  b.value:SetText("—");b.rate:SetText("—");b.share:SetText("—")
  if amount then b.value:SetText(M.Short(amount)) else pcall(b.value.SetFormattedText,b.value,"%.0f",row.totalAmount) end
  if rate then b.rate:SetFormattedText("%.1f",rate) else pcall(b.rate.SetFormattedText,b.rate,"%.1f",row.amountPerSecond) end
  local damageRow=(c.mode==0 or c.mode==1) and row or M.MatchHealing(row,damageLookup)
  b.share:SetFont(FONT,math.max(9,c.font-2),"OUTLINE")
  b.share:SetText(M.DualShare(damageRow and damageRow.totalAmount,damageSession and damageSession.totalAmount,b.healing and b.healing.totalAmount,healing.total))
  pcall(b.bar.SetMinMaxValues,b.bar,0,session.maxAmount);pcall(b.bar.SetValue,b.bar,row.totalAmount)
  if M.Public(row.isLocalPlayer)==true then localRow=row;b.name:SetTextColor(1,1,.55)else b.name:SetTextColor(1,1,1)end
  b:Show()
 end
 w.localRow=localRow
 if c.pin and localRow then w.selfText:SetText("You: "..M.Short(localRow.totalAmount).." • "..M.Short(localRow.amountPerSecond).."/s") else w.selfText:SetText("Click a player for abilities") end
 if #rows==0 and not err then w.status:SetText("No entries in this view. Try another mode or Preview.") end
end
function M.CreateWindow(c,index)
 local w=CreateFrame("Frame",nil,UIParent,"BackdropTemplate");w.cfg=c;w.index=index;w.rows={};M.Style(w);w:SetClampedToScreen(true);w:SetMovable(true);w:SetResizable(true);w:SetResizeBounds(370,230,900,850);w:EnableMouse(true)
 local header=CreateFrame("Frame",nil,w);header:SetPoint("TOPLEFT");header:SetPoint("TOPRIGHT",w,"TOPRIGHT",-108,0);header:SetHeight(28);header:EnableMouse(true);header:RegisterForDrag("LeftButton");header:SetScript("OnDragStart",function()if not c.locked and not c.docked then w:StartMoving()end end);header:SetScript("OnDragStop",function()w:StopMovingOrSizing();local x,y=w:GetCenter();c.x=x*c.scale-UIParent:GetWidth()/2;c.y=y*c.scale-UIParent:GetHeight()/2 end)
 local title=M.Text(header,14);title:SetPoint("LEFT",9,0);title:SetText("MA DPS")
 local close=M.Button(w,"X",23,function()c.hidden=true;w:Hide()end);close:SetPoint("TOPRIGHT",-5,-3);close:SetFrameLevel(header:GetFrameLevel()+2)
 local settings=M.Button(w,"Options",68,function()M.Settings(w)end);settings:SetPoint("RIGHT",close,"LEFT",-3,0);settings:SetFrameLevel(header:GetFrameLevel()+2)
 w.mode=M.Button(w,"Damage",145,function(self)local choices={};for i,label in ipairs(M.modes)do local n=i-1;choices[#choices+1]={label=label,fn=function()c.mode=n;M.Refresh(w)end}end;M.Menu(self,choices)end);w.mode:SetPoint("TOPLEFT",8,-31)
 w.segment=M.Button(w,"Current fight",180,function(self)local choices={};for _,s in ipairs(M.Sessions())do choices[#choices+1]={label=s.label,fn=function()c.session=s.key;M.Refresh(w)end}end;M.Menu(self,choices)end);w.segment:SetPoint("LEFT",w.mode,"RIGHT",5,0);w.segment:SetPoint("RIGHT",w,"RIGHT",-8,0)
 w.status=M.Text(w,10);w.status:SetPoint("TOPLEFT",9,-61);w.status:SetPoint("RIGHT",w,"RIGHT",-8,0)
 w.playerHeader=M.Text(w,10);w.playerHeader:SetPoint("TOPLEFT",12,-80);w.playerHeader:SetText("Player")
 w.totalHeader=M.Text(w,10);w.totalHeader:SetJustifyH("RIGHT")
 w.rateHeader=M.Text(w,10);w.rateHeader:SetJustifyH("RIGHT")
 w.healHeader=M.Text(w,10);w.healHeader:SetJustifyH("RIGHT");w.healHeader:SetText("Healing")
 w.shareHeader=M.Text(w,10);w.shareHeader:SetPoint("TOPRIGHT",-32,-80);w.shareHeader:SetText("D% / H%")
 local scroll=CreateFrame("ScrollFrame",nil,w,"UIPanelScrollFrameTemplate");scroll:SetPoint("TOPLEFT",8,-98);scroll:SetPoint("BOTTOMRIGHT",-26,65);w.scroll=scroll
 w.content=CreateFrame("Frame",nil,scroll);w.content:SetSize(350,1);scroll:SetScrollChild(w.content)
 w.selfText=M.Text(w,11);w.selfText:SetPoint("BOTTOMLEFT",10,41)
 local personal=M.Button(w,"Me",42,function()if w.localRow then M.Details(w,w.localRow)else M.ShowText("MA DPS • Personal summary","No personal contribution in this view yet.")end end);personal:SetPoint("BOTTOMLEFT",8,8)
 w.compare=M.Button(w,"Compare",74,function()M.ShowComparison(w)end);w.compare:SetPoint("LEFT",personal,"RIGHT",4,0)
 local report=M.Button(w,"Report",64,function()M.Report(w)end);report:SetPoint("LEFT",w.compare,"RIGHT",4,0)
 local preview=M.Button(w,"Preview",68,function(self)M.Menu(self,{{label="Solo preview",fn=function()M.preview="Solo";M.RefreshAll()end},{label="Party preview",fn=function()M.preview="Party";M.RefreshAll()end},{label="Raid preview",fn=function()M.preview="Raid";M.RefreshAll()end},{label="Live data",fn=function()M.preview=nil;M.RefreshAll()end}})end);preview:SetPoint("LEFT",report,"RIGHT",4,0)
 local plus=M.Button(w,"+",26,function()M.AddWindow()end);plus:SetPoint("LEFT",preview,"RIGHT",4,0);M.Tip(plus,"Add window","Create another independent meter. You can attach it to the first window in Options.")
 w.grip=M.Button(w,"+",24,function()end);w.grip:SetSize(24,24);w.grip:SetPoint("BOTTOMRIGHT",-3,3)
 w.grip:SetScript("OnMouseDown",function(_,mouse)
  if mouse=="LeftButton" and not c.locked then w.resizing=true;w:StartSizing("BOTTOMRIGHT") end
 end)
 w.grip:SetScript("OnMouseUp",function(_,mouse)
  if w.resizing then
   w:StopMovingOrSizing();w.resizing=nil;c.width=w:GetWidth();c.height=w:GetHeight()
   if not c.docked then local x,y=w:GetCenter();c.x=x*c.scale-UIParent:GetWidth()/2;c.y=y*c.scale-UIParent:GetHeight()/2 end
  end
  if mouse=="RightButton" then c.locked=not c.locked;w:StopMovingOrSizing() end
  M.Layout(w);M.Refresh(w)
 end)
 M.Tip(w.grip,"Resize / Lock","Left-drag this corner to resize. Right-click to lock or unlock movement and resizing. L means locked; + means unlocked.")

 M.windows[index]=w;M.Layout(w);return w
end
