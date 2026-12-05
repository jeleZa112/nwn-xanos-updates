-- BGXAI current-V5G all-party *SOURCE* scope audit, never game/live proof.
-- Uses actual V5G source functions, not historical V5D/V5B fixtures.
local root='BGXAI/BUILD/WEAPON_INVENTORY_PRIORITY_V4_20261126/'
local path=root..'M_BGXAW_V5G_SOURCE_ONLY.lua'
local f=assert(io.open(path,'rb'));local source=f:read('*a');f:close()
local testCount=0
local function pass(name,ok)
 assert(ok,name);testCount=testCount+1;print('PASS V5G NPC scope '..name)
end
local function block(a,b)
 local first=assert(source:find(a,1,true),'missing: '..a)
 local last=assert(source:find(b,first+#a,true),'missing: '..b)
 return source:sub(first,last-1)
end
local scope=block('local function context(actor,phase)','local ORDINARY_MELEE=')
local factory=assert((loadstring or load)(
  'return function(fld,int,rawget,diagnostic)\n'..scope..
  '\nreturn context,isolated,gearModalAllowed\nend'))()
local actor={m_id=319,m_curAction={m_actionID=0},
 m_queuedActions={m_nCount=0},m_bNoInterrupt=0,m_bInActionExecution=0}
local env={partySlot=1,modal='NONE',combat=false,enemy=false,eps=false}
local old=rawget(_G,'EEex_Trigger_EvalConditionalStringAsAIBase')
rawset(_G,'EEex_Trigger_EvalConditionalStringAsAIBase',function(q,obj)
 assert(obj==actor,'must use the current native actor')
 if q=='!InPartySlot(Myself,0)' then return env.partySlot~=0 end
 if q=='ModalState(NONE)' then return env.modal=='NONE' end
 if q=='ModalState(DETECTTRAPS)' then return env.modal=='DETECTTRAPS' end
 if q=='CombatCounter(0)' then return not env.combat end
 if q=='!See([EVILCUTOFF])' then return not env.enemy end
 if q=='!GlobalTimerNotExpired("MO_SpellCast","LOCALS")' then return not env.eps end
 if q=='!StateCheck(Myself,STATE_PANIC)' or
    q=='!StateCheck(Myself,STATE_HELPLESS)' then return true end
 error('unexpected native guard '..q)
end)
local ctx,isolated= factory(function(o,k)return o and o[k]end,
 function(x,a,b) return type(x)=='number' and x%1==0 and x>=a and x<=b end,rawget,function()end)
for slot=1,5 do
 for _,modal in ipairs({'NONE','DETECTTRAPS'}) do
  actor.m_id=1000+slot;env.partySlot=slot;env.modal=modal
  actor.m_curAction.m_actionID=0;actor.m_queuedActions.m_nCount=0
  actor.m_bNoInterrupt=0;actor.m_bInActionExecution=0
  pass('party slot '..slot..' / '..modal,
       ctx(actor,'TRIGGER')==actor.m_id and isolated(actor))
 end
end
env.partySlot=0;env.modal='NONE'
pass('Player1 excluded by native party-slot guard',not isolated(actor))
env.partySlot=5;env.modal='STEALTH'
pass('other modal refused',not isolated(actor))
env.modal='NONE'
env.eps=true;pass('EPS pending blocks any NPC',not isolated(actor));env.eps=false
env.combat=true;pass('combat blocks gear on any NPC',not isolated(actor));env.combat=false
env.enemy=true;pass('visible hostile blocks gear on any NPC',not isolated(actor));env.enemy=false
actor.m_curAction.m_actionID=13
pass('active find-traps action is not cancelled',ctx(actor,'TRIGGER')==nil)
actor.m_curAction.m_actionID=23
pass('movement is not cancelled',ctx(actor,'TRIGGER')==nil)
actor.m_curAction.m_actionID=105
pass('attack round is not cancelled',ctx(actor,'TRIGGER')==nil)
actor.m_curAction.m_actionID=0;actor.m_queuedActions.m_nCount=1
pass('queued spell or command is not cancelled',ctx(actor,'TRIGGER')==nil)
rawset(_G,'EEex_Trigger_EvalConditionalStringAsAIBase',old)
local masks=block('local CLASS_RESTRICTION=','local function bit(n,b)')
local loadMasks=assert((loadstring or load)(
 'return function()\n'..masks..'\nreturn CLASS_RESTRICTION,RACE_RESTRICTION\nend'))()
local classes,races=loadMasks()
local c=0
for k in pairs(classes) do c=c+1 end
pass('class ids 1..21 have mapping',c==21)
for k=1,21 do pass('class '..k..' mapped',type(classes[k])=='table')end
local r=0
for k in pairs(races)do r=r+1 end
pass('races 1..7 have mapping',r==7)
for k=1,7 do pass('race '..k..' mapped',type(races[k])=='table')end
pass('new mod class not silently mapped',classes[99]==nil)
pass('new mod race not silently mapped',races[99]==nil)
local kitBlock=block('local KIT_MASK_FOR_ACTOR=','local function simpleUsableItem(actor,name,requiredRole)')
local kitFunction=assert((loadstring or load)(
 'return function(fld,int,bit,rejectItem)\n'..kitBlock..
 '\nreturn kitRestrictionAllowed\nend'))()
local denied={}
local kitAllowed=kitFunction(
 function(o,k)return o and o[k]end,
 function(x,a,b)return type(x)=='number' and x%1==0 and x>=a and x<=b end,
 function(n,b)return math.floor(n/2^b)%2==1 end,
 function(name,reason)denied[#denied+1]=reason;return false end)
local item={kit={0,0,0,0}}
local function checkKit(raw)
 local actor={getActiveStats=function()return {m_nKit=raw}end}
 denied={}
 return kitAllowed(actor,item,'ITEM01')
end
pass('ordinary trueclass allowed when item unrestricted',checkKit(0x4000))
pass('ordinary no-kit allowed when item unrestricted',checkKit(0))
pass('known thief kit allowed when item unrestricted',checkKit(0x400A))
pass('unknown mod kit fails closed',not checkKit(0x7fff) and
 denied[1]=='KIT_UNKNOWN_REQUIRE_ENGINE_USABILITY_PROOF')
pass('unmapped archer kit currently fails closed',not checkKit(0x4007) and
 denied[1]=='KIT_UNKNOWN_REQUIRE_ENGINE_USABILITY_PROOF')
pass('no hardcoded Imoen/Khalid/Jagan character name',
 not source:find('Name("IMOEN',1,true) and
 not source:find('Name("KHALID',1,true) and
 not source:find('Name("*GCLERIC',1,true))
pass('only core inventory slots are considered',
 source:find('for i=0,38 do',1,true) and
 source:find('for slot=18,33 do',1,true))
pass('not full target-specific DPR optimization',
 source:find('targetSpecificDPRRankingInstalled=false',1,true)~=nil)
pass('not automatic re-gear after intentional unequip',
 source:find('manualRearmEnabled=false',1,true)~=nil)
print('BGXAI V5G NPC scope audit PASS cases='..testCount..
 ' (mock/source only, NOT per-NPC runtime proof)')
