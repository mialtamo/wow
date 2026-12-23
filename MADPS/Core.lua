local _,M=...
function M.RefreshAll()for _,w in ipairs(M.windows)do M.Refresh(w)end end
function M.AddWindow()
 if #M.windows>=4 then print("MA DPS: Four windows maximum. Reopen hidden windows with /madps.");return end
 local i=#M.windows+1;local c=M.NewConfig(i);M.db.windows[i]=c;M.CreateWindow(c,i);M.RefreshAll()
end
local function Help()
 print("|cffffd46aMA DPS: =============================|r")
 print("MA DPS: Welcome "..(UnitName("player") or "adventurer").."! /madps opens your meters.")
 print("MA DPS: /madps options • /madps preview • /madps live • /madps help")
 print("MA DPS: Click a player for abilities; + adds a window. Options controls layout.")
 print("|cffffd46aMA DPS: =============================|r")
end
local events=CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent",function(self,event,arg)
 if event=="ADDON_LOADED" then
  if arg~="MADPS" then return end
  MADPSDB=MADPSDB or {};M.db=MADPSDB;M.db.windows=M.db.windows or {M.NewConfig(1)};M.db.history=M.db.history or {};M.db.historyOrder=M.db.historyOrder or {}
  for i,c in ipairs(M.db.windows)do local defaults=M.NewConfig(i);for k,v in pairs(defaults)do if c[k]==nil then c[k]=v end end;M.CreateWindow(c,i)end
  for _,e in ipairs({"PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED","PLAYER_ENTERING_WORLD","GROUP_ROSTER_UPDATE","DAMAGE_METER_COMBAT_SESSION_UPDATED","DAMAGE_METER_CURRENT_SESSION_UPDATED","DAMAGE_METER_RESET"})do pcall(self.RegisterEvent,self,e)end
  SLASH_MADPS1="/madps"
  SlashCmdList.MADPS=function(msg)
   msg=(msg or ""):lower():match("^%s*(.-)%s*$")
   if msg=="options" then M.Settings(M.windows[1])
   elseif msg=="preview" then M.preview="Party";for _,w in ipairs(M.windows)do w.cfg.hidden=false end
   elseif msg=="live" then M.preview=nil
   elseif msg=="new" then M.AddWindow()
   elseif msg=="hide" then for _,w in ipairs(M.windows)do w.cfg.hidden=true end
   elseif msg=="help" then Help()
   elseif msg=="check" then local ok,reason=M.Call(C_DamageMeter and C_DamageMeter.IsDamageMeterAvailable);print("MA DPS "..M.version..": native meter="..tostring(M.Public(ok)).."; "..tostring(M.Public(reason)));print("MA DPS: "..#M.Sessions().." session choices; "..#M.db.historyOrder.." saved summaries.")
   else for _,w in ipairs(M.windows)do w.cfg.hidden=false;w.cfg.visibility="Always" end end
   M.RefreshAll()
  end
  C_Timer.After(2,function()Help();M.RefreshAll()end)
  if not M.db.welcomed then
   M.db.welcomed=true
   local f=M.Dialog("Welcome to MA DPS",470,210)
   local t=M.Text(f,13);t:SetPoint("TOPLEFT",18,-55);t:SetWidth(430);t:SetText("Thanks for trying MA DPS!\n\nYour meter opens automatically. Click a name for abilities, or try Preview before your first fight.\n\n/madps reopens hidden windows.")
   local b=M.Button(f,"Try party preview",170,function()M.preview="Party";M.RefreshAll();f:Hide()end);b:SetPoint("BOTTOMLEFT",18,15)
   local live=M.Button(f,"Use live data",140,function()M.preview=nil;M.RefreshAll();f:Hide()end);live:SetPoint("BOTTOMRIGHT",-18,15)
  end
 elseif event=="PLAYER_REGEN_ENABLED" then C_Timer.After(2,function()M.Capture();M.RefreshAll()end)
 elseif event=="PLAYER_ENTERING_WORLD" then C_Timer.After(3,function()M.Capture();M.RefreshAll()end)
 elseif event=="DAMAGE_METER_RESET" then M.db.history={};M.db.historyOrder={} -- session IDs may be reused by the native service
 end
 M.dirty=true
end)
local elapsed=0
events:SetScript("OnUpdate",function(_,dt)
 if not M.db then return end
 elapsed=elapsed+dt;if elapsed<.5 then return end;elapsed=0
 M.RefreshAll()
end)
