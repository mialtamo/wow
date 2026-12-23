local _,A=...
local panel,body,deleteButton,statusText
local armed,busy
local queuedTest,hardwareDispatch
local refresh
local function db()
 AetherInventoryDB=AetherInventoryDB or {}
 -- Retire the unsafe background action, including previously enabled saves.
 AetherInventoryDB.autoDeleteGrayJunk=false
 AetherInventoryDB.autoDeleteMarked=false
 return AetherInventoryDB
end
local function candidate(item,bag,slot)
 local settings=db()
 if not item or item.isLocked or not item.itemID then return false end
 if A.IsBagItemLocked(item,bag,slot) then return false end
 if settings.junkRules and settings.junkRules[item.itemID]=="keep" then return false end
 local link=item.hyperlink or A.BagLink(bag,slot)
 local category=A.Category(link,item)
 if A.QuestInfo(bag,slot,item,category) or A.UpgradeFor(link) then return false end
 if settings.reviewMarked~=false and settings.autoDeleteItems and settings.autoDeleteItems[item.itemID] then return true end
 return settings.reviewGray~=false and item.quality==0 and A.JunkInfo({item=item,link=link,bag=bag,slot=slot,category=category},false)=="junk"
end
local function guidAt(bag,slot)
 if not (C_Item and C_Item.GetItemGUID and ItemLocation and ItemLocation.CreateFromBagAndSlot) then return end
 local ok,guid=pcall(function() return C_Item.GetItemGUID(ItemLocation:CreateFromBagAndSlot(bag,slot)) end)
 if ok and not (issecretvalue and issecretvalue(guid)) and type(guid)=="string" and guid~="" then return guid end
end
local function findGUID(guid)
 for _,bag in ipairs(A.bagIDs) do
  for slot=1,A.BagSize(bag) do
   if guidAt(bag,slot)==guid then return A.BagInfo(bag,slot),bag,slot end
  end
 end
end
local function message(text)
 if statusText then statusText:SetText(text) end
 print("MA Inventory cleanup: "..text)
end
local function clickDelete()
 if busy or (queuedTest and not hardwareDispatch) then return end
 if InCombatLockdown() or GetCursorInfo() then message("Finish combat and empty your cursor first.");return end
 if A.merchantOpen or A.IsInteractionVisible("bank") or A.IsInteractionVisible("trade") or A.IsInteractionVisible("mail") then message("Close the vendor, bank, trade or mailbox first.");return end
 local pickup=C_Container and C_Container.PickupContainerItem or PickupContainerItem
 if not (pickup and DeleteCursorItem and ClearCursor) then message("Cursor deletion or safe return is unavailable. Nothing was moved.");return end
 if not armed then
  for _,bag in ipairs(A.bagIDs) do
   for slot=1,A.BagSize(bag) do
    local item=A.BagInfo(bag,slot)
    if candidate(item,bag,slot) then
     local guid=guidAt(bag,slot)
     if not guid then message("Cannot identify this exact item safely. Nothing was moved.");return end
     armed={guid=guid,id=item.itemID,count=item.stackCount or 1,link=item.hyperlink or A.BagLink(bag,slot)}
     message("Permanently delete "..(armed.link or tostring(armed.id)).." x"..armed.count.."? Click Arm, then use a normal key or world click to delete this stack.")
     deleteButton:SetText("Arm one-stack input test")
     return
    end
   end
  end
  message("No eligible items.");return
 end
 if not hardwareDispatch then
  queuedTest=armed;armed=nil
  deleteButton:SetText("Waiting for world click / key")
  message("One-stack test armed. Close chat, then press a normal key or click the game world. Escape cancels. Only the reviewed stack is eligible.")
  return
 end
 local target=armed;armed=nil
 local item,bag,slot=findGUID(target.guid)
 if not item or not candidate(item,bag,slot) or item.itemID~=target.id or (item.stackCount or 1)~=target.count or (item.hyperlink or A.BagLink(bag,slot))~=target.link then
  message("Item changed or became protected. Review it again.");refresh();return
 end
 busy=true;deleteButton:Disable()
 -- This route runs only inside the Confirm button's real click.
 -- Empty cursor and exact GUID/count were checked above; no timers pick up items.
 local picked=false
 local ok,err=pcall(function()
  pickup(bag,slot)
  local kind,id=GetCursorInfo()
  if kind~="item" or id~=target.id then error("Pickup was not the reviewed item; deletion skipped.") end
  picked=true
  DeleteCursorItem()
 end)
 -- A refused deletion must not strand our item on the cursor.
 local cursorKind,cursorID=GetCursorInfo()
 if cursorKind=="item" and cursorID==target.id then
  local restored=pcall(ClearCursor)
  if not restored or GetCursorInfo() then
   busy=false;message("Deletion stopped. Return the cursor item to its bag manually.");refresh();return
  end
 end
 if not ok then busy=false;message("Cursor deletion refused; item return attempted. "..tostring(err));refresh();return end
 if not picked then busy=false;message("No verified item was picked up. Nothing deleted.");refresh();return end
 C_Timer.After(1,function()
  busy=false
  local remaining=findGUID(target.guid)
  message(remaining and "Item is still in your bags: deletion was not confirmed. No automatic retry." or "Deleted the reviewed stack.")
  refresh()
 end)
end
local function ordinaryInput(_,key)
 if not queuedTest then return end
 if key=="ESCAPE" then queuedTest=nil;armed=nil;message("Input test cancelled.");refresh();return end
 if key=="LSHIFT" or key=="RSHIFT" or key=="LCTRL" or key=="RCTRL" or key=="LALT" or key=="RALT" then return end
 local focus=GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus()
 if focus then return end
 -- Consume the request once, even on a restriction or changed-item refusal.
 local target=queuedTest;queuedTest=nil
 armed=target;hardwareDispatch=true
 clickDelete()
 hardwareDispatch=false;armed=nil
 refresh()
end
local input=CreateFrame("Frame",nil,UIParent)
input:EnableKeyboard(true);input:SetPropagateKeyboardInput(true)
input:SetScript("OnKeyDown",ordinaryInput)
if WorldFrame then WorldFrame:HookScript("OnMouseDown",ordinaryInput) end
refresh=function()
 if not panel or not panel:IsShown() then return end
 local lines={"Review one stack, arm the input test, then press a normal key or click the world. Escape cancels. Each test attempts only that stack. If deletion is blocked, the picked-up item is returned to its bag.","","Cleanup candidates (bag 0 = Backpack):"}
 local count=0
 for _,bag in ipairs(A.bagIDs) do
  for slot=1,A.BagSize(bag) do
   local item=A.BagInfo(bag,slot)
   if candidate(item,bag,slot) then
    count=count+1
    lines[#lines+1]="Bag "..bag..", slot "..slot..": "..(item.hyperlink or A.BagLink(bag,slot) or tostring(item.itemID)).." x"..(item.stackCount or 1)
   end
  end
 end
 if count==0 then lines[#lines+1]="No eligible items." end
 if deleteButton then deleteButton:SetText(armed and "Confirm delete this stack" or "Review next stack");deleteButton:SetEnabled(not busy and count>0) end
 body:SetText(table.concat(lines,"\n"))
 body:SetHeight(math.max(280,body:GetStringHeight()+20))
 if panel.cleanupContent then panel.cleanupContent:SetHeight(body:GetHeight()) end
end
function A.ShowCleanupReview()
 db()
 if not panel then
  panel=CreateFrame("Frame","MAInventoryCleanupReview",UIParent,"BasicFrameTemplateWithInset")
  panel:SetSize(510,480);panel:SetPoint("CENTER");panel:SetFrameStrata("DIALOG");panel.TitleText:SetText("MA Inventory - Click cleanup")
  local scroll=CreateFrame("ScrollFrame",nil,panel,"UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT",18,-40);scroll:SetPoint("BOTTOMRIGHT",-36,120)
  local content=CreateFrame("Frame",nil,scroll);content:SetSize(450,380);scroll:SetScrollChild(content)
  body=content:CreateFontString(nil,"OVERLAY","GameFontHighlight")
  body:SetPoint("TOPLEFT");body:SetWidth(450);body:SetJustifyH("LEFT");body:SetJustifyV("TOP");body:SetSpacing(5)

  deleteButton=CreateFrame("Button",nil,panel,"UIPanelButtonTemplate")
  deleteButton:SetSize(260,28);deleteButton:SetPoint("BOTTOMLEFT",18,18);deleteButton:SetScript("OnClick",clickDelete)
  local cancel=CreateFrame("Button",nil,panel,"UIPanelButtonTemplate")
  cancel:SetSize(180,28);cancel:SetPoint("BOTTOMRIGHT",-18,18);cancel:SetText("Cancel / Refresh")
  cancel:SetScript("OnClick",function()armed=nil;queuedTest=nil;statusText:SetText("");refresh()end)
  statusText=panel:CreateFontString(nil,"OVERLAY","GameFontHighlight")
  statusText:SetPoint("BOTTOMLEFT",18,52);statusText:SetSize(470,60);statusText:SetJustifyH("LEFT")
  panel:HookScript("OnHide",function()armed=nil;queuedTest=nil end)
  panel:HookScript("OnShow",refresh)
  panel.cleanupContent=content
  table.insert(UISpecialFrames,"MAInventoryCleanupReview")
 end
 panel:Show();refresh();panel.cleanupContent:SetHeight(body:GetHeight())
end
A.ScheduleJunkDeletion=function()db();refresh()end
local original=A.CreateExtraSettings
A.CreateExtraSettings=function(parent,button,label)
 original(parent,button,label)
 local function toggle(key,title,y)
  local b=button(parent,"",8,y,340,28,function(self)
   local settings=db();settings[key]=not (settings[key]~=false)
   self.label:SetText(title..(settings[key]~=false and "ON" or "OFF"));refresh()
  end)
  b.label:SetText(title..(db()[key]~=false and "ON" or "OFF"))
 end
 toggle("reviewGray","Include gray junk in cleanup: ",-792)
 toggle("reviewMarked","Include marked items in cleanup: ",-830)
 button(parent,"Review / delete cleanup items",8,-871,340,28,A.ShowCleanupReview)
 local note=label(parent,"Background deletion is disabled. Cleanup attempts one reviewed stack per real click and returns it if deletion is blocked. Right-click the small lock icon to mark an item for cleanup. Locked, Always Keep, quest items and detected upgrades are excluded.",10,{1,.78,.55})
 note:SetPoint("TOPLEFT",8,-914);note:SetWidth(340);note:SetHeight(120);note:SetWordWrap(true)
end
local events=CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN");events:RegisterEvent("BAG_UPDATE_DELAYED")
events:SetScript("OnEvent",function()db();refresh();if panel then panel.cleanupContent:SetHeight(body:GetHeight()) end end)
SLASH_MAINVENTORYCLEANUP1="/aicleanup"
SlashCmdList.MAINVENTORYCLEANUP=A.ShowCleanupReview

