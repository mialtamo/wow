local _, A = ...
local statKeys={Health="HEALTH",["Movement Speed"]="MOVESPEED",Strength="STRENGTH",Agility="AGILITY",Stamina="STAMINA",Intellect="INTELLECT",Spirit="SPIRIT",
  ["Main Hand"]="MAINHAND_DAMAGE",["Off Hand"]="OFFHAND_DAMAGE",Ranged="RANGED_DAMAGE",["Attack Power"]="ATTACK_AP",["Ranged Attack Power"]="RANGED_ATTACK_AP",
  ["Hit Chance"]="HITCHANCE",["Critical Strike"]="CRITCHANCE",Haste="HASTE",["Spell Damage"]="SPELLPOWER",["Spell Healing"]="SPELLHEALING",Defense="DEFENSE",Dodge="DODGE",Parry="PARRY",Block="BLOCK",Armor="ARMOR",
  Arcane="ARCANE_RESIST",Fire="FIRE_RESIST",Frost="FROST_RESIST",Nature="NATURE_RESIST",Shadow="SHADOW_RESIST"}
function A.CreateStatHover(parent)
  local hover=CreateFrame("Frame",nil,parent)
  hover:EnableMouse(true)
  hover.Label=hover:CreateFontString(nil,"ARTWORK","GameFontNormal");hover.Label:Hide()
  hover.Value=hover:CreateFontString(nil,"ARTWORK","GameFontNormal");hover.Value:Hide()
  hover:SetScript("OnEnter",function(self)
    self.tooltip=nil;self.tooltip2=nil;self.tooltip3=nil;self.tooltip4=nil;self.onEnterFunc=nil
    local entry=self.entry
    if not entry then return end
    local info=PAPERDOLL_STATINFO and PAPERDOLL_STATINFO[entry.statKey]
    local ok=info and type(info.updateFunc)=="function" and pcall(info.updateFunc,self,"player")
    if ok then
      local show=self.onEnterFunc or PaperDollStatTooltip
      if type(show)=="function" and (self.onEnterFunc or self.tooltip) then
        local shown=pcall(show,self)
        if shown then return end
      end
    end
    GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
    GameTooltip:SetText(entry.text..": "..(entry.value or "—"),1,.82,.48)
    GameTooltip:AddLine("Detailed tooltip is unavailable from this client.",.8,.8,.8,true)
    GameTooltip:Show()
  end)
  hover:SetScript("OnLeave",function()GameTooltip:Hide()end)
  hover:SetScript("OnHide",function(self)if GameTooltip:GetOwner()==self then GameTooltip:Hide()end end)
  return hover
end
local function call(fn,...)
  if type(fn)~="function" then return nil end
  local ok,a,b,c,d,e,f,g=pcall(fn,...)
  if ok then return a,b,c,d,e,f,g end
end
local function number(v)
  if issecretvalue and issecretvalue(v) then return nil end
  return type(v)=="number" and v or nil
end
local function fmt(v,percent)
  v=number(v)
  if not v then return "—" end
  return percent and string.format("%.1f%%",v) or tostring(math.floor(v+.5))
end
local function boosted(v,base,percent)
  local text=fmt(v,percent)
  return number(v) and number(base) and v>base and ("|cff64e59c"..text.."|r") or text
end

function A.AttributeBonus(index)
  local current,total,positive,negative=call(UnitStat,"player",index)
  total=number(total) or number(current)
  if issecretvalue and (issecretvalue(positive) or issecretvalue(negative)) then return total,false,false end
  positive,negative=number(positive),number(negative)
  -- UnitStat's first result is not the unmodified base on this client.
  local net=(positive or 0)+(negative or 0)
  return total,net>0,net<0
end
function A.AttributeText(index)
  local total,positive,negative=A.AttributeBonus(index)
  return (negative and "|cffff8888" or positive and "|cff64e59c" or "|cffffffff")..fmt(total).."|r"
end

function A.StatLines()
  local lines={}
  local function section(name) lines[#lines+1]={kind="section",text=name} end
  local function row(name,fn)
    local ok,value=pcall(fn)
    lines[#lines+1]={kind="stat",text=name,value=ok and type(value)=="string" and value or "—",statKey=statKeys[name] or "POWER"}
  end
  section("General")
  row("Health",function()return fmt(call(UnitHealthMax,"player"))end)
  local _,token=call(UnitPowerType,"player")
  local powerName=type(token)=="string" and _G[token] or "Mana / Power"
  row(powerName or "Mana / Power",function()return fmt(call(UnitPowerMax,"player"))end)
  row("Movement Speed",function()
    local _,run,fly,swim=call(GetUnitSpeed,"player")
    local speed=call(IsSwimming) and swim or (call(IsFlying) and fly or run)
    return number(speed) and fmt(speed/7*100,true) or "—"
  end)
  section("Primary Attributes")
  for i,name in ipairs({"Strength","Agility","Stamina","Intellect","Spirit"}) do
    row(name,function()return A.AttributeText(i)end)
  end
  section("Weapons")
  local function damage(ranged,off)
    local lo,hi,bonus,negative,mult
    if ranged then local speed;speed,lo,hi,bonus,negative,mult=call(UnitRangedDamage,"player")
    else local ol,oh;lo,hi,ol,oh,bonus,negative,mult=call(UnitDamage,"player");if off then lo,hi=ol,oh end end
    if not number(lo) or not number(hi) or hi<=0 then return "—" end
    local text=fmt(lo).." – "..fmt(hi)
    if (number(bonus) and bonus>0) or (number(mult) and mult>1) then text="|cff64e59c"..text.."|r" end
    return text
  end
  row("Main Hand",function()return damage(false,false)end)
  row("Off Hand",function()return damage(false,true)end)
  row("Ranged",function()return damage(true,false)end)
  local function attack(fn)
    local base,pos,neg=call(fn,"player")
    if not number(base) then return "—" end
    return boosted(base+(number(pos) or 0)+(number(neg) or 0),base)
  end
  row("Attack Power",function()return attack(UnitAttackPower)end)
  row("Ranged Attack Power",function()return attack(UnitRangedAttackPower)end)
  section("Modifiers")
  row("Hit Chance",function()return fmt(call(GetHitModifier),true)end)
  row("Critical Strike",function()
    local result=number(call(GetCritChance));local ranged=number(call(GetRangedCritChance))
    if ranged then result=math.max(result or 0,ranged) end
    local spell
    for school=2,7 do local value=number(call(GetSpellCritChance,school));if value then spell=math.min(spell or value,value)end end
    if spell then result=math.max(result or 0,spell)end
    return fmt(result,true)
  end)
  row("Haste",function()
    local result=number(call(GetHaste))
    if not result then result=number(call(GetMeleeHaste))end
    local ranged=number(call(GetRangedHaste));if ranged then result=math.max(result or 0,ranged)end
    return fmt(result,true)
  end)
  row("Spell Damage",function()
    local value
    for school=2,7 do local v=number(call(GetSpellBonusDamage,school));if v then value=math.min(value or v,v)end end
    return fmt(value)
  end)
  row("Spell Healing",function()return fmt(call(GetSpellBonusHealing))end)
  section("Defense")
  row("Defense",function()
    local base,modifier=call(UnitDefenseSkill,"player")
    local skill=call(C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID,95)
    if type(skill)=="table" and number(skill.rank) and number(skill.maxRank) then
      return boosted(skill.rank+(number(skill.modifier) or 0),skill.rank).." / "..fmt(skill.maxRank)
    end
    if not number(base) then return "—" end
    return boosted(base+(number(modifier) or 0),base)
  end)
  row("Dodge",function()return fmt(call(GetDodgeChance),true)end)
  row("Parry",function()return fmt(call(GetParryChance),true)end)
  row("Block",function()return fmt(call(GetBlockChance),true)end)
  row("Armor",function()local base,total=call(UnitArmor,"player");return boosted(total or base,base)end)
  section("Resistances")
  for _,school in ipairs({{"Arcane",6},{"Fire",2},{"Frost",4},{"Nature",3},{"Shadow",5}})do
    row(school[1],function()
      local id=Enum and Enum.Damageclass and Enum.Damageclass[school[1]] or school[2]
      local base,real,total=call(UnitResistance,"player",id)
      return boosted(total,base)
    end)
  end
  return lines
end
