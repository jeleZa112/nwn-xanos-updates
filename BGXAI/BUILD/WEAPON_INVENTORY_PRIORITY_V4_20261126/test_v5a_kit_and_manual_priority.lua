-- V5A production-source regression: correct current ACTOR kit and never
-- rearm equipment manually removed by the player. Tests execute the ACTUAL
-- extracted Lua function body, not a separate reimplementation.
local path='BGXAI/BUILD/WEAPON_INVENTORY_PRIORITY_V4_20261126/M_BGXAW_V5A_SOURCE_ONLY.lua'
local f=assert(io.open(path,'rb'))
local src=f:read('*a');f:close()
local a=assert(src:find('local KIT_MASK_FOR_ACTOR=',1,true))
local b=assert(src:find('local function simpleUsableItem(actor,name)',a,true))
local factory=assert((loadstring or load)(
 'return function(fld,int,bit,rejectItem)\n'..
 src:sub(a,b-1)..'\nreturn kitRestrictionAllowed\nend'))()
local rejects={}
local function fld(o,k)return o and o[k] end
local function int(n,lo,hi)return type(n)=='number' and n==n and n%1==0 and n>=lo and n<=hi end
local function bit(n,b)return math.floor(n/2^b)%2==1 end
local function reject(name,reason,detail)
 rejects[#rejects+1]=reason
 return false
end
local check=factory(fld,int,bit,reject)
local count=0
local function assertCheck(description,raw,bytes,expected,expectedReason)
 rejects={}
 local actor={stats={m_nKit=raw},getActiveStats=function(self)return self.stats end}
 local allowed=check(actor,{kit=bytes},'GENERIC')
 assert(allowed==expected,description..': allowed mismatch')
 if expectedReason then
  assert(rejects[1]==expectedReason,description..': rejection '..tostring(rejects[1]))
 else assert(#rejects==0,description..': unexpected rejection') end
 count=count+1
 print('PASS '..description)
end
local function K(x1,x2,x3,x4)return {x1 or 0,x2 or 0,x3 or 0,x4 or 0} end
-- LIVE: Khalid and Jagan have derived m_nKit=0x4000, ordinary
-- SW1H04 contains other-kit masks. Ignore unrelated bits.
assertCheck('Trueclass allows unrelated fighter kit flags',0x4000,K(0,0,0,63),true)
assertCheck('Trueclass allows unrelated thief / bard flags',0x4000,K(0,255,0,0),true)
assertCheck('Trueclass allows unrelated priest flags',0x4000,K(255,0,0,0),true)
assertCheck('Trueclass allows unrelated specialist flags',0x4000,K(0,0,63,0),true)
assertCheck('Trueclass rejects ALL NO KIT bit',0x4000,K(0,0,64,0),false,'ACTOR_SPECIFIC_KIT_RESTRICTED')
assertCheck('NONE also rejects ALL NO KIT bit',0x0,K(0,0,64,0),false,'ACTOR_SPECIFIC_KIT_RESTRICTED')
assertCheck('NONE allows unrelated flags',0x0,K(0,255,0,255),true)
-- Known standard kits have individual masks; no blanket rejection.
local examples={
 {0x4001,4,0,'Berserker'}, {0x4002,4,1,'WizardSlayer'},
 {0x4003,4,2,'Kensai'}, {0x4004,4,3,'Cavalier'},
 {0x4005,4,4,'Inquisitor'}, {0x4006,4,5,'UndeadHunter'},
 {0x4008,2,0,'Stalker'}, {0x4009,2,1,'Beastmaster'},
 {0x400A,2,2,'Assassin'}, {0x400B,2,3,'BountyHunter'},
 {0x400C,2,4,'Swashbuckler'}, {0x400D,2,5,'Blade'},
 {0x400E,2,6,'Jester'}, {0x400F,2,7,'Skald'},
 {0x4010,1,3,'Totemic'}, {0x4011,1,4,'Shapeshifter'},
 {0x4012,1,5,'Avenger'}, {0x4013,1,0,'Talos'},
 {0x4014,1,1,'Helm'}, {0x4015,1,2,'Lathander'}
}
for _,row in ipairs(examples) do
 local raw,slot,kbit,name=row[1],row[2],row[3],row[4]
 local excl=K();excl[slot]=2^kbit
 assertCheck(name..' matching bit blocks',raw,excl,false,'ACTOR_SPECIFIC_KIT_RESTRICTED')
 local unrelated=K();unrelated[(slot%4)+1]=255
 assertCheck(name..' unrelated bits allowed',raw,unrelated,true)
end
assertCheck('Custom kit conservatively blocked',0x4FFF,K(),false,'KIT_UNKNOWN_REQUIRE_ENGINE_USABILITY_PROOF')
assertCheck('Unknown Archer conservatively blocked',0x4007,K(),false,'KIT_UNKNOWN_REQUIRE_ENGINE_USABILITY_PROOF')
assertCheck('Non numeric kit blocked', '4000',K(),false,'KIT_ACTOR_ID_UNAVAILABLE')
assertCheck('Missing item kit bytes blocked',0x4000,nil,false,'KIT_HEADER_MISSING')
local actorNoStats={m_id=55}
assert(check(actorNoStats,{kit=K()},'GENERIC')==false,'no stats must HOLD');count=count+1
local actorEmpty={getActiveStats=function()return {} end}
assert(check(actorEmpty,{kit=K()},'GENERIC')==false,'no kit stat must HOLD');count=count+1
-- Do not just change a label: verify that the actual trigger cannot invoke
-- the prior manual re-arm and that the state object has no rearm counters.
assert(src:find('if S.consumed%[id%] then return false end')~=nil,'consumed actor must not rearm')
assert(not src:find('manualRearmGate',1,true),'manual rearm gate still present')
assert(not src:find('MANUAL_BACKPACK_REARM',1,true),'manual move still rearmed')
assert(not src:find('S.rearms',1,true),'dead rearm state still present')
assert(not src:find('S.rearmChecks',1,true),'dead manual counter still present')
assert(src:find('CombatCounter(0)',1,true),'combat guard must stay intact')
assert(src:find('!See([EVILCUTOFF])',1,true),'visible enemy guard must stay intact')
assert(src:find('XEquipItem(',1,true),'old native physical equip transport missing')
assert(not src:find('ClearActions(',1,true),'must never clear attack queue')
assert(not src:find('FillSlot(',1,true),'must never overwrite or delete')
count=count+10
print('BGXAI_V5A_ACTOR_KIT_AND_MANUAL_OVERRIDE_SOURCE_TESTS_PASS count='..count)
