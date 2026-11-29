-- Executes the REAL EEex ITM V1 actor item-usability function in V5B.
-- Mock memory uses byte-exact 114-byte item headers + first 56-byte ext header.
-- Ensures bow/arrows/shield are not just a planner fiction.
local source='BGXAI/BUILD/WEAPON_INVENTORY_PRIORITY_V4_20261126/M_BGXAW_V5B_SOURCE_ONLY.lua'
local f=assert(io.open(source,'rb'));local s=f:read('*a');f:close()
local a=assert(s:find('local ORDINARY_MELEE={',1,true))
local b=assert(s:find('local PROF_STAT={',a,true))
local body=s:sub(a,b-1)
local rejected,mem,items={},{},{}
local function put8(ptr,at,v)mem[ptr+at]=v end
local function put16(ptr,at,v)put8(ptr,at,v%256);put8(ptr,at+1,math.floor(v/256)%256)end
local function put32(ptr,at,v)
 for i=0,3 do put8(ptr,at+i,math.floor(v/(256^i))%256)end
end
local function rawItem(name,typeId,proficiency,options)
 local o=options or {}
 local ptr=20000+#items*10000
 local n=0;for _ in pairs(items) do n=n+1 end
 ptr=20000+n*10000
 items[name]={ptr=ptr}
 for i=0,170 do put8(ptr,i,0) end
 for i,c in ipairs({'I','T','M',' '}) do put8(ptr,i-1,c:byte()) end
 for i,c in ipairs({'V','1',' ',' '}) do put8(ptr,i+3,c:byte()) end
 put32(ptr,0x18,o.flags or 0)
 put16(ptr,0x1c,typeId)
 put16(ptr,0x24,o.level or 0)
 put16(ptr,0x26,o.minStr or 0)
 put8(ptr,0x31,proficiency or 0)
 put16(ptr,0x68,o.abilities==nil and 1 or o.abilities)
 put16(ptr,0x70,o.effects or 0)
 put32(ptr,0x64,o.extOffset or 114)
 put8(ptr,0x29,o.kit1 or 0)
 put8(ptr,0x2b,o.kit2 or 0)
 put8(ptr,0x2d,o.kit3 or 0)
 put8(ptr,0x2f,o.kit4 or 0)
 put8(ptr,(o.extOffset or 114),o.attackType or 2)
 put8(ptr,(o.extOffset or 114)+0x10,o.launcherRequired or 0)
 return name
end
_G.EEex_Resource_Demand=function(n,t)assert(t=='ITM');return items[n]end
_G.EEex_UDToPtr=function(obj)return obj.ptr end
_G.EEex_ReadU8=function(p)return mem[p] or 0 end
_G.EEex_ReadU16=function(p)return _G.EEex_ReadU8(p)+256*_G.EEex_ReadU8(p+1) end
_G.EEex_ReadU32=function(p)return _G.EEex_ReadU16(p)+65536*_G.EEex_ReadU16(p+2) end
local function fld(o,k)return o and o[k] end
local function int(x,lo,hi)return type(x)=='number' and x==x and x%1==0 and x>=lo and x<=hi end
local function bit(v,n)return math.floor(v/2^n)%2==1 end
local function rejectItem(name,reason,detail)
 rejected[#rejected+1]={name=name,reason=reason,detail=detail}
 return false
end
local actor={m_typeAI={m_Class=2,m_Race=3,m_Alignment=0x22},
  stats={m_nKit=0x4000,m_nSTR=15},
  getActiveStats=function(self)return self.stats end}
local S={currentActorId=7,lastStatus='NONE'}
local fn=assert((loadstring or load)('return function(fld,int,S,print)\n'..
  'local function diagnostic(s) return s end\n'..
  'local bit=function(n,b)return math.floor(n/2^b)%2==1 end\n'..
  'local reasons={}\n'..
  'local function rejectItem(name,reason,detail) return _G.__recordReject(name,reason,detail) end\n'..
  body..'\nreturn simpleUsableItem\nend'))()
_G.__recordReject=rejectItem
local check=fn(fld,int,S,function()end)
local count=0
local function yes(name,mode,typeId,prof,options)
 items={};mem={};rejected={}
 rawItem(name,typeId,prof,options)
 local ok,meta=check(actor,name,mode)
 assert(ok and meta and meta.role==mode,'Expected valid '..mode..' '..name..' got '..tostring(rejected[1] and rejected[1].reason))
 count=count+1
end
local function no(name,mode,typeId,prof,options,reason)
 items={};mem={};rejected={}
 rawItem(name,typeId,prof,options)
 local ok=check(actor,name,mode)
 assert(not ok,'Expected HOLD '..name..' as '..mode)
 assert(rejected[1] and rejected[1].reason==reason,
  'Unexpected HOLD '..tostring(rejected[1] and rejected[1].reason)..' expected '..reason)
 count=count+1
end
yes('SW1H04','MELEE',20,90)
yes('STAF01','MELEE',26,102)
yes('BOW05','LAUNCHER',15,104,{attackType=4})
yes('XBOW01','LAUNCHER',27,103,{attackType=4})
yes('SLNG01','LAUNCHER',18,107,{attackType=4})
yes('AROW01','AMMO',5,0,{launcherRequired=1})
yes('BOLT01','AMMO',31,0,{launcherRequired=2})
yes('BULL01','AMMO',14,0,{launcherRequired=3})
yes('SHLD03A','SHIELD',12,0,{abilities=0})
yes('BUCK01','SHIELD',41,0,{abilities=0})
no('BOW05','MELEE',15,104,{},'ITEM_ROLE_NOT_MELEE')
no('SHLD03A','MELEE',12,0,{abilities=0},'ITEM_ROLE_NOT_MELEE')
no('AROW01','AMMO',5,0,{launcherRequired=2},'AMMO_LAUNCHER_HEADER_MISMATCH')
no('AROW01','AMMO',5,0,{launcherRequired=1,attackType=1},'AMMO_LAUNCHER_HEADER_MISMATCH')
no('AROW01','AMMO',5,0,{launcherRequired=1,extOffset=9999},'AMMO_FIRST_HEADER_OFFSET_UNPROVEN')
no('BOW05','LAUNCHER',15,104,{flags=16},'CURSED_OR_MAGICAL_OR_FLAGS')
no('BOW05','LAUNCHER',15,104,{flags=64},'CURSED_OR_MAGICAL_OR_FLAGS')
no('SW1H04','MELEE',20,90,{kit3=64},'ACTOR_SPECIFIC_KIT_RESTRICTED')
yes('SW1H04','MELEE',20,90,{kit4=127})
actor.stats.m_nKit=0x4fff
no('SW1H04','MELEE',20,90,{},'KIT_UNKNOWN_REQUIRE_ENGINE_USABILITY_PROOF')
actor.stats.m_nKit=0x4000
print('BGXAI_V5B_ACTUAL_ITM_HEADER_ROLES_PASS count='..count)
