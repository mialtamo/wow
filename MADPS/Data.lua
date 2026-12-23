local _,M=...
M.version="0.1.7"
M.modes={"Damage","DPS","Healing","HPS","Absorbs","Interrupts","Dispels","Damage Taken","Avoidable Damage","Deaths","Enemy Damage Taken"}
M.windows={}
function M.Public(v) if issecretvalue and issecretvalue(v) then return nil end return v end
function M.Call(fn,...) if type(fn)~="function" then return nil end local ok,a,b=pcall(fn,...);if ok then return a,b end end
function M.Num(v) v=M.Public(v);return type(v)=="number" and v or nil end
function M.Short(v)
 v=M.Num(v);if not v then return "—" end
 if math.abs(v)>=1000000 then return string.format("%.2fm",v/1000000) end
 if math.abs(v)>=1000 then return string.format("%.1fk",v/1000) end
 return string.format("%.0f",v)
end
function M.Spell(id)
 id=M.Num(id);if not id then return "Ability unavailable",nil end
 local info=M.Call(C_Spell and C_Spell.GetSpellInfo,id)
 if info then return info.name,info.iconID end
 local name,icon
 if GetSpellInfo then local n,_,texture=GetSpellInfo(id);name=n;icon=texture end
 return name or ("Spell "..id),icon
end
function M.NewConfig(i)
 return {mode=i==2 and 2 or 0,session="current",width=390,height=290,x=(i-1)*405-200,y=-100,scale=1,opacity=.92,font=12,rowHeight=25,locked=false,minimal=false,visibility="Always",pin=true,hidden=false,docked=false}
end
function M.Sessions()
 local out={{key="current",label="Current fight"},{key="overall",label="Overall"}}
 local list=M.Call(C_DamageMeter and C_DamageMeter.GetAvailableCombatSessions) or {}
 for i=#list,1,-1 do local s=list[i];local id=M.Num(s.sessionID);if id then out[#out+1]={key=id,label=M.Public(s.name) or ("Fight "..id)} end end
 return out
end
function M.SessionLabel(key)
 for _,s in ipairs(M.Sessions()) do if s.key==key then return s.label end end
 return "Fight "..tostring(key)
end
function M.Demo(mode,kind)
 local rows={};local classes={"HUNTER","MAGE","WARRIOR","PRIEST","DRUID","ROGUE","PALADIN","WARLOCK","SHAMAN"}
 local names={"You","Gnacho","Exsalsior","Sciel","Willow","Shade","Dawn","Ember","Storm"}
 local total=0;local n=kind=="Solo" and 1 or kind=="Raid" and 20 or 5
 for i=1,n do local amount=math.floor(21000/(i*.4+.6));if mode==5 or mode==6 or mode==9 then amount=math.max(1,8-i) end
 local row={name=names[(i-1)%9+1]..(i>9 and " "..i or ""),classFilename=classes[(i-1)%9+1],totalAmount=amount,amountPerSecond=amount/60,isLocalPlayer=i==1,sourceGUID="demo"..i,sourceCreatureID=0}
 rows[#rows+1]=row;total=total+amount end
 return {combatSources=rows,totalAmount=total,maxAmount=rows[1].totalAmount,durationSeconds=60,demo=true}
end
function M.Session(c)
 if M.preview then return M.Demo(c.mode,M.preview) end
 if not C_DamageMeter then return nil,"This client has no native damage-meter API." end
 local available,reason=M.Call(C_DamageMeter.IsDamageMeterAvailable)
 if available==false then return nil,M.Public(reason) or "Enable the native Damage Meter in game options." end
 local s
 if type(c.session)=="number" then s=M.Call(C_DamageMeter.GetCombatSessionFromID,c.session,c.mode)
 else s=M.Call(C_DamageMeter.GetCombatSessionFromType,c.session=="overall" and 0 or 1,c.mode) end
 if s then return s end
 return nil,"No combat data yet. Try Preview or complete a fight."
end
function M.Source(c,row)
 if M.preview then return {totalAmount=row.totalAmount,maxAmount=row.totalAmount*.55,combatSpells={{spellID=75,totalAmount=row.totalAmount*.55,amountPerSecond=row.amountPerSecond*.55},{spellID=3044,totalAmount=row.totalAmount*.30,amountPerSecond=row.amountPerSecond*.30},{spellID=17253,totalAmount=row.totalAmount*.15,amountPerSecond=row.amountPerSecond*.15,creatureName="Pet"}}} end
 local guid=M.Public(row.sourceGUID);local creature=M.Num(row.sourceCreatureID)
 if not guid and not creature then return nil,"Ability details are restricted right now; try after combat." end
 local api=C_DamageMeter;if not api then return nil,"Native meter unavailable." end
 if type(c.session)=="number" then return M.Call(api.GetCombatSessionSourceFromID,c.session,c.mode,guid,creature) end
 return M.Call(api.GetCombatSessionSourceFromType,c.session=="overall" and 0 or 1,c.mode,guid,creature)
end
-- Only public data is copied or used for calculations. Live secret numbers go directly to UI widgets.
function M.Snapshot(c,row)
 if InCombatLockdown() or M.preview then return nil end
 local total=M.Num(row.totalAmount);local name=M.Public(row.name);if not total or not name then return nil end
 local source=M.Source(c,row);if not source then return nil end
 local out={name=name,class=M.Public(row.classFilename),total=total,rate=M.Num(row.amountPerSecond),spells={}}
 for _,spell in ipairs(source.combatSpells or {}) do
  local id=M.Num(spell.spellID);local amount=M.Num(spell.totalAmount)
  if id and amount then out.spells[#out.spells+1]={id=id,amount=amount,rate=M.Num(spell.amountPerSecond),pet=M.Public(spell.creatureName)} end
 end
 return out
end
function M.Capture()
 if InCombatLockdown() or M.preview or not M.db then return end
 local sessions=M.Sessions()
 for _,choice in ipairs(sessions) do
  if type(choice.key)=="number" and _<=22 then
   local id=choice.key;local key=tostring(id);local existing=M.db.history[key]
   do
    local record={id=id,label=choice.label,time=date("%m/%d %H:%M"),modes={}}
    for mode=0,10 do
     local c={session=id,mode=mode};local session=M.Session(c)
     if session then
      local data={duration=M.Num(session.durationSeconds),players={}}
      for _,row in ipairs(session.combatSources or {}) do
       if M.Public(row.isLocalPlayer)==true then data.self=M.Snapshot(c,row) end
       local name=M.Public(row.name);local total=M.Num(row.totalAmount)
       if name and total then data.players[#data.players+1]={name=name,total=total,rate=M.Num(row.amountPerSecond)} end
      end
      if #data.players>0 then record.modes[tostring(mode)]=data end
     end
    end
    if next(record.modes) then M.db.history[key]=record;if not existing then M.db.historyOrder[#M.db.historyOrder+1]=key end end
   end
  end
 end
 while #M.db.historyOrder>20 do local key=table.remove(M.db.historyOrder,1);M.db.history[key]=nil end
end
function M.Compare(a,b,mode)
 local aa=a and a.modes[tostring(mode)];local bb=b and b.modes[tostring(mode)]
 local x=aa and aa.self;local y=bb and bb.self
 if not x or not y then return "Personal spell data is unavailable for one of these fights." end
 local lines={a.label.." → "..b.label,"Fight length: "..M.Short(aa.duration).."s → "..M.Short(bb.duration).."s","Total: "..M.Short(x.total).." → "..M.Short(y.total),"Per second: "..M.Short(x.rate).." → "..M.Short(y.rate),"","Ability totals (different fight lengths affect totals):"}
 local amounts={};for _,s in ipairs(x.spells) do amounts[s.id]={a=s.amount,b=0} end
 for _,s in ipairs(y.spells) do amounts[s.id]=amounts[s.id] or {a=0,b=0};amounts[s.id].b=s.amount end
 local ids={};for id in pairs(amounts) do ids[#ids+1]=id end;table.sort(ids)
 for _,id in ipairs(ids) do local v=amounts[id];lines[#lines+1]=M.Spell(id)..": "..M.Short(v.a).." → "..M.Short(v.b).." ("..(v.b-v.a>=0 and "+" or "")..M.Short(v.b-v.a)..")" end
 return table.concat(lines,"\n")
end

function M.HealingLookup(c)
 local hc={session=c.session,mode=2};local session=M.Session(hc);local lookup={config=hc,names={},total=session and M.Num(session.totalAmount)}
 for _,row in ipairs(session and session.combatSources or {})do
  local guid=M.Public(row.sourceGUID)
  if type(guid)=="string" then lookup[guid]=row end
  local name=M.Public(row.name);if type(name)=="string" then if lookup.names[name]==nil then lookup.names[name]=row else lookup.names[name]=false end end
  if M.Public(row.isLocalPlayer)==true then lookup.self=row end
 end
 return lookup
end
function M.MatchHealing(row,lookup)
 if M.Public(row.isLocalPlayer)==true and lookup.self then return lookup.self end
 local guid=M.Public(row.sourceGUID)
 if type(guid)=="string" and lookup[guid] then return lookup[guid] end
 local name=M.Public(row.name)
 if type(name)=="string" and lookup.names and lookup.names[name] then return lookup.names[name] end
 -- Query by a public identity directly; never align independently sorted lists by row number.
 if type(guid)=="string" and guid~="" and lookup.config then
  local source=M.Source(lookup.config,row)
  if source then return {name=row.name,sourceGUID=guid,sourceCreatureID=M.Num(row.sourceCreatureID),totalAmount=source.totalAmount,isLocalPlayer=M.Public(row.isLocalPlayer)} end
 end
end

function M.DualShare(damage,damageTotal,healing,healingTotal)
 local function percent(value,total)
  value=M.Num(value);total=M.Num(total)
  if not value or not total then return "—" end
  if total<=0 then return "0%" end
  return string.format("%.0f%%",value/total*100)
 end
 return percent(damage,damageTotal).." / "..percent(healing,healingTotal)
end
