-- BGXAI: bounded read-only hit-chance probe for unequipped backpack CItems.
-- SOURCE ONLY. Called explicitly by the existing R27 callback owner; no new hook.
-- No equip/select/action/LOCALS/file writes, queue changes or listener registration.
local M={schema="BGXAI_WEAPON_INVENTORY_HIT_CHANCE_RO_V1",installed=false,maxCandidates=16}
local function integer(x,lo,hi)
 return type(x)=="number" and x==x and x~=math.huge and x~=-math.huge and
  x%1==0 and x>=lo and x<=hi
end
local function resref(x)
 return type(x)=="string" and #x>=1 and #x<=8 and not x:find("[^%w_#%-]")
end
local function field(o,k)
 if o==nil then return nil end
 local ok,v=pcall(function() return o[k] end)
 return ok and v or nil
end
local function out(status,reason,more)
 local x={schema=M.schema,status=status,reason=reason,installed=false,
  sourceOnly=true,readOnly=true,executable=false,dispatchAuthorized=false,
  weaponSwitchAuthorized=false,inventoryMoveAuthorized=false,
  ordersSent=0,localsWritten=0,actionQueueCleared=false,
  currentActionPreserved=true,actionQueueUntouched=true,
  selectionMutated=false,inventoryMutated=false,gameModified=false,
  nativeEvidenceAuthenticated=false,liveRuntimeVerified=false,
  candidateHitChanceVerified=false,candidateImmunityVerified=false,
  candidateImmunitySlotSemanticsVerified=false,
  alternateSlotAPRVerified=false,alternateSlotTHAC0Verified=false,
  alternateSlotDamageVerified=false,completeActiveEffectsVerified=false,
  manualEPSOriginVerified=false,safeRoundBoundaryVerified=false,
  effectiveWeaponRankingAuthorized=false}
 if type(more)=="table" then for k,v in pairs(more) do x[k]=v end end
 return x
end
local function rawSlot(raw,s)
 if s>=18 and s<=33 then return raw.backpack.slots[s]
 elseif s>=35 and s<=38 then return raw.quick[s]
 else return raw.other[s] end
end
local function liveItem(items,s)
 local get=field(items,"get")
 if type(get)~="function" then return nil,"ITEM_GETTER_MISSING" end
 local ok,item=pcall(get,items,s)
 if not ok then return nil,"ITEM_GET_FAILED" end
 if item==nil then return {empty=true} end
 local rr=field(item,"cResRef")
 local getter=field(rr,"get")
 if type(getter)~="function" then return nil,"ITEM_RESREF_GETTER_MISSING" end
 local good,name=pcall(getter,rr)
 if not good or type(name)~="string" then return nil,"ITEM_RESREF_UNREADABLE" end
 if name=="" then return {empty=true} end
 local flags=field(item,"m_flags")
 local a,b,c=field(item,"m_useCount1"),field(item,"m_useCount2"),field(item,"m_useCount3")
 if not resref(name) or not integer(flags,0,4294967295) or
  not integer(a,0,65535) or not integer(b,0,65535) or not integer(c,0,65535) then
  return nil,"ITEM_RAW_FIELDS_UNREADABLE"
 end
 return {empty=false,handle=item,resref=name:upper(),flagsRaw=flags,
  useCount1Raw=a,useCount2Raw=b,useCount3Raw=c}
end
local function sameItem(now,expected)
 if type(now)~="table" or type(expected)~="table" then return false end
 if expected.status=="EMPTY" then return now.empty==true end
 return now.empty==false and now.resref==expected.resref:upper() and
  now.flagsRaw==expected.flagsRaw and now.useCount1Raw==expected.useCount1Raw and
  now.useCount2Raw==expected.useCount2Raw and now.useCount3Raw==expected.useCount3Raw
end
local function countResref(raw,name)
 local n=0
 for s=0,38 do
  local x=rawSlot(raw,s)
  if type(x)~="table" then return nil end
  if x.status=="PRESENT_RAW" and x.resref==name then n=n+1 end
 end
 return n
end
local function validate(source,target,action,eeex,r37,raw,r3,v4,c)
 if source==nil or target==nil or action==nil then return nil,"SOURCE_TARGET_OR_ACTION_MISSING" end
 if type(c)~="table" or type(c.sessionId)~="string" or #c.sessionId<1 or #c.sessionId>128 or
  type(c.snapshotId)~="string" or #c.snapshotId<1 or #c.snapshotId>128 or
  not integer(c.sequence,1,1000000) or c.actor==nil or c.targetActor==nil or
  c.readOnlyProbeConsent~=true or c.sameExistingR27Callback~=true or
  c.manualEPSBoundaryProven~=false or c.switchAttempted~=false then
  return nil,"CONTEXT_OR_EXPLICIT_READONLY_CONSENT_INVALID"
 end
 if type(eeex)~="table" or type(rawget(eeex,"GetWeaponHitChance"))~="function" or
  type(rawget(eeex,"IsImmuneToWeapon"))~="function" then
  return nil,"EEEX_HIT_OR_IMMUNITY_API_UNAVAILABLE"
 end
 if type(r37)~="table" or r37.schema~="BGXAI_R27_SINGLE_CALLBACK_SELECTED_RO_V1" or
  r37.status~="CURRENT_SELECTED_SAME_CALLBACK_SOURCE_CANDIDATE" or
  r37.sameLuaListenerInvocation~=true or r37.queueSnapshotStable~=true or
  r37.actionContextSnapshotStable~=true or r37.rawInventoryDoubleReadConsistent~=true or
  r37.selectedDerivedStatsDoubleReadConsistent~=true or r37.dispatchAuthorized~=false or
  r37.ordersSent~=0 or r37.actionOriginVerified~=false or r37.manualEpsQueueVerified~=false or
  not integer(r37.actor,1,2147483647) or
  (r37.actionRaw~=105 and r37.actionRaw~=134) or
  not integer(r37.selectedWeaponRaw,11,38) or
  not (r37.selectedWeaponRaw>=11 and r37.selectedWeaponRaw<=14 or
       r37.selectedWeaponRaw>=35 and r37.selectedWeaponRaw<=38) or
  not integer(r37.selectedAbilityRaw,0,255) or r37.queuedActionsRaw~=0 then
  return nil,"R27_SAME_CALLBACK_OR_QUEUE_CONTRACT_INVALID"
 end
 if type(raw)~="table" or raw.status~="TOPLEVEL0_38_AND_R37_STABLE_ADVICE_ONLY" or
  raw.actorId~=r37.actor or raw.rawInventoryDoubleRead~=true or
  raw.r37QuickQuiverOffhandMatched~=true or
  raw.nativeAbility0Source~="EEEX117_ENGINE_CITEM_FIRST_ABILITY_RAW" or
  raw.nativeAbility0EEexVersionAssumed~="v1.1.7" or
  raw.engineFinalAlternateAPRVerified~=false or raw.nativeItemInstanceAuthenticated~=false or
  raw.dispatchAuthorized~=false or raw.inventoryMoveAuthorized~=false or
  type(raw.nativeAbility0)~="table" then
  return nil,"R37_NATIVE_ABILITY0_SNAPSHOT_INVALID"
 end
 local function isHash(x)
  return type(x)=="string" and #x==64 and not x:find("[^0-9a-f]")
 end
 if type(r3)~="table" or type(r3.items)~="table" then
  return nil,"R3_CATALOG_MISSING" end
 if type(v4)~="table" or v4.schema~="BGXAI_BACKPACK16_PRIORITY_ADVISORY_V4" or
  type(v4.validateNativeAbility0AgainstR3)~="function" then
  return nil,"EXISTING_V4_NATIVE_ABILITY_VALIDATOR_MISSING" end
 local actor=field(source,"m_id")
 local targetId=field(target,"m_id")
 local actionId=field(action,"m_actionID")
 local actee=field(action,"m_acteeID")
 local actionTarget=field(actee,"m_Instance")
 if actor~=r37.actor or actor~=c.actor or targetId~=c.targetActor or
  actor==targetId or actionId~=r37.actionRaw or actionTarget~=targetId then
  return nil,"ACTOR_TARGET_ACTION_IDENTITY_MISMATCH" end
 if field(source,"m_bAllowEffectListCall")~=1 then return nil,"SOURCE_DERIVED_STATS_NOT_STABLE" end
 if field(field(source,"m_curAction"),"m_actionID")~=actionId or
  field(field(source,"m_queuedActions"),"m_nCount")~=0 then
  return nil,"CURRENT_ACTION_OR_QUEUE_NOT_STABLE" end
 local eq=field(source,"m_equipment")
 local items=field(eq,"m_items")
 if items==nil or type(field(items,"get"))~="function" then
  return nil,"NATIVE_INVENTORY_ACCESS_UNAVAILABLE" end
 local selected=field(eq,"m_selectedWeapon")
 local ability=field(eq,"m_selectedWeaponAbility")
 if selected~=r37.selectedWeaponRaw or ability~=r37.selectedAbilityRaw then
  return nil,"SELECTED_WEAPON_DOES_NOT_MATCH_R27" end
 local selectedRaw=rawSlot(raw,selected)
 if type(selectedRaw)~="table" or selectedRaw.status~="PRESENT_RAW" then
  return nil,"SELECTED_WEAPON_RAW_ITEM_MISSING" end
 local validationR3,r3Origin=nil,nil
 local resourceStatus=r3.sourceResourceStatusByResref
 local gamSha,chitinSha=nil,nil
 if r3.inventoryLinkSchema=="BGXAI_R3_R37_TOPLEVEL_ITM_JOIN_SOURCE_ONLY_V1" then
  if r3.sourceKind~="CURRENT_GAME" or r3.status~="ITM_NATIVE_ALL_ITEMS_RAW_READ" or
   r3.nativeRuntimeInventorySnapshotAuthenticated~=false or
   r3.nativeCurrentAlternativeAPRVerified~=false or r3.dispatchAuthorized~=false or
   r3.inventoryTransferAuthorized~=false or type(r3.inventoryRawMap)~="table" then
   return nil,"R3_CURRENT_GAME_CATALOG_CONTRACT_INVALID" end
  validationR3=r3
  r3Origin="CURRENT_GAME_R3_R37_JOIN"
 elseif r3.schema=="BGXAI_R3_GAM_SAVED_PARTY_STATIC_LUA_V1" then
  if r3.status~="SAVED_PARTY_CATALOG_NON_EXECUTABLE" or
   r3.sourceKind~="SAVED_GAM_WITH_CURRENT_GAME_RESOURCE_BYTES" or
   r3.nativeResourceCoverageComplete~=true or
   r3.allPresentInventoryItemsHaveNativeITM~=true or
   r3.unresolvedItemsCannotBeRankedOrEquipped~=true or
   r3.liveInventorySnapshotAuthenticated~=false or
   r3.alternateSlotEffectiveAprVerified~=false or
   r3.alternateSlotEffectiveThac0Verified~=false or
   r3.targetImmunitiesAndProtectionsVerified~=false or
   r3.manualEpsRoundBoundaryVerified~=false or
   r3.dispatchAuthorized~=false or r3.inventoryMoveAuthorized~=false or
   r3.executable~=false or r3.gameModified~=false or r3.ordersSent~=0 or
   not isHash(r3.chitinSha256) or not isHash(r3.gamSha256) or
   c.currentChitinSha256~=r3.chitinSha256 or type(resourceStatus)~="table" then
   return nil,"MODULE180_SAVED_CATALOG_OR_CURRENT_CHITIN_HASH_INVALID" end
  local liveMap={}
  for s=0,38 do
   local x=rawSlot(raw,s)
   if type(x)~="table" or x.slot~=s or
    (x.status~="EMPTY" and x.status~="PRESENT_RAW") then
    return nil,"R37_LIVE_INVENTORY_MAP_UNAVAILABLE_"..s end
   liveMap[s]={slot=s,status=x.status,resref=x.resref}
  end
  validationR3={
   inventoryLinkSchema="BGXAI_R3_R37_TOPLEVEL_ITM_JOIN_SOURCE_ONLY_V1",
   sourceKind="CURRENT_GAME",status="ITM_NATIVE_ALL_ITEMS_RAW_READ",
   nativeRuntimeInventorySnapshotAuthenticated=false,
   nativeCurrentAlternativeAPRVerified=false,dispatchAuthorized=false,
   inventoryTransferAuthorized=false,inventoryRawMap=liveMap,items=r3.items
  }
  r3Origin="MODULE180_SAVED_GAM_STATIC_CURRENT_GAME_RESOURCES_PLUS_R37_LIVE_MAP"
  gamSha=r3.gamSha256;chitinSha=r3.chitinSha256
 else
  return nil,"R3_CATALOG_SCHEMA_UNSUPPORTED"
 end
 for slot=0,38 do
  local observed=rawSlot(raw,slot)
  local archived=validationR3.inventoryRawMap[slot] or validationR3.inventoryRawMap[tostring(slot)]
  if type(observed)~="table" or type(archived)~="table" or
   observed.slot~=slot or archived.slot~=slot or observed.status~=archived.status or
   observed.resref~=archived.resref then
   return nil,"R3_R37_TOPLEVEL_SLOT_MAP_MISMATCH_"..slot end
 end
 local excluded,why=v4.validateNativeAbility0AgainstR3(raw,validationR3)
 if excluded==nil then return nil,why or "V4_NATIVE_ABILITY_VALIDATION_FAILED" end
 return {actor=actor,target=targetId,action=actionId,eq=eq,items=items,
  selected=selected,selectedAbility=ability,selectedRaw=selectedRaw,
  excluded=excluded,hit=rawget(eeex,"GetWeaponHitChance"),
  immune=rawget(eeex,"IsImmuneToWeapon"),catalogItems=r3.items,
  resourceStatus=resourceStatus,r3Origin=r3Origin,
  catalogGAMSha256=gamSha,catalogChitinSha256=chitinSha}
end
local function stable(source,target,action,state,candidateSlot,candidateRaw)
 if field(source,"m_id")~=state.actor or field(target,"m_id")~=state.target or
  field(action,"m_actionID")~=state.action then return false end
 local actee=field(action,"m_acteeID")
 if field(actee,"m_Instance")~=state.target or field(source,"m_bAllowEffectListCall")~=1 or
  field(field(source,"m_curAction"),"m_actionID")~=state.action or
  field(field(source,"m_queuedActions"),"m_nCount")~=0 or
  field(state.eq,"m_selectedWeapon")~=state.selected or
  field(state.eq,"m_selectedWeaponAbility")~=state.selectedAbility then return false end
 local selectedNow=liveItem(state.items,state.selected)
 if not selectedNow or not sameItem(selectedNow,state.selectedRaw) then return false end
 if candidateSlot~=nil then
  local candidateNow=liveItem(state.items,candidateSlot)
  if not candidateNow or not sameItem(candidateNow,candidateRaw) then return false end
 end
 return true
end
local function hitCall(state,source,target,item,ability)
 local ok,chance,reasoning=pcall(state.hit,source,target,item,ability,false)
 if not ok then return nil,"GETWEAPONHITCHANCE_CALL_FAILED" end
 if not integer(chance,0,100) then return nil,"GETWEAPONHITCHANCE_RETURN_UNRECOGNIZED" end
 local rt=type(reasoning)
 return {chance=chance,reasonType=rt,reasonText=rt=="string" and reasoning:sub(1,256) or nil}
end
local function immuneCall(state,source,target,slot,item,ability)
 local ok,value=pcall(state.immune,source,target,slot,item,ability)
 if not ok then return nil,"ISIMMUNETOWEAPON_CALL_FAILED" end
 if type(value)~="boolean" then return nil,"ISIMMUNETOWEAPON_RETURN_UNRECOGNIZED" end
 return value
end
function M.inspect(source,target,action,eeex,r37,raw,r3,v4,context)
 local state,err=validate(source,target,action,eeex,r37,raw,r3,v4,context)
 if not state then return out("HOLD",err) end
 local selectedNow,selectedErr=liveItem(state.items,state.selected)
 if not selectedNow or selectedNow.empty or not sameItem(selectedNow,state.selectedRaw) then
  return out("HOLD",selectedErr or "SELECTED_CITEM_IDENTITY_MISMATCH") end
 local baseHit,baseHitErr=hitCall(state,source,target,selectedNow.handle,state.selectedAbility)
 local baseImmune,baseImmErr=immuneCall(state,source,target,state.selected,
  selectedNow.handle,state.selectedAbility)
 if not stable(source,target,action,state) then
  return out("HOLD","ACTOR_TARGET_ACTION_OR_SELECTION_DRIFT_AFTER_BASELINE") end
 local destination=nil
 for s=35,38 do
  local x=rawSlot(raw,s)
  if type(x)=="table" and x.status=="EMPTY" then destination=s;break end
 end
 local rows,skipped={},{}
 local count,hits,immunities=0,0,0
 for s=18,33 do
  local observed=rawSlot(raw,s)
  if type(observed)~="table" then return out("HOLD","BACKPACK_SLOT_SNAPSHOT_MISSING_"..s) end
  if observed.status=="PRESENT_RAW" then
   local native=raw.nativeAbility0[s]
   local reason=nil
   if type(native)~="table" or native.status~="SINGLE_PHYSICAL_ATTACK_ABILITY_RAW" or
    native.abilityCountRaw~=1 or
    (native.firstAbilityAttackTypeRaw~=1 and native.firstAbilityAttackTypeRaw~=2) then
    reason="NATIVE_SINGLE_PHYSICAL_ABILITY_NOT_PROVEN"
   elseif state.excluded[s]==true then reason="EXCLUDED_BY_EXISTING_V4_VALIDATOR"
   elseif observed.flagsRaw~=0 and observed.flagsRaw~=1 then reason="NONSTANDARD_ITEM_FLAGS"
   elseif observed.useCount1Raw~=0 or observed.useCount2Raw~=0 or observed.useCount3Raw~=0 then
    reason="CHARGED_OR_STACKED_ITEM_SKIPPED"
   elseif countResref(raw,observed.resref)~=1 then reason="RESREF_NOT_UNIQUE_IN_TOPLEVEL_INVENTORY"
   end
   local status=type(state.resourceStatus)=="table" and state.resourceStatus[observed.resref] or nil
   if reason==nil and status~=nil and status~="ITM_RAW_PARSED_LINKED_RESOURCES_PRESENT" then
    reason="R3_RESOURCE_OR_LINKED_SPELL_NOT_FULLY_PARSED"
   end
   local entry=state.catalogItems[observed.resref]
   local itm=type(entry)=="table" and entry.item or nil
   if reason==nil and (type(itm)~="table" or itm.schema~="BGXAI_ITM_RAW_V1" or
    itm.rawOnly~=true or type(itm.abilities)~="table" or #itm.abilities~=1 or
    itm.proficiencyIdRaw~=native.proficiencyIdRaw or
    itm.abilities[1].attackTypeRaw~=native.firstAbilityAttackTypeRaw) then
    reason="R3_ITEM_ABILITY_OR_PROFICIENCY_MISMATCH"
   end
   if reason~=nil then
    skipped[#skipped+1]={slot=s,resref=observed.resref,reason=reason}
   else
    local live,liveErr=liveItem(state.items,s)
    if not live or live.empty or not sameItem(live,observed) then
     return out("HOLD","CANDIDATE_CITEM_IDENTITY_MISMATCH_"..s) end
    local hit,hitErr=hitCall(state,source,target,live.handle,0)
    if not stable(source,target,action,state,s,observed) then
     return out("HOLD","ACTOR_TARGET_ACTION_OR_CANDIDATE_DRIFT_"..s) end
    local immune,immuneErr=nil,nil
    if destination~=nil then
     immune,immuneErr=immuneCall(state,source,target,destination,live.handle,0)
     if not stable(source,target,action,state,s,observed) then
      return out("HOLD","ACTOR_TARGET_ACTION_OR_IMMUNITY_DRIFT_"..s) end
    else immuneErr="NO_EMPTY_QUICKSLOT_FOR_MAINHAND_IMMUNITY_ARGUMENT" end
    local row={slot=s,resref=observed.resref,abilityIndex=0,
     attackTypeRaw=native.firstAbilityAttackTypeRaw,
     proficiencyIdRaw=native.proficiencyIdRaw,
     candidateSlotHitChanceStatus=hit and "RAW_API_CALL_RETURNED" or hitErr,
     candidateImmunityStatus=immune~=nil and
      "RAW_API_CALL_RETURNED_SLOT_SEMANTICS_UNVERIFIED" or immuneErr,
     rawIsImmuneToWeapon=immune,immunitySlotArgument=destination,
     immunitySlotArgumentSemanticsVerified=false,
     candidateHitChanceVerified=false,candidateImmunityVerified=false,
     alternateAPRVerified=false,alternateTHAC0Verified=false,
     nativeCandidateItemIdentityAuthenticated=false}
    if hit then
     row.rawHitChancePercent=hit.chance
     row.rawReasoningType=hit.reasonType
     row.rawReasoningText=hit.reasonText
     row.deltaVsSelectedHitChance=baseHit and hit.chance-baseHit.chance or nil
     hits=hits+1
    end
    if immune~=nil then immunities=immunities+1 end
    rows[#rows+1]=row;count=count+1
   end
  elseif observed.status~="EMPTY" then return out("HOLD","UNKNOWN_BACKPACK_SLOT_STATE_"..s) end
 end
 if not stable(source,target,action,state) then
  return out("HOLD","ACTOR_TARGET_ACTION_OR_SELECTION_DRIFT_AT_END") end
 if count==0 then
  return out("HOLD","NO_SINGLE_ABILITY_PHYSICAL_BACKPACK_CANDIDATES",{
   selectedBaselineHitChanceStatus=baseHit and "RAW_API_CALL_RETURNED" or baseHitErr,
   selectedBaselineImmunityStatus=baseImmune~=nil and "RAW_API_CALL_RETURNED" or baseImmErr,
   skippedCandidates=skipped})
 end
 return out(hits==count and "CANDIDATE_HIT_CHANCE_RAW_BATCH_COMPLETE" or
  "CANDIDATE_HIT_CHANCE_RAW_BATCH_PARTIAL",
  "RAW_EEEX_CALLS_NOT_LIVE_AUTHENTICATED_OR_RANKING_AUTHORITY",{
   sessionId=context.sessionId,snapshotId=context.snapshotId,sequence=context.sequence,
   r3CatalogOrigin=state.r3Origin,catalogGAMSha256=state.catalogGAMSha256,
   catalogChitinSha256=state.catalogChitinSha256,
   liveInventoryMapOrigin="R37_CURRENT_CALLBACK",savedGamInventoryMapUsed=false,
   actor=state.actor,targetActor=state.target,actionRaw=state.action,
   selectedSlot=state.selected,selectedAbility=state.selectedAbility,
   selectedBaselineHitChanceStatus=baseHit and "RAW_API_CALL_RETURNED" or baseHitErr,
   selectedBaselineHitChancePercent=baseHit and baseHit.chance or nil,
   selectedBaselineReasoningType=baseHit and baseHit.reasonType or nil,
   selectedBaselineReasoningText=baseHit and baseHit.reasonText or nil,
   selectedBaselineImmunityStatus=baseImmune~=nil and "RAW_API_CALL_RETURNED" or baseImmErr,
   selectedBaselineIsImmuneToWeapon=baseImmune,
   candidateDestinationQuickslot=destination,candidatesEnumerated=16,
   candidateCount=count,candidateHitChanceReturnedCount=hits,
   candidateImmunityReturnedCount=immunities,candidateRows=rows,
   skippedCandidates=skipped,sourceUsesExistingR27CallbackDeclaration=true,
   sameCallbackOriginAuthenticated=false,installedEEexVersionAuthenticated=false,
   candidateItemsWereNeverEquipped=true,candidateItemsWereNeverSelected=true,
   engineActionsSent=0})
end
return M
