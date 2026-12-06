-- BGXAI V5L SOURCE ONLY: BG2RadarOverlay-derived active enemy resistance scoring.
-- Uses built-in EEex CGameSprite:getActiveStats() already used for actor stats.
-- ITM V1 first ability damage type; no external process, memory offsets, hooks.
-- Only 1-4 pure melee damage types, immutable 0-action boundary, double read.
-- Preserve V5J fist recovery, V5K native scorer fallback, Player1 and FindTraps.
-- BGXAI V5K SOURCE ONLY: actor-first + target-aware equipped-melee optimization.
-- V5J fist recovery and all existing hard safety guards retained.
-- Requires actual EEex hit and immunity functions; never guesses missing APIs.
-- Only consider an already-equipped, actor-legal other melee slot while idle.
-- No backpack candidate is equipped/selected from the read-only probe.
-- BGXAI V5J SOURCE ONLY: FIST-to-weapon selection and bounded NPC gear rescue; NOT installed.
-- V5I hit-chance probe preserved; reuse current native385 and native92 only.
-- No extra owner/listener; no attack/action cancellation; Player1 untouched.
-- BGXAI V5I SOURCE ONLY: V5H existing-owner API gate correction; NOT installed.
-- Keep original V5H SHA-pinned source immutable. Unverified immunity is OPTIONAL
-- for read-only hit-chance measurement. NO new native action, hook or listener.
-- BGXAI V5G: narrow DETECTTRAPS-to-native385 equip; same V5E owner/combat.
-- Load by existing EE / EEex M_*.lua boot sequence (resource M_BGXAW).
-- NO additional EEex listener, no character names/portraits/classes, no
-- per-item BAF. Uses exact V4 universal BCS native LuaTrigger/LuaAction472.
-- Planned safe idle sequencing: melee -> matching ammo -> launcher -> shield.
-- Every physical move needs strict native385 queue and post-move verification.
-- No enemy-target switch, manual override, attack reset, or source overwrite.
-- No new Lua functions override another mod's exports.
local triggerEvaluatedInSession=false
local S={
 schema='BGXAI_V5G_EXISTING_OWNER_DETECTTRAPS_GEAR_V1',
 active=false,frozen={},done={},pending={},tries={},verified={},provenByKind={},rearms={},rearmChecks={},seenActors={},currentActorId=nil,lastScans={},itemCache={},
 combatArm={},combatLast={},combatSubmitted=0,hitProbeCache={},trapResume={},trapResumeObserved=0,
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
 local key=tostring(S.currentActorId or '?')..':'..why
 if not seenDiagnostics[key] then
  seenDiagnostics[key]=true
  print('[BGXAI V5E] actor '..tostring(S.currentActorId or '?')..' '..why)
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
-- V5G narrow modal allowance ONLY for the existing physical equipment path.
-- The native XEquipItem(385) may suspend DETECTTRAPS; BDAI's unchanged
-- FindTraps(13) route is responsible for re-entering it. Never ClearActions,
-- mutate sprite fields, or manufacture a second FindTraps owner.
local function gearModalAllowed(actor)
 if native('ModalState(NONE)',actor) then return true end
 if native('ModalState(DETECTTRAPS)',actor) then return true end
 return false
end
local function isolated(actor)
 -- Preserve every original V5E scene, EPS, Player1 and action/queue guard.
 -- DETECTTRAPS is allowed only for gear staging; combatSafe() still requires NONE.
 -- At the trigger and again at action472, context() demands genuinely idle
 -- native action 0/472, empty queue, no interrupt and no prior execution.
 return native('!InPartySlot(Myself,0)',actor) and
  native('CombatCounter(0)',actor) and
  native('!See([EVILCUTOFF])',actor) and
  native('!GlobalTimerNotExpired("MO_SpellCast","LOCALS")',actor) and
  gearModalAllowed(actor) and
  native('!StateCheck(Myself,STATE_PANIC)',actor) and
  native('!StateCheck(Myself,STATE_HELPLESS)',actor)
end
-- Emergency equipment staging is permitted only for an AI-controlled NPC
-- that is currently unarmed, at a truly empty action boundary, and sees
-- a hostile target. All prior independent item/queue/proficiency gates apply.
-- The normal isolated() preparation path remains unchanged.
local function unarmedIdleRescue(actor)
 if fld(fld(actor,'m_equipment'),'m_selectedWeapon')~=10 then return false end
 return native('!InPartySlot(Myself,0)',actor) and
  native('!GlobalTimerNotExpired("MO_SpellCast","LOCALS")',actor) and
  native('ModalState(NONE)',actor) and
  native('!StateCheck(Myself,STATE_PANIC)',actor) and
  native('!StateCheck(Myself,STATE_HELPLESS)',actor) and
  native('!CombatCounter(0)',actor) and
  native('See(NearestEnemyOf(Myself))',actor)
end
local ORDINARY_MELEE={
 [16]=true,[17]=true,[19]=true,[20]=true,
 [21]=true,[22]=true,[23]=true,[25]=true,
 [26]=true,[29]=true,[30]=true
}
-- IESDP ITM V1: item types from 0x1C, launchers from ammo ext 0x10.
local LAUNCHERS={[15]=1,[27]=2,[18]=3} -- bow / crossbow / sling
local AMMUNITION={[5]=1,[31]=2,[14]=3} -- arrows / bolts / bullets
local SHIELDS={[12]=true,[41]=true} -- shields / bucklers
local function roleForType(t)
 if ORDINARY_MELEE[t] then return 'MELEE' end
 if LAUNCHERS[t] then return 'LAUNCHER' end
 if AMMUNITION[t] then return 'AMMO' end
 if SHIELDS[t] then return 'SHIELD' end
 return nil
end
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
 local key=tostring(S.currentActorId or '?')..':'..line
 if not reasons[key] then
  reasons[key]=true
  print('[BGXAI V5D] actor '..tostring(S.currentActorId or '?')..' '..line)
 end
 return false
end
local function safeStat(stats,key,minimum)
 if minimum==0 then return true end
 local cur=fld(stats,key)
 return int(cur,1,25) and cur>=minimum
end
-- IESDP ITM 0x29/0x2B/0x2D/0x2F are KIT-SPECIFIC exclusions.
-- A nonzero mask is not a general ban. Current BGXR27 LIVE observed
-- m_nKit=0x4000 for un-kitted Khalid and Jagan (compressed KIT_TRUECLASS).
-- Unknown/custom kits conservatively HOLD until engine usability is proven.
local KIT_MASK_FOR_ACTOR={
 [0x0000]={3,6}, [0x4000]={3,6}, -- NONE / TRUECLASS: "All (no kit)"
 [0x4001]={4,0},[0x4002]={4,1},[0x4003]={4,2}, -- Fighter kits
 [0x4004]={4,3},[0x4005]={4,4},[0x4006]={4,5}, -- Paladin kits
 [0x4008]={2,0},[0x4009]={2,1}, -- Ranger kits (Archer unknown)
 [0x400A]={2,2},[0x400B]={2,3},[0x400C]={2,4}, -- Thief kits
 [0x400D]={2,5},[0x400E]={2,6},[0x400F]={2,7}, -- Bard kits
 [0x4010]={1,3},[0x4011]={1,4},[0x4012]={1,5}, -- Druid kits
 [0x4013]={1,0},[0x4014]={1,1},[0x4015]={1,2}, -- Cleric kits
}
local function kitRestrictionAllowed(actor,meta,name)
 if type(meta)~='table' or type(meta.kit)~='table' then
  return rejectItem(name,'KIT_HEADER_MISSING') end
 local active=fld(actor,'getActiveStats')
 if type(active)~='function' then
  return rejectItem(name,'KIT_ACTOR_ACTIVE_STATS_MISSING') end
 local ok,stats=pcall(active,actor)
 if not ok or stats==nil then
  return rejectItem(name,'KIT_ACTOR_STATS_UNAVAILABLE') end
 local raw=fld(stats,'m_nKit')
 if not int(raw,0,4294967295) then
  return rejectItem(name,'KIT_ACTOR_ID_UNAVAILABLE') end
 local mask=KIT_MASK_FOR_ACTOR[raw]
 if not mask then
  return rejectItem(name,'KIT_UNKNOWN_REQUIRE_ENGINE_USABILITY_PROOF',raw) end
 local flags=meta.kit[mask[1]]
 if not int(flags,0,255) then
  return rejectItem(name,'KIT_ITEM_BITFIELD_UNAVAILABLE') end
 if bit(flags,mask[2]) then
  return rejectItem(name,'ACTOR_SPECIFIC_KIT_RESTRICTED',raw) end
 return true
end
local function simpleUsableItem(actor,name,requiredRole,probeOnly)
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
   firstAbilityOffset=d(p+0x64),
   proficiency=b(p+0x31),twoHanded=bit(d(p+0x18),1),
  }
 end)
 if not readOk or type(meta)~='table' or
    meta.sig~='ITM ' or meta.version~='V1  ' then
  return rejectItem(name,'INVALID_HEADER') end
 local role=roleForType(meta.typeId)
 local wanted=requiredRole or 'MELEE'
 if wanted=='ANY_PHYSICAL' then
  if role~='MELEE' and role~='LAUNCHER' then
   return rejectItem(name,'ITEM_ROLE_NOT_PHYSICAL_WEAPON',meta.typeId) end
 elseif role~=wanted then
  return rejectItem(name,'ITEM_ROLE_NOT_'..tostring(wanted),meta.typeId) end
 meta.role=role
 if role=='LAUNCHER' then meta.launcherRequired=LAUNCHERS[meta.typeId]
 elseif role=='AMMO' then meta.launcherRequired=AMMUNITION[meta.typeId] end
 if not int(meta.flags,0,4294967295) or
    (not probeOnly and (bit(meta.flags,4) or bit(meta.flags,6))) then
  return rejectItem(name,'CURSED_OR_MAGICAL_OR_FLAGS') end
 -- Each weapon needs at least one actual attack header.
 -- ITM 0x70 is the count of GLOBAL EQUIPPING effects, NOT a marker that
 -- the item has no weapon attacks or is unsafe. Actual native R3 evidence
 -- already proved ordinary STAF01 has 1 melee header + 5 equip color
 -- effects (opcode 7), and SW1H04 1 melee header + 3 equip color effects.
 -- Rejecting ALL nonzero counts was the exact #163 live failure.
 if not int(meta.abilities,role=='SHIELD' and 0 or 1,24) then
  return rejectItem(name,'ROLE_ABILITY_HEADER_INVALID',meta.abilities) end
 if probeOnly then
  if wanted~='ANY_PHYSICAL' or meta.abilities~=1 then
   return rejectItem(name,'PROBE_REQUIRES_SINGLE_PHYSICAL_ABILITY',meta.abilities) end
  if not int(meta.firstAbilityOffset,114,4096) then
   return rejectItem(name,'PROBE_FIRST_ABILITY_OFFSET_UNPROVEN') end
  local okProbe,attackType=pcall(function() return b(p+meta.firstAbilityOffset) end)
  if not okProbe or (attackType~=1 and attackType~=2) then
   return rejectItem(name,'PROBE_FIRST_ABILITY_NOT_PHYSICAL',attackType) end
  meta.firstAbilityAttackTypeRaw=attackType
 end
 if role=='AMMO' then
  -- Read just one first extended header from the actually demanded ITM.
  if not int(meta.firstAbilityOffset,114,4096) then
   return rejectItem(name,'AMMO_FIRST_HEADER_OFFSET_UNPROVEN') end
  local okExt,attackType,launcher=pcall(function()
   return b(p+meta.firstAbilityOffset),b(p+meta.firstAbilityOffset+0x10)
  end)
  if not okExt or attackType~=2 or launcher~=meta.launcherRequired then
   return rejectItem(name,'AMMO_LAUNCHER_HEADER_MISMATCH') end
 end
 if not int(meta.effects,0,32) then
  return rejectItem(name,'UNBOUNDED_EQUIPPING_EFFECT_COUNT',meta.effects) end
 if meta.effects>0 then
  local key='NORMAL_EQUIP_EFFECT_COUNT_'..name
  if not reasons[key] then
   reasons[key]=true
   print('[BGXAI V5D] EQUIP_EFFECTS_PRESENT_'..name..'_'..meta.effects..
         '_NOT_AN_AUTOMATIC_EXCLUSION')
  end
 end
 -- Evaluate ONLY the current actor's kit, not unrelated kit bits.
 if not kitRestrictionAllowed(actor,meta,name) then return false end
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
  print('[BGXAI V5D] actor '..tostring(fld(actor,'m_id'))..
    ' eligible '..name..' type='..tostring(meta.typeId)..
    ' class='..tostring(class)..' race='..tostring(race))
 end
 return true,meta
end


-- Actor-first current proficiency: IESDP ITM 0x31 stores wprof.ids stat ID.
-- No fixed actor, item, party slot, or CRE. Existing EEex R27 observes these
-- m_nProficiencyXXX fields; the low three bits are proficiency pips.
local PROF_STAT={
 [89]='m_nProficiencyBastardSword',[90]='m_nProficiencyLongSword',
 [91]='m_nProficiencyShortSword',[92]='m_nProficiencyAxe',
 [93]='m_nProficiencyTwoHandedSword',[94]='m_nProficiencyKatana',
 [95]='m_nProficiencyScimitarWakisashiNinjaTo',[96]='m_nProficiencyDagger',
 [97]='m_nProficiencyWarhammer',[98]='m_nProficiencySpear',
 [99]='m_nProficiencyHalberd',[100]='m_nProficiencyFlailMorningStar',
 [101]='m_nProficiencyMace',[102]='m_nProficiencyQuarterStaff',
 [103]='m_nProficiencyCrossbow',[104]='m_nProficiencyLongBow',
 [105]='m_nProficiencyShortBow',[106]='m_nProficiencyDart',
 [107]='m_nProficiencySling',[108]='m_nProficiencyBlackjack',
 [111]='m_nProficiency2Handed',[112]='m_nProficiencySwordAndShield',
 [113]='m_nProficiencySingleWeapon',[114]='m_nProficiency2Weapon',
 [115]='m_nProficiencyClub'
}
local function actorPips(actor,meta)
 local field=meta and PROF_STAT[meta.proficiency]
 if not field then return nil end
 local fn=fld(actor,'getActiveStats')
 if type(fn)~='function' then return nil end
 local ok,stats=pcall(fn,actor)
 if not ok or not stats then return nil end
 local value=fld(stats,field)
 if not int(value,0,65535) then return nil end
 return value%8
end
local function actorRank(actor,item,offhandOccupied,requiredRole)
 local eligible,meta=simpleUsableItem(actor,item,requiredRole or 'MELEE')
 if not eligible then return nil end
 -- EE2.6 supports spare bow plus shield, shield inactive while bow selected.
 if meta.twoHanded and offhandOccupied and requiredRole~='LAUNCHER' then
  rejectItem(item,'TWO_HANDED_MELEE_OFFHAND_UNPROVEN')
  return nil end
 local pips=actorPips(actor,meta)
 if pips==nil then
  rejectItem(item,'ACTOR_PROFICIENCY_NOT_VERIFIED',meta.proficiency)
  return nil end
 return {pips=pips,prof=meta.proficiency,meta=meta}
end
local function inventoryCandidate(actor,first)
 -- Destination must be truly empty; do not disturb an existing weapon.
 local dest=nil
 for slot=35,38 do if first[slot].empty==true then dest=slot;break end end
 if not dest then diagnostic('HOLD_NO_EMPTY_WEAPON_SLOT');return nil end
 local offhandOccupied=first[9].empty~=true
 -- Evaluate the current actor before candidate weapons or enemies.
 local bestEquippedPips=-1
 for slot=35,38 do
  local item=first[slot]
  if item.empty~=true then
   local rank=actorRank(actor,item.resref,offhandOccupied)
   if rank then
    bestEquippedPips=math.max(bestEquippedPips,rank.pips)
   else
    -- Equipped bow must not block a compatible spare melee quickslot.
    local launcher=actorRank(actor,item.resref,offhandOccupied,'LAUNCHER')
    if not launcher then
     diagnostic('HOLD_EXISTING_WEAPON_RANK_NOT_PROVEN_'..item.resref)
     return nil
    end
   end
  end
 end
 local best=nil
 local topTie=false
 local seen={}
 for slot=18,33 do
  local item=first[slot]
  if item.empty~=true then
   if (item.flags==0 or item.flags==1) and item.a==0 and
       item.b==0 and item.c==0 and not seen[item.resref] then
    local rank=actorRank(actor,item.resref,offhandOccupied)
    if rank then
     if not best or rank.pips>best.pips then
      best={resref=item.resref,slot=slot,targetSlot=dest,
            pips=rank.pips,prof=rank.prof}
      topTie=false
     elseif rank.pips==best.pips then
      topTie=true
     end
    end
   end
   seen[item.resref]=true
  end
 end
 if not best then diagnostic('HOLD_NO_ACTOR_PROVEN_MELEE_BACKPACK_ITEM');return nil end
 if topTie then diagnostic('HOLD_ACTOR_PIPS_EQUAL_NO_TARGET_PROOF');return nil end
 -- Preserve manually equipped alternatives unless the new candidate has
 -- a strictly higher observed proficiency. Target DPR is not yet verified.
 if bestEquippedPips>=best.pips then
  diagnostic('KEEP_CURRENT_EQUIPPED_ACTOR_PROFICIENCY')
  return nil end
 local count=0
 for slot=0,38 do
  local item=first[slot]
  if item.empty~=true and item.resref==best.resref then count=count+1 end
 end
 if count~=1 then diagnostic('HOLD_DUPLICATE_ITEM_INSTANCE');return nil end
 diagnostic('ACTOR_FIRST_RANKED_'..best.resref..
   '_PIPS'..best.pips..'_TO'..dest..'_ACTOR'..tostring(fld(actor,'m_id')))
 return best
end

-- V5B SAFE-IDLE preparation: actor first, item type second, target NEVER
-- consulted. No combat action or attack timing assumed.
local function suitableLauncher(actor,first)
 local best=nil
 local tie=false
 local seen={}
 for slot=35,38 do
  local item=first[slot]
  if not item.empty then
   local ok,meta=simpleUsableItem(actor,item.resref,'LAUNCHER')
   if ok then
    local pips=actorPips(actor,meta)
    if pips~=nil then
     if not best or pips>best.pips then
      best={resref=item.resref,slot=slot,typeId=meta.typeId,
            launcherRequired=meta.launcherRequired,pips=pips,equipped=true,
            twoHanded=meta.twoHanded}
      tie=false
     elseif pips==best.pips and item.resref~=best.resref then tie=true end
    end
   end
  end
 end
 for slot=18,33 do
  local item=first[slot]
  if not item.empty and (item.flags==0 or item.flags==1) and
     item.a==0 and item.b==0 and item.c==0 and
     not seen[item.resref] then
   local ok,meta=simpleUsableItem(actor,item.resref,'LAUNCHER')
   if ok then
    local pips=actorPips(actor,meta)
    if pips~=nil then
     if not best or pips>best.pips then
      best={resref=item.resref,slot=slot,typeId=meta.typeId,
            launcherRequired=meta.launcherRequired,pips=pips,equipped=false,
            twoHanded=meta.twoHanded}
      tie=false
     elseif pips==best.pips and item.resref~=best.resref then tie=true end
    end
   end
   seen[item.resref]=true
  end
 end
 if tie then
  diagnostic('HOLD_LAUNCHER_PIPS_TIE_NO_ENEMY_EVIDENCE')
  return nil
 end
 return best
end
local function matchingAmmo(actor,first,launcherReq)
 for slot=11,14 do
  local item=first[slot]
  if item and not item.empty and int(item.a,1,65535) then
   local ok,meta=simpleUsableItem(actor,item.resref,'AMMO')
   if ok and meta.launcherRequired==launcherReq then return true end
  end
 end
 return false
end
local function prepareAmmo(actor,first,launcher)
 if not launcher or matchingAmmo(actor,first,launcher.launcherRequired) then
  return nil end
 local empty=nil
 for i=11,14 do if first[i].empty then empty=i;break end end
 if not empty then diagnostic('HOLD_NO_EMPTY_AMMO_QUIVER');return nil end
 local best=nil
 local ambiguous=false
 for i=18,33 do
  local item=first[i]
  if not item.empty and (item.flags==0 or item.flags==1) and
     int(item.a,1,65535) then
   local ok,meta=simpleUsableItem(actor,item.resref,'AMMO')
   if ok and meta.launcherRequired==launcher.launcherRequired then
    if best then ambiguous=true else
     best={resref=item.resref,slot=i,targetSlot=empty,
           pips=launcher.pips,kind='AMMO'}
    end
   end
  end
 end
 if ambiguous then
  diagnostic('HOLD_MULTIPLE_AMMO_STACKS_NO_TARGET_PROOF')
  return nil
 end
 if not best then
  diagnostic('HOLD_LAUNCHER_WITHOUT_COMPATIBLE_AMMO')
  return nil
 end
 local count=0
 for i=0,38 do
  if not first[i].empty and first[i].resref==best.resref then
   count=count+1 end
 end
 if count~=1 then diagnostic('HOLD_AMMO_RESREF_NOT_UNIQUE');return nil end
 diagnostic('IDLE_PREPARE_AMMO_'..best.resref..'_SLOT'..best.targetSlot)
 return best
end
local function prepareLauncher(actor,first,launcher)
 if not launcher or launcher.equipped or
    not matchingAmmo(actor,first,launcher.launcherRequired) then return nil end
 if not first[9].empty and launcher.twoHanded then
  local oneHand=false
  for i=35,38 do
   local x=first[i]
   if not x.empty then
    local ok,meta=simpleUsableItem(actor,x.resref,'MELEE')
    if ok and not meta.twoHanded then oneHand=true end
   end
  end
  if not oneHand then
   diagnostic('HOLD_LAUNCHER_SHIELD_WITHOUT_ONEHAND_PARTNER')
   return nil
  end
 end
 local dest=nil
 for i=35,38 do if first[i].empty then dest=i;break end end
 if not dest then diagnostic('HOLD_LAUNCHER_NO_EMPTY_QUICKSLOT');return nil end
 local count=0
 for i=0,38 do
  if not first[i].empty and first[i].resref==launcher.resref then
   count=count+1 end
 end
 if count~=1 then diagnostic('HOLD_LAUNCHER_RESREF_NOT_UNIQUE');return nil end
 diagnostic('IDLE_PREPARE_LAUNCHER_'..launcher.resref..'_SLOT'..dest)
 return {resref=launcher.resref,slot=launcher.slot,targetSlot=dest,
         pips=launcher.pips,kind='LAUNCHER'}
end
local function prepareShield(actor,first)
 if not first[9].empty then return nil end
 local hasOneHand=false
 -- EE2.6 may keep a shield with a spare launcher/2H quickslot.
 -- The shield gives NO AC when the ranged/2H item is selected.
 for i=35,38 do
  local item=first[i]
  if not item.empty then
   local ok,meta=simpleUsableItem(actor,item.resref,'MELEE')
   if ok then
    if not meta.twoHanded then hasOneHand=true end
   else
    local ranged=simpleUsableItem(actor,item.resref,'LAUNCHER')
    if not ranged then
     diagnostic('HOLD_SHIELD_UNKNOWN_QUICKSLOT_'..item.resref)
     return nil
    end
   end
  end
 end
 if not hasOneHand then return nil end
 local best=nil
 for i=18,33 do
  local item=first[i]
  if not item.empty and (item.flags==0 or item.flags==1) and
     item.a==0 and item.b==0 and item.c==0 then
   local ok,meta=simpleUsableItem(actor,item.resref,'SHIELD')
   if ok and not meta.twoHanded then
    if best then
     diagnostic('HOLD_MULTIPLE_SHIELDS_NO_ARMOR_BENEFIT_PROOF')
     return nil
    end
    best={resref=item.resref,slot=i,targetSlot=9,pips=0,kind='SHIELD'}
   end
  end
 end
 if not best then return nil end
 local count=0
 for i=0,38 do
  if not first[i].empty and first[i].resref==best.resref then
   count=count+1 end
 end
 if count~=1 then diagnostic('HOLD_SHIELD_RESREF_NOT_UNIQUE');return nil end
 diagnostic('IDLE_PREPARE_SHIELD_'..best.resref)
 return best
end
local function nextCandidate(actor,first)
 local id=fld(actor,'m_id')
 local done=S.done[id] or {}
 if not done.MELEE then
  local item=inventoryCandidate(actor,first)
  if item then item.kind='MELEE';return item end
 end
 local launcher=suitableLauncher(actor,first)
 if not done.AMMO then
  local item=prepareAmmo(actor,first,launcher)
  if item then return item end
 end
 if not done.LAUNCHER then
  local item=prepareLauncher(actor,first,launcher)
  if item then return item end
 end
 if not done.SHIELD then
  local item=prepareShield(actor,first)
  if item then return item end
 end
 diagnostic('IDLE_NO_SAFE_EQUIPMENT_DELTA')
 return nil
end
local function prove(actor,phase)
 local id=context(actor,phase)
 if not id then return nil end
 local peaceful=isolated(actor)
 local rescue=not peaceful and unarmedIdleRescue(actor)
 if not peaceful and not rescue then return nil end
 local a=inventory(actor)
 local b=inventory(actor)
 if not stableEqual(a,b) then return nil end
 local c=nil
 if rescue then
  -- No bow/shield/ammo swap in a fight. Equip only the strictly best
  -- unique, actor-proven melee weapon at a genuinely idle boundary.
  c=inventoryCandidate(actor,a)
  if c then c.kind='MELEE' end
 else c=nextCandidate(actor,a) end
 if not c then return nil end
 local again=context(actor,phase)
 if again~=id or (rescue and not unarmedIdleRescue(actor)) then return nil end
 return {id=id,actor=actor,item=c.resref,slot=c.slot,
         targetSlot=c.targetSlot,actorPips=c.pips,kind=c.kind,
         unarmedRescue=rescue}
end
-- Engine-driven two-call flow without cross-call userdata identity:
-- trigger only checks a CURRENT actor, action472 independently revalidates
-- the CURRENT actor + CURRENT backpack. There is no stored Lua userdata.
-- Lua userdata wrappers can differ even for the same native C++ actor.
-- The V4W runtime log proves XEquipItem/385 STARTED but slot35 did not change.
-- Do NOT conflate queued count with successful physical equip.
-- No extra started-action listener: this existing native BCS trigger gets
-- repeated chances to verify the result without sending extra actions.
local function pendingGate(actor,id)
 local p=S.pending[id]
 if p==nil then return false end
 local items=inventory(actor)
 if items and items[p.targetSlot] and items[p.slot] and
    items[p.targetSlot].empty==false and items[p.targetSlot].resref==p.item and
    items[p.slot].empty==true then
  S.done[id]=S.done[id] or {}
  S.done[id][p.kind]=true
  S.verified[id]={item=p.item,source=p.slot,targetSlot=p.targetSlot,
                  kind=p.kind,others=p.others}
  S.provenByKind[id]=S.provenByKind[id] or {}
  S.provenByKind[id][p.kind]={item=p.item,targetSlot=p.targetSlot}
  S.pending[id]=nil
  S.lastStatus='PHYSICAL_EQUIP_VERIFIED_'..p.item
  print('[BGXAI V5D] PHYSICAL_EQUIP_VERIFIED actor '..tostring(id)..
        ' item '..p.item..' source '..tostring(p.slot)..' targetSlot='..tostring(p.targetSlot))
  return true
 end
 local action=fld(fld(actor,'m_curAction'),'m_actionID')
 local q=fld(fld(actor,'m_queuedActions'),'m_nCount')
 local noInterrupt=fld(actor,'m_bNoInterrupt')
 local executing=fld(actor,'m_bInActionExecution')
 -- Do not treat a still-queued/started action as a failure. Never interrupt
 -- an EPS spell, attack, manual move, or engine native action 385.
 if action~=0 or q~=0 or noInterrupt~=0 or executing~=0 or
    not isolated(actor) then return true end
 p.safeIdleChecks=(p.safeIdleChecks or 0)+1
 if p.safeIdleChecks<3 then return true end
 local tryKey=tostring(id)..':'..tostring(p.kind)
 if (S.tries[tryKey] or 0)>=2 then
  S.done[id]=S.done[id] or {}
  S.done[id][p.kind]=true
  S.pending[id]=nil
  diagnostic('PHYSICAL_EQUIP_FAILED_AFTER_TWO_NATIVE_ATTEMPTS_'..p.item)
  return true
 end
 -- An idle re-attempt is allowed once, only after inventory and eligibility
 -- are independently proven again by the normal trigger + action gates.
 S.pending[id]=nil
 diagnostic('NATIVE385_NO_PHYSICAL_MOVE_IDLE_RETRY_ONCE_'..p.item)
 return false
end
-- Adapt the already existing V4Z 3-idle-check bounded manual re-arm.
-- This is not a new listener: it only runs from the same guarded BCS trigger.
-- Re-equip at most twice per kind/actor in this loaded game. No interrupt.
local function inventorySignature(items)
 local p={}
 for i=0,38 do
  local x=items[i]
  if not x then return nil end
  if x.empty then p[#p+1]=i..':-' else
   if not ref(x.resref) then return nil end
   p[#p+1]=table.concat({i,x.resref,x.flags,x.a,x.b,x.c},':')
  end
 end
 return table.concat(p,'|')
end
local function manualRearmGate(actor,id)
 local proven=S.provenByKind[id]
 local done=S.done[id]
 if not proven or not done or context(actor,'TRIGGER')~=id or
    not isolated(actor) then return false end
 local a=inventory(actor)
 local b=inventory(actor)
 if not a or not stableEqual(a,b) then return false end
 local sig=inventorySignature(a)
 if not sig then return false end
 S.rearms[id]=S.rearms[id] or {}
 S.rearmChecks[id]=S.rearmChecks[id] or {}
 for _,kind in ipairs({'MELEE','AMMO','LAUNCHER','SHIELD'}) do
  local proof=proven[kind]
  if proof and done[kind] and a[proof.targetSlot] and
     a[proof.targetSlot].empty==true then
   local total=0
   for slot=18,33 do
    local item=a[slot]
    if item and not item.empty and item.resref==proof.item and
       (item.flags==0 or item.flags==1) and
       (kind~='AMMO' or int(item.a,1,65535)) then total=total+1 end
   end
   if total==1 and (S.rearms[id][kind] or 0)<2 then
    local old=S.rearmChecks[id][kind]
    local checks=old and old.sig==sig and old.count+1 or 1
    S.rearmChecks[id][kind]={sig=sig,count=checks}
    if checks>=3 then
     S.rearms[id][kind]=(S.rearms[id][kind] or 0)+1
     done[kind]=nil
     S.tries[tostring(id)..':'..kind]=0
     proven[kind]=nil
     S.rearmChecks[id][kind]=nil
     diagnostic('SAFE_BACKPACK_REARM_'..kind..'_'..proof.item)
     return true
    end
   else S.rearmChecks[id][kind]=nil end
  else S.rearmChecks[id][kind]=nil end
 end
 return false
end

-- V5E combat path, under EXISTING V5D BCS globals, no second global owner.
-- ACTOR FIRST: rank usable items already in quickslots. TARGET SECOND:
-- close visible threat -> melee; far visible threat -> launcher with ammo.
-- No target DPR claim; while attack/selection/spell/movement runs the
-- existing context() returns HOLD, never cancels an EPS/manual action.
local function combatSafe(actor)
 return native('!InPartySlot(Myself,0)',actor) and
  native('!GlobalTimerNotExpired("MO_SpellCast","LOCALS")',actor) and
  native('ModalState(NONE)',actor) and
  native('!StateCheck(Myself,STATE_PANIC)',actor) and
  native('!StateCheck(Myself,STATE_HELPLESS)',actor) and
  native('!CombatCounter(0)',actor) and
  native('See(NearestEnemyOf(Myself))',actor)
end
local function combatActorChoices(actor,items)
 local bestM,bestR=nil,nil
 local tiedM,tiedR=false,false
 local offhand=items[9].empty~=true
 for slot=35,38 do
  local x=items[slot]
  if x and not x.empty then
   local m=actorRank(actor,x.resref,offhand,'MELEE')
   if m then
    if not bestM or m.pips>bestM.pips then
     bestM={slot=slot,resref=x.resref,pips=m.pips};tiedM=false
    elseif m.pips==bestM.pips and x.resref~=bestM.resref then
     tiedM=true
    end
   else
    local r=actorRank(actor,x.resref,offhand,'LAUNCHER')
    if r and matchingAmmo(actor,items,r.meta.launcherRequired) then
     if not bestR or r.pips>bestR.pips then
      bestR={slot=slot,resref=x.resref,pips=r.pips};tiedR=false
     elseif r.pips==bestR.pips and x.resref~=bestR.resref then
      tiedR=true
     end
    end
   end
  end
 end
 return tiedM and nil or bestM,tiedR and nil or bestR
end
local function combatTargetObject(actor)
 local fn=rawget(_G,'EEex_Object_EvalStringAsAIBase')
 if type(fn)~='function' then return nil,nil end
 local ok,obj=pcall(fn,'NearestEnemyOf(Myself)',actor)
 local id=ok and fld(obj,'m_id') or nil
 if not int(id,1,2147483647) or id==fld(actor,'m_id') then
  return nil,nil end
 return obj,id
end
local function combatTargetId(actor)
 local _,id=combatTargetObject(actor)
 return id
end
local function hitProbeItemHandle(actor,slot,expected)
 local eq=fld(actor,'m_equipment')
 local items=fld(eq,'m_items')
 local get=fld(items,'get')
 if type(get)~='function' then return nil end
 local ok,item=pcall(get,items,slot)
 if not ok or item==nil then return nil end
 local rr=fld(item,'cResRef')
 local getter=fld(rr,'get')
 if type(getter)~='function' then return nil end
 local good,name=pcall(getter,rr)
 if not good or type(name)~='string' or name:upper()~=expected.resref then return nil end
 local flags=fld(item,'m_flags')
 local a,b,c=fld(item,'m_useCount1'),fld(item,'m_useCount2'),fld(item,'m_useCount3')
 if flags~=expected.flags or a~=expected.a or b~=expected.b or c~=expected.c then return nil end
 return item
end
local function hitProbeStable(actor,targetObj,targetId,first,selected,ability)
 if context(actor,'TRIGGER')~=fld(actor,'m_id') or
    fld(targetObj,'m_id')~=targetId or combatTargetId(actor)~=targetId or
    fld(actor,'m_bAllowEffectListCall')~=1 then return false end
 local eq=fld(actor,'m_equipment')
 if fld(eq,'m_selectedWeapon')~=selected or
    fld(eq,'m_selectedWeaponAbility')~=ability then return false end
 local after=inventory(actor)
 return after~=nil and stableEqual(first,after)
end
local function hitProbeKey(actor,targetId,first,selected,ability)
 local parts={tostring(fld(actor,'m_id')),tostring(targetId),
  tostring(selected),tostring(ability)}
 for slot=18,33 do
  local x=first[slot]
  if x and not x.empty then
   parts[#parts+1]=table.concat({slot,x.resref,x.flags,x.a,x.b,x.c},':')
  else parts[#parts+1]=tostring(slot)..':EMPTY' end
 end
 return table.concat(parts,'|')
end
local function probeInventoryHitChance(actor,targetObj,targetId,first)
 local id=fld(actor,'m_id')
 local eq=fld(actor,'m_equipment')
 local selected=fld(eq,'m_selectedWeapon')
 local ability=fld(eq,'m_selectedWeaponAbility')
 if not int(id,1,2147483647) or not int(selected,11,38) or
    not (selected>=11 and selected<=14 or selected>=35 and selected<=38) or
    not int(ability,0,255) or fld(actor,'m_bAllowEffectListCall')~=1 then
  diagnostic('HOLD_HIT_PROBE_SELECTED_OR_DERIVED_STATS_INVALID');return false end
 local key=hitProbeKey(actor,targetId,first,selected,ability)
 if S.hitProbeCache[id]==key then return true end
 if context(actor,'TRIGGER')~=id or not combatSafe(actor) then
  diagnostic('HOLD_HIT_PROBE_NOT_EXISTING_IDLE_TRIGGER');return false end
 local api=rawget(_G,'EEex')
 local hitFn=api and fld(api,'GetWeaponHitChance')
 local immuneFn=api and fld(api,'IsImmuneToWeapon')
 if type(hitFn)~='function' then
  diagnostic('HOLD_HIT_PROBE_HIT_CHANCE_API_UNAVAILABLE')
  if type(immuneFn)~='function' then
   diagnostic('HIT_PROBE_IMMUNITY_API_UNAVAILABLE_OPTIONAL')
  end
  S.hitProbeCache[id]=key
  return false end
 if type(immuneFn)~='function' then
  -- Unverified immunity slot semantics cannot veto the primary hit probe.
  diagnostic('HIT_PROBE_IMMUNITY_API_UNAVAILABLE_OPTIONAL')
  immuneFn=nil
 end
 local selectedRaw=first[selected]
 if not selectedRaw or selectedRaw.empty then
  diagnostic('HOLD_HIT_PROBE_SELECTED_ITEM_MISSING');return false end
 local selectedHandle=hitProbeItemHandle(actor,selected,selectedRaw)
 if not selectedHandle then
  diagnostic('HOLD_HIT_PROBE_SELECTED_CITEM_IDENTITY');return false end
 local baseOk,baseChance=pcall(hitFn,actor,targetObj,selectedHandle,ability,false)
 local baseImmuneOk,baseImmune=false,nil
 if immuneFn then
  baseImmuneOk,baseImmune=pcall(immuneFn,actor,targetObj,selected,selectedHandle,ability)
 end
 if not hitProbeStable(actor,targetObj,targetId,first,selected,ability) then
  diagnostic('HOLD_HIT_PROBE_DRIFT_AFTER_SELECTED_BASELINE');return false end
 if baseOk and int(baseChance,0,100) then
  local baselineImmuneText='UNKNOWN'
  if baseImmuneOk and type(baseImmune)=='boolean' then baselineImmuneText=tostring(baseImmune) end
  diagnostic('HIT_PROBE_BASELINE_TARGET'..targetId..'_'..selectedRaw.resref..
   '_PCT'..baseChance..'_IMMUNE_RAW_'..baselineImmuneText)
 else diagnostic('HIT_PROBE_BASELINE_UNRECOGNIZED_TARGET'..targetId) end
 local destination=nil
 for slot=35,38 do if first[slot] and first[slot].empty then destination=slot;break end end
 local duplicate={}
 for slot=0,38 do
  local x=first[slot]
  if x and not x.empty then duplicate[x.resref]=(duplicate[x.resref] or 0)+1 end
 end
 local examined,hitCount,immuneCount=0,0,0
 for slot=18,33 do
  local x=first[slot]
  if x and not x.empty and (x.flags==0 or x.flags==1) and
     x.a==0 and x.b==0 and x.c==0 and duplicate[x.resref]==1 then
   local usable,meta=simpleUsableItem(actor,x.resref,'ANY_PHYSICAL',true)
   if usable and meta.abilities==1 and
      (meta.firstAbilityAttackTypeRaw==1 or meta.firstAbilityAttackTypeRaw==2) then
    local handle=hitProbeItemHandle(actor,slot,x)
    if not handle then
     diagnostic('HOLD_HIT_PROBE_CANDIDATE_CITEM_IDENTITY_'..slot)
     return false end
    local callOk,chance=pcall(hitFn,actor,targetObj,handle,0,false)
    if not hitProbeStable(actor,targetObj,targetId,first,selected,ability) then
     diagnostic('HOLD_HIT_PROBE_DRIFT_AFTER_CANDIDATE_'..slot);return false end
    local immuneOk,immune=nil,nil
    if destination~=nil and immuneFn then
     immuneOk,immune=pcall(immuneFn,actor,targetObj,destination,handle,0)
     if not hitProbeStable(actor,targetObj,targetId,first,selected,ability) then
      diagnostic('HOLD_HIT_PROBE_DRIFT_AFTER_IMMUNITY_'..slot);return false end
    end
    examined=examined+1
    if callOk and int(chance,0,100) then
     hitCount=hitCount+1
     local delta=baseOk and int(baseChance,0,100) and chance-baseChance or 'NA'
     diagnostic('HIT_PROBE_CANDIDATE_TARGET'..targetId..'_SLOT'..slot..'_'..
      x.resref..'_PCT'..chance..'_DELTA'..tostring(delta))
    else diagnostic('HIT_PROBE_CANDIDATE_API_UNRECOGNIZED_TARGET'..targetId..'_SLOT'..slot..'_'..x.resref) end
    if immuneOk and type(immune)=='boolean' then
     immuneCount=immuneCount+1
     diagnostic('HIT_PROBE_IMMUNITY_RAW_UNVERIFIED_TARGET'..targetId..'_SLOT'..slot..
      '_'..x.resref..'_'..tostring(immune)..'_DEST'..tostring(destination))
    end
   end
  end
 end
 if not hitProbeStable(actor,targetObj,targetId,first,selected,ability) then
  diagnostic('HOLD_HIT_PROBE_DRIFT_AT_BATCH_END');return false end
 diagnostic('HIT_PROBE_BATCH_DONE_TARGET'..targetId..'_CANDIDATES'..examined..
  '_HIT_RETURNED'..hitCount..'_IMMUNITY_RAW'..immuneCount)
 S.hitProbeCache[id]=key
 return true
end
-- BG2 Radar Overlay (MIT, Aleksandra Lukianchenko): enemy live
-- CDerivedStats includes physical resistances. Use the *same data* through
-- EEex's existing sprite:getActiveStats(), rather than Radar's external
-- ReadProcessMemory offsets. Unavailable data -> no switch.
local RESIST_BY_DAMAGE_TYPE={
 [1]='m_nResistPiercing', [2]='m_nResistCrushing',
 [3]='m_nResistSlashing', [4]='m_nResistMissile'
}
local function targetResistSnapshot(target)
 local active=fld(target,'getActiveStats')
 if type(active)~='function' then return nil end
 local ok,stats=pcall(active,target)
 if not ok or not stats then return nil end
 local result={}
 for damageType,field in pairs(RESIST_BY_DAMAGE_TYPE) do
  local value=fld(stats,field)
  if not int(value,-100,300) then return nil end
  result[damageType]=value
 end
 return result
end
local function exactMeleeDamageType(itemName,meta)
 if type(meta)~='table' or meta.role~='MELEE' or
    meta.abilities~=1 or
    not int(meta.firstAbilityOffset,114,4096) then return nil end
 local demand=rawget(_G,'EEex_Resource_Demand')
 local ptrOf=rawget(_G,'EEex_UDToPtr')
 local readU8=rawget(_G,'EEex_ReadU8')
 local readU16=rawget(_G,'EEex_ReadU16')
 if type(demand)~='function' or type(ptrOf)~='function' or
    type(readU8)~='function' or type(readU16)~='function' then
  return nil end
 local ok,typeId=pcall(function()
  local resource=demand(itemName,'ITM')
  local p=ptrOf(resource)
  if not int(p,4096,9007199254740991) or
     readU8(p)~=73 or readU8(p+1)~=84 or
     readU8(p+2)~=77 or readU8(p+3)~=32 then return nil end
  local ability=p+meta.firstAbilityOffset
  if readU8(ability)~=1 or readU8(ability+2)~=1 then return nil end
  local damageType=readU16(ability+0x1c)
  if not RESIST_BY_DAMAGE_TYPE[damageType] then return nil end
  -- Do not rank uncertain or non-damaging weapon ability configurations.
  local diceSides=readU8(ability+0x16)
  local diceCount=readU8(ability+0x18)
  local damageBonus=readU16(ability+0x1a)
  local abilityEffects=readU16(ability+0x1e)
  if not int(diceSides,1,200) or not int(diceCount,1,100) or
     not int(damageBonus,0,65535) or abilityEffects~=0 then return nil end
  return damageType
 end)
 if not ok then return nil end
 return typeId
end
local function targetResistanceMeleeSwitch(actor,targetObj,targetId,first,selected,phase)
 if not int(selected,35,38) or
    fld(actor,'m_bAllowEffectListCall')~=1 then return nil end
 local old=first[selected]
 if not old or old.empty then return nil end
 local offhandOccupied=first[9].empty~=true
 local oldRank=actorRank(actor,old.resref,offhandOccupied,'MELEE')
 if not oldRank then return nil end
 local oldType=exactMeleeDamageType(old.resref,oldRank.meta)
 if not oldType then return nil end
 local function stable()
  if context(actor,phase)~=fld(actor,'m_id') or
     not combatSafe(actor) or
     combatTargetId(actor)~=targetId or
     fld(targetObj,'m_id')~=targetId or
     fld(fld(actor,'m_equipment'),'m_selectedWeapon')~=selected or
     fld(actor,'m_bAllowEffectListCall')~=1 then return false end
  local snapshot=inventory(actor)
  return snapshot~=nil and stableEqual(first,snapshot)
 end
 if not stable() then return nil end
 local firstRead=targetResistSnapshot(targetObj)
 if not firstRead or not stable() then
  diagnostic('HOLD_TARGET_RESIST_LIVE_ACTIVE_STATS_UNAVAILABLE')
  return nil end
 local secondRead=targetResistSnapshot(targetObj)
 if not secondRead or not stable() then return nil end
 for typeId=1,4 do
  if firstRead[typeId]~=secondRead[typeId] then
   diagnostic('HOLD_TARGET_RESIST_SNAPSHOT_DRIFT')
   return nil end
 end
 local oldRes=secondRead[oldType]
 local best,bestDelta,tied=nil,nil,false
 for slot=35,38 do
  if slot~=selected then
   local candidate=first[slot]
   if candidate and not candidate.empty and candidate.resref~=old.resref then
    local rank=actorRank(actor,candidate.resref,offhandOccupied,'MELEE')
    if rank then
     local kind=exactMeleeDamageType(candidate.resref,rank.meta)
     local resistance=kind and secondRead[kind] or nil
     if resistance and kind~=oldType then
      local delta=oldRes-resistance
      -- Preserve weapon proficiency unless the CURRENT damage type is
      -- fully resisted. Raw damage resist != complete weapon immunity.
      local convincing=(oldRes>=100 and resistance<=50) or
        (rank.pips>=oldRank.pips and delta>=50 and resistance<=25)
      if convincing and delta>=50 then
       if not best or delta>bestDelta then
        best={slot=slot,resref=candidate.resref,pips=rank.pips}
        bestDelta=delta;tied=false
       elseif delta==bestDelta then
        tied=true
       end
      end
     end
    end
   end
  end
 end
 if not stable() or tied or not best then return nil end
 local endRead=targetResistSnapshot(targetObj)
 if not endRead or not stable() then return nil end
 for typeId=1,4 do
  if endRead[typeId]~=secondRead[typeId] then
   diagnostic('HOLD_TARGET_RESIST_FINAL_SNAPSHOT_DRIFT')
   return nil end
 end
 diagnostic('TARGET_RESIST_ADVANTAGE_TARGET'..targetId..
    '_FROM_'..old.resref..'_PCT'..oldRes..
    '_TO_'..best.resref..'_DIFF'..bestDelta)
 return best
end

-- V5K: only switch between already-equipped melee quickslots when both
-- native hit-chance and weapon-immunity results support a better candidate.
-- Actor eligibility/proficiency is evaluated FIRST; target second.
-- No claimed DPR: a 15-percentage-point hit improvement is a conservative
-- to-hit-only criterion, not a proof of total damage superiority.
local function targetMeleeSwitch(actor,targetObj,targetId,first,selected,phase)
 if not int(selected,35,38) or
    fld(actor,'m_bAllowEffectListCall')~=1 then return nil end
 local api=rawget(_G,'EEex')
 local hitFn=api and fld(api,'GetWeaponHitChance')
 local immuneFn=api and fld(api,'IsImmuneToWeapon')
 if type(hitFn)~='function' or type(immuneFn)~='function' then
  diagnostic('HOLD_TARGET_MELEE_NATIVE_HIT_OR_IMMUNITY_API_MISSING')
  return nil end
 local old=first[selected]
 if not old or old.empty then return nil end
 local offhand=first[9].empty~=true
 local oldRank=actorRank(actor,old.resref,offhand,'MELEE')
 if not oldRank then return nil end
 local oldHandle=hitProbeItemHandle(actor,selected,old)
 if not oldHandle then return nil end
 local function stable()
  if context(actor,phase)~=fld(actor,'m_id') or
     not combatSafe(actor) or
     combatTargetId(actor)~=targetId or
     fld(targetObj,'m_id')~=targetId or
     fld(fld(actor,'m_equipment'),'m_selectedWeapon')~=selected or
     fld(actor,'m_bAllowEffectListCall')~=1 then return false end
  local after=inventory(actor)
  return after~=nil and stableEqual(first,after)
 end
 if not stable() then return nil end
 local oldOK,oldChance=pcall(hitFn,actor,targetObj,oldHandle,0,false)
 local oldImmuneOK,oldImmune=pcall(immuneFn,actor,targetObj,selected,oldHandle,0)
 if not stable() or not oldOK or not int(oldChance,0,100) or
    not oldImmuneOK or type(oldImmune)~='boolean' then
  diagnostic('HOLD_TARGET_MELEE_BASELINE_UNVERIFIED')
  return nil end
 local best=nil
 local ambiguous=false
 for slot=35,38 do
  if slot~=selected then
   local x=first[slot]
   if x and not x.empty and
      x.resref~=old.resref then
    local rank=actorRank(actor,x.resref,offhand,'MELEE')
    if rank and (oldImmune or rank.pips>=oldRank.pips) then
     local handle=hitProbeItemHandle(actor,slot,x)
     if not handle then return nil end
     local hitOK,chance=pcall(hitFn,actor,targetObj,handle,0,false)
     local immOK,immune=pcall(immuneFn,actor,targetObj,slot,handle,0)
     if not stable() then
      diagnostic('HOLD_TARGET_MELEE_ACTOR_OR_TARGET_DRIFT')
      return nil end
     if hitOK and int(chance,0,100) and
        immOK and type(immune)=='boolean' and not immune and
        (oldImmune or chance>=oldChance+15) then
      if not best or chance>best.hit then
       best={slot=slot,resref=x.resref,pips=rank.pips,hit=chance}
       ambiguous=false
      elseif chance==best.hit then
       ambiguous=true
      end
     end
    end
   end
  end
 end
 if not stable() or ambiguous or not best then return nil end
 diagnostic('TARGET_MELEE_NATIVE_ADVANTAGE_'..old.resref..
   '_PCT'..oldChance..'_IMMUNE'..tostring(oldImmune)..
   '_TO_'..best.resref..'_PCT'..best.hit)
 return {slot=best.slot,resref=best.resref,pips=best.pips}
end

local function combatCandidate(actor,phase)
 local id=context(actor,phase)
 if not id or not combatSafe(actor) then return nil end
 local a,b=inventory(actor),inventory(actor)
 if not a or not stableEqual(a,b) then return nil end
 local targetObj,target=combatTargetObject(actor)
 if not target or context(actor,phase)~=id then return nil end
 if phase=='TRIGGER' then probeInventoryHitChance(actor,targetObj,target,a) end
 local melee,launcher=combatActorChoices(actor,a)
 if not melee and not launcher then return nil end
 local sel=fld(fld(actor,'m_equipment'),'m_selectedWeapon')
 if not int(sel,-65536,65535) then return nil end
 -- 6/12-foot hysteresis, independently checked on both BCS phases.
 local close=native('Range(NearestEnemyOf(Myself),6)',actor)
 local far=not close and native('!Range(NearestEnemyOf(Myself),12)',actor)
 local ranged=native('IsWeaponRanged(Myself)',actor)
 local c,mode=nil,nil
 if sel==10 and far and launcher and native('CanEquipRanged()',actor) then
  c=launcher;mode='FIST_RECOVER_LAUNCHER'
 elseif sel==10 and melee then
  c=melee;mode='FIST_RECOVER_MELEE'
 elseif close and ranged and melee then c=melee;mode='CLOSE_MELEE'
 elseif far and not ranged and launcher and
        native('CanEquipRanged()',actor) then
  c=launcher;mode='FAR_LAUNCHER'
 elseif close and not ranged and int(sel,35,38) then
  -- Target-aware path cannot override an existing ranged->melee rescue.
  -- Requires observed item-specific native odds and immunity for both slots.
  local better=targetMeleeSwitch(actor,targetObj,target,a,sel,phase) or
   targetResistanceMeleeSwitch(actor,targetObj,target,a,sel,phase)
  if better then c=better;mode='TARGET_MELEE' end
 end
 if not c then return nil end
 if not target or context(actor,phase)~=id then return nil end
 return {id=id,target=target,slot=c.slot,resref=c.resref,pips=c.pips,
         selected=sel,mode=mode,
         action='SelectWeaponAbility(SLOT_WEAPON'..
                tostring(c.slot-35)..',0)'}
end
local function parseCombatAction92(action)
 local parse=rawget(_G,'EEex_Action_ParseResponseString')
 local each=rawget(_G,'EEex_Utility_IterateCPtrList')
 if type(parse)~='function' or type(each)~='function' then return false end
 local resource=nil
 local ok,out=pcall(function()
  resource=parse(action)
  local x={count=0}
  each(resource.m_curResponse.m_actionList,function(a)
   x.count=x.count+1;x.op=fld(a,'m_actionID')
  end)
  return x
 end)
 if resource~=nil then pcall(function()resource:free()end)end
 return ok and type(out)=='table' and out.count==1 and out.op==92
end
local function runCombat(actor,id,armed)
 S.combatArm[id]=nil
 local c=combatCandidate(actor,'ACTION')
 if not c or c.id~=id or c.target~=armed.target or
    c.slot~=armed.slot or c.resref~=armed.resref or
    c.selected~=armed.selected or c.mode~=armed.mode or
    c.action~=armed.action then
  diagnostic('HOLD_COMBAT_ACTOR_TARGET_OR_WEAPON_CHANGED')
  return -1 end
 local previous=S.combatLast[id]
 if previous and previous.target==c.target and previous.mode==c.mode
    and previous.selected==c.selected and previous.resref==c.resref then
  diagnostic('HOLD_COMBAT_DUPLICATE_SAME_NATIVE_STATE')
  return -1 end
 if not parseCombatAction92(c.action) then
  diagnostic('HOLD_COMBAT_NATIVE_92_PARSE_FAILED');return -1 end
 if context(actor,'ACTION')~=id or not combatSafe(actor) or
    combatTargetId(actor)~=c.target then
  diagnostic('HOLD_COMBAT_FINAL_CONTEXT_DRIFT');return -1 end
 local queue=rawget(_G,'EEex_Action_QueueResponseStringOnAIBase')
 if type(queue)~='function' then
  diagnostic('HOLD_COMBAT_QUEUE_API_UNAVAILABLE');return -1 end
 if fld(fld(actor,'m_queuedActions'),'m_nCount')~=0 then return -1 end
 local ok=pcall(queue,c.action,actor)
 local after=fld(fld(actor,'m_queuedActions'),'m_nCount')
 if not ok or not int(after,1,512) then
  diagnostic('HOLD_COMBAT_92_QUEUE_NOT_CONFIRMED');return -1 end
 S.combatLast[id]={target=c.target,mode=c.mode,
                   selected=c.selected,resref=c.resref}
 S.combatSubmitted=S.combatSubmitted+1
 diagnostic('COMBAT_92_QUEUED_'..c.mode..'_'..c.resref)
 return -1
end

local function trigger()
 if not triggerEvaluatedInSession then
  triggerEvaluatedInSession=true
  print('[BGXAI V5D] universal DPLAYER BCS trigger evaluated')
 end
 local actor=rawget(_G,'EEex_LuaTrigger_Object')
 if actor==nil or not S.active then return false end
 local id=fld(actor,'m_id')
 S.currentActorId=id
 if not int(id,1,2147483647) then
  return hold('HOLD_TRIGGER_NATIVE_ACTOR_MISSING') end
 if not S.seenActors[id] then
  S.seenActors[id]=true
  local ai=fld(actor,'m_typeAI')
  print('[BGXAI V5D] ACTOR_SEEN id='..tostring(id)..
        ' class='..tostring(fld(ai,'m_Class'))..
        ' race='..tostring(fld(ai,'m_Race')))
 end
 if pendingGate(actor,id) then return false end
 if S.frozen[id] then return false end
 -- When native385 was issued during DETECTTRAPS, give stock action13 a chance
 -- to restore search before any further gear order; never force FindTraps().
 if S.trapResume[id] then
  if native('ModalState(DETECTTRAPS)',actor) then
   S.trapResume[id]=nil
   S.trapResumeObserved=S.trapResumeObserved+1
   diagnostic('FINDTRAPS_RESUMED_AFTER_NATIVE385')
   -- Yield this script pass after confirmation; let existing trap AI run.
   return false
  else
   diagnostic('WAIT_EXISTING_BDAI_FINDTRAPS_RESTART')
   return false
  end
 end
 -- V5E: never rearm a deliberately unequipped companion item without
 -- a provable engine-not-manual removal; no such native proof exists.
 -- manualRearmGate intentionally NOT called.
 -- Existing EEex BCS gate handles idle equipment AND combat selection.
 S.combatArm[id]=nil
 if context(actor,'TRIGGER')==id and not S.pending[id] then
  local c=combatCandidate(actor,'TRIGGER')
  if c then
   local old=S.combatLast[id]
   if not (old and old.target==c.target and old.mode==c.mode
           and old.selected==c.selected and old.resref==c.resref) then
    S.combatArm[id]=c
    return true
   end
  end
 end
 id=context(actor,'TRIGGER')
 if not id then return false end
 local candidate=prove(actor,'TRIGGER')
 if not candidate then return false end
 return true
end

local function parsedNativeAction(action,requiredItem,targetSlot)
 local parse=rawget(_G,'EEex_Action_ParseResponseString')
 local each=rawget(_G,'EEex_Utility_IterateCPtrList')
 if type(parse)~='function' or type(each)~='function' then
  diagnostic('HOLD_NATIVE_ACTION_PARSER_INTROSPECTION_UNAVAILABLE')
  return false end
 local sf=nil
 local ok,data=pcall(function()
  sf=parse(action)
  local out={count=0}
  each(sf.m_curResponse.m_actionList,function(a)
   out.count=out.count+1
   out.op=fld(a,'m_actionID')
   out.s1=fld(fld(fld(a,'m_string1'),'m_pchData'),'get')
   local str=fld(fld(a,'m_string1'),'m_pchData')
   if type(out.s1)=='function' then out.item=out.s1(str) end
   out.n1=fld(a,'m_specificID')
   out.n2=fld(a,'m_specificID2')
   out.n3=fld(a,'m_specificID3')
  end)
  return out
 end)
 if sf~=nil then pcall(function()sf:free()end)end
 if not ok or type(data)~='table' then
  diagnostic('HOLD_NATIVE_ACTION_PARSE_EXCEPTION')
  return false end
 print('[BGXAI V5D] PARSED385 opcode='..tostring(data.op)..
   ' item='..tostring(data.item)..
   ' numeric='..tostring(data.n1)..','..tostring(data.n2)..','..
   tostring(data.n3)..' count='..tostring(data.count))
 -- For BGEE SCRIPT action385, slot=35, EQUIP=1; log the three raw numeric
 -- fields before making a binding claim, as their native field order varies.
 if data.count~=1 or data.op~=385 or data.n1~=targetSlot or
    data.n2~=1 or type(data.item)~='string' or
    data.item:upper()~=requiredItem then
  diagnostic('HOLD_NATIVE_PARSED385_ITEM_OR_OPCODE_MISMATCH')
  return false end
 return true
end

local function run()
 local actor=rawget(_G,'EEex_LuaAction_Object')
 local id=fld(actor,'m_id')
 S.currentActorId=id
 if not int(id,1,2147483647) or not S.active or
    S.frozen[id] or S.pending[id] then
  diagnostic('HOLD_ACTION472_ACTOR_INACTIVE_CONSUMED_OR_PENDING')
  return -1 end
 if S.combatArm[id] then
  return runCombat(actor,id,S.combatArm[id])
 end
 S.attempted=S.attempted+1
 local candidate=prove(actor,'ACTION')
 if not candidate then
  diagnostic('HOLD_ACTION472_CURRENT_CONTEXT_OR_ITEM_UNPROVEN')
  return -1 end
 local tryKey=tostring(id)..':'..tostring(candidate.kind)
 if (S.tries[tryKey] or 0)>=2 then
  S.done[id]=S.done[id] or {}
  S.done[id][candidate.kind]=true
  diagnostic('HOLD_ACTION472_KIND_TWO_TRIES_EXHAUSTED_'..candidate.kind)
  return -1 end
 local queue=rawget(_G,'EEex_Action_QueueResponseStringOnAIBase')
 if type(queue)~='function' then
  diagnostic('HOLD_ACTION472_NATIVE_QUEUE_API_MISSING')
  S.frozen[id]=true
  return -1 end
 local before=fld(fld(actor,'m_queuedActions'),'m_nCount')
 if before~=0 then
  diagnostic('HOLD_ACTION472_QUEUE_CHANGED_BEFORE_DISPATCH')
  return -1 end
 -- Numeric BGEE weapon quickslots 35..38, EQUIP=1; independently parse.
 local action='XEquipItem("'..candidate.item..'",Myself,'..
               tostring(candidate.targetSlot)..',1)'
 if not parsedNativeAction(action,candidate.item,candidate.targetSlot) then
  S.frozen[id]=true
  return -1 end
 local snapshot=inventory(actor)
 if not snapshot or snapshot[candidate.targetSlot].empty~=true then
  diagnostic('HOLD_NATIVE_PRE_QUEUE_DESTINATION_CHANGED');return -1 end
 local others={}
 for _,slot in ipairs({9,35,36,37,38}) do
  if slot~=candidate.targetSlot then
   others[slot]=snapshot[slot].empty and '' or snapshot[slot].resref
  end
 end
 -- Capture state BEFORE queue; native385 may end DETECTTRAPS immediately.
 -- It is not safe to infer the old mode after the engine accepts an action.
 local wasDetectTraps=native('ModalState(DETECTTRAPS)',actor)
 local ok=pcall(queue,action,actor)
 local after=fld(fld(actor,'m_queuedActions'),'m_nCount')
 if not ok or not int(after,0,512) or after<=before then
  S.frozen[id]=true
  diagnostic('HOLD_ACTION472_NATIVE385_NOT_QUEUED')
  return -1 end
 S.tries[tryKey]=(S.tries[tryKey] or 0)+1
 S.pending[id]={item=candidate.item,slot=candidate.slot,
                kind=candidate.kind,targetSlot=candidate.targetSlot,others=others,
                safeIdleChecks=0,attempt=S.tries[tryKey]}
 -- Do not assume action385 automatically preserves a thief modal.
 -- Once issued in DETECTTRAPS, block subsequent gear staging until stock
 -- BDAI FindTraps(13) is observed again; do not cancel or toggle it ourselves.
 if wasDetectTraps then
  S.trapResume[id]={item=candidate.item,kind=candidate.kind}
  diagnostic('FINDTRAPS_NATIVE385_QUEUED_AWAIT_STOCK_RESUME')
 end
 S.submitted=S.submitted+1
 S.lastStatus='NATIVE385_QUEUED_PENDING_PHYSICAL_VERIFICATION'
 print('[BGXAI V5D] actor '..tostring(id)..' native385 queued '..
       candidate.item..' source '..tostring(candidate.slot)..
       ' -> '..tostring(candidate.targetSlot)..'; actorPips='..
       tostring(candidate.actorPips)..'; kind='..tostring(candidate.kind)..
        '; try='..tostring(S.tries[tryKey])..
       '; queue='..tostring(after)..'; NOT YET EQUIPPED')
 return -1
end

-- A game destroy invalidates actor pointers and the one-shot table.
-- This is a lifecycle hook only; NOT another started-action listener.
local onDestroy=rawget(_G,'EEex_GameState_AddDestroyedListener')
if type(onDestroy)=='function' then
 pcall(onDestroy,function()
  S.frozen={}
  S.combatArm={}
  S.combatLast={}
  S.combatSubmitted=0
  S.hitProbeCache={}
  S.trapResume={}
  S.trapResumeObserved=0
  S.done={}
  S.provenByKind={}
  S.rearms={}
  S.rearmChecks={}
  S.seenActors={}
  S.currentActorId=nil
  S.pending={}
  S.tries={}
  S.verified={}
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
 S.lastStatus='ACTIVE_NPC_IDLE_EQUIP_AND_COMBAT_QUICKSLOT_NO_MANUAL_REARM'
 print('[BGXAI V5D] native item eligibility by current actor, no hardcoded CRE')
end
rawset(_G,'BGXAI_V4_IDLE_FIRST_LIVE_STATUS',function()
 return {schema=S.schema,status=S.lastStatus,active=S.active,
  attempted=S.attempted,submitted=S.submitted,
  manualRearmEnabled=false,manualRearmLimitPerKind=0,manualOverridePreserved='no_automatic_backpack_rearm',
  combatQuickslotSwitchActive=true,combatSwitchesQueued=S.combatSubmitted,
  findTrapsModalGearEnabled=true,findTrapsRestartsObserved=S.trapResumeObserved,
  findTrapsResumePending=(function() local n=0 for _ in pairs(S.trapResume) do n=n+1 end return n end)(),
  activeAttackCompletionProven=false,manualEpsOriginProofAvailable=false,
  physicalEquipProven=S.lastStatus:find('^PHYSICAL_EQUIP_VERIFIED_')~=nil,
  scope='ACTOR_FIRST_SAFE_IDLE_MELEE_AMMO_LAUNCHER_SHIELD_ONLY',
  manualEpsAndCombatInstructionsNeverCleared=true,
  targetSpecificDPRRankingInstalled=false,
  version='V5G_NPC_DETECTTRAPS_GEAR_GUARDED'}
end)
