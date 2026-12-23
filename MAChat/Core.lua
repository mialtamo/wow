local tracked=setmetatable({},{__mode="k"})
local function enabled() return not MAChatDB or MAChatDB.enabled~=false end
local history={}
local states=setmetatable({},{__mode="k"})
local arrowCount=0
local function reset(box)
 states[box]={draft=box:GetText() or ""}
end
local function remember(message)
 if not enabled() or (issecretvalue and issecretvalue(message)) or type(message)~="string" or message=="" then return end
 if history[#history]~=message then
  history[#history+1]=message
  if #history>100 then table.remove(history,1) end
 end
 for box in pairs(states) do states[box]={draft=""} end
end
local function arrow(box,key)
 if not enabled() or (key~="UP" and key~="DOWN") then return end
 if IsAltKeyDown and IsAltKeyDown() then return end
 arrowCount=arrowCount+1
 if #history==0 then return end
 local state=states[box] or {draft=""};states[box]=state
 local index=state.index or (#history+1)
 index=math.max(1,math.min(#history+1,index+(key=="UP" and -1 or 1)))
 state.index=index
 state.writing=true
 box:SetText(history[index] or state.draft)
 box:SetCursorPosition(#(box:GetText() or ""))
 state.writing=false
end
local function apply(box)
 if not box or type(box.SetAltArrowKeyMode)~="function" then return end
 if not tracked[box] then
  tracked[box]=true
  reset(box)
  box:HookScript("OnArrowPressed",arrow)
  box:HookScript("OnEditFocusGained",reset)
  box:HookScript("OnTextChanged",function(self,userInput)
   local state=states[self]
   if state and userInput and not state.writing then state.draft=self:GetText() or "";state.index=nil end
  end)
  box:HookScript("OnShow",apply)
  box:HookScript("OnEditFocusGained",apply)
 end
 box:SetAltArrowKeyMode(not enabled())
end
local function active()
 if ChatFrameUtil and type(ChatFrameUtil.GetActiveChatEditBox)=="function" then
  local box=ChatFrameUtil.GetActiveChatEditBox()
  if box then return box end
 end
 if type(ChatEdit_GetActiveWindow)=="function" then return ChatEdit_GetActiveWindow() end
end
local function scan()
 for i=1,(NUM_CHAT_WINDOWS or 10) do
  local frame=_G["ChatFrame"..i]
  apply(_G["ChatFrame"..i.."EditBox"])
  if frame then apply(frame.editBox);apply(frame.EditBox) end
 end
 apply(active())
end
local events=CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("UPDATE_CHAT_WINDOWS")
events:RegisterEvent("UPDATE_FLOATING_CHAT_WINDOWS")
local chatEvents={"CHAT_MSG_SAY","CHAT_MSG_YELL","CHAT_MSG_PARTY","CHAT_MSG_PARTY_LEADER","CHAT_MSG_RAID","CHAT_MSG_RAID_LEADER","CHAT_MSG_RAID_WARNING","CHAT_MSG_GUILD","CHAT_MSG_OFFICER","CHAT_MSG_CHANNEL","CHAT_MSG_EMOTE","CHAT_MSG_WHISPER_INFORM","CHAT_MSG_INSTANCE_CHAT","CHAT_MSG_INSTANCE_CHAT_LEADER"}
for _,event in ipairs(chatEvents) do events:RegisterEvent(event) end
events:SetScript("OnEvent",function(_,event,...)
 if event:match("^CHAT_MSG_") then
  local message,_,_,_,_,_,_,_,_,_,_,senderGUID=...
  if event=="CHAT_MSG_WHISPER_INFORM" then remember(message)
  elseif not (issecretvalue and issecretvalue(senderGUID)) and senderGUID and senderGUID==UnitGUID("player") then remember(message) end
  return
 end
 MAChatDB=MAChatDB or {enabled=true}
 scan()
 if event=="PLAYER_LOGIN" then
  -- Capture outgoing text on clients that omit the sender GUID in chat events.
  -- Post-hooks observe only; they never replace or invoke the send function.
  if type(hooksecurefunc)=="function" then
   if C_ChatInfo and type(C_ChatInfo.SendChatMessage)=="function" then hooksecurefunc(C_ChatInfo,"SendChatMessage",remember)
   elseif type(SendChatMessage)=="function" then hooksecurefunc("SendChatMessage",remember) end
  end
  if EventRegistry and EventRegistry.RegisterCallback then
   EventRegistry:RegisterCallback("ChatFrame.OnEditBoxShow",function(_,box) apply(box) end,events)
  end
  print("|cffffd58aMA Chat 0.1.2:|r Press Enter, then Up/Down to recall messages. /machat on | off | debug")
 end
end)
-- Catch temporary chat windows and clients that replace their edit boxes after login.
local elapsed=0
events:SetScript("OnUpdate",function(_,delta)
 elapsed=elapsed+delta
 if elapsed<0.2 then return end
 elapsed=0
 local box=active()
 if not box and type(GetCurrentKeyBoardFocus)=="function" then
  local focus=GetCurrentKeyBoardFocus()
  if focus and (tracked[focus] or focus.chatFrame) then box=focus end
 end
 apply(box)
end)
SLASH_MACHAT1="/machat"
SlashCmdList.MACHAT=function(message)
 local command=(message or ""):lower():match("^%s*(.-)%s*$")
 MAChatDB=MAChatDB or {enabled=true}
 if command=="on" then MAChatDB.enabled=true
 elseif command=="off" then MAChatDB.enabled=false
 elseif command=="debug" then
  scan()
  local count=0
  for box in pairs(tracked) do
   count=count+1
   print("MA Chat: "..(box:GetName() or "unnamed input").."; Alt required="..tostring(box.GetAltArrowKeyMode and box:GetAltArrowKeyMode()))
  end
  print("MA Chat 0.1.2: enabled="..tostring(enabled()).."; chat inputs found="..count.."; messages="..#history.."; arrow presses="..arrowCount)
  return
 else
  print("MA Chat: press Enter, then Up for older messages and Down for newer ones. /machat on | off | debug. History starts with messages you send this session.")
  return
 end
 scan()
 print("MA Chat: "..(enabled() and "Up/Down history enabled." or "Alt+Up/Down restored."))
end

