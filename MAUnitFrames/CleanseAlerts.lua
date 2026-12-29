local _,MAUF=...
local members={}
local WIDTH,HEIGHT,GAP=136,32,4
local SIDE=6
local kinds={
 {key="Curse",r=.78,g=.28,b=1,icon="Interface\\Icons\\Spell_Nature_RemoveCurse",spells={2782,475,51886}},
 {key="Poison",r=.25,g=1,b=.25,icon="Interface\\Icons\\Spell_Nature_NullifyPoison",spells={2893,8946,4987,1152,526}},
 {key="Disease",r=1,g=.7,b=.2,icon="Interface\\Icons\\Spell_Nature_NullifyDisease",spells={552,528,2870,2871,4987,1152}},
 {key="Magic",r=.3,g=.7,b=1,icon="Interface\\Icons\\Spell_Holy_DispelMagic",spells={527,988,4987}},
}
local function knownSpell(kind)
 for _,id in ipairs(kind.spells) do
  local known=(IsPlayerSpell and IsPlayerSpell(id)) or (IsSpellKnown and IsSpellKnown(id))
  if not (issecretvalue and issecretvalue(known)) and known then
   local info=C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(id)
   local name=info and info.name or (GetSpellInfo and GetSpellInfo(id))
   if type(name)=="string" and not (issecretvalue and issecretvalue(name)) then return name end
  end
 end
end
local function paint(parent,kind)
 local bg=parent:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints();bg:SetColorTexture(.035,.025,.05,.98)
 local edge=parent:CreateTexture(nil,"BORDER");edge:SetPoint("TOPLEFT");edge:SetPoint("BOTTOMLEFT");edge:SetWidth(4);edge:SetColorTexture(kind.r,kind.g,kind.b,1)
 local icon=parent:CreateTexture(nil,"ARTWORK");icon:SetSize(23,23);icon:SetPoint("LEFT",6,0);icon:SetTexture(kind.icon)
 local label=parent:CreateFontString(nil,"OVERLAY");label:SetFont("Fonts\\FRIZQT__.TTF",12,"OUTLINE");label:SetPoint("LEFT",icon,"RIGHT",5,0);label:SetText("Cleanse Now");label:SetTextColor(kind.r,kind.g,kind.b,1)
end

local function createRow(f,kind,spell)
 if f.isPreview then
  local sample=CreateFrame("Frame",nil,f)
  sample:SetSize(WIDTH,HEIGHT);sample:EnableMouse(false)
  paint(sample,kind)
  return sample
 end

 -- The container stays available for aura updates, but never receives input.
 -- Blizzard shows/hides the single slot, including its secure child, in combat.
 local row=CreateFrame("AuraContainer",nil,f,"CustomAuraContainerTemplate")
 row:SetSize(WIDTH,HEIGHT);row:EnableMouse(false);row:SetEditModePreviewEnabled(false)
 row.cleanseSpell=spell
 row:AddAuraSlot(kind.key,"HARMFUL",{
  candidateFilters={includeDispelTypes={[kind.key]=true}},
  initializeFrame=function(slot)
   slot:Hide();slot:SetSize(WIDTH,HEIGHT);slot:SetPoint("TOPLEFT",row,"TOPLEFT")
   -- Let the native slot handle the debuff tooltip. Its children cannot
   -- reliably run addon hover scripts while auras are restricted.
   slot:SetCancelAuraButtons(nil);slot:SetMouseClickEnabled(false)
   slot:SetMouseMotionEnabled(true);slot:SetTooltipAnchorPoint("ANCHOR_RIGHT")
   local b=CreateFrame("Button",nil,slot,"SecureActionButtonTemplate")
   b:SetAllPoints(slot);b:SetMouseMotionEnabled(false);b:RegisterForClicks("LeftButtonUp")
   b:SetAttribute("unit",f.unit);b:SetAttribute("useOnKeyDown",false)
   b:SetAttribute("checkselfcast",false);b:SetAttribute("checkfocuscast",false)
   b:SetAttribute("type1","spell");b:SetAttribute("spell1",spell)
   paint(b,kind)
   row.action=b
  end,
 })
 row:SetUnit(f.unit)
 return row
end

local function layout(f,rows)
 if InCombatLockdown() then return end
 local count=0
 for _,kind in ipairs(kinds) do
  local spell=knownSpell(kind)
  local row=rows[kind.key]
  if spell then
   if not row then row=createRow(f,kind,spell);rows[kind.key]=row end
   if row.cleanseSpell~=spell then
    row.cleanseSpell=spell
    if row.action then row.action:SetAttribute("spell1",spell) end
   end
   count=count+1
   if row.position~=count then
    row.position=count
    row:ClearAllPoints();row:SetPoint("TOPLEFT",f,"TOPRIGHT",SIDE,-GAP-(count-1)*(HEIGHT+GAP))
   end
   row:Show()
  elseif row then
   row:Hide()
  end
 end
 -- The pet and alerts share a narrow column. Even four cures plus a pet fit
 -- inside the 190-unit party spacing. Never move a pet when a debuff changes.
 if f.partyPet and rows.count~=count then
  rows.count=count
  local pet=f.partyPet
  pet:ClearAllPoints();pet:SetPoint("TOPLEFT",f,"TOPRIGHT",SIDE,-math.max(24,GAP+count*(HEIGHT+GAP)))
 end
end

function MAUF.CreateCleanseAlerts(f)
 if not f.unit:match("^party%d$") then return end
 local rows={}
 members[f]=rows
 layout(f,rows)
end

local events=CreateFrame("Frame")
for _,event in ipairs({"SPELLS_CHANGED","PLAYER_REGEN_ENABLED","GROUP_ROSTER_UPDATE","PLAYER_ENTERING_WORLD"})do events:RegisterEvent(event)end
events:SetScript("OnEvent",function(_,event)
 for f,rows in pairs(members) do
  layout(f,rows)
  if not f.isPreview and event~="SPELLS_CHANGED" then
   for _,kind in ipairs(kinds) do
    local row=rows[kind.key]
    if row then row:UpdateAllAuras() end
   end
  end
 end
end)

