-- V5G source-only regression, runs on lua5.3/5.4/luajit with no game.
local root='BGXAI/BUILD/WEAPON_INVENTORY_PRIORITY_V4_20261126/'
local function read(name)
 local f=assert(io.open(root..name,'rb'));local s=f:read('*a');f:close();return s
end
local s=read('M_BGXAW_V5G_SOURCE_ONLY.lua')
local old=read('M_BGXAW_V5E_SOURCE_ONLY.lua')
local count=0
local function check(name,truth)
 assert(truth,name);count=count+1;print('PASS V5G '..name)
end
local function between(code,a,b)
 local i=assert(code:find(a,1,true),'missing '..a)
 local j=assert(code:find(b,i+#a,true),'missing '..b)
 return code:sub(i,j-1)
end
-- Only V5G gear gate changes. Existing combat handling must remain bit identical.
check('combat selector V5E untouched',
 between(s,'local function combatSafe(actor)','local function trigger()')==
 between(old,'local function combatSafe(actor)','local function trigger()'))
check('native385 command unchanged',
 s:find([[local action='XEquipItem("']],1,true)~=nil)
check('no raw modal state field write',s:find('m_nModalState',1,true)==nil)
check('no global second owner',select(2,s:gsub("rawset%(_G,'BGXAI_V4ActionGate'",""))==1 and select(2,s:gsub("rawset%(_G,'BGXAI_V4ActionRun'",""))==1)
check('no forced action cancellation',s:find('ClearActions(',1,true)==nil and s:find('EEex_Action_ExecuteResponseStringOnAIBaseInstantly(',1,true)==nil)
check('no direct FindTraps command',s:find("queue,'FindTraps()",1,true)==nil)
check('resume gate before the candidate',s:find('if S.trapResume[id] then',1,true)<s:find('local candidate=prove(actor',1,true))
check('resume state reset',s:find('S.trapResume={}',1,true)~=nil)
check('resume counter published',s:find('findTrapsRestartsObserved=S.trapResumeObserved',1,true)~=nil)
local modals=between(s,'local function gearModalAllowed(actor)','local ORDINARY_MELEE=')
local factory=assert((loadstring or load)('return function(native)\n'..modals..'\nreturn isolated,gearModalAllowed\nend'))()
local flags={}
local function native(query)
 if query=='ModalState(NONE)' then return flags.modal=='NONE' end
 if query=='ModalState(DETECTTRAPS)' then return flags.modal=='DETECTTRAPS' end
 if query=='!InPartySlot(Myself,0)' then return not flags.player1 end
 if query=='CombatCounter(0)' then return not flags.combat end
 if query=='!See([EVILCUTOFF])' then return not flags.enemy end
 if query=='!GlobalTimerNotExpired("MO_SpellCast","LOCALS")' then return not flags.eps end
 if query=='!StateCheck(Myself,STATE_PANIC)' then return not flags.panic end
 if query=='!StateCheck(Myself,STATE_HELPLESS)' then return not flags.helpless end
 error('unexpected native query '..query)
end
local isolated,modalAllowed=factory(native)
local function pass(modal,opts)
 flags={modal=modal}
 for k,v in pairs(opts or {}) do flags[k]=v end
 return isolated({})
end
check('idle none gear allowed',pass('NONE'))
check('active DETECTTRAPS gear allowed',pass('DETECTTRAPS'))
check('stealth modal denied',not pass('STEALTH'))
check('turn undead modal denied',not pass('TURNUNDEAD'))
check('player1 manual preserved',not pass('DETECTTRAPS',{player1=true}))
check('enemy interrupts gear',not pass('DETECTTRAPS',{enemy=true}))
check('combat interrupts gear',not pass('DETECTTRAPS',{combat=true}))
check('EPS pending interrupts gear',not pass('DETECTTRAPS',{eps=true}))
check('panic interrupts gear',not pass('DETECTTRAPS',{panic=true}))
check('helpless interrupts gear',not pass('DETECTTRAPS',{helpless=true}))
local contextCode=between(s,'local function context(actor,phase)','local function native(condition,actor)')
local makeCtx=assert((loadstring or load)('return function(fld,int)\n'..contextCode..'\nreturn context\nend'))()
local ctx=makeCtx(function(o,k)return o and o[k]end,
 function(n,a,b)return type(n)=='number' and n%1==0 and n>=a and n<=b end)
local actor={m_id=24,m_curAction={m_actionID=0},m_queuedActions={m_nCount=0},
 m_bNoInterrupt=0,m_bInActionExecution=0}
check('idle TRIGGER context accepted',ctx(actor,'TRIGGER')==24)
actor.m_curAction.m_actionID=13
check('active native findtraps action not cancelled',ctx(actor,'TRIGGER')==nil)
actor.m_curAction.m_actionID=472
check('only own 472 ACTION context accepted',ctx(actor,'ACTION')==24)
actor.m_curAction.m_actionID=0;actor.m_queuedActions.m_nCount=1
check('queued commands cannot be superseded',ctx(actor,'TRIGGER')==nil)
actor.m_queuedActions.m_nCount=0;actor.m_bNoInterrupt=1
check('noninterruptible action protected',ctx(actor,'TRIGGER')==nil)
actor.m_bNoInterrupt=0;actor.m_bInActionExecution=1
check('executing action protected',ctx(actor,'TRIGGER')==nil)
-- Directly execute production trigger function with only mocked engine globals.
local triggerCode=between(s,'local function trigger()','local function parsedNativeAction(')
local factoryTrigger=assert((loadstring or load)(
 'return function(S,fld,int,pendingGate,context,combatCandidate,prove,native,diagnostic)\n'..
 'local triggerEvaluatedInSession=true\n'..triggerCode..'\nreturn trigger\nend'))()
local obj={m_id=123}
local previous=rawget(_G,'EEex_LuaTrigger_Object')
rawset(_G,'EEex_LuaTrigger_Object',obj)
local state={active=true,frozen={},trapResume={[123]={item='BOW05'}},
 trapResumeObserved=0,pending={},combatArm={},combatLast={},
 seenActors={[123]=true}}
local resumed=false
local calls=0
local statuses={}
local trigger=factoryTrigger(state,function(o,k)return o and o[k]end,
 function(n,a,b)return type(n)=='number' and n%1==0 and n>=a and n<=b end,
 function()return false end,
 function()calls=calls+1;return nil end,
 function()error('no combat while waiting trap restart')end,
 function()error('no equip candidate before trap restart')end,
 function(q)
  if q~='ModalState(DETECTTRAPS)' then error('unexpected '..q)end
  return resumed
 end,
 function(x)statuses[#statuses+1]=x end)
check('waiting pending restore makes no orders',trigger()==false and calls==0 and state.trapResume[123]~=nil)
resumed=true
check('existing FindTraps observed, releases gate',
 trigger()==false and calls==1 and state.trapResume[123]==nil and state.trapResumeObserved==1)
rawset(_G,'EEex_LuaTrigger_Object',previous)
print('V5G total '..count..' PASS')
