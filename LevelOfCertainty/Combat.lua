-- Read the hero's outgoing stream independently from damage checkpoints.
local ui=LevelOfCertaintyUI
local driver=CreateFrame("Frame")
local enabled,cursor,elapsed=false,nil,0
local saved,active,pool,pending,index={},{},{},{},{}
local side=-1
local modes={"CombatDamage","floatingCombatTextCombatDamage","CombatLogPeriodicSpells","floatingCombatTextCombatLogPeriodicSpells"}
local function native(hide)
 if not GetCVar or not SetCVar then return end
 for _,key in ipairs(modes) do
  local ok,value=pcall(GetCVar,key)
  if ok and hide and tostring(value)=="1" then
   if pcall(SetCVar,key,"0") then
    local read,current=pcall(GetCVar,key)
    if read and tostring(current)=="0" then saved[key]=value end
   end
  elseif saved[key] and not hide then
   if ok and tostring(value)=="0" then pcall(SetCVar,key,saved[key]) end
   saved[key]=nil
  end
 end
end
local function newLine()
 local f=CreateFrame("Frame",nil,UIParent)
 f:SetFrameStrata("LOW"); f:SetSize(1,1); f:EnableMouse(false)
 f.pic=f:CreateTexture(nil,"ARTWORK")
 f.label=ui.text(f,18)
 return f
end
local function recycle(i)
 local f=table.remove(active,i)
 f:Hide(); pool[#pool+1]=f
end
local function stop()
 if enabled then native(false) end
 enabled=false; cursor=nil; side=-1
 for i=#active,1,-1 do recycle(i) end
 pending,index={},{}
end
local function collect(e,now)
 if (e.kind~="damage" and e.kind~="summary") or not e.amount or e.amount<=0 then return end
 local k=e.meterSource or e.spellId or e.abilityName or "Attack"
 local g=index[k]
 if not g then
  g={key=k,time=now,n=0,amount=0}
  index[k]=g; pending[#pending+1]=g
 end
 g.amount=g.amount+e.amount
 g.n=g.n+(e.count or 1)
 g.crit=g.crit or e.critical
 g.spell=g.spell or e.spellId
 g.name=g.name or e.abilityName
end
local function emit(g)
 local f=table.remove(pool) or newLine()
 local data=ui.meter.overall
 local item=data and data.byKey[g.key]
 local path=item and item.icon
 if not path and g.spell then local _,icon=LevelOfCertaintySpellMetadata.Get(g.spell); path=icon end
 path=path or "Interface\\Icons\\Ability_MeleeDamage"
 if not string.find(path,"\\",1,true) then path="Interface\\Icons\\"..path end
 f.pic:SetTexture(path)
 local size=g.crit and 27 or 22
 f.label:SetFont("Fonts\\FRIZQT__.TTF",size,"OUTLINE")
 f.label:SetTextColor(1,g.crit and .84 or 1,g.crit and .12 or 1)
 local amount=tostring(math.floor(g.amount+.5)):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
 f.label:SetText(amount..(g.n>1 and " |cffffeac0("..g.n.." hits)|r" or ""))
 f.age=0; f.side=side; side=-side
 f.label:ClearAllPoints(); f.pic:ClearAllPoints()
 f.pic:SetSize(size,size)
 if f.side<0 then f.label:SetPoint("RIGHT",f,"CENTER")
 else f.label:SetPoint("LEFT",f,"CENTER",size+4,0) end
 f.pic:SetPoint("RIGHT",f.label,"LEFT",-4,0)
 f:Show(); active[#active+1]=f
end
local function position(f,db,t,sign)
 local scale=(db.textSize or 75)/100
 local offset=121+(db.textDistance or 0)
 local progress=db.textDown and 1-t or t
 local y=(db.textHeight or 0)-62+222*progress
 f:SetScale(scale)
 f:ClearAllPoints()
 f:SetPoint("CENTER",UIParent,"CENTER",sign*(offset+20*math.sin(math.pi*t))/scale,y/scale)
 f:SetAlpha(math.min(1,(1-t)*4))
end
local function animate(dt,db)
 local scale=(db.textSize or 75)/100
 dt=dt*(db.textSpeed or 100)/100
 local left,right=-1,-1
 for i=#active,1,-1 do
  local f=active[i]
  local prev=f.side<0 and left or right
  f.age=math.max(f.age+dt,prev+.23*scale)
  local t=f.age/1.65
  if t>=1 then recycle(i)
  else
   if f.side<0 then left=f.age else right=f.age end
   position(f,db,t,f.side)
  end
 end
end
local function poll(now)
 for page=1,2 do
  local ok,p=pcall(AZS_GetCombatTextEvents,cursor,256)
  if not ok or not p or not p.events or not p.cursor then return false end
  cursor=p.cursor
  for _,e in ipairs(p.events) do collect(e,now) end
  if not p.hasMore then break end
 end
 return true
end
-- Samples never enter the event stream or either damage total.
local samples={}
local sampleAge=0
local function preview(db,dt)
 if not ui.preview or #active>0 or #pending>0 then
  sampleAge=0
  for _,f in ipairs(samples) do f:Hide() end
  return
 end
 sampleAge=(sampleAge+dt*(db.textSpeed or 100)/100)%1.65
 for i=1,2 do
  local f=samples[i]
  if not f then
   f=newLine(); samples[i]=f
   f.pic:SetSize(22,22)
   f.pic:SetTexture("Interface\\Icons\\"..(i==1 and "Ability_Hunter_AimedShot" or "Ability_Hunter_MultiShot"))
   f.label:SetFont("Fonts\\FRIZQT__.TTF",i==1 and 22 or 27,"OUTLINE")
   f.label:SetTextColor(1,i==1 and 1 or .84,i==1 and 1 or .12)
   f.label:SetText(i==1 and "824" or "3,842")
   if i==1 then f.label:SetPoint("RIGHT",f,"CENTER")
   else f.label:SetPoint("LEFT",f,"CENTER",26,0) end
   f.pic:SetPoint("RIGHT",f.label,"LEFT",-4,0)
  end
  position(f,db,sampleAge/1.65,i==1 and -1 or 1)
  f:Show()
 end
end
local function update(_,dt)
 dt=dt or arg1 or 0
 local db=LevelOfCertaintyDB
 if not db then return end
 if ui.preview or (samples[1] and samples[1]:IsShown()) then preview(db,dt) end
 elapsed=elapsed+dt
 if elapsed>=.04 then
  elapsed=0
  local ph=AZS_GetPhase and AZS_GetPhase()
  if db.combatText==false or not AZS_GetCombatTextEvents or (ph~="playing" and ph~="paused" and ph~="choosing") then
   if enabled then stop() end
   return
  end
  local now=GetTime()
  if not poll(now) then stop(); return end
  if not enabled then enabled=true; native(true) end
  -- Alternate only after merging. Limit simultaneous new lines during bursts.
  for i=1,2 do
   local g=pending[1]
   if not g or now-g.time<.12 then break end
   table.remove(pending,1); index[g.key]=nil
   emit(g)
  end
 end
 if enabled then animate(dt,db) end
end
driver:SetScript("OnUpdate",update)
driver:RegisterEvent("PLAYER_LOGOUT")
driver:SetScript("OnEvent",function() driver:Hide(); stop() end)
SLASH_LOCTEXT1="/loctext"
SlashCmdList.LOCTEXT=function(msg)
 local db=LevelOfCertaintyDB
 if not db then return end
 if msg=="off" then db.combatText=false; stop()
 elseif msg=="on" then db.combatText=true
 elseif msg=="reset" then db.textSize=75; db.textDistance=0; db.textHeight=0; db.textSpeed=100; db.textDown=false; if ui.refreshText then ui.refreshText() end
 elseif msg=="status" then
  local keys={}
  for k in pairs(saved) do keys[#keys+1]=k end
  DEFAULT_CHAT_FRAME:AddMessage("LOC combat feed "..(enabled and "active" or "idle").." | native switches changed: "..(#keys>0 and table.concat(keys,", ") or "none"))
 elseif ui.toggleText then ui.toggleText() end
end
