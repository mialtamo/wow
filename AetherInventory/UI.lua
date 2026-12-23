local _, A = ...
local floor, ceil, max, min = math.floor, math.ceil, math.max, math.min
local tinsert = table.insert
local FRAME_W, FRAME_H = 1180, 780
local GOLD, LIGHT, MUTED, TEAL = {1,.84,.55}, {1,1,1}, {0.60,0.56,0.73}, {0.37,0.96,0.76}
local frame, mainText, model, upgradeText, summaryText, statText, gearStatText, scrollFrame, scrollContent
local upgradeScroll, upgradeContent, upgradeHeading
local searchBox, footerText, footerGoldText
local donatePopup, donateURLBox
local equippedWidgets, bagSections, filterButtons = {}, {}, {}
local currentSnapshot, filter = nil, "All"
local emptyFilterText
local gearElements, characterTabs, characterScroll, characterContent = {}, {}, nil, nil
local settingsPage, settingsSwatches, panelTexture, petPage, petFields, petModel, petXPBar, petXPLabel
local characterPage="Gear"
local pageRows={}
local keyToggleButton
local toggleBindButtons={}
local categories={"All","Equipment","Consumables","Materials","Quest","Junk","Recent","Soulbound"}
local characterPages={"Gear","Stats","Reputation","Skills","Currency","Titles","Pet","Settings"}
local DEFAULT_BINDING_ACTIONS={B="TOGGLEBACKPACK",C="TOGGLECHARACTER0"}
local slotW,gap=40,5
local UIReady=false
local merchantOpenedInventory=false
local primingInventory=false
local autoSortEnabled=true
local autoSortPending,autoSortSettling,autoSortRunning=false,false,false
local autoSortDelay=0
local autoSortSeeded=false
local lastAutoSortSignature
local autoSortWaitForCursor=false
local recentCounts,recentItems={},{}
local recentLifetime=90
local recentSeeded=false
local rightClickDiagnostics=false
local DEFAULT_COLORS={
  window={1,1,1,1}, bag={.10,.078,.15,.75}, header={.18,.11,.27,.96}, slot={.10,.08,.15,.93},
}

local function uiColor(key)
  AetherInventoryDB=AetherInventoryDB or {}
  AetherInventoryDB.colors=AetherInventoryDB.colors or {}
  local color=AetherInventoryDB.colors[key]
  if type(color)~="table" then
    color={DEFAULT_COLORS[key][1],DEFAULT_COLORS[key][2],DEFAULT_COLORS[key][3],DEFAULT_COLORS[key][4]}
    AetherInventoryDB.colors[key]=color
  end
  for i=1,4 do
    if type(color[i])~="number" then color[i]=DEFAULT_COLORS[key][i] end
    color[i]=max(0,min(1,color[i]))
  end
  return color
end

local function applySavedColors()
  if panelTexture then
    local c=uiColor("window")
    panelTexture:SetVertexColor(c[1],c[2],c[3]);panelTexture:SetAlpha(c[4])
  end
  local bag,header,slot=uiColor("bag"),uiColor("header"),uiColor("slot")
  for _,section in pairs(bagSections) do
    if section.bg then section.bg:SetColorTexture(unpack(bag)) end
    if section.header then section.header:SetColorTexture(unpack(header)) end
    for _,button in ipairs(section.slots) do
      if button.bg then button.bg:SetColorTexture(unpack(slot)) end
      if button.core then button.core:SetColorTexture(unpack(slot)) end
    end
  end
  if settingsSwatches then
    for key,swatch in pairs(settingsSwatches) do swatch:SetColorTexture(unpack(uiColor(key))) end
  end
end

local function textLabel(parent,str,size,color)
  local t=parent:CreateFontString(nil,"OVERLAY")
  t:SetFont("Fonts\\FRIZQT__.TTF",size or 12,"OUTLINE")
  t:SetTextColor(unpack(color or LIGHT))
  t:SetText(str or "")
  t:SetJustifyH("LEFT")
  return t
end
local function tint(parent,layer,r,g,b,a)
  local tex=parent:CreateTexture(nil,layer or "BACKGROUND")
  tex:SetColorTexture(r,g,b,a or 1)
  return tex
end
local function line(parent,x,y,w,r,g,b,a)
  local t=tint(parent,"BORDER",r or .77,g or .56,b or .35,a or .70)
  t:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
  t:SetSize(w,1)
  return t
end
local function makeButton(parent,str,x,y,w,h,cb,template)
  local b=CreateFrame("Button",nil,parent,template)
  b:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
  b:SetSize(w,h)
  local bg=tint(b,"BACKGROUND",.15,.11,.23,.90);bg:SetAllPoints()
  local border=tint(b,"BORDER",.63,.44,.75,.48);border:SetPoint("BOTTOMLEFT",0,0);border:SetPoint("BOTTOMRIGHT",0,0);border:SetHeight(2)
  local label=textLabel(b,str,12,{.94,.82,.58}); label:SetPoint("CENTER")
  b.label=label
  b:SetScript("OnEnter",function() bg:SetColorTexture(.24,.17,.34,.96) end)
  b:SetScript("OnLeave",function() bg:SetColorTexture(.15,.11,.23,.90) end)
  if cb then b:SetScript("OnClick",cb) end
  return b
end
local bagLayoutSignature
local function sortBags(manual)
  if A.StackTransferPending() then
    if manual then print("MA Inventory: wait for the stack transfer to finish.") end
    return false
  end
  if InCombatLockdown() then
    if manual then print("MA Inventory: sort after combat.") end
    return false
  end
  if type(GetCursorInfo)=="function" and GetCursorInfo() then
    if manual then print("MA Inventory: put down the item on your cursor first.") end
    return false
  end
  local sorter=C_Container and C_Container.SortBags
  if type(sorter)~="function" then
    if manual then print("MA Inventory: Blizzard sorting is unavailable on this client.") end
    return false
  end
  local ok,result,blocked=A.TryBagTask(manual and "Sort Once" or "Auto-sort",sorter)
  if blocked and not manual then
    A.autoSortPaused=true
    if A.autoSortButton then A.autoSortButton.label:SetText("Retry Auto-sort") end
  end
  if not ok or result==false then
    A.lastSortReport="Blizzard declined the sorting request."
    if manual and not blocked then print("MA Inventory: "..A.lastSortReport) end
    return false
  end
  A.lastSortReport="Sorting requested using Blizzard's bag sorter."
  return true
end
local function setAutoSort(enabled)
  if InCombatLockdown() then
    print("MA Inventory: auto-sort can only be changed out of combat.")
    return
  end
  autoSortEnabled=enabled
  A.autoSortPaused=nil
  AetherInventoryDB=AetherInventoryDB or {}
  AetherInventoryDB.autoSortEnabled=enabled
  if A.autoSortButton then A.autoSortButton.label:SetText(enabled and "Auto-sort: On" or "Auto-sort: Off") end
  if enabled then
    lastAutoSortSignature=nil -- Enabling must sort the existing contents too.
    autoSortSeeded=true
    autoSortPending=true;autoSortSettling=false;autoSortDelay=A.SortDelay()
  else
    AetherInventoryDB.rarityOrder=false
    if A.rarityViewButton then A.rarityViewButton.label:SetText("Order: Bag and slot") end
    autoSortPending=false;autoSortSettling=false;autoSortDelay=0
    if A.Refresh then A.Refresh() end
  end
end

bagLayoutSignature=function()
  local entries={}
  for _,bag in ipairs(A.bagIDs) do
    local size=A.BagSize(bag)
    for slot=1,size do
      local item=A.BagInfo(bag,slot)
      if item then
        entries[#entries+1]=bag..":"..slot..":"..tostring(item.itemID or item.hyperlink or "?")..":"..tostring(item.stackCount or 1)
      end
    end
  end
  return table.concat(entries,"|")
end
local function cursorHasItem()
  if type(CursorHasItem)=="function" then
    local ok,hasItem=pcall(CursorHasItem)
    if ok then return hasItem==true end
  end
  if type(GetCursorInfo)=="function" then
    local ok,kind=pcall(GetCursorInfo)
    if ok then return kind~=nil end
  end
  return false
end
local function queueAutoSort()
  if AetherInventoryDB and AetherInventoryDB.rarityOrder then A.rarityReorderAt=GetTime()+A.SortDelay() end
  if not autoSortEnabled or autoSortRunning or A.autoSortPaused then return end
  if not autoSortSeeded then
    lastAutoSortSignature=bagLayoutSignature()
    autoSortSeeded=true
    return
  end
  if not autoSortPending then
    autoSortPending=true;autoSortSettling=false;autoSortDelay=A.SortDelay()
  elseif not autoSortSettling then
    autoSortDelay=A.SortDelay()
  end
end
local function runQueuedAutoSort()
  if A.PauseSortAtVendor() then autoSortDelay=A.SortDelay();return end
  if not autoSortEnabled then autoSortPending=false;autoSortSettling=false;return end
  if InCombatLockdown() or cursorHasItem() then
    autoSortPending=true;autoSortDelay=A.SortDelay();return
  end
  for _,bag in ipairs(A.bagIDs) do
    for slot=1,A.BagSize(bag) do
      local item=A.BagInfo(bag,slot)
      if item and item.isLocked then autoSortPending=true;autoSortDelay=A.SortDelay();return end
    end
  end
  if autoSortSettling then
    lastAutoSortSignature=bagLayoutSignature()
    autoSortSettling=false;autoSortPending=false
    return
  end
  autoSortPending=false
  if not autoSortEnabled then return end
  if InCombatLockdown() then return end
  if cursorHasItem() then
    autoSortPending=true;autoSortDelay=A.SortDelay();autoSortWaitForCursor=true
    return
  end
  autoSortWaitForCursor=false
  local signature=bagLayoutSignature()
  if signature==lastAutoSortSignature then return end
  autoSortRunning=true
  local sorted=sortBags()
  autoSortRunning=false
  if sorted then
    autoSortPending=true;autoSortSettling=true;autoSortDelay=.5
  else
    lastAutoSortSignature=signature
  end
end

local function bagItemIdentity(item,bag,slot)
  -- Item IDs stay stable when names/links finish loading and stacks move.
  local key=item and item.itemID
  if not key then key=tonumber(((item and item.hyperlink) or A.BagLink(bag,slot) or ""):match("item:(%d+)")) end
  return key and tostring(key) or nil
end
local function itemLockKey(item,bag,slot,inventorySlot)
  local link=item and item.hyperlink
  local id=item and item.itemID or tonumber((link or ""):match("item:(%d+)"))
  local location
  if ItemLocation then
    local make=inventorySlot~=nil and ItemLocation.CreateFromEquipmentSlot or ItemLocation.CreateFromBagAndSlot
    if type(make)=="function" then
      local ok,value=pcall(make,ItemLocation,inventorySlot or bag,slot)
      if ok then location=value end
    end
  end
  local guid
  if location and C_Item and type(C_Item.GetItemGUID)=="function" then
    local ok,value=pcall(C_Item.GetItemGUID,location)
    if ok and not (issecretvalue and issecretvalue(value)) and type(value)=="string" and value~="" then guid="guid:"..value end
  end
  local fallback=id and ("itemID:"..id) or (link and "item:"..link)
  local db=AetherInventoryDB
  if not db then return guid or fallback end
  db.lockIdentities=db.lockIdentities or {}
  local locks=db.lockedItems or {}
  -- Remember instance identities through equipment moves and temporary GUID gaps.
  if guid and id then db.lockIdentities[guid]=id end
  local legacy=link and "item:"..link
  if legacy and locks[legacy] then return legacy end
  if id and locks["item:"..id] then return "item:"..id end
  if fallback and locks[fallback] then return fallback end
  if guid then return guid end
  -- Without an instance GUID, conservatively preserve protection on matching gear.
  if id then
    for key,knownID in pairs(db.lockIdentities) do
      if knownID==id and locks[key] then return key end
    end
  end
  return fallback
end
local function isBagItemLocked(item,bag,slot)
  local key=itemLockKey(item,bag,slot)
  return key~=nil and AetherInventoryDB and AetherInventoryDB.lockedItems
    and AetherInventoryDB.lockedItems[key]==true or false
end
A.IsBagItemLocked=isBagItemLocked
local function scanRecentItems()
  local counts={}
  for _,bag in ipairs(A.bagIDs) do
    for slot=1,A.BagSize(bag) do
      local item=A.BagInfo(bag,slot)
      if item then
        itemLockKey(item,bag,slot)
        local key=bagItemIdentity(item,bag,slot)
        if key then counts[key]=(counts[key] or 0)+(tonumber(item.stackCount) or 1) end
      end
    end
  end
  -- Ownership includes equipped items: taking gear off is not acquisition.
  for inventorySlot=0,19 do
    local id=GetInventoryItemID("player",inventorySlot)
    if not (issecretvalue and issecretvalue(id)) and id then
      local key=tostring(id)
      local count=GetInventoryItemCount("player",inventorySlot)
      if (issecretvalue and issecretvalue(count)) or not count then count=1 end
      counts[key]=(counts[key] or 0)+math.max(1,count)
      itemLockKey({itemID=id,hyperlink=GetInventoryItemLink("player",inventorySlot)},nil,nil,inventorySlot)
    end
  end
  local now=GetTime()
  if recentSeeded then
    for key,count in pairs(counts) do
      if not recentCounts[key] or count>recentCounts[key] then recentItems[key]=now+recentLifetime end
    end
  end
  recentCounts=counts
  recentSeeded=true
  for key,expires in pairs(recentItems) do if expires<=now then recentItems[key]=nil end end
end
local function isRecentItem(data)
  if not data then return false end
  local key=bagItemIdentity(data.item,data.bag,data.slot)
  return key~=nil and (recentItems[key] or 0)>GetTime()
end

local function merchantIsOpen()
  return MerchantFrame and MerchantFrame.IsShown and MerchantFrame:IsShown() or false
end

function A.IsInteractionVisible(kind)
  local function shown(window)return window and window.IsShown and window:IsShown() or false end
  if kind=="bank" then return shown(BankFrame) end
  if kind=="mail" then return shown(MailFrame) end
  if kind=="trade" then return shown(TradeFrame) end
  if kind=="auction" then return shown(AuctionFrame) or shown(AuctionHouseFrame) end
  return false
end
function A.ResumePendingInteraction()
  local kind=A.pendingInteractionOpen
  A.pendingInteractionOpen=nil
  for active in pairs(A.openInteractions or {}) do
    if not A.IsInteractionVisible(active) then A.openInteractions[active]=nil end
  end
  if kind and A.openInteractions and A.openInteractions[kind] and A.IsInteractionVisible(kind) then
    A.OpenInteractionInventory(kind)
  end
end
function A.OpenInteractionInventory(kind)
  A.openInteractions=A.openInteractions or {}
  if not A.IsInteractionVisible(kind) then
    A.openInteractions[kind]=nil
    if A.pendingInteractionOpen==kind then A.pendingInteractionOpen=nil end
    return
  end
  A.openInteractions[kind]=true
  if InCombatLockdown() then A.pendingInteractionOpen=kind;return end
  A.pendingInteractionOpen=nil
  if not UIReady then A.CreateUI() end
  if not frame then return end
  if not frame:IsShown() or primingInventory then merchantOpenedInventory=true end
  primingInventory=false
  frame:SetAlpha(1);frame:Show();frame:Raise();A.Refresh()
  if kind=="bank" or kind=="auction" then A.QueueVendorBagSuppression() end
end
-- Do not call CloseAllBags from addon code. It writes FRAME_THAT_OPENED_BAGS,
-- which Blizzard reads on subsequent bank opens before setting bankType.
-- Deferring the call does not prevent this persistent taint.
function A.InstallInteractionBagHook()
  -- Native bags retain their own ownership and visibility lifecycle.
end
function A.QueueInteractionInventory(kind)
  A.openInteractions=A.openInteractions or {}
  A.openInteractions[kind]=true
  -- Run after Blizzard completes its native bank/auction event handlers.
  -- Never refresh secure item buttons from an OpenAllBags post-hook.
  if C_Timer and C_Timer.After then C_Timer.After(0,function()
    if A.openInteractions and A.openInteractions[kind] then
      A.OpenInteractionInventory(kind)

    end
  end) else A.OpenInteractionInventory(kind) end
end
function A.CloseInteractionInventory(kind)
  if A.pendingInteractionOpen==kind then A.pendingInteractionOpen=nil end
  if A.openInteractions then A.openInteractions[kind]=nil end
  if A.openInteractions and next(A.openInteractions) then return end
  if not InCombatLockdown() and merchantOpenedInventory and frame then frame:Hide() end
  merchantOpenedInventory=false
end

-- Suppress vendor bag visuals in OnShow, before the next rendered frame.
-- Never call CloseAllBags or change the native bag opener state.
local vendorNormalBagsRequested=false
local vendorBagHooks=setmetatable({},{__mode="k"})
local function hideVendorBag(bag)
  if vendorNormalBagsRequested or InCombatLockdown() then return end
  if not (A.merchantOpen or merchantIsOpen() or A.IsInteractionVisible("bank") or A.IsInteractionVisible("auction")) then return end
  if bag~=ContainerFrameCombinedBags then
    local id=bag.GetBagID and bag:GetBagID() or bag:GetID()
    if (issecretvalue and issecretvalue(id)) or type(id)~="number" or id<0 or id>5 then return end
  end
  if bag:IsShown() then bag:Hide() end
end
local function installMerchantBagCloseHook()
  local function install(bag)
    if bag and not vendorBagHooks[bag] then
      bag:HookScript("OnShow",hideVendorBag)
      vendorBagHooks[bag]=true
    end
  end
  for i=1,(NUM_CONTAINER_FRAMES or 13) do install(_G["ContainerFrame"..i]) end
  install(ContainerFrameCombinedBags)
end
function A.QueueVendorBagSuppression()
  installMerchantBagCloseHook()
  for bag in pairs(vendorBagHooks) do hideVendorBag(bag) end
end

function A.SetSlotMouseEnabled(button,locked)
  if InCombatLockdown() then return end
  -- Sale protection applies only while a merchant is open. Native use and
  -- equipment interactions remain available everywhere else.
  locked=locked and A.merchantOpen==true
  if button.SetMouseClickEnabled and button.SetMouseMotionEnabled then
    button:SetMouseClickEnabled(not locked)
    button:SetMouseMotionEnabled(true)
  else
    button:EnableMouse(not locked)
  end
end
function A.ClearNativeNewItemGlow(button)
  -- Native template decorations start independently of our acquisition tracker.
  -- Keep only MA's NEW badge; do not change Blizzard's global new-item records.
  for _,key in ipairs({"newitemglowAnim","flashAnim"}) do
    if button[key] then button[key]:Stop() end
  end
  for _,key in ipairs({"NewItemTexture","BattlepayItemTexture","flash"}) do
    if button[key] then button[key]:Hide() end
  end
end
local function setBagActionMode()
  if InCombatLockdown() then return end
  for _,section in pairs(bagSections) do
    for _,button in ipairs(section.slots) do
      local item=A.BagInfo(button:GetBagID(),button:GetID())
      local locked=item and isBagItemLocked(item,button:GetBagID(),button:GetID())
      -- Locked items ignore mouse actions; the small child lock button remains
      -- clickable so the player can unlock them. Native Blizzard item buttons
      -- handle use, item-target spells, and merchant sales from the actual slot.
      A.SetSlotMouseEnabled(button,locked)
    end
  end
end

local function toggleBagItemLock(lockButton)
  local slotButton=lockButton and lockButton:GetParent()
  local data=slotButton and slotButton.aetherData
  if not data or not data.item then return end
  local key=itemLockKey(data.item,data.bag,data.slot)
  if not key then
    print("MA Inventory: this item could not be identified, so it was not locked.")
    return
  end
  AetherInventoryDB=AetherInventoryDB or {}
  AetherInventoryDB.lockedItems=AetherInventoryDB.lockedItems or {}
  if InCombatLockdown() then
    A.pendingItemLocks=A.pendingItemLocks or {}
    local desired=A.pendingItemLocks[key]
    if desired==nil then desired=AetherInventoryDB.lockedItems[key]==true end
    A.pendingItemLocks[key]=not desired
    print("MA Inventory: "..(not desired and "lock" or "unlock").." queued for after combat. Current protection stays unchanged until then.")
    if A.RefreshCombat then A.RefreshCombat() end
    return
  end
  if AetherInventoryDB.lockedItems[key] then AetherInventoryDB.lockedItems[key]=nil
  else AetherInventoryDB.lockedItems[key]=true end
  setBagActionMode()
  if A.Refresh then A.Refresh() end
end
function A.ApplyPendingLocks()
  if InCombatLockdown() or not A.pendingItemLocks then return end
  AetherInventoryDB.lockedItems=AetherInventoryDB.lockedItems or {}
  for key,desired in pairs(A.pendingItemLocks) do AetherInventoryDB.lockedItems[key]=desired or nil end
  A.pendingItemLocks=nil
  setBagActionMode()
  print("MA Inventory: queued item-lock changes applied.")
end
local function readableValue(value)
  -- Restricted results can still have type number/string. Test before branching,
  -- formatting, comparing, or doing arithmetic with any value from these APIs.
  if type(issecretvalue)=="function" and issecretvalue(value) then return nil end
  return value
end
local function apiValue(fn,...)
  if type(fn)~="function" then return nil end
  local ok,a,b,c,d=pcall(fn,...)
  if ok then return readableValue(a),readableValue(b),readableValue(c),readableValue(d) end
end
local function displayedMovementSpeed(unit)
  local current,run,flight,swim=apiValue(GetUnitSpeed,unit)
  local speed=run
  if unit=="player" and apiValue(IsSwimming) then speed=swim
  elseif unit=="player" and apiValue(IsFlying) then speed=flight end
  -- Show the movement stat even at rest; the first return is instantaneous speed.
  if type(speed)=="number" then return speed end
  if type(current)=="number" and current>0 then return current end
end
local DURABILITY_WARNING_PERCENT=20
local function durabilityState(current,maximum)
  local ok,state,percent=pcall(function()
    if type(current)~="number" or type(maximum)~="number" or maximum<=0 then return nil end
    local pct=floor(max(0,min(1,current/maximum))*100+0.5)
    if current<=0 then return "broken",0 end
    if pct<=DURABILITY_WARNING_PERCENT then return "low",pct end
    return nil,pct
  end)
  if ok then return state,percent end
end
local function equipmentDurability(slot)
  local current,maximum=apiValue(GetInventoryItemDurability,"player",slot)
  return durabilityState(current,maximum)
end
local function bagItemDurability(bag,slot)
  local container=C_Container
  local current,maximum=apiValue(container and container.GetContainerItemDurability,bag,slot)
  return durabilityState(current,maximum)
end
local function makeDurabilityBadge(parent)
  local bg=tint(parent,"OVERLAY",.62,.08,.12,.96)
  bg:SetSize(38,10);bg:SetPoint("BOTTOM",parent,"BOTTOM",0,2)
  local label=textLabel(parent,"",7,LIGHT)
  label:SetPoint("CENTER",bg,"CENTER",0,0);label:SetSize(38,10)
  bg:SetDrawLayer("OVERLAY",6);label:SetDrawLayer("OVERLAY",7)
  bg:Hide();label:Hide()
  return {bg=bg,label=label}
end
local function showDurabilityBadge(badge,state,percent,showDamage)
  if not badge then return end
  if state=="broken" then
    badge.bg:SetColorTexture(.68,.07,.12,.98)
    badge.label:SetText("BROKEN");badge.label:SetTextColor(1,.90,.86,1)
    badge.bg:Show();badge.label:Show()
  elseif state=="low" then
    badge.bg:SetColorTexture(.72,.39,.06,.98)
    badge.label:SetText("LOW "..tostring(percent).."%")
    badge.label:SetTextColor(1,.95,.78,1)
    badge.bg:Show();badge.label:Show()
  elseif showDamage and type(percent)=="number" and percent<100 then
    badge.bg:SetColorTexture(.07,.09,.13,.96)
    badge.label:SetText(tostring(percent).."%")
    if percent<=50 then badge.label:SetTextColor(1,.78,.25,1)
    else badge.label:SetTextColor(.65,1,.72,1) end
    badge.bg:Show();badge.label:Show()
  else
    badge.bg:Hide();badge.label:Hide()
  end
end
local function collectPageLines(page)
  if page=="Stats" then return A.StatLines() end
  local lines={}
  local function section(s) lines[#lines+1]={text=s,kind="section"} end
  local function row(k,v)
    local styled=page=="Stats" or page=="Currency" or page=="Titles"
    local value=tostring(v==nil and "—" or v)
    local text=styled and ("|cffffd58a"..k.."|r  |cffffffff"..value.."|r") or (k..":  "..value)
    if page=="Titles" and v==nil then text="|cffffffff"..k.."|r" end
    if page=="Currency" and type(v)=="number" then
      lines[#lines+1]={text=k,value=value,kind="value"};return
    end
    lines[#lines+1]={text=text,kind="row"}
  end
  if page=="Stats" then
    section("GENERAL")
    local hp,hpm=apiValue(UnitHealth,"player"),apiValue(UnitHealthMax,"player")
    row("Health",hp and hpm and (hp.." / "..hpm) or hp)
    local power,pmax=apiValue(UnitPower,"player"),apiValue(UnitPowerMax,"player")
    row("Mana / Power",power and pmax and (power.." / "..pmax) or power)
    local speed=displayedMovementSpeed("player")
    row("Movement speed",speed and (floor(speed/7*100+0.5).."%"))
    section("PRIMARY ATTRIBUTES")
    for i,name in ipairs({"Strength","Agility","Stamina","Intellect","Spirit"}) do
      local _,v=apiValue(UnitStat,"player",i)
      row(name,v)
    end
    section("WEAPONS")
    local mhMin,mhMax,ohMin,ohMax=apiValue(UnitDamage,"player")
    row("Main hand",mhMin and mhMax and (string.format("%.1f – %.1f",mhMin,mhMax)))
    row("Off hand",ohMin and ohMax and ohMax>0 and (string.format("%.1f – %.1f",ohMin,ohMax)))
    local rmin,rmax=apiValue(UnitRangedDamage,"player")
    row("Ranged",rmin and rmax and (string.format("%.1f – %.1f",rmin,rmax)))
    row("Attack power",apiValue(UnitAttackPower,"player"))
    row("Ranged attack power",apiValue(UnitRangedAttackPower,"player"))
    section("DEFENSES")
    local armorBase,armorEffective=apiValue(UnitArmor,"player")
    local armor=armorEffective or armorBase or apiValue(GetArmor,"player") or apiValue(GetArmor)
    row("Armor",armor)
    local dodge=apiValue(GetDodgeChance);row("Dodge",dodge and string.format("%.1f%%",dodge))
    local parry=apiValue(GetParryChance);row("Parry",parry and string.format("%.1f%%",parry))
    local block=apiValue(GetBlockChance);row("Block",block and string.format("%.1f%%",block))
    section("COMBAT")
    local crit=apiValue(GetCritChance);row("Melee crit",crit and string.format("%.1f%%",crit))
    local rangedCrit=apiValue(GetRangedCritChance);row("Ranged crit",rangedCrit and string.format("%.1f%%",rangedCrit))
  elseif page=="Reputation" then
    section("Factions")
    local rep=C_Reputation
    local n=rep and apiValue(rep.GetNumFactions)
    if type(n)=="number" then
      for i=1,n do
        local f=apiValue(rep.GetFactionDataByIndex,i)
        if f and f.name and not f.isHeader then
          local standing=_G["FACTION_STANDING_LABEL"..tostring(f.reaction or "")] or "Unknown standing"
          local lo,hi,value=f.currentReactionThreshold,f.nextReactionThreshold,f.currentStanding
          local progress,display=0,"Progress unavailable"
          if type(lo)=="number" and type(hi)=="number" and type(value)=="number" then
            local span=hi-lo
            if span>0 then
              local current=math.max(0,math.min(span,value-lo))
              progress=current/span;display=current.." / "..span
            elseif f.reaction==8 then progress=1;display="Maximum standing" end
          end
          lines[#lines+1]={text=f.name,kind="skill",value=standing.."  •  "..display,progress=progress,reputation=true}
        elseif f and f.name then section(f.name) end
      end
    else row("Reputation","Faction data is unavailable on this client") end
  elseif page=="Skills" then
    section("Skills & Professions")
    local seenSkills={}
    local skillSection=""
    local function skill(name,rank,maxRank)
      rank=tonumber(rank) or 0;maxRank=tonumber(maxRank) or 0
      -- Some client skill lists repeat the same profession entry. Collapse
      -- identical rows only; keep distinct ranks and separate categories.
      local key=table.concat({skillSection,name,tostring(rank),tostring(maxRank)},"\031")
      if seenSkills[key] then return end
      seenSkills[key]=true
      local value=maxRank>0 and math.max(0,math.min(1,rank/maxRank)) or 0
      lines[#lines+1]={text=name,kind="skill",value=(maxRank>0 and (rank.." / "..maxRank) or tostring(rank)),progress=value}
    end
    local skillAPI=C_SkillInfo
    local n=skillAPI and apiValue(skillAPI.GetNumSkillLines) or apiValue(GetNumSkillLines)
    if type(n)=="number" then
      for i=1,n do
        local info
        if skillAPI and type(skillAPI.GetSkillLineInfo)=="function" then
          info=apiValue(skillAPI.GetSkillLineInfo,i)
        else
          local name,isHeader,_,rank,_,_,maxRank=apiValue(GetSkillLineInfo,i)
          if name then info={name=name,isHeader=isHeader,rank=rank,maxRank=maxRank} end
        end
        local name,isHeader,rank,maxRank
        if info then name,isHeader,rank,maxRank=info.name,info.isHeader,info.rank,info.maxRank end
        if name then
          if isHeader then skillSection=name;section(name) else skill(name,rank,maxRank) end
        end
      end
    else row("Skills","Skill data is unavailable on this client") end
  elseif page=="Currency" then
    section("Money")
    local money=apiValue(GetMoney)
    if money then row("Carried",string.format("%dg %ds %dc",floor(money/10000),floor(money%10000/100),money%100)) end
    section("Currencies")
    local ci=C_CurrencyInfo
    local n=ci and apiValue(ci.GetCurrencyListSize)
    if type(n)=="number" then
      for i=1,n do
        local info=apiValue(ci.GetCurrencyListInfo,i)
        if info and info.name then row(info.name,info.quantity) end
      end
    else row("Currencies","No currency list API is available") end
  elseif page=="Titles" then
    section("Known Titles")
    local n=apiValue(GetNumTitles)
    if type(n)=="number" then
      local current=apiValue(GetCurrentTitle)
      for i=1,n do
        if apiValue(IsTitleKnown,i) then
          local title=apiValue(GetTitleName,i)
          if title and title~="" then row(i==current and (title.." (active)") or title) end
        end
      end
    else row("Titles","Title data is unavailable on this client") end
  end
  return lines
end

local function saveUIColor(key,r,g,b,a)
  AetherInventoryDB=AetherInventoryDB or {}
  AetherInventoryDB.colors=AetherInventoryDB.colors or {}
  AetherInventoryDB.colors[key]={r,g,b,a}
  applySavedColors()
end

local function openColorPicker(key)
  local picker=ColorPickerFrame
  if not picker then
    print("MA Inventory: the color picker is unavailable on this client.")
    return
  end
  local old=uiColor(key)
  old={old[1],old[2],old[3],old[4]}
  local function changed()
    local r,g,b=picker:GetColorRGB()
    local a=type(picker.GetColorAlpha)=="function" and picker:GetColorAlpha() or old[4]
    saveUIColor(key,r,g,b,a)
  end
  local function canceled(previous)
    if type(previous)=="table" then
      saveUIColor(key,previous.r or previous[1] or old[1],previous.g or previous[2] or old[2],
        previous.b or previous[3] or old[3],previous.a or previous.opacity or previous[4] or old[4])
    else
      saveUIColor(key,old[1],old[2],old[3],old[4])
    end
  end
  if type(picker.SetupColorPickerAndShow)=="function" then
    picker:SetupColorPickerAndShow({r=old[1],g=old[2],b=old[3],opacity=old[4],hasOpacity=true,
      swatchFunc=changed,opacityFunc=changed,cancelFunc=canceled})
  else
    picker.hasOpacity=true;picker.opacity=old[4]
    picker.func=changed;picker.swatchFunc=changed;picker.opacityFunc=changed;picker.cancelFunc=canceled
    picker:SetColorRGB(old[1],old[2],old[3]);picker:Show()
  end
end

local function openDonationPage()
  if not donatePopup then
    donatePopup=CreateFrame("Frame","AetherInventoryDonatePopup",UIParent)
    donatePopup:SetSize(450,170)
    donatePopup:SetPoint("CENTER",UIParent,"CENTER",0,0)
    donatePopup:SetFrameStrata("DIALOG");donatePopup:SetToplevel(true)
    donatePopup:SetMovable(true);donatePopup:EnableMouse(true);donatePopup:RegisterForDrag("LeftButton")
    donatePopup:SetScript("OnDragStart",function(self)self:StartMoving()end)
    donatePopup:SetScript("OnDragStop",function(self)self:StopMovingOrSizing()end)
    local bg=tint(donatePopup,"BACKGROUND",.055,.045,.09,.98);bg:SetAllPoints()
    local top=tint(donatePopup,"BORDER",.78,.57,.38,1);top:SetPoint("TOPLEFT",0,0);top:SetPoint("TOPRIGHT",0,0);top:SetHeight(2)
    local bottom=tint(donatePopup,"BORDER",.78,.57,.38,1);bottom:SetPoint("BOTTOMLEFT",0,0);bottom:SetPoint("BOTTOMRIGHT",0,0);bottom:SetHeight(2)
    local left=tint(donatePopup,"BORDER",.78,.57,.38,1);left:SetPoint("TOPLEFT",0,0);left:SetPoint("BOTTOMLEFT",0,0);left:SetWidth(2)
    local right=tint(donatePopup,"BORDER",.78,.57,.38,1);right:SetPoint("TOPRIGHT",0,0);right:SetPoint("BOTTOMRIGHT",0,0);right:SetWidth(2)
    local title=textLabel(donatePopup,"Donate via Venmo",16,GOLD);title:SetPoint("TOPLEFT",donatePopup,"TOPLEFT",18,-14)
    local instructions=textLabel(donatePopup,"WoW Forever cannot open the page from an addon. Copy this link with Ctrl+C, then paste it into your browser.",11,LIGHT)
    instructions:SetPoint("TOPLEFT",donatePopup,"TOPLEFT",18,-42);instructions:SetSize(414,34);instructions:SetWordWrap(true)
    donateURLBox=CreateFrame("EditBox",nil,donatePopup,"InputBoxTemplate")
    donateURLBox:SetPoint("TOPLEFT",donatePopup,"TOPLEFT",22,-85);donateURLBox:SetSize(406,28)
    donateURLBox:SetAutoFocus(false);donateURLBox:SetTextInsets(8,8,0,0);donateURLBox:SetFontObject("ChatFontNormal")
    donateURLBox:SetScript("OnEnterPressed",function(self)self:ClearFocus()end)
    donateURLBox:SetScript("OnEscapePressed",function()donatePopup:Hide()end)
    makeButton(donatePopup,"Close",176,-124,98,27,function()donatePopup:Hide()end)
    donatePopup:SetScript("OnShow",function()
      donateURLBox:SetText("https://venmo.com/Mike-A-34")
      donateURLBox:SetFocus();donateURLBox:HighlightText()
    end)
    donatePopup:Hide()
  end
  donatePopup:Show()
end
local function createSettingsPage()
  settingsPage=CreateFrame("Frame",nil,characterContent)
  settingsPage:SetPoint("TOPLEFT",characterContent,"TOPLEFT",0,0)
  settingsPage:SetSize(368,1050)
  local note=textLabel(settingsPage,"Choose a background color. The picker also lets you adjust opacity.",11,MUTED)
  note:SetPoint("TOPLEFT",settingsPage,"TOPLEFT",7,-8);note:SetWidth(348);note:SetWordWrap(true)
  settingsSwatches={}
  local options={
    {"window","Window artwork"},{"bag","Bag section"},{"header","Bag header"},{"slot","Item slots"},
  }
  for i,entry in ipairs(options) do
    local key,label=entry[1],entry[2]
    local y=52+(i-1)*53
    local title=textLabel(settingsPage,label,12,LIGHT)
    title:SetPoint("LEFT",settingsPage,"TOPLEFT",8,-y-14)
    local button=CreateFrame("Button",nil,settingsPage)
    button:SetPoint("TOPLEFT",settingsPage,"TOPLEFT",194,-y)
    button:SetSize(154,30)
    local bg=tint(button,"BACKGROUND",.15,.11,.23,.92);bg:SetAllPoints()
    local border=tint(button,"BORDER",.63,.44,.75,.65);border:SetPoint("TOPLEFT",-1,1);border:SetPoint("BOTTOMRIGHT",1,-1)
    local swatch=tint(button,"ARTWORK",1,1,1,1);swatch:SetPoint("LEFT",button,"LEFT",8,0);swatch:SetSize(18,18)
    local labelText=textLabel(button,"Choose Color",11,{.94,.82,.58});labelText:SetPoint("LEFT",swatch,"RIGHT",8,0)
    settingsSwatches[key]=swatch
    button:SetScript("OnEnter",function() bg:SetColorTexture(.24,.17,.34,.96) end)
    button:SetScript("OnLeave",function() bg:SetColorTexture(.15,.11,.23,.92) end)
    button:SetScript("OnClick",function()openColorPicker(key)end)
  end
  local reset=makeButton(settingsPage,"Reset Purple Colors",194,-270,154,29,function()
    AetherInventoryDB=AetherInventoryDB or {}
    AetherInventoryDB.colors={}
    applySavedColors()
  end)
  local resetNote=textLabel(settingsPage,"Colors are saved automatically.",10,MUTED)
  resetNote:SetPoint("TOPLEFT",settingsPage,"TOPLEFT",8,-278)
  local donateNote=textLabel(settingsPage,"Donations help fund ongoing development.",10,MUTED)
  donateNote:SetPoint("LEFT",settingsPage,"TOPLEFT",8,-324)
  donateNote:SetWidth(174);donateNote:SetHeight(30);donateNote:SetWordWrap(true)
  makeButton(settingsPage,"Donate via Venmo",194,-310,154,29,function()
    openDonationPage()
  end)
  A.CreateLayoutOptions(settingsPage)
  A.CreateExtraSettings(settingsPage,makeButton,textLabel)
  settingsPage:Hide()
end

local function petCall(fn,...)
  if type(fn)~="function" then return nil end
  local ok,a,b,c,d,e,f=pcall(fn,...)
  if ok then return readableValue(a),readableValue(b),readableValue(c),readableValue(d),readableValue(e),readableValue(f) end
end
local function createPetPage()
  petPage=CreateFrame("Frame",nil,characterContent)
  petPage:SetPoint("TOPLEFT",characterContent,"TOPLEFT",0,0)
  petPage:SetSize(368,452)
  local title=textLabel(petPage,"PET COMPANION",14,GOLD)
  title:SetPoint("TOPLEFT",petPage,"TOPLEFT",9,-10)
  line(petPage,8,-35,350,.77,.56,.35,.70)

  -- Blizzard-inspired companion layout: live model and bond details at left,
  -- grouped combat stats and resistances at right.
  petModel=CreateFrame("PlayerModel",nil,petPage)
  petModel:SetSize(136,176);petModel:SetPoint("TOPLEFT",petPage,"TOPLEFT",10,-72)
  local modelBack=tint(petPage,"BACKGROUND",.035,.028,.055,.86)
  modelBack:SetPoint("TOPLEFT",petModel,"TOPLEFT",-3,3);modelBack:SetPoint("BOTTOMRIGHT",petModel,"BOTTOMRIGHT",3,-3)
  line(petPage,8,-286,140,.77,.56,.35,.70)
  local bondTitle=textLabel(petPage,"Bond & diet",12,GOLD);bondTitle:SetPoint("TOPLEFT",petPage,"TOPLEFT",10,-294)

  local function section(label,y)
    local bg=tint(petPage,"BACKGROUND",.24,.16,.31,.94)
    bg:SetPoint("TOPLEFT",petPage,"TOPLEFT",155,y);bg:SetSize(203,20)
    local edge=tint(petPage,"BORDER",.77,.56,.35,.85)
    edge:SetPoint("BOTTOMLEFT",bg,"BOTTOMLEFT",0,0);edge:SetPoint("BOTTOMRIGHT",bg,"BOTTOMRIGHT",0,0);edge:SetHeight(1)
    local t=textLabel(petPage,label,11,GOLD);t:SetPoint("LEFT",bg,"LEFT",7,0)
  end
  local function field(key,label,x,y,width,size,color)
    local t=textLabel(petPage,label..":  —",size or 10,color or LIGHT)
    t:SetPoint("TOPLEFT",petPage,"TOPLEFT",x,y);t:SetWidth(width);t:SetHeight(18)
    petFields[key]=t
  end
  petFields={}
  field("name","",10,-43,136,12,GOLD)
  field("summary","",10,-60,136,10,LIGHT)
  petFields.name:SetText("No active pet")
  petFields.summary:SetText("Tame a pet to view details")

  section("General",-44)
  field("health","Health",160,-70,195,10)
  field("speed","Movement speed",160,-93,195,10)
  section("Combat",-122)
  field("armor","Armor",160,-148,195,10)
  field("damage","Damage",160,-170,195,10)
  field("attackPower","Attack power",160,-192,195,10)
  field("crit","Critical strike",160,-214,195,10)
  section("Resistances",-242)
  field("arcane","Arcane",160,-269,96,9)
  field("fire","Fire",258,-269,98,9)
  field("frost","Frost",160,-291,96,9)
  field("nature","Nature",258,-291,98,9)
  field("shadow","Shadow",160,-313,96,9)
  field("holy","Holy",258,-313,98,9)
  field("happiness","Happiness",10,-316,140,10)
  field("loyalty","Loyalty",10,-338,140,10)
  field("diet","Diet",10,-360,140,10)
  field("food","Food",10,-384,140,10,TEAL)
  petFields.food:SetWordWrap(true);petFields.food:SetHeight(38)
  local abilitiesTitle=textLabel(petPage,"KNOWN PET ABILITIES",12,GOLD)
  abilitiesTitle:SetPoint("TOPLEFT",10,-434)
  line(petPage,8,-453,350,.77,.56,.35,.70)
  petFields.abilities=textLabel(petPage,"",10,LIGHT)
  petFields.abilities:SetPoint("TOPLEFT",10,-463);petFields.abilities:SetWidth(345)
  petFields.abilities:SetWordWrap(true);petFields.abilities:SetSpacing(6)

  petXPBar=CreateFrame("StatusBar",nil,petPage)
  petXPBar:SetSize(136,14);petXPBar:SetPoint("TOPLEFT",petPage,"TOPLEFT",10,-254)
  petXPBar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
  petXPBar:SetStatusBarColor(.32,.72,1,.95)
  local xpBack=tint(petXPBar,"BACKGROUND",.035,.028,.055,.96);xpBack:SetAllPoints()
  petXPLabel=textLabel(petXPBar,"XP —",9,LIGHT);petXPLabel:SetPoint("CENTER",petXPBar,"CENTER",0,0);petXPLabel:SetDrawLayer("OVERLAY")
  petXPBar:Hide()
  petPage:Hide()
end
function A.PetAbilityText(hasPet)
  if not hasPet then return "Summon your pet to view its known abilities." end
  local api=C_SpellBook
  local bank=Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Pet
  local modern=api and bank~=nil and type(api.GetSpellBookItemName)=="function"
  local n=modern and petCall(api.HasPetSpells) or petCall(HasPetSpells)
  if type(n)~="number" then return "Pet spellbook is unavailable on this client." end
  local entries,seen={},{}
  for i=1,n do
    local name,rank
    if modern then name,rank=petCall(api.GetSpellBookItemName,i,bank)
    else name,rank=petCall(GetSpellBookItemName or GetSpellName,i,BOOKTYPE_PET or "pet") end
    if type(name)=="string" and name~="" then
      rank=type(rank)=="string" and rank or ""
      local key=name.."\031"..rank
      if not seen[key] then
        entries[#entries+1]=name..(rank~="" and ("  —  "..rank) or "  —  no rank reported")
        seen[key]=true
      end
    end
  end
  table.sort(entries)
  return #entries>0 and table.concat(entries,"\n") or "No pet abilities reported yet."
end
function A.PetResistance(school)
  local damageClass=Enum and Enum.Damageclass and Enum.Damageclass[school]
  if damageClass==nil then damageClass=({Holy=1,Fire=2,Nature=3,Frost=4,Shadow=5,Arcane=6})[school] end
  -- Forever's native paper doll displays the THIRD (effective) result.
  -- The second is real/base resistance and omits bonuses.
  local _,_,effective=petCall(UnitResistance,"pet",damageClass)
  return type(effective)=="number" and effective or nil
end
local function updatePetPage(snapshot)
  if not petFields or InCombatLockdown() then return end
  local hasPet=petCall(UnitExists,"pet")==true
  local dead=hasPet and petCall(UnitIsDead,"pet")==true
  local petName=hasPet and petCall(UnitName,"pet") or nil
  local family=hasPet and type(UnitCreatureFamily)=="function" and petCall(UnitCreatureFamily,"pet") or nil
  local level=hasPet and petCall(UnitLevel,"pet") or nil
  local petGUID=hasPet and type(UnitGUID)=="function" and petCall(UnitGUID,"pet") or nil
  if hasPet and petModel then
    petModel:Show()
    if petModel.aetherPetGUID~=petGUID then
      local ok=pcall(function()petModel:SetUnit("pet");if petModel.SetCamDistanceScale then petModel:SetCamDistanceScale(.75) end end)
      if ok then petModel.aetherPetGUID=petGUID or true end
    end
  elseif petModel then petModel:Hide();petModel.aetherPetGUID=nil end
  local hp=hasPet and petCall(UnitHealth,"pet") or nil
  local maxHP=hasPet and petCall(UnitHealthMax,"pet") or nil
  local health=hp and maxHP and (hp.." / "..maxHP) or "—"
  local speed=hasPet and displayedMovementSpeed("pet") or nil
  local speedText=type(speed)=="number" and (floor(speed/7*100+0.5).."%") or "—"
  local armorBase,armorEffective
  if hasPet then armorBase,armorEffective=petCall(UnitArmor,"pet") end
  local armor=armorEffective or armorBase
  local damageMin,damageMax
  if hasPet then damageMin,damageMax=petCall(UnitDamage,"pet") end
  local damage=damageMin and damageMax and string.format("%.1f – %.1f",damageMin,damageMax) or "—"
  local apBase,apPositive,apNegative
  if hasPet then apBase,apPositive,apNegative=petCall(UnitAttackPower,"pet") end
  local attackPower=(type(apBase)=="number" and (apBase+(apPositive or 0)+(apNegative or 0))) or nil
  local meleeCrit=hasPet and petCall(GetPetCritChance) or nil
  local crit=type(meleeCrit)=="number" and string.format("%.1f%%",meleeCrit) or "—"
  local petInfo=C_PetInfo
  local happy=hasPet and petInfo and petCall(petInfo.GetPetHappiness) or nil
  local happiness=happy and ({[1]="Unhappy",[2]="Content",[3]="Happy"})[happy] or "—"
  local loyalty=hasPet and petInfo and petCall(petInfo.GetPetLoyalty) or nil
  if type(loyalty)~="string" then loyalty=hasPet and petCall(GetPetLoyalty) or nil end
  local diets=hasPet and petInfo and petCall(petInfo.GetPetFoodTypes) or nil
  local diet="—"
  if type(diets)=="table" then local names={};for _,v in pairs(diets) do if type(v)=="string" and v~="" then names[#names+1]=v end end;table.sort(names);if #names>0 then diet=table.concat(names,", ") end end
  petFields.name:SetText(petName or (hasPet and "Active pet" or "No active pet"))
  petFields.summary:SetText((level and ("Level "..tostring(level)) or "Level —").."  ·  "..(family or "Unknown family"))
  petFields.health:SetText("Health:  "..health)
  petFields.speed:SetText("Movement speed:  "..speedText)
  petFields.armor:SetText("Armor:  "..(armor or "—"))
  petFields.damage:SetText("Damage:  "..damage)
  petFields.attackPower:SetText("Attack power:  "..(attackPower or "—"))
  petFields.crit:SetText("Critical strike:  "..crit)
  local resistanceNames={"Holy","Fire","Nature","Frost","Shadow","Arcane"}
  local resistanceKeys={holy="Holy",fire="Fire",nature="Nature",frost="Frost",shadow="Shadow",arcane="Arcane"}
  if hasPet and type(UnitResistance)=="function" then
    for index,name in ipairs(resistanceNames) do
      local total=A.PetResistance(name)
      local key=name:lower()
      petFields[key]:SetText(name..":  "..(type(total)=="number" and tostring(total) or "—"))
    end
  else
    for key,name in pairs(resistanceKeys) do petFields[key]:SetText(name..":  —") end
  end
  petFields.happiness:SetText("Happiness:  "..happiness)
  petFields.loyalty:SetText("Loyalty:  "..(loyalty or "—"))
  petFields.diet:SetText("Diet:  "..diet)
  petFields.abilities:SetText(A.PetAbilityText(hasPet))
  local height=math.max(500,475+petFields.abilities:GetStringHeight())
  petPage:SetHeight(height)
  if characterPage=="Pet" then characterContent:SetHeight(height) end

  local food
  if hasPet and not dead and petInfo and type(petInfo.CanPetEatItem)=="function" and snapshot and type(snapshot.items)=="table" then
    for _,entry in ipairs(snapshot.items) do
      local itemID=entry.item and entry.item.itemID
      if not itemID and entry.link and C_Item and type(C_Item.GetItemInfoInstant)=="function" then itemID=petCall(C_Item.GetItemInfoInstant,entry.link) end
      if itemID and petCall(petInfo.CanPetEatItem,itemID) then food=entry;break end
    end
  end
  if food and not dead then petFields.food:SetText("Food:  "..food.name.." (click Yum, then food)")
  elseif not hasPet then petFields.food:SetText("Food:  no active pet")
  elseif dead then petFields.food:SetText("Food:  pet must be alive")
  elseif merchantIsOpen() then petFields.food:SetText("Food:  close merchant to feed")
  else petFields.food:SetText("Food:  none found in bags") end

  local xp,maxXP
  if hasPet and type(GetPetExperience)=="function" then xp,maxXP=petCall(GetPetExperience) end
  if petXPBar and type(xp)=="number" and type(maxXP)=="number" and maxXP>0 then
    petXPBar:SetMinMaxValues(0,maxXP);petXPBar:SetValue(xp);petXPLabel:SetText("XP "..xp.." / "..maxXP);petXPBar:Show()
  elseif petXPBar then petXPBar:Hide() end
end
-- These two text panels have no item buttons. Avoid redundant scroll writes,
-- and leave them alone if another UI customization has protected the panel.
local function scrollTextPanel(panel,offset)
  if InCombatLockdown() and panel:IsProtected() then return end
  if panel:GetVerticalScroll()~=offset then panel:SetVerticalScroll(offset) end
end
local function renderCharacterPage()
  if not characterScroll then return end
  -- Clear the previous page before reading/rendering the next one. Cleanup at
  -- the end left old rows visible if a client API or layout call interrupted it.
  for _,row in ipairs(pageRows) do
    for _,key in ipairs({"text","valueLabel","statHover","bg","progressFrame","progressBg","progressFill","progressText","progressShine"}) do
      if row[key] then row[key]:Hide() end
    end
    row.text:SetText("");row.progressText:SetText("")
  end
  if A.lastRenderedCharacterPage~=characterPage then
    scrollTextPanel(characterScroll,0)
    A.lastRenderedCharacterPage=characterPage
  end
  local showGear=(characterPage=="Gear")
  for _,element in ipairs(gearElements) do
    -- Protected gear buttons are switched by the tab's secure click handler.
    if not InCombatLockdown() or not (element.IsProtected and element:IsProtected()) then element:SetShown(showGear) end
  end
  characterScroll:SetShown(not showGear)
  for name,button in pairs(characterTabs) do
    button.label:SetTextColor(name==characterPage and 1 or .94,name==characterPage and .84 or .90,name==characterPage and .55 or 1)
  end
  if showGear then
    if settingsPage then settingsPage:Hide() end
    if petPage then petPage:Hide() end
    return
  end
  if characterPage=="Pet" then
    for _,row in ipairs(pageRows) do row.text:Hide();row.bg:Hide();row.progressFrame:Hide();row.progressBg:Hide();row.progressFill:Hide();row.progressText:Hide() end
    if settingsPage then settingsPage:Hide() end
    if petPage then petPage:Show();updatePetPage(currentSnapshot or A.Snapshot()) end
    characterContent:SetHeight(petPage and petPage:GetHeight() or 500)
    return
  end
  if characterPage=="Settings" then
    for _,row in ipairs(pageRows) do row.text:Hide();row.bg:Hide();row.progressFrame:Hide();row.progressBg:Hide();row.progressFill:Hide();row.progressText:Hide() end
    if petPage then petPage:Hide() end
    if settingsPage then settingsPage:Show() end
    characterContent:SetHeight(1050)
    return
  end
  if settingsPage then settingsPage:Hide() end
  if petPage then petPage:Hide() end
  local lines=collectPageLines(characterPage)
  local y=0
  for i,entry in ipairs(lines) do
    local styled=characterPage=="Stats" or characterPage=="Currency" or characterPage=="Titles"
    local h=entry.kind=="section" and 34 or (entry.kind=="skill" and 49 or 30)
    local row=pageRows[i]
    if not row then
      row={text=textLabel(characterContent,"",12,LIGHT),bg=tint(characterContent,"BACKGROUND",.18,.12,.25,.80)}
      row.progressFrame=CreateFrame("Frame",nil,characterContent)
      row.progressBg=tint(row.progressFrame,"BACKGROUND",.72,.52,.25,1);row.progressBg:SetAllPoints()
      local inset=tint(row.progressFrame,"BORDER",.045,.025,.085,1)
      inset:SetPoint("TOPLEFT",1,-1);inset:SetPoint("BOTTOMRIGHT",-1,1)
      row.progressFill=tint(row.progressFrame,"ARTWORK",1,1,1,1)
      row.progressShine=tint(row.progressFrame,"OVERLAY",1,1,1,.13)
      row.progressShine:SetPoint("TOPLEFT",1,-1);row.progressShine:SetPoint("TOPRIGHT",-1,-1);row.progressShine:SetHeight(5)
      row.progressText=textLabel(row.progressFrame,"",9,LIGHT)
      row.progressText:SetPoint("CENTER");row.progressText:SetWidth(324);row.progressText:SetJustifyH("CENTER")
      pageRows[i]=row
    end
    local t=row.text
    if not row.valueLabel then row.valueLabel=textLabel(characterContent,"",12,LIGHT) end
    if entry.kind=="skill" then
      t:ClearAllPoints();t:SetPoint("TOPLEFT",characterContent,"TOPLEFT",12,-y)
      t:SetWidth(250);t:SetWordWrap(false);t:SetFont("Fonts\\FRIZQT__.TTF",12,"OUTLINE")
      t:SetJustifyH("LEFT");t:SetTextColor(unpack(LIGHT));t:SetText(entry.text);t:Show();row.bg:Hide()
      row.progressFrame:ClearAllPoints();row.progressFrame:SetPoint("TOPLEFT",characterContent,"TOPLEFT",12,-y-19)
      row.progressFrame:SetSize(332,18);row.progressFrame:Show();row.progressBg:Show()
      row.progressShine:Show()
      row.progressFill:ClearAllPoints();row.progressFill:SetPoint("TOPLEFT",row.progressFrame,"TOPLEFT",1,-1)
      row.progressFill:SetHeight(16);row.progressFill:SetWidth(math.max(.01,330*(entry.progress or 0)))
      row.progressFill:SetShown((entry.progress or 0)>0)
      if row.progressFill.SetGradient and CreateColor then
        local c=entry.reputation and {.66,.28,.90} or {.03,.36,.48}
        local d=entry.reputation and {.95,.55,1} or {.12,.85,.80}
        row.progressFill:SetGradient("HORIZONTAL",CreateColor(c[1],c[2],c[3],1),CreateColor(d[1],d[2],d[3],1))
      else row.progressFill:SetColorTexture(.18,.62,.75,1) end
      row.progressText:SetText(entry.value or "");row.progressText:Show()
      t:SetDrawLayer("OVERLAY")
    else
      row.progressFrame:Hide();row.progressBg:Hide();row.progressFill:Hide();row.progressText:Hide()
    t:ClearAllPoints()
    if entry.kind=="section" then
      t:SetPoint("TOPLEFT",characterContent,"TOPLEFT",5,-y)
      t:SetWidth(350);t:SetJustifyH("CENTER")
    else
      t:SetPoint("TOPLEFT",characterContent,"TOPLEFT",12,-y)
      t:SetWidth(344);t:SetJustifyH("LEFT")
    end
    t:SetWordWrap(true)
    t:SetFont("Fonts\\FRIZQT__.TTF",entry.kind=="section" and 13 or 12,"OUTLINE")
    t:SetTextColor(unpack(entry.kind=="section" and GOLD or LIGHT));t:SetText(entry.text);t:Show()
    if entry.kind=="stat" or entry.kind=="value" then
      t:SetWidth(205);t:SetWordWrap(false);t:SetTextColor(unpack(GOLD))
      local value=row.valueLabel
      value:ClearAllPoints();value:SetPoint("TOPRIGHT",characterContent,"TOPLEFT",344,-y)
      value:SetWidth(128);value:SetJustifyH("RIGHT");value:SetWordWrap(false)
      value:SetText(entry.value or "—");value:Show()
      if entry.kind=="stat" then
      if not row.statHover then row.statHover=A.CreateStatHover(characterContent) end
      row.statHover.entry=entry
      row.statHover:ClearAllPoints();row.statHover:SetPoint("TOPLEFT",characterContent,"TOPLEFT",5,-y+3)
      row.statHover:SetSize(350,27);row.statHover:Show()
      end
    end
    if entry.kind=="section" then
      row.bg:ClearAllPoints();row.bg:SetPoint("TOPLEFT",characterContent,"TOPLEFT",5,-y+3);row.bg:SetSize(350,24);row.bg:Show()
      t:SetDrawLayer("OVERLAY")
      row.bg:SetColorTexture(.30,.17,.40,.95)
    elseif styled then
      row.bg:ClearAllPoints();row.bg:SetPoint("TOPLEFT",characterContent,"TOPLEFT",5,-y+3)
      row.bg:SetSize(350,27);row.bg:SetColorTexture(.22,.18,.28,i%2==0 and .85 or .45);row.bg:Show()
      -- Fixed-height, single-line data rows avoid native text measurement
      -- failures interrupting the page after its first populated row.
    else row.bg:Hide() end
    end
    y=y+h
  end
  for i=#lines+1,#pageRows do pageRows[i].text:Hide();pageRows[i].bg:Hide();pageRows[i].progressFrame:Hide();pageRows[i].progressBg:Hide();pageRows[i].progressFill:Hide();pageRows[i].progressText:Hide() end
  characterContent:SetHeight(max(1,y+8))
end
local function makeUpgradeBadge(parent,point,relativePoint,x,y)
  local bg=tint(parent,"OVERLAY",.04,.22,.10,.96)
  bg:SetSize(23,14);bg:SetPoint(point,parent,relativePoint,x,y)
  local edge=tint(parent,"OVERLAY",.28,1,.48,1)
  edge:SetPoint("TOPLEFT",bg,"TOPLEFT",-1,1);edge:SetPoint("BOTTOMRIGHT",bg,"BOTTOMRIGHT",1,-1)
  local label=textLabel(parent,"UP",8,{.70,1,.76})
  edge:SetDrawLayer("OVERLAY",5);bg:SetDrawLayer("OVERLAY",6);label:SetDrawLayer("OVERLAY",7)
  label:SetPoint("CENTER",bg,"CENTER",0,0)
  bg:Hide();edge:Hide();label:Hide()
  return {bg=bg,edge=edge,label=label}
end
local function showBadge(badge,show)
  badge.bg:SetShown(show);badge.edge:SetShown(show);badge.label:SetShown(show)
end
local function makeGlow(button)
  local glow={}
  local specs={
    {true,"TOPLEFT","TOPRIGHT",0,2,4,.30},{true,"BOTTOMLEFT","BOTTOMRIGHT",0,-2,4,.30},
    {false,"TOPLEFT","BOTTOMLEFT",-2,0,4,.30},{false,"TOPRIGHT","BOTTOMRIGHT",2,0,4,.30},
    {true,"TOPLEFT","TOPRIGHT",0,0,2,.98},{true,"BOTTOMLEFT","BOTTOMRIGHT",0,0,2,.98},
    {false,"TOPLEFT","BOTTOMLEFT",0,0,2,.98},{false,"TOPRIGHT","BOTTOMRIGHT",0,0,2,.98},
  }
  for _,p in ipairs(specs) do
    local edge=tint(button,"OVERLAY",.30,1,.42,p[7])
    if p[1] then edge:SetHeight(p[6]) else edge:SetWidth(p[6]) end
    edge:SetPoint(p[2],button,p[2],p[4],p[5]);edge:SetPoint(p[3],button,p[3],p[4],p[5])
    edge:Hide();tinsert(glow,edge)
  end
  return glow
end
local function setGlow(glow,show)
  for _,edge in ipairs(glow) do edge:SetShown(show) end
end
function A.MakeAttentionGlow(button)
  local glow=makeGlow(button)
  for i,edge in ipairs(glow) do
    -- White base avoids multiplying gold/blue by the upgrade border's green.
    edge:SetColorTexture(1,1,1,1)
    edge:SetDrawLayer("OVERLAY",7)
    edge.pulseStrength=i<=4 and .45 or 1
    edge:SetBlendMode("ADD")
  end
  return glow
end
local function makeSlotBorder(button)
  local edges={}
  local specs={{true,"TOPLEFT","TOPRIGHT"},{true,"BOTTOMLEFT","BOTTOMRIGHT"},{false,"TOPLEFT","BOTTOMLEFT"},{false,"TOPRIGHT","BOTTOMRIGHT"}}
  for _,p in ipairs(specs) do
    local edge=tint(button,"OVERLAY",.48,.36,.60,.8)
    if p[1] then edge:SetHeight(1) else edge:SetWidth(1) end
    edge:SetPoint(p[2],button,p[2]);edge:SetPoint(p[3],button,p[3])
    tinsert(edges,edge)
  end
  return edges
end
local function ensureToggleButton()
  if keyToggleButton then return keyToggleButton end
  keyToggleButton=CreateFrame("Button","AetherInventoryKeyToggle",UIParent,"SecureHandlerClickTemplate")
  keyToggleButton:SetSize(1,1)
  keyToggleButton:SetPoint("TOPLEFT",UIParent,"TOPLEFT",-20,-20)
  keyToggleButton:RegisterForClicks("AnyUp")
  keyToggleButton:Show()
  return keyToggleButton
end

local function setToggleWindowReference()
  if not keyToggleButton or not frame or InCombatLockdown() then return end
  keyToggleButton:SetFrameRef("window",frame)
  keyToggleButton:SetScript("PreClick",function() primingInventory=false;if frame then frame:SetAlpha(1) end end)
  keyToggleButton:SetAttribute("_onclick",[[
    local window=self:GetFrameRef("window")
    if window then
      if window:IsShown() then window:Hide() else window:Show() end
    end
  ]])
end

local function setBindButtonLabel(key)
  local button=toggleBindButtons[key]
  if button then
    local active=AetherInventoryDB and AetherInventoryDB.toggleKeys and AetherInventoryDB.toggleKeys[key]
    button.label:SetText((active and "Unbind " or "Bind ")..key)
  end
end

local function saveCurrentBindingSet()
  if type(SaveBindings)~="function" then return end
  local set=type(GetCurrentBindingSet)=="function" and GetCurrentBindingSet() or 1
  pcall(SaveBindings,set or 1)
end

local function applyToggleBinding(key)
  if type(SetBindingClick)~="function" then return false end
  ensureToggleButton()
  local ok,changed=pcall(SetBindingClick,key,"AetherInventoryKeyToggle","LeftButton")
  local action=type(GetBindingAction)=="function" and GetBindingAction(key)
  return ok and (changed or action=="CLICK AetherInventoryKeyToggle:LeftButton")
end

local function restoreToggleBindings()
  AetherInventoryDB=AetherInventoryDB or {}
  local keys=AetherInventoryDB.toggleKeys
  if type(keys)~="table" then keys={};AetherInventoryDB.toggleKeys=keys end
  AetherInventoryDB.previousToggleBindings=AetherInventoryDB.previousToggleBindings or {}
  -- Adopt bindings saved by 0.2.5 so existing users do not need to assign them again.
  if type(GetBindingAction)=="function" then
    for _,key in ipairs({"B","C"}) do
      if GetBindingAction(key)=="CLICK AetherInventoryKeyToggle:LeftButton" then
        keys[key]=true
        if AetherInventoryDB.previousToggleBindings[key]==nil then AetherInventoryDB.previousToggleBindings[key]="" end
      end
    end
  end
  if not keys.B and not keys.C then return end
  if InCombatLockdown() then return end
  local changed=false
  for _,key in ipairs({"B","C"}) do
    if keys[key] and applyToggleBinding(key) then
      changed=true
      setBindButtonLabel(key)
    end
  end
  if changed then saveCurrentBindingSet() end
end

local function bindToggleKey(key)
  if InCombatLockdown() then
    print("MA Inventory: key bindings can only be changed out of combat.")
    return
  end
  if type(SetBindingClick)~="function" or type(SaveBindings)~="function" then
    print("MA Inventory: this client does not expose the key binding API.")
    return
  end
  AetherInventoryDB=AetherInventoryDB or {}
  AetherInventoryDB.toggleKeys=AetherInventoryDB.toggleKeys or {}
  AetherInventoryDB.previousToggleBindings=AetherInventoryDB.previousToggleBindings or {}
  if not AetherInventoryDB.toggleKeys[key] then
    local oldAction=type(GetBindingAction)=="function" and GetBindingAction(key)
    if oldAction=="CLICK AetherInventoryKeyToggle:LeftButton" then oldAction=nil end
    AetherInventoryDB.previousToggleBindings[key]=type(oldAction)=="string" and oldAction or ""
  end
  if applyToggleBinding(key) then
    AetherInventoryDB.toggleKeys[key]=true
    saveCurrentBindingSet()
    setBindButtonLabel(key)
    print("MA Inventory: "..key.." now opens/closes the window and will be restored after reload.")
  else
    print("MA Inventory: could not bind "..key..".")
  end
end

local function unbindToggleKey(key)
  if InCombatLockdown() then
    print("MA Inventory: key bindings can only be changed out of combat.")
    return
  end
  if type(SetBinding)~="function" or type(SaveBindings)~="function" then
    print("MA Inventory: this client does not expose the key binding API.")
    return
  end
  AetherInventoryDB=AetherInventoryDB or {}
  local previous=AetherInventoryDB.previousToggleBindings and AetherInventoryDB.previousToggleBindings[key]
  -- Some earlier addon builds saved an empty previous action for existing
  -- B/C assignments. Restore the standard bag/character actions in that case.
  local restoreAction=(type(previous)=="string" and previous~="") and previous or DEFAULT_BINDING_ACTIONS[key]
  local ok,changed=pcall(SetBinding,key,restoreAction)
  local action=type(GetBindingAction)=="function" and GetBindingAction(key)
  if ok and (changed or action==restoreAction) then
    if AetherInventoryDB.toggleKeys then AetherInventoryDB.toggleKeys[key]=nil end
    if AetherInventoryDB.previousToggleBindings then AetherInventoryDB.previousToggleBindings[key]=nil end
    saveCurrentBindingSet()
    setBindButtonLabel(key)
    local restored=(restoreAction==DEFAULT_BINDING_ACTIONS[key]) and (key=="B" and "the backpack binding" or "the character-panel binding") or "the previous binding"
    print("MA Inventory: "..key.." toggle removed; "..restored.." was restored.")
  else
    print("MA Inventory: could not remove the "..key.." toggle.")
  end
end

local function toggleToggleKey(key)
  local active=AetherInventoryDB and AetherInventoryDB.toggleKeys and AetherInventoryDB.toggleKeys[key]
  if active then unbindToggleKey(key) else bindToggleKey(key) end
end
local function savePosition()
  if not frame then return end
  local x,y=frame:GetCenter()
  local px,py=UIParent:GetCenter()
  if x and y then
    AetherInventoryDB.x=x-px; AetherInventoryDB.y=y-py
  end
end
local function placeFrame()
  if not frame then return end
  frame:ClearAllPoints()
  frame:SetPoint("CENTER",UIParent,"CENTER",AetherInventoryDB.x or 0,AetherInventoryDB.y or 0)
end
function A.ConfigureEquipmentClick(button,id)
  local names={[0]="AmmoSlot","HeadSlot","NeckSlot","ShoulderSlot","ShirtSlot","ChestSlot","WaistSlot","LegsSlot","FeetSlot","WristSlot","HandsSlot","Finger0Slot","Finger1Slot","Trinket0Slot","Trinket1Slot","BackSlot","MainHandSlot","SecondaryHandSlot","RangedSlot","TabardSlot"}
  button:RegisterForClicks("AnyUp")
  button:SetAttribute("useOnKeyDown",false)
  -- Let the secure handler finish item-targeting spells on this equipment slot.
  button:SetAttribute("target-slot1",id)
  local native=names[id] and _G["Character"..names[id]]
  if native then
    button:RegisterForClicks("AnyUp")
    button:SetAttribute("type1","click")
    button:SetAttribute("clickbutton1",native)
  end
end
function A.DecorateSlot(button)
  -- Texture-only decoration: preserve inherited secure item handlers.
  for _,point in ipairs({"TOPLEFT","TOPRIGHT","BOTTOMLEFT","BOTTOMRIGHT"}) do
    local corner=tint(button,"OVERLAY",.88,.65,.31,.95)
    corner:SetSize(5,5);corner:SetPoint(point,button,point,0,0)
    if corner.SetRotation then corner:SetRotation(math.pi/4) end
  end
  local shine=tint(button,"OVERLAY",1,.86,.54,.24)
  shine:SetPoint("TOPLEFT",3,-2);shine:SetPoint("TOPRIGHT",-3,-2);shine:SetHeight(1)
end
function A.CreateCharacterScene()
  local scene=CreateFrame("Frame",nil,frame)
  scene:SetPoint("TOPLEFT",90,-183);scene:SetSize(261,319)
  scene:SetFrameLevel(math.max(0,model:GetFrameLevel()-1));scene:EnableMouse(false)
  local backdrop=tint(scene,"BACKGROUND",.045,.025,.075,.88);backdrop:SetAllPoints()
  for _,y in ipairs({0,-318}) do line(scene,0,y,261,.82,.60,.30,.8) end
  local glow=tint(scene,"BORDER",.35,.18,.48,.15)
  glow:SetPoint("TOPLEFT",1,-1);glow:SetPoint("BOTTOMRIGHT",-1,1)
  gearElements[#gearElements+1]=scene
  mainText:ClearAllPoints();mainText:SetPoint("TOPLEFT",frame,"TOPLEFT",99,-191)
  mainText:SetSize(216,22);mainText:SetJustifyH("CENTER");mainText:SetJustifyV("TOP")
  mainText:SetFont("Fonts\\FRIZQT__.TTF",17,"OUTLINE");mainText:SetTextColor(1,.83,.48)
  mainText:SetWordWrap(false)
  gearElements[#gearElements+1]=mainText
  local identityPlate=tint(frame,"BACKGROUND",.055,.025,.095,.95)
  identityPlate:SetPoint("TOPLEFT",99,-188);identityPlate:SetSize(216,62)
  gearElements[#gearElements+1]=identityPlate
  A.identityDetails=textLabel(frame,"",11,LIGHT)
  A.identityDetails:SetPoint("TOPLEFT",99,-216);A.identityDetails:SetSize(216,15);A.identityDetails:SetJustifyH("CENTER")
  A.identityGuild=textLabel(frame,"",11,{.84,.71,1})
  A.identityGuild:SetPoint("TOPLEFT",99,-233);A.identityGuild:SetSize(216,15);A.identityGuild:SetJustifyH("CENTER");A.identityGuild:SetWordWrap(false)
  gearElements[#gearElements+1]=A.identityDetails;gearElements[#gearElements+1]=A.identityGuild
  local flourish=tint(frame,"OVERLAY",.83,.61,.30,.8)
  flourish:SetPoint("TOPLEFT",119,-253);flourish:SetSize(176,1)
  gearElements[#gearElements+1]=flourish
  local pet=CreateFrame("Button",nil,frame,"SecureHandlerClickTemplate")
  pet:SetPoint("TOPLEFT",322,-190);pet:SetSize(27,27)
  pet.icon=pet:CreateTexture(nil,"ARTWORK");pet.icon:SetAllPoints()
  A.DecorateSlot(pet)
  pet:RegisterForClicks("LeftButtonUp")
  pet:HookScript("OnClick",function()characterPage="Pet";renderCharacterPage()end)
  pet:SetScript("OnEnter",function(self)GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetText(UnitExists("pet") and (UnitName("pet") or "Pet") or "No active pet");GameTooltip:AddLine("Open pet details",1,.82,.4);GameTooltip:Show()end)
  pet:SetScript("OnLeave",function()GameTooltip:Hide()end)
  A.petShortcut=pet;gearElements[#gearElements+1]=pet
end
function A.RefreshCharacterIdentity()
  local name=UnitName("player") or "Player"
  local class,classToken=UnitClass("player")
  class=class or ""
  local guild=type(GetGuildInfo)=="function" and GetGuildInfo("player")
  mainText:SetText(name)
  if A.identityDetails then
    A.identityDetails:SetText("Level "..tostring(UnitLevel("player") or "?").."  |  "..class)
    local color=RAID_CLASS_COLORS and RAID_CLASS_COLORS[classToken]
    A.identityDetails:SetTextColor(1,1,1)
    A.identityGuild:SetText(guild and ("<"..guild..">") or "")
  end
  if A.petShortcut then
    if UnitExists("pet") and type(SetPortraitTexture)=="function" then SetPortraitTexture(A.petShortcut.icon,"pet")
    else A.petShortcut.icon:SetTexture("Interface\\Icons\\Ability_Hunter_BeastTaming") end
  end
end
local function makeEquipSlot(id,label,x,y)
  local b=CreateFrame("Button",nil,frame,"SecureActionButtonTemplate,SecureHandlerDragTemplate")
  b:SetSize(39,39);b:SetPoint("TOPLEFT",frame,"TOPLEFT",x,y)
  local bg=tint(b,"BACKGROUND",.08,.065,.13,.92);bg:SetAllPoints()
  local ring=tint(b,"BORDER",.76,.55,.30,.9);ring:SetPoint("TOPLEFT",-1,1);ring:SetPoint("BOTTOMRIGHT",1,-1)
  local inset=tint(b,"ARTWORK",.14,.11,.19,.95);inset:SetPoint("TOPLEFT",1,-1);inset:SetPoint("BOTTOMRIGHT",-1,1)
  local icon=b:CreateTexture(nil,"OVERLAY"); icon:SetPoint("TOPLEFT",3,-3);icon:SetPoint("BOTTOMRIGHT",-3,3)
  local abbrev=textLabel(b,label:sub(1,2):upper(),9,MUTED);abbrev:SetPoint("CENTER")
  local badge=makeUpgradeBadge(b,"TOPRIGHT","TOPRIGHT",6,5)
  A.ConfigureEquipmentClick(b,id)
  b:SetAttribute("inventoryID",id)
  b:RegisterForDrag("LeftButton")
  b:SetAttribute("_ondragstart",[[return "inventory", self:GetAttribute("inventoryID")]])
  b:SetAttribute("_onreceivedrag",[[return "inventory", self:GetAttribute("inventoryID")]])
  b.icon=icon;b.abbrev=abbrev;b.up=badge;b.inventoryID=id;b.label=label;b.ring=ring;b.glow=makeGlow(b)
  b.durability=makeDurabilityBadge(b)
  A.DecorateSlot(b)
  if id==0 then b.ammoCount=textLabel(b,"",10,LIGHT);b.ammoCount:SetPoint("BOTTOMRIGHT",-2,2) end
  b:SetScript("OnEnter",function(self)
    if GetInventoryItemLink("player",self.inventoryID) then
      GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
      GameTooltip:SetInventoryItem("player",self.inventoryID)
      if InCombatLockdown() then
        GameTooltip:AddLine("In combat: armor changes are blocked by the game. Weapon swaps are allowed only where the game permits.",1,.78,.35,true)
      end
      local state,percent=equipmentDurability(self.inventoryID)
      if state=="broken" then GameTooltip:AddLine("MA: BROKEN",1,.34,.30)
      elseif state=="low" then GameTooltip:AddLine("MA: LOW DURABILITY ("..percent.."%)",1,.70,.22) end
      GameTooltip:Show()
    end
  end)
  b:HookScript("OnEnter",function(self)
    if currentSnapshot then
      for _,candidate in ipairs(currentSnapshot.upgrades or {}) do
        if candidate.upgrade.slot==self.inventoryID then A.ShowItemInsights(self,candidate);return end
      end
    end
  end)
  b:SetScript("OnLeave",function()GameTooltip:Hide();A.HideItemInsights()end)
  tinsert(equippedWidgets,b)
end
local function prepareEquipment()
  local left={{1,"Head"},{2,"Neck"},{3,"Shoulder"},{15,"Cloak"},{5,"Chest"},{9,"Wrist"},{10,"Hands"}}
  local right={{6,"Waist"},{7,"Legs"},{8,"Feet"},{11,"Ring 1"},{12,"Ring 2"},{13,"Trinket 1"},{14,"Trinket 2"}}
  for i,p in ipairs(left) do makeEquipSlot(p[1],p[2],40,-183-(i-1)*47) end
  for i,p in ipairs(right) do makeEquipSlot(p[1],p[2],365,-183-(i-1)*47) end
  local bottom={{16,"Main"},{17,"Off"},{18,"Range"},{0,"Ammo"},{4,"Shirt"},{19,"Tabard"}}
  for i,p in ipairs(bottom) do makeEquipSlot(p[1],p[2],82+(i-1)*47,-512) end
end
function A.ShowJunkMenu(slotButton)
  local data=slotButton and slotButton.aetherData
  local itemID=data and data.item and data.item.itemID
  if not itemID then return end
  if A.junkMenu and A.junkMenu:IsShown() and A.junkMenu.source==slotButton then
    A.junkMenu:Hide();return
  end
  if not A.junkMenu then
    local menu=CreateFrame("Frame",nil,frame)
    menu:SetSize(205,148);menu:SetFrameStrata("DIALOG");menu:SetFrameLevel(frame:GetFrameLevel()+60);menu:EnableMouse(true)
    local background=tint(menu,"BACKGROUND",.07,.05,.12,.99);background:SetAllPoints()
    local hint=textLabel(menu,"Applies to all copies",10,GOLD);hint:SetPoint("TOPLEFT",8,-7)
    makeButton(menu,"X",182,-3,19,19,function()menu:Hide()end)
    menu.choices={}
    for index,entry in ipairs({{"junk","Mark as Junk"},{"keep","Always Keep"},{"auto","Automatic"}}) do
      local choice,label=entry[1],entry[2]
      local button=makeButton(menu,label,5,-25-(index-1)*29,195,27,function()
        AetherInventoryDB.junkRules=AetherInventoryDB.junkRules or {}
        AetherInventoryDB.junkRules[menu.itemID]=choice~="auto" and choice or nil
        menu:Hide();A.Refresh()
      end)
      local check=button:CreateTexture(nil,"OVERLAY")
      check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
      check:SetSize(18,18);check:SetPoint("LEFT",button,"LEFT",4,0)
      menu.choices[choice]={button=button,check=check}
    end
    menu.deleteButton=makeButton(menu,"",5,-112,195,27,function()
      AetherInventoryDB.autoDeleteItems=AetherInventoryDB.autoDeleteItems or {}
      local items=AetherInventoryDB.autoDeleteItems
      items[menu.itemID]=not items[menu.itemID] or nil
      menu:Hide()
      if A.ScheduleJunkDeletion then A.ScheduleJunkDeletion() end
    end)
    frame:HookScript("OnHide",function()menu:Hide()end)
    A.junkMenu=menu
  end
  A.junkMenu.itemID=itemID
  A.junkMenu.source=slotButton
  local marked=AetherInventoryDB.autoDeleteItems and AetherInventoryDB.autoDeleteItems[itemID]
  A.junkMenu.deleteButton.label:SetText(marked and "Remove cleanup mark" or "Mark for cleanup")
  local rule=AetherInventoryDB.junkRules and AetherInventoryDB.junkRules[itemID]
  if rule~="junk" and rule~="keep" then rule="auto" end
  for choice,entry in pairs(A.junkMenu.choices) do
    entry.check:SetShown(choice==rule)
    if choice==rule then entry.button.label:SetTextColor(.30,1,.78)
    else entry.button.label:SetTextColor(unpack(LIGHT)) end
  end
  A.junkMenu:ClearAllPoints();A.junkMenu:SetPoint("TOPLEFT",slotButton,"TOPRIGHT",4,0)
  A.junkMenu:SetClampedToScreen(true);A.junkMenu:Show()
end
function A.UpdateJunkData(data)
  if not data then return end
  data.junkKind,data.junkReason,data.vendorValue=A.JunkInfo(data,isBagItemLocked(data.item,data.bag,data.slot))
end
function A.UpdateJunkBadge(button,data)
  local kind=data and data.junkKind
  local badge=button.junkBadge
  local compact=button.maStack and not InCombatLockdown()
  badge.bg:SetWidth(data and data.questReviewReason and (compact and 18 or 34) or 12)
  if data and data.questReviewReason then
    badge.label:SetText(compact and "Q?" or "Review");badge.label:SetTextColor(1,.82,.42)
    badge.bg:SetColorTexture(.28,.10,.02,.98);badge.edge:SetColorTexture(1,.48,.10,1)
    showBadge(badge,true);button.recent:Hide();button.recentLabel:Hide();return
  end
  if data and data.isQuestItem then
    badge.label:SetText("Q");badge.label:SetTextColor(1,.88,.42)
    badge.bg:SetColorTexture(.20,.10,.035,.98)
    badge.edge:SetColorTexture(.95,.68,.24,1)
    showBadge(badge,true)
    button.recent:Hide();button.recentLabel:Hide()
    return
  end
  badge.label:SetText(kind=="keep" and "K" or "J")
  badge.label:SetTextColor(.95,.88,.70)
  badge.bg:SetColorTexture(.08,.06,.10,.98)
  badge.edge:SetColorTexture(kind=="keep" and .30 or 1,kind=="keep" and .85 or .60,.25,1)
  showBadge(badge,kind=="junk" or kind=="keep")
  if kind=="junk" or kind=="keep" then button.recent:Hide();button.recentLabel:Hide() end
end
local function addStackTooltip(button)
  if not button.maVirtual or InCombatLockdown() then return end
  local g,d=button.maStack,button.aetherData
  if not d then return end
  if g then
    GameTooltip:AddLine(g.total.." total across "..#g.members.." real slots",.4,1,.85)
    if not g.open then
      GameTooltip:AddLine("Using, dragging or selling affects the smallest stack. Click + to show all stacks.",.94,.82,.58,true)
    end
  end
  GameTooltip:AddLine(A.NameForBag(d.bag).."  /  Slot "..d.slot.."  /  "..(d.item.stackCount or 1).." here",.82,.78,1,true)
end
local function stackBadge(b)
  if b.maExpand then return b.maExpand end
  local toggle=CreateFrame("Button",nil,b)
  b.maExpand=toggle
  toggle:SetPoint("TOPLEFT",b,"TOPLEFT",-1,1);toggle:SetSize(15,15)
  toggle:SetFrameLevel(b:GetFrameLevel()+9)
  local rim=tint(toggle,"BACKGROUND",.35,.94,.8,1);rim:SetAllPoints()
  local inside=tint(toggle,"BORDER",.06,.14,.18,1)
  inside:SetPoint("TOPLEFT",1,-1);inside:SetPoint("BOTTOMRIGHT",-1,1)
  toggle.label=textLabel(toggle,"+",12,{.53,1,.86});toggle.label:SetPoint("CENTER",0,1)
  toggle:SetScript("OnClick",function() GameTooltip:Hide();A.ToggleStack(b.maStack) end)
  toggle:SetScript("OnEnter",function(self)
    local g=b.maStack
    if not g or InCombatLockdown() then return end
    GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
    GameTooltip:SetText((g.open and "Collapse " or "Expand ")..#g.members.." stacks",.5,1,.85)
    for i,d in ipairs(g.members) do
      if i>10 then GameTooltip:AddLine("+"..(#g.members-10).." more");break end
      GameTooltip:AddDoubleLine(A.NameForBag(d.bag).."  /  Slot "..d.slot,tostring(d.item.stackCount),.9,.84,1,1,.84,.55)
    end
    GameTooltip:Show()
  end)
  toggle:SetScript("OnLeave",function() GameTooltip:Hide() end)
  return toggle
end
local function makeInventorySlot(section,bag,slot)
  -- Use the same native ItemButton type and Blizzard container template as
  -- Baganator on WoW Forever. Keep one permanent button for each physical slot:
  -- reusing/reparenting item buttons can taint Blizzard's protected item action.
  local buttonName="AetherInventoryBagSlot"..tostring(bag).."_"..tostring(slot)
  local b=CreateFrame("ItemButton",buttonName,section,"AetherInventoryLiveItemButtonTemplate")
  b:SetBagID(bag) -- Routes through Blizzard's secure OnAttributeChanged handler.
  b:SetID(slot)
  b:RegisterForClicks("AnyUp")
  A.ClearNativeNewItemGlow(b)
  b:HookScript("OnMouseUp",function(self,mouseButton)
    if rightClickDiagnostics and mouseButton=="RightButton" then
      local item=A.BagInfo(self:GetBagID(),self:GetID())
      local itemName=item and (item.name or item.hyperlink) or "empty"
      print("AI clickdiag: bag="..tostring(self:GetBagID()).." slot="..tostring(self:GetID())..
        " item="..tostring(itemName).." click=Blizzard bag-slot handler"..
        " mode="..(merchantIsOpen() and "vendor" or "item-use")..
        " locked="..tostring(self.lockKey and AetherInventoryDB and AetherInventoryDB.lockedItems
          and AetherInventoryDB.lockedItems[self.lockKey]==true or false))
    end
  end)
  b:SetSize(slotW,slotW)
  -- Do not write the native bagID field: Blizzard reads it during protected item use.
  local bg=tint(b,"BACKGROUND",.10,.08,.15,.93);bg:SetAllPoints()
  local under=tint(b,"BORDER",.26,.20,.37,.90);under:SetPoint("TOPLEFT",-1,1);under:SetPoint("BOTTOMRIGHT",1,-1)
  local core=tint(b,"ARTWORK",.10,.09,.15,.96);core:SetPoint("TOPLEFT",1,-1);core:SetPoint("BOTTOMRIGHT",-1,1)
  local icon=b:CreateTexture(nil,"OVERLAY");icon:SetPoint("TOPLEFT",3,-3);icon:SetPoint("BOTTOMRIGHT",-3,3)
  local count=textLabel(b,"",11,{1,1,1});count:SetPoint("BOTTOMRIGHT",-3,2)
  local marker=textLabel(b,"+",15,{.35,.66,.47});marker:SetPoint("CENTER");marker:SetTextColor(.38,.68,.48,.65)
  local recent=tint(b,"OVERLAY",.02,.61,.51,.96);recent:SetSize(23,12);recent:SetPoint("TOPRIGHT",-1,-1);recent:Hide()
  local recentLabel=textLabel(b,"NEW",7,{.91,1,.92});recentLabel:SetPoint("CENTER",recent,"CENTER",0,0);recentLabel:Hide()
  recent:SetDrawLayer("OVERLAY",6);recentLabel:SetDrawLayer("OVERLAY",7)
  local up=makeUpgradeBadge(b,"TOPLEFT","TOPLEFT",-2,3)
  local border=makeSlotBorder(b)
  local glow=makeGlow(b)
  b.attentionGlow=A.MakeAttentionGlow(b)
  A.DecorateSlot(b)
  local lockToggle=CreateFrame("Button",nil,b)
  lockToggle:SetSize(16,16);lockToggle:SetPoint("BOTTOMLEFT",b,"BOTTOMLEFT",0,0)
  lockToggle:SetFrameLevel(b:GetFrameLevel()+8)
  lockToggle:RegisterForClicks("LeftButtonUp","RightButtonUp")
  local lockPlate=lockToggle:CreateTexture(nil,"BACKGROUND")
  lockPlate:SetAllPoints();lockPlate:SetColorTexture(.025,.035,.06,.92)
  local lockIcon=lockToggle:CreateTexture(nil,"OVERLAY")
  lockIcon:SetAllPoints();lockIcon:SetTexCoord(.1875,.78125,.21875,.78125)
  lockIcon:SetTexture("Interface\\Buttons\\LockButton-Unlocked-Up");lockIcon:SetVertexColor(1,.88,.50,1)
  lockToggle:SetScript("OnClick",function(self,button)
    if button=="RightButton" then A.ShowJunkMenu(self:GetParent()) else toggleBagItemLock(self) end
  end)
  lockToggle:SetScript("OnEnter",function(self)
    GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
    local slotButton=self:GetParent()
    local locked=slotButton.lockKey and AetherInventoryDB and AetherInventoryDB.lockedItems
      and AetherInventoryDB.lockedItems[slotButton.lockKey]==true
    GameTooltip:SetBagItem(slotButton:GetBagID(),slotButton:GetID())
    addStackTooltip(slotButton)
    GameTooltip:AddLine(locked and "MA: LOCKED" or "Protect Item",1,.82,.42)
    GameTooltip:AddLine(locked and "Click to unlock. Protected from sales through MA while a vendor is open. Close the vendor to use or equip." or "Click to protect against vendor sales through MA. Use and equip normally away from vendors.",.88,.84,.94,true)
    GameTooltip:AddLine("Right-click this lock icon: Mark as Junk / Always Keep / Automatic.",1,.80,.38,true)
    local data=slotButton.aetherData
    if data and data.junkReason then GameTooltip:AddLine(data.junkReason,.95,.80,.50,true) end
    if InCombatLockdown() then GameTooltip:AddLine("Combat: clicking queues the change for after combat; current protection remains in effect.",1,.78,.35,true) end
    GameTooltip:Show()
  end)
  lockToggle:SetScript("OnLeave",function()GameTooltip:Hide()end)
  lockToggle:Hide()
  b.bg=bg;b.core=core;b.icon=icon;b.count=count;b.marker=marker;b.up=up;b.border=border;b.glow=glow;b.recent=recent;b.recentLabel=recentLabel
  b.lockToggle=lockToggle;b.lockIcon=lockIcon
  b.junkBadge=makeUpgradeBadge(b,"TOPRIGHT","TOPRIGHT",-3,-3)
  -- Compact single-letter marker; keep the gold edge behind the dark inset.
  b.junkBadge.bg:SetSize(12,12)
  b.junkBadge.edge:SetDrawLayer("OVERLAY",5)
  b.junkBadge.bg:SetDrawLayer("OVERLAY",6)
  b.junkBadge.label:SetDrawLayer("OVERLAY",7)
  b.durability=makeDurabilityBadge(b)
  b:HookScript("OnEnter",function(self)
    local it=A.BagInfo(self:GetBagID(),self:GetID())
    if it then
      GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
      GameTooltip:SetBagItem(self:GetBagID(),self:GetID())
      addStackTooltip(self)
      local dat=self.aetherData
      if dat and dat.junkReason then GameTooltip:AddLine("MA: "..dat.junkReason,1,.80,.40,true) end
      if dat and dat.vendorValue then
        local value=dat.vendorValue
        GameTooltip:AddLine("Vendor value (stack): "..floor(value/10000).."g "..floor(value%10000/100).."s "..(value%100).."c",.85,.85,.80)
      end
      GameTooltip:AddLine("Right-click the small lock icon to mark junk or keep this item.",.75,.72,.84,true)
      if dat and dat.upgrade then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("MA: POSSIBLE UPGRADE",.26,1,.4)
        GameTooltip:AddLine(A.UpgradeDetails(dat) or "Comparison unavailable.",1,1,1,true)
        GameTooltip:AddLine("Stat-weight estimate only. Compare the actual weapon damage and requirements.",.83,.8,.7,true)
      end
      if dat and dat.recent then GameTooltip:AddLine("Recently acquired",.35,1,.80) end
      if dat and dat.questReviewReason then
        GameTooltip:AddLine("MA: REVIEW QUEST ITEM",1,.60,.20)
        GameTooltip:AddLine(dat.questReviewReason,.95,.82,.68,true)
        GameTooltip:AddLine("May still have other uses or be needed if you accept the quest again. Review before selling or deleting; never automatically marked as junk.",.9,.86,.8,true)
      elseif dat and dat.isQuestItem then GameTooltip:AddLine("MA: QUEST ITEM",1,.82,.32) end
      if dat and dat.isQuestItem then GameTooltip:AddLine(A.QuestLinkDetails(dat),.9,.85,.7,true) end
      if self.lockKey and AetherInventoryDB and AetherInventoryDB.lockedItems and AetherInventoryDB.lockedItems[self.lockKey] then
        GameTooltip:AddLine("MA: LOCKED",1,.82,.42)
        GameTooltip:AddLine("Protected from sales through MA at vendors. Close the vendor to use, equip, or apply enhancements.",.88,.84,.94,true)
      end
      local state,percent=bagItemDurability(self:GetBagID(),self:GetID())
      if state=="broken" then GameTooltip:AddLine("MA: BROKEN",1,.34,.30)
      elseif state=="low" then GameTooltip:AddLine("MA: LOW DURABILITY ("..percent.."%)",1,.70,.22) end
      GameTooltip:Show()
      A.ShowItemInsights(self,dat)
    elseif self.maVirtual then
      GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
      GameTooltip:SetText(A.NameForBag(bag).."  /  Slot "..slot)
      GameTooltip:AddLine(A.BagFamilyLabel(A.BagFamily(bag)).."  /  Empty",.4,1,.85)
      GameTooltip:Show()
    end
  end)
  b:HookScript("OnLeave",function()GameTooltip:Hide();A.HideItemInsights()end)
  return b
end
local function createBagSection(bag)
  local section=CreateFrame("Frame",nil,scrollContent)
  section:SetID(bag)
  section:SetSize(680,40)
  local expand=CreateFrame("Button",nil,section)
  expand:SetPoint("TOPLEFT");expand:SetPoint("TOPRIGHT");expand:SetHeight(29)
  expand:SetScript("OnClick",function()
    if InCombatLockdown() or AetherInventoryDB.virtualStacks~=false then return end
    A.expandedEmptyBags=A.expandedEmptyBags or {}
    A.expandedEmptyBags[bag]=not A.expandedEmptyBags[bag]
    A.Refresh()
  end)
  expand:SetScript("OnEnter",function(self)
    if AetherInventoryDB.virtualStacks==false or not currentSnapshot then return end
    GameTooltip:SetOwner(self,"ANCHOR_TOP")
    GameTooltip:SetText("Physical bag space")
    for _,id in ipairs(A.bagIDs) do
      local info=currentSnapshot.byBag[id]
      if info.size>0 then
        GameTooltip:AddDoubleLine(A.NameForBag(id),info.free.." of "..info.size.." free",.96,.78,.48,.5,.92,.7)
      end
    end
    GameTooltip:Show()
  end)
  expand:SetScript("OnLeave",function() GameTooltip:Hide() end)
  local bg=tint(section,"BACKGROUND",.10,.078,.15,.75);bg:SetAllPoints()
  local header=tint(section,"ARTWORK",.18,.11,.27,.96)
  header:SetPoint("TOPLEFT",0,0);header:SetPoint("TOPRIGHT",0,0);header:SetHeight(29)
  local lab=textLabel(section,"",13,{.96,.78,.48});lab:SetPoint("TOPLEFT",10,-7)
  local counter=textLabel(section,"",11,{.50,.92,.70});counter:SetPoint("TOPRIGHT",-12,-8)
  local slots={}
  -- Enough for standard backpacks and bags; hidden unused slots cost no screen space.
  for i=1,36 do slots[i]=makeInventorySlot(section,bag,i) end
  bagSections[bag]={frame=section,slots=slots,title=lab,counter=counter,bg=bg,header=header,expand=expand}
end
local function updateEquipped(snap)
  if not frame then return end
  local upSlots={}
  local brokenCount,lowCount=0,0
  for _,entry in ipairs(snap.upgrades) do upSlots[entry.upgrade.slot]=true end
  for _,w in ipairs(equippedWidgets) do
    local icon=GetInventoryItemTexture("player",w.inventoryID)
    if w.ammoCount then w.ammoCount:SetText(icon and tostring(GetInventoryItemCount("player",0) or 0) or "") end
    if icon then w.icon:SetTexture(icon);w.icon:Show();w.abbrev:Hide()
    else w.icon:Hide();w.abbrev:Show() end
    local isUpgrade=upSlots[w.inventoryID]
    showBadge(w.up,isUpgrade);setGlow(w.glow,isUpgrade)
    local condition,percent=equipmentDurability(w.inventoryID)
    showDurabilityBadge(w.durability,condition,percent,true)
    if condition=="broken" then
      brokenCount=brokenCount+1
      w.ring:SetColorTexture(.78,.10,.14,1)
    elseif condition=="low" then
      lowCount=lowCount+1
      w.ring:SetColorTexture(.91,.52,.10,1)
    else
      w.ring:SetColorTexture(.76,.55,.30,.9)
    end
  end
  local name=UnitName("player") or "Adventurer"
  local className=select(1,UnitClass("player")) or ""
  if mainText then A.RefreshCharacterIdentity() end
  local lines={}
  if brokenCount>0 or lowCount>0 then
    lines[#lines+1]="|cffff5959BROKEN "..brokenCount.."|r   |cffffbd57LOW "..lowCount.."|r  (≤20%)"
  end
  if #snap.upgrades==0 then
    lines[#lines+1]="No clear stat-based upgrades detected."
    lines[#lines+1]="Hover items to inspect their details."
  else
    for i=1,#snap.upgrades do
      local item=snap.upgrades[i]
      lines[#lines+1]="|cff64e59cUPGRADE|r - "..(item.name or "Unknown item")
    end
  end
  if upgradeHeading then upgradeHeading:SetText(#snap.upgrades.." upgrades available in total") end
  if upgradeText then
    upgradeText:SetText(table.concat(lines,"\n\n"))
    local height=max(upgradeScroll:GetHeight(),upgradeText:GetStringHeight()+8)
    upgradeContent:SetHeight(height)
    upgradeScroll:UpdateScrollChildRect()
    local limit=max(0,height-upgradeScroll:GetHeight())
    scrollTextPanel(upgradeScroll,min(upgradeScroll:GetVerticalScroll(),limit))
  end
  if statText then
    local staBase,staEffective=apiValue(UnitStat,"player",3)
    local intBase,intEffective=apiValue(UnitStat,"player",4)
    local hp,hpMax=apiValue(UnitHealth,"player"),apiValue(UnitHealthMax,"player")
    local mana,manaMax=apiValue(UnitPower,"player",0),apiValue(UnitPowerMax,"player",0)
    local speed=displayedMovementSpeed("player")
    local healthText=hp and hpMax and (hp.."/"..hpMax) or "?"
    local manaText=mana and manaMax and (mana.."/"..manaMax) or "?"
    local speedText=speed and (floor(speed/7*100+0.5).."%") or "?"
    local function valueText(value,boosted)
      return (boosted and "|cff64e59c" or "|cffffffff")..tostring(value or "?").."|r"
    end
    local function fieldText(label,value,boosted)
      return "|cffffd36b"..label..":|r "..valueText(value,boosted)
    end
    local speedBoosted=type(speed)=="number" and speed>7.01
    A.UpdateVitalLabels()
    statText:SetText(fieldText("Speed",speedText,speedBoosted))
    statText:SetWidth(155);statText:SetJustifyH("LEFT")
  end
  if gearStatText then
    local armorBase,armorEffective=apiValue(UnitArmor,"player")
    local armor=armorEffective or armorBase or "?"
    local function valueText(value,base)
      local boosted=type(value)=="number" and type(base)=="number" and value>base
      return (boosted and "|cff64e59c" or "|cffffffff")..tostring(value or "?").."|r"
    end
    local function fieldText(label,value,base)
      return "|cffffd36b"..label..":|r "..valueText(value,base)
    end
    local armorBoosted=type(armorEffective)=="number" and type(armorBase)=="number" and armorEffective>armorBase
    local armorText="|cffffd36bArmor:|r "..(armorBoosted and "|cff64e59c" or "|cffffffff")..tostring(armor).."|r"
    local attributeLines={armorText}
    for index,name in ipairs({"Strength","Agility","Stamina","Intellect","Spirit"}) do
      attributeLines[#attributeLines+1]="|cffffd36b"..name..":|r "..A.AttributeText(index)
    end
    gearStatText:SetText(table.concat(attributeLines,"\n"))
    gearStatText:SetWidth(155);gearStatText:SetJustifyH("LEFT")
  end
  if summaryText then summaryText:SetText("") end
end
local function matches(data,category,q)
  if not data then return true end
  if A.rarityFilter~=nil and (not data.item or data.item.quality~=A.rarityFilter) then return false end
  if category=="Soulbound" and not A.IsSoulbound(data) then return false end
  if category=="Recent" and not data.recent then return false end
  if category=="Quest" and not data.isQuestItem then return false end
  if category=="Junk" and data.junkKind~="junk" then return false end
  if category~="All" and category~="Recent" and category~="Quest" and category~="Junk" and category~="Soulbound" and data.category~=category then return false end
  if q~="" then
    if not A.SearchMatches(data,q) then return false end
  end
  return true
end

function A.CreateLayoutOptions(parent)
  makeButton(parent,"",8,-352,340,28,function(self)
    AetherInventoryDB.windowLocked=not AetherInventoryDB.windowLocked
    self.label:SetText(AetherInventoryDB.windowLocked and "Window position: Locked" or "Window position: Unlocked")
    if frame then frame:StopMovingOrSizing() end
  end).label:SetText(AetherInventoryDB.windowLocked and "Window position: Locked" or "Window position: Unlocked")
  A.rarityViewButton=makeButton(parent,"",8,-388,340,28,function(self)
    if InCombatLockdown() then print("MA Inventory: change item order after combat.");return end
    A.rarityLayoutCache=nil
    AetherInventoryDB.rarityOrder=not AetherInventoryDB.rarityOrder
    if AetherInventoryDB.rarityOrder then setAutoSort(true) end
    self.label:SetText(AetherInventoryDB.rarityOrder and "Order: Rarity (Auto-sort On)" or "Order: Bag and slot")
    A.Refresh()
  end)
  A.rarityViewButton.label:SetText(AetherInventoryDB.rarityOrder and "Order: Rarity (Auto-sort On)" or "Order: Bag and slot")
  local note=textLabel(parent,"Rarity order turns Auto-sort on. Turning Auto-sort off restores bag order. Stacking is independent.",10,MUTED)
  note:SetPoint("TOPLEFT",8,-424);note:SetWidth(340);note:SetWordWrap(true)
  makeButton(parent,"",8,-466,340,28,function(self)
    if InCombatLockdown() then print("MA Inventory: change bag icon size after combat.");return end
    AetherInventoryDB.largeBagIcons=not AetherInventoryDB.largeBagIcons
    self.label:SetText(AetherInventoryDB.largeBagIcons and "Bag icons: Slightly larger" or "Bag icons: Typical")
    A.Refresh()
  end).label:SetText(AetherInventoryDB.largeBagIcons and "Bag icons: Slightly larger" or "Bag icons: Typical")
end
function A.RarityPositions(data,bag)
  -- Tooltip/cache updates must not rearrange the item being inspected.
  A.rarityLayoutCache=A.rarityLayoutCache or {}
  local parts={tostring(data.size)}
  for slot=1,data.size do
    local entry=data.items[slot]
    local item=entry and entry.item
    parts[#parts+1]=item and tostring(item.itemID or (entry.link or ""):match("item:(%d+)") or "occupied") or "empty"
  end
  local signature=table.concat(parts,"|")
  local cached=A.rarityLayoutCache[bag or 0]
  if cached and cached.signature==signature then return cached.positions end
  if cached and cached.size==data.size and A.rarityReorderAt and (A.PauseSortAtVendor() or GetTime()<A.rarityReorderAt) then return cached.positions end
  local order,positions={},{} 
  for slot=1,data.size do order[#order+1]=slot end
  table.sort(order,function(a,b)
    local x,y=data.items[a],data.items[b]
    if not x or not x.item then return (not y or not y.item) and a<b end
    if not y or not y.item then return true end
    local qx,qy=x.item.quality or -1,y.item.quality or -1
    if qx~=qy then return qx>qy end
    local nx,ny=x.name or "",y.name or ""
    if nx~=ny then return nx<ny end
    return a<b
  end)
  for position,slot in ipairs(order) do positions[slot]=position end
  A.rarityLayoutCache[bag or 0]={signature=signature,positions=positions,size=data.size}
  return positions
end
function A.PulseItems()
  if not frame or not frame:IsShown() then return end
  local query=searchBox and searchBox:GetText():lower() or ""
  local active=filter~="All" or query~="" or A.rarityFilter~=nil
  local alpha=.60+.40*(.5+.5*math.sin(GetTime()*5))
  for _,section in pairs(bagSections) do
    for _,button in ipairs(section.slots) do
      local data=button.aetherData
      local match=data and data.item and matches(data,filter,query)
      local recent=data and isRecentItem(data)
      local show=match and (active or recent)
      for _,edge in ipairs(button.attentionGlow or {}) do
        edge:SetShown(show==true)
        if show then
          if active then edge:SetVertexColor(1,.78,.12)
          elseif data.upgrade then edge:SetVertexColor(.25,1,.35)
          else edge:SetVertexColor(.25,.7,1) end
          edge:SetAlpha(alpha*(edge.pulseStrength or 1))
        end
      end
    end
  end
end

local function setItemVisual(button,data,selected)
  button.aetherData=data
  button.marker:SetText("+");button.marker:SetAlpha(1)
  button.recent:SetAlpha(1);button.recentLabel:SetAlpha(1)
  button.recentLabel:SetText("NEW")
  A.ClearNativeNewItemGlow(button)
  if data and data.item then
    local item=data.item
    local lockKey=itemLockKey(item,data.bag,data.slot)
    local locked=lockKey~=nil and AetherInventoryDB and AetherInventoryDB.lockedItems
      and AetherInventoryDB.lockedItems[lockKey]==true or false
    button.lockKey=lockKey
    A.SetSlotMouseEnabled(button,locked)
    button.lockToggle:SetShown(true)
    button.lockIcon:SetTexture(locked and "Interface\\Buttons\\LockButton-Locked-Up" or "Interface\\Buttons\\LockButton-Unlocked-Up")
    button.lockIcon:SetVertexColor(locked and .48 or 1,locked and 1 or .88,locked and .62 or .50,1)
    button.lockToggle:SetAlpha(locked and 1 or .78)
    local quality=A.quality[item.quality or 1] or A.quality[1]
    button.icon:SetTexture(item.iconFileID or "Interface\\Icons\\INV_Misc_QuestionMark")
    button.icon:SetAlpha(selected and 1 or .16)
    button.icon:Show();button.marker:Hide()
    local g=button.maStack
    local count=g and not g.open and not button.maFolded and g.total or item.stackCount
    button.count:SetText(count and count>1 and tostring(count) or "")
    if g and not g.open then button.count:SetTextColor(.50,1,.85) else button.count:SetTextColor(1,1,1) end
    button.count:SetAlpha(selected and 1 or .30)
    button.recent:SetShown(data.recent==true);button.recentLabel:SetShown(data.recent==true)
    button.bg:SetColorTexture(.10,.08,.15,.95)
    for _,border in ipairs(button.border) do border:SetColorTexture(quality[1],quality[2],quality[3],selected and .95 or .70) end
    if data.questReviewReason then
      for _,border in ipairs(button.border) do border:SetColorTexture(1,.48,.10,1) end
    end
    local condition,percent=bagItemDurability(data.bag,data.slot)
    showDurabilityBadge(button.durability,condition,percent)
    if condition=="broken" then
      for _,border in ipairs(button.border) do border:SetColorTexture(.90,.12,.16,1) end
    elseif condition=="low" then
      for _,border in ipairs(button.border) do border:SetColorTexture(1,.58,.12,1) end
    end
    setGlow(button.glow,data.upgrade~=nil and selected)
    showBadge(button.up,data.upgrade~=nil and selected)
  else
    button.lockKey=nil;button.lockToggle:Hide()
    A.SetSlotMouseEnabled(button,false)
    button.icon:Hide();button.count:SetText("");button.recent:Hide();button.recentLabel:Hide();showBadge(button.up,false);showDurabilityBadge(button.durability,nil);setGlow(button.glow,false);button.marker:Show()
    button.bg:SetColorTexture(.07,.16,.13,.70)
    for _,border in ipairs(button.border) do border:SetColorTexture(.26,.58,.42,.45) end
  end
end
local function applyFilters()
  if not currentSnapshot or InCombatLockdown() then return end
  local query=searchBox and searchBox:GetText():lower() or ""
  local filteredView=filter~="All" or query~="" or A.rarityFilter~=nil
  local matchCount=0
  for _,bag in ipairs(A.bagIDs) do
    local section=bagSections[bag]
    local dat=currentSnapshot.byBag[bag]
    for slot=1,dat.size do
      local item=dat.items[slot]
      if item then item.recent=isRecentItem(item) end
      A.UpdateJunkData(item)
      local selected=matches(item,filter,query)
      local button=section.slots[slot]
      setItemVisual(button,item,selected)
      A.UpdateJunkBadge(button,item)
      local visible=not section.collapsed and not button.maFolded
      if not button.maFolded then button:SetShown(visible) end
      if visible and item and selected then matchCount=matchCount+1 end
    end
  end
  for cat,b in pairs(filterButtons) do
    if cat==filter then b.label:SetTextColor(.30,1,.78)
    else b.label:SetTextColor(.82,.70,.91) end
  end
  if emptyFilterText then
    if filteredView and matchCount==0 then
      local label=filter~="All" and filter or "search"
      emptyFilterText:SetText("No "..label.." items match this view.")
      emptyFilterText:Show()
    else emptyFilterText:Hide() end
  end
end
local function setSectionArt(section,visible)
  section.bg:SetShown(visible);section.header:SetShown(visible)
  section.title:SetShown(visible);section.counter:SetShown(visible);section.expand:SetShown(visible)
end
local function placeCell(button,index,columns)
  local x=12+((index-1)%columns)*(slotW+gap)
  local y=-35-floor((index-1)/columns)*(slotW+gap)
  if x~=button.maLayoutX or y~=button.maLayoutY then
    button:ClearAllPoints();button:SetPoint("TOPLEFT",button:GetParent(),"TOPLEFT",x,y)
    button.maLayoutX=x;button.maLayoutY=y
  end
end
local function setFolded(button,folded)
  if folded and not button.maFolded then
    button:Hide()
    RegisterStateDriver(button,"visibility","[combat] show; hide")
  elseif not folded and button.maFolded then
    UnregisterStateDriver(button,"visibility")
  end
  button.maFolded=folded
end
local function setBagHeight(height)
  scrollContent:SetHeight(height)
  if (scrollContent:GetAttribute("maOffset") or 0)>max(0,height-scrollFrame:GetHeight()) then
    scrollContent:Execute([[self:RunAttribute("maScrollBy",0)]])
  end
end
local function virtualLayout(snap,width,columns)
  local cells,visible=A.StackLayout(snap)
  local height=49+ceil(visible/columns)*(slotW+gap)
  local full=49+ceil(#cells/columns)*(slotW+gap)
  -- Keep all native ItemButtons with their original parents and bag/slot IDs.
  -- Place overflow at distinct coordinates before entering combat.
  for _,bag in ipairs(A.bagIDs) do
    local sec=bagSections[bag]
    sec.collapsed=false
    sec.frame:SetSize(width,full-8)
    sec.frame:ClearAllPoints();sec.frame:SetPoint("TOPLEFT",scrollContent,"TOPLEFT",0,0)
    sec.frame:Show()
    setSectionArt(sec,bag==0)
    for i=snap.byBag[bag].size+1,#sec.slots do
      local b=sec.slots[i]
      setFolded(b,false);b:Hide();b.aetherData=nil;b.maStack=nil
    end
  end
  local first=bagSections[0]
  first.title:SetText("All bags  /  "..(visible-snap.free).." item icons")
  first.counter:SetText(snap.free.." of "..snap.total.." slots empty")
  for index,cell in ipairs(cells) do
    local b=bagSections[cell.bag].slots[cell.slot]
    b.maVirtual=true;b.maStack=cell.group
    b:SetSize(slotW,slotW)
    placeCell(b,index,columns)
    setFolded(b,index>visible)
    if not b.maFolded then b:Show() end
    if cell.first and cell.group then
      local badge=stackBadge(b)
      badge.label:SetText(cell.group.open and "-" or "+");badge:Show()
    elseif b.maExpand then b.maExpand:Hide() end
  end
  scrollContent.maVirtual=true
  scrollContent:SetAttribute("maExpandedHeight",full)
  scrollContent:SetAttribute("maGroupedHeight",height)
  setBagHeight(height)
end
local function refreshBagSections(snap)
  slotW=AetherInventoryDB.largeBagIcons and 44 or 40
  -- Fit full-size slots within the viewport, leaving 12px padding on each side.
  local availableWidth=scrollContent:GetWidth() or 680
  local columns=max(1,floor((availableWidth-24+gap)/(slotW+gap)))
  -- Prime every physical native item button once before folding copies.
  if not primingInventory and AetherInventoryDB.virtualStacks~=false then
    virtualLayout(snap,availableWidth,columns)
    return
  end
  if scrollContent.maVirtual then
    scrollContent.maVirtual=nil
    scrollContent:SetAttribute("maExpandedHeight",nil)
    scrollContent:SetAttribute("maGroupedHeight",nil)
    for _,sec in pairs(bagSections) do
      setSectionArt(sec,true)
      for _,b in ipairs(sec.slots) do
        setFolded(b,false);b.maVirtual=nil;b.maStack=nil
        if b.maExpand then b.maExpand:Hide() end
      end
    end
  end
  local y=0
  for _,bag in ipairs(A.bagIDs) do
    local sec=bagSections[bag];local data=snap.byBag[bag];local size=data.size
    local free=data.free or 0
    local rarityPositions=AetherInventoryDB.rarityOrder and A.RarityPositions(data,bag)
    if size==0 and AetherInventoryDB.compactEmptyBags~=false then
      sec.frame:Hide()
    else
    sec.frame:Show()
    local collapsed=AetherInventoryDB.compactEmptyBags~=false and free==size and not (A.expandedEmptyBags and A.expandedEmptyBags[bag])
    sec.collapsed=collapsed
    local rows=collapsed and 0 or ceil(size/columns)
    local h=max(36,37+rows*(slotW+gap)+4)
    sec.frame:SetSize(availableWidth,h)
    sec.frame:ClearAllPoints();sec.frame:SetPoint("TOPLEFT",scrollContent,"TOPLEFT",0,-y)
    sec.title:SetText(A.NameForBag(bag)..(collapsed and size>0 and "  [+]" or ""))
    if size>0 then
      local familyLabel=A.BagFamilyLabel(data.family)
      sec.counter:SetText(free.." of "..size.." empty"..(data.specialty and (" · "..familyLabel) or ""))
    else sec.counter:SetText("No bag equipped") end
    for i=1,36 do
      local slot=sec.slots[i]
      slot:SetSize(slotW,slotW)
      local visibleIndex=i<=size and (rarityPositions and rarityPositions[i] or i)
      if visibleIndex and not collapsed then
        placeCell(slot,visibleIndex,columns)
        slot:Show()
      else slot:Hide() end
    end
    y=y+h+9
    end
  end
  setBagHeight(max(1,y+10))
end
local function showBagCounts(snap)
  if footerText then
    footerText:SetText("BAGS "..(snap.total-snap.free).."/"..snap.total.."  •  |cff73e6a5"..snap.freeGeneral.." general free|r  •  |cff85dfff"..snap.freeSpecialty.." specialty free|r")
  end
end
function A.RefreshCombat()
  if not UIReady or not frame or not frame:IsShown() then return end
  -- Visual-only: do not move/show/hide secure buttons or change their mouse
  -- state, attributes, or inherited native item-use scripts during combat.
  local query=searchBox and searchBox:GetText():lower() or ""
  local count=0
  local space={free=0,total=0,freeGeneral=0,freeSpecialty=0}
  for _,bag in ipairs(A.bagIDs) do
    local section=bagSections[bag]
    if section then
      local size,free=A.BagSize(bag),0
      local specialty=A.BagFamily(bag)~=0
      for slot,button in ipairs(section.slots) do
        local item=A.BagInfo(bag,slot)
        if slot<=size and not item then free=free+1 end
        if button.maExpand then button.maExpand:Hide() end
        local data
        if item then
          local link=item.hyperlink or A.BagLink(bag,slot)
          local category=A.Category(link,item)
          local quest,completed,review=A.QuestInfo(bag,slot,item,category)
          data={bag=bag,slot=slot,item=item,link=link,category=category,isQuestItem=quest,questCompleted=completed,questReviewReason=review,name=A.ItemDisplayName(link,item)}
          data.recent=isRecentItem(data)
          data.upgrade=A.UpgradeFor(link)
          A.UpdateJunkData(data)
        end
        button.aetherData=data
        local selected=data and matches(data,filter,query)
        if selected then count=count+1 end
        button.icon:SetTexture(item and item.iconFileID or nil)
        button.icon:SetShown(item~=nil)
        button.icon:SetAlpha(selected and 1 or .16)
        button.count:SetText(item and (item.stackCount or 0)>1 and tostring(item.stackCount) or "")
        button.count:SetTextColor(1,1,1)
        button.count:SetAlpha(selected and 1 or .25)
        button.marker:SetText(item and "" or "+")
        button.marker:SetShown(item==nil)
        button.marker:SetAlpha(item and 0 or .65)
        button.recent:SetAlpha(data and data.recent and 1 or 0)
        button.recentLabel:SetText("NEW")
        button.recent:SetShown(data~=nil and data.recent==true)
        button.recentLabel:SetShown(data~=nil and data.recent==true)
        A.UpdateJunkBadge(button,data)
        showBadge(button.up,false);setGlow(button.glow,false)
        local quality=A.quality[item and item.quality or 1] or A.quality[1]
        for _,border in ipairs(button.border) do border:SetColorTexture(quality[1],quality[2],quality[3],selected and .95 or .70) end
        local key=item and itemLockKey(item,bag,slot)
        button.lockKey=key
        local pending=key and A.pendingItemLocks and A.pendingItemLocks[key]
        button.lockIcon:SetVertexColor(pending~=nil and 1 or .8,pending~=nil and .55 or .8,pending~=nil and .15 or .8,1)
      end
      space.total=space.total+size;space.free=space.free+free
      local key=specialty and "freeSpecialty" or "freeGeneral"
      space[key]=space[key]+free
      if currentSnapshot then
        local info=currentSnapshot.byBag[bag]
        info.free=free
      end
      if not scrollContent.maVirtual and size>0 then
        section.counter:SetText(free.." of "..size.." empty"..(specialty and (" · "..A.BagFamilyLabel(A.BagFamily(bag))) or ""))
      end
    end
  end
  showBagCounts(space)
  if scrollContent.maVirtual then
    bagSections[0].title:SetText("All bags  /  Individual stacks in combat")
    bagSections[0].counter:SetText(space.free.." of "..space.total.." slots empty")
  end
  for _,button in ipairs(equippedWidgets) do
    local icon=GetInventoryItemTexture("player",button.inventoryID)
    if button.ammoCount then button.ammoCount:SetText(icon and tostring(GetInventoryItemCount("player",0) or 0) or "") end
    button.icon:SetTexture(icon);button.icon:SetShown(icon~=nil);button.abbrev:SetShown(icon==nil)
  end
  for cat,b in pairs(filterButtons) do
    if cat==filter then b.label:SetTextColor(.30,1,.78) else b.label:SetTextColor(.82,.70,.91) end
  end
  if frame.combatNote then frame.combatNote:SetText("Combat  /  "..count.." matches. Lock changes apply after combat.") end
end
function A.Refresh()
  if not UIReady or not frame or not frame:IsShown() then return end
  -- Bag slots are secure drag buttons. Do not reposition/show/hide them from
  -- addon code during combat; refresh their layout as soon as combat ends.
  if InCombatLockdown() then A.RefreshCombat();return end
  local virtual=AetherInventoryDB.virtualStacks~=false
  frame.bagTitle:SetText(virtual and "COMBINED BAGS" or "BAGS BY PHYSICAL SLOT")
  if frame.combatNote then frame.combatNote:SetText(A.merchantOpen and A.BuybackSummary() or
    (virtual and "Click + for individual stacks. Space counts use real slots." or "Filters dim nonmatches. Physical slots stay in place.")) end
  setBagActionMode()
  currentSnapshot=A.Snapshot()
  A.UpdateSpaceNotice(currentSnapshot)
  if A.buybackButton then A.buybackButton:SetShown(A.merchantOpen==true) end
  updatePetPage(currentSnapshot)
  updateEquipped(currentSnapshot)
  renderCharacterPage()
  refreshBagSections(currentSnapshot)
  applyFilters()
  showBagCounts(currentSnapshot)
  if footerText then
    local copper=type(GetMoney)=="function" and (GetMoney() or 0) or 0
    local gold=floor(copper/10000); local silver=floor(copper%10000/100); local cp=copper%100
    if footerGoldText then footerGoldText:SetText(gold.."g  "..silver.."s  "..cp.."c") end
  end
  if summaryText then summaryText:SetText("") end
  if model then
    local ok=pcall(function()model:SetUnit("player");if model.maApplyView then model.maApplyView() end end)
    if not ok then model:Hide() end
  end
end
function A.Toggle()
  if InCombatLockdown() then
    print("MA Inventory: use the secure B/C binding or X close button during combat.")
    return
  end
  primingInventory=false
  if frame then frame:SetAlpha(1) end
  if not UIReady then A.CreateUI() end
  -- A deliberate user toggle takes ownership away from merchant auto-open.
  merchantOpenedInventory=false
  if frame:IsShown() then frame:Hide() else frame:Show(); A.Refresh() end
end
_G.AetherInventory_Toggle=function() A.Toggle() end

local function createGearSummary()
  local statDivider=line(frame,24,-577,397,.69,.48,.29,.60);gearElements[#gearElements+1]=statDivider
  local statLabel=textLabel(frame,"STATS / GEAR",13,GOLD);statLabel:SetPoint("TOPLEFT",24,-568);statLabel:SetWidth(397);statLabel:SetJustifyH("CENTER")
  gearElements[#gearElements+1]=statLabel
  statText=textLabel(frame,"",11,LIGHT);statText:SetPoint("TOPLEFT",38,-619);statText:SetSpacing(2)
  gearElements[#gearElements+1]=statText
  A.vitalHealth=textLabel(frame,"",11,LIGHT);A.vitalHealth:SetPoint("TOPLEFT",38,-591);A.vitalHealth:SetWidth(155)
  A.vitalMana=textLabel(frame,"",11,LIGHT);A.vitalMana:SetPoint("TOPLEFT",38,-605);A.vitalMana:SetWidth(155)
  gearElements[#gearElements+1]=A.vitalHealth;gearElements[#gearElements+1]=A.vitalMana
  local attributeDivider=line(frame,38,-635,155,.69,.48,.29,.70)
  gearElements[#gearElements+1]=attributeDivider
  gearStatText=textLabel(frame,"",11,LIGHT);gearStatText:SetPoint("TOPLEFT",38,-644);gearStatText:SetSpacing(2)
  gearElements[#gearElements+1]=gearStatText
  -- Individual hover regions follow the summary's 11px font plus 2px line spacing.
  for _,entry in ipairs({{"Health","HEALTH",591},{"Mana","POWER",605},{"Movement Speed","MOVESPEED",619},
    {"Armor","ARMOR",644},{"Strength","STRENGTH",657},{"Agility","AGILITY",670},
    {"Stamina","STAMINA",683},{"Intellect","INTELLECT",696},{"Spirit","SPIRIT",709}}) do
    local hover=A.CreateStatHover(frame)
    hover.entry={text=entry[1],statKey=entry[2]}
    hover:SetPoint("TOPLEFT",frame,"TOPLEFT",36,-entry[3]+1);hover:SetSize(157,13)
    gearElements[#gearElements+1]=hover
  end
  summaryText=textLabel(frame,"",12,TEAL);summaryText:SetPoint("TOPLEFT",24,-615);summaryText:Hide()
  gearElements[#gearElements+1]=summaryText
  local columnDivider=tint(frame,"BORDER",.69,.48,.29,.60)
  columnDivider:SetPoint("TOPLEFT",199,-591);columnDivider:SetSize(1,132)
  gearElements[#gearElements+1]=columnDivider
  upgradeHeading=textLabel(frame,"",11,TEAL)
  upgradeHeading:SetPoint("TOPLEFT",210,-591);upgradeHeading:SetWidth(211);upgradeHeading:SetHeight(26)
  upgradeHeading:SetJustifyV("TOP")
  gearElements[#gearElements+1]=upgradeHeading
  upgradeScroll=CreateFrame("ScrollFrame","AetherInventoryUpgradeScroll",frame,"UIPanelScrollFrameTemplate")
  upgradeScroll:SetPoint("TOPLEFT",frame,"TOPLEFT",210,-620);upgradeScroll:SetSize(190,103)
  upgradeScroll:EnableMouseWheel(true)
  upgradeContent=CreateFrame("Frame",nil,upgradeScroll)
  upgradeContent:SetSize(190,103);upgradeScroll:SetScrollChild(upgradeContent)
  upgradeText=textLabel(upgradeContent,"",11,LIGHT)
  upgradeText:SetPoint("TOPLEFT",0,-2);upgradeText:SetWidth(190);upgradeText:SetSpacing(2)
  upgradeText:SetWordWrap(true);upgradeText:SetNonSpaceWrap(true)
  upgradeScroll:SetScript("OnMouseWheel",function(self,delta)
    local limit=max(0,upgradeContent:GetHeight()-self:GetHeight())
    scrollTextPanel(self,max(0,min(limit,self:GetVerticalScroll()-delta*32)))
  end)
  gearElements[#gearElements+1]=upgradeScroll

end

function A.CreateRarityFilter(parent)
  local dropdown=makeButton(parent,"All Rarities  v",1024,-133,126,26,nil)
  local menu=CreateFrame("Frame",nil,dropdown)
  menu:SetPoint("TOPRIGHT",dropdown,"BOTTOMRIGHT",0,-3)
  menu:SetSize(160,256);menu:SetFrameStrata("DIALOG")
  menu:SetFrameLevel(dropdown:GetFrameLevel()+20);menu:EnableMouse(true)
  local background=tint(menu,"BACKGROUND",.08,.06,.13,.98);background:SetAllPoints()
  local options={{-1,"All Rarities"},{0,"Poor"},{1,"Common"},{2,"Uncommon"},{3,"Rare"},{4,"Epic"},{5,"Legendary"},{6,"Artifact"},{7,"Heirloom"}}
  for index,entry in ipairs(options) do
    local quality,label=entry[1],entry[2]
    local row=makeButton(menu,label,4,-4-(index-1)*28,152,26,function()
      A.rarityFilter=quality>=0 and quality or nil
      dropdown.label:SetText(label.."  v")
      menu:Hide()
      A.Refresh()
    end)
    local color=A.quality[quality]
    if color then row.label:SetTextColor(color[1],color[2],color[3]) end
  end
  dropdown:SetScript("OnClick",function()menu:SetShown(not menu:IsShown())end)
  parent:HookScript("OnHide",function()menu:Hide()end)
  menu:Hide()
end
function A.CreateBagScrollControls()
  -- Outside the 460..1140 bag viewport; never cover headers or item slots.
  local rail=tint(frame,"BACKGROUND",.10,.065,.17,.82)
  rail:SetPoint("TOPLEFT",1148,-212);rail:SetSize(24,489)
  local guide=tint(frame,"BORDER",.70,.49,.25,.36)
  guide:SetPoint("TOPLEFT",1159,-246);guide:SetSize(2,421)
  for _,direction in ipairs({-1,1}) do
    local d=direction
    local b=makeButton(frame,"",1148,d==-1 and -212 or -677,24,24,nil,"SecureHandlerClickTemplate")
    b:RegisterForClicks("LeftButtonUp")
    b:SetFrameRef("maContent",scrollContent)
    b:SetAttribute("maStep",d*170)
    b:SetAttribute("_onclick",[[self:GetFrameRef("maContent"):RunAttribute("maScrollBy",self:GetAttribute("maStep"))]])
    for _,y in ipairs({3,-3}) do
      for _,side in ipairs({-1,1}) do
        local stroke=tint(b,"OVERLAY",1,.78,.34,1)
        stroke:SetSize(10,2);stroke:SetPoint("CENTER",b,"CENTER",side*3.2,y)
        stroke:SetRotation(side*d*math.pi/4)
      end
    end
    local highlight=b:CreateTexture(nil,"HIGHLIGHT")
    highlight:SetAllPoints();highlight:SetColorTexture(1,.72,.24,.16)
    b:HookScript("OnEnter",function(self)
      GameTooltip:SetOwner(self,"ANCHOR_LEFT");GameTooltip:SetText(d==-1 and "Scroll bags up" or "Scroll bags down")
      GameTooltip:AddLine("You can also use the mouse wheel.",.85,.8,.95);GameTooltip:Show()
    end)
    b:HookScript("OnLeave",function()GameTooltip:Hide()end)
  end
end
function A.CreateUI()
  if UIReady then return end
  ensureToggleButton()
  frame=CreateFrame("Frame","AetherInventory_Main",UIParent)
  UISpecialFrames=UISpecialFrames or {}
  local escapeRegistered=false
  for _,name in ipairs(UISpecialFrames) do
    if name=="AetherInventory_Main" then escapeRegistered=true;break end
  end
  if not escapeRegistered then tinsert(UISpecialFrames,"AetherInventory_Main") end
  setToggleWindowReference()
  frame:SetSize(FRAME_W,FRAME_H)
  frame:SetFrameStrata("HIGH")
  frame:SetToplevel(true)
  frame:SetMovable(true);frame:EnableMouse(true)
  frame:SetClampedToScreen(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart",function(self) if not InCombatLockdown() and not AetherInventoryDB.windowLocked then self:StartMoving() end end)
  frame:SetScript("OnDragStop",function(self) self:StopMovingOrSizing();savePosition() end)
  frame:SetScript("OnHide",function()
    A.CloseStackView()
    if searchBox then searchBox:SetText("");searchBox:ClearFocus() end
    A.HideItemInsights()
    if not InCombatLockdown() then GameTooltip:Hide() end
  end)
  frame:SetScript("OnShow",function() A.Refresh() end)
  panelTexture=frame:CreateTexture(nil,"BACKGROUND"); panelTexture:SetAllPoints();panelTexture:SetTexture(A.media.."panel")
  local head=textLabel(frame,"MA INVENTORY",25,{1,.84,.55});head:SetFont("Fonts\\MORPHEUS.TTF",28,"OUTLINE");head:SetPoint("TOPLEFT",118,-20)
  local sub=textLabel(frame,"CHARACTER  /  EQUIPMENT  /  BAGS",12,{.76,.62,.89});sub:SetPoint("TOPLEFT",118,-60)
  local version=textLabel(frame,"Version "..A.version,12,{.90,.78,.64});version:SetPoint("TOPRIGHT",-82,-35)
  local close=makeButton(frame,"X",1125,-20,35,32,nil,"SecureHandlerClickTemplate")
  close:SetScript("PreClick",function()primingInventory=false end)
  close:SetFrameRef("window",frame)
  close:SetAttribute("_onclick",[[ self:GetFrameRef("window"):Hide() ]])
  close.label:SetTextColor(1,.45,.38)
  line(frame,24,-82,1130,.73,.49,.36,.82)
  line(frame,440,-100,1,.45,.29,.57,.9)
  local divider=tint(frame,"BORDER",.54,.35,.61,.70);divider:SetPoint("TOPLEFT",438,-93);divider:SetSize(2,635)
  local leftTitle=textLabel(frame,"CHARACTER & EQUIPMENT",15,GOLD);leftTitle:SetPoint("TOPLEFT",26,-105)
  mainText=textLabel(frame,"",12,LIGHT);mainText:SetPoint("TOPLEFT",26,-129)
  model=CreateFrame("PlayerModel",nil,frame)
  model:SetSize(261,267);model:SetPoint("TOPLEFT",frame,"TOPLEFT",90,-235)
  local ok=pcall(function()model:SetUnit("player"); if model.SetCamDistanceScale then model:SetCamDistanceScale(1.1) end end)
  if not ok then model:Hide() end
  A.EnableCharacterView(model)
  A.CreateCharacterScene()
  prepareEquipment()
  A.CreateQuickOutfits(frame,makeButton,gearElements)
  gearElements[#gearElements+1]=model
  for _,w in ipairs(equippedWidgets) do gearElements[#gearElements+1]=w end
  createGearSummary()

  local tabWidths={Gear=37,Stats=37,Reputation=56,Skills=37,Currency=47,Titles=37,Pet=32,Settings=51}
  local totalTabWidth=4*(#characterPages-1)
  for _,page in ipairs(characterPages) do totalTabWidth=totalTabWidth+tabWidths[page] end
  local tx=24+(397-totalTabWidth)/2
  for _,page in ipairs(characterPages) do
    local tab=makeButton(frame,page,tx,-148,tabWidths[page],26,nil,"SecureHandlerClickTemplate")
    tab:RegisterForClicks("LeftButtonUp")
    tab:SetAttribute("showGear",page=="Gear")
    for index,widget in ipairs(equippedWidgets) do tab:SetFrameRef("gear"..index,widget) end
    tab:SetFrameRef("gear"..(#equippedWidgets+1),A.petShortcut)
    tab:SetAttribute("gearCount",#equippedWidgets+1)
    tab:SetAttribute("_onclick",[[
      local show=self:GetAttribute("showGear")
      for i=1,self:GetAttribute("gearCount") do
        local gear=self:GetFrameRef("gear"..i)
        if show then gear:Show() else gear:Hide() end
      end
    ]])
    tab:HookScript("OnClick",function()
      characterPage=page
      if characterScroll then scrollTextPanel(characterScroll,0) end
      renderCharacterPage()
    end)
    tab.label:SetFont("Fonts\\FRIZQT__.TTF",9,"OUTLINE")
    characterTabs[page]=tab
    tx=tx+tabWidths[page]+4
  end
  -- The portrait's Pet shortcut uses the same secure equipment visibility path.
  if A.petShortcut then
    for index,widget in ipairs(equippedWidgets) do A.petShortcut:SetFrameRef("gear"..index,widget) end
    A.petShortcut:SetAttribute("gearCount",#equippedWidgets)
    A.petShortcut:SetAttribute("_onclick",[[
      for i=1,self:GetAttribute("gearCount") do self:GetFrameRef("gear"..i):Hide() end
      self:Hide()
    ]])
  end
  characterScroll=CreateFrame("ScrollFrame","MAInventoryCharacterScroll",frame,"UIPanelScrollFrameTemplate")
  characterScroll:SetSize(380,536);characterScroll:SetPoint("TOPLEFT",frame,"TOPLEFT",25,-180)
  characterScroll:EnableMouseWheel(true)
  characterContent=CreateFrame("Frame",nil,characterScroll)
  characterContent:SetWidth(368);characterContent:SetHeight(1)
  characterScroll:SetScrollChild(characterContent)
  createSettingsPage()
  createPetPage()
  characterScroll:SetScript("OnMouseWheel",function(self,delta)
    local limit=max(0,characterContent:GetHeight()-self:GetHeight())
    scrollTextPanel(self,max(0,min(limit,self:GetVerticalScroll()-delta*58)))
  end)
  characterScroll:Hide()
  renderCharacterPage()
  autoSortEnabled=not (AetherInventoryDB and AetherInventoryDB.autoSortEnabled==false)
  if A.autoSortButton then A.autoSortButton.label:SetText(autoSortEnabled and "Auto-sort: On" or "Auto-sort: Off") end

  local bagTitle=textLabel(frame,"BAGS BY PHYSICAL SLOT",15,GOLD);bagTitle:SetPoint("TOPLEFT",459,-105)
  frame.bagTitle=bagTitle
  A.stackButton=makeButton(frame,"",677,-101,100,23,function()
    if InCombatLockdown() then print("MA Inventory: change stacking after combat.");return end
    A.SetStackOption("virtualStacks",AetherInventoryDB.virtualStacks==false)
    A.UpdateStackLabels()
    scrollContent:Execute([[self:RunAttribute("maScrollBy",nil)]])
    A.Refresh()
  end)
  A.UpdateStackLabels()
  local note=textLabel(frame,"Filters dim nonmatches; physical slots stay in place.",10,MUTED);note:SetPoint("TOPRIGHT",-31,-107);note:SetSize(360,23);note:SetWordWrap(true);note:SetJustifyH("RIGHT");frame.combatNote=note
  searchBox=CreateFrame("EditBox",nil,frame,"InputBoxTemplate")
  searchBox:SetPoint("TOPLEFT",frame,"TOPLEFT",473,-133)
  searchBox:SetSize(540,26)
  searchBox:SetAutoFocus(false)
  searchBox:SetTextInsets(9,31,0,0)
  searchBox:SetFontObject("ChatFontNormal")
  searchBox:SetText("")
  -- Keep the clear button above the EditBox's mouse surface. A sibling at
  -- the same frame level can display its X while the EditBox takes the click.
  local clearSearch=CreateFrame("Button",nil,searchBox)
  clearSearch:SetFrameLevel(searchBox:GetFrameLevel()+10)
  clearSearch:EnableMouse(true)
  clearSearch:RegisterForClicks("LeftButtonUp")
  clearSearch:SetPoint("RIGHT",searchBox,"RIGHT",-3,0)
  clearSearch:SetSize(22,22)
  local clearLabel=textLabel(clearSearch,"X",13,{.94,.82,.58})
  clearLabel:SetPoint("CENTER",0,0)
  clearSearch:SetScript("OnEnter",function()clearLabel:SetTextColor(1,.35,.35)end)
  clearSearch:SetScript("OnLeave",function()clearLabel:SetTextColor(.94,.82,.58)end)
  clearSearch:SetScript("OnClick",function()
    searchBox:SetText("")
    searchBox:ClearFocus()
  end)
  clearSearch:Hide()
  searchBox:SetScript("OnTextChanged",function(self)
    clearSearch:SetShown(self:GetText()~="")
    if UIReady and frame:IsShown() then A.Refresh() end
  end)
  searchBox:SetScript("OnEscapePressed",function(self)self:ClearFocus()end)
  searchBox:SetScript("OnEnterPressed",function(self)self:ClearFocus()end)
  local prompt=textLabel(frame,"Search by item name",11,MUTED);prompt:SetPoint("TOPLEFT",482,-140)
  searchBox:SetScript("OnEditFocusGained",function()prompt:Hide()end)
  searchBox:SetScript("OnEditFocusLost",function()if searchBox:GetText()=="" then prompt:Show()end end)
  searchBox:HookScript("OnTextChanged",function()if searchBox:GetText()=="" and not searchBox:HasFocus() then prompt:Show() else prompt:Hide() end end)
  A.CreateRarityFilter(frame)
  local x=459
  for _,cat in ipairs(categories) do
    local widths={All=48,Equipment=92,Consumables=100,Materials=82,Quest=60,Junk=52,Recent=64,Soulbound=94}
    local w=widths[cat] or 74
    local btn=makeButton(frame,cat,x,-171,w,28,function()filter=cat;if frame:IsShown() then A.Refresh() end end)
    if cat=="Soulbound" then
      btn:HookScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_TOP")
        GameTooltip:SetText("Soulbound only",1,.80,.40)
        GameTooltip:AddLine("Highlights items already soulbound to this character. Unbound Bind-on-Equip items and account-bound items are excluded. Combines with search and rarity filters.",.9,.86,.95,true)
        GameTooltip:Show()
      end)
      btn:HookScript("OnLeave",function()GameTooltip:Hide()end)
    end
    if cat=="Junk" then
      btn:HookScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_TOP")
        GameTooltip:SetText("Junk finder",1,.80,.40)
        GameTooltip:AddLine("Gray items and your marked junk only. Locked and Always Keep items are excluded.",.9,.86,.95,true)
        GameTooltip:AddLine("Right-click an item's small lock icon to mark Junk, Keep, or return to Automatic. J = junk; K = keep. Nothing is sold automatically.",.9,.86,.95,true)
        GameTooltip:Show()
      end)
      btn:HookScript("OnLeave",function()GameTooltip:Hide()end)
    end
    filterButtons[cat]=btn;x=x+w+5
  end
  
  -- The item buttons protect their ancestors in combat. A clipped viewport
  -- lets Blizzard's secure wheel and click handlers move the contents together.
  scrollFrame=CreateFrame("Frame",nil,frame,"SecureHandlerMouseWheelTemplate")
  scrollFrame:SetSize(680,489);scrollFrame:SetPoint("TOPLEFT",frame,"TOPLEFT",460,-212)
  scrollFrame:SetClipsChildren(true)
  scrollContent=CreateFrame("Frame",nil,scrollFrame,"SecureHandlerStateTemplate")
  scrollContent:SetPoint("TOPLEFT",scrollFrame,"TOPLEFT",0,0)
  scrollContent:SetSize(680,1000)
  scrollContent:SetAttribute("maScrollBy",[[
    local step=...
    local old=self:GetAttribute("maOffset") or 0
    local limit=self:GetHeight()-self:GetParent():GetHeight()
    local offset=step and old+step or 0
    if offset>limit then offset=limit end
    if offset<0 then offset=0 end
    if offset~=old then
      self:ClearAllPoints()
      self:SetPoint("TOPLEFT","$parent","TOPLEFT",0,offset)
      self:SetAttribute("maOffset",offset)
    end
  ]])
  scrollFrame:SetFrameRef("maContent",scrollContent)
  scrollFrame:SetAttribute("_onmousewheel",[[self:GetFrameRef("maContent"):RunAttribute("maScrollBy",-delta*70)]])
  scrollContent:SetAttribute("_onstate-mastacks",[[
    local height=self:GetAttribute(newstate=="full" and "maExpandedHeight" or "maGroupedHeight")
    if height then
      self:SetHeight(height)
      self:RunAttribute("maScrollBy",0)
    end
  ]])
  RegisterStateDriver(scrollContent,"mastacks","[combat] full; compact")
  emptyFilterText=textLabel(scrollContent,"",15,{.82,.75,.90})
  emptyFilterText:SetPoint("TOPLEFT",scrollContent,"TOPLEFT",18,-22);emptyFilterText:SetWidth(640);emptyFilterText:SetHeight(30)
  emptyFilterText:Hide()
  for _,bag in ipairs(A.bagIDs) do createBagSection(bag) end
  applySavedColors()
  local scrollBack=tint(frame,"BACKGROUND",.06,.05,.10,.27);scrollBack:SetPoint("TOPLEFT",frame,"TOPLEFT",456,-209);scrollBack:SetSize(688,494)
  A.CreateBagScrollControls()
  line(frame,25,-742,1130,.78,.51,.3,.55)
  footerText=textLabel(frame,"",9,{.98,.90,.68});footerText:SetPoint("BOTTOMLEFT",frame,"BOTTOMLEFT",18,18);footerText:SetWidth(275);footerText:SetHeight(18);footerText:SetWordWrap(false)
  footerGoldText=textLabel(frame,"",11,GOLD);footerGoldText:SetJustifyH("RIGHT");footerGoldText:SetPoint("BOTTOMRIGHT",frame,"BOTTOMLEFT",400,18);footerGoldText:SetWidth(90);footerGoldText:SetHeight(18)
  local readOnly=textLabel(frame,"Click the small lock to protect an item; right-click to use or sell at a vendor.",11,MUTED)
  readOnly:SetPoint("BOTTOMRIGHT",frame,"BOTTOMRIGHT",-26,12)
  makeButton(frame,"Sort Once",462,-709,88,29,function()
    local sorted=sortBags(true)
    if sorted and autoSortEnabled then
      autoSortPending=false;autoSortSettling=false
      lastAutoSortSignature=bagLayoutSignature();autoSortSeeded=true
    end
  end)
  A.CreateBuyback(frame,makeButton)
  A.autoSortButton=makeButton(frame,autoSortEnabled and "Auto-sort: On" or "Auto-sort: Off",555,-709,116,29,function()
    setAutoSort(A.autoSortPaused or not autoSortEnabled)
  end)
  toggleBindButtons.B=makeButton(frame,AetherInventoryDB.toggleKeys and AetherInventoryDB.toggleKeys.B and "Unbind B" or "Bind B",747,-709,70,29,function()toggleToggleKey("B")end)
  toggleBindButtons.C=makeButton(frame,AetherInventoryDB.toggleKeys and AetherInventoryDB.toggleKeys.C and "Unbind C" or "Bind C",822,-709,70,29,function()toggleToggleKey("C")end)
  local nativeBags=makeButton(frame,"Open normal bags",907,-709,145,29,nil,"SecureActionButtonTemplate")
  nativeBags:SetScript("PreClick",function() vendorNormalBagsRequested=true end)
  nativeBags:RegisterForClicks("AnyUp","AnyDown")
  nativeBags:SetAttribute("useOnKeyDown",false)
  nativeBags:SetAttribute("type","click")
  nativeBags:SetAttribute("clickbutton",MainMenuBarBackpackButton)
  if not MainMenuBarBackpackButton then nativeBags:Disable() end
  
  frame:SetScale(AetherInventoryDB.scale or 0.91)
  placeFrame()
  frame:Hide()
  UIReady=true
end

-- Prime the secure bag buttons once at login, while protected actions are safe.
-- Bagnon found that unrendered item buttons can taint Blizzard's later item-use path.
local function finishInventoryPriming()
  if not frame or not primingInventory then return end
  -- Combat can begin after scheduling the startup timer.
  -- Keep a visible window rather than invisible clickable item buttons.
  frame:SetAlpha(1)
  if InCombatLockdown() then return end
  primingInventory=false
  if not merchantOpenedInventory then frame:Hide() end
end
local function primeInventoryUI()
  if not UIReady or not frame or InCombatLockdown() or not C_Timer or not C_Timer.After then return end
  primingInventory=true
  frame:SetAlpha(0)
  frame:Show()
  A.Refresh()
  C_Timer.After(0.15,finishInventoryPriming)
end

function A.RestoreBindingsForDisable()
  if InCombatLockdown() or type(SetBinding)~="function" or type(SaveBindings)~="function" then return false end
  local keys={B=DEFAULT_BINDING_ACTIONS.B}
  if GetBindingAction("C")=="CLICK AetherInventoryKeyToggle:LeftButton" then
    local previous=AetherInventoryDB.previousToggleBindings and AetherInventoryDB.previousToggleBindings.C
    keys.C=(type(previous)=="string" and previous~="" and previous~="CLICK AetherInventoryKeyToggle:LeftButton") and previous or DEFAULT_BINDING_ACTIONS.C
  end
  for key,action in pairs(keys) do
    local ok=pcall(SetBinding,key,action)
    if not ok or GetBindingAction(key)~=action then return false end
  end
  local ok,saved=pcall(SaveBindings,GetCurrentBindingSet())
  if not ok or saved==false then return false end
  for _,key in ipairs({"B","C"}) do
    if AetherInventoryDB.toggleKeys then AetherInventoryDB.toggleKeys[key]=nil end
    if AetherInventoryDB.previousToggleBindings then AetherInventoryDB.previousToggleBindings[key]=nil end
  end
  return true
end

function A.ShowWelcomePopup()
  if InCombatLockdown() then print("MA Inventory: type /ai welcome outside combat to view setup.");return end
  if not A.welcomePopup then
    local w=CreateFrame("Frame",nil,UIParent,"BackdropTemplate")
    w:SetSize(460,260);w:SetPoint("CENTER");w:SetFrameStrata("DIALOG");w:EnableMouse(true)
    w:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",tile=false,edgeSize=16,insets={left=4,right=4,top=4,bottom=4}})
    w:SetBackdropColor(.12,.09,.18,.98);w:SetBackdropBorderColor(1,.82,.45,1)
    local title=textLabel(w,"Welcome to MA Inventory",22,GOLD);title:SetPoint("TOP",0,-26)
    local body=textLabel(w,"Thanks for trying MA Inventory!\n\nType /ai to open your bags. Use Bind B or Bind C\ninside the window to choose your shortcuts.\n\nTurn Off restores B to normal bags, then reloads.\nYou can enable it again from the game's AddOns menu.",12,LIGHT)
    body:SetPoint("TOP",0,-65);body:SetWidth(416);body:SetJustifyH("CENTER");body:SetSpacing(5)
    makeButton(w,"Turn On",67,-207,150,30,function()
      AetherInventoryDB.welcomePopupSeen=true;w:Hide()
      if not frame or not frame:IsShown() then A.Toggle() end
    end)
    makeButton(w,"Turn Off",243,-207,150,30,function()
      if InCombatLockdown() then print("MA Inventory: leave combat before turning off the addon.");return end
      local disable=C_AddOns and C_AddOns.DisableAddOn or DisableAddOn
      if type(disable)~="function" then print("MA Inventory: disable AetherInventory in the game's AddOns menu.");return end
      AetherInventoryDB.welcomePopupSeen=true
      if not A.RestoreBindingsForDisable() then
        print("MA Inventory: could not restore bag shortcuts; addon remains enabled. Please check Key Bindings.");return
      end
      disable("AetherInventory");ReloadUI()
    end)
    A.welcomePopup=w
  end
  A.welcomePopup:Show()
end

function A.PrintWelcomeGreeting()
  local name=type(UnitName)=="function" and UnitName("player") or nil
  if type(issecretvalue)=="function" and issecretvalue(name) then name=nil end
  if type(name)~="string" or name=="" then name="adventurer" end
  print("|cffffd58aMA Inventory: ===============================|r")
  print("|cffffd58aMA Inventory: Welcome, |r|cff80ffff"..name.."|r|cffffd58a! Your bags, gear, and character details in one place.|r")
  print("|cffffd58aMA Inventory:|r Type |cff80ffff/ai|r to open, |cff80ffff/ai welcome|r for setup, or |cff80ffff/ai help|r for tips.")
  print("|cffffd58aMA Inventory: ===============================|r")
end

function A.ShowWelcome()
  A.PrintWelcomeGreeting()
  print("MA Inventory: use the Bind B or Bind C buttons at the bottom of the window to choose your shortcuts.")
  print("MA Inventory: Toggle Stacks above the search field. Settings > Bag convenience controls Virtual Stacking and Auto-Merge.")
end
local ev=CreateFrame("Frame")
local targetWatchElapsed=0
local recentRefreshElapsed=0
ev:SetScript("OnUpdate",function(_,elapsed)
  A.TickStackMerge(autoSortPending or autoSortRunning)
  if A.rarityReorderAt and GetTime()>=A.rarityReorderAt and not A.PauseSortAtVendor() and not InCombatLockdown() then
    A.rarityReorderAt=nil
    if UIReady and frame and frame:IsShown() then A.Refresh() end
  end
  targetWatchElapsed=targetWatchElapsed+elapsed
  if targetWatchElapsed>=.08 then
    targetWatchElapsed=0
    A.PulseItems()
  end
  if autoSortPending and not A.StackTransferPending() then
    autoSortDelay=autoSortDelay-elapsed
    if autoSortDelay<=0 then runQueuedAutoSort() end
  end
  recentRefreshElapsed=recentRefreshElapsed+elapsed
  if recentRefreshElapsed>=1 then
    recentRefreshElapsed=0
    if InCombatLockdown() then A.RefreshCombat();return end
    if currentSnapshot and frame and frame:IsShown() and not InCombatLockdown() then
      applyFilters()
      if characterPage=="Gear" then updateEquipped(currentSnapshot)
      elseif characterPage=="Stats" then renderCharacterPage()
      elseif characterPage=="Pet" then updatePetPage(currentSnapshot) end
    end
  end
end)
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("UI_ERROR_MESSAGE")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:RegisterEvent("PLAYER_REGEN_DISABLED")
ev:RegisterEvent("BAG_UPDATE_DELAYED")
ev:RegisterEvent("BAG_UPDATE")
ev:RegisterEvent("MERCHANT_SHOW")
ev:RegisterEvent("MERCHANT_UPDATE")
ev:RegisterEvent("MERCHANT_CLOSED")
for _,eventName in ipairs({"BANKFRAME_OPENED","BANKFRAME_CLOSED","AUCTION_HOUSE_SHOW","AUCTION_HOUSE_CLOSED","MAIL_SHOW","MAIL_CLOSED","TRADE_SHOW","TRADE_CLOSED"}) do
  pcall(ev.RegisterEvent,ev,eventName)
end
ev:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
ev:RegisterEvent("PLAYER_LEVEL_UP")
ev:RegisterEvent("GET_ITEM_INFO_RECEIVED")
for _,eventName in ipairs({"QUEST_LOG_UPDATE","QUEST_TURNED_IN","QUEST_ACCEPTED","QUEST_REMOVED"}) do
  pcall(ev.RegisterEvent,ev,eventName)
end
for _,eventName in ipairs({"UNIT_STATS","UNIT_MAXHEALTH","UNIT_MAXPOWER","PLAYER_MONEY","UPDATE_FACTION","SKILL_LINES_CHANGED","CURRENCY_DISPLAY_UPDATE","KNOWN_TITLES_UPDATE","UPDATE_INVENTORY_DURABILITY","UPDATE_INVENTORY_ALERTS"}) do
  pcall(ev.RegisterEvent,ev,eventName)
end
for _,eventName in ipairs({"UNIT_PET","PET_BAR_UPDATE","PET_UI_UPDATE","UNIT_HAPPINESS","UNIT_LOYALTY"}) do
  pcall(ev.RegisterEvent,ev,eventName)
end
ev:SetScript("OnEvent",function(_,event,...)
  if event=="UI_ERROR_MESSAGE" then
    if A.sortAttempt then
      local id,message=...
      local text=type(message)=="string" and message or (type(id)=="string" and id or nil)
      if text and #A.sortAttempt.errors<5 then table.insert(A.sortAttempt.errors,text) end
    end
    return
  elseif event=="PLAYER_LOGIN" then
    AetherInventoryDB=AetherInventoryDB or {}
    if type(AetherInventoryDB.scale)~="number" then AetherInventoryDB.scale=.91 end
    if AetherInventoryDB.rarityOrder then AetherInventoryDB.autoSortEnabled=true end
    autoSortEnabled=AetherInventoryDB.autoSortEnabled~=false
    A.CreateUI()
    primeInventoryUI()
    scanRecentItems()
    A.QueueStackMerge()
    if autoSortEnabled then lastAutoSortSignature=bagLayoutSignature();autoSortSeeded=true end
    installMerchantBagCloseHook()
    A.InstallInteractionBagHook()
    restoreToggleBindings()
    A.PrintWelcomeGreeting()
    if not AetherInventoryDB.welcomePopupSeen then A.ShowWelcomePopup() end
  elseif event=="BAG_UPDATE_DELAYED" then
    scanRecentItems()
    A.QueueStackMerge()
    queueAutoSort()
    if UIReady and frame and frame:IsShown() then A.Refresh() end
  elseif event=="BAG_UPDATE" then
    queueAutoSort()
    A.QueueStackMerge()
  elseif event=="PLAYER_REGEN_DISABLED" then
    A.RefreshCombat()
  elseif event=="PLAYER_REGEN_ENABLED" then
    finishInventoryPriming()
    A.ApplyPendingLocks()
    A.ResumePendingInteraction()
    queueAutoSort()
    if UIReady and frame and frame:IsShown() then A.Refresh() end
  elseif event=="TRADE_SHOW" then
    A.QueueInteractionInventory("trade")
  elseif event=="TRADE_CLOSED" then
    A.CloseInteractionInventory("trade")
  elseif event=="MAIL_SHOW" then
    A.QueueInteractionInventory("mail")
  elseif event=="MAIL_CLOSED" then
    A.CloseInteractionInventory("mail")
  elseif event=="BANKFRAME_OPENED" or event=="AUCTION_HOUSE_SHOW" then
    A.QueueInteractionInventory(event=="BANKFRAME_OPENED" and "bank" or "auction")
  elseif event=="BANKFRAME_CLOSED" or event=="AUCTION_HOUSE_CLOSED" then
    vendorNormalBagsRequested=false
    A.CloseInteractionInventory(event=="BANKFRAME_CLOSED" and "bank" or "auction")
  elseif event=="MERCHANT_SHOW" then
    A.merchantOpen=true
    if not UIReady then A.CreateUI() end
    if not InCombatLockdown() and frame then
      if not frame:IsShown() then
        merchantOpenedInventory=true
        frame:Show()
      end
      frame:Raise()
      setBagActionMode()
      A.Refresh()
      A.QueueVendorBagSuppression()
    end
  elseif event=="MERCHANT_CLOSED" then
    vendorNormalBagsRequested=false
    A.merchantOpen=false
    if A.buybackButton then A.buybackButton:Hide() end
    queueAutoSort()
    setBagActionMode()
    if not InCombatLockdown() and merchantOpenedInventory and frame and frame:IsShown() then
      frame:Hide()
    end
    merchantOpenedInventory=false
    if UIReady and frame and frame:IsShown() and not InCombatLockdown() then
      setBagActionMode()
      A.Refresh()
    end
  elseif UIReady and frame and frame:IsShown() then
    A.Refresh()
  end
end)
SLASH_AETHERINVENTORY1="/ai"
SLASH_AETHERINVENTORY2="/aetherinventory"
SlashCmdList.AETHERINVENTORY=function(msg)
  msg=(msg or ""):lower()
  if msg=="reset" then
    AetherInventoryDB.x=0;AetherInventoryDB.y=0;placeFrame();print("MA Inventory: window reset")
  elseif msg:match("^scale%s+[%d%.]+$") then
    local value=tonumber(msg:match("[%d%.]+"))
    value=max(.65,min(1.18,value or .91))
    AetherInventoryDB.scale=value
    if frame then frame:SetScale(value);placeFrame() end
    print("MA Inventory: scale "..string.format("%.2f",value))
  elseif msg=="debugclick" then
    rightClickDiagnostics=not rightClickDiagnostics
    print("MA Inventory: right-click diagnostics "..(rightClickDiagnostics and "ON; right-click one item once" or "OFF"))
  elseif msg=="sortdebug" then
    print("MA Inventory: "..(A.lastSortReport or "No sort result recorded this session."))
    local c=C_Container or {}
    local function check(fn,...)
      if type(fn)~="function" then return "unavailable" end
      local ok,value=pcall(fn,...)
      return ok and tostring(value) or "error"
    end
    print("MA Inventory "..tostring(A.version)..": auto-sort="..tostring(autoSortEnabled).." pending="..tostring(autoSortPending).." settling="..tostring(autoSortSettling).." combat="..tostring(InCombatLockdown()).." cursor="..tostring(cursorHasItem()))
    print("MA Inventory: native sorter="..type(c.SortBags).." backpack excluded="..check(c.GetBackpackAutosortDisabled))
    local ignore=Enum and Enum.BagSlotFlags and Enum.BagSlotFlags.DisableAutoSort
    for _,bag in ipairs(A.bagIDs) do
      if A.BagSize(bag)>0 then
        local busy=0
        for slot=1,A.BagSize(bag) do local item=A.BagInfo(bag,slot);if item and item.isLocked then busy=busy+1 end end
        print("MA Inventory: bag "..bag.." moving items="..busy.." excluded="..(ignore and check(c.GetBagSlotFlag,bag,ignore) or "unknown"))
      end
    end
  elseif msg=="welcome" then
    A.ShowWelcomePopup()
  elseif msg=="help" then
    A.ShowWelcome()
    print("MA Inventory: /ai toggle, /ai scale 0.9, /ai reset, /ai debugclick")
  else
    A.Toggle()
  end
end


