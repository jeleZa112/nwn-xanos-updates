-- Executes REAL V5B actor staging algorithm in Lua5.3/5.4/LuaJIT.
-- All simulated items/actors are test input, never an engine write.
local srcPath='BGXAI/BUILD/WEAPON_INVENTORY_PRIORITY_V4_20261126/M_BGXAW_V5B_SOURCE_ONLY.lua'
local f=assert(io.open(srcPath,'rb'));local src=f:read('*a');f:close()
local first=assert(src:find('local PROF_STAT={',1,true))
local last=assert(src:find('local function prove(actor,phase)',first,true))
local code='return function(fld,int,simpleUsableItem,rejectItem,diagnostic,S)\n'..
 src:sub(first,last-1)..'\nreturn nextCandidate,prepareAmmo,prepareLauncher,prepareShield\nend'
local factory=assert((loadstring or load)(code))()
local data,diag={},{}
local S={done={}}
local function fld(o,k)return o and o[k]end
local function int(x,lo,hi)return type(x)=='number' and x==x and x%1==0 and x>=lo and x<=hi end
local function simple(_,r,role)
 local m=data[r]
 if m and m.role==(role or 'MELEE') then return true,m end
 return false
end
local function diagnostic(x) diag[#diag+1]=x end
local function rejectItem(_,why)diag[#diag+1]=why;return false end
local choose,ammo,launcher,shield=factory(fld,int,simple,rejectItem,diagnostic,S)
local function actor(id,pips)
 return {m_id=id,stats=pips,getActiveStats=function(self)return self.stats end}
end
local function bag()
 local b={}
 for i=0,38 do b[i]={empty=true} end
 return b
end
local function put(b,slot,ref,amount,flags)
 b[slot]={empty=false,resref=ref,flags=flags or 0,a=amount or 0,b=0,c=0}
end
local function register(ref,role,prof,other)
 local m={role=role,proficiency=prof,twoHanded=false}
 for k,v in pairs(other or {})do m[k]=v end
 data[ref]=m
end
local function expect(c,k,ref,dest)
 assert(c~=nil,k..': no candidate')
 assert(c.kind==k,k..': unexpected kind '..tostring(c.kind))
 assert(c.resref==ref,k..': got '..tostring(c.resref)..' expected '..ref)
 assert(c.targetSlot==dest,k..': unexpected destination '..tostring(c.targetSlot))
end
local count=0
local function run(label,fn)
 data={};diag={};S.done={}
 fn()
 count=count+1
 print('PASS '..label)
end
run('Khalid stages melee first, then arrows, then bow; no queue overwrite',function()
 register('SW1H04','MELEE',90)
 register('BOW05','LAUNCHER',104,{twoHanded=true,launcherRequired=1})
 register('AROW01','AMMO',0,{launcherRequired=1})
 local a=actor(1,{m_nProficiencyLongSword=2,m_nProficiencyLongBow=1})
 local b=bag();put(b,24,'SW1H04');put(b,25,'BOW05');put(b,26,'AROW01',20)
 expect(choose(a,b),'MELEE','SW1H04',35)
 S.done[1]={MELEE=true};put(b,35,'SW1H04');b[24]={empty=true}
 expect(choose(a,b),'AMMO','AROW01',11)
 S.done[1].AMMO=true;put(b,11,'AROW01',20);b[26]={empty=true}
 expect(choose(a,b),'LAUNCHER','BOW05',36)
 S.done[1].LAUNCHER=true;put(b,36,'BOW05');b[25]={empty=true}
 assert(choose(a,b)==nil,'must not equip shield while bow is in quickslot')
end)
run('Imoen shortbow stages ammo without melee candidate',function()
 register('BOW02','LAUNCHER',105,{twoHanded=true,launcherRequired=1})
 register('AROW01','AMMO',0,{launcherRequired=1})
 local a=actor(300,{m_nProficiencyShortBow=1,m_nProficiencyShortSword=1})
 local b=bag();put(b,18,'BOW02');put(b,19,'AROW01',20)
 expect(choose(a,b),'AMMO','AROW01',11)
 S.done[300]={AMMO=true};put(b,11,'AROW01',20);b[19]={empty=true}
 expect(choose(a,b),'LAUNCHER','BOW02',35)
end)
run('Imoen short sword stages first even if shortbow exists',function()
 register('SW1H08','MELEE',91)
 register('BOW02','LAUNCHER',105,{twoHanded=true,launcherRequired=1})
 register('AROW01','AMMO',0,{launcherRequired=1})
 local a=actor(301,{m_nProficiencyShortSword=1,m_nProficiencyShortBow=1})
 local b=bag();put(b,20,'SW1H08');put(b,21,'BOW02');put(b,22,'AROW01',20)
 expect(choose(a,b),'MELEE','SW1H08',35)
end)
run('Ranged already in quickslot must not veto usable spare melee',function()
 register('SW1H08','MELEE',91)
 register('BOW02','LAUNCHER',105,{twoHanded=true,launcherRequired=1})
 local a=actor(302,{m_nProficiencyShortSword=1,m_nProficiencyShortBow=1})
 local b=bag();put(b,35,'BOW02');put(b,18,'SW1H08')
 expect(choose(a,b),'MELEE','SW1H08',36)
end)
run('No ammo in backpack or quiver blocks bow stage',function()
 register('BOW05','LAUNCHER',104,{twoHanded=true,launcherRequired=1})
 local a=actor(4,{m_nProficiencyLongBow=1})
 local b=bag();put(b,24,'BOW05')
 assert(choose(a,b)==nil,'unloaded launcher is not prepared')
end)
run('Wrong ammo category crossbow bolts cannot feed bow',function()
 register('BOW05','LAUNCHER',104,{twoHanded=true,launcherRequired=1})
 register('BOLT01','AMMO',0,{launcherRequired=2})
 local a=actor(5,{m_nProficiencyLongBow=1})
 local b=bag();put(b,24,'BOW05');put(b,25,'BOLT01',20)
 assert(choose(a,b)==nil,'mismatched bolt must not become bow ammo')
end)
run('Crossbow with bolts and sling with bullets use category mapping',function()
 register('XBOW01','LAUNCHER',103,{twoHanded=true,launcherRequired=2})
 register('BOLT01','AMMO',0,{launcherRequired=2})
 register('SLNG01','LAUNCHER',107,{launcherRequired=3})
 register('BULL01','AMMO',0,{launcherRequired=3})
 local a=actor(6,{m_nProficiencyCrossbow=1})
 local b=bag();put(b,24,'XBOW01');put(b,25,'BOLT01',10)
 expect(choose(a,b),'AMMO','BOLT01',11)
 local c=actor(7,{m_nProficiencySling=2})
 local d=bag();put(d,18,'SLNG01');put(d,19,'BULL01',12)
 expect(choose(c,d),'AMMO','BULL01',11)
end)
run('Shield only when compatible one-hand melee already equipped',function()
 register('SW1H04','MELEE',90)
 register('SHLD03A','SHIELD',0)
 local a=actor(8,{m_nProficiencyLongSword=2})
 local b=bag();put(b,35,'SW1H04');put(b,18,'SHLD03A')
 expect(choose(a,b),'SHIELD','SHLD03A',9)
end)
run('Shield excluded if quarterstaff quickslot exists',function()
 register('STAF01','MELEE',102,{twoHanded=true})
 register('SHLD03A','SHIELD',0)
 local a=actor(9,{m_nProficiencyQuarterStaff=1})
 local b=bag();put(b,35,'STAF01');put(b,18,'SHLD03A')
 assert(choose(a,b)==nil,'twohand item forbids shield')
end)
run('Shield excluded if bow exists as an alternative quickslot',function()
 register('SW1H04','MELEE',90)
 register('BOW05','LAUNCHER',104,{twoHanded=true,launcherRequired=1})
 register('SHLD03A','SHIELD',0)
 local a=actor(10,{m_nProficiencyLongSword=2,m_nProficiencyLongBow=1})
 local b=bag();put(b,35,'SW1H04');put(b,36,'BOW05');put(b,18,'SHLD03A')
 assert(choose(a,b)==nil,'shield risk with ranged quickslot')
end)
run('Multiple eligible arrow stacks require HOLD no arbitrary choice',function()
 register('BOW05','LAUNCHER',104,{twoHanded=true,launcherRequired=1})
 register('AROW01','AMMO',0,{launcherRequired=1})
 register('AROW02','AMMO',0,{launcherRequired=1})
 local a=actor(11,{m_nProficiencyLongBow=1})
 local b=bag();put(b,20,'BOW05');put(b,21,'AROW01',20);put(b,22,'AROW02',12)
 assert(choose(a,b)==nil,'multiple ammo types no arbitrary ranking')
end)
run('Duplicate ammo resref cannot be moved by ambiguous XEquipItem',function()
 register('BOW05','LAUNCHER',104,{twoHanded=true,launcherRequired=1})
 register('AROW01','AMMO',0,{launcherRequired=1})
 local a=actor(12,{m_nProficiencyLongBow=1})
 local b=bag();put(b,18,'BOW05');put(b,19,'AROW01',20);put(b,20,'AROW01',10)
 assert(choose(a,b)==nil,'ambiguous ammo resref')
end)
run('All four ammo slots occupied and incompatible -> HOLD',function()
 register('BOW05','LAUNCHER',104,{twoHanded=true,launcherRequired=1})
 register('AROW01','AMMO',0,{launcherRequired=1})
 local a=actor(13,{m_nProficiencyLongBow=1})
 local b=bag();put(b,18,'BOW05');put(b,19,'AROW01',20)
 for i=11,14 do put(b,i,'BOLT01',20) end
 assert(choose(a,b)==nil,'no free quiver; no overwrite')
end)
run('Existing better melee weapon retained, shield still eligible',function()
 register('SW1H04','MELEE',90)
 register('MACE01','MELEE',101)
 register('SHLD03A','SHIELD',0)
 local a=actor(14,{m_nProficiencyLongSword=2,m_nProficiencyMace=1})
 local b=bag();put(b,35,'SW1H04');put(b,18,'MACE01');put(b,19,'SHLD03A')
 expect(choose(a,b),'SHIELD','SHLD03A',9)
end)
run('Manual equip modes consumed only after physical proof',function()
 register('SW1H04','MELEE',90)
 register('BOW05','LAUNCHER',104,{twoHanded=true,launcherRequired=1})
 register('AROW01','AMMO',0,{launcherRequired=1})
 local a=actor(15,{m_nProficiencyLongSword=2,m_nProficiencyLongBow=1})
 local b=bag();put(b,35,'SW1H04');put(b,18,'SW1H04')
 put(b,19,'BOW05');put(b,20,'AROW01',20)
 S.done[15]={MELEE=true}
 expect(choose(a,b),'AMMO','AROW01',11)
 S.done[15].AMMO=true
 -- User removes ammo: the same kind cannot be repeated this session.
 assert(ammo(a,b,nil)==nil)
end)
run('No actor ID hardcoding: identical profile yields identical planner',function()
 register('BOW02','LAUNCHER',105,{twoHanded=true,launcherRequired=1})
 register('AROW01','AMMO',0,{launcherRequired=1})
 local b=bag();put(b,18,'BOW02');put(b,19,'AROW01',30)
 local c=choose(actor(901,{m_nProficiencyShortBow=1}),b)
 local d=choose(actor(2134567,{m_nProficiencyShortBow=1}),b)
 expect(c,'AMMO','AROW01',11);expect(d,'AMMO','AROW01',11)
end)
local forbidden={'ClearActions(', 'FillSlot(', 'manualRearmGate(',
  'EEex_Action_AddSpriteStartedActionListener('}
for _,bad in ipairs(forbidden) do
 assert(not src:find(bad,1,true),'unsafe legacy action in source '..bad)
end
assert(src:find("CombatCounter(0)",1,true),'combat hard guard missing')
assert(src:find('if S.frozen[id] then return false end',1,true),'actor freeze must exist')
assert(src:find('if not done.AMMO then',1,true),'ammo stage missing')
assert(src:find('if not done.SHIELD then',1,true),'shield stage missing')
assert(src:find('XEquipItem(',1,true),'real native385 transport missing')
print('BGXAI_V5B_MULTICLASS_IDLE_STAGING_SOURCE_PASS cases='..count)
