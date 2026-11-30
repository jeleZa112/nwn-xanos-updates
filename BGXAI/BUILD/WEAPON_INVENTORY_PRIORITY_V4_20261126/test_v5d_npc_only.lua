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
print('BGXAI_V5D_NPC_ONLY_SOURCE_PASS cases='..count)
