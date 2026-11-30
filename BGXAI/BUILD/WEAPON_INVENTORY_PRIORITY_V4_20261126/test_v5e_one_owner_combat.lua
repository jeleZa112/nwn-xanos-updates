-- Source-only V5E combat unit tests against production extracted functions.
-- No game, no AI commands outside mocked EEex APIs, no installer.
local P='BGXAI/BUILD/WEAPON_INVENTORY_PRIORITY_V4_20261126/M_BGXAW_V5E_SOURCE_ONLY.lua'
local f=assert(io.open(P,'rb'));local s=f:read('*a');f:close()
local first=assert(s:find('local function combatSafe(actor)',1,true))
local last=assert(s:find('local function trigger()',first,true))
local combat=s:sub(first,last-1)
local make=assert((loadstring or load)(
 'return function(S,fld,int,context,native,inventory,stableEqual,actorRank,matchingAmmo,diagnostic)\n'..
 combat..'\nreturn combatCandidate,runCombat\nend'))()
local count=0
local function run(label,fn)
 fn();count=count+1;print('PASS '..label)
end
local globals={'EEex_Object_EvalStringAsAIBase',
 'EEex_Action_ParseResponseString','EEex_Utility_IterateCPtrList',
 'EEex_Action_QueueResponseStringOnAIBase'}
local function fixture(o)
 o=o or {}
 local actor={
  m_id=o.actorId or 123,partySlot=o.slot or 2,
  m_curAction={m_actionID=o.action or 0},
  m_queuedActions={m_nCount=o.queue or 0},
  m_bNoInterrupt=o.noInterrupt or 0,
  m_bInActionExecution=o.executing or 0,
  m_equipment={m_selectedWeapon=o.selected or 12}
 }
 local targetId=o.target or 789
 local calls,orders={},{}
 local items={}
 for i=0,38 do items[i]={empty=true,flags=0,resref='',a=0,b=0,c=0}end
 items[35]={empty=false,resref='SW1H04',flags=1,a=0,b=0,c=0}
 items[36]={empty=false,resref='BOW05',flags=1,a=0,b=0,c=0}
 items[11]={empty=false,resref='AROW01',flags=1,a=20,b=0,c=0}
 local state={combatArm={},combatLast={},combatSubmitted=0}
 local old={}
 for _,name in ipairs(globals) do old[name]=rawget(_G,name)end
 rawset(_G,globals[1],function(spec,who)
  calls[#calls+1]='TARGET'
  if o.noTarget then return nil end
  return {m_id=targetId}
 end)
 rawset(_G,globals[2],function(command)
  return {m_curResponse={m_actionList={{m_actionID=o.badParse and 385 or 92}}},
   free=function()end}
 end)
 rawset(_G,globals[3],function(list,fn)
  for _,v in ipairs(list) do fn(v)end end)
 rawset(_G,globals[4],function(command,who)
  orders[#orders+1]=command
  who.m_queuedActions.m_nCount=who.m_queuedActions.m_nCount+1
 end)
 local function field(x,k)return x and x[k]end
 local function int(x,a,b)
  return type(x)=='number' and x==x and x%1==0 and x>=a and x<=b
 end
 local function ctx(who,phase)
  if who.partySlot==0 or who.m_queuedActions.m_nCount~=0
     or who.m_bNoInterrupt~=0 then return nil end
  local action=who.m_curAction.m_actionID
  if phase=='TRIGGER' and action==0 and
      who.m_bInActionExecution==0 then return who.m_id end
  if phase=='ACTION' and action==472 then return who.m_id end
  return nil
 end
 local function nat(cond,who)
  calls[#calls+1]='NATIVE:'..cond
  if cond=='!InPartySlot(Myself,0)' then return who.partySlot~=0 end
  if cond=='ModalState(NONE)' then return not o.traps end
  if cond=='!CombatCounter(0)' then return not o.noCombat end
  if cond=='See(NearestEnemyOf(Myself))' then return not o.noTarget end
  if cond=='Range(NearestEnemyOf(Myself),6)' then
   return (o.distance or 4)<=6 end
  if cond=='!Range(NearestEnemyOf(Myself),12)' then
   return (o.distance or 4)>12 end
  if cond=='IsWeaponRanged(Myself)' then return o.ranged~=false end
  if cond=='CanEquipRanged()' then return not o.noCanRanged end
  return true
 end
 local function inv(who)
  calls[#calls+1]='INVENTORY'
  if o.drift then return nil end
  return items
 end
 local function rank(who,resref,offhand,role)
  calls[#calls+1]='ACTOR_RANK'
  if o.unusable then return nil end
  if resref=='SW1H04' and role=='MELEE' then return {pips=2}end
  if resref=='BOW05' and role=='LAUNCHER' then
   return {pips=1,meta={launcherRequired=1}}end
  return nil
 end
 local function ammo(who,first,req)
  return first[11].empty==false and req==1 and not o.noAmmo end
 local pick,execute=make(state,field,int,ctx,nat,inv,
     function(a,b)return a~=nil and a==b end,rank,ammo,function()end)
 local function restore()
  for _,name in ipairs(globals) do rawset(_G,name,old[name])end
 end
 return actor,items,state,calls,orders,pick,execute,restore,
   function(id)targetId=id end
end
local function scenario(opts,fn)
 local a,i,st,calls,orders,pick,execute,restore,setTarget=fixture(opts)
 local ok,err=pcall(fn,a,i,st,calls,orders,pick,execute,setTarget)
 restore()
 assert(ok,tostring(err))
end
run('close ranged actor selects legal equipped melee',function()
 scenario({distance=4},function(a,i,st,calls,orders,pick)
  local c=assert(pick(a,'TRIGGER'))
  assert(c.mode=='CLOSE_MELEE' and c.slot==35)
  assert(c.action=='SelectWeaponAbility(SLOT_WEAPON0,0)')
  local rankPos,targetPos=nil,nil
  for j,x in ipairs(calls) do
   if x=='ACTOR_RANK' and not rankPos then rankPos=j end
   if x=='TARGET' then targetPos=j end
  end
  assert(rankPos and targetPos and rankPos<targetPos)
 end)
end)
run('far melee actor selects equipped bow with ammo',function()
 scenario({distance=18,ranged=false},function(a,i,st,calls,orders,pick)
  local c=assert(pick(a,'TRIGGER'))
  assert(c.mode=='FAR_LAUNCHER' and c.slot==36)
  assert(c.action=='SelectWeaponAbility(SLOT_WEAPON1,0)')
 end)
end)
run('no oscillation inside 6-to-12-foot hysteresis',function()
 scenario({distance=9},function(a,i,st,calls,orders,pick)
  assert(pick(a,'TRIGGER')==nil)
 end)
 scenario({distance=9,ranged=false},function(a,i,st,calls,orders,pick)
  assert(pick(a,'TRIGGER')==nil)
 end)
end)
run('no ranged switch without matching quiver',function()
 scenario({distance=18,ranged=false,noAmmo=true},function(a,i,st,calls,orders,pick)
  assert(pick(a,'TRIGGER')==nil)
 end)
end)
run('trap modal and protagonist always retain manual control',function()
 for _,opts in ipairs({{traps=true},{slot=0}}) do
  scenario(opts,function(a,i,st,calls,orders,pick)
   assert(pick(a,'TRIGGER')==nil)
  end)
 end
end)
run('current attack105 spell or movement is never interrupted',function()
 for _,action in ipairs({105,134,92,23,31}) do
  scenario({action=action,executing=1},function(a,i,st,calls,orders,pick)
   assert(pick(a,'TRIGGER')==nil)
  end)
 end
end)
run('queued EPS action and no-interrupt lock block the switch',function()
 for _,opts in ipairs({{queue=1},{noInterrupt=1}}) do
  scenario(opts,function(a,i,st,calls,orders,pick)
   assert(pick(a,'TRIGGER')==nil)
  end)
 end
end)
run('one successful quickslot select action92, no attack queued',function()
 scenario({distance=4},function(a,i,st,calls,orders,pick,execute)
  local c=assert(pick(a,'TRIGGER'))
  st.combatArm[a.m_id]=c
  a.m_curAction.m_actionID=472;a.m_bInActionExecution=1
  assert(execute(a,a.m_id,c)==-1)
  assert(#orders==1 and orders[1]==c.action)
  assert(st.combatSubmitted==1 and st.combatArm[a.m_id]==nil)
  assert(not orders[1]:find('Attack',1,true))
 end)
end)
run('same native actor different Lua wrappers can switch',function()
 scenario({distance=4},function(a,i,st,calls,orders,pick,execute)
  local c=assert(pick(a,'TRIGGER'));st.combatArm[a.m_id]=c
  a.m_curAction.m_actionID=472;a.m_bInActionExecution=1
  local wrapper=setmetatable({},{__index=a})
  assert(wrapper~=a and wrapper.m_id==a.m_id)
  assert(execute(wrapper,a.m_id,c)==-1)
  assert(#orders==1)
 end)
end)
run('target changes between trigger and action fail closed',function()
 scenario({distance=4},function(a,i,st,calls,orders,pick,execute,setTarget)
  local c=assert(pick(a,'TRIGGER'));st.combatArm[a.m_id]=c
  a.m_curAction.m_actionID=472;a.m_bInActionExecution=1
  setTarget(790)
  assert(execute(a,a.m_id,c)==-1)
  assert(#orders==0 and st.combatArm[a.m_id]==nil)
 end)
end)
run('selected weapon changes before action fail closed',function()
 scenario({distance=4},function(a,i,st,calls,orders,pick,execute)
  local c=assert(pick(a,'TRIGGER'));st.combatArm[a.m_id]=c
  a.m_curAction.m_actionID=472;a.m_bInActionExecution=1
  a.m_equipment.m_selectedWeapon=35
  assert(execute(a,a.m_id,c)==-1)
  assert(#orders==0)
 end)
end)
run('invalid native parser opcode blocks queue',function()
 scenario({distance=4,badParse=true},function(a,i,st,calls,orders,pick,execute)
  local c=assert(pick(a,'TRIGGER'));st.combatArm[a.m_id]=c
  a.m_curAction.m_actionID=472;a.m_bInActionExecution=1
  assert(execute(a,a.m_id,c)==-1 and #orders==0)
 end)
end)
run('repeat attempt suppressed without actual native selection change',function()
 scenario({distance=4},function(a,i,st,calls,orders,pick,execute)
  local c=assert(pick(a,'TRIGGER'));st.combatArm[a.m_id]=c
  a.m_curAction.m_actionID=472;a.m_bInActionExecution=1
  assert(execute(a,a.m_id,c)==-1 and #orders==1)
  a.m_curAction.m_actionID=0;a.m_bInActionExecution=0
  a.m_queuedActions.m_nCount=0 -- first native action has completed
  local d=assert(pick(a,'TRIGGER'))
  st.combatArm[a.m_id]=d
  a.m_curAction.m_actionID=472;a.m_bInActionExecution=1
  assert(execute(a,a.m_id,d)==-1 and #orders==1)
 end)
end)
run('empty target, missing native API, actor id masquerade never acts',function()
 scenario({noTarget=true},function(a,i,st,calls,orders,pick)
  assert(pick(a,'TRIGGER')==nil)
 end)
 scenario({target=123},function(a,i,st,calls,orders,pick)
  assert(pick(a,'TRIGGER')==nil)
 end)
end)
run('combat path cannot dispatch on inventory drift or unusable weapon',function()
 for _,opts in ipairs({{drift=true},{unusable=true}}) do
  scenario(opts,function(a,i,st,calls,orders,pick)
   assert(pick(a,'TRIGGER')==nil)
  end)
 end
end)
run('no second owner, no new listener, no player1 equipment automation',function()
 assert(s:find('local function combatCandidate(actor,phase)',1,true))
 assert(s:find("if S.combatArm[id] then",1,true))
 assert(s:find("return runCombat(actor,id,S.combatArm[id])",1,true))
 assert(s:find("-- manualRearmGate intentionally NOT called.",1,true))
 assert(not s:find("if S.done[id] then manualRearmGate(actor,id)",1,true))
 assert(not s:find("EEex_Action_AddSpriteStartedActionListener(",1,true))
 assert(s:find("native('!InPartySlot(Myself,0)',actor)",1,true))
 assert(not s:find("ClearActions(",1,true))
 assert(not s:find("ExecuteResponseStringOnAIBaseInstantly(",1,true))
 assert(s:find('combatQuickslotSwitchActive=true',1,true))
 assert(s:find('targetSpecificDPRRankingInstalled=false',1,true))
end)
print('BGXAI V5E combat source tests PASS cases='..count)
