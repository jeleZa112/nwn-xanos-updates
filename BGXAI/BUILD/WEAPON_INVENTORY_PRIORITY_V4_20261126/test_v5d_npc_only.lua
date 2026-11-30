-- Execute production V5D actor exclusion, extracted in place from native Lua source.
-- Mock natives never touch game. All actors except party slot0 remain eligible.
local path='BGXAI/BUILD/WEAPON_INVENTORY_PRIORITY_V4_20261126/M_BGXAW_V5D_SOURCE_ONLY.lua'
local bafPath='BGXAI/BUILD/WEAPON_INVENTORY_PRIORITY_V4_20261126/BGXAI_V5D_NPC_ONLY_LUAACTION_SOURCE_ONLY.baf'
local f=assert(io.open(path,'rb'));local s=f:read('*a');f:close()
f=assert(io.open(bafPath,'rb'));local baf=f:read('*a');f:close()
local first=assert(s:find('local function isolated(actor)',1,true))
local last=assert(s:find('local ORDINARY_MELEE={',first,true))
local literal=s:sub(first,last-1)
local factory=assert((loadstring or load)('return function(native)\n'..literal..'\nreturn isolated\nend'))()
local count=0
local function run(label,fn)fn();count=count+1;print('PASS '..label)end
local function probe(natives,actor)
 local calls={}
 local function native(condition,a)
  assert(a==actor)
  calls[#calls+1]=condition
  if a.partySlot==0 and condition=='!InPartySlot(Myself,0)' then return false end
  if a.blocked and a.blocked==condition then return false end
  return true
 end
 return factory(native)(actor),calls
end
run('Player1 prohibited before any scene and inventory checks',function()
 local yes,calls=probe(nil,{partySlot=0})
 assert(not yes and #calls==1 and calls[1]=='!InPartySlot(Myself,0)')
end)
run('Imoen in party slot4 allowed to pass equipment eligibility guard',function()
 local yes,calls=probe(nil,{partySlot=4})
 assert(yes and #calls==7 and calls[1]=='!InPartySlot(Myself,0)')
end)
run('Khalid in party slot2 eligible like any NPC',function()
 local yes=probe(nil,{partySlot=2})
 assert(yes)
end)
run('Other party slots 1,3,5 eligible, no name checks',function()
 for _,slot in ipairs({1,3,5}) do
  local yes=probe(nil,{partySlot=slot})
  assert(yes,'party slot '..slot..' must remain allowed')
 end
end)
run('Imoen find-traps modal still blocked by existing safe idle guard',function()
 local yes,calls=probe(nil,{partySlot=4,blocked='ModalState(NONE)'})
 assert(not yes and calls[5]=='ModalState(NONE)')
end)
run('Any NPC in combat still blocked',function()
 local yes,calls=probe(nil,{partySlot=4,blocked='CombatCounter(0)'})
 assert(not yes and calls[2]=='CombatCounter(0)')
end)
run('Any NPC with enemy visible still blocked',function()
 local yes,calls=probe(nil,{partySlot=2,blocked='!See([EVILCUTOFF])'})
 assert(not yes and calls[3]=='!See([EVILCUTOFF])')
end)
run('V5D BAF requires positive party membership and negative slot0',function()
 assert(baf:find('InParty(Myself)\n  !InPartySlot(Myself,0)',1,true))
 assert(baf:find('ActionListEmpty()',1,true))
 assert(baf:find('BGXAI_V4ActionGate',1,true))
 assert(baf:find('BGXAI_V4ActionRun',1,true))
end)
run('V5D BAF one block appended below EPS, no direct script replacement',function()
 assert(baf:find('EXTEND_TOP',1,true)==nil)
 assert(baf:find('RESPONSE #100',1,true))
 assert(baf:find('EEex_LuaAction(',1,true))
 assert(select(2,baf:gsub('\nIF\n',''))==1)
 assert(select(2,baf:gsub('\nEND\n',''))==1)
end)
run('No magic actor ID, no character names or alternative combat attack action',function()
 -- Existing V5C has Khalid in explanatory comments, which is not a runtime name check.
 for _,bad in ipairs({'Name("IMOEN")','Name("KHALID")','139135050',
  'ActionOverride(', 'ClearActions(', 'SelectWeaponAbility(',
  'EEex_Action_AddSpriteStartedActionListener('}) do
  assert(not s:find(bad,1,true),'invasive or character-specific source '..bad)
 end
end)
run('V5D guard must run in BOTH native trigger and LuaAction context via prove',function()
 assert(s:find("local function prove(actor,phase)",1,true))
 assert(s:find("if not isolated(actor) then return nil end",1,true))
 assert(s:find("local candidate=prove(actor,'ACTION')",1,true))
 assert(s:find("local candidate=prove(actor,'TRIGGER')",1,true))
end)

-- Exercise the EXISTING production context() before isolated(): Imoen can
-- be held by movement/action/queue before ModalState(NONE) is ever evaluated.
local cStart=assert(s:find('local function context(actor,phase)',1,true))
local cEnd=assert(s:find('local function native(condition,actor)',cStart,true))
local cLiteral=s:sub(cStart,cEnd-1)
local cFactory=assert((loadstring or load)(
 'return function(fld,int)\n'..cLiteral..'\nreturn context\nend'))()
local function field(o,k)if o==nil then return nil end;return o[k]end
local function isInt(x,a,b)
 return type(x)=='number' and x==x and x%1==0 and x>=a and x<=b
end
local function contextActor(action,q,noInterrupt,executing)
 return {m_id=12345,m_curAction={m_actionID=action},
  m_queuedActions={m_nCount=q},m_bNoInterrupt=noInterrupt,
  m_bInActionExecution=executing}
end
local ctx=cFactory(field,isInt)
run('context trigger permits only truly idle actor',function()
 local a=contextActor(0,0,0,0)
 assert(ctx(a,'TRIGGER')==12345)
end)
run('context trigger rejects movement action23 before modal gate',function()
 local a=contextActor(23,0,0,1)
 assert(ctx(a,'TRIGGER')==nil)
end)
run('context trigger rejects active attack and weapon-selection actions',function()
 for _,action in ipairs({105,92,134}) do
  local a=contextActor(action,0,0,1)
  assert(ctx(a,'TRIGGER')==nil,'action '..action..' must defer')
 end
end)
run('context trigger rejects queued action noInterrupt and execution',function()
 assert(ctx(contextActor(0,1,0,0),'TRIGGER')==nil)
 assert(ctx(contextActor(0,0,1,0),'TRIGGER')==nil)
 assert(ctx(contextActor(0,0,0,1),'TRIGGER')==nil)
end)
run('context action phase accepts only existing native LuaAction472',function()
 assert(ctx(contextActor(472,0,0,1),'ACTION')==12345)
 assert(ctx(contextActor(385,0,0,1),'ACTION')==nil)
 assert(ctx(contextActor(0,0,0,0),'ACTION')==nil)
end)
run('Imoen active trap modal is deferred after action context; no equip override',function()
 local a=contextActor(0,0,0,0);a.partySlot=4;a.blocked='ModalState(NONE)'
 assert(ctx(a,'TRIGGER')==12345)
 local yes,calls=probe(nil,a)
 assert(not yes and calls[#calls]=='ModalState(NONE)')
 assert(s:find("XEquipItem(",1,true) and s:find("data.op~=385",1,true))
 assert(not s:find("ModalState(DETECTTRAPS)",1,true))
end)
run('Imoen safe idle with trap mode off passes both existing gates',function()
 local a=contextActor(0,0,0,0);a.partySlot=4
 assert(ctx(a,'TRIGGER')==12345)
 local yes,calls=probe(nil,a)
 assert(yes,'isolated false; calls='..table.concat(calls,' | ')); assert(calls[5]=='ModalState(NONE)','modal gate call='..tostring(calls[5])); assert(calls[#calls]=='!StateCheck(Myself,STATE_HELPLESS)')
end)

print('BGXAI_V5D_NPC_ONLY_SOURCE_PASS cases='..count)
