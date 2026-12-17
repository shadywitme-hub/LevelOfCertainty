local ui=LevelOfCertaintyUI
local bar,gold,price,previous,previousCount,requested,requestTime
local active,racials={},{}
local icons="Interface\\Icons\\"
local function makeText(parent,anchor,x,y,n)
 local t=ui.text(parent,n); t:SetPoint(anchor,parent,anchor,x,y); t:SetTextColor(1,.82,.22); return t
end
local tooltipSlot
local function hideSpellTooltip(f)
 if tooltipSlot==f then
  tooltipSlot=nil
  if not GameTooltip.IsOwned or GameTooltip:IsOwned(f) then GameTooltip:Hide() end
 end
end
local function showSpellTooltip(f)
 local s=f.spellData
 if not s then return end
 local id=tonumber(s.spell)
 local name=id and GetSpellInfo(id)
 GameTooltip:SetOwner(f,"ANCHOR_TOP")
 local populated=false
 if id and GameTooltip.SetSpellByID then
  local ok=pcall(GameTooltip.SetSpellByID,GameTooltip,id)
  populated=ok and GameTooltip.NumLines and GameTooltip:NumLines()>0
 end
 if not populated then
  GameTooltip:SetText(name or s.name or tostring(s.key or "Ability"))
  local description=s.description or s.desc
  if not description and id and GetSpellDescription then
   local ok,value=pcall(GetSpellDescription,id)
   if ok then description=value end
  end
  if type(description)=="string" and description~="" then GameTooltip:AddLine(description,1,1,1,true) end
 end
 if s.rank then GameTooltip:AddLine("Run rank: "..tostring(s.rank),1,.82,.22) end
 tooltipSlot=f
 GameTooltip:Show()
end
local function slot(i,small)
 local f=CreateFrame("Frame",nil,bar)
 local size=small and 19 or 40
 f:SetSize(size,size)
 f:EnableMouse(true)
 f:SetScript("OnEnter",showSpellTooltip)
 f:SetScript("OnLeave",hideSpellTooltip)
 f:SetScript("OnHide",hideSpellTooltip)
 f:RegisterForDrag("LeftButton")
 f:SetScript("OnDragStart",function() hideSpellTooltip(f); local handler=bar:GetScript("OnDragStart"); if handler then handler(bar) end end)
 f:SetScript("OnDragStop",function() local handler=bar:GetScript("OnDragStop"); if handler then handler(bar) end end)
 f:SetPoint("TOPLEFT",bar,"TOPLEFT",small and (i-1)*21 or (i-1)*43,small and -(i-1)*21 or 0)
 local bg=f:CreateTexture(nil,"BACKGROUND"); bg:SetAllPoints(f); bg:SetTexture("Interface\\ChatFrame\\ChatFrameBackground"); bg:SetVertexColor(.03,.02,.02,1)
 f.pic=f:CreateTexture(nil,"ARTWORK"); f.pic:SetPoint("CENTER",f,"CENTER",0,0); f.pic:SetSize(size-2,size-2)
 f.pic:SetTexCoord(.07,.93,.07,.93)
 if not small then
  f.cd=CreateFrame("Cooldown",nil,f,"CooldownFrameTemplate"); f.cd:SetAllPoints(f); f.cd:EnableMouse(false)
  local overlay=CreateFrame("Frame",nil,f); overlay:SetAllPoints(f); overlay:SetFrameLevel(f:GetFrameLevel()+2); overlay:EnableMouse(false)
  f.rank=makeText(overlay,"TOPLEFT",1,-1,11)
  f.time=makeText(overlay,"CENTER",0,0,13); f.time:SetTextColor(1,1,1)
  f.border=f:CreateTexture(nil,"BACKGROUND"); f.border:SetAllPoints(f); f.border:SetTexture("Interface\\ChatFrame\\ChatFrameBackground"); f.border:SetVertexColor(1,.8,.21,1)
  f.plus=CreateFrame("Frame",nil,f); f.plus:SetSize(16,16); f.plus:SetPoint("TOPRIGHT",f,"TOPRIGHT",1,2)
  f.plus:SetFrameLevel(f:GetFrameLevel()+4); f.plus:EnableMouse(true)
  local sign=makeText(f.plus,"CENTER",0,0,19); sign:SetText("+"); sign:SetTextColor(1,.94,.18)
  sign:SetShadowColor(1,.48,0,1); sign:SetShadowOffset(1,-1)
  f.plus:SetScript("OnEnter",function()
   GameTooltip:SetOwner(f.plus,"ANCHOR_TOP"); GameTooltip:SetText("Suggested upgrade")
   for _,line in ipairs(f.reason or {}) do GameTooltip:AddLine(line,1,.9,.65,true) end
   GameTooltip:Show()
  end)
  f.plus:SetScript("OnLeave",function() GameTooltip:Hide() end); f.plus:Hide()
 end
 return f
end
local function start()
 bar=ui.panel("action","",0,-280,255,40,"action")
 for i=1,2 do
  local f=slot(i,true)
  f:ClearAllPoints(); f:SetPoint("TOPLEFT",bar,"TOPRIGHT",3,-(i-1)*21)
  f:Hide(); racials[i]=f
 end
 gold=makeText(bar,"TOP", -55,18,12); price=makeText(bar,"TOP",55,18,12)
 if AZS_SetOnTopOfScreens then AZS_SetOnTopOfScreens(bar,true) end
end
local function setPic(f,s)
 local old=f.spellData
 f.spellData=s
 if tooltipSlot==f and old and (old.spell~=s.spell or old.key~=s.key or old.rank~=s.rank) then showSpellTooltip(f) end
 local _,_,path=GetSpellInfo(tonumber(s.spell) or 0)
 path=path or s.icon or "INV_Misc_QuestionMark"
 if not string.find(path,"\\",1,true) then path=icons..path end
 if f.path~=path then f.pic:SetTexture(path); f.path=path end
 f:Show()
end
local function find(data,s)
 if not data then return end
 local r=data.byKey["ability:"..tostring(s.key)]
 if r then return r end
 for _,row in ipairs(data.rows) do
  for _,id in ipairs(row.spellIds or {}) do if tonumber(id)==tonumber(s.spell) then return row end end
 end
end
local function matchesGear(name,key)
 for _,list in ipairs({rawget(_G,"AZS_GEAR") or {},rawget(_G,"AZS_ARMOR") or {}}) do
  for _,g in ipairs(list) do
   local lines={g.name or "",g.text or "",g.implicit or "",g.affixes or ""}
   if (tonumber(g.setCount) or 0)>=2 then lines[#lines+1]=g.setTwo or "" end
   if (tonumber(g.setCount) or 0)>=4 then lines[#lines+1]=g.setFour or "" end
   if g.bonus==key or (name and name~="" and string.find(string.lower(table.concat(lines," ")),string.lower(name),1,true)) then return g.name or "Gear" end
  end
 end
end
-- Ranking heuristic, not simulated DPS. Read gear and stats only on a fresh hand.
local function recommend(hand,list)
 local ready=ui.refresh()
 local run=ready and ui.meter.overall
 local cur=ready and ui.meter.current
 local stats=AZS_RUNSTATS or {}
 local caps=AZS_GetStatCaps and AZS_GetStatCaps() or {}
 local boss=AZS_GetBosses and #(AZS_GetBosses() or {})>0
 local best,winner,reason
 for _,card in ipairs(hand.cards or {}) do
  for i,s in ipairs(list) do
   if tonumber(card.new)~=1 and ((card.key and card.key==s.key) or (card.spell and tonumber(card.spell)==tonumber(s.spell))) then
    local old,now=find(run,s),find(cur,s)
    local confidence=cur and math.min(1,cur.seconds/15) or 0
    local weight=.60*confidence
    local os=old and old.share or 0
    local cs=now and now.share or 0
    local base=1/math.max(1,#list)
    local recent=cur and cur.amount>0 and cs or os
    local share=old and (os*(1-weight)+recent*weight) or base
    if old and run.dps>0 and cur and cur.dps>0 then
     local normalized=((1-weight)*old.dps+weight*(now and now.dps or 0))/((1-weight)*run.dps+weight*cur.dps)
     share=(share+normalized)*.5
    end
    local gain,details=0,{}
    local rank=tonumber(card.rank) or ((tonumber(s.rank) or 0)+1)
    for code,n in string.gmatch(tostring(card.lines or ""), "(%a)(%d+):?%d*:?%d*") do
     local v=tonumber(n)/100
     if code=="d" or code=="m" then gain=gain+v; details[#details+1]="Damage +"..n.."%"
     elseif code=="c" then
      local cd=tonumber(s.cdmax) or 0
      if cd>0 and (not tonumber(caps.cdr) or not tonumber(stats.cdr) or tonumber(stats.cdr)<tonumber(caps.cdr)) then gain=gain+v/math.max(.1,1-v); details[#details+1]="Cooldown -"..n.."%" end
     elseif code=="t" then gain=gain+(boss and .025 or .18)*tonumber(n); details[#details+1]="Extra targets +"..n
     elseif code=="a" then gain=gain+v*(boss and .05 or .35)
     elseif code=="u" then gain=gain+.4*v
     elseif code=="k" then
      local crit=tonumber(stats.crit) and tonumber(stats.crit)/100 or tonumber(AZS_STATS and AZS_STATS.crit) or 0
      local cap=(tonumber(caps.crit) or 100)/100
      gain=gain+math.min(v,math.max(0,cap-crit))/(1+crit)
     end
    end
    local name=GetSpellInfo(tonumber(s.spell) or 0)
    local gear=matchesGear(name,s.key)
    local score=(.8*share+.2*base)*gain*(gear and 1.08 or 1)
    if not best or score>best then
     best,winner=score,i
     reason={tostring(name or s.key).."  -  Rank "..rank,
      string.format("Current %.1f%% / Overall %.1f%%",cs*100,os*100),
      string.format("DPS %.1f / %.1f",now and now.dps or 0,old and old.dps or 0),
      boss and "Boss active" or "Wave estimate"}
     for _,line in ipairs(details) do reason[#reason+1]=line end
     if gear then reason[#reason+1]="Gear match: "..gear end
     if not old or confidence<1 then reason[#reason+1]="Limited damage history" end
     if card.conv and card.conv~="" then reason[#reason+1]="Conversion not modeled" end
     if score==0 then reason[#reason+1]="No estimated gain. Card order breaks ties." end
    end
   end
  end
 end
 return winner,reason
end
local function paint()
 local r=AZS_RUN or {}
 local ph=AZS_GetPhase and AZS_GetPhase()
 if LevelOfCertaintyDB.actionBar==false or not (ph=="playing" or ph=="choosing" or ph=="paused") then
  if bar then bar:Hide() end
  previous=nil; requested=nil; return
 end
 if not bar then start() end
 local now=GetTime()
 local sig=tostring(r.lvl)..":"..tostring(#(AZS_SPELLS or {}))..":"..tostring(rawget(_G,"AZS_ZONE") and AZS_ZONE.run)
 if sig~=requested and AZS_RequestAbilities and (not requestTime or now-requestTime>=2) then
  requestTime,requested=now,sig; AZS_RequestAbilities()
 end
 -- Racial picks are independent of class spells and may arrive in either order.
 local top,bottom
 local known={}
 for _,s in ipairs(AZS_ABILITIES or {}) do
  if s.kind=="racial" then
   if s.passive then bottom=s else top=s end
  end
  if s.passive or s.kind=="racial" then
   local id=s.key or s.spell
   if id then known[id]=true end
  end
 end
 if top then setPic(racials[1],top) else racials[1]:Hide() end
 if bottom then setPic(racials[2],bottom) else racials[2]:Hide() end
 local list={}
 for _,s in ipairs(AZS_SPELLS or {}) do if not known[s.key or s.spell] then list[#list+1]=s end end
 local w=math.max(1,#list)*43-3
 if bar:GetWidth()~=w then bar:SetWidth(w) end
 local stamp=tonumber(rawget(_G,"AZS_SPELLS_AT")) or tonumber(AZS_SPELLS_UPDATED) or now
 for i,s in ipairs(list) do
  local f=active[i] or slot(i,false); active[i]=f
  setPic(f,s); f.rank:SetText(s.rank or "")
  local left=math.max(0,(tonumber(s.cd) or 0)-(now-stamp))
  local duration=tonumber(s.cdmax) or 0
  local finish=stamp+(tonumber(s.cd) or 0)
  if f.finish~=finish or f.duration~=duration then
   f.finish,f.duration=finish,duration
   if left>0 and duration>0 then f.cd:SetCooldown(finish-duration,duration) else f.cd:SetCooldown(0,0) end
  end
  if left>0 and duration>0 then f.cd:Show() else f.cd:Hide() end
  f.time:SetText(left>0 and string.format(left<10 and "%.1f" or "%.0f",left) or "")
  if left>0 then f.border:Hide() else f.border:Show() end
 end
 for i=#list+1,#active do active[i]:Hide() end
 gold:SetText("Gold "..tostring(r.gold or 0)); price:SetText("Chest "..tostring(r.cache or "--"))
 local poor=(tonumber(r.gold) or 0)<(tonumber(r.cache) or 0)
 price:SetTextColor(1,poor and .24 or .82,.18)
 local hand=rawget(_G,"AZS_CARDS")
 local window=rawget(_G,"AZSCardsFrame")
 if not hand or hand.kind~="spell" or (window and not window:IsShown()) or (not window and ph~="choosing") then hand=nil end
 if hand~=previous or previousCount~=#list then
  for _,f in ipairs(active) do f.plus:Hide() end
  if hand then
   local win,reason=recommend(hand,list)
   if win then active[win].reason=reason; active[win].plus:Show() end
  end
  previous,previousCount=hand,#list
 end
 if #list>0 then bar:Show() else bar:Hide() end
end
local timer=0
local driver=CreateFrame("Frame")
driver:SetScript("OnUpdate",function(_,dt)
 timer=timer+(dt or arg1 or 0)
 if timer>=.05 and LevelOfCertaintyDB then timer=0; paint() end
end)
SLASH_LOCACTION1="/locaction"
SlashCmdList.LOCACTION=function()
 if LevelOfCertaintyDB then LevelOfCertaintyDB.actionBar=LevelOfCertaintyDB.actionBar==false; paint() end
end
