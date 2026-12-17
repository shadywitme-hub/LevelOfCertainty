local ui=LevelOfCertaintyUI
local art="Interface\\AddOns\\LevelOfCertainty\\Art\\"
local flat="Interface\\ChatFrame\\ChatFrameBackground"
local driver=CreateFrame("Frame")
local db,map,edge,lock,grip,handle,button,menu,shapeButton
local originalMask,baseScale,drag,clockButton
local dimmed={}
local function buttonOn(parent,w,h,level)
 local b=CreateFrame("Button",nil,parent)
 b:SetSize(w,h); b:EnableMouse(true); b:SetFrameLevel(parent:GetFrameLevel()+level)
 return b
end
local function label(f,txt,x,y,size)
 local t=ui.text(f,size or 10); t:SetPoint("CENTER",f,"CENTER",x,y); t:SetText(txt); t:SetTextColor(1,.82,.29)
 return t
end
local function skin(f)
 f:SetBackdrop({bgFile=flat,edgeFile=flat,edgeSize=1})
 f:SetBackdropColor(.045,.04,.05,.97); f:SetBackdropBorderColor(.57,.45,.22,.85)
end
local function slider(key,title,y,lo,hi,default)
 local s=CreateFrame("Slider",nil,menu)
 s:SetOrientation("HORIZONTAL"); s:SetSize(176,13); s:SetPoint("TOP",menu,"TOP",0,y)
 s:SetMinMaxValues(lo,hi); s:SetValueStep(1); s:EnableMouse(true)
 local track=s:CreateTexture(nil,"BACKGROUND"); track:SetSize(176,3); track:SetPoint("CENTER"); track:SetTexture(flat); track:SetVertexColor(.65,.5,.21)
 local tick=s:CreateTexture(nil,"BORDER"); tick:SetSize(1,11); tick:SetPoint("CENTER"); tick:SetTexture(flat); tick:SetVertexColor(1,.85,.46)
 s:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
 local head=label(s,"",0,15,11)
 label(s,tostring(lo),-80,-13,9); label(s,(lo<0 and "+" or "")..hi,80,-13,9)
 label(s,tostring((hi+lo)/2),0,-13,9)
 local function change(n)
  n=math.max(lo,math.min(hi,math.floor(n+.5)))
  db[key]=n
  head:SetText(title.."  "..(lo<0 and string.format("%+d",n) or n.."%"))
 end
 s:SetScript("OnValueChanged",function(_,v) change(tonumber(v) or s:GetValue()) end)
 return function() local n=tonumber(db[key]) or default; change(n); s:SetValue(n) end
end
local function menus()
 menu=CreateFrame("Frame",nil,UIParent); menu:SetSize(208,308); menu:SetFrameStrata("DIALOG")
 menu:SetClampedToScreen(true); menu:EnableMouse(true); skin(menu); menu:Hide()
 local a=slider("textSize","Damage size",-28,50,150,75)
 local b=slider("textDistance","Distance",-78,-100,100,0)
 local height=slider("textHeight","Height",-128,-300,300,0)
 local speed=slider("textSpeed","Scroll speed",-178,50,200,100)
 local group=CreateFrame("Frame",nil,menu)
 group:SetSize(188,37); group:SetPoint("TOP",menu,"TOP",0,-205); skin(group)
 local up=buttonOn(group,87,25,2); up:SetPoint("LEFT",group,"LEFT",5,0)
 local down=buttonOn(group,87,25,2); down:SetPoint("RIGHT",group,"RIGHT",-5,0)
 skin(up); skin(down)
 local u=label(up,"Upwards",0,0,11)
 local v=label(down,"Downwards",0,0,11)
 local function selectDirection(isDown)
  db.textDown=isDown
  local function paint(b,t,selected)
   if selected then b:SetBackdropColor(.33,.22,.06,1); t:SetTextColor(1,.85,.25)
   else b:SetBackdropColor(.05,.05,.05,.9); t:SetTextColor(.77,.77,.77) end
  end
  paint(up,u,not isDown); paint(down,v,isDown)
 end
 up:SetScript("OnClick",function() selectDirection(false) end)
 down:SetScript("OnClick",function() selectDirection(true) end)
 ui.refreshText=function() a(); b(); height(); speed(); selectDirection(db.textDown==true) end
 ui.refreshText()
 label(menu,"Preview when idle",0,-103,9)
 local reset=buttonOn(menu,77,22,3); reset:SetPoint("BOTTOMLEFT",menu,"BOTTOMLEFT",10,8)
 skin(reset); label(reset,"Reset text",0,0)
 reset:SetScript("OnClick",function() SlashCmdList.LOCTEXT("reset") end)
 local shape=buttonOn(menu,102,22,3); shape:SetPoint("BOTTOMRIGHT",menu,"BOTTOMRIGHT",-10,8)
 skin(shape); shapeButton=label(shape,"",0,0)
 shape:SetScript("OnClick",function() SlashCmdList.LOCMAP(ui.square and "round" or "square") end)
 local close=buttonOn(menu,16,16,5); close:SetPoint("TOPRIGHT",menu,"TOPRIGHT",-2,-2); label(close,"x",0,0,13)
 close:SetScript("OnClick",function() menu:Hide() end)
 menu:SetScript("OnHide",function() ui.preview=false end)
 ui.toggleText=function()
  if menu:IsShown() then menu:Hide(); return end
  menu:ClearAllPoints()
  local left=map:GetLeft() or 0
  local p=left*map:GetEffectiveScale()/UIParent:GetEffectiveScale()>220 and "RIGHT" or "LEFT"
  menu:SetPoint(p,button,p=="RIGHT" and "LEFT" or "RIGHT",p=="RIGHT" and -5 or 5,0)
  menu:Show(); ui.preview=true
 end
end
local function dim(obj)
 if obj and obj.GetAlpha and obj.SetAlpha then
  if not dimmed[obj] then dimmed[obj]=obj:GetAlpha() end
  obj:SetAlpha(0)
 end
end
local function trim()
 if not ui.square then return end
 dim(rawget(_G,"MinimapBorder"))
 for _,region in ipairs({map:GetRegions()}) do
  local path=region.GetTexture and region:GetTexture()
  if type(path)=="string" and string.find(string.lower(path),"minimap-border",1,true) then dim(region) end
 end
 local status=rawget(_G,"AzerothSurvivorsMinimapStatusButton")
 if status then dim(status.Frame) end
end
-- Reborn uses the third result to clamp lair, rift and ping arrows.
-- Adjust only the distance to the rim, preserving the original coordinates.
local originalOffset,adapter
local function shapeOffset()
 if ui.square and not adapter then
  local base=rawget(_G,"AZS_MinimapOffset")
  if type(base)~="function" then return end
  originalOffset=base
  adapter=function(...)
   local x,y,r=base(...)
   if ui.square and x and y and r then
    local m=math.max(math.abs(x),math.abs(y))
    if m>0 then r=r*math.sqrt(x*x+y*y)/m end
   end
   return x,y,r
  end
  _G["AZS_MinimapOffset"]=adapter
 elseif not ui.square and adapter and rawget(_G,"AZS_MinimapOffset")==adapter then
  _G["AZS_MinimapOffset"]=originalOffset
  adapter=nil
 end
end
local function placeTextButton()
 local angle=math.rad(db.textButtonAngle or 19)
 local x,y=math.cos(angle),math.sin(angle)
 if ui.square then
  local m=math.max(math.abs(x),math.abs(y))
  x,y=x/m,y/m
 end
 button:ClearAllPoints()
 button:SetPoint("CENTER",map,"CENTER",x*map:GetWidth()/2,y*map:GetHeight()/2)
end
local function movableButton()
 local dragged=false
 local function follow()
  local mx,my=map:GetCenter()
  if not mx or not my then return end
  local x,y=GetCursorPosition()
  local scale=map:GetEffectiveScale()
  x,y=x/scale-mx,y/scale-my
  if x*x+y*y<4 then return end
  local a=x==0 and (y>0 and 90 or -90) or math.deg(math.atan(y/x))+(x<0 and 180 or 0)
  db.textButtonAngle=a
  placeTextButton()
 end
 button:RegisterForDrag("LeftButton"); button:RegisterForClicks("LeftButtonUp")
 button:SetScript("OnMouseDown",function() dragged=false end)
 button:SetScript("OnDragStart",function()
  dragged=true; menu:Hide(); follow(); button:SetScript("OnUpdate",follow)
 end)
 local function stop() button:SetScript("OnUpdate",nil) end
 button:SetScript("OnDragStop",stop); button:SetScript("OnHide",stop)
 button:SetScript("OnClick",function() if not dragged then ui.toggleText() end end)
end
local function applyShape()
 local square=not db.roundMap
 local path=square and art.."MapMask.tga" or originalMask
 ui.square=square and map.SetMaskTexture~=nil
 if map.SetMaskTexture and path and not pcall(map.SetMaskTexture,map,path) then ui.square=false end
 shapeOffset()
 if ui.square then edge:Show(); trim()
 else
  edge:Hide()
  for obj,alpha in pairs(dimmed) do obj:SetAlpha(alpha); dimmed[obj]=nil end
 end
 shapeButton:SetText(ui.square and "Use round map" or "Use square map")
 placeTextButton()
 if ui.placeChest then ui.placeChest() end
end
local function applyLock()
 local locked=db.mapLocked~=false
 lock:SetNormalTexture(art..(locked and "Locked.tga" or "Unlocked.tga"))
 if locked then handle:Hide(); grip:Hide(); drag=nil else handle:Show(); grip:Show() end
end
local function scaleRatio() return map:GetEffectiveScale()/UIParent:GetEffectiveScale() end
local function place(x,y)
 local r=scaleRatio()
 local w,h=UIParent:GetWidth(),UIParent:GetHeight()
 x=math.max(15,math.min(x,w-map:GetWidth()*r-16))
 y=math.min(h-15,math.max(y,map:GetHeight()*r+32))
 map:ClearAllPoints(); map:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",x/r,y/r)
 db.mapPoint={x=x,y=y}
end
local function begin(resize)
 if db.mapLocked~=false or not map:GetLeft() then return end
 local x,y=GetCursorPosition()
 local r=scaleRatio()
 drag={x=x,y=y,left=map:GetLeft()*r,top=map:GetTop()*r,scale=map:GetScale(),width=map:GetWidth()*r,resize=resize}
end
local function move()
 local x,y=GetCursorPosition()
 local dx,dy=(x-drag.x)/UIParent:GetEffectiveScale(),(y-drag.y)/UIParent:GetEffectiveScale()
 if drag.resize then
  db.mapZoom=math.max(.65,math.min(2,drag.scale/baseScale*(1+(dx-dy)/(2*drag.width))))
  map:SetScale(db.mapZoom*baseScale)
  place(drag.left,drag.top)
 else place(drag.left+dx,drag.top+dy) end
end
local function attachClock()
 local c=rawget(_G,"TimeManagerClockButton")
 if c and c~=clockButton then
  clockButton=c; c:ClearAllPoints(); c:SetPoint("TOP",map,"BOTTOM",0,-3)
 end
end
local function setup()
 map=Minimap; db=LevelOfCertaintyDB
 baseScale=map:GetScale()
 originalMask=map.GetMaskTexture and map:GetMaskTexture()
 if not originalMask or originalMask=="" then
  originalMask=rawget(_G,"AzerothSurvivorsMinimapStatusButton") and "Interface\\AddOns\\AzerothSurvivorsUI\\Assets\\minimap-mask-transparent.tga" or "Textures\\MinimapMask"
 end
 edge=map:CreateTexture(nil,"OVERLAY"); edge:SetAllPoints(map); edge:SetTexture(art.."MapEdge.tga")
 lock=buttonOn(map,15,15,12); lock:SetPoint("TOPLEFT",map,"TOPLEFT",0,0)
 lock:SetScript("OnClick",function() db.mapLocked=db.mapLocked==false; applyLock() end)
 grip=buttonOn(map,16,16,12); grip:SetPoint("BOTTOMRIGHT",map,"BOTTOMRIGHT",0,0); label(grip,"///",0,0)
 handle=buttonOn(map,map:GetWidth()-35,15,11); handle:SetPoint("TOP",map,"TOP",0,0)
 skin(handle); label(handle,"Move",0,0)
 handle:SetScript("OnMouseDown",function() begin(false) end)
 grip:SetScript("OnMouseDown",function() begin(true) end)
 local function finish() drag=nil end
 handle:SetScript("OnMouseUp",finish); grip:SetScript("OnMouseUp",finish)
 handle:SetScript("OnHide",finish); grip:SetScript("OnHide",finish)
 button=buttonOn(map,25,25,9); button:SetNormalTexture(art.."Orb.tga"); label(button,"123",0,0,9)
 button:SetScript("OnEnter",function() GameTooltip:SetOwner(button,"ANCHOR_LEFT"); GameTooltip:SetText("Damage text and minimap - drag to move"); GameTooltip:Show() end)
 button:SetScript("OnLeave",function() GameTooltip:Hide() end)
 menus(); movableButton()
 applyShape(); applyLock(); attachClock()
 if db.mapZoom then map:SetScale(baseScale*db.mapZoom) end
 if db.mapPoint then place(db.mapPoint.x,db.mapPoint.y) end
end
local wait=0
driver:SetScript("OnUpdate",function(_,dt)
 if drag then move() end
 wait=wait+(dt or arg1 or 0)
 if wait<.5 then return end
 wait=0
 if not map then
  if Minimap and LevelOfCertaintyDB then setup() end
 else attachClock(); trim(); shapeOffset() end
end)
SLASH_LOCMAP1="/locmap"
SlashCmdList.LOCMAP=function(cmd)
 if not map then return end
 if cmd=="square" or cmd=="round" then db.roundMap=cmd=="round"; applyShape()
 elseif cmd=="reset" then
  db.textButtonAngle=nil; placeTextButton(); db.mapPoint=nil; db.mapZoom=nil; map:SetScale(baseScale)
  map:ClearAllPoints(); map:SetPoint("TOPRIGHT",UIParent,"TOPRIGHT",-26,-25)
 elseif cmd=="unlock" or cmd=="lock" then db.mapLocked=cmd=="lock"; applyLock()
 else ui.toggleText() end
end
