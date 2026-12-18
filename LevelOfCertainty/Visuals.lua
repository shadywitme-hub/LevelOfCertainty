-- Independent visual additions; native plate health and visibility remain authoritative.
local art='Interface\\AddOns\\LevelOfCertainty\\Art\\'
local arrows, plates, special = {}, {}, {}
local colors={{1,.82,.12},{.25,.62,1},{.72,.35,1}}
local names={'Chest','Boss Chest','Cursed Chest'}
local function db() return LevelOfCertaintyDB end
local function isUnlocked(i)
 local states=db().arrowUnlocked
 if states and states[i]~=nil then return states[i] end
 return db().arrowsUnlocked==true
end
local function setUnlocked(i,value)
 db().arrowUnlocked=db().arrowUnlocked or {}; db().arrowUnlocked[i]=value
end
local function arrow(i)
 local f=CreateFrame('Frame',nil,UIParent); f:SetSize(86,55); f:SetClampedToScreen(true); f:SetMovable(true); f:SetFrameStrata('HIGH')
 local t=f:CreateTexture(nil,'ARTWORK'); t:SetSize(44,33); t:SetPoint('TOP',f,'TOP',0,0); t:SetTexture(art..'Arrow.blp'); t:SetVertexColor(unpack(colors[i])); f.tex=t
 local l=f:CreateFontString(nil,'OVERLAY'); l:SetFont('Fonts\\FRIZQT__.TTF',11,'OUTLINE'); l:SetPoint('TOP',t,'BOTTOM',0,-2); l:SetText(names[i]); l:SetTextColor(unpack(colors[i]))
 local p=db()['arrowPos'..i]; f:SetPoint('CENTER',UIParent,'CENTER',p and p.x or (i-2)*100,p and p.y or 150)
 f:EnableMouse(true); f:RegisterForDrag('LeftButton'); f:SetScript('OnDragStart',function() if isUnlocked(i) then f.dragging=true; f:StartMoving() end end)
 local function stop() if not f.dragging then return end; f.dragging=nil; f:StopMovingOrSizing(); local x,y=f:GetCenter(); local a,b=UIParent:GetCenter(); if x and a then db()['arrowPos'..i]={x=x-a,y=y-b} end end
 f:SetScript('OnDragStop',stop); f:SetScript('OnHide',stop); f:SetScript('OnMouseUp',function(self,button) if button=='RightButton' then stop(); setUnlocked(i,not isUnlocked(i)) end end); arrows[i]=f; return f
end
-- World coordinates only: WoW convention +X north, +Y west.
local nearest={}
local function findChests()
 nearest={}
 if not AZS_RUN or AZS_RUN.ph~='playing' or not AZS_UnitWorldPosition then return end
 local px,py=AZS_UnitWorldPosition('player'); px,py=tonumber(px),tonumber(py)
 if not px or not py then return end
 for _,c in ipairs(AZS_CHESTS or {}) do
  local i=(tonumber(c.boss) or 0)+1
  local cx,cy=tonumber(c.x),tonumber(c.y)
  if colors[i] and cx and cy then
   local dx,dy=cx-px,cy-py; local d=dx*dx+dy*dy
   if not nearest[i] or d<nearest[i].d then nearest[i]={x=cx,y=cy,d=d} end
  end
 end
end
local pi2=math.pi*2
local function renderArrow(f,relative)
 local cell=math.floor((relative%pi2)/pi2*108+.5)%108
 if f.currentCell==cell then return end
 local column=cell%9; local row=math.floor(cell/9)
 f.tex:SetTexCoord(column*56/512,(column+1)*56/512,row*42/512,(row+1)*42/512)
 f.currentCell=cell
end
-- AZS_MoveKeys is a client-side read used by the native Dash.lua. Its second
-- return is the current hero facing, rather than the last AZSRUN packet.
-- Keep the confirmed server facing as fallback when this native helper is absent.
local function currentFacing()
 local moveKeys=rawget(_G,'AZS_MoveKeys')
 if type(moveKeys)=='function' then
  local ok,_,facing=pcall(moveKeys)
  local sample=tonumber(facing)
  if ok and sample and sample-sample==0 then return sample end
 end
 return tonumber(AZS_RUN and AZS_RUN.pf)
end
local function drawArrows()
 local px,py
 if AZS_UnitWorldPosition then px,py=AZS_UnitWorldPosition('player') end
 px,py=tonumber(px),tonumber(py)
 local facing=currentFacing()
 for i=1,3 do
  local f=arrows[i] or arrow(i); local p=nearest[i]; local unlocked=isUnlocked(i)
  local valid=p and px and py and facing and AZS_RUN and AZS_RUN.ph=='playing'
  if db().arrows~=false and (valid or unlocked) then
   if valid then
    local dx,dy=p.x-px,p.y-py
    local angle=math.atan2(dy,dx)
    local relative=angle-facing
    renderArrow(f,relative)
   else renderArrow(f,0) end
   f:Show()
  else f:Hide() end
 end
end
local function scanSpecial()
 special={}; if not AZS_GetWorldAnchors then return end
 local cursor
 for page=1,4 do local r=AZS_GetWorldAnchors({kinds={'elite','guardian','boss','finalBoss','riftBoss'}},cursor,256); if not r then break end
  for _,e in ipairs(r.entries or {}) do if e.name and e.state=='alive' then local rank=e.kind=='elite' and 1 or e.kind=='guardian' and 2 or 3; special[e.name]=math.max(special[e.name] or 0,rank) end end
  if not r.hasMore or not r.nextCursor then break end; cursor=r.nextCursor
 end
end
-- Suppress native StatusBar regions without changing health or cast values.
local function suppressBarRegions(p,v)
 for _,bar in ipairs({p:GetChildren()}) do
  if bar~=v.f and bar:IsObjectType('StatusBar') then
   local function suppress(r)
    if not r or not r.GetAlpha or not r.SetAlpha then return end
    if v.barAlpha[r]==nil then v.barAlpha[r]=r:GetAlpha() end
    if r:GetAlpha()~=0 then r:SetAlpha(0) end
   end
   if bar.GetStatusBarTexture then suppress(bar:GetStatusBarTexture()) end
   for _,r in ipairs({bar:GetRegions()}) do suppress(r) end
  end
 end
end
local function style(p)
 local border,glow,name,level,skull=p:GetRegions(); local h=p:GetChildren()
 if not border or not border.GetTexture or border:GetTexture()~='Interface\\Tooltips\\Nameplate-Border' or not h or not h:IsObjectType('StatusBar') then return end
 local f=CreateFrame('StatusBar',nil,p); f:SetPoint('CENTER',h,'CENTER'); f:SetStatusBarTexture(art..'Health.tga'); f:SetStatusBarColor(1,1,1); f:SetMinMaxValues(0,1)
 local bg=f:CreateTexture(nil,'BACKGROUND'); bg:SetAllPoints(f); bg:SetTexture('Interface\\ChatFrame\\ChatFrameBackground'); bg:SetVertexColor(.12,.06,.07,1)
 local edges={}
 for i=1,4 do local t=f:CreateTexture(nil,'OVERLAY'); t:SetTexture('Interface\\ChatFrame\\ChatFrameBackground'); edges[i]=t end
 edges[1]:SetPoint('BOTTOMLEFT',f,'TOPLEFT',-1,0); edges[1]:SetPoint('BOTTOMRIGHT',f,'TOPRIGHT',1,0); edges[1]:SetHeight(1)
 edges[2]:SetPoint('TOPLEFT',f,'BOTTOMLEFT',-1,0); edges[2]:SetPoint('TOPRIGHT',f,'BOTTOMRIGHT',1,0); edges[2]:SetHeight(1)
 edges[3]:SetPoint('TOPRIGHT',f,'TOPLEFT',0,0); edges[3]:SetPoint('BOTTOMRIGHT',f,'BOTTOMLEFT',0,0); edges[3]:SetWidth(1)
 edges[4]:SetPoint('TOPLEFT',f,'TOPRIGHT',0,0); edges[4]:SetPoint('BOTTOMLEFT',f,'BOTTOMRIGHT',0,0); edges[4]:SetWidth(1)
 local label=f:CreateFontString(nil,'OVERLAY'); label:SetFont('Fonts\\FRIZQT__.TTF',10,'OUTLINE'); label:SetPoint('BOTTOM',f,'TOP',0,2)
 local marker=f:CreateTexture(nil,'OVERLAY'); marker:SetPoint('BOTTOM',label,'TOP',0,1); marker:Hide()
 plates[p]={h=h,f=f,label=label,edges=edges,marker=marker,name=name,regions={border,glow,name,level,skull},alpha={},barAlpha={}}
end
local count=-1
local function scan()
 local n=WorldFrame:GetNumChildren(); if n==count then return end; count=n
 for _,p in ipairs({WorldFrame:GetChildren()}) do if not plates[p] and not p:GetName() then style(p) end end
end
local function paint()
 for p,v in pairs(plates) do
  if p:IsShown() and db().plates~=false then
   local h,f=v.h,v.f; local lo,hi=h:GetMinMaxValues(); local hp=h:GetValue(); local name=v.name and v.name:GetText(); local rank=special[name] or 0
   local selected=UnitExists('target') and name==UnitName('target') and p:GetAlpha()>=.99
   local width=({54,78,94,120})[rank+1]; local height=rank==0 and 6 or 9
   if v.rank~=rank then f:SetSize(width,height); v.rank=rank end
   f:SetValue(hi>lo and math.max(0,math.min(1,(hp-lo)/(hi-lo))) or 0); for _,edge in ipairs(v.edges) do edge:SetVertexColor(selected and 1 or .7,selected and .8 or .7,selected and .15 or .7,selected and .9 or .55) end
   f:SetFrameLevel(h:GetFrameLevel()+ (selected and 8 or rank+2)); v.label:SetText(rank>0 and name or '')
   if rank>0 and db().world~=false then v.marker:SetTexture(art..(rank==3 and 'Boss' or 'Elite')..'.tga'); v.marker:SetSize(rank==3 and 23 or 18,rank==3 and 23 or 18); v.marker:Show() else v.marker:Hide() end
   if not v.hidden then for i,r in ipairs(v.regions) do v.alpha[i]=r:GetAlpha() end; v.healthAlpha=h:GetAlpha(); v.hidden=true end
   for _,r in ipairs(v.regions) do r:SetAlpha(0) end; h:SetAlpha(0)
   if h.AzeriteBackdrop then
    local r=h.AzeriteBackdrop
    if v.barAlpha[r]==nil then v.barAlpha[r]=r:GetAlpha() end
    r:SetAlpha(0)
   end
   suppressBarRegions(p,v)
   if hp>lo then f:Show() else f:Hide() end
  else
   v.f:Hide()
   -- A hidden plate may be reused. Restore native visuals only on opt-out.
   if v.hidden and db().plates==false then
    for i,r in ipairs(v.regions) do
     -- Azerite styling owns the stock border, glow, level and skull.
     r:SetAlpha(p.isAzeriteStyled and i~=3 and 0 or (v.alpha[i] or 1))
    end
    v.h:SetAlpha(v.healthAlpha or 1)
    for r,a in pairs(v.barAlpha) do r:SetAlpha(a) end
    v.barAlpha={}; v.hidden=nil
   end
  end
 end
end
local overlap
local function setOverlap()
 if overlap~=nil then return end; overlap=false
 local ok,v=pcall(GetCVar,'nameplateMotion'); if ok and v~=nil and v~='' then local success=pcall(SetCVar,'nameplateMotion','0'); overlap=success and GetCVar('nameplateMotion')=='0' end
end

local driver=CreateFrame('Frame'); local slow,fast=0,0
driver:SetScript('OnUpdate',function(self,dt)
 if not db() then return end; dt=dt or arg1 or 0; slow=slow+dt; fast=fast+dt
 if slow>=.2 then slow=0; findChests(); scanSpecial(); scan(); setOverlap() end
 -- Target discovery stays throttled; only the heading/render runs each frame.
 drawArrows()
 if fast>=.033 then fast=0; paint() end
end)
SLASH_LOCVISUAL1='/locvisual'
SlashCmdList.LOCVISUAL=function(msg)
 if not db() then return end
 if msg=='unlock' then db().arrowsUnlocked=true; db().arrowUnlocked={} elseif msg=='lock' then db().arrowsUnlocked=false; db().arrowUnlocked={} elseif msg=='arrows' then db().arrows=db().arrows==false elseif msg=='plates' then db().plates=db().plates==false else DEFAULT_CHAT_FRAME:AddMessage('LOC: /locvisual unlock | lock | arrows | plates ; overlap CVar accepted: '..tostring(overlap)) end
end
