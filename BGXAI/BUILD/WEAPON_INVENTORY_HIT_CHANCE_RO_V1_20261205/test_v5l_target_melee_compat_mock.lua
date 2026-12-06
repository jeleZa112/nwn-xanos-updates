-- V5L live-source closure mock: target-aware equipped melee quickslot, no commands.
local root="BGXAI/BUILD/WEAPON_INVENTORY_HIT_CHANCE_RO_V1_20261205/"
_G.BGXAI_V4ActionGate=nil;_G.BGXAI_V4ActionRun=nil
_G.EEex_Action_QueueResponseStringOnAIBase=function()error("UNEXPECTED_ACTION_QUEUE")end
local chunk,err=loadfile(root.."M_BGXAW_V5L_TARGET_RESIST_SOURCE_ONLY.lua")
assert(chunk,err);chunk()
local function find(fn,name,seen)
 seen=seen or {}
 if type(fn)~="function" or seen[fn] then return nil end
 seen[fn]=true
 local nextFns={}
 for i=1,150 do
  local k,v=debug.getupvalue(fn,i)
  if not k then break end
  if k==name then return v end
  if type(v)=="function" then nextFns[#nextFns+1]=v end
 end
 for _,f in ipairs(nextFns) do
  local out=find(f,name,seen)
  if out~=nil then return out end
 end
end
local function set(fn,key,v)
 for i=1,150 do
  local k=debug.getupvalue(fn,i)
  if not k then break end
  if k==key then assert(debug.setupvalue(fn,i,v)==key);return end
 end
 error("upvalue missing: "..key)
end
local trigger=_G.BGXAI_V4ActionGate
local pick=find(trigger,"targetMeleeSwitch")
local combat=find(trigger,"combatCandidate")
assert(type(pick)=="function" and type(combat)=="function")
local originalPrint=print
local target={m_id=200}
local actor={m_id=100,m_bAllowEffectListCall=1,
 m_equipment={m_selectedWeapon=35}}
local first={}
for i=0,38 do first[i]={empty=true} end
first[35]={empty=false,resref="SW1H04",flags=1,a=0,b=0,c=0}
first[36]={empty=false,resref="BLUN04",flags=1,a=0,b=0,c=0}
first[37]={empty=false,resref="AX1H01",flags=1,a=0,b=0,c=0}
local chance={SW1H04=40,BLUN04=60,AX1H01=45}
local immune={SW1H04=false,BLUN04=false,AX1H01=false}
local pips={SW1H04=2,BLUN04=2,AX1H01=1}
local enabled=true
local lastTarget=200
local reads=0
set(pick,"context",function(w,phase)return enabled and w.m_id or nil end)
set(pick,"combatSafe",function()return enabled end)
set(pick,"combatTargetId",function()return lastTarget end)
set(pick,"inventory",function()return first end)
set(pick,"stableEqual",function(x,y)return x==y end)
set(pick,"actorRank",function(_actor,name,_offhand,role)
 assert(role=="MELEE")
 return pips[name] and {pips=pips[name]} or nil
end)
set(pick,"hitProbeItemHandle",function(_actor,slot,x)
 assert(first[slot]==x)
 return {resref=x.resref}
end)
local function reset()
 chance.SW1H04=40;chance.BLUN04=60;chance.AX1H01=45
 immune.SW1H04=false;immune.BLUN04=false;immune.AX1H01=false
 pips.SW1H04=2;pips.BLUN04=2;pips.AX1H01=1
 enabled=true;lastTarget=200;reads=0
 actor.m_equipment.m_selectedWeapon=35;actor.m_bAllowEffectListCall=1
 _G.EEex={
  GetWeaponHitChance=function(a,b,item,ability,left)
   assert(a==actor and b==target and ability==0 and left==false)
   reads=reads+1
   return chance[item.resref]
  end,
  IsImmuneToWeapon=function(a,b,slot,item,ability)
   assert(a==actor and b==target and ability==0)
   assert((slot==35 and item.resref=="SW1H04") or
          (slot==36 and item.resref=="BLUN04") or
          (slot==37 and item.resref=="AX1H01"))
   return immune[item.resref]
  end
 }
end
local n=0
local function check(name,expect)
 local actual=pick(actor,target,200,first,35,"TRIGGER")
 if expect then assert(actual and actual.resref==expect,name..": "..tostring(actual and actual.resref))
 else assert(actual==nil,name..": refused") end
 n=n+1;originalPrint("PASS V5L "..n.." "..name)
end
reset();check("target-specific chance favors legal mace","BLUN04")
reset();chance.BLUN04=49;check("less than 15pt improvement does not thrash",nil)
reset();pips.BLUN04=1;check("loss of actor proficiency vetoes marginal alternative",nil)
reset();immune.SW1H04=true;pips.BLUN04=1;check("immune current sword permits nonimmune mace","BLUN04")
reset();immune.BLUN04=true;check("native immunity blocks otherwise better candidate",nil)
reset();_G.EEex.IsImmuneToWeapon=nil;check("missing native immunity: no fabricated proof",nil)
reset();_G.EEex.GetWeaponHitChance=nil;check("missing hit API: preserve legacy choice",nil)
reset();lastTarget=201;check("target ID drift blocks selection",nil)
reset();actor.m_bAllowEffectListCall=0;check("derived stats unsafe blocks new selection",nil)
reset();enabled=false;check("Player1/queue/context denied blocks change",nil)
reset();chance.BLUN04=40;check("equal native odds leaves current weapon",nil)
reset();chance.BLUN04=95;chance.AX1H01=91;pips.AX1H01=2
check("higher target-specific hit percent wins","BLUN04")
-- Actual combatCandidate two-phase selection remains native92 only after actor gating.
set(combat,"context",function(w,_phase)return enabled and w.m_id or nil end)
set(combat,"combatSafe",function()return enabled end)
set(combat,"inventory",function()return first end)
set(combat,"stableEqual",function(x,y)return x==y end)
set(combat,"combatTargetObject",function()return target,200 end)
set(combat,"combatActorChoices",function()
 return {slot=35,resref="SW1H04",pips=2},nil
end)
set(combat,"native",function(condition)
 if condition=="Range(NearestEnemyOf(Myself),6)" then return true end
 if condition=="!Range(NearestEnemyOf(Myself),12)" then return false end
 if condition=="IsWeaponRanged(Myself)" then return false end
 error("unrecognized native: "..condition)
end)
reset()
local out=combat(actor,"TRIGGER")
assert(out and out.mode=="TARGET_MELEE" and out.action=="SelectWeaponAbility(SLOT_WEAPON1,0)")
local outAction=combat(actor,"ACTION")
assert(outAction and outAction.action==out.action and outAction.mode==out.mode)
originalPrint("PASS V5L actual combatCandidate has stable two-phase target-aware command")
reset();chance.BLUN04=49;assert(combat(actor,"TRIGGER")==nil,"no target benefit must not switch")
originalPrint("PASS V5L no gratuitous selection when difference small")
originalPrint(("V5L native target-melee mocked decisions %d/12 PASS + two combat path checks"):format(n))
