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
local function public(value)
 if issecretvalue and issecretvalue(value) then return nil end
 return value
end

local function knownSpell(kind)
 for _,id in ipairs(kind.spells) do
  if (IsPlayerSpell and public(IsPlayerSpell(id))) or (IsSpellKnown and public(IsSpellKnown(id))) then
   local info=C_Spell and C_Spell.GetSpellInfo and public(C_Spell.GetSpellInfo(id))
   local name=info and public(info.name) or (GetSpellInfo and public(GetSpellInfo(id)))
   if type(name)=="string" and name~="" then return name end
  end
 end
end

-- A paladin's Cleanse covers three schools with the same click.
local function learnedCures()
 local list,bySpell={},{}
 for _,kind in ipairs(kinds) do
  local spell=knownSpell(kind)
  if spell then
   local cure=bySpell[spell]
   if not cure then
    cure={spell=spell,key="",types={}}
    bySpell[spell]=cure
    list[#list+1]=cure
   end
   cure.key=cure.key..kind.key
   cure.types[#cure.types+1]=kind
  end
 end
 return list
end

local function background(parent,alpha)
 local bg=parent:CreateTexture(nil,"BACKGROUND")
 bg:SetAllPoints();bg:SetColorTexture(.035,.025,.05,alpha)
end

local function paintAlert(parent,kind)
 background(parent,1)
 local edge=parent:CreateTexture(nil,"BORDER");edge:SetPoint("TOPLEFT");edge:SetPoint("BOTTOMLEFT");edge:SetWidth(4);edge:SetColorTexture(kind.r,kind.g,kind.b,1)
 local icon=parent:CreateTexture(nil,"ARTWORK");icon:SetSize(23,23);icon:SetPoint("LEFT",6,0);icon:SetTexture(kind.icon)
 local label=parent:CreateFontString(nil,"OVERLAY");label:SetFont("Fonts\\FRIZQT__.TTF",12,"OUTLINE");label:SetPoint("LEFT",icon,"RIGHT",5,0);label:SetText("Cleanse Now");label:SetTextColor(kind.r,kind.g,kind.b,1)
end

local function hideTip(self)
 if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
end

local function prepareAura(aura)
 aura:SetSize(WIDTH,HEIGHT)
 aura:SetCancelAuraButtons(nil)
 aura:EnableMouse(false)
 aura:SetMouseClickEnabled(false)
 aura:SetMouseMotionEnabled(false)
end

local function createRow(f,cure)
 if f.isPreview then
  local sample=CreateFrame("Frame",nil,f)
  sample:SetSize(WIDTH,HEIGHT);sample:EnableMouse(false)
  paintAlert(sample,cure.types[1])
  return {anchor=sample}
 end

 -- One native flow element per spell. Blizzard fits the container to the
 -- matching aura, or to 1x1 when empty, even when the auras are secret.
 local display=CreateFrame("AuraContainer",nil,f,"CustomAuraContainerTemplate")
 display:SetSize(1,1);display:EnableMouse(false)
 display:SetEditModePreviewEnabled(false)
 display:SetFlowLayoutAnchorPoint("TOPLEFT")
 display:SetFlowLayoutMaximumLineSize(WIDTH)
 local allowed={}
 for _,kind in ipairs(cure.types) do allowed[kind.key]=true end
 display:AddAuraGroup("Cure","HARMFUL",{
  maxFrameCount=1,candidateFilters={includeDispelTypes=allowed},
  layout={elementWidth=WIDTH,elementHeight=HEIGHT,elementSpacing=0,lineSpacing=0},
  initializeFrame=function(aura)
   prepareAura(aura)
   if #cure.types==1 then paintAlert(aura,cure.types[1]) else background(aura,1) end
  end,
 })
 -- For a shared spell, the per-school artwork uses the same space without
 -- adding extra flow elements when several debuffs are present at once.
 if #cure.types>1 then
  for index,kind in ipairs(cure.types) do
   display:AddAuraSlot(kind.key,"HARMFUL",{
    candidateFilters={includeDispelTypes={[kind.key]=true}},
    initializeFrame=function(slot)
     slot:Hide();prepareAura(slot)
     slot:SetPoint("TOPLEFT",display,"TOPLEFT")
     slot:SetFrameLevel(display:GetFrameLevel()+index+1)
     paintAlert(slot,kind)
    end,
   })
  end
 end
 display:SetUnit(f.unit)

 -- Keep the action on the party frame, outside the restricted aura buttons.
 -- Only the anchors follow the native layout. No Lua visibility or size reads.
 local b=CreateFrame("Button",nil,f,"SecureActionButtonTemplate,DisableUntrustedLayoutScriptsTemplate")
 b:Hide()
 b:SetPoint("TOPLEFT",display,"TOPLEFT")
 b:SetPoint("BOTTOMRIGHT",display,"BOTTOMRIGHT",-1,1)
 b:SetHitRectInsets(1,1,1,1)
 b:SetFrameLevel(display:GetFrameLevel()+6)
 b:EnableMouse(true)
 b:RegisterForClicks("AnyUp");b:SetAttribute("useOnKeyDown",false)
 b:SetAttribute("unit",f.unit);b:SetAttribute("type1","spell")
 b:SetAttribute("checkselfcast",false);b:SetAttribute("checkfocuscast",false)
 local hover=b:CreateTexture(nil,"HIGHLIGHT")
 hover:SetAllPoints();hover:SetColorTexture(1,.82,.4,.16)
 b:SetScript("OnEnter",function(self)
  GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetText(self.spell)
  GameTooltip:AddLine("Left-click to cast on this party member without changing targets.",1,1,1,true)
  GameTooltip:Show()
 end)
 b:SetScript("OnLeave",hideTip);b:SetScript("OnHide",hideTip)
 return {anchor=display,button=b}
end

local function layout(f,rows,cures)
 for _,row in pairs(rows) do row.active=false end
 for index,cure in ipairs(cures) do
  local row=rows[cure.key]
  if not row then row=createRow(f,cure);rows[cure.key]=row end
  row.active=true
  if row.position~=index then
   row.position=index
   row.anchor:ClearAllPoints()
   row.anchor:SetPoint("TOPLEFT",f,"TOPRIGHT",SIDE,-GAP-(index-1)*(HEIGHT+GAP))
  end
  row.anchor:Show()
  local b=row.button
  if b then
   if b.spell~=cure.spell then
    b.spell=cure.spell;b:SetAttribute("spell1",cure.spell)
   end
   b:Show()
  end
 end
 for _,row in pairs(rows) do
  if not row.active and row.position then
   if row.button then row.button:Hide() end
   row.anchor:Hide();row.position=nil
  end
 end
 if f.partyPet and f.cleanseRowCount~=#cures then
  f.cleanseRowCount=#cures
  local pet=f.partyPet
  pet:ClearAllPoints();pet:SetPoint("TOPLEFT",f,"TOPRIGHT",SIDE,-math.max(24,GAP+#cures*(HEIGHT+GAP)))
 end
end

function MAUF.CreateCleanseAlerts(f)
 if not f.unit:match("^party%d$") then return end
 members[f]={}
 if not InCombatLockdown() then layout(f,members[f],learnedCures()) end
end

local events=CreateFrame("Frame")
for _,event in ipairs({"SPELLS_CHANGED","PLAYER_REGEN_ENABLED","GROUP_ROSTER_UPDATE","PLAYER_ENTERING_WORLD"})do events:RegisterEvent(event)end
events:SetScript("OnEvent",function(_,event)
 local cures=not InCombatLockdown() and learnedCures()
 for f,rows in pairs(members) do
  if cures then layout(f,rows,cures) end
  if not f.isPreview and event~="SPELLS_CHANGED" then
   for _,row in pairs(rows) do
    if row.active then row.anchor:UpdateAllAuras() end
   end
  end
 end
end)

