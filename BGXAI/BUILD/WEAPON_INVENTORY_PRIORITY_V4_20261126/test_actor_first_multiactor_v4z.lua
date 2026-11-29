-- Actor-first V4Z: real production selection logic, isolated from EEex.
-- This does NOT claim gameplay proof: verifies algorithm over multiple actor
-- stats/equipment topologies in Lua5.3, Lua5.4 and LuaJIT.
local path='BGXAI/BUILD/WEAPON_INVENTORY_PRIORITY_V4_20261126/M_BGXAW_V4Z_SOURCE_ONLY.lua'
local file=assert(io.open(path,'rb'))
local src=file:read('*a');file:close()
local first=assert(src:find('local PROF_STAT={',1,true))
local last=assert(src:find('local function prove(actor,phase)',first,true))
local source=src:sub(first,last-1)
local compiled='return function(fld,int,simpleUsableItem,rejectItem,diagnostic)\n'..
               source..'\nreturn inventoryCandidate\nend'
local loadFn=load or loadstring
local factory=assert(loadFn(compiled))()
local meta={}
local diagnostics={}
local function fld(o,k)return o and o[k] end
local function int(x,a,b)return type(x)=='number' and x==x and x%1==0 and x>=a and x<=b end
local function eligible(_,name)
 local m=meta[name]
 if m then return true,m end
 return false
end
local function reject(_,why)diagnostics[#diagnostics+1]=why;return false end
local function diag(why)diagnostics[#diagnostics+1]=why end
local choose=factory(fld,int,eligible,reject,diag)
local function actor(id,pips)
 return {m_id=id,stats=pips,getActiveStats=function(self)return self.stats end}
end
local function bag()
 local t={}
 for i=0,38 do t[i]={empty=true} end
 return t
end
local function item(t,slot,ref,flags,a,b,c)
 t[slot]={empty=false,resref=ref,flags=flags or 0,a=a or 0,b=b or 0,c=c or 0}
end
local function run(label,fn)
 diagnostics={}
 meta={}
 fn()
 print('PASS '..label)
end
local count=0
local function pass(ok,label)
 count=count+1
 assert(ok,label)
end
run('Khalid: sword pips2 > staff pips0',function()
 meta.STAF01={proficiency=102,twoHanded=true}
 meta.SW1H04={proficiency=90,twoHanded=false}
 local a=actor(139266124,{m_nProficiencyLongSword=2,m_nProficiencyQuarterStaff=0})
 local b=bag();item(b,24,'STAF01');item(b,25,'SW1H04')
 local c=choose(a,b)
 pass(c and c.resref=='SW1H04' and c.slot==25 and c.targetSlot==35,'actor-first sword')
end)
run('Different actor: mace pips2 > staff pips1',function()
 meta.MACE01={proficiency=101,twoHanded=false}
 meta.STAF01={proficiency=102,twoHanded=true}
 local a=actor(40001,{m_nProficiencyMace=2,m_nProficiencyQuarterStaff=1})
 local b=bag();item(b,18,'STAF01');item(b,33,'MACE01')
 local c=choose(a,b)
 pass(c and c.resref=='MACE01' and c.targetSlot==35,'multiactor mace')
end)
run('Occupied slot35: first free is slot36; no overwrite',function()
 meta.STAF01={proficiency=102,twoHanded=true}
 meta.MACE01={proficiency=101,twoHanded=false}
 local a=actor(40002,{m_nProficiencyQuarterStaff=1,m_nProficiencyMace=2})
 local b=bag();item(b,35,'STAF01');item(b,25,'MACE01')
 local c=choose(a,b)
 pass(c and c.targetSlot==36 and b[35].resref=='STAF01','first empty slot')
end)
run('Full weapon slots: preserve all weapons',function()
 meta.STAF01={proficiency=102,twoHanded=true}
 meta.MACE01={proficiency=101,twoHanded=false}
 local a=actor(40003,{m_nProficiencyMace=2,m_nProficiencyQuarterStaff=0})
 local b=bag();for j=35,38 do item(b,j,'STAF01') end;item(b,25,'MACE01')
 pass(choose(a,b)==nil,'full quickslots must HOLD')
end)
run('Equal best pips of two distinct backpack weapons: HOLD',function()
 meta.STAF01={proficiency=102,twoHanded=true}
 meta.MACE01={proficiency=101,twoHanded=false}
 local a=actor(40004,{m_nProficiencyMace=2,m_nProficiencyQuarterStaff=2})
 local b=bag();item(b,24,'STAF01');item(b,25,'MACE01')
 pass(choose(a,b)==nil,'tie must HOLD, no arbitrary item')
end)
run('Occupied shield prohibits twohander; onehand allowed',function()
 meta.STAF01={proficiency=102,twoHanded=true}
 meta.MACE01={proficiency=101,twoHanded=false}
 local a=actor(40005,{m_nProficiencyMace=1,m_nProficiencyQuarterStaff=2})
 local b=bag();item(b,9,'SHLD03A');item(b,24,'STAF01');item(b,25,'MACE01')
 local c=choose(a,b)
 pass(c and c.resref=='MACE01','shield prevents twohander')
end)
run('Existing weapon has >= pips: keep current',function()
 meta.STAF01={proficiency=102,twoHanded=true}
 meta.MACE01={proficiency=101,twoHanded=false}
 local a=actor(40006,{m_nProficiencyMace=1,m_nProficiencyQuarterStaff=2})
 local b=bag();item(b,35,'STAF01');item(b,25,'MACE01')
 pass(choose(a,b)==nil,'retain better equipped weapon')
end)
run('Unknown active proficiency stat: fail closed',function()
 meta.MACE01={proficiency=101,twoHanded=false}
 local a=actor(40007,{})
 local b=bag();item(b,25,'MACE01')
 pass(choose(a,b)==nil,'no guessed proficiency')
end)
run('Unknown proficiency mapping: fail closed',function()
 meta.MACE01={proficiency=255,twoHanded=false}
 local a=actor(40008,{m_nProficiencyMace=5})
 local b=bag();item(b,25,'MACE01')
 pass(choose(a,b)==nil,'no unknown proficiency type')
end)
run('Duplicate RESREF inventory instances: HOLD',function()
 meta.MACE01={proficiency=101,twoHanded=false}
 local a=actor(40009,{m_nProficiencyMace=1})
 local b=bag();item(b,24,'MACE01');item(b,25,'MACE01')
 pass(choose(a,b)==nil,'unique exact weapon is required')
end)
run('Nonzero charges: no ordinary melee dispatch',function()
 meta.MACE01={proficiency=101,twoHanded=false}
 local a=actor(40010,{m_nProficiencyMace=1})
 local b=bag();item(b,24,'MACE01',0,1)
 pass(choose(a,b)==nil,'charges unknown')
end)
run('No hardcoded actor name/id: any current actor accepted',function()
 meta.MACE01={proficiency=101,twoHanded=false}
 local b=bag();item(b,24,'MACE01')
 local c1=choose(actor(40011,{m_nProficiencyMace=1}),b)
 local c2=choose(actor(65536,{m_nProficiencyMace=1}),b)
 pass(c1 and c2 and c1.resref==c2.resref,'different actors same compatible choice')
end)
print('BGXAI_V4Z_ACTOR_FIRST_MULTIACTOR_TESTS_PASS count='..count)
