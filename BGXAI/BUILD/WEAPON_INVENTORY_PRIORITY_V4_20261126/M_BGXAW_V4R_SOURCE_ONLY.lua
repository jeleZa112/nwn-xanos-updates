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
 schema='BGXAI_V4_UNIVERSAL_IDLE_FIRST_LIVE_V1',
 active=false,prepared={},consumed={},lastScans={},itemCache={},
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
  if action~=472 then return nil end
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
local function simpleUsableItem(actor,name)
 local cached=S.itemCache[name]
 if cached==false then return false end
 local demand=rawget(_G,'EEex_Resource_Demand')
 local ptrOf=rawget(_G,'EEex_UDToPtr')
 local b=rawget(_G,'EEex_ReadU8')
 local w=rawget(_G,'EEex_ReadU16')
 local d=rawget(_G,'EEex_ReadU32')
 if type(demand)~='function' or type(ptrOf)~='function' or
    type(b)~='function' or type(w)~='function' or
    type(d)~='function' then return false end
 local ok,header=pcall(demand,name,'ITM')
 if not ok or not header then return false end
 local safe,p=pcall(ptrOf,header)
 if not safe or not int(p,4096,9007199254740991) then return false end
 -- Item_Header_st is the ITM V1 0x72-byte source, as already used by R3.
 -- Never dereference beyond the header. A field read failure HOLDs.
 local good,t,flags,minstr,excl,other=
  pcall(function()
   local signature=string.char(b(p),b(p+1),b(p+2),b(p+3))
   local version=string.char(b(p+4),b(p+5),b(p+6),b(p+7))
   if signature~='ITM ' or version~='V1  ' then return nil end
   local typeId=w(p+0x1c)
   local itemFlags=d(p+0x18)
   local strength=w(p+0x26)
   local restrictions=b(p+0x1e)+b(p+0x1f)+b(p+0x20)+b(p+0x21)
   local extra=w(p+0x24)+b(p+0x28)+b(p+0x2a)+
      b(p+0x2c)+b(p+0x2d)+b(p+0x2e)+b(p+0x30)+w(p+0x32)
   return typeId,itemFlags,strength,restrictions,extra
  end)
 if not good or not ORDINARY_MELEE[t] or
    not int(flags,0,4294967295) or
    not int(minstr,0,25) or excl~=0 or other~=0 then
  S.itemCache[name]=false
  return false
 end
 -- No cursed or magical items: basic gear only; no quest/kit ambiguity.
 -- ITM flags bit4 = cursed; bit6 = magical.
 if math.floor(flags/16)%2~=0 or
    math.floor(flags/64)%2~=0 then
  S.itemCache[name]=false
  return false
 end
 local active=fld(actor,'getActiveStats')
 if type(active)~='function' then return false end
 local sok,stats=pcall(active,actor)
 local strength=sok and fld(stats,'m_nSTR') or nil
 if not int(strength,1,25) or strength<minstr then return false end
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
local function trigger()
 if not triggerEvaluatedInSession then
  triggerEvaluatedInSession=true
  print('[BGXAI V4R] universal DPLAYER BCS trigger evaluated')
 end
 local actor=rawget(_G,'EEex_LuaTrigger_Object')
 if actor==nil or not S.active then return false end
 local id=context(actor,'TRIGGER')
 if not id or S.prepared[id] or S.consumed[id] then
  return hold('HOLD_BUSY_OR_ALREADY_ATTEMPTED') end
 local candidate=prove(actor,'TRIGGER')
 if not candidate then return hold('KEEP_WEAPON_OR_UNPROVEN_ITEM') end
 S.prepared[id]=candidate
 S.lastStatus='IDLE_UNIVERSAL_CANDIDATE_HELD_FOR_ACTION472'
 return true
end
local function run()
 local actor=rawget(_G,'EEex_LuaAction_Object')
 local id=fld(actor,'m_id')
 if not int(id,1,2147483647) then return -1 end
 local expected=S.prepared[id]
 S.prepared[id]=nil
 if not expected or expected.actor~=actor or
    S.consumed[id] or not S.active then return -1 end
 -- A failed action-phase recheck is not a real attempt to equip.
 S.attempted=S.attempted+1
 local candidate=prove(actor,'ACTION')
 if not candidate or candidate.slot~=expected.slot or
    candidate.item~=expected.item then
  S.lastStatus='HOLD_ACTION472_GAME_CONTEXT_DRIFT'
  return -1 end
 -- Consume once only AFTER this actor's action-phase proof succeeds.
 S.consumed[id]=true
 local queue=rawget(_G,'EEex_Action_QueueResponseStringOnAIBase')
 if type(queue)~='function' then
  S.lastStatus='HOLD_GAME_ENGINE_QUEUE_API_MISSING'
  return -1 end
 -- Sanitized RESREF only, target Myself on this same EEex aiBase.
 local action='XEquipItem("'..candidate.item..
   '",Myself,SLOT_WEAPON0,EQUIP)'
 local ok=pcall(queue,action,actor)
 if ok then
  S.submitted=S.submitted+1
  S.lastStatus='QUEUED_ONE_ORDINARY_ITEM_REAL_GAME_AWAITING_VISUAL_EQUIP'
  print('[BGXAI V4] actor '..id..' queued '..candidate.item..
        ' from backpack '..candidate.slot..' to weapon0')
 else
  S.lastStatus='HOLD_NATIVE_ENGINE_QUEUE_REJECTED'
 end
 return -1
end
-- A game destroy invalidates actor pointers and the one-shot table.
-- This is a lifecycle hook only; NOT another started-action listener.
local onDestroy=rawget(_G,'EEex_GameState_AddDestroyedListener')
if type(onDestroy)=='function' then
 pcall(onDestroy,function()
  S.prepared={}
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
 S.lastStatus='ACTIVE_UNIVERSAL_SAFE_IDLE_WEAPONLESS_ONLY'
 print('[BGXAI V4R] native idle runtime loaded; actor-independent')
end
rawset(_G,'BGXAI_V4_IDLE_FIRST_LIVE_STATUS',function()
 return {schema=S.schema,status=S.lastStatus,active=S.active,
  attempted=S.attempted,submitted=S.submitted,
  scope='ONE_ORDINARY_UNRESTRICTED_MELEE_FROM_BACKPACK_WHEN_UNARMED',
  manualEpsAndCombatInstructionsNeverCleared=true,
  targetSpecificDPRRankingInstalled=false,
  version='V4R_EMPTY_RESREF_AND_RETRY_DIAGNOSTIC'}
end)
