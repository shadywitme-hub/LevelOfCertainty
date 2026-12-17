-- LevelOfCertainty: independent implementation using game-provided AZS interfaces.
local ART = "Interface\\AddOns\\LevelOfCertainty\\Art\\"
local FLAT = "Interface\\ChatFrame\\ChatFrameBackground"
local db, stats, bars, registered
local world, pins, rows, durations = {}, {}, {}, {}
local requests, kinds = {}, {}
local lairs = {}
local phase, lastRunTime
local function say(s) DEFAULT_CHAT_FRAME:AddMessage("LevelOfCertainty: "..s) end
local function field(t,k,i) if t[k] ~= nil then return t[k] end return t[i] end
local function clock(n) if not n then return "?" end n=math.max(0,math.ceil(n)); return string.format("%d:%02d",math.floor(n/60),n-math.floor(n/60)*60) end
local function text(f,size)
 local t=f:CreateFontString(nil,"OVERLAY"); t:SetFont("Fonts\\FRIZQT__.TTF",size,"OUTLINE"); return t
end
local function clampScale(v) return math.max(.6,math.min(2,tonumber(v) or 1)) end
local collisionPanels={}
local function panelBounds(f)
 local l,b,r,t=f:GetLeft(),f:GetBottom(),f:GetRight(),f:GetTop()
 if not (l and b and r and t) then return end
 local q=f:GetEffectiveScale()/UIParent:GetEffectiveScale()
 return l*q,b*q,r*q,t*q
end
local function overlaps(f)
 local l,b,r,t=panelBounds(f); if not l then return false end
 for _,other in pairs(collisionPanels) do
  if other~=f and other:IsShown() then
   local x,y,z,w=panelBounds(other)
   if x and l<z and r>x and b<w and t>y then return true end
  end
 end
 return false
end
local function panel(key,title,x,y,w,h,style)
 local f=CreateFrame("Frame",style and "LOCFrame"..key or nil,UIParent); f:SetWidth(w); f:SetHeight(h); f:SetFrameStrata("MEDIUM")
 f:SetClampedToScreen(true)
 local bordered=key=="stats" or key=="bars" or style=="meter"
 if bordered then
  collisionPanels[key]=f
  for _,side in ipairs({"TOP","BOTTOM","LEFT","RIGHT"}) do
   local line=f:CreateTexture(nil,"OVERLAY"); line:SetTexture(FLAT); line:SetVertexColor(0,0,0,.85)
   if side=="TOP" or side=="BOTTOM" then
    line:SetPoint(side.."LEFT",f,side.."LEFT",0,0); line:SetPoint(side.."RIGHT",f,side.."RIGHT",0,0); line:SetHeight(1)
   else
    line:SetPoint("TOP"..side,f,"TOP"..side,0,-1); line:SetPoint("BOTTOM"..side,f,"BOTTOM"..side,0,1); line:SetWidth(1)
   end
  end
 end
 if not style then
  f:SetBackdrop({bgFile=FLAT,edgeFile=FLAT,edgeSize=1}); f:SetBackdropColor(0.04,0.04,0.04,0.8); f:SetBackdropBorderColor(0,0,0,0)
 end
 local scaleKey=key=="bars" and "barScale" or key.."Scale"
 local posKey=key.."Layout"
 local lockKey=key.."Locked"
 local function locked() if string.match(key,"^boss%d+$") then lockKey="targetLocked" end; if db[lockKey]~=nil then return db[lockKey] end; return db.locked==true end
 local function ratio() return f:GetEffectiveScale()/UIParent:GetEffectiveScale() end
 local function place(left,top)
  local r=ratio(); f:ClearAllPoints(); f:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",left/r,top/r)
 end
 local function save()
  local left,top=f:GetLeft(),f:GetTop(); if not left or not top then return end
  local r=ratio(); db[posKey]={x=left*r,y=top*r}; place(left*r,top*r)
 end
 local function restore()
  f:SetScale(clampScale(db[scaleKey])); local p=db[posKey]
  if type(p)=="table" and tonumber(p.x) and tonumber(p.y) then place(p.x,p.y)
  else local old=db[key.."Pos"]; f:ClearAllPoints(); f:SetPoint("CENTER",UIParent,"CENTER",type(old)=="table" and tonumber(old.x) or x,type(old)=="table" and tonumber(old.y) or y) end
 end
 f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton")
 local moving,resizing
 local dragDriver=CreateFrame("Frame",nil,f)
 local function dragUpdate()
  if not moving or not bordered then return end
  local cx,cy=GetCursorPosition(); local r=UIParent:GetEffectiveScale()
  local dx,dy=(cx-moving.x)/r,(cy-moving.y)/r
  moving.x,moving.y=cx,cy
  local l,b,rr,t=panelBounds(f); if not l then return end
  -- Sweep each axis against visible panels; touching edges are permitted.
  for _,other in pairs(collisionPanels) do
   if other~=f and other:IsShown() then
    local x,y,z,w=panelBounds(other)
    if x and b<w and t>y then
     if dx>0 and rr<=x then dx=math.min(dx,x-rr)
     elseif dx<0 and l>=z then dx=math.max(dx,z-l) end
    end
   end
  end
  dx=math.max(-l,math.min(dx,UIParent:GetWidth()-rr))
  l,rr=l+dx,rr+dx
  for _,other in pairs(collisionPanels) do
   if other~=f and other:IsShown() then
    local x,y,z,w=panelBounds(other)
    if x and l<z and rr>x then
     if dy>0 and t<=y then dy=math.min(dy,y-t)
     elseif dy<0 and b>=w then dy=math.max(dy,w-b) end
    end
   end
  end
  dy=math.max(-b,math.min(dy,UIParent:GetHeight()-t))
  place(l,t+dy)
 end
 local function finish()
  if moving then
   if bordered then dragUpdate(); dragDriver:SetScript("OnUpdate",nil) else f:StopMovingOrSizing() end
   moving=nil; save()
  end
  if resizing then resizing=nil; save() end
 end
 f:SetScript("OnDragStart",function()
  if locked() then return end
  if bordered then
   local cx,cy=GetCursorPosition(); moving={x=cx,y=cy}; dragDriver:SetScript("OnUpdate",dragUpdate)
  else moving=true; f:StartMoving() end
 end)
 f:SetScript("OnDragStop",finish); f:SetScript("OnHide",finish)
 local t=text(f,12); t:SetPoint("TOPLEFT",f,"TOPLEFT",style and 8 or 21,-4); t:SetText(title); t:SetTextColor(1,.82,.4)
 local grip=CreateFrame("Frame",nil,f); grip:SetWidth(12); grip:SetHeight(12); grip:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",0,0); grip:SetFrameLevel(f:GetFrameLevel()+5); grip:EnableMouse(true)
 if style=="left" then grip:ClearAllPoints(); grip:SetPoint("BOTTOMLEFT",f,"BOTTOMLEFT",0,0) end
 local mark=text(grip,10); mark:SetPoint("CENTER",grip,"CENTER",0,0); mark:SetText("//"); mark:SetTextColor(.8,.8,.8)
 if style=="meter" then
  mark:SetText("///"); mark:SetTextColor(1,.82,.22)
  grip:SetSize(16,16)
 end
 grip:SetScript("OnMouseDown",function()
  if locked() or moving then return end
  local left,top=f:GetLeft(),f:GetTop(); if not left or not top then return end
  local cx,cy=GetCursorPosition(); resizing={x=cx,y=cy,left=left*ratio(),top=top*ratio(),scale=clampScale(db[scaleKey]),width=f:GetWidth(),height=f:GetHeight()}
 end)
 grip:SetScript("OnMouseUp",finish)
 grip:SetScript("OnUpdate",function()
  if not resizing then return end
  local cx,cy=GetCursorPosition(); local r=UIParent:GetEffectiveScale(); local q=resizing
  local dx,dy=(cx-q.x)/r,(q.y-cy)/r
  if style=="left" then dx=-dx end
  local v=clampScale(q.scale+(dx*q.width+dy*q.height)/(q.width*q.width+q.height*q.height))
  local old=clampScale(db[scaleKey]); local l,t=f:GetLeft(),f:GetTop(); local r0=ratio()
  f:SetScale(v); place(q.left+(style=="left" and (q.scale-v)*q.width or 0),q.top)
  if bordered and overlaps(f) and l and t then f:SetScale(old); place(l*r0,t*r0) else db[scaleKey]=v end
 end)
 f.ApplyLayout=function() finish(); restore() end
 local locker=CreateFrame("Button",nil,f); locker:SetWidth(12); locker:SetHeight(12); locker:SetPoint("BOTTOMLEFT",f,"BOTTOMLEFT",2,1); locker:SetFrameLevel(f:GetFrameLevel()+5); locker:EnableMouse(true); locker:RegisterForClicks("LeftButtonUp")
 if style=="meter" then locker:SetSize(16,16) end
 if style and style~="action" then
  locker:ClearAllPoints()
  local pos=style=="left" and "TOPLEFT" or "TOPRIGHT"
  locker:SetPoint(pos,f,pos,0,0)
 end
 local lockArt=locker:CreateTexture(nil,"ARTWORK"); lockArt:SetAllPoints(locker)
 f.IsLocked=locked
 f.ApplyLock=function() finish(); if locked() then grip:Hide(); lockArt:SetTexture(ART.."Locked.tga") else grip:Show(); lockArt:SetTexture(ART.."Unlocked.tga") end end
 locker:SetScript("OnClick",function() finish(); db[lockKey]=not locked(); f.ApplyLock() end)
 if string.match(key,"^boss%d+$") then locker:Hide() end
 f.ChangeScale=function(v) if locked() then return end; finish(); save(); local old=db[scaleKey]; db[scaleKey]=clampScale(v); restore(); if bordered and overlaps(f) then db[scaleKey]=old; restore() end end
 restore(); f.ApplyLock(); f:Hide(); return f
end
local labels={{"Cooldown reduction","cd"},{"Luck","luck"},{"Bonus gold","gold"},{"Crit chance","crit"},{"Bonus XP","xp"},{"Echo","echo"}}
local values={}
local oddsRows={}
local layoutButton, layoutState
local function applyStatsLayout()
 local show=db.odds~=false
 local horizontal=db.statsHorizontal~=false
 local state=(show and "show" or "hide")..(horizontal and "horizontal" or "vertical")
 if layoutState==state then return end
 layoutState=state
 stats:SetWidth(show and horizontal and 390 or 190)
 stats:SetHeight(show and not horizontal and 258 or 158)
 local function anchor(row,point,x,y)
  row:ClearAllPoints(); row:SetPoint(point,stats,point,x,y)
 end
 anchor(oddsRows[1],"TOPLEFT",horizontal and 200 or 8,horizontal and -4 or -139)
 for i=1,5 do
  local y=horizontal and (-39-(i-1)*19) or (-169-(i-1)*15)
  anchor(oddsRows[1+i],"TOPRIGHT",-65,y)
  anchor(oddsRows[6+i],"TOPRIGHT",-8,y)
  anchor(oddsRows[11+i],"TOPLEFT",horizontal and 200 or 8,y)
 end
 anchor(oddsRows[17],"TOPRIGHT",-65,horizontal and -23 or -153)
 anchor(oddsRows[18],"TOPRIGHT",-8,horizontal and -23 or -153)
 if show then layoutButton:Show() else layoutButton:Hide() end
end
local function updateOdds()
 local show=db.odds~=false
 applyStatsLayout()
 local luck=type(AZS_STATS)=='table' and tonumber(AZS_STATS.luck)
 local k=luck and (1+luck+math.min(.30,math.max(0,tonumber(UnitLevel('player')) or 0)*.01))
 for i=1,table.getn(oddsRows) do
  local row=oddsRows[i]
  if show then row:Show() else row:Hide() end
 end
 for g=1,2 do
  local q=k and (k+(g-1)*.5)
  local w=q and {60,25*q,10*q*q,4*q*q*q,q*q*q*q}
  local total=w and (w[1]+w[2]+w[3]+w[4]+w[5])
  for i=1,5 do oddsRows[1+i+(g-1)*5]:SetText(w and string.format('%.1f%%',100*w[i]/total) or '--') end
 end
end
local opacityControl
local function init()
 if db then return end
 if type(LevelOfCertaintyDB)~="table" then LevelOfCertaintyDB={} end; db=LevelOfCertaintyDB
 stats=panel("stats","Character stats",-300,100,390,158)
 for i=1,table.getn(labels) do local t=text(stats,11); t:SetPoint("TOPLEFT",stats,"TOPLEFT",8,-23-(i-1)*19); t:SetText(labels[i][1]); local v=text(stats,11); v:SetPoint("TOPRIGHT",stats,"TOPLEFT",182,-23-(i-1)*19); values[i]=v end
 local heading=text(stats,10); heading:SetPoint("TOPLEFT",stats,"TOPLEFT",200,-4); heading:SetText("Card odds (estimated)"); heading:SetTextColor(1,.82,.4); oddsRows[1]=heading
 local colors={{1,1,1},{.2,1,.2},{.2,.55,1},{.7,.3,1},{1,.55,.1}}
 local names={"Common","Uncommon","Rare","Epic","Legendary"}
 for g=1,2 do
  for i=1,5 do
   local v=text(stats,10); v:SetPoint("TOPRIGHT",stats,"TOPRIGHT",g==1 and -65 or -8,-39-(i-1)*19); v:SetTextColor(colors[i][1],colors[i][2],colors[i][3]); oddsRows[1+i+(g-1)*5]=v
  end
 end
 for i=1,5 do local t=text(stats,10); t:SetPoint("TOPLEFT",stats,"TOPLEFT",200,-39-(i-1)*19); t:SetText(names[i]); t:SetTextColor(colors[i][1],colors[i][2],colors[i][3]); table.insert(oddsRows,t) end
 local h=text(stats,9); h:SetPoint("TOPRIGHT",stats,"TOPRIGHT",-65,-23); h:SetText("Spell/Jwl"); table.insert(oddsRows,h)
 local h2=text(stats,9); h2:SetPoint("TOPRIGHT",stats,"TOPRIGHT",-8,-23); h2:SetText("Amulet"); table.insert(oddsRows,h2)
 layoutButton=CreateFrame("Button",nil,stats)
 layoutButton:SetSize(16,16); layoutButton:SetPoint("TOPRIGHT",stats,"TOPRIGHT",-2,-2)
 layoutButton:SetFrameLevel(stats:GetFrameLevel()+5); layoutButton:EnableMouse(true)
 local glyph=text(layoutButton,11); glyph:SetPoint("CENTER",layoutButton,"CENTER",0,0); glyph:SetText("<> "); glyph:SetTextColor(1,.82,.4)
 layoutButton:SetScript("OnEnter",function()
  GameTooltip:SetOwner(layoutButton,"ANCHOR_TOP"); GameTooltip:SetText(db.statsHorizontal~=false and "Switch to vertical layout" or "Switch to horizontal layout"); GameTooltip:Show()
 end)
 layoutButton:SetScript("OnLeave",function() GameTooltip:Hide() end)
 layoutButton:SetScript("OnClick",function()
  local old=db.statsHorizontal
  db.statsHorizontal=old==false; applyStatsLayout()
  if overlaps(stats) then db.statsHorizontal=old; applyStatsLayout(); say("Move the stats panel away from neighboring panels before switching layout.") end
  GameTooltip:Hide()
 end)
 applyStatsLayout()
 bars=panel("bars","Encounter timers",300,100,215,48)
 opacityControl({frame=stats,panel=true},"stats")
 opacityControl({frame=bars,panel=true},"bars")
end
local function hide(pool,first) for i=first,table.getn(pool) do pool[i]:Hide() end end
local function icon(pool,i,parent,level)
 local f=pool[i]; if f then return f end
 f=CreateFrame("Frame",nil,parent); f:SetFrameLevel(parent:GetFrameLevel()+level); f.tex=f:CreateTexture(nil,"ARTWORK"); f.tex:SetAllPoints(f); pool[i]=f; return f
end
local function active() return phase=="playing" or phase=="paused" or phase=="choosing" end
local cacheTypes={}
local function readWorld()
 cacheTypes={}
 requests={}; kinds={}; if not active() or db.world==false or not AZS_GetWorldAnchors then return end
 local cursor
 for page=1,8 do
  local ok,r=pcall(AZS_GetWorldAnchors,{kinds={"cache","elite","guardian","boss","finalBoss"}},cursor,256)
  if not ok or not r then break end
  for _,e in ipairs(r.entries or {}) do
   if e.anchorId and (e.kind=="cache" or (db.plates==false and e.state=="alive")) and table.getn(requests)<256 then
    local chest=e.kind=="cache"; local boss=e.kind=="boss" or e.kind=="finalBoss"
    table.insert(requests,{anchorId=e.anchorId,attachment=chest and "position" or "overhead",offset={x=0,y=0,z=chest and 1.8 or .4}})
    cacheTypes[#requests]=chest and e.cacheKind or nil
    table.insert(kinds,chest and "Chest" or (boss and "Boss" or "Elite"))
   end
  end
  if not r.hasMore or not r.nextCursor then break end; cursor=r.nextCursor
 end
end
local function drawWorld()
 if not db or phase~="playing" or db.world==false or not AZS_ProjectWorldAnchors or table.getn(requests)==0 then hide(world,1); return end
 local ok,r=pcall(AZS_ProjectWorldAnchors,requests); local n=0
 if ok and r then
  local ratio=WorldFrame:GetEffectiveScale()/UIParent:GetEffectiveScale()
  for i,e in ipairs(r.entries or {}) do
   if e.state=="onScreen" and e.x and e.y and kinds[i] and (kinds[i]=="Chest" or db.plates==false) then
    n=n+1; local f=icon(world,n,UIParent,2); local size=kinds[i]=="Boss" and 27 or 20
    f:SetWidth(size); f:SetHeight(size); f.tex:SetTexture(ART..kinds[i]..".tga")
    local special=cacheTypes[i]=="boss" or cacheTypes[i]=="cursed"
    if f.tex.SetDesaturated then f.tex:SetDesaturated(special) end
    if cacheTypes[i]=="boss" then f.tex:SetVertexColor(.25,.62,1)
    elseif cacheTypes[i]=="cursed" then f.tex:SetVertexColor(.72,.35,1)
    else f.tex:SetVertexColor(1,1,1) end
    f:ClearAllPoints(); f:SetPoint("CENTER",UIParent,"BOTTOMLEFT",e.x*ratio,e.y*ratio); f:Show()
   end
  end
 end
 hide(world,n+1)
end
local function readLairs()
 lairs={}; if not active() or not AZS_GetLairs then durations={}; return end
 local rt=AZS_GetRunTime and AZS_GetRunTime(); if rt and lastRunTime and rt<lastRunTime then durations={} end; lastRunTime=rt
 local since=phase=="playing" and AZS_LAIRS_UPDATED and math.max(0,GetTime()-AZS_LAIRS_UPDATED) or 0
 for i,l in ipairs(AZS_GetLairs() or {}) do
  local id=field(l,"index",1) or i; local state=field(l,"state",2); local ready=state and state~="empty" or (not state and l.active and true or false)
  local raw=tonumber(field(l,"left",5)); local left=not ready and raw and raw>=0 and math.max(0,raw-since) or nil
  if ready then durations[id]=nil elseif left then durations[id]=math.max(durations[id] or 0,raw,1) end
  table.insert(lairs,{id=id,name=(field(l,"name",3) and field(l,"name",3)~="" and field(l,"name",3)) or "Guardian Respawn",ready=ready,left=left,total=durations[id],mx=l.mx,my=l.my,x=tonumber(field(l,"x",6)),y=tonumber(field(l,"y",7))})
 end
end
local function status(l) if l.ready then return "READY" elseif l.left and l.left<=0 then return "SOON" else return clock(l.left) end end
local function updateStats()
 if not active() or db.stats==false then stats:Hide(); return end
 for i=1,table.getn(labels) do local v=AZS_STATS and tonumber(AZS_STATS[labels[i][2]]); if v then if i==1 then v=1-v elseif i==3 or i==5 then v=v-1 end; values[i]:SetText(string.format("%.1f%%",v*100)) else values[i]:SetText("--") end end; updateOdds(); stats:Show()
end
local function updateBars()
 if not active() or db.bars==false then bars:Hide(); return end
 local run=type(AZS_RUN)=="table" and AZS_RUN or {}
 local mode=run.nbm
 local charge=tonumber(run.rift)
 local bossName=run.nbn
 if type(bossName)~="string" or bossName=="" then bossName="Next Boss" end
 local bossRow=mode=="rift" and charge~=nil and run.nbs~="up" and run.nbs~="none"
 table.sort(lairs,function(a,b) local x=a.ready and -1 or a.left or 999999; local y=b.ready and -1 or b.left or 999999; if x==y then return tostring(a.id)<tostring(b.id) end return x<y end)
 local function row(i,name,value,fraction)
  local f=rows[i]
  if not f then
   f=CreateFrame("StatusBar",nil,bars); f:SetSize(188,17); f:SetStatusBarTexture(ART.."Gloss.tga"); f:SetMinMaxValues(0,1); f:SetPoint("TOPLEFT",bars,"TOPLEFT",22,-21-(i-1)*19)
   f.track=f:CreateTexture(nil,"BACKGROUND"); f.track:SetAllPoints(f); f.track:SetTexture(FLAT); f.track:SetVertexColor(.065,.065,.065)
   f.line=f:CreateTexture(nil,"BORDER"); f.line:SetPoint("TOPLEFT",f,"BOTTOMLEFT",0,0); f.line:SetSize(188,1); f.line:SetTexture(FLAT); f.line:SetVertexColor(.23,.23,.23)
   f.pic=f:CreateTexture(nil,"ARTWORK"); f.pic:SetPoint("RIGHT",f,"LEFT",-1,0); f.pic:SetSize(17,17)
   f.name=text(f,11); f.name:SetPoint("LEFT",f,"LEFT",3,0); f.name:SetWidth(129); f.name:SetJustifyH("LEFT"); f.time=text(f,11); f.time:SetPoint("RIGHT",f,"RIGHT",-2,0); rows[i]=f
  end
  f.track:SetAlpha(db.barsOpacity/10); f.line:SetAlpha(db.barsOpacity/10)
  f.pic:SetTexture(ART..(bossRow and i==1 and "Boss.tga" or "Elite.tga"))
  f.name:SetText(name); f.time:SetText(value); f:SetValue(fraction); f:SetStatusBarColor(.62,.79,.38); f:Show()
 end
 local n=0
 if bossRow then
  n=n+1; charge=math.max(0,math.min(100,charge))
  row(n,bossName,string.format("%.0f%%",charge),charge/100)
 end
 for _,l in ipairs(lairs) do
  n=n+1
  row(n,l.name,status(l),l.ready and 1 or (l.left and l.total and math.min(1,l.left/l.total) or 0))
 end
 hide(rows,n+1); bars:SetHeight(38+19*n)
 if n>0 then bars:Show() else bars:Hide() end
end
local outdoor={[0]=466.67,400,333.33,266.67,200,133.33}; local indoor={[0]=300,240,180,120,80,50}
local function updateMap()
 local n=0; if not Minimap or not active() then hide(pins,1); return end
 local p=AZS_GetPlayerPosition and AZS_GetPlayerPosition(); local x=p and tonumber(p.x) or AZS_RUN and tonumber(AZS_RUN.px); local y=p and tonumber(p.y) or AZS_RUN and tonumber(AZS_RUN.py)
 local viewFn,offset=rawget(_G,"AZS_MinimapView"),rawget(_G,"AZS_MinimapOffset")
 local view=viewFn and viewFn()
 if (not x or not y) and not view then hide(pins,1); return end
 local z=Minimap:GetZoom() or 0; local inside=tonumber(GetCVar("minimapInsideZoom")); local outside=tonumber(GetCVar("minimapZoom")); local range=(inside~=outside and z==inside) and indoor or outdoor
 local w,h=Minimap:GetWidth(),Minimap:GetHeight(); local scale=w/(range[z] or range[0]); local square=LevelOfCertaintyUI.square
 local function put(cx,cy,l,source)
  local dx,dy
  if view and offset and source.mx and source.my then dx,dy=offset(source.mx,source.my,view) end
  if not dx and cx and cy and x and y then
   dx,dy=(y-cy)*scale,(cx-x)*scale
   if view and view.cos then dx,dy=dx*view.cos-dy*view.sin,dx*view.sin+dy*view.cos end
  end
  if not dx or not dy then return end
  local size=l and 12 or (db.chestSize or 8); local limit=math.min(w,h)/2-(l and 13 or size/2+3)
  local dist=square and math.max(math.abs(dx),math.abs(dy)) or math.sqrt(dx*dx+dy*dy)
  if dist>limit then return end
  n=n+1; local f=icon(pins,n,Minimap,4); f:SetWidth(size); f:SetHeight(size); f:ClearAllPoints(); f:SetPoint("CENTER",Minimap,"CENTER",dx,dy)
  f.tex:SetTexture(ART..(l and "Elite" or "Chest")..".tga"); f:SetAlpha(1)
  if not f.label then f.label=text(f,9); f.label:SetPoint("TOP",f,"BOTTOM",0,0) end
  if l then f.label:SetFont("Fonts\\FRIZQT__.TTF",l.ready and 7 or 9,"OUTLINE"); f.label:SetText(status(l)); f.label:Show(); if l.ready then f.label:SetTextColor(.5,1,.5) else f.label:SetTextColor(1,.8,.4) end else f.label:Hide() end; f:Show()
 end
 if db.chests~=false then for _,c in ipairs(AZS_CHESTS or {}) do put(tonumber(c.x),tonumber(c.y),nil,c) end end
 if db.map~=false then for _,l in ipairs(lairs) do put(l.x,l.y,l,l) end end
 hide(pins,n+1)
end
-- Standalone minimap size selector, using the existing saved setting.
local sizeButton, sizeMenu
local function setChestSize(v)
 db.chestSize=math.max(1,math.min(15,math.floor(v+.5))); updateMap()
end
local function initSizeButton()
 if sizeButton or not Minimap or not db then return end
 local b=CreateFrame("Button",nil,Minimap); sizeButton=b
 b:SetWidth(25); b:SetHeight(25); b:SetPoint("TOPRIGHT",Minimap,"TOPRIGHT",-4,-4)
 b:SetFrameLevel(Minimap:GetFrameLevel()+8)
 local dragging, suppressClick
 local function placeButton()
  local a=tonumber(db.chestButtonAngle) or -19
  local rad=a*math.pi/180
  local x,y=math.cos(rad),math.sin(rad)
  local w,h=Minimap:GetWidth()/2,Minimap:GetHeight()/2
  if LevelOfCertaintyUI.square then
   local k=math.max(math.abs(x),math.abs(y)); x,y=x/k,y/k
  end
  b:ClearAllPoints(); b:SetPoint("CENTER",Minimap,"CENTER",x*w,y*h)
 end
 local function dragUpdate()
  local mx,my=Minimap:GetCenter(); if not mx or not my then return end
  local cx,cy=GetCursorPosition(); local scale=Minimap:GetEffectiveScale()
  local x,y=cx/scale-mx,cy/scale-my
  if x==0 and y==0 then return end
  local a
  if x==0 then a=y>0 and 90 or -90
  else a=math.atan(y/x)*180/math.pi; if x<0 then a=a+180 end end
  db.chestButtonAngle=a; placeButton()
 end
 b:EnableMouse(true); b:RegisterForDrag("LeftButton"); b:RegisterForClicks("LeftButtonUp")
 LevelOfCertaintyUI.placeChest=placeButton
 placeButton()
 b:SetScript("OnMouseDown",function() suppressClick=nil end)
 b:SetScript("OnDragStart",function()
  dragging=true; suppressClick=true; if sizeMenu then sizeMenu:Hide() end
  dragUpdate(); b:SetScript("OnUpdate",dragUpdate)
 end)
 local function stopDrag()
  if not dragging then return end
  dragging=nil; b:SetScript("OnUpdate",nil)
 end
 b:SetScript("OnDragStop",stopDrag); b:SetScript("OnHide",stopDrag)

 b:SetNormalTexture(ART.."Orb.tga")
 b:SetScript("OnEnter",function() GameTooltip:SetOwner(b,"ANCHOR_LEFT"); GameTooltip:SetText("Chest marker size"); GameTooltip:Show() end)
 b:SetScript("OnLeave",function() GameTooltip:Hide() end)
 local art=b:CreateTexture(nil,"ARTWORK"); art:SetPoint("TOPLEFT",b,"TOPLEFT",3,-3); art:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",-3,3); art:SetTexture(ART.."Chest.tga")
 local m=CreateFrame("Frame",nil,UIParent); sizeMenu=m; m:SetFrameStrata("DIALOG"); m:SetWidth(126); m:SetHeight(292); m:SetPoint("TOPRIGHT",b,"BOTTOMLEFT",0,0); m:SetClampedToScreen(true)
 m:SetBackdrop({bgFile=FLAT,edgeFile=FLAT,edgeSize=1}); m:SetBackdropColor(.06,.06,.06,.97); m:SetBackdropBorderColor(.6,.5,.3,1); m:EnableMouse(true)
 local title=text(m,11); title:SetPoint("TOP",m,"TOP",0,-7); title:SetText("Chest icon size")
 local marks={}
 for i=1,15 do
  local v=i; local r=CreateFrame("Button",nil,m); r:SetWidth(116); r:SetHeight(17); r:SetPoint("TOPLEFT",m,"TOPLEFT",5,-25-(i-1)*17)
  local t=text(r,11); t:SetPoint("LEFT",r,"LEFT",22,0); t:SetText(tostring(i))
  local check=r:CreateTexture(nil,"OVERLAY"); check:SetWidth(14); check:SetHeight(14); check:SetPoint("LEFT",r,"LEFT",3,0); check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check"); marks[i]=check
  r:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
  r:SetScript("OnClick",function() setChestSize(v); m:Hide() end)
 end
 b:SetScript("OnClick",function()
  if dragging or suppressClick then return end
  if m:IsShown() then m:Hide(); return end
  for i=1,15 do if i==(db.chestSize or 8) then marks[i]:Show() else marks[i]:Hide() end end
  m:Show()
 end)
 m:Hide()
end
local driver=CreateFrame("Frame"); driver:RegisterEvent("VARIABLES_LOADED"); driver:RegisterEvent("PLAYER_ENTERING_WORLD"); driver:SetScript("OnEvent",function()
 if event=="VARIABLES_LOADED" then
  if not db then init() else
   if type(LevelOfCertaintyDB)~="table" then LevelOfCertaintyDB={} end; db=LevelOfCertaintyDB
   stats.ApplyLayout(); bars.ApplyLayout(); stats.ApplyLock(); bars.ApplyLock()
  end
 elseif db then stats.ApplyLayout(); bars.ApplyLayout() end
end)
local elapsed=0
local function tick()
 if not db then return end; initSizeButton(); phase=AZS_GetPhase and AZS_GetPhase(); readLairs(); readWorld(); updateStats(); updateBars(); updateMap()
 if not registered and AZS_RegisterWorldAnchorFrameHandler then local ok=pcall(AZS_RegisterWorldAnchorFrameHandler,drawWorld); registered=ok end
end
driver:SetScript("OnUpdate",function(_,dt) elapsed=elapsed+(dt or arg1 or 0); if elapsed>=.2 then elapsed=0; tick() end; if not registered then drawWorld() end end)
SLASH_SURVIVORLITE1="/loc"
SLASH_SURVIVORLITE2="/slite"
SlashCmdList["SURVIVORLITE"]=function(msg)
 if not db then say("Settings not loaded yet"); return end; msg=string.lower(msg or ""); local key,num
 if not key then local _,_,a,b=string.find(msg,"^(%S+)%s*(.*)$"); key,num=a,b end
 if key=="stats" or key=="bars" or key=="map" or key=="world" or key=="chests" then db[key]=db[key]==false; say(key..": "..(db[key] and "on" or "off"))
 elseif key=="odds" then db.odds=db.odds==false; updateOdds(); say(db.odds and "odds on" or "odds off")
 elseif key=="lock" then local v=not (stats.IsLocked() and bars.IsLocked()); db.statsLocked=v; db.barsLocked=v; stats.ApplyLock(); bars.ApplyLock(); say(v and "locked" or "unlocked")
 elseif key=="scale" and tonumber(num) then bars.ChangeScale(num)
 elseif key=="statsscale" and tonumber(num) then stats.ChangeScale(num)
 elseif key=="resetlayout" then db.statsLayout=nil; db.barsLayout=nil; db.statsPos=nil; db.barsPos=nil; db.statsScale=nil; db.barScale=nil; stats.ApplyLayout(); bars.ApplyLayout()
 elseif key=="size" and tonumber(num) then setChestSize(tonumber(num))
 elseif key=="status" then say("phase="..tostring(phase).." lairs="..table.getn(lairs).." anchors="..table.getn(requests).." stats="..tostring(AZS_STATS~=nil).." projection="..tostring(AZS_ProjectWorldAnchors~=nil))
 else say("/slite odds | stats | bars | map | world | chests | lock | scale 1 | statsscale 1 | resetlayout | size 8 | status") end
end

-- Self damage. The native run totals are read-only. Only Current uses a checkpoint.
local meter={pages={},views={},history={}}
local function compact(n)
 if n>=1000000 then return string.format("%.2fM",n/1000000) end
 if n>=10000 then return string.format("%.1fk",n/1000) end
 return string.format("%.0f",n)
end
local function release()
 if meter.cp and AZS_ReleaseMeterCheckpoint then AZS_ReleaseMeterCheckpoint(meter.cp) end
 meter.cp=nil
end
local function periodData(s)
 local elapsed=(s.totals.checkpointAverage or s.totals.periodAverage).elapsedSeconds
 local data={seconds=elapsed,amount=s.totals.displayAmount,rows={},byKey={}}
 local function rate(n) return elapsed>0 and n/elapsed or 0 end
 data.dps=rate(data.amount)
 for _,row in ipairs(s.rows) do
  local info=s.sources[row.sourceKey] or {}
  local item={key=row.sourceKey,name=info.name or row.sourceKey,damage=row.displayAmount,
   icon=info.icon and info.icon.path,spellIds=info.spellIds,dps=rate(row.displayAmount),share=row.share}
  data.rows[#data.rows+1]=item
  data.byKey[item.key]=item
 end
 return data
end
local function readDamage()
 if not AZS_GetMeterContext or not AZS_GetMeterSnapshot then return nil,"No meter API" end
 local c,err=AZS_GetMeterContext()
 if not c then return nil,err and err.code or "Waiting for run" end
 if meter.run~=c.runId or meter.epoch~=c.counterEpoch then
  release()
  meter.run,meter.epoch=c.runId,c.counterEpoch
  meter.history={}; meter.pages={}; meter.current=nil; meter.overall=nil
 end
 local q={apiVersion=1,runId=c.runId,metric="damage",scope="self",period="run",groupBy="source",windowSeconds=0}
 local all,e=AZS_GetMeterSnapshot(q)
 if not all then return nil,e and e.code or "Waiting for totals" end
 meter.overall=periodData(all)
 if not meter.cp then meter.current=meter.overall; return true end
 q.checkpointId=meter.cp
 local cur,why=AZS_GetMeterSnapshot(q)
 if not cur then
  local code=why and why.code or "Waiting for data"
  if string.find(code,"CHECKPOINT",1,true) then
   release(); say("Current checkpoint expired. Showing run totals."); meter.current=meter.overall
   return true
  end
  return nil,code
 end
 meter.current=periodData(cur)
 return true
end
local function resetCurrent()
 if not AZS_CreateMeterCheckpoint or not AZS_ReleaseMeterCheckpoint then say("Reset unavailable on this client."); return end
 local ok,why=readDamage()
 if not ok then say("Reset skipped: "..why); return end
 local cp,err=AZS_CreateMeterCheckpoint(meter.run)
 if not cp then say("Reset skipped: "..(err and err.code or "no checkpoint")); return end
 local h=meter.history
 h[#h+1]=meter.current
 if #h>20 then table.remove(h,1) end
 release(); meter.cp=cp.checkpointId; meter.pages.current=1
end
local function at(f,size,point,x,y,align,w)
 local l=text(f,size); l:SetPoint(point,f,"TOPLEFT",x,-y)
 l:SetJustifyH(align or "LEFT")
 if w then l:SetWidth(w); l:SetHeight(size+3) end
 return l
end
local repaint
local function toggleOverall()
 db.showOverall=not db.showOverall; repaint()
end
local function rect(f,layer,x,y,w,h,r,g,b,a)
 local t=f:CreateTexture(nil,layer); t:SetTexture(FLAT); t:SetSize(w,h)
 t:SetPoint("TOPLEFT",f,"TOPLEFT",x,-y); t:SetVertexColor(r,g,b,a or 1)
 return t
end
local function button(f,anchor,x,y,w,caption,tip,click)
 local b=CreateFrame("Button",nil,f); b:SetSize(w,16); b:SetPoint(anchor,f,anchor,x,y)
 b:RegisterForClicks("LeftButtonUp")
 local l=text(b,caption=="+" and 15 or 11); l:SetPoint("CENTER",b,"CENTER",0,0)
 l:SetText(caption); l:SetTextColor(1,.82,.22)
 b:SetScript("OnEnter",function()
  l:SetTextColor(1,1,1)
  GameTooltip:SetOwner(b,"ANCHOR_TOP"); GameTooltip:SetText(tip); GameTooltip:Show()
 end)
 b:SetScript("OnLeave",function() l:SetTextColor(1,.82,.22); GameTooltip:Hide() end)
 b:SetScript("OnClick",click)
 return b
end
opacityControl=function(v,key)
 local f=v.frame
 local setting=(v.panel and key or "damage"..key).."Opacity"
 local s=CreateFrame("Frame",nil,f)
 s:SetWidth(28); s:EnableMouse(true); s:EnableMouseWheel(true); s:SetFrameLevel(f:GetFrameLevel()+7)
 -- Inherit the panel's scale and attach both ends, including during a resize.
 local function attach()
  s:ClearAllPoints()
  local left=f:GetLeft()
  if left and left<30 then
   s:SetPoint("TOPLEFT",f,"TOPRIGHT",2,0); s:SetPoint("BOTTOMLEFT",f,"BOTTOMRIGHT",2,0)
  else
   s:SetPoint("TOPRIGHT",f,"TOPLEFT",-2,0); s:SetPoint("BOTTOMRIGHT",f,"BOTTOMLEFT",-2,0)
  end
 end
 local bg=rect(s,"BACKGROUND",0,0,28,1,.025,.025,.025,.95)
 bg:ClearAllPoints(); bg:SetAllPoints(s)
 local top=text(s,9); top:SetPoint("TOP",s,"TOP",0,-2); top:SetText("100%")
 local bottom=text(s,9); bottom:SetPoint("BOTTOM",s,"BOTTOM",0,2); bottom:SetText("10%")
 local rail=rect(s,"BORDER",13,16,2,1,.62,.49,.21)
 rail:SetPoint("BOTTOMLEFT",s,"BOTTOMLEFT",13,16)
 local ticks={}
 for i=1,10 do ticks[i]=rect(s,"ARTWORK",9,0,10,1,.92,.72,.28) end
 local thumb=rect(s,"OVERLAY",6,0,16,6,1,.81,.19)
 local function position()
  local step=((s:GetHeight() or 184)-32)/9
  for i,t in ipairs(ticks) do
   t:ClearAllPoints(); t:SetPoint("CENTER",s,"BOTTOM",0,16+(i-1)*step)
  end
  thumb:ClearAllPoints(); thumb:SetPoint("CENTER",s,"BOTTOM",0,16+(db[setting]-1)*step)
 end
 local function set(n)
  db[setting]=math.max(1,math.min(10,math.floor(n+.5)))
  local a=db[setting]/10
  if v.panel then
   f:SetBackdropColor(.025,.025,.025,a)
   f:SetBackdropBorderColor(0,0,0,0)
   if key=="bars" then for _,row in ipairs(rows) do row.track:SetAlpha(a); row.line:SetAlpha(a) end end
  else v.back:SetAlpha(a) end
  position()
 end
 local dragging=false
 local function pointer()
  local _,y=GetCursorPosition()
  local bottomY=s:GetBottom()
  if not bottomY then return end
  local q=(y/s:GetEffectiveScale()-bottomY-16)/math.max(1,s:GetHeight()-32)
  set(1+9*q)
 end
 s:SetScript("OnMouseDown",function(_,b) if (b or arg1)=="LeftButton" then dragging=true; pointer() end end)
 s:SetScript("OnMouseUp",function() dragging=false end)
 s:SetScript("OnHide",function() dragging=false end)
 s:SetScript("OnUpdate",function() if dragging then pointer() end end)
 s:SetScript("OnMouseWheel",function(_,delta) set(db[setting]+(delta or arg1 or 0)) end)
 s:SetScript("OnSizeChanged",function() if db[setting] then position() end end)
 s:Hide(); attach(); set(tonumber(db[setting]) or (v.panel and 8 or 10))
 v.slider=s
 v.plus=button(f,"TOPLEFT",1,0,17,"+","Background opacity",function()
  if s:IsShown() then s:Hide() else attach(); s:Show(); position() end
 end)
end
local ROWS,WIDTH,HEIGHT=8,284,184
local function createView(key)
 local overall=key=="overall"
 local f=panel("damage"..key,"",overall and -300 or 300,-110,WIDTH,HEIGHT,"meter")
 local v={frame=f,rows={}}
 v.back=rect(f,"BACKGROUND",0,0,WIDTH,HEIGHT,0,0,0)
 opacityControl(v,key)
 if not overall then
  v.reset=button(f,"TOP",0,0,58,"Reset","Reset current damage and time",function() resetCurrent(); repaint() end)
  v.toggle=button(f,"BOTTOMLEFT",1,0,18,"","Show or hide overall damage",toggleOverall)
  v.chart={}
  for i,h in ipairs({5,11,8}) do v.chart[i]=rect(v.toggle,"ARTWORK",i*4-1,14-h,3,h,1,.8,.2) end
 end
 for i=1,ROWS do
  local y=17+(i-1)*19
  local t=rect(f,"BORDER",22,y,WIDTH-26,17,.62,.79,.38)
  t:SetTexture(ART.."Gloss.tga")
  local pic=f:CreateTexture(nil,"ARTWORK"); pic:SetSize(17,17); pic:SetPoint("TOPLEFT",f,"TOPLEFT",4,-y)
  pic:SetTexCoord(.07,.93,.07,.93)
  local r={bar=t,pic=pic,line=rect(f,"BORDER",22,y+17,WIDTH-26,1,.23,.23,.23,.7)}
  r.name=at(f,11,"TOPLEFT",25,y+2,"LEFT",102)
  r.damage=at(f,10,"TOPRIGHT",182,y+2,"RIGHT",54)
  r.rate=at(f,10,"TOP",215,y+2,"CENTER",63)
  r.share=at(f,10,"TOPRIGHT",WIDTH-6,y+2,"RIGHT",33)
  v.rows[i]=r
 end
 v.footer=at(f,10,"TOPLEFT",23,HEIGHT-15,"CENTER",WIDTH-46)
 v.footer:SetTextColor(.85,.85,.85)
 f:EnableMouseWheel(true)
 f:SetScript("OnMouseWheel",function(_,delta)
  local n=delta or arg1 or 0
  meter.pages[key]=(meter.pages[key] or 1)-n; repaint()
 end)
 meter.views[key]=v
 return v
end
local function render(key,data,err)
 local v=meter.views[key] or createView(key)
 local list=data and data.rows or {}
 local start=math.max(1,math.min(#list-ROWS+1,meter.pages[key] or 1))
 meter.pages[key]=start
 if v.chart then
  for _,t in ipairs(v.chart) do
   if db.showOverall then t:SetVertexColor(1,.8,.16) else t:SetVertexColor(.65,.65,.65) end
  end
 end
 for i,r in ipairs(v.rows) do
  local d=list[start+i-1]
  if d then
   r.bar:SetWidth(math.max(1,(WIDTH-26)*d.damage/list[1].damage)); r.bar:Show(); r.line:Show()
   r.pic:SetTexture(d.icon or "Interface\\Icons\\INV_Misc_QuestionMark"); r.pic:Show()
   r.name:SetText(d.name)
   r.damage:SetText(compact(d.damage))
   r.rate:SetText("("..compact(d.dps)..")")
   r.share:SetText(string.format("%.0f%%",d.share*100))
  else
   r.bar:Hide(); r.pic:Hide(); r.line:Hide(); r.name:SetText(""); r.damage:SetText(""); r.rate:SetText(""); r.share:SetText("")
  end
 end
 v.footer:SetText(err or (data and (clock(data.seconds).."    "..compact(data.amount).." damage    "..compact(data.dps).." DPS") or "Waiting for data"))
 v.frame:Show()
end
repaint=function()
 if not db then return end
 local ph=AZS_GetPhase and AZS_GetPhase()
 if not ph or ph=="ready" or ph=="none" then
  for _,v in pairs(meter.views) do v.frame:Hide() end
  return
 end
 local ok,err=readDamage()
 if db.showCurrent~=false then render("current",ok and meter.current,err)
 elseif meter.views.current then meter.views.current.frame:Hide() end
 if db.showOverall then render("overall",meter.overall,err)
 elseif meter.views.overall then meter.views.overall.frame:Hide() end
end
local pulse,delay=CreateFrame("Frame"),0
pulse:SetScript("OnUpdate",function(_,dt)
 delay=delay+(dt or arg1 or 0)
 if delay>=.5 then delay=0; repaint() end
end)
SLASH_LOCDPS1="/locdps"
SlashCmdList.LOCDPS=function(msg)
 if not db then return end
 msg=string.lower(msg or "")
 if msg=="reset" then resetCurrent()
 elseif msg=="overall" then toggleOverall(); return
 elseif msg=="current" then db.showCurrent=db.showCurrent==false
 elseif msg=="layout" then
  for _,k in ipairs({"damagecurrent","damageoverall"}) do db[k.."Layout"]=nil; db[k.."Scale"]=nil end
  for _,v in pairs(meter.views) do v.frame.ApplyLayout() end
 elseif msg=="status" then
  local ok,err=readDamage()
  say(ok and ("Current "..clock(meter.current.seconds).." / "..meter.current.amount.."  Overall "..clock(meter.overall.seconds).." / "..meter.overall.amount) or err)
  return
 else say("/locdps current | overall | reset | layout | status"); return end
 repaint()
end

-- Interface shared only by this addon's optional displays.
_G.LevelOfCertaintyUI={panel=panel,text=text,compact=compact,meter=meter,refresh=readDamage}
