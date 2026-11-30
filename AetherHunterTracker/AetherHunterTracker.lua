local lines = {}
local function add(s) lines[#lines+1] = s end
local function safe(v)
    if type(issecretvalue) == 'function' and issecretvalue(v) then return '<protected>' end
    local ok,s = pcall(tostring,v)
    return ok and s or '<unreadable>'
end
local function probe(label, fn, ...)
    if type(fn) ~= 'function' then add(label..': unavailable'); return end
    local ok,a,b,c,d = pcall(fn,...)
    if not ok then add(label..': error '..safe(a)); return end
    add(label..': '..safe(a)..' | '..safe(b)..' | '..safe(c)..' | '..safe(d))
end
local f = CreateFrame('Frame','AHTDiagnostic',UIParent,'BackdropTemplate')
f:SetSize(660,420); f:SetPoint('CENTER'); f:SetFrameStrata('DIALOG'); f:EnableMouse(true); f:SetMovable(true); f:RegisterForDrag('LeftButton'); f:SetScript('OnDragStart',f.StartMoving); f:SetScript('OnDragStop',f.StopMovingOrSizing)
if f.SetBackdrop then f:SetBackdrop({bgFile='Interface/Tooltips/UI-Tooltip-Background',edgeFile='Interface/Tooltips/UI-Tooltip-Border',edgeSize=12}); f:SetBackdropColor(.05,.05,.05,.97) end
local title=f:CreateFontString(nil,'OVERLAY','GameFontNormalLarge'); title:SetPoint('TOPLEFT',16,-15); title:SetText('Aether Hunter Tracker | Diagnostics')
local close=CreateFrame('Button',nil,f,'UIPanelCloseButton'); close:SetPoint('TOPRIGHT')
local scroll=CreateFrame('ScrollFrame',nil,f,'UIPanelScrollFrameTemplate'); scroll:SetPoint('TOPLEFT',16,-48); scroll:SetPoint('BOTTOMRIGHT',-34,46)
local edit=CreateFrame('EditBox',nil,scroll); edit:SetMultiLine(true); edit:SetAutoFocus(false); edit:SetFontObject(ChatFontNormal); edit:SetWidth(595); edit:SetScript('OnEscapePressed',function(self) self:ClearFocus() end); scroll:SetScrollChild(edit)
local copy=CreateFrame('Button',nil,f,'UIPanelButtonTemplate'); copy:SetSize(140,25); copy:SetPoint('BOTTOMLEFT',16,12); copy:SetText('Select all / copy'); copy:SetScript('OnClick',function() edit:SetFocus(); edit:HighlightText() end)
f:Hide()
local function show() edit:SetText(table.concat(lines,'\n')); edit:SetHeight(math.max(330,#lines*16)); f:Show(); edit:ClearFocus() end
local function snapshot()
    add('--- Tooltip snapshot ---')
    if GameTooltip then
        probe('GameTooltip:IsShown',GameTooltip.IsShown,GameTooltip)
        local ok,n=pcall(GameTooltip.NumLines,GameTooltip)
        if ok and type(n)=='number' and (not issecretvalue or not issecretvalue(n)) then
            for i=1,math.min(n,20) do local fs=_G['GameTooltipTextLeft'..i]; if fs then probe('Tooltip line '..i,fs.GetText,fs) end end
        end
        if GameTooltip.GetOwner then local good,owner=pcall(GameTooltip.GetOwner,GameTooltip); if good and owner and (not issecretvalue or not issecretvalue(owner)) then probe('Tooltip owner name',owner.GetName,owner) end end
    end
end
local function scan()
    lines={}; add('AHT diagnostic 0.1.0'); probe('Client build',GetBuildInfo)
    probe('Tracking texture',GetTrackingTexture)
    probe('Legacy tracking count',GetNumTrackingTypes)
    if C_Minimap then
        probe('C_Minimap.GetNumTrackingTypes',C_Minimap.GetNumTrackingTypes)
        add('C_Minimap.GetTrackingInfo: '..type(C_Minimap.GetTrackingInfo))
    else add('C_Minimap unavailable') end
    if Minimap then
        probe('Minimap zoom',Minimap.GetZoom,Minimap)
        probe('Minimap children',Minimap.GetNumChildren,Minimap)
        local ok,children=pcall(function() return {Minimap:GetChildren()} end)
        if ok then for i,child in ipairs(children) do if i>80 then break end; local good,name=pcall(child.GetName,child); local good2,kind=pcall(child.GetObjectType,child); add('Child '..i..': '..(good and safe(name) or '?')..' / '..(good2 and safe(kind) or '?')) end end
    end
    snapshot()
end
local timer=CreateFrame('Frame'); timer:Hide(); local elapsed=0
 timer:SetScript('OnUpdate',function(self,dt) elapsed=elapsed+dt; if elapsed>=4 then self:Hide(); scan(); show(); print('AHT: captured. Select all, Ctrl+C, and paste the report.') end end)
SLASH_AHTDIAG1='/aht'; SlashCmdList.AHTDIAG=function(msg)
    if msg=='hover' then f:Hide(); elapsed=0; timer:Show(); print('AHT: hover over a minimap tracking dot now. Capture in 4 seconds.')
    elseif msg=='report' then show()
    else scan(); show() end
end
print('AHT Diagnostic loaded. /aht hover to capture a tracking tooltip.')
