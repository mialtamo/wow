local addonName,A=...
local function state(object,key)
 if not object or type(issecurevariable)~="function" then return "unavailable" end
 local ok,secure,source=pcall(issecurevariable,object,key)
 if not ok then return "unavailable" end
 return secure and "secure" or ("tainted:"..tostring(source or "unknown"))
end
local function capture(event)
 if not AetherInventoryDB then return end
 local fields={event=event,time=date("%Y-%m-%d %H:%M:%S"),bagOwner=state(_G,"FRAME_THAT_OPENED_BAGS"),bankPurchaseHandler=state(StaticPopupDialogs and StaticPopupDialogs.CONFIRM_BUY_BANK_TAB,"OnAccept"),bankType=state(BankFrame and BankFrame.BankPanel,"bankType"),bankMethod=state(BankFrame,"GetActiveBankType"),auctionMode=state(AuctionHouseFrame,"displayMode"),containerClick=state(_G,"ContainerFrameItemButton_OnClick"),auctionGlobal=state(_G,"AuctionHouseFrame"),bankGlobal=state(_G,"BankFrame")}
 local log=AetherInventoryDB.itemUseDiagnostics or {};AetherInventoryDB.itemUseDiagnostics=log
 log[#log+1]=fields;if #log>30 then table.remove(log,1) end
 return fields
end
-- A single UI update can block the same operation on several bag slots.
-- Store one record per burst and preserve the last block across routine events.
local lastBlock,lastSeen,lastNotice
local function blocked(event,action)
 local task=A.activeBagTask
 if task then task.blocked=true end
 if not AetherInventoryDB then return end
 if (issecretvalue and issecretvalue(action)) or type(action)~="string" or action=="" then action="unknown action" end
 local now=GetTime()
 local source=task and task.name
 if lastBlock and lastBlock.action==action and lastBlock.source==source and now-lastSeen<30 then
  lastBlock.count=lastBlock.count+1
  lastBlock.time=date("%Y-%m-%d %H:%M:%S")
  lastSeen=now
  return
 end
 local row=capture(event)
 row.action=action
 row.source=source
 row.count=1
 row.combat=InCombatLockdown() and true or false
 row.bagsOpen=AetherInventory_Main and AetherInventory_Main:IsShown() or false
 row.version=A.version
 lastBlock,lastSeen=row,now
 AetherInventoryDB.lastBlockedAction=row
 if not lastNotice or now-lastNotice>=5 then
  lastNotice=now
  local status=(source=="Auto-sort" or source=="Auto-Merge") and (source.." paused. ") or ""
  print("MA Inventory: WoW blocked "..action..". "..status.."Type /aiusecheck for details.")
 end
end
local events=CreateFrame("Frame")
for _,event in ipairs({"PLAYER_LOGIN","BANKFRAME_OPENED","BANKFRAME_CLOSED","AUCTION_HOUSE_SHOW","AUCTION_HOUSE_CLOSED","MERCHANT_SHOW","MERCHANT_CLOSED","ADDON_ACTION_BLOCKED","ADDON_ACTION_FORBIDDEN"})do events:RegisterEvent(event)end
events:SetScript("OnEvent",function(_,event,addon,action)
 if event=="ADDON_ACTION_BLOCKED" or event=="ADDON_ACTION_FORBIDDEN" then
  if addon==addonName then blocked(event,action) end
 else C_Timer.After(0,function()capture(event)end) end
end)
SLASH_MAITEMUSECHECK1="/aiusecheck"
SlashCmdList.MAITEMUSECHECK=function()
 local row=capture("manual check")
 if not row then return end
 print("MA Inventory item-use check "..tostring(A.version))
 local log=AetherInventoryDB.itemUseDiagnostics or {}
 local last=AetherInventoryDB.lastBlockedAction
 if not last then
  for i=#log,1,-1 do if log[i].action then last=log[i];break end end
 end
 if last then
  print("Last blocked action: "..last.action.." ("..last.time..")"..(last.count and last.count>1 and " x"..last.count or ""))
  if last.version then
   print("MA Inventory "..last.version.." at the time: "..(last.source and last.source..", " or "").."combat="..tostring(last.combat)..", bags open="..tostring(last.bagsOpen))
  end
 else print("No blocked MA Inventory action recorded.") end
 for _,key in ipairs({"bagOwner","bankPurchaseHandler","bankType","bankMethod","auctionMode","containerClick","auctionGlobal","bankGlobal"})do print(key..": "..row[key])end
end
