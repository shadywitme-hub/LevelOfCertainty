local cache={}
local function clear()
 cache={}
end
local function get(spellID)
 local id=tonumber(spellID)
 if not id or id<=0 or id~=math.floor(id) then return end
 local cached=cache[id]
 if cached then return cached.name,cached.icon end
 if not GetSpellInfo then return end
 local name,_,icon=GetSpellInfo(id)
 local validIcon=(type(icon)=="string" and icon~="") or (type(icon)=="number" and icon>0)
 if type(name)=="string" and name~="" and validIcon then
  cache[id]={name=name,icon=icon}
 end
 return name,icon
end
LevelOfCertaintySpellMetadata={Get=get,Clear=clear}
local events=CreateFrame("Frame")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("SPELLS_CHANGED")
events:SetScript("OnEvent",clear)
