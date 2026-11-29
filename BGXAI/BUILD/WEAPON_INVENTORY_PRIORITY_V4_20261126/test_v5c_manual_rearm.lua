-- Real V5C manualRearmGate implementation exercised with mock live-like inventory.
-- NO engine calls, commands or game writes. Reuses V4Z 3 stable idle scans.
local path='BGXAI/BUILD/WEAPON_INVENTORY_PRIORITY_V4_20261126/M_BGXAW_V5C_SOURCE_ONLY.lua'
local f=assert(io.open(path,'rb'));local source=f:read('*a');f:close()
local first=assert(source:find('local function inventorySignature(items)',1,true))
local last=assert(source:find('local function trigger()',first,true))
local factory=assert((loadstring or load)('return function(S,context,isolated,inventory,stableEqual,ref,int,diagnostic)\n'..
 source:sub(first,last-1)..'\nreturn manualRearmGate\nend'))()
local S,diagnostics,readCount={}, {},0
local function newSession()
 S={done={},provenByKind={},rearms={},rearmChecks={},tries={}}
 diagnostics={};readCount=0
end
local function isInt(x,a,b)return type(x)=='number' and x==x and x%1==0 and x>=a and x<=b end
local function ref(r)return type(r)=='string' and #r>=1 and #r<=8 and not r:find('[^%w_#%-]')end
local function context(a,phase)if phase=='TRIGGER' and a.idle then return a.m_id end end
local function isolated(a)return a.safe end
local function inventory(a)
 readCount=readCount+1
 if a.alternate and readCount%2==0 then return a.alternate end
 return a.slots
end
local function stableEqual(a,b)
 for i=0,38 do
  if not a[i] or not b[i] then return false end
  for _,k in ipairs({'empty','resref','flags','a','b','c'}) do
   if a[i][k]~=b[i][k] then return false end
  end
 end
 return true
end
local function say(s)diagnostics[#diagnostics+1]=s end
local gate
local function reset()
 newSession();gate=factory(S,context,isolated,inventory,stableEqual,ref,isInt,say)
end
local function bag()
 local s={};for i=0,38 do s[i]={empty=true}end;return s
end
local function put(s,slot,name,count)
 s[slot]={empty=false,resref=name,flags=1,a=count or 0,b=0,c=0}
end
local function actor(id)
 return {m_id=id,slots=bag(),idle=true,safe=true}
end
local function prove(a,kind,item,target)
 S.done[a.m_id]=S.done[a.m_id] or {};S.done[a.m_id][kind]=true
 S.provenByKind[a.m_id]=S.provenByKind[a.m_id] or {}
 S.provenByKind[a.m_id][kind]={item=item,targetSlot=target}
 S.tries[tostring(a.m_id)..':'..kind]=1
end
local n=0
local function run(label,f)
 reset();f();n=n+1;print('PASS '..label)
end
run('verified melee manual removal requires 3 stable idle scans',function()
 local a=actor(5);put(a.slots,19,'STAF01');prove(a,'MELEE','STAF01',35)
 assert(not gate(a,5));assert(not gate(a,5));assert(gate(a,5))
 assert(S.done[5].MELEE==nil and S.tries['5:MELEE']==0)
 assert(S.rearms[5].MELEE==1)
end)
run('no proof no manual rearm and no unrelated candidate',function()
 local a=actor(6);put(a.slots,19,'STAF01')
 for i=1,4 do assert(not gate(a,6)) end
 assert(S.rearms[6]==nil)
end)
run('not rearm when verified weapon still equipped',function()
 local a=actor(7);put(a.slots,35,'STAF01');prove(a,'MELEE','STAF01',35)
 for i=1,4 do assert(not gate(a,7)) end
 assert(S.done[7].MELEE)
end)
run('manual unequip with duplicate resref refuses ambiguous move',function()
 local a=actor(8);put(a.slots,19,'STAF01');put(a.slots,20,'STAF01')
 prove(a,'MELEE','STAF01',35)
 for i=1,4 do assert(not gate(a,8)) end
 assert(S.done[8].MELEE)
end)
run('busy manual action blocks all rearm attempts',function()
 local a=actor(9);a.idle=false;put(a.slots,19,'STAF01')
 prove(a,'MELEE','STAF01',35)
 for i=1,4 do assert(not gate(a,9)) end
 a.idle=true;a.safe=false
 for i=1,4 do assert(not gate(a,9)) end
 assert(S.done[9].MELEE)
end)
run('inventory mutation between polls resets stable fingerprint',function()
 local a=actor(10);put(a.slots,19,'STAF01')
 prove(a,'MELEE','STAF01',35)
 assert(not gate(a,10))
 put(a.slots,21,'MISC01')
 assert(not gate(a,10));assert(not gate(a,10));assert(gate(a,10))
end)
run('ammo rearm requires positive physical arrow count',function()
 local a=actor(11);put(a.slots,19,'AROW01',0)
 prove(a,'AMMO','AROW01',11)
 for i=1,4 do assert(not gate(a,11)) end
 assert(S.done[11].AMMO)
 put(a.slots,19,'AROW01',20)
 assert(not gate(a,11));assert(not gate(a,11));assert(gate(a,11))
 assert(S.done[11].AMMO==nil)
end)
run('shield and launcher keep separate proved-kind counters',function()
 local a=actor(12);put(a.slots,18,'SHLD03A')
 prove(a,'SHIELD','SHLD03A',9)
 prove(a,'LAUNCHER','BOW05',36)
 assert(not gate(a,12));assert(not gate(a,12));assert(gate(a,12))
 assert(S.done[12].SHIELD==nil and S.done[12].LAUNCHER==true)
end)
run('rearm hard capped at two repeats per actor and kind',function()
 local a=actor(13);put(a.slots,19,'STAF01')
 for repeatIndex=1,2 do
  prove(a,'MELEE','STAF01',35)
  assert(not gate(a,13));assert(not gate(a,13));assert(gate(a,13))
 end
 prove(a,'MELEE','STAF01',35)
 for i=1,5 do assert(not gate(a,13)) end
 assert(S.done[13].MELEE and S.rearms[13].MELEE==2)
end)
run('per actor isolated proof cannot rearm another actor',function()
 local a=actor(14);put(a.slots,19,'STAF01')
 prove(a,'MELEE','STAF01',35)
 for i=1,4 do assert(not gate(a,15)) end
 assert(S.done[14].MELEE)
end)
run('second native inventory read drift blocks rearm',function()
 local a=actor(16);put(a.slots,19,'STAF01')
 a.alternate=bag();put(a.alternate,18,'STAF01')
 prove(a,'MELEE','STAF01',35)
 for i=1,4 do assert(not gate(a,16)) end
 assert(S.done[16].MELEE)
end)
for _,x in ipairs({'ClearActions(', 'SelectWeaponAbility(', 'ActionOverride(',
 'EEex_Action_AddSpriteStartedActionListener('}) do
 assert(not source:find(x,1,true),'forbidden native action '..x)
end
print('V5C_SAFE_REARM_SOURCE_ONLY_PASS cases='..n)
