local _,MAUF=...
local buttons={}
local kinds={
 {key="Curse",label="CURSED",r=.78,g=.28,b=1,icon="Interface\\Icons\\Spell_Nature_RemoveCurse",spells={2782,475,51886}},
 {key="Poison",label="POISONED",r=.25,g=1,b=.25,icon="Interface\\Icons\\Spell_Nature_NullifyPoison",spells={2893,8946,4987,1152,526}},
 {key="Disease",label="DISEASED",r=1,g=.7,b=.2,icon="Interface\\Icons\\Spell_Nature_NullifyDisease",spells={552,528,2870,2871,4987,1152}},
 {key="Magic",label="MAGIC",r=.3,g=.7,b=1,icon="Interface\\Icons\\Spell_Holy_DispelMagic",spells={527,988,4987}},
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
local function bind(button)
 if InCombatLockdown() then return end
 local spell=knownSpell(button.kind);button.cleanseSpell=spell
 button:SetAttribute("unit",button.unit)
 button:SetAttribute("type1",spell and "spell" or nil)
 button:SetAttribute("spell1",spell)
 button:SetShown(spell~=nil)
end
local function paint(parent,kind,alert)
 local bg=parent:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints();bg:SetColorTexture(.035,.025,.05,.98)
 local edge=parent:CreateTexture(nil,"BORDER");edge:SetPoint("TOPLEFT");edge:SetPoint("BOTTOMLEFT");edge:SetWidth(4);edge:SetColorTexture(kind.r,kind.g,kind.b,alert and 1 or .35)
 local icon=parent:CreateTexture(nil,"ARTWORK");icon:SetSize(23,23);icon:SetPoint("LEFT",6,0);icon:SetTexture(kind.icon);icon:SetAlpha(alert and 1 or .4)
 local label=parent:CreateFontString(nil,"OVERLAY");label:SetFont("Fonts\\FRIZQT__.TTF",12,"OUTLINE");label:SetPoint("LEFT",icon,"RIGHT",5,0);label:SetText("Cleanse Now");label:SetTextColor(kind.r,kind.g,kind.b,alert and 1 or .55)
end
function MAUF.CreateCleanseAlerts(f)
 if not f.unit:match("^party%d$") then return end
 for index,kind in ipairs(kinds) do
  -- The secure click area stays fixed in combat; the native aura container
  -- controls the warning visuals without addon reads of restricted debuffs.
  local b=CreateFrame("Button",nil,f,f.isPreview and nil or "SecureActionButtonTemplate")
  b:SetSize(136,32);b:SetPoint("TOPLEFT",f,"TOPRIGHT",164,-8-(index-1)*38)
  b.kind=kind;b.unit=f.unit
  if f.isPreview then paint(b,kind,true) end
  b:SetScript("OnEnter",function(self)
   if self.auraRow then
    -- Owned frame counts can include pooled/inactive frames. Only a visible
    -- native warning may describe this member as affected.
    local ok,aura=pcall(self.auraRow.GetAuraGroupFrame,self.auraRow,kind.key,1)
    if not ok or not aura then return end
    local visible,shown=pcall(aura.IsVisible,aura)
    if not visible or (issecretvalue and issecretvalue(shown)) or shown~=true then return end
   end
   GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetText(kind.label,kind.r,kind.g,kind.b)
   GameTooltip:AddLine(self.cleanseSpell and ("Click: "..self.cleanseSpell.." on this party member.") or "You do not know a matching cleanse ability.",1,1,1,true)
   GameTooltip:AddLine("Cleanse this ailment. Normal range, mana and cooldown rules apply.",.8,.8,.8,true);GameTooltip:Show()
  end)
  b:SetScript("OnLeave",function()GameTooltip:Hide()end)
  if f.isPreview then bind(b);buttons[#buttons+1]=b end
  if not f.isPreview then
   b:RegisterForClicks("AnyUp");b:SetAttribute("useOnKeyDown",false);bind(b);buttons[#buttons+1]=b
   local row=CreateFrame("AuraContainer",nil,b,"CustomAuraContainerTemplate")
   row:SetAllPoints();row:SetSize(136,32);row:SetFrameLevel(b:GetFrameLevel()+2)
   row:SetFlowLayoutAnchorPoint("TOPLEFT");row:SetFlowLayoutMaximumLineSize(136);row:SetEditModePreviewEnabled(false)
   row:EnableMouse(false)
   row:AddAuraGroup(kind.key,"HARMFUL",{maxFrameCount=1,candidateFilters={includeDispelTypes={[kind.key]=true}},initializeFrame=function(a)
    a:SetSize(136,32);a:SetCancelAuraButtons(nil);a:EnableMouse(false)
    if a.SetMouseClickEnabled then a:SetMouseClickEnabled(false)end
    if a.SetMouseMotionEnabled then a:SetMouseMotionEnabled(false)end
    paint(a,kind,true)
   end,layout={elementWidth=136,elementHeight=32,elementSpacing=0,lineSpacing=0}})
   row:SetUnit(f.unit);row:UpdateAllAuras();b.auraRow=row
   f:HookScript("OnShow",function()row:UpdateAllAuras()end)
  end
 end
end
local events=CreateFrame("Frame")
for _,event in ipairs({"SPELLS_CHANGED","PLAYER_REGEN_ENABLED","GROUP_ROSTER_UPDATE","PLAYER_ENTERING_WORLD"})do events:RegisterEvent(event)end
events:SetScript("OnEvent",function()
 for _,button in ipairs(buttons)do bind(button);if button.auraRow then button.auraRow:UpdateAllAuras() end end
end)

