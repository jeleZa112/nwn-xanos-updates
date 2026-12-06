-- V5L source-only actual Lua closure checks. No game, no queue or attack.
local root="BGXAI/BUILD/WEAPON_INVENTORY_HIT_CHANCE_RO_V1_20261205/"
_G.BGXAI_V4ActionGate=nil
_G.BGXAI_V4ActionRun=nil
_G.EEex_Action_QueueResponseStringOnAIBase=function()error("UNEXPECTED_NATIVE_ORDER")end
local loader,err=loadfile(root.."M_BGXAW_V5L_TARGET_RESIST_SOURCE_ONLY.lua")
assert(loader,err);loader()
local function find(fn,needle,visited)
 visited=visited or {}
 if type(fn)~="function" or visited[fn] then return nil end
 visited[fn]=true
 local nextFns={}
 for i=1,150 do
  local k,v=debug.getupvalue(fn,i)
  if not k then break end
  if k==needle then return v end
  if type(v)=="function" then nextFns[#nextFns+1]=v end
 end
 for _,v in ipairs(nextFns) do
  local out=find(v,needle,visited)
  if out~=nil then return out end
 end
 return nil
end
local trigger=_G.BGXAI_V4ActionGate
assert(type(trigger)=="function")
local combat=find(trigger,"combatCandidate")
local prove=find(trigger,"prove")
assert(type(combat)=="function" and type(prove)=="function")
local rescue=find(prove,"unarmedIdleRescue")
assert(type(rescue)=="function")
local function set(fn,name,value)
 for i=1,150 do
  local k=debug.getupvalue(fn,i)
  if not k then break end
  if k==name then
   assert(debug.setupvalue(fn,i,value)==name)
   return
  end
 end
 error("missing upvalue "..name)
end
local function snap(equipped)
 local a={}
 for i=0,38 do a[i]={empty=true} end
 if equipped then
  a[35]={empty=false,resref="SW1H04",flags=1,a=0,b=0,c=0}
  a[36]={empty=false,resref="BOW05",flags=1,a=0,b=0,c=0}
 end
 a[18]={empty=false,resref="SW1H04",flags=1,a=0,b=0,c=0}
 return a
end
local actor={m_id=321,
 m_equipment={m_selectedWeapon=10,m_selectedWeaponAbility=0}}
local current=snap(true)
local allow=true
local close=true
local far=false
local ranged=false
local dispatch=0
set(combat,"context",function(w,phase) return allow and w.m_id or nil end)
set(combat,"combatSafe",function() return allow end)
set(combat,"inventory",function() return current end)
set(combat,"stableEqual",function(a,b)return a==b end)
set(combat,"combatTargetObject",function()return {m_id=456},456 end)
set(combat,"combatActorChoices",function(_actor,_items)
 if current[35].empty then return nil,nil end
 return {slot=35,resref="SW1H04",pips=2},{slot=36,resref="BOW05",pips=1}
end)
set(combat,"native",function(condition)
 if condition=="Range(NearestEnemyOf(Myself),6)" then return close end
 if condition=="!Range(NearestEnemyOf(Myself),12)" then return far end
 if condition=="IsWeaponRanged(Myself)" then return ranged end
 if condition=="CanEquipRanged()" then return true end
 error("unexpected condition "..condition)
end)
local function expectCombat(name,selected,c,f,r,expectedMode,expectedAction)
 actor.m_equipment.m_selectedWeapon=selected
 close=c;far=f;ranged=r
 local got=combat(actor,"ACTION")
 if expectedMode then
  assert(got and got.mode==expectedMode,name.." mode "..tostring(got and got.mode))
  assert(got.action==expectedAction,name.." action "..tostring(got.action))
 else assert(got==nil,name.." must not select") end
 print("PASS V5L "..name)
end
expectCombat("fist with nearby hostile selects actual sword",10,true,false,false,
 "FIST_RECOVER_MELEE","SelectWeaponAbility(SLOT_WEAPON0,0)")
expectCombat("fist at range with ammo launcher selects bow",10,false,true,false,
 "FIST_RECOVER_LAUNCHER","SelectWeaponAbility(SLOT_WEAPON1,0)")
expectCombat("already selected sword is untouched",35,true,false,false,nil)
expectCombat("bow at close range switches to melee",36,true,false,true,
 "CLOSE_MELEE","SelectWeaponAbility(SLOT_WEAPON0,0)")
allow=false
expectCombat("unproven/Player1/context blocks switching",10,true,false,false,nil)
allow=true
current=snap(false)
expectCombat("no quickslot weapon cannot invent selection",10,true,false,false,nil)
-- Test REAL emergency equipment proof (pure candidate; no command dispatched).
current=snap(false)
actor.m_equipment.m_selectedWeapon=10
set(prove,"context",function(w,phase) return allow and w.m_id or nil end)
set(prove,"isolated",function()return false end)
set(prove,"unarmedIdleRescue",function(w)return allow and w.m_equipment.m_selectedWeapon==10 end)
set(prove,"inventory",function()return current end)
set(prove,"stableEqual",function(a,b)return a==b end)
set(prove,"inventoryCandidate",function()return {resref="SW1H04",slot=18,targetSlot=35,pips=2}end)
set(prove,"nextCandidate",function()error("combat rescue must not stage launcher/shield/ammo")end)
local candidate=prove(actor,"TRIGGER")
assert(candidate and candidate.kind=="MELEE" and candidate.item=="SW1H04" and
 candidate.slot==18 and candidate.targetSlot==35 and candidate.unarmedRescue)
print("PASS V5L unarmed idle NPC stages one verified sword, no order")
actor.m_equipment.m_selectedWeapon=35
assert(prove(actor,"TRIGGER")==nil,"armed actor must not emergency-rearm")
print("PASS V5L armed actor cannot force emergency rearm")
actor.m_equipment.m_selectedWeapon=10
allow=false
assert(prove(actor,"TRIGGER")==nil,"unsafe context must HOLD")
print("PASS V5L unsafe actor context blocks emergency rearm")
-- Test actual emergency gate; native predicates must ALL pass.
set(rescue,"native",function(cond)
 return cond~="!InPartySlot(Myself,0)" or allow
end)
allow=true
assert(rescue(actor)==true,"idle unarmed NPC must pass")
allow=false
assert(rescue(actor)==false,"Player1 must never be armed")
print("PASS V5L emergency NPC excludes Player1")
print("V5L fist fallback existing owner 10/10 mock cases PASS")
