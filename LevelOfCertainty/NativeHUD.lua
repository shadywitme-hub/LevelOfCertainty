-- Use Reborn's switches where available. Never claim a part already off.
local driver=CreateFrame("Frame")
local holder=CreateFrame("Frame",nil,UIParent)
holder:Hide()
local parked,owned={},{}
local function switch(part,hide)
 local owners=rawget(_G,"AZS_API_HUD")
 if owners and owners[part]=="LevelOfCertainty" then owned[part]=true
 elseif owners and owners[part]~=nil then owned[part]=nil; return true end
 if not AZS_IsHudShown or not AZS_SetHudShown then return false end
 local shown=AZS_IsHudShown(part)
 if shown==nil then return false end
 if hide and shown then
  if not pcall(AZS_SetHudShown,part,false) then return false end
  owned[part]=true
 elseif not hide and owned[part] then
  if shown or pcall(AZS_SetHudShown,part,true) then owned[part]=nil end
 end
 return not hide or not AZS_IsHudShown(part)
end

-- The optional bundled UI also creates its own independent frames. Preserve
-- their Show/Hide state and anchors, including changes made during a run.
local function park(name,hide)
 local saved=parked[name]
 local f=rawget(_G,name)
 local frame=saved and saved.frame or f
 if frame and frame.IsProtected and InCombatLockdown and InCombatLockdown() and frame:IsProtected() then return end
 if saved then
  if saved.frame:GetParent()~=holder then parked[name]=nil
  elseif hide and saved.frame==f then return
  elseif pcall(saved.frame.SetParent,saved.frame,saved.parent) then parked[name]=nil
  else return end
 end
 if not hide or not f or not f.GetParent or not f.SetParent then return end
 local parent=f:GetParent()
 if parent and parent~=holder and pcall(f.SetParent,f,holder) then
  parked[name]={frame=f,parent=parent}
 end
end
local function visible(key)
 local f=rawget(_G,"LOCFrame"..key)
 return f and f:IsShown()
end
local function sync(stop)
 local db=LevelOfCertaintyDB
 if not db then return end
 local editing=rawget(_G,"AZS_IsEditing")
 local active=not stop and db.keepNativeHUD~=true and not (editing and editing())
 local player=active and visible("player")
 local action=active and visible("action")
 local meter=active and (visible("damagecurrent") or visible("damageoverall"))
 local boss=active and visible("boss1") and _G.LOCFrameboss1.locBossLive
 local handled=switch("meter",meter)
 park("AZSMeterFrame",meter and not handled)
 switch("bosses",boss)
 local build=switch("build",action and player)
 park("AZSSpellBar",action and not (player and build))
 park("AZSGearRow",player and not (action and build))
 park("AzerothSurvivorsActionBar1",action)
 park("AzerothSurvivorsSurvivorsResources",action)
 park("AzerothSurvivorsUnitFramePlayer",player)
 park("AzerothSurvivorsUnitFramePlayerAlternate",player)
 park("AzerothSurvivorsUnitFrameTarget",active and visible("target"))
 park("AzerothSurvivorsSurvivorsBossBar",boss)
 local party=false
 for i=1,5 do
  park("AzerothSurvivorsUnitFrameBoss"..i,active and visible("boss"..i) and _G["LOCFrameboss"..i].locBossLive)
  if active and visible("party"..i) then party=true end
 end
 park("AzerothSurvivorsParty",party)
end
local elapsed=0
driver:SetScript("OnUpdate",function(_,dt)
 elapsed=elapsed+(dt or arg1 or 0)
 if elapsed>=.1 then elapsed=0; sync(false) end
end)
driver:RegisterEvent("PLAYER_LOGOUT")
driver:SetScript("OnEvent",function() driver:Hide(); sync(true) end)
SLASH_LOCHUD1="/lochud"
SlashCmdList.LOCHUD=function(msg)
 local db=LevelOfCertaintyDB
 if not db then return end
 msg=string.lower(msg or "")
 if msg=="native" then db.keepNativeHUD=true
 elseif msg=="auto" then db.keepNativeHUD=false end
 sync(false)
 local parts={}
 for key in pairs(owned) do parts[#parts+1]=key end
 for name in pairs(parked) do parts[#parts+1]=name end
 table.sort(parts)
 DEFAULT_CHAT_FRAME:AddMessage("LOC HUD "..(db.keepNativeHUD and "native" or "auto").." | hidden: "..(#parts>0 and table.concat(parts,", ") or "none").." | /lochud auto, native, status")
end
