local ui=LevelOfCertaintyUI
local art="Interface\\AddOns\\LevelOfCertainty\\Art\\"
local frames={}
local function label(f,size,p,x,y)
 local t=ui.text(f,size); t:SetPoint("CENTER",f,p,x,y); return t
end
local function tex(f,layer,w,h,x,y)
 local t=f:CreateTexture(nil,layer); t:SetSize(w,h); t:SetPoint("LEFT",f,"LEFT",x,y); return t
end
local function bar(f,x,y,w,h)
 local bg=tex(f,"BACKGROUND",w+2,h+2,x-1,y); bg:SetTexture("Interface\\ChatFrame\\ChatFrameBackground"); bg:SetVertexColor(0,0,0,.92)
 local fill=tex(f,"ARTWORK",w,h,x,y); fill:SetTexture(art.."Gloss.tga")
 local l=label(f,h>12 and 11 or 9,"LEFT",x+w/2,y)
 return function(a,b,r,g,blue,health,small)
  a,b=tonumber(a) or 0,tonumber(b) or 0
  local q=b>0 and math.min(1,math.max(0,a/b)) or 0
  fill:SetVertexColor(r,g,blue)
  if q>0 then fill:SetWidth(w*q); fill:Show() else fill:Hide() end
  if b<=0 then l:SetText(""); bg:Hide(); return end
  bg:Show()
  local s=ui.compact(a)
  if health then
   s=s.." / "..ui.compact(b)
   if not small then s=s..string.format(" (%.0f%%)",q*100) end
  end
  l:SetText(s)
 end
end
local function build(id,reverse,small,x,y)
 local w=small and 148 or 204
 local f=ui.panel(id,"",x,y,w,42,reverse and "left" or "right")
 local px=reverse and w-42 or 0
 local bx=reverse and 0 or 44
 local v={f=f,small=small,bx=bx,icons={},gear={}}
 frames[id]=v
 local back=tex(f,"BACKGROUND",38,38,px+2,0)
 back:SetTexture("Interface\\ChatFrame\\ChatFrameBackground"); back:SetVertexColor(.04,.04,.05,.97)
 v.face=tex(f,"ARTWORK",36,36,px+3,0)
 local xp=id=="player"
 v.hp=bar(f,bx,xp and 7 or 0,w-44,xp and 22 or 36)
 if xp then v.xp=bar(f,bx,-12,w-44,11) end
 v.name=label(f,small and 10 or 11,"LEFT",id=="player" and 21 or bx+(w-44)/2,29)
 v.name:SetTextColor(1,.82,.22); v.name:SetSize(id=="player" and 82 or w-44,14)
 if id=="player" then
  v.level=label(f,11,"LEFT",21,-17); v.level:SetTextColor(1,.82,.18)
  f:SetScript("OnEnter",function()
   GameTooltip:SetOwner(f,"ANCHOR_TOP"); GameTooltip:SetText(v.xpText or "XP"); GameTooltip:Show()
  end)
  f:SetScript("OnLeave",function() GameTooltip:Hide() end)
 end
 return v
end
local function icon(v,pool,i,path,gear)
 if not path or path=="" then return end
 if not string.find(path,"\\",1,true) then path="Interface\\Icons\\"..path end
 local t=pool[i]
 if not t then
  local size=gear and 13 or 13
  t=tex(v.f,"ARTWORK",size,size,v.bx+(gear and 14 or 0)+(i-1)*(size+1),gear and 29 or -29)
  pool[i]=t
 end
 t:SetTexture(path); t:Show()
end
local function draw(id,u,boss,reverse,small,x,y)
 local v=frames[id] or build(id,reverse,small,x,y)
 local player=id=="player"
 local r=AZS_RUN or {}
 v.name:SetText(boss and boss.name or UnitName(u) or "")
 local hp,maxhp
 if boss then hp,maxhp=boss.hp,boss.hpm
 elseif player and tonumber(r.hpm) and tonumber(r.hpm)>0 then hp,maxhp=r.hp,r.hpm
 else hp,maxhp=UnitHealth(u),UnitHealthMax(u) end
 v.hp(hp,maxhp,reverse and 1 or .18,reverse and .16 or .91,.2,true,small)
 if boss then
  v.face:SetTexture("Interface\\Icons\\Ability_Creature_Cursed_02")
 else
  if reverse and SetPortraitTexture then SetPortraitTexture(v.face,u)
  else
   local _,class=UnitClass(u)
   local coords=CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]
   if coords then v.face:SetTexture("Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes"); v.face:SetTexCoord(unpack(coords))
   elseif SetPortraitTexture then SetPortraitTexture(v.face,u) end
  end
 end
 if player then
  local cur,cap=tonumber(r.xp) or UnitXP(u),tonumber(r.xpn) or UnitXPMax(u)
  local frac=cap and cap>0 and math.min(1,math.max(0,(cur or 0)/cap)) or 0
  v.xp(cur,cap,.53,.30,.96,true,false)
  v.level:SetText(r.lvl or UnitLevel(u))
  v.xpText=string.format("XP  %d / %d  (%.1f%%)",cur or 0,cap or 0,frac*100)
  local count=0
  for _,g in ipairs(rawget(_G,"AZS_GEAR") or {}) do
   if (g.slot=="ring" or g.slot=="trinket" or g.slot=="amulet") and g.icon and g.icon~="" then
    count=count+1
    icon(v,v.gear,count,g.icon,true)
   end
  end
  for i=count+1,#v.gear do v.gear[i]:Hide() end
 end
 for _,t in ipairs(v.icons) do t:Hide() end
 local n=0
 local function aura(path)
  if path and path~="" and n<(small and 7 or 11) then n=n+1; icon(v,v.icons,n,path) end
 end
 if boss then for _,d in ipairs(boss.debuffs or {}) do aura(d.icon) end
 else
  if player then for _,b in ipairs(AZS_PLAYER_BUFFS or {}) do aura(b.icon) end end
  for _,filter in ipairs({"HARMFUL","HELPFUL"}) do
   if UnitAura then for j=1,11 do
    local name,_,path=UnitAura(u,j,filter); if not name then break end; aura(path)
   end end
  end
 end
 v.used=true; v.f:Show()
end
local function bossPosition(v,i)
 local db=LevelOfCertaintyDB
 if v.defaultAnchored or db["boss"..i.."Layout"] or db["boss"..i.."Pos"] then return end
 local target=frames.target and frames.target.f
 if target then
  v.defaultAnchored=true
  v.f:ClearAllPoints()
  v.f:SetPoint("TOPRIGHT",target,"BOTTOMRIGHT",0,-32-(i-1)*78)
 end
end
local function paint()
 for _,v in pairs(frames) do v.used=false end
 local phase=AZS_GetPhase and AZS_GetPhase()
 if LevelOfCertaintyDB.unitFrames~=false and (phase=="playing" or phase=="choosing" or phase=="paused") then
  draw("player","player",nil,false,false,-150,-196)
  if UnitExists("target") and (not UnitCanAttack or UnitCanAttack("player","target")) then draw("target","target",nil,true,false,150,-196) end
  for i=1,4 do local unit="party"..i; if UnitExists(unit) then draw(unit,unit,nil,false,true,-450,230-i*80) end end
  local target=frames.target
  if target and not target.used and not target.f.IsLocked() then
   draw("target",nil,{name="Target preview",hp=750,hpm=1000},true,false,150,-196)
  end
  local editing=target and target.used and not target.f.IsLocked()
  local live={}
  for i,b in ipairs(AZS_GetBosses and AZS_GetBosses() or {}) do
   if (tonumber(b.hp) or 0)>0 then
    draw("boss"..i,nil,b,true,false,150,-196-i*78); live[i]=true
   end
  end
  if editing and not live[1] then
   draw("boss1",nil,{name="Boss preview",hp=750,hpm=1000},true,false,150,-274)
  end
  for id,v in pairs(frames) do
   local i=tonumber(string.match(id,"^boss(%d+)$"))
   if i then
    v.f.locBossLive=live[i] or false
    local locked=v.f.IsLocked()
    if v.lastLocked~=locked then v.lastLocked=locked; v.f.ApplyLock() end
    if v.used then bossPosition(v,i) end
   end
  end
 end
 for _,v in pairs(frames) do if not v.used then v.f:Hide() end end
end
local timer=0
local driver=CreateFrame("Frame")
driver:SetScript("OnUpdate",function(_,dt)
 timer=timer+(dt or arg1 or 0)
 if timer>=.1 and LevelOfCertaintyDB then timer=0; paint() end
end)
SLASH_LOCFRAMES1="/locframes"
SlashCmdList.LOCFRAMES=function()
 if LevelOfCertaintyDB then LevelOfCertaintyDB.unitFrames=LevelOfCertaintyDB.unitFrames==false; paint() end
end
