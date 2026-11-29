-- BGXAI V4: FIRST LIVE UNIVERSAL IDLE BACKPACK EQUIP.
-- Load by existing EE / EEex M_*.lua boot sequence (resource M_BGXAW).
-- NO additional EEex listener, no character names/portraits/classes, no
-- per-item BAF. Uses exact V4 universal BCS native LuaTrigger/LuaAction472.
-- Bounded capability: when ALL weapon quickslots are empty, exactly ONE
-- physically present compatible ordinary melee weapon may be moved from a
-- backpack slot 18..33 to weapon0. OUT OF COMBAT ONLY.
-- This is NOT a target-specific DPR optimizer and must never act in combat.
-- No new Lua functions override another mod's exports.
local triggerEvaluatedInSession=false
local S={
 schema='BGXAI_V4W_UNIVERSAL_IDLE_NATIVE_ONE_CALLBACK_DISPATCH_V1',
 active=false,consumed={},lastScans={},itemCache={},
 attempted=0,submitted=0,lastStatus='UNINITIALIZED'
}
local function fld(o,k)
 if o==nil then return nil end
 local ok,v=pcall(function()return o[k] end)
 return ok and v or nil
end
local function int(x,a,b)
 return type(x)=='number' and x==x and x%1==0 and x>=a and x<=b
end
local function ref(r)
 return type(r)=='string' and #r>=1 and #r<=8 and
  not r:find('[^%w_#%-]')
end
local seenDiagnostics={}
local function diagnostic(why)
 S.lastStatus=why
 if not seenDiagnostics[why] then
  seenDiagnostics[why]=true
  print('[BGXAI V4R] '..why)
 end
end
local function hold(why)
 diagnostic(why)
 return false
end
local function itemAt(items,slot)
 local get=fld(items,'get')
 if type(get)~='function' then return nil end
 local ok,obj=pcall(get,items,slot)
 if not ok then return nil end
 if obj==nil then return {empty=true} end
 local rr=fld(obj,'cResRef')
 local getter=fld(rr,'get')
 if type(getter)~='function' then return nil end
 local good,name=pcall(getter,rr)
 -- An empty native slot can expose a CItem with empty resref, not nil.
 if good and name=='' then return {empty=true} end
 local flags=fld(obj,'m_flags')
 local a,b,c=fld(obj,'m_useCount1'),
               fld(obj,'m_useCount2'),fld(obj,'m_useCount3')
 if not good or not ref(name) or
    not int(flags,0,4294967295) or
    not int(a,0,65535) or not int(b,0,65535) or
    not int(c,0,65535) then return nil end
 return {empty=false,resref=name:upper(),flags=flags,
   a=a,b=b,c=c}
end
local function stableEqual(x,y)
 if type(x)~='table' or type(y)~='table' then return false end
 for i=0,38 do
  local a,b=x[i],y[i]
  if type(a)~='table' or type(b)~='table' then return false end
  for _,k in ipairs({'empty','resref','flags','a','b','c'}) do
   if a[k]~=b[k] then return false end
  end
 end
 return true
end
local function inventory(actor)
 local eq=fld(actor,'m_equipment')
 local items=fld(eq,'m_items')
 if items==nil then return nil end
 local out={}
 for i=0,38 do
  local v=itemAt(items,i)
  if not v then
   diagnostic('HOLD_NATIVE_INVENTORY_SLOT_'..i)
   return nil
  end
  out[i]=v
 end
 return out
end
local function context(actor,phase)
 local id=fld(actor,'m_id')
 local action=fld(fld(actor,'m_curAction'),'m_actionID')
 local q=fld(fld(actor,'m_queuedActions'),'m_nCount')
 local noInterrupt=fld(actor,'m_bNoInterrupt')
 local executing=fld(actor,'m_bInActionExecution')
 if not int(id,1,2147483647) or
    not int(q,0,512) or q~=0 or
    noInterrupt~=0 or not int(executing,0,1) then return nil end
 if phase=='TRIGGER' then
  if action~=0 or executing~=0 then return nil end
 elseif phase=='ACTION' then
  -- During EEex action 472 the engine may correctly mark itself executing.
  -- There is no prior attack, spell or player command to interrupt:
  -- curAction MUST be our native LuaAction472 and queue MUST be empty.
  if action~=472 or not int(executing,0,1) then return nil end
 else return nil end
 return id
end
local function native(condition,actor)
 local eval=rawget(_G,'EEex_Trigger_EvalConditionalStringAsAIBase')
 if type(eval)~='function' then return false end
 local ok,v=pcall(eval,condition,actor)
 if not ok or v~=true then
  diagnostic('HOLD_NATIVE_BCS_CONDITION_'..condition)
  return false
 end
 return true
end
local function isolated(actor)
 -- Character/queue inspected first, then scene: only peaceful idle.
 -- We never replace an attack (105/134), movement or EPS spellcast.
 return native('CombatCounter(0)',actor) and
  native('!See([EVILCUTOFF])',actor) and
  native('!GlobalTimerNotExpired("MO_SpellCast","LOCALS")',actor) and
  native('ModalState(NONE)',actor) and
  native('!StateCheck(Myself,STATE_PANIC)',actor) and
  native('!StateCheck(Myself,STATE_HELPLESS)',actor)
end
local ORDINARY_MELEE={
 [16]=true,[17]=true,[19]=true,[20]=true,
 [21]=true,[22]=true,[23]=true,[25]=true,
 [26]=true,[29]=true,[30]=true
}
-- The former V4R required ALL 32 class / alignment / race exclusion
-- bits to be zero and ALL minimum attributes except STR to be zero.
-- That is NOT "usable by this actor": normal weapon resources can forbid
-- other classes/alignments and still be usable by the current owner.
-- Source: IESDP ITM V1 0x1e..0x21 + 0x29,0x2b,0x2d,0x2f.
local CLASS_RESTRICTION={
 [1]={3,2},[2]={2,3},[3]={1,7},[4]={3,6},
 [5]={1,6},[6]={3,4},[7]={2,5},[8]={2,6},
 [9]={3,1},[10]={3,0},[11]={4,6},[12]={3,5},
 [13]={3,3},[14]={2,0},[15]={2,1},[16]={2,4},
 [17]={2,7},[18]={2,2},[19]={3,2},[20]={4,5},
 [21]={4,6},
}
local RACE_RESTRICTION={
 [1]={4,3},[2]={3,7},[3]={4,1},[4]={4,0},
 [5]={4,2},[6]={4,4},[7]={4,7},
}
local function bit(n,b)
 return math.floor(n/2^b)%2==1
end
local reasons={}
local function rejectItem(name,reason,details)
 local line='HOLD_ITEM_'..reason..'_'..name..
   (details and ('_'..tostring(details)) or '')
 if not reasons[line] then
  reasons[line]=true
  print('[BGXAI V4W] '..line)
 end
 return false
end
local function safeStat(stats,key,minimum)
 if minimum==0 then return true end
 local cur=fld(stats,key)
 return int(cur,1,25) and cur>=minimum
end
local function simpleUsableItem(actor,name)
 local demand=rawget(_G,'EEex_Resource_Demand')
 local ptrOf=rawget(_G,'EEex_UDToPtr')
 local b=rawget(_G,'EEex_ReadU8')
 local w=rawget(_G,'EEex_ReadU16')
 local d=rawget(_G,'EEex_ReadU32')
 if type(demand)~='function' or type(ptrOf)~='function' or
    type(b)~='function' or type(w)~='function' or
    type(d)~='function' then
  return rejectItem(name,'NATIVE_RESOURCE_API_MISSING') end
 local ok,header=pcall(demand,name,'ITM')
 if not ok or not header then
  return rejectItem(name,'RESOURCE_UNAVAILABLE') end
 local good,p=pcall(ptrOf,header)
 if not good or not int(p,4096,9007199254740991) then
  return rejectItem(name,'RESOURCE_POINTER') end
 -- Only read the 114-byte header of a successfully demanded item.
 -- Never request ability index>0: EEex1.1.7 has a known stride bug.
 local readOk,meta=pcall(function()
  local sig=string.char(b(p),b(p+1),b(p+2),b(p+3))
  local ver=string.char(b(p+4),b(p+5),b(p+6),b(p+7))
  return {
   sig=sig,version=ver,typeId=w(p+0x1c),flags=d(p+0x18),
   excl={b(p+0x1e),b(p+0x1f),b(p+0x20),b(p+0x21)},
   kit={b(p+0x29),b(p+0x2b),b(p+0x2d),b(p+0x2f)},
   level=w(p+0x24),str=w(p+0x26),strExtra=b(p+0x28),
   intel=b(p+0x2a),dex=b(p+0x2c),wis=b(p+0x2e),
   con=b(p+0x30),cha=w(p+0x32),
   effects=w(p+0x70),abilities=w(p+0x68),
  }
 end)
 if not readOk or type(meta)~='table' or
    meta.sig~='ITM ' or meta.version~='V1  ' then
  return rejectItem(name,'INVALID_HEADER') end
 if not ORDINARY_MELEE[meta.typeId] then
  return rejectItem(name,'NOT_ORDINARY_MELEE_TYPE',meta.typeId) end
 if not int(meta.flags,0,4294967295) or
    bit(meta.flags,4) or bit(meta.flags,6) then
  return rejectItem(name,'CURSED_OR_MAGICAL_OR_FLAGS') end
 -- Each weapon needs at least one actual attack header.
 -- ITM 0x70 is the count of GLOBAL EQUIPPING effects, NOT a marker that
 -- the item has no weapon attacks or is unsafe. Actual native R3 evidence
 -- already proved ordinary STAF01 has 1 melee header + 5 equip color
 -- effects (opcode 7), and SW1H04 1 melee header + 3 equip color effects.
 -- Rejecting ALL nonzero counts was the exact #163 live failure.
 if not int(meta.abilities,1,24) then
  return rejectItem(name,'NO_WEAPON_ABILITY',meta.abilities) end
 if not int(meta.effects,0,32) then
  return rejectItem(name,'UNBOUNDED_EQUIPPING_EFFECT_COUNT',meta.effects) end
 if meta.effects>0 then
  local key='NORMAL_EQUIP_EFFECT_COUNT_'..name
  if not reasons[key] then
   reasons[key]=true
   print('[BGXAI V4W] EQUIP_EFFECTS_PRESENT_'..name..'_'..meta.effects..
         '_NOT_AN_AUTOMATIC_EXCLUSION')
  end
 end
 -- Complex kit restrictions are a strict HOLD until the actor's actual
 -- kit exclusion can be checked. Do not assume all kits are eligible.
 for _,mask in ipairs(meta.kit) do
  if mask~=0 then return rejectItem(name,'KIT_RESTRICTION_NOT_PROVEN') end
 end
 local ai=fld(actor,'m_typeAI')
 local class=fld(ai,'m_Class')
 local race=fld(ai,'m_Race')
 local align=fld(ai,'m_Alignment')
 local cls=CLASS_RESTRICTION[class]
 local r=RACE_RESTRICTION[race]
 local excluded=meta.excl
 if cls==nil then
  return rejectItem(name,'UNKNOWN_CLASS',class)
 end
 if bit(excluded[cls[1]],cls[2]) then
  return rejectItem(name,'ACTOR_CLASS_RESTRICTED',class) end
 if r==nil then
  return rejectItem(name,'UNKNOWN_RACE',race) end
 if bit(excluded[r[1]],r[2]) then
  return rejectItem(name,'ACTOR_RACE_RESTRICTED',race) end
 -- Alignment usability codes use the first mask byte. Use only known
 -- IESDP ALIGN.IDS two-nibble legal values; unknown remains HOLD.
 if excluded[1]~=0 then
  if not int(align,0x11,0x33) then
   return rejectItem(name,'UNKNOWN_ALIGNMENT',align) end
  local law=math.floor(align/16)
  local ethics=align%16
  if law<1 or law>3 or ethics<1 or ethics>3 then
   return rejectItem(name,'UNKNOWN_ALIGNMENT',align) end
  local lawbit=law==1 and 4 or (law==2 and 5 or 0)
  local ethicbit=ethics==1 and 2 or (ethics==2 and 3 or 1)
  if bit(excluded[1],lawbit) or bit(excluded[1],ethicbit) then
   return rejectItem(name,'ACTOR_ALIGNMENT_RESTRICTED',align) end
 end
 local active=fld(actor,'getActiveStats')
 if type(active)~='function' then
  return rejectItem(name,'NATIVE_ACTIVE_STATS_API_MISSING') end
 local stOk,stats=pcall(active,actor)
 if not stOk or stats==nil then
  return rejectItem(name,'ACTIVE_STATS_UNAVAILABLE') end
 -- Min level is nonzero on some weapons; pending independent, exact
 -- multiclass-level proof, HOLD these rather than assuming proficiency.
 if meta.level~=0 then return rejectItem(name,'MIN_LEVEL_NOT_PROVEN',meta.level) end
 if not safeStat(stats,'m_nSTR',meta.str) or
    not safeStat(stats,'m_nINT',meta.intel) or
    not safeStat(stats,'m_nDEX',meta.dex) or
    not safeStat(stats,'m_nWIS',meta.wis) or
    not safeStat(stats,'m_nCON',meta.con) or
    not safeStat(stats,'m_nCHR',meta.cha) then
  return rejectItem(name,'ACTOR_MINIMUM_ATTRIBUTE_FAILED') end
 if meta.strExtra~=0 then
  local strExtra=fld(stats,'m_nSTRExtra')
  if not int(strExtra,0,100) or strExtra<meta.strExtra then
   return rejectItem(name,'ACTOR_STRENGTH_EXTRA_FAILED') end
 end
 if not reasons['ACCEPT_'..name] then
  reasons['ACCEPT_'..name]=true
  print('[BGXAI V4W] actor '..tostring(fld(actor,'m_id'))..
    ' eligible '..name..' type='..tostring(meta.typeId)..
    ' class='..tostring(class)..' race='..tostring(race))
 end
 return true
end

local function inventoryCandidate(actor,first)
 -- Engine and party compatibility: the usual weapon quickslots must ALL
 -- be empty. This does not touch another equipped weapon or shield.
 if first[9].empty~=true then return nil end
 for slot=35,38 do
  if first[slot].empty~=true then return nil end
 end
 local selected=nil
 local seen={}
 for slot=18,33 do
  local it=first[slot]
  if it.empty~=true then
   -- No duplication / curse / depleted charges / unknown flags.
   if (it.flags==0 or it.flags==1) and it.a==0 and it.b==0 and it.c==0 and
      not seen[it.resref] and simpleUsableItem(actor,it.resref) then
    if selected then
     diagnostic('HOLD_MULTIPLE_UNRANKED_MELEE_CANDIDATES')
     return nil end -- don't choose between unranked items
    selected={resref=it.resref,slot=slot}
   end
   seen[it.resref]=true
  end
 end
 if not selected then
  diagnostic('HOLD_NO_SINGLE_ELIGIBLE_MELEE_ITEM')
  return nil end
 local total=0
 for slot=0,38 do
  local it=first[slot]
  if it.empty~=true and it.resref==selected.resref then total=total+1 end
 end
 if total~=1 then return nil end
 return selected
end
local function prove(actor,phase)
 local id=context(actor,phase)
 if not id then return nil end
 if not isolated(actor) then return nil end
 local a=inventory(actor)
 local b=inventory(actor)
 if not stableEqual(a,b) then return nil end
 local c=inventoryCandidate(actor,a)
 if not c then return nil end
 local again=context(actor,phase)
 if again~=id then return nil end
 return {id=id,actor=actor,item=c.resref,slot=c.slot}
end
-- Engine-driven two-call flow without cross-call userdata identity:
-- trigger only checks a CURRENT actor, action472 independently revalidates
-- the CURRENT actor + CURRENT backpack. There is no stored Lua userdata.
-- Lua userdata wrappers can differ even for the same native C++ actor.
local function trigger()
 if not triggerEvaluatedInSession then
  triggerEvaluatedInSession=true
  print('[BGXAI V4W] universal DPLAYER BCS trigger evaluated')
 end
 local actor=rawget(_G,'EEex_LuaTrigger_Object')
 if actor==nil or not S.active then return false end
 local id=context(actor,'TRIGGER')
 if not id or S.consumed[id] then
  return hold('HOLD_TRIGGER_BUSY_OR_ALREADY_DISPATCHED') end
 local candidate=prove(actor,'TRIGGER')
 if not candidate then return hold('HOLD_TRIGGER_NO_PROVEN_CURRENT_CANDIDATE') end
 -- No item or actor saved across EEex calls. Action 472 will redo proof.
 return true
end
local function run()
 local actor=rawget(_G,'EEex_LuaAction_Object')
 local id=fld(actor,'m_id')
 if not int(id,1,2147483647) then
  diagnostic('HOLD_ACTION472_NATIVE_ACTOR_MISSING')
  return -1 end
 if not S.active or S.consumed[id] then
  diagnostic('HOLD_ACTION472_INACTIVE_OR_ALREADY_DISPATCHED')
  return -1 end
 S.attempted=S.attempted+1
 -- FULL actor/scene/inventory proof made in the SAME native callback as
 -- dispatch. No stale object equality or trigger-owned candidate.
 local candidate=prove(actor,'ACTION')
 if not candidate then
  diagnostic('HOLD_ACTION472_CURRENT_CONTEXT_OR_ITEM_UNPROVEN')
  return -1 end
 local queue=rawget(_G,'EEex_Action_QueueResponseStringOnAIBase')
 if type(queue)~='function' then
  diagnostic('HOLD_ACTION472_NATIVE_QUEUE_API_MISSING')
  return -1 end
 local before=fld(fld(actor,'m_queuedActions'),'m_nCount')
 if not int(before,0,512) or before~=0 then
  diagnostic('HOLD_ACTION472_QUEUE_CHANGED_BEFORE_DISPATCH')
  return -1 end
 -- Never queue twice in this session, even if native queue parser rejects.
 -- Do not clear current action or other EPS/manual commands.
 S.consumed[id]=true
 local action='XEquipItem("'..candidate.item..
   '",Myself,SLOT_WEAPON0,EQUIP)'
 local ok,err=pcall(queue,action,actor)
 local after=fld(fld(actor,'m_queuedActions'),'m_nCount')
 if not ok then
  diagnostic('HOLD_ACTION472_XEQUIP_NATIVE_QUEUE_THROW')
 elseif not int(after,0,512) or after<=before then
  diagnostic('HOLD_ACTION472_NO_QUEUED_NATIVE_ACTION_AFTER_PARSE')
 else
  S.submitted=S.submitted+1
  S.lastStatus='QUEUED_NATIVE_XEQUIP_AWAITING_PHYSICAL_SLOT_CHANGE'
  print('[BGXAI V4W] actor '..tostring(id)..' queued '..candidate.item..
        ' backpack '..candidate.slot..' -> SLOT_WEAPON0; queuedCount='..tostring(after))
 end
 return -1
end
-- A game destroy invalidates actor pointers and the one-shot table.
-- This is a lifecycle hook only; NOT another started-action listener.
local onDestroy=rawget(_G,'EEex_GameState_AddDestroyedListener')
if type(onDestroy)=='function' then
 pcall(onDestroy,function()
  S.consumed={}
  S.lastScans={}
  S.itemCache={}
  triggerEvaluatedInSession=false
  S.lastStatus='RESET_GAME_DESTROYED_NO_ACTIONS'
 end)
end
-- Don't trust an inactive AI startup, another mod's globals, or loader race.
-- Both script globals are bound only once and never replaced.
if rawget(_G,'BGXAI_V4ActionGate')==nil and
   rawget(_G,'BGXAI_V4ActionRun')==nil then
 rawset(_G,'BGXAI_V4ActionGate',function()
  local ok,v=pcall(trigger)
  if not ok then diagnostic('HOLD_NATIVE_TRIGGER_EXCEPTION');return false end
  return v==true
 end)
 rawset(_G,'BGXAI_V4ActionRun',function()
  local ok,v=pcall(run)
  if not ok then diagnostic('HOLD_NATIVE_ACTION_EXCEPTION');return -1 end
  return v
 end)
 S.active=true
 S.lastStatus='ACTIVE_UNIVERSAL_SAFE_IDLE_WEAPONLESS_ONLY_V4W'
 print('[BGXAI V4W] native item eligibility by current actor, no hardcoded CRE')
end
rawset(_G,'BGXAI_V4_IDLE_FIRST_LIVE_STATUS',function()
 return {schema=S.schema,status=S.lastStatus,active=S.active,
  attempted=S.attempted,submitted=S.submitted,
  scope='ONE_ORDINARY_UNRESTRICTED_MELEE_FROM_BACKPACK_WHEN_UNARMED',
  manualEpsAndCombatInstructionsNeverCleared=true,
  targetSpecificDPRRankingInstalled=false,
  version='V4W_NATIVE_SINGLE_CALLBACK_DISPATCH_NO_STALE_USERDATA'}
end)
