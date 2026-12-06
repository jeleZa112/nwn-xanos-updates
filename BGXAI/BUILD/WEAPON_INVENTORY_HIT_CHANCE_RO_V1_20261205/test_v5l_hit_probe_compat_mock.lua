-- Live-source closure mock: exercise V5L's REAL probe function, without EET.
-- Not an engine test: stable context is simulated; no actions or inventory edits.
local root="BGXAI/BUILD/WEAPON_INVENTORY_HIT_CHANCE_RO_V1_20261205/"
_G.BGXAI_V4ActionGate=nil
_G.BGXAI_V4ActionRun=nil
_G.EEex=nil
_G.EEex_Action_QueueResponseStringOnAIBase=function()error("UNEXPECTED_GAME_ORDER")end
local load,err=loadfile(root.."M_BGXAW_V5L_TARGET_RESIST_SOURCE_ONLY.lua")
assert(load,err)
load()

local function findUpvalue(fn,wanted,seen)
 seen=seen or {}
 if type(fn)~="function" or seen[fn] then return nil end
 seen[fn]=true
 local entries={}
 for i=1,200 do
  local name,value=debug.getupvalue(fn,i)
  if not name then break end
  if name==wanted then return value end
  if type(value)=="function" then entries[#entries+1]=value end
 end
 for _,v in ipairs(entries) do
  local result=findUpvalue(v,wanted,seen)
  if result~=nil then return result end
 end
 return nil
end
local probe=findUpvalue(_G.BGXAI_V4ActionGate,"probeInventoryHitChance")
assert(type(probe)=="function","actual V5L probe closure not reachable")
local function stateForProbe()
 for i=1,200 do
  local k,v=debug.getupvalue(probe,i)
  if not k then break end
  if k=="S" then assert(type(v)=="table");return v end
 end
 error("existing-owner state not captured")
end
local probeState=stateForProbe()
local function setUp(fn,wanted,value)
 for i=1,200 do
  local name=debug.getupvalue(fn,i)
  if not name then break end
  if name==wanted then
   assert(debug.setupvalue(fn,i,value)==wanted)
   return
  end
 end
 error("probe upvalue not found: "..wanted)
end
setUp(probe,"context",function(actor,phase)
 return phase=="TRIGGER" and actor.m_id or nil end)
setUp(probe,"combatSafe",function()return true end)
setUp(probe,"simpleUsableItem",function(_actor,resref,role,strict)
 assert(role=="ANY_PHYSICAL" and strict==true)
 return true,{abilities=1,firstAbilityAttackTypeRaw=1}
end)
local originalPrint=print
local n=0
local function case(name,mode,expected,drift)
 local id=1000+n+1
 probeState.currentActorId=id
 local logs={}
 print=function(msg)logs[#logs+1]=tostring(msg)end
 local function item(rr)
  return {cResRef={get=function()return rr end},
          m_flags=1,m_useCount1=0,m_useCount2=0,m_useCount3=0}
 end
 local handles={[35]=item("SW1H04"),[18]=item("STAF01")}
 local actor={m_id=id,m_bAllowEffectListCall=1,
  m_equipment={m_selectedWeapon=35,m_selectedWeaponAbility=0,
    m_items={get=function(_self,slot)return handles[slot]end}}}
 local target={m_id=id+10000}
 local snapshot={}
 for i=0,38 do snapshot[i]={empty=true} end
 for slot,rr in pairs({[35]="SW1H04",[18]="STAF01"}) do
  snapshot[slot]={empty=false,resref=rr,flags=1,a=0,b=0,c=0}
 end
 local checks=0
 setUp(probe,"hitProbeStable",function()
  checks=checks+1
  return not drift
 end)
 local hitCalls,immuneCalls=0,0
 local api={}
 if mode~="no_hit" and mode~="none" then
  api.GetWeaponHitChance=function(_actor,_target,handle,ability,left)
   assert(_actor==actor and _target==target and ability==0 and left==false)
   hitCalls=hitCalls+1
   if mode=="hit_error" then error("native simulation failure")end
   return handle.cResRef:get()=="SW1H04" and 50 or 65
  end
 end
 if mode=="both" or mode=="no_hit" then
  api.IsImmuneToWeapon=function(_actor,_target,slot,handle,ability)
   assert(_actor==actor and _target==target)
   assert((slot==35 or slot==36) and ability==0 and handle~=nil)
   immuneCalls=immuneCalls+1
   return false
  end
 end
 _G.EEex=api
 local ok,returned=pcall(probe,actor,target,target.m_id,snapshot)
 print=originalPrint
 assert(ok,name.." crashed: "..tostring(returned))
 local joined=table.concat(logs,"\n")
 for _,token in ipairs(expected) do
  assert(joined:find(token,1,true),name.." missing "..token..": "..joined)
 end
 if drift then
  assert(returned==false and checks==1 and hitCalls==1)
  assert(not joined:find("HIT_PROBE_BATCH_DONE_TARGET",1,true))
 elseif mode=="hit_only" then
  assert(returned==true and hitCalls==2 and immuneCalls==0)
  assert(not joined:find("HOLD_HIT_PROBE_HIT_CHANCE_API_UNAVAILABLE",1,true))
  assert(not joined:find("HIT_PROBE_IMMUNITY_RAW_UNVERIFIED",1,true))
 elseif mode=="no_hit" or mode=="none" then
  assert(returned==false and hitCalls==0)
  assert(not joined:find("HIT_PROBE_CANDIDATE_TARGET",1,true))
 elseif mode=="both" then
  assert(returned==true and hitCalls==2 and immuneCalls==2)
 elseif mode=="hit_error" then
  assert(returned==true and hitCalls==2 and immuneCalls==0)
 end
 n=n+1
 originalPrint("PASS V5L "..n.." "..name)
end
case("hit-only: immunity missing remains optional","hit_only",{
 "HIT_PROBE_IMMUNITY_API_UNAVAILABLE_OPTIONAL",
 "HIT_PROBE_BASELINE_TARGET",
 "HIT_PROBE_CANDIDATE_TARGET",
 "HIT_PROBE_BATCH_DONE_TARGET"})
case("hit function unavailable: fail closed","no_hit",{
 "HOLD_HIT_PROBE_HIT_CHANCE_API_UNAVAILABLE"})
case("both APIs unavailable: separately diagnosed","none",{
 "HOLD_HIT_PROBE_HIT_CHANCE_API_UNAVAILABLE",
 "HIT_PROBE_IMMUNITY_API_UNAVAILABLE_OPTIONAL"})
case("both APIs present: preserve raw immunity labeling","both",{
 "HIT_PROBE_CANDIDATE_TARGET",
 "HIT_PROBE_IMMUNITY_RAW_UNVERIFIED",
 "HIT_PROBE_BATCH_DONE_TARGET"})
case("hit function throws: no false success claims","hit_error",{
 "HIT_PROBE_BASELINE_UNRECOGNIZED",
 "HIT_PROBE_CANDIDATE_API_UNRECOGNIZED",
 "HIT_PROBE_BATCH_DONE_TARGET"})
case("state drift still blocks probe","hit_only",{
 "HOLD_HIT_PROBE_DRIFT_AFTER_SELECTED_BASELINE"},true)
originalPrint(("V5L existing-owner API gate mock total %d/%d PASS"):format(n,n))
