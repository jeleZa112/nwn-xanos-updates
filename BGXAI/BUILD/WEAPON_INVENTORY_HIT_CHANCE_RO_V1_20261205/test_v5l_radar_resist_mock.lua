-- V5L mock of the actual source closures, no game/action dispatch.
local root="BGXAI/BUILD/WEAPON_INVENTORY_HIT_CHANCE_RO_V1_20261205/"
_G.BGXAI_V4ActionGate=nil;_G.BGXAI_V4ActionRun=nil
_G.EEex_Action_QueueResponseStringOnAIBase=function()error("UNEXPECTED_ORDER")end
local src,err=loadfile(root.."M_BGXAW_V5L_TARGET_RESIST_SOURCE_ONLY.lua")
assert(src,err);src()
local function find(fn,key,seen)
 seen=seen or {}
 if type(fn)~="function" or seen[fn] then return nil end
 seen[fn]=true
 local children={}
 for i=1,150 do
  local n,v=debug.getupvalue(fn,i)
  if not n then break end
  if n==key then return v end
  if type(v)=="function" then children[#children+1]=v end
 end
 for _,v in ipairs(children) do
  local got=find(v,key,seen)
  if got~=nil then return got end
 end
end
local function set(fn,key,value)
 for i=1,150 do
  local n=debug.getupvalue(fn,i)
  if not n then break end
  if n==key then assert(debug.setupvalue(fn,i,value)==key);return end
 end
 error("missing upvalue "..key)
end
local trigger=_G.BGXAI_V4ActionGate
local pick=find(trigger,"targetResistanceMeleeSwitch")
local read=find(pick,"targetResistSnapshot")
local damage=find(pick,"exactMeleeDamageType")
assert(type(pick)=="function" and type(read)=="function" and type(damage)=="function")
local actor={m_id=100,m_bAllowEffectListCall=1,m_equipment={m_selectedWeapon=35}}
local current={m_nResistPiercing=0,m_nResistCrushing=0,m_nResistSlashing=100,m_nResistMissile=0}
local target={m_id=200,getActiveStats=function()return current end}
local first={}
for i=0,38 do first[i]={empty=true} end
first[35]={empty=false,resref="SW1H04"}
first[37]={empty=false,resref="BLUN04"}
local types={SW1H04=3,BLUN04=2}
local pips={SW1H04=2,BLUN04=0}
local allow=true
local targetID=200
local n=0
local function expect(name,selected)
 local got=pick(actor,target,200,first,35,"TRIGGER")
 assert((got and got.resref or nil)==selected,name..": "..tostring(got and got.resref))
 n=n+1;print("PASS V5L "..n.." "..name)
end
set(pick,"context",function(a)return allow and a.m_id or nil end)
set(pick,"combatSafe",function()return allow end)
set(pick,"combatTargetId",function()return targetID end)
set(pick,"inventory",function()return first end)
set(pick,"stableEqual",function(a,b)return a==b end)
set(pick,"actorRank",function(a,item,off,role)
 assert(a==actor and role=="MELEE")
 return {pips=pips[item],meta={abilities=1,role="MELEE",firstAbilityOffset=114}}
end)
set(pick,"exactMeleeDamageType",function(name)return types[name] end)
local function reset()
 current={m_nResistPiercing=0,m_nResistCrushing=0,
          m_nResistSlashing=100,m_nResistMissile=0}
 allow=true;targetID=200;actor.m_equipment.m_selectedWeapon=35
 actor.m_bAllowEffectListCall=1
 types.SW1H04=3;types.BLUN04=2;pips.SW1H04=2;pips.BLUN04=0
end
reset();expect("100pct slash resistance -> legal crushing even with lower pips","BLUN04")
reset();current.m_nResistSlashing=80
expect("80pct slash, lower mace pips -> keep sword",nil)
reset();pips.BLUN04=2;current.m_nResistSlashing=80
expect("equal proficiency, 80pp target resist advantage -> mace","BLUN04")
reset();current.m_nResistCrushing=70
expect("70pct crushing candidate -> no gain",nil)
reset();current.m_nResistSlashing=0
expect("equal target resist -> no switch",nil)
reset();current.m_nResistCrushing=100
expect("fully resisted candidate -> keep",nil)
reset();targetID=202
expect("enemy changed -> HOLD",nil)
reset();allow=false
expect("Player1/queue/native safe gate -> HOLD",nil)
reset();actor.m_equipment.m_selectedWeapon=12
expect("selected ammo slot -> no unsafe melee preference",nil)
reset();current.m_nResistSlashing=nil
expect("missing target stat -> HOLD",nil)
reset();current.m_nResistSlashing=1000
expect("out-of-range target stat -> HOLD",nil)
reset();types.BLUN04=nil
expect("unverified ITM type -> HOLD",nil)
reset();types.BLUN04=3
expect("identical damage types -> no switch",nil)
-- Test the real target derived stat reader for current resists
reset()
local values=read(target)
assert(values and values[1]==0 and values[2]==0 and values[3]==100 and values[4]==0)
print("PASS V5L native getActiveStats physical resistance field map")
current.m_nResistMissile=nil
assert(read(target)==nil,"reader must HOLD incomplete fields")
print("PASS V5L native stats missing field -> HOLD")
local originalAPI=_G.EEex
local fakePtr=0x40000
local mem={}
local function w16(o,v)mem[o]=v%256;mem[o+1]=math.floor(v/256)%256 end
local function loadItem(typ,attackType,hitEffects)
 mem={}
 local p=fakePtr
 for i,x in ipairs({73,84,77,32})do mem[i-1]=x end
 local ext=p+114
 mem[ext]=attackType
 mem[ext+2]=1
 mem[ext+0x16]=8
 mem[ext+0x18]=1
 w16(ext+0x1a,0)
 w16(ext+0x1c,typ)
 w16(ext+0x1e,hitEffects or 0)
end
_G.EEex_Resource_Demand=function()return {pointer=fakePtr}end
_G.EEex_UDToPtr=function(obj)return obj.pointer end
_G.EEex_ReadU8=function(addr)return mem[addr-fakePtr] or 0 end
_G.EEex_ReadU16=function(addr)
 local o=addr-fakePtr
 return (mem[o] or 0)+(mem[o+1] or 0)*256
end
-- The source ITM header requires actual memory offsets, so write relative.
local function loadRelativeItem(typ,attackType,effects)
 mem={[0]=73,[1]=84,[2]=77,[3]=32,[114]=attackType,[116]=1,
 [114+0x16]=8,[114+0x18]=1}
 local function w(off,v) mem[off]=v%256;mem[off+1]=math.floor(v/256)%256 end
 w(114+0x1a,0);w(114+0x1c,typ);w(114+0x1e,effects or 0)
end
local meta={role="MELEE",abilities=1,firstAbilityOffset=114}
loadRelativeItem(3,1,0)
assert(damage("SW1H04",meta)==3,"ITM v1 slash offset")
print("PASS V5L ITM first ability slash at ext+0x1c")
loadRelativeItem(2,1,0)
assert(damage("BLUN04",meta)==2,"ITM v1 crush offset")
print("PASS V5L ITM first ability crushing")
loadRelativeItem(7,1,0)
assert(damage("MIXED",meta)==nil,"mixed physical types must HOLD")
print("PASS V5L mixed damage type must HOLD")
loadRelativeItem(3,2,0)
assert(damage("RANGED",meta)==nil,"ranged attack must not be scored as melee")
print("PASS V5L melee-only attack header guard")
loadRelativeItem(3,1,2)
assert(damage("ONHIT",meta)==nil,"unknown on-hit effects must HOLD")
print("PASS V5L unknown on-hit effects guard")
assert(damage("UNPROVEN",{role="MELEE",abilities=2,firstAbilityOffset=114})==nil)
print("PASS V5L multi-ability weapon hold")
_G.EEex=originalAPI
print("BGXAI V5L radar-derived resistance choices 13/13 + stats/ITM 8/8 PASS")
