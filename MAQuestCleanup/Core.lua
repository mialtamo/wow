local Q=C_QuestLog or {}
local frame,listing,status,action,armed
local excluded={}
local function say(s) print("|cffffd58aMA Quest Cleanup:|r "..s) end
local function db()
 MAQuestCleanupDB=MAQuestCleanupDB or {gray=true,green=false,completed=false}
 return MAQuestCleanupDB
end
local function category(level)
 if not level or level<=0 or not GetQuestDifficultyColor then return end
 local c=GetQuestDifficultyColor(level)
 if not c then return end
 if c.g>c.r+.15 and c.g>c.b+.15 then return "green" end
 if math.abs(c.r-c.g)<.08 and math.abs(c.g-c.b)<.08 then return "gray" end
end
local function all()
 local result={}
 local n=(Q.GetNumQuestLogEntries or GetNumQuestLogEntries)()
 for i=1,n do
  local info
  if Q.GetInfo then info=Q.GetInfo(i)
  else
   local title,level,_,header,_,complete,_,id=GetQuestLogTitle(i)
   info={title=title,level=level,isHeader=header,questID=id,complete=complete==1}
  end
  if info and not info.isHeader and info.questID and info.questID>0 then
   local complete=info.complete or (Q.IsComplete and Q.IsComplete(info.questID))
   local allowed=not Q.CanAbandonQuest or Q.CanAbandonQuest(info.questID)
   result[#result+1]={id=info.questID,title=info.title,level=info.level,index=i,complete=complete,allowed=allowed,color=category(info.level)}
  end
 end
 return result
end
local function matches(q)
 local d=db()
 return q.allowed and q.color and d[q.color] and (d.completed or not q.complete) and not excluded[q.id]
end
local function candidates()
 local result={}
 for _,q in ipairs(all()) do if matches(q) then result[#result+1]=q end end
 return result
end
local function label(parent,value,x,y)
 local t=parent:CreateFontString(nil,"OVERLAY","GameFontNormal")
 t:SetPoint("TOPLEFT",x,y);t:SetText(value);return t
end
local function button(parent,title,x,y,width,fn)
 local b=CreateFrame("Button",nil,parent,"UIPanelButtonTemplate")
 b:SetSize(width,26);b:SetPoint("TOPLEFT",x,y);b:SetText(title);b:SetScript("OnClick",fn);return b
end
local rows={}
local function refresh()
 if not frame then return end
 armed=nil;action:SetText("Review abandonment")
 for _,r in ipairs(rows) do r:Hide() end
 local count=0
 for _,q in ipairs(all()) do
  local d=db()
  if q.allowed and q.color and d[q.color] and (d.completed or not q.complete) then
   count=count+1
   local r=rows[count]
   if not r then
    r=CreateFrame("CheckButton",nil,listing,"UICheckButtonTemplate");r:SetSize(26,26)
    r.text=label(r,"",30,-5);r.text:SetWidth(390);r.text:SetJustifyH("LEFT")
    r:SetScript("OnClick",function(self) excluded[self.questID]=not self:GetChecked();refresh() end)
    rows[count]=r
   end
   r.questID=q.id;r:SetPoint("TOPLEFT",0,-(count-1)*34);r:SetChecked(not excluded[q.id])
   r.text:SetText((q.color=="green" and "|cff40db40" or "|cffaaaaaa").."["..q.level.."] "..q.title.."|r"..(q.complete and " (complete)" or ""));r:Show()
  end
 end
 listing:SetHeight(math.max(1,count*34))
 status:SetText(#candidates().." selected. Uncheck any quest you want to keep.")
end
local function abandon()
 if InCombatLockdown and InCombatLockdown() then say("Finish combat before abandoning quests.");return end
 if not armed then
  armed=candidates()
  if #armed==0 then armed=nil;return end
  status:SetText("Abandon "..#armed.." selected quests? Progress and associated quest items may be lost.")
  action:SetText("Confirm abandon ("..#armed..")")
  return
 end
 local chosen=armed;armed=nil
 local setAbandon=SetAbandonQuest or Q.SetAbandonQuest
 local doAbandon=AbandonQuest or Q.AbandonQuest
 if not setAbandon or not doAbandon then say("This client does not expose quest abandonment. Use your quest log.");refresh();return end
 -- Resolve every quest again by ID; never reuse shifted quest-log indexes.
 local requested={}
 for i=#chosen,1,-1 do
  local wanted=chosen[i]
  for _,q in ipairs(all()) do
   if q.id==wanted.id and matches(q) then
    local ok,err=pcall(function()
     if Q.SetSelectedQuest then Q.SetSelectedQuest(q.id) else SelectQuestLogEntry(q.index) end
     setAbandon()
     local getName=GetAbandonQuestName or Q.GetAbandonQuestName
     if getName and getName()~=q.title then error("Quest selection did not match; stopped.") end
     doAbandon()
    end)
    if not ok then say("Stopped: "..tostring(err));refresh();return end
    requested[q.id]=true
    break
   end
  end
 end
 refresh()
 C_Timer.After(1,function()
  local remaining={};for _,q in ipairs(all()) do remaining[q.id]=true end
  local removed,failed=0,0
  for id in pairs(requested) do if remaining[id] then failed=failed+1 else removed=removed+1 end end
  say(removed.." quests abandoned."..(failed>0 and (" "..failed.." remain; the client may have blocked them. No automatic retries.") or ""))
  refresh()
 end)
end
local function open()
 if not frame then
  frame=CreateFrame("Frame","MAQuestCleanupFrame",UIParent,"BasicFrameTemplateWithInset")
  frame:SetSize(510,530);frame:SetPoint("CENTER");frame:SetMovable(true);frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton");frame:SetScript("OnDragStart",frame.StartMoving);frame:SetScript("OnDragStop",frame.StopMovingOrSizing)
  frame.TitleText:SetText("MA Quest Cleanup")
  label(frame,"Choose quest difficulty, then review the list before abandoning.",18,-38)
  local function check(title,key,x,y)
   local c=CreateFrame("CheckButton",nil,frame,"UICheckButtonTemplate");c:SetPoint("TOPLEFT",x,y);c:SetSize(26,26)
   label(c,title,30,-5);c:SetChecked(db()[key]);c:SetScript("OnClick",function(self)db()[key]=self:GetChecked() and true or false;excluded={};refresh()end)
  end
  check("Gray quests","gray",18,-65);check("Green quests","green",200,-65)
  check("Include completed quests (ready to turn in)","completed",18,-98)
  local scroll=CreateFrame("ScrollFrame",nil,frame,"UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT",18,-140);scroll:SetPoint("BOTTOMRIGHT",-38,105)
  listing=CreateFrame("Frame",nil,scroll);listing:SetSize(440,1);scroll:SetScrollChild(listing)
  status=label(frame,"",18,-438);status:SetWidth(470);status:SetHeight(40);status:SetJustifyH("LEFT")
  action=button(frame,"Review abandonment",18,-487,280,abandon)
  button(frame,"Refresh / Cancel",310,-487,170,refresh)
  frame:SetScript("OnHide",function()armed=nil end)
  table.insert(UISpecialFrames,"MAQuestCleanupFrame")
 end
 frame:Show();refresh()
end
SLASH_MAQUESTCLEANUP1="/maqc"
SLASH_MAQUESTCLEANUP2="/maquests"
SlashCmdList.MAQUESTCLEANUP=open
local events=CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN");events:RegisterEvent("QUEST_LOG_UPDATE")
events:SetScript("OnEvent",function(_,event)
 if event=="PLAYER_LOGIN" then db();say("Use /maqc to review and abandon gray or green quests.")
 elseif frame and frame:IsShown() and not armed then refresh() end
end)
