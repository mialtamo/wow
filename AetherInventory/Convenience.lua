local _, A = ...
local function read(v)
  if issecretvalue and issecretvalue(v) then return nil end
  return v
end
local function call(fn,...)
  if type(fn)~="function" then return nil end
  local ok,a,b,c,d,e,f,g,h,i=pcall(fn,...)
  if ok then return read(a),read(b),read(c),read(d),read(e),read(f),read(g),read(h),read(i) end
end
local function db() AetherInventoryDB=AetherInventoryDB or {};return AetherInventoryDB end
function A.SortDelay() return tonumber(db().sortDelay) or 2 end
function A.PauseSortAtVendor() return db().pauseSortAtVendor~=false and A.merchantOpen end

-- A protected call can return normally while WoW reports the block by event.
-- Associate only blocks raised during this call with the running bag task.
function A.TryBagTask(name,fn,...)
  local task={name=name}
  A.activeBagTask=task
  local ok,result=pcall(fn,...)
  A.activeBagTask=nil
  return ok and not task.blocked,result,task.blocked
end

-- The display and the merger share an identity check. Neither changes the
-- physical snapshot, item quantities, native click handlers, or saved locks.
local expanded={}
local function stackKey(data)
  local item=data.item
  local id,count=read(item.itemID),read(item.stackCount)
  if type(id)~="number" or type(count)~="number" or count<1 or data.category=="Equipment" then return end
  local link=read(data.link)
  if type(link)~="string" or link=="" then return end
  local size=call(C_Item and C_Item.GetItemMaxStackSizeByID,id)
  if not size then size=select(8,call(C_Item and C_Item.GetItemInfo or GetItemInfo,link)) end
  if type(size)~="number" or size<2 or count>size or A.IsBagItemLocked(item,data.bag,data.slot) then return end
  if issecretvalue and issecretvalue(item.isBound) then return end
  local variant=link:match("|H(item:[^|]+)") or link
  return table.concat({id,variant,tostring(item.isBound),tostring(data.isQuestItem==true),size},"/"),size
end
local function smaller(a,b)
  local x,y=a.item.stackCount,b.item.stackCount
  if x~=y then return x<y end
  if a.bag~=b.bag then return a.bag<b.bag end
  return a.slot<b.slot
end
local function addStack(groups,key,limit,data)
  local g=groups[key]
  if not g then
    g={key=key,limit=limit,total=0,members={}}
    groups[key]=g
  end
  g.members[#g.members+1]=data
  g.total=g.total+data.item.stackCount
  return g
end

-- Return one ordered list of *physical* cells. Folded members are parked at
-- the end so the combat visibility driver can reveal them without rebinding.
function A.StackLayout(snap)
  local groups,order,empty={},{},{}
  local items=snap.items
  if db().rarityOrder then
    local positions=A.RarityPositions({size=#items,items=items},"combined")
    items={}
    for index,d in ipairs(snap.items) do items[positions[index]]=d end
  end
  for _,data in ipairs(items) do
    local key,limit=stackKey(data)
    if key then
      local g=addStack(groups,key,limit,data)
      if #g.members==1 then order[#order+1]=g end
    else order[#order+1]={members={data}} end
  end
  for _,bag in ipairs(A.bagIDs) do
    local info=snap.byBag[bag]
    for slot=1,info.size do
      if not info.items[slot] then empty[#empty+1]={bag=bag,slot=slot} end
    end
  end
  local cells,folded={},{}
  for _,g in ipairs(order) do
    local many=#g.members>1
    if many then
      table.sort(g.members,smaller)
      g.open=expanded[g.key]==true
    end
    for i,d in ipairs(g.members) do
      local list=(i==1 or g.open) and cells or folded
      list[#list+1]={bag=d.bag,slot=d.slot,group=many and g or nil,first=i==1}
    end
  end
  for _,cell in ipairs(empty) do cells[#cells+1]=cell end
  local visible=#cells
  for _,cell in ipairs(folded) do cells[#cells+1]=cell end
  return cells,visible
end

-- Merge only when it can actually free a slot. Fill the largest partial
-- stack from the smallest. For 12+12+12 (limit 20), the first transfer is 8.
local function excluded(bag)
  if bag==0 then return call(C_Container.GetBackpackAutosortDisabled) end
  local flag=Enum and Enum.BagSlotFlags and Enum.BagSlotFlags.DisableAutoSort
  return flag and call(C_Container.GetBagSlotFlag,bag,flag)
end
function A.NextStackMerge()
  local groups,order={},{}
  for _,bag in ipairs(A.bagIDs) do
    if not excluded(bag) then
      for slot=1,A.BagSize(bag) do
        local item=A.BagInfo(bag,slot)
        if item then
          if read(item.isLocked) or (issecretvalue and issecretvalue(item.isLocked)) then return nil,"busy" end
          local link=read(item.hyperlink) or A.BagLink(bag,slot)
          local d={bag=bag,slot=slot,item=item,link=link,category=A.Category(link,item)}
          local key,limit=stackKey(d)
          if key and item.stackCount<limit and not expanded[key] and not A.QuestInfo(bag,slot,item,d.category) then
            local g=addStack(groups,key,limit,d)
            if #g.members==1 then order[#order+1]=g end
          end
        end
      end
    end
  end
  for _,g in ipairs(order) do
    local n=#g.members
    if n>1 and g.total<=(n-1)*g.limit then
      table.sort(g.members,smaller)
      local from,to=g.members[1],g.members[n]
      -- Prefer to recover a general-purpose slot when either stack fits.
      if from.item.stackCount+to.item.stackCount<=g.limit and A.BagFamily(from.bag)~=0 and A.BagFamily(to.bag)==0 then
        from,to=to,from
      end
      return {from=from,to=to,amount=math.min(from.item.stackCount,g.limit-to.item.stackCount)}
    end
  end
end

local due,waiting,stopped
local function shown(w) return w and w.IsShown and w:IsShown() end
local function busy()
  if InCombatLockdown() or A.merchantOpen or shown(MerchantFrame) or shown(MAInventoryCleanupReview)
     or shown(StackSplitFrame) or shown(LootFrame) or (A.openInteractions and next(A.openInteractions)) then return true end
  for _,kind in ipairs({"trade","mail","bank","auction"}) do if A.IsInteractionVisible(kind) then return true end end
  return GetCursorInfo()~=nil or (CursorHasItem and CursorHasItem()) or (SpellIsTargeting and SpellIsTargeting())
    or (IsShiftKeyDown and IsShiftKeyDown()) or (IsMouseButtonDown and (IsMouseButtonDown("LeftButton") or IsMouseButtonDown("RightButton")))
end
local function stopMerging(alreadyReported)
  due,waiting,stopped=nil,nil,true
  if A.UpdateStackLabels then A.UpdateStackLabels() end
  if alreadyReported then return end
  print("MA Inventory: Auto-Merge paused. WoW did not confirm a transfer. Toggle Auto-Merge in Settings to try again.")
end
function A.QueueStackMerge()
  if not stopped and db().autoMerge~=false then due=GetTime()+A.SortDelay() end
end
function A.SetStackOption(key,value)
  db()[key]=value
  if key=="virtualStacks" then expanded={} end
  if key=="autoMerge" then stopped=nil;due=nil;A.QueueStackMerge() end
end
function A.CloseStackView()
  if next(expanded) then expanded={};A.QueueStackMerge() end
end
function A.ToggleStack(g)
  if not g or InCombatLockdown() then return end
  expanded[g.key]=not g.open or nil
  A.QueueStackMerge()
  A.Refresh()
end
function A.StackTransferPending() return waiting~=nil end
local function sameSlot(d)
  local item=A.BagInfo(d.bag,d.slot)
  return item and not item.isLocked and item.itemID==d.item.itemID and item.stackCount==d.item.stackCount
    and (item.hyperlink or A.BagLink(d.bag,d.slot))==d.link and not A.IsBagItemLocked(item,d.bag,d.slot)
end
local function transfer(move)
  local from,to=move.from,move.to
  local container=C_Container
  local split=move.amount<from.item.stackCount
  if busy() or not sameSlot(from) or not sameSlot(to) then return false end
  local ok
  if split then ok=pcall(container.SplitContainerItem,from.bag,from.slot,move.amount)
  else ok=pcall(container.PickupContainerItem,from.bag,from.slot) end
  local kind,id=GetCursorInfo()
  if kind~="item" or id~=from.item.itemID then return false end
  local checked,unchanged=pcall(sameSlot,to)
  if ok and checked and unchanged and not A.activeBagTask.blocked then ok=pcall(container.PickupContainerItem,to.bag,to.slot) else ok=false end
  if GetCursorInfo() then
    -- Undo only this synchronous pickup. Never clear a user's existing cursor.
    local held,heldID=GetCursorInfo()
    if held=="item" and heldID==from.item.itemID then ClearCursor() end
    return false
  end
  return ok
end
function A.TickStackMerge(sorting)
  if not waiting and not due then return end
  local now=GetTime()
  if waiting then
    if now<waiting.check then return end
    waiting.check=now+.15
    local a,b=waiting.from,waiting.to
    local left,right=A.BagInfo(a.bag,a.slot),A.BagInfo(b.bag,b.slot)
    local amount=a.item.stackCount-waiting.amount
    if ((amount==0 and not left) or (left and left.itemID==a.item.itemID and left.stackCount==amount and not left.isLocked))
      and right and not right.isLocked and right.itemID==b.item.itemID and right.stackCount==b.item.stackCount+waiting.amount then
      waiting=nil
      if db().autoMerge~=false then due=now+.35 end
    elseif now>=waiting.timeout then stopMerging() end
    return
  end
  if db().autoMerge==false then due=nil;return end
  if sorting or now<due then return end
  if not (GetCursorInfo and ClearCursor and C_Container and C_Container.PickupContainerItem) then stopMerging();return end
  if busy() then due=now+A.SortDelay();return end
  local planned,move,reason=pcall(A.NextStackMerge)
  if not planned then stopMerging();return end
  if not move then due=reason=="busy" and now+A.SortDelay() or nil;return end
  due=nil
  local ok,accepted,blocked=A.TryBagTask("Auto-Merge",transfer,move)
  if not ok or not accepted then stopMerging(blocked);return end
  move.check=now+.15;move.timeout=now+3;waiting=move
end
local statNames={
 {"ITEM_MOD_AGILITY_SHORT","Agility"},{"ITEM_MOD_STRENGTH_SHORT","Strength"},{"ITEM_MOD_STAMINA_SHORT","Stamina"},
 {"ITEM_MOD_INTELLECT_SHORT","Intellect"},{"ITEM_MOD_SPIRIT_SHORT","Spirit"},{"RESISTANCE0_NAME","Armor"},
 {"ITEM_MOD_ATTACK_POWER_SHORT","Attack Power"},{"ITEM_MOD_RANGED_ATTACK_POWER_SHORT","Ranged Attack Power"},
 {"ITEM_MOD_CRIT_RATING_SHORT","Critical Strike"},{"ITEM_MOD_HIT_RATING_SHORT","Hit"},
 {"ITEM_MOD_SPELL_POWER_SHORT","Spell Power"},{"ITEM_MOD_DAMAGE_PER_SECOND_SHORT","DPS"},
}
function A.UpgradeDetails(data)
  if not data or not data.upgrade then return nil end
  local old=call(GetInventoryItemLink,"player",data.upgrade.slot)
  local get=C_Item and C_Item.GetItemStats or GetItemStats
  local newer,older=call(get,data.link),call(get,old)
  if type(newer)~="table" or type(older)~="table" then return "Comparison data is still loading." end
  local result={}
  for _,entry in ipairs(statNames) do
    local a,b=read(newer[entry[1]]),read(older[entry[1]])
    if (a==nil or type(a)=="number") and (b==nil or type(b)=="number") then
      local delta=(a or 0)-(b or 0)
      if delta~=0 then result[#result+1]=(delta>0 and "|cff64e59c+" or "|cffff8888")..string.format("%g",delta).." "..entry[2].."|r" end
    end
  end
  return #result>0 and ("Compared with "..(old or "equipped item")..":\n"..table.concat(result,", ")) or "No differences in the supported stats; check the full item tooltip."
end
local function searchMatches(data,query)
  if query=="" then return true end
  local info=C_Item and C_Item.GetItemInfo or GetItemInfo
  local name,_,_,_,required,itemType,subType=call(info,data.link or (data.item and data.item.itemID))
  local pieces={data.name or "",name or "",data.category or "",itemType or "",subType or ""}
  local stats=call(C_Item and C_Item.GetItemStats or GetItemStats,data.link)
  if type(stats)=="table" then
    for _,entry in ipairs(statNames) do local value=read(stats[entry[1]]);if type(value)=="number" and value>0 then pieces[#pieces+1]=entry[2] end end
  end
  -- Item tooltip lines include effects such as healing and profession requirements.
  local tooltip=C_TooltipInfo and call(C_TooltipInfo.GetBagItem,data.bag,data.slot)
  if type(tooltip)=="table" and type(tooltip.lines)=="table" then
    for _,line in ipairs(tooltip.lines) do
      for _,key in ipairs({"leftText","rightText"}) do local text=read(line[key]);if type(text)=="string" then pieces[#pieces+1]=text end end
    end
  end
  local level=query:match("level%s+(%d+)")
  if level then
    if type(required)~="number" or required~=tonumber(level) then return false end
    query=query:gsub("level%s+%d+","")
  end
  local haystack=table.concat(pieces," "):lower()
  for word in query:gmatch("%S+") do if not haystack:find(word,1,true) then return false end end
  return true
end
function A.SearchMatches(data,query)
  if data.maSearchQuery==query then return data.maSearchResult end
  local result=searchMatches(data,query)
  data.maSearchQuery=query;data.maSearchResult=result
  return result
end
function A.QuestLinkDetails(data)
  local id=data.item and data.item.itemID
  local known=id and db().questItemLinks and db().questItemLinks[id]
  if type(known)~="table" or not next(known) then return "Quest association is not reported by the game." end
  local lines={};local q=C_QuestLog or {}
  for questID in pairs(known) do
    local title=call(q.GetTitleForQuestID,questID) or ("Quest "..questID)
    local status=call(q.IsOnQuest,questID)==true and "Active" or (call(q.IsQuestFlaggedCompleted,questID)==true and "Completed" or "Not active / unknown")
    lines[#lines+1]=title.." — "..status
  end
  table.sort(lines);return table.concat(lines,"\n")
end
function A.UpdateSpaceNotice(snapshot)
  if not snapshot then return end
  local low=snapshot.freeGeneral<=3
  if low and not A.spaceWarningShown then
    print("MA Inventory: only "..snapshot.freeGeneral.." general bag slots free ("..snapshot.freeSpecialty.." specialty slots separate).")
  end
  A.spaceWarningShown=low
end
local function equipmentReady()
  local e=C_EquipmentSet
  return e and type(e.CreateEquipmentSet)=="function" and type(e.UseEquipmentSet)=="function" and call(e.CanUseEquipmentSets)~=false
end
function A.EquipmentSetAction(name,save)
  if InCombatLockdown() then print("MA Inventory: change equipment sets outside combat.");return end
  if not equipmentReady() then print("MA Inventory: equipment sets are unavailable on this character/client.");return end
  local e=C_EquipmentSet;local setName="MA "..name
  local id=call(e.GetEquipmentSetID,setName)
  if save then
    local ok
    if id then ok=pcall(e.SaveEquipmentSet,id) else ok=pcall(e.CreateEquipmentSet,setName) end
    if ok and call(e.GetEquipmentSetID,setName) then print("MA Inventory: saved "..setName.." from your current equipment.")
    else print("MA Inventory: the game could not save the equipment set.") end
  elseif not id then print("MA Inventory: equip your "..name:lower().." outfit and save it first.")
  else
    local _,_,_,_,_,_,_,missing=call(e.GetEquipmentSetInfo,id)
    if type(missing)=="number" and missing>0 then print("MA Inventory: set has missing items; put them in your bags first.");return end
    if call(e.UseEquipmentSet,id)~=true then print("MA Inventory: the game could not equip the set; check bag space and item availability.") end
  end
end
function A.CreateExtraSettings(parent,button,label)
  local title=label(parent,"Bag convenience",13,{1,.84,.55});title:SetPoint("TOPLEFT",8,-510)
  local delay=button(parent,"",8,-537,340,28,function(self)
    local values={1,2,3,5};local current=A.SortDelay();local nextValue=1
    for i,v in ipairs(values) do if v==current then nextValue=values[i%#values+1] end end
    db().sortDelay=nextValue;self.label:SetText("Auto-sort delay: "..nextValue.." seconds")
  end);delay.label:SetText("Auto-sort delay: "..A.SortDelay().." seconds")
  local pause=button(parent,"",8,-573,340,28,function(self)
    db().pauseSortAtVendor=not (db().pauseSortAtVendor~=false)
    self.label:SetText("Pause auto-sort at vendors: "..(db().pauseSortAtVendor~=false and "On" or "Off"))
  end);pause.label:SetText("Pause auto-sort at vendors: "..(db().pauseSortAtVendor~=false and "On" or "Off"))
  local compact=button(parent,"",8,-609,340,28,function(self)
    if InCombatLockdown() then print("MA Inventory: change bag layout after combat.");return end
    db().compactEmptyBags=not (db().compactEmptyBags~=false)
    self.label:SetText("Compact empty bags (physical view): "..(db().compactEmptyBags~=false and "On" or "Off"));A.Refresh()
  end);compact.label:SetText("Compact empty bags (physical view): "..(db().compactEmptyBags~=false and "On" or "Off"))
  local function stackButton(key,title,y)
    local b=button(parent,"",8,y,340,28,function()
      if InCombatLockdown() then print("MA Inventory: change stacking after combat.");return end
      A.SetStackOption(key,(key=="autoMerge" and stopped) or db()[key]==false)
      A.UpdateStackLabels()
      A.Refresh()
    end)
    return function()
      b.label:SetText(key=="autoMerge" and stopped and "Auto-Merge paused - Click to retry" or title..(db()[key]~=false and "On" or "Off"))
    end
  end
  local virtual=stackButton("virtualStacks","Virtual Stacking: ",-645)
  local merge=stackButton("autoMerge","Auto-Merge partial stacks: ",-681)
  function A.UpdateStackLabels()
    virtual();merge()
    if A.stackButton then A.stackButton.label:SetText(db().virtualStacks~=false and "Stacks: On" or "Stacks: Off") end
  end
  A.UpdateStackLabels()
  local hint=label(parent,"Virtual Stacking groups items across bags. Click + to see each stack. Counts show real bag space. Auto-Merge combines partial stacks after the sort delay to free slots.",10,{.85,.8,.95})
  hint:SetPoint("TOPLEFT",8,-718);hint:SetWidth(340);hint:SetWordWrap(true)

end
function A.CreateBuyback(parent,button)
  local b=button(parent,"Buy Back",1057,-709,83,29,function(self)
    if not A.merchantOpen then return end
    local index=call(GetNumBuybackItems)
    local link=index and call(GetBuybackItemLink,index)
    if not link or link~=self.expectedLink then print("MA Inventory: buyback changed; hover again to review the latest item.");return end
    local _,_,price,quantity=call(GetBuybackItemInfo,index)
    if price~=self.expectedPrice or quantity~=self.expectedQuantity then print("MA Inventory: buyback changed; hover again to review it.");return end
    if type(price)~="number" or (call(GetMoney) or 0)<price then print("MA Inventory: not enough money to buy this item back.");return end
    if type(BuybackItem)=="function" then BuybackItem(index) end
  end)
  b:HookScript("OnEnter",function(self)
    local index=call(GetNumBuybackItems)
    local name,_,price,quantity=call(GetBuybackItemInfo,index or 0)
    self.expectedLink=index and call(GetBuybackItemLink,index)
    self.expectedPrice=price;self.expectedQuantity=quantity
    GameTooltip:SetOwner(self,"ANCHOR_TOP");GameTooltip:SetText("Buy back latest sale")
    if name then
      GameTooltip:AddLine(name.." x"..tostring(quantity or 1),1,.84,.55)
      GameTooltip:AddLine(type(price)=="number" and ("Cost: "..math.floor(price/10000).."g "..math.floor(price%10000/100).."s "..(price%100).."c") or "Price unavailable",1,1,1)
    else GameTooltip:AddLine("No item available for buyback.",.8,.8,.8) end
    GameTooltip:Show()
  end)
  b:HookScript("OnLeave",function()GameTooltip:Hide()end)
  A.buybackButton=b;b:Hide()
end


function A.BuybackSummary()
  local index=call(GetNumBuybackItems)
  local name=type(index)=="number" and index>0 and call(GetBuybackItemInfo,index)
  return name and ("Latest sale: "..name.." — Buy Back below") or "No item available for buyback."
end

function A.UpdateVitalLabels()
  local function display(label,title,attribute,currentFn,maxFn,...)
    if not label then return end
    local okCurrent,current=pcall(currentFn,...)
    local okMax,maximum=pcall(maxFn,...)
    -- FontString accepts restricted values directly; no Lua comparison or concatenation.
    if okCurrent and okMax then
      local _,positive,negative=A.AttributeBonus(attribute)
      local color=negative and "|cffff8888" or positive and "|cff64e59c" or "|cffffffff"
      local ok=pcall(label.SetFormattedText,label,"|cffffd36b"..title..":|r "..color.."%s/%s|r",current,maximum)
      if ok then return end
    end
    label:SetText(title..": unavailable")
  end
  display(A.vitalHealth,"Health",3,UnitHealth,UnitHealthMax,"player")
  display(A.vitalMana,"Mana",4,UnitPower,UnitPowerMax,"player",0)
end
function A.HideItemInsights()
  if A.itemInsights then A.itemInsights:Hide() end
end
function A.ShowItemInsights(owner,data)
  A.HideItemInsights()
  if not data or not (data.upgrade or data.isQuestItem) then return end
  if not A.itemInsights then
    A.itemInsights=CreateFrame("GameTooltip","MAInventoryInsights",UIParent,"GameTooltipTemplate")
  end
  local tip=A.itemInsights
  tip:SetOwner(owner,"ANCHOR_NONE");tip:ClearAllPoints()
  tip:SetPoint("TOPLEFT",GameTooltip,"BOTTOMLEFT",0,-4)
  tip:SetText("MA Inventory • Item details",1,.84,.55)
  if data.upgrade then
    tip:AddLine("Possible upgrade: "..(data.name or "Item"),.4,1,.65)
    tip:AddLine(A.UpgradeDetails(data) or "Comparison data unavailable.",1,1,1,true)
    tip:AddLine("Stat estimate, not a guarantee; check weapon damage and requirements.",.8,.8,.8,true)
  end
  if data.isQuestItem then
    tip:AddLine("Known quest links",1,.84,.55)
    tip:AddLine(A.QuestLinkDetails(data),1,1,1,true)
    if data.questReviewReason then tip:AddLine("Review: "..data.questReviewReason,1,.6,.2,true) end
  end
  tip:Show()
end

function A.CreateQuickOutfits(parent,button,elements)
  for _,entry in ipairs({{"Combat",18},{"Fishing",362}}) do
    local name,x=entry[1],entry[2]
    local equip=button(parent,name,x,-512,58,24,function() A.EquipmentSetAction(name,false) end)
    local save=button(parent,"Save",x,-539,58,17,function() A.EquipmentSetAction(name,true) end)
    equip.label:SetFont("Fonts\\FRIZQT__.TTF",9,"OUTLINE")
    save.label:SetFont("Fonts\\FRIZQT__.TTF",8,"OUTLINE")
    for _,control in ipairs({equip,save}) do
      elements[#elements+1]=control
      control:HookScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetText((self==equip and "Equip " or "Save ")..name,1,.84,.55)
        GameTooltip:AddLine(self==equip and "Restore your saved outfit outside combat." or "Save the gear you are wearing now. Replaces the previous outfit with this name.",1,1,1,true)
        GameTooltip:Show()
      end)
      control:HookScript("OnLeave",function()GameTooltip:Hide()end)
    end
  end
end
