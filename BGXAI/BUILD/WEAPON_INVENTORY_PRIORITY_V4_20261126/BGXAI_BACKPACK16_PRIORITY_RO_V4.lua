-- BGXAI WEAPON INVENTORY PRIORITY V4: corrected 16-slot dry-run planner.
-- Reuses V1 score/advisory contract, consumes V3 backpack snapshot.
-- No EEex hooks, no engine actions, no actual item movement.
local M={schema="BGXAI_BACKPACK16_PRIORITY_ADVISORY_V4",installed=false}
local function integer(x,lo,hi)
 return type(x)=="number" and x==x and x%1==0 and x>=lo and x<=hi
end
local function finite(x)
 return type(x)=="number" and x==x and x~=math.huge and x~=-math.huge
end
local function ref(x)
 return type(x)=="string" and #x>0 and #x<=8 and not x:find("[^%w_#%-]")
end
local function result(status,detail)
 local x={schema=M.schema,status=status,readOnly=true,sourceOnly=true,
  executable=false,dispatchAuthorized=false,weaponSwitchAuthorized=false,
  inventoryMoveAuthorized=false,ordersSent=0,localsWritten=0,
  actionQueueCleared=false,currentActionPreserved=true,
  itemTransferSemanticsVerified=false,engineFinalAlternativeStatsVerified=false,
  manualEpsOriginVerified=false,safeActionBoundaryVerified=false,
  fullItemInstanceIdentityVerified=false,gameModified=false}
 if type(detail)=="table" then for k,v in pairs(detail) do x[k]=v end end
 return x
end
-- Reuse V3's *verified current-unusable* fallback. Normal hysteresis must not
-- preserve a confirmed immune / empty / unreachable weapon against a positive
-- alternative. Source-only advice does NOT authenticate runtime evidence.
local V3_CURRENT_UNUSABLE={
  VERIFIED_TARGET_WEAPON_IMMUNITY=true,
  VERIFIED_NO_EFFECTIVE_DAMAGE_OR_EFFECT=true,
  VERIFIED_EMPTY_AMMUNITION=true,
  VERIFIED_RANGED_OUT_OF_RANGE=true,
  VERIFIED_UNSAFE_TO_TANK=true,
  VERIFIED_NO_SAFE_MELEE_PATH=true
}
local function slotValid(x,s)
 if type(x)~="table" or x.slot~=s then return false end
 if x.status=="EMPTY" then return true end
 if x.status~="PRESENT_RAW" and x.status~="OCCUPIED" then return false end
 return ref(x.resref)
end
local function otherSlot(s)
 return (s>=0 and s<=17) or s==34
end
local function mapValid(backpack,quick,other)
 for s=18,33 do
  local i=backpack.slots[s]
  if not slotValid(i,s) or
   (i.status~="PRESENT_RAW" and i.status~="EMPTY") then
   return false,"HOLD_BACKPACK16_INCOMPLETE" end
 end
 for s=35,38 do
  if not slotValid(quick[s],s) then
   return false,"HOLD_QUICKSLOT_SNAPSHOT_INCOMPLETE" end
 end
 for s=0,17 do
  if not slotValid(other[s],s) then
   return false,"HOLD_REMAINING_EQUIPMENT_INCOMPLETE" end
 end
 if not slotValid(other[34],34) then
  return false,"HOLD_REMAINING_EQUIPMENT_INCOMPLETE" end
 for k in pairs(backpack.slots) do
  if not integer(k,18,33) then return false,"HOLD_BACKPACK16_EXTRA_SLOT" end
 end
 for k in pairs(quick) do
  if not integer(k,35,38) then return false,"HOLD_QUICKSLOT_EXTRA_SLOT" end
 end
 for k in pairs(other) do
  if not integer(k,0,34) or not otherSlot(k) then
   return false,"HOLD_OTHER_EQUIPMENT_EXTRA_SLOT" end
 end
 return true
end
local function countRef(backpack,quick,other,name)
 local n=0
 for s=18,33 do
  if backpack.slots[s].status=="PRESENT_RAW" and
     backpack.slots[s].resref:upper()==name then n=n+1 end
 end
 for s=35,38 do
  if quick[s].status~="EMPTY" and
     quick[s].resref:upper()==name then n=n+1 end
 end
 for s=0,17 do
  if other[s].status~="EMPTY" and other[s].resref:upper()==name then n=n+1 end
 end
 if other[34].status~="EMPTY" and other[34].resref:upper()==name then n=n+1 end
 return n
end
-- "other" must contain every non-backpack and non-quickweapon slot 0..17,34.
-- These are TOP-LEVEL slots only. Bag-of-holding contents are not inspected.
function M.plan(backpack,quick,other,scene,candidates)
 if type(backpack)~="table" or
   backpack.status~="BACKPACK16_RAW_NOT_INSTANCE_PROOF" or
   type(backpack.slots)~="table" or
   type(quick)~="table" or type(other)~="table" or
   type(scene)~="table" or type(candidates)~="table" then
  return result("HOLD_INPUT_SNAPSHOT_INCOMPLETE") end
 if not integer(scene.actorId,1,2147483647) or
   scene.actorId~=backpack.actorId or
   not integer(scene.tick,0,1e12) or
   not ref(scene.targetResref) or
   scene.targetHostilityVerified~=true or scene.targetIdentityStable~=true or
   scene.sameAreaVerified~=true or
   type(scene.snapshotId)~="string" or #scene.snapshotId<1 or
   #scene.snapshotId>128 or
   scene.itemModelProvenance~="V3_V4_V5" or
   scene.protectionEvidenceVerified~=true or
   scene.currentWeaponScoreVerified~=true or
   not finite(scene.currentWeaponScore) or
   not integer(scene.weaponSlotCapacity,2,4) then
  return result("HOLD_SCENE_OR_MODEL_NOT_PROVEN") end
 if scene.selectedWeaponStillSame~=true or
    scene.currentEquipmentFingerprintStable~=true or
    scene.r37ActionContextStable~=true then
  return result("HOLD_EQUIPMENT_OR_ACTION_CONTEXT_DRIFT") end
 -- A plain flag or an unexplained nonpositive score is not proof of immunity.
 -- These reason names must come from the already existing V3 model, and this
 -- dry-run output remains non-executable even if the caller forges the inputs.
 local currentUnusable=false
 if scene.currentWeaponUnusableReason~=nil or
    scene.currentWeaponUnusableVerified~=nil then
  if scene.currentWeaponUnusableVerified~=true or
     V3_CURRENT_UNUSABLE[scene.currentWeaponUnusableReason]~=true then
   return result("HOLD_CURRENT_WEAPON_UNUSABLE_EVIDENCE_INCOMPLETE") end
  if scene.currentWeaponScore>0 then
   return result("HOLD_CURRENT_WEAPON_STATUS_INCONSISTENT") end
  currentUnusable=true
 end
 local ok,reason=mapValid(backpack,quick,other)
 if not ok then return result(reason) end
 local candidateCount,seenSlots,best=0,{},nil
 for k,c in pairs(candidates) do
  candidateCount=candidateCount+1
  if candidateCount>16 or not integer(k,1,16) or
      type(c)~="table" or not integer(c.sourceSlot,18,33) or
      seenSlots[c.sourceSlot] then
    return result("HOLD_CANDIDATE_LIST_AMBIGUOUS") end
  seenSlots[c.sourceSlot]=true
  local item=backpack.slots[c.sourceSlot]
  if item.status~="PRESENT_RAW" or
     not ref(c.resref) or c.resref:upper()~=item.resref or
     c.snapshotId~=scene.snapshotId or
     c.modelProvenance~="V3_V4_V5" or
     not finite(c.predictedUtility) or
     c.usabilityVerified~=true or
     c.identifiedVerified~=true or
     c.notCursedVerified~=true or
     c.notQuestItemVerified~=true or
     c.offhandCompatibilityVerified~=true or
     c.ammoAndLauncherVerified~=true or
     c.protectionsAccountedVerified~=true then
    return result("HOLD_CANDIDATE_NOT_VERIFIED",{sourceSlot=c.sourceSlot}) end
  if best==nil or c.predictedUtility>best.predictedUtility then
   best=c
  end
 end
 if candidateCount==0 then return result("HOLD_NO_CANDIDATE") end
 for k=1,candidateCount do
  if candidates[k]==nil then return result("HOLD_CANDIDATE_LIST_AMBIGUOUS") end
 end
 local margin=currentUnusable and 0 or
              math.max(2,math.abs(scene.currentWeaponScore)*0.15)
 local gain=best.predictedUtility-scene.currentWeaponScore
 if currentUnusable and best.predictedUtility<=0 then
  return result("HOLD_NO_POSITIVE_BACKPACK_ALTERNATIVE",
   {candidateResref=best.resref,estimatedGain=gain}) end
 if gain<=margin then
  return result("KEEP_CURRENT_NO_MEANINGFUL_GAIN",
   {candidateResref=best.resref,estimatedGain=gain,margin=margin}) end
 local free=nil
 for s=35,34+scene.weaponSlotCapacity do
  if quick[s].status=="EMPTY" then free=s;break end
 end
 if free==nil then
  return result("HOLD_ALL_PERMITTED_QUICKSLOTS_OCCUPIED",
   {candidateResref=best.resref,sourceSlot=best.sourceSlot,estimatedGain=gain,
    occupiedSlotSwapAllowed=false}) end
 local matches=countRef(backpack,quick,other,best.resref)
 if matches~=1 then return result("HOLD_RESREF_DUPLICATED_IN_TOP_LEVEL_SLOTS",
  {candidateResref=best.resref,sourceSlot=best.sourceSlot,observedMatches=matches}) end
 return result("ADVISE_BACKPACK16_TO_EMPTY_QUICKSLOT_DRYRUN_ONLY",{
  sourceSlot=best.sourceSlot,targetSlot=free,candidateResref=best.resref,
  estimatedGain=gain,scoreMargin=margin,
  topLevelResrefOccurrences=1,topLevelItemMappingComplete=true,
  entireInventoryUniquenessVerified=false,
  targetSpecificEffectsLiveVerified=false,
  xEquipItemTransactionVerified=false,
  nextStep="REQUIRES_NATIVE_GAME_SAFE_BOUNDARY_AND_CONSERVATION_PROOF"})
end
-- SAME source-only V3 actor→target→backpack scoring, then the ORIGINAL
-- V4 uniqueness / free-slot / hysteresis planner. No predictedUtility supplied
-- by a caller is accepted here; it comes only from V3.scoreBackpackCandidate.
-- This NEVER authenticates live EEex counterfactual stats or authorizes equip.
function M.planWithV3(backpack,quick,other,scene,candidates,v3Scene,previous,v3)
 if type(v3)~='table' or type(v3.preview)~='function' or
    type(v3.scoreBackpackCandidate)~='function' or
    type(scene)~='table' or type(v3Scene)~='table' or
    type(v3Scene.frame)~='table' or type(v3Scene.actor)~='table' or
    type(v3Scene.weapons)~='table' or type(v3Scene.quickslotIds)~='table' or
    type(candidates)~='table' or type(backpack)~='table' or
    type(backpack.slots)~='table' or type(quick)~='table' or
    type(other)~='table' then
  return result('HOLD_V3_V4_BRIDGE_INPUT_INCOMPLETE') end
 local f=v3Scene.frame
 if not integer(scene.actorId,1,2147483647) or
    not integer(scene.targetActorId,1,2147483647) or
    scene.targetActorId==scene.actorId or
    f.actorId~=tostring(scene.actorId) or
    f.enemyId~=tostring(scene.targetActorId) or
    f.tick~=scene.tick or f.snapshotId~=scene.snapshotId or
    v3Scene.actor.currentTargetId~=f.enemyId or
    backpack.actorId~=scene.actorId then
  return result('HOLD_V3_V4_ACTOR_TARGET_FRAME_MISMATCH') end
 local validMap,why=mapValid(backpack,quick,other)
 if not validMap then return result(why) end
 -- Bind V3's IDs to the REAL quickslot resrefs supplied by the R37 raw map.
 for i=1,4 do
  local slot=quick[i+34]
  local id=v3Scene.quickslotIds[i]
  if slot.status=='EMPTY' then
   if id~=false then return result('HOLD_V3_V4_QUICKSLOT_IDENTITY_DRIFT') end
  else
   if type(id)~='string' then
    return result('HOLD_V3_V4_QUICKSLOT_IDENTITY_DRIFT') end
   local count=0
   for _,w in ipairs(v3Scene.weapons) do
    if w.id==id and w.slot=='QUICKSLOT' and
       w.quickslotIndex==i-1 and type(w.resRef)=='string' and
       w.resRef:upper()==slot.resref:upper() then count=count+1 end
   end
   if count~=1 then return result('HOLD_V3_V4_QUICKSLOT_IDENTITY_DRIFT') end
  end
 end
 local ok,preview=pcall(v3.preview,v3Scene,previous)
 if ok and type(preview)=='table' and
    preview.status=='HOLD_STABILIZE_TARGET_AND_EQUIPMENT' and
    preview.executable==false and preview.dispatchAuthorized==false and
    type(preview.next)=='table' then
  return result('HOLD_V3_V4_TARGET_RANKING_UNSTABLE',{v3Next=preview.next})
 end
 if not ok or type(preview)~='table' or preview.executable~=false or
    preview.dispatchAuthorized~=false or preview.passivePreview~=true or
    (preview.status~='KEEP_CURRENT' and
     preview.status~='PASSIVE_RANKING_SUGGESTS_SLOT' and
     preview.status~='HOLD_NO_EFFECTIVE_ATTACK') or
    type(preview.candidates)~='table' then
  return result('HOLD_V3_V4_TARGET_RANKING_UNSTABLE') end
 local current=nil
 for _,w in ipairs(preview.candidates) do
  if w.id==v3Scene.actor.selectedWeaponId then
   if current~=nil then return result('HOLD_V3_V4_SELECTED_AMBIGUOUS') end
   current=w
  end
 end
 if current==nil then return result('HOLD_V3_V4_SELECTED_AMBIGUOUS') end
 local currentScore,currentReason=nil,nil
 if current.available==false then
  currentScore=0
  currentReason=current.reason
 else
  currentScore=current.value
  currentReason=current.ineffectiveReason
 end
 if not finite(currentScore) then
  return result('HOLD_V3_V4_CURRENT_TARGET_SCORE_UNKNOWN') end
 -- V3 has ALREADY scored every occupied quickslot against this actor/target.
 -- Compare a backpack candidate to the BEST READY quickslot, not merely the
 -- selected weapon. Otherwise a weak backpack item can displace a stronger
 -- item that is already equipped and requires no inventory transaction.
 local readyBest=nil
 for _,ready in ipairs(preview.candidates) do
  if ready.available~=false then
   if not finite(ready.value) or type(ready.id)~='string' or
      not integer(ready.slotIndex,0,3) then
    return result('HOLD_V3_V4_READY_QUICKSLOT_SCORE_INVALID') end
   if readyBest==nil or ready.value>readyBest.value then
    readyBest=ready
   end
  end
 end
 local selectedScore=currentScore
 if readyBest~=nil and readyBest.value>currentScore then
  currentScore=readyBest.value
  currentReason=nil -- an already equipped option is better than selected
 end
 local count=0
 for k in pairs(candidates) do
  count=count+1
  if count>16 or not integer(k,1,16) then
   return result('HOLD_V3_V4_CANDIDATE_LIST_AMBIGUOUS') end
 end
 if count==0 then
  -- No backpack candidate need not block a superior READY quickslot.
  if readyBest and readyBest.id~=current.id and readyBest.value>selectedScore then
   return result('PREFER_ALREADY_EQUIPPED_QUICKSLOT_NO_INVENTORY_MOVE',{
    v3V4Link='SAME_ACTOR_TARGET_BACKPACK_MODEL_ONLY',
    v3Next=preview.next,selectedScoreModel=selectedScore,
    bestEquippedScoreModel=readyBest.value,
    bestEquippedWeaponId=readyBest.id,
    bestEquippedResref=quick[35+readyBest.slotIndex].resref,
    suggestedQuickslotIndex=readyBest.slotIndex,
    comparisonBasis='BEST_ALREADY_EQUIPPED_QUICKSLOT',
    backpackCandidateCount=0})
  end
  return result('KEEP_CURRENT_NO_BACKPACK_CANDIDATE',{
   v3Next=preview.next,selectedScoreModel=selectedScore,
   comparisonBasis='BEST_ALREADY_EQUIPPED_QUICKSLOT',
   backpackCandidateCount=0})
 end
 local computed={}
 for i=1,count do
  local c=candidates[i]
  if type(c)~='table' or c.predictedUtility~=nil or
     type(c.weaponModel)~='table' or
     c.weaponModel.sourceSlot~=c.sourceSlot or
     type(c.resref)~='string' or
     c.weaponModel.resRef~=c.resref:upper() then
   return result('HOLD_V3_V4_EXTERNAL_OR_MISMATCHED_SCORE') end
  local succeeded,rank=pcall(v3.scoreBackpackCandidate,v3Scene,c.weaponModel)
  if not succeeded or type(rank)~='table' or
     rank.status~='BACKPACK_TARGET_UTILITY_MODEL_ONLY' or
     rank.executable~=false or rank.dispatchAuthorized~=false or
     rank.engineFinalAlternativeStatsVerified~=false or
     rank.sourceSlot~=c.sourceSlot or
     rank.candidateResref~=c.resref:upper() or
     rank.snapshotId~=scene.snapshotId or
     rank.actorId~=f.actorId or rank.targetId~=f.enemyId or
     not finite(rank.estimatedUtility) then
   return result('HOLD_V3_V4_BACKPACK_TARGET_MODEL_UNVERIFIED',
    {sourceSlot=type(c.sourceSlot)=='number' and c.sourceSlot or nil}) end
  local cloned={}
  for k,v in pairs(c) do if k~='weaponModel' then cloned[k]=v end end
  cloned.predictedUtility=rank.estimatedUtility
  computed[i]=cloned
 end
 local linked={}
 for k,v in pairs(scene) do linked[k]=v end
 linked.currentWeaponScore=currentScore
 linked.currentWeaponScoreVerified=true
 linked.currentWeaponUnusableReason=currentReason
 linked.currentWeaponUnusableVerified=currentReason and true or nil
 local advice=M.plan(backpack,quick,other,linked,computed)
 -- This is a pure model composition; never set 'proven live' on any input.
 advice.v3V4Link='SAME_ACTOR_TARGET_BACKPACK_MODEL_ONLY'
 advice.v3Next=preview.next
 advice.selectedScoreModel=selectedScore
 advice.bestEquippedScoreModel=readyBest and readyBest.value or nil
 advice.bestEquippedWeaponId=readyBest and readyBest.id or nil
 advice.bestEquippedResref=readyBest and quick[35+readyBest.slotIndex].resref or nil
 advice.comparisonBasis='BEST_ALREADY_EQUIPPED_QUICKSLOT'
 if advice.status=='KEEP_CURRENT_NO_MEANINGFUL_GAIN' and
    readyBest~=nil and readyBest.id~=current.id then
  -- The selected weapon may be worse, but the next step is an ordinary
  -- quickslot choice, NOT an item move from the backpack.
  advice.status='PREFER_ALREADY_EQUIPPED_QUICKSLOT_NO_INVENTORY_MOVE'
  advice.suggestedQuickslotIndex=readyBest.slotIndex
 end
 advice.engineFinalAlternativeStatsVerified=false
 advice.inventoryMoveAuthorized=false
 advice.dispatchAuthorized=false
 advice.executable=false
 advice.ordersSent=0
 return advice
end
-- On-demand bridge from the EXISTING R37 action event to the existing V3
-- actor-target scorer and V4 inventory comparison. No callback registration.
-- A stable raw item map is NOT full item instance identity or final APR.
function M.planWithR37(sprite,r37,contextReader,reader,
                       scene,candidates,v3Scene,previous,v3)
 if type(reader)~='table' or type(reader.captureTopLevel)~='function' or
    type(r37)~='table' or type(contextReader)~='function' or
    type(scene)~='table' then
  return result('HOLD_R37_V4_ADAPTER_INPUT_INCOMPLETE') end
 local ok,raw=pcall(reader.captureTopLevel,sprite,r37,contextReader)
 if not ok or type(raw)~='table' or
    raw.status~='TOPLEVEL0_38_AND_R37_STABLE_ADVICE_ONLY' or
    raw.readOnly~=true or raw.sourceOnly~=true or
    raw.dispatchAuthorized~=false or
    raw.inventoryMoveAuthorized~=false or
    raw.fullEquipmentUniquenessVerified~=false or
    raw.engineItemInstanceVerified~=false or
    raw.r37QuickQuiverOffhandMatched~=true or
    raw.alternativeAPRVerified~=false or
    raw.actorId~=scene.actorId or
    type(raw.backpack)~='table' or
    type(raw.quick)~='table' or type(raw.other)~='table' then
  return result('HOLD_R37_TOPLEVEL_RAW_MAP_UNVERIFIED',
                {priorStatus=ok and type(raw)=='table' and raw.status or nil}) end
 local advice=M.planWithV3(raw.backpack,raw.quick,raw.other,
                           scene,candidates,v3Scene,previous,v3)
 -- Even if all simulated V3 inputs are forged, item read can NEVER arm an
 -- engine command or claim complete buffs / current alternate APR.
 advice.r37InventoryMap='ON_DEMAND_TOPLEVEL0_38_SOURCE_ONLY'
 advice.nativeInventoryInstanceAuthenticated=false
 advice.alternativeAPRVerified=false
 advice.safeActionBoundaryVerified=false
 advice.manualEpsOriginVerified=false
 advice.executable=false
 advice.dispatchAuthorized=false
 advice.inventoryMoveAuthorized=false
 advice.ordersSent=0
 return advice
end

-- Strictly match the actor's native EEex v1.1.7 first-ability view to
-- R3's ALREADY audited file bytes, without taking the native view as a
-- complete ITM/effects/APR parse. Multi-ability resources are excluded:
-- public EEex 1.1.7 getAbility(i>0) uses the wrong header stride.
function M.validateNativeAbility0AgainstR3(raw,r3)
 if type(raw)~='table' or
    raw.nativeAbility0Source~='EEEX117_ENGINE_CITEM_FIRST_ABILITY_RAW' or
    raw.nativeAbility0EEexVersionAssumed~='v1.1.7' or
    type(raw.nativeAbility0)~='table' or
    raw.engineFinalAlternateAPRVerified~=false or
    raw.nativeItemInstanceAuthenticated~=false or
    raw.nativeResourceShaVerified~=false or
    raw.dispatchAuthorized~=false or
    type(r3)~='table' or r3.sourceKind~='CURRENT_GAME' or
    r3.status~='ITM_NATIVE_ALL_ITEMS_RAW_READ' or
    type(r3.items)~='table' then
  return nil,'HOLD_NATIVE_ABILITY0_UNTRUSTED' end
 local total=0;local single=0;local multi=0;local excluded={}
 local checked={}
 for slot=18,38 do
  if slot~=34 then
   local rawSlot=slot<=33 and raw.backpack.slots[slot] or raw.quick[slot]
   local n=raw.nativeAbility0[slot]
   if type(rawSlot)~='table' then
    return nil,'HOLD_NATIVE_ABILITY0_SLOT_MAP_MISSING' end
   if rawSlot.status=='PRESENT_RAW' then
    total=total+1
    local e=r3.items[rawSlot.resref]
    local itm=type(e)=='table' and e.item or nil
    if type(n)~='table' or n.slot~=slot or
       n.resref~=rawSlot.resref or
       type(itm)~='table' or
       itm.schema~='BGXAI_ITM_RAW_V1' or itm.rawOnly~=true or
       type(itm.abilities)~='table' or
       not integer(n.abilityCountRaw,0,64) or
       n.abilityCountRaw~=#itm.abilities or
       n.engineFinalAlternateAPRVerified~=false then
     return nil,'HOLD_NATIVE_R3_ABILITY_COUNT_OR_IDENTITY_MISMATCH' end
    if n.abilityCountRaw==1 then
     single=single+1
     if n.status~='SINGLE_PHYSICAL_ATTACK_ABILITY_RAW' and
        n.status~='SKIP_NONPHYSICAL_ABILITY_RAW' then
      return nil,'HOLD_NATIVE_ABILITY0_STATUS_FOR_SINGLE' end
     if not integer(n.proficiencyIdRaw,0,255) or
        n.proficiencyIdRaw~=itm.proficiencyIdRaw or
        not integer(n.firstAbilityAttackTypeRaw,0,4) or
        n.firstAbilityAttackTypeRaw~=itm.abilities[1].attackTypeRaw then
      return nil,'HOLD_NATIVE_R3_PROFICIENCY_OR_ATTACK_TYPE_MISMATCH' end
     if n.status=='SINGLE_PHYSICAL_ATTACK_ABILITY_RAW' and
        n.firstAbilityAttackTypeRaw~=1 and
        n.firstAbilityAttackTypeRaw~=2 then
      return nil,'HOLD_NATIVE_ABILITY0_FALSE_WEAPON' end
     if n.status=='SKIP_NONPHYSICAL_ABILITY_RAW' and
        (n.firstAbilityAttackTypeRaw==1 or n.firstAbilityAttackTypeRaw==2) then
      return nil,'HOLD_NATIVE_ABILITY0_PHYSICAL_MARKED_NONPHYSICAL' end
     if n.status~='SINGLE_PHYSICAL_ATTACK_ABILITY_RAW' then
      excluded[slot]=true end
    elseif n.abilityCountRaw>1 then
     multi=multi+1
     if n.status~='SKIP_MULTIPLE_ABILITIES_UNSAFE_EEEX117_STRIDE' or
        n.firstAbilityAttackTypeRaw~=nil then
      return nil,'HOLD_NATIVE_MULTIPLE_ABILITY_NOT_SKIPPED' end
     excluded[slot]=true
    else
     if n.status~='SKIP_NO_WEAPON_ABILITY' or
        n.firstAbilityAttackTypeRaw~=nil then
      return nil,'HOLD_NATIVE_ZERO_ABILITY_INVALID' end
     excluded[slot]=true
    end
    checked[slot]=true
   elseif rawSlot.status=='EMPTY' then
    if n~=nil then return nil,'HOLD_NATIVE_EMPTY_SLOT_HAS_ITEM' end
   else
    return nil,'HOLD_NATIVE_R37_SLOT_BAD_STATUS' end
  end
 end
 local extras=0
 for slot in pairs(raw.nativeAbility0) do
  if not checked[slot] then
   return nil,'HOLD_NATIVE_EXTRA_OR_FORGED_SLOT' end
  extras=extras+1
 end
 if extras~=total or raw.nativeAbility0Count~=total or
    raw.nativeAbility0SingleCount~=single or
    raw.nativeAbility0MultiUnsafeCount~=multi then
  return nil,'HOLD_NATIVE_ABILITY0_COUNT_CHANGED' end
 return excluded,nil
end

-- ONE discovery pass through the EXISTING R37/R3 source route: read exactly
-- the correct sixteen backpack slots 18..33, rather than hand-entering each
-- weapon. The caller's actor-specific projection must be explicitly modeled.
-- ITM facts are real source bytes; hypothetical effective APR/THAC0 are NOT.
function M.prepare16FromR3(raw,r3,projection)
 if type(raw)~='table' or
    raw.status~='TOPLEVEL0_38_AND_R37_STABLE_ADVICE_ONLY' or
    raw.rawInventoryDoubleRead~=true or raw.r37QuickQuiverOffhandMatched~=true or
    type(raw.backpack)~='table' or type(raw.backpack.slots)~='table' or
    type(raw.quick)~='table' or type(raw.other)~='table' or
    type(r3)~='table' or
    r3.inventoryLinkSchema~='BGXAI_R3_R37_TOPLEVEL_ITM_JOIN_SOURCE_ONLY_V1' or
    r3.sourceKind~='CURRENT_GAME' or
    r3.status~='ITM_NATIVE_ALL_ITEMS_RAW_READ' or
    r3.nativeRuntimeInventorySnapshotAuthenticated~=false or
    r3.nativeCurrentAlternativeAPRVerified~=false or
    r3.dispatchAuthorized~=false or r3.inventoryTransferAuthorized~=false or
    type(r3.items)~='table' or type(r3.inventoryRawMap)~='table' or
    type(projection)~='function' then
  return nil,'HOLD_R3_16_SLOT_INPUT_OR_PROVENANCE_INCOMPLETE' end
 -- R3 is an older resource audit, not a same-tick native instance proof.
 -- Compare ALL top-level names, not just the intended source item.
 for slot=0,38 do
  local observed=slot>=18 and slot<=33 and raw.backpack.slots[slot] or
      slot>=35 and raw.quick[slot] or raw.other[slot]
  local archived=r3.inventoryRawMap[slot] or r3.inventoryRawMap[tostring(slot)]
  if type(observed)~='table' or type(archived)~='table' or
     observed.slot~=slot or archived.slot~=slot or
     observed.status~=archived.status or observed.resref~=archived.resref then
   return nil,'HOLD_R3_TOPLEVEL_ITEM_CHANGED_OR_UNMAPPED' end
 end
 local nativeExcluded=nil
 if raw.nativeAbility0~=nil then
  local reason
  nativeExcluded,reason=M.validateNativeAbility0AgainstR3(raw,r3)
  if nativeExcluded==nil then return nil,reason end
 end
 local candidates={}
 for slot=18,33 do
  local observed=raw.backpack.slots[slot]
  if observed.status=='PRESENT_RAW' then
   local entry=r3.items[observed.resref]
   if type(entry)~='table' or
      type(entry.item)~='table' or
      entry.item.schema~='BGXAI_ITM_RAW_V1' or
      type(entry.item.abilities)~='table' or
      type(entry.provenance)~='table' or
      (entry.provenance.origin~='CURRENT_GAME_BIFF' and
       entry.provenance.origin~='CURRENT_GAME_OVERRIDE') then
    return nil,'HOLD_R3_ITM_RESOURCE_MISSING' end
   local success,p
   if nativeExcluded and nativeExcluded[slot] then
    success=true;p={status='CANNOT_USE_OR_NOT_WEAPON'}
   else
    success,p=pcall(projection,slot,observed,entry.item)
   end
   if not success or type(p)~='table' then
    return nil,'HOLD_R3_PROJECTOR_UNAVAILABLE' end
   if p.status=='CANNOT_USE_OR_NOT_WEAPON' then
    if p.weaponModel~=nil then
     return nil,'HOLD_R3_SKIPPED_ITEM_MODEL_FORGED' end
   elseif p.status=='MODELED_WEAPON_CANDIDATE' then
    local w=p.weaponModel
    local abilityIndex=p.abilityIndex
    if type(w)~='table' or
       not integer(abilityIndex,0,63) or
       type(entry.item.abilities[abilityIndex+1])~='table' or
       w.sourceSlot~=slot or w.slot~='BACKPACK' or
       w.resRef~=observed.resref or
       w.counterfactualBasis~='MODEL_ONLY_NOT_NATIVE_EFFECTIVE' or
       w.alternativeEffectiveStatsLiveVerified~=false or
       p.predictedUtility~=nil then
      return nil,'HOLD_R3_PROJECTED_WEAPON_NOT_SOURCE_BOUND' end
    -- The attack type is read from the actual ITM ability, not guessed from
    -- resref, skill, selected weapon or character's currently shown APR.
    local attack=entry.item.abilities[abilityIndex+1].attackTypeRaw
    if (attack==1 and w.mode~='MELEE') or
       (attack==2 and w.mode~='RANGED') or
       (attack~=1 and attack~=2) then
      return nil,'HOLD_R3_ITEM_ABILITY_MODE_MISMATCH' end
    candidates[#candidates+1]={
     sourceSlot=slot,resref=observed.resref,snapshotId=w.snapshotId,
     modelProvenance='V3_V4_V5',
     usabilityVerified=p.usabilityVerified,
     identifiedVerified=p.identifiedVerified,
     notCursedVerified=p.notCursedVerified,
     notQuestItemVerified=p.notQuestItemVerified,
     offhandCompatibilityVerified=p.offhandCompatibilityVerified,
     ammoAndLauncherVerified=p.ammoAndLauncherVerified,
     protectionsAccountedVerified=p.protectionsAccountedVerified,
     weaponModel=w}
   else
    return nil,'HOLD_R3_PROJECTOR_UNKNOWN_STATUS' end
  elseif observed.status~='EMPTY' then
   return nil,'HOLD_R3_UNSUPPORTED_BACKPACK_SLOT' end
 end
 return candidates,nil
end

-- Single target-bound decision output for both already-equipped and backpack
-- weapons. The engine dispatcher remains the EXISTING R39/actor-local BAF,
-- which is NOT connected here until manual/EPS/round safety is proven live.
function M.planBattleDecision(advice,r37,scene)
 if type(advice)~='table' or advice.readOnly~=true or
    advice.sourceOnly~=true or advice.executable~=false or
    advice.dispatchAuthorized~=false or advice.inventoryMoveAuthorized~=false or
    type(r37)~='table' or
    r37.schema~='BGXAI_R27_SINGLE_CALLBACK_SELECTED_RO_V1' or
    r37.status~='CURRENT_SELECTED_SAME_CALLBACK_SOURCE_CANDIDATE' or
    r37.sameLuaListenerInvocation~=true or r37.queueSnapshotStable~=true or
    r37.dispatchAuthorized~=false or r37.ordersSent~=0 or
    r37.manualEpsQueueVerified~=false or r37.actionOriginVerified~=false or
    type(scene)~='table' or scene.actorId~=r37.actor or
    not integer(scene.targetActorId,1,2147483647) or
    scene.targetActorId==scene.actorId or
    type(scene.snapshotId)~='string' or
    not integer(scene.tick,0,1e12) or
    not integer(r37.queuedActionsRaw,0,512) then
  return result('HOLD_BATTLE_EVIDENCE_OR_ACTION_CONTEXT_INCOMPLETE') end
 local kind,target,source,name
 if advice.status=='PREFER_ALREADY_EQUIPPED_QUICKSLOT_NO_INVENTORY_MOVE' then
  kind='SELECT_ALREADY_EQUIPPED_QUICKSLOT'
  target=advice.suggestedQuickslotIndex
  name=advice.bestEquippedResref
  if not integer(target,0,3) or not ref(name) or
     type(advice.bestEquippedWeaponId)~='string' or
     #advice.bestEquippedWeaponId==0 then
   return result('HOLD_READY_WEAPON_INTENT_INVALID') end
 elseif advice.status=='ADVISE_BACKPACK16_TO_EMPTY_QUICKSLOT_DRYRUN_ONLY' then
  kind='EQUIP_BACKPACK_TO_EMPTY_QUICKSLOT'
  target=advice.targetSlot
  source=advice.sourceSlot
  name=advice.candidateResref
  if not integer(target,35,38) or not integer(source,18,33) or
     not ref(name) or advice.topLevelResrefOccurrences~=1 or
     advice.topLevelItemMappingComplete~=true then
   return result('HOLD_BACKPACK_ITEM_INTENT_INVALID') end
 else
  return result('KEEP_CURRENT_ACTION_OR_UNPROVEN_GAIN',{
   modelAdviceStatus=advice.status}) end
 local pending={kind=kind,actorId=scene.actorId,
  targetActorId=scene.targetActorId,snapshotId=scene.snapshotId,
  tick=scene.tick,sourceSlot=source,targetSlot=target,
  weaponIdOrResref=name,
  modelWeaponId=kind=='SELECT_ALREADY_EQUIPPED_QUICKSLOT' and
    advice.bestEquippedWeaponId or nil,
  selectedWeaponAtDecisionRaw=r37.selectedWeaponRaw,
  selectedAbilityAtDecisionRaw=r37.selectedAbilityRaw,
  modelOnly=true,manualEpsOriginVerified=false,
  safeRoundBoundaryVerified=false,requireTypedNativeInstall=true}
 local state=r37.queuedActionsRaw>0 and
   'DEFER_KNOWN_NONEMPTY_ACTION_QUEUE' or
   'STAGE_DECISION_AWAIT_INDEPENDENT_MANUAL_EPS_ROUND_PROOF'
 return result(state,{
  pendingWeaponChange=pending,modelAdviceStatus=advice.status,
  queuedActionsRaw=r37.queuedActionsRaw,
  currentlyExecutingActionRaw=r37.actionRaw,
  engineActionCalls=0,
  actionQueueNotCleared=true,
  nativeEmptyQueueNotTreatedAsSafeBoundary=true})
end



-- One batch entry point. Reuses R37, R3 and V3/V4 directly, not a second
-- observer, scorer, item parser, executor or updater. The game's AI action
-- queue is never touched. If known busy, avoid even the 39-slot heavy read.
function M.planAutoBatch(sprite,r37,contextReader,reader,r3,projection,
                         scene,v3Scene,previousV3,v3)
 if type(r37)~='table' or
    r37.schema~='BGXAI_R27_SINGLE_CALLBACK_SELECTED_RO_V1' or
    r37.status~='CURRENT_SELECTED_SAME_CALLBACK_SOURCE_CANDIDATE' or
    r37.queueSnapshotStable~=true or
    r37.sameLuaListenerInvocation~=true or
    r37.dispatchAuthorized~=false or
    r37.ordersSent~=0 or
    r37.actionOriginVerified~=false or
    r37.manualEpsQueueVerified~=false or
    type(scene)~='table' or
    scene.actorId~=r37.actor or
    type(reader)~='table' or
    type(reader.captureTopLevel)~='function' or
    type(contextReader)~='function' or
    type(v3)~='table' or type(v3.preview)~='function' or
    not integer(r37.queuedActionsRaw,0,512) then
  return result('HOLD_AUTOBATCH_EVENT_CONTRACT_INCOMPLETE') end
 if r37.queuedActionsRaw>0 then
  -- A queue can contain an uninterrupted attack or an EPS/manual order.
  -- Skip both R37 inventory scanning and ranking when known busy.
  return result('PRESERVE_KNOWN_ACTION_QUEUE_NO_SCAN',{
   knownQueuedActions=r37.queuedActionsRaw,
   inventoryCaptureCalls=0,scorerCalls=0})
 end
 local ok,raw=pcall(reader.captureTopLevel,sprite,r37,contextReader)
 if not ok or type(raw)~='table' or
    raw.status~='TOPLEVEL0_38_AND_R37_STABLE_ADVICE_ONLY' or
    raw.readOnly~=true or raw.sourceOnly~=true or
    raw.dispatchAuthorized~=false or
    raw.inventoryMoveAuthorized~=false or
    raw.actorId~=scene.actorId then
  return result('HOLD_AUTOBATCH_R37_RAW_SNAPSHOT',{
   r37CaptureStatus=ok and type(raw)=='table' and raw.status or nil}) end
 local candidates,err=M.prepare16FromR3(raw,r3,projection)
 if not candidates then
  return result('HOLD_AUTOBATCH_R3_ITEM_JOIN',{reason=err}) end
 local advice=M.planWithV3(raw.backpack,raw.quick,raw.other,
                           scene,candidates,v3Scene,previousV3,v3)
 if advice.status=='HOLD_V3_V4_TARGET_RANKING_UNSTABLE' then
  return result('HOLD_AUTOBATCH_TARGET_RANKING_UNSTABLE',{
   v3Next=advice.v3Next,candidateCount=#candidates,
   inventoryCaptureCalls=1}) end
 local action=M.planBattleDecision(advice,r37,scene)
 action.v3Next=advice.v3Next
 action.candidateCount=#candidates
 action.inventoryCaptureCalls=1
 action.r3ItemSourcesCrosschecked=true
 action.nativeEffectiveAlternateAprVerified=false
 action.manualEpsOriginVerified=false
 action.safeActionBoundaryVerified=false
 action.executable=false
 action.dispatchAuthorized=false
 action.inventoryMoveAuthorized=false
 action.ordersSent=0
 return action
end



-- Use the EXISTING R13 target defense reader in the SAME decision pass.
-- EEex v1.1.7 has GetActiveStats and GameObject_Get, unlike the unsupported
-- newer attack-info API. R13 is raw defense evidence, not immunity / hostility
-- or native counterfactual APR proof. A 105/134 action remains in progress.
-- This wrapper does not register an action listener or execute any action.
function M.planAutoBatchWithR13(p)
 if type(p)~='table' or type(p.r37)~='table' or
    type(p.scene)~='table' or type(p.v3Scene)~='table' or
    type(p.v3Scene.frame)~='table' or
    type(p.v3Scene.enemy)~='table' or
    type(p.v3Scene.enemy.protections)~='table' or
    type(p.r13)~='table' or type(p.r13.inspect)~='function' or
    type(p.context)~='table' or
    type(p.api)~='table' then
  return result('HOLD_AUTOBATCH_R13_INPUT_INCOMPLETE') end
 -- Don't read the target or backpack while an attack / EPS order is queued.
 -- planAutoBatch already verifies the original R27 action/queue contract.
 if integer(p.r37.queuedActionsRaw,1,512) then
  local skip=M.planAutoBatch(p.sprite,p.r37,p.contextReader,p.reader,
     p.r3,p.projection,p.scene,p.v3Scene,p.previousV3,p.v3)
  if skip.status=='PRESERVE_KNOWN_ACTION_QUEUE_NO_SCAN' then
   skip.r13ObserveCalls=0
  end
  return skip
 end
 local c=p.context
 local f=p.v3Scene.frame
 local e=p.v3Scene.enemy
 if not integer(c.actor,1,2147483647) or
    not integer(c.targetActor,1,2147483647) or
    not integer(c.actionRaw,0,65535) or
    not integer(c.selectedSlot,35,38) or
    not integer(c.selectedAbility,0,255) or
    not integer(p.r37.selectedWeaponRaw,35,38) or
    not integer(p.r37.selectedAbilityRaw,0,255) or
    c.actor~=p.r37.actor or c.actor~=p.scene.actorId or
    c.targetActor~=p.scene.targetActorId or
    c.actionRaw~=p.r37.actionRaw or
    c.selectedSlot~=p.r37.selectedWeaponRaw or
    c.selectedAbility~=p.r37.selectedAbilityRaw or
    c.snapshotId~=p.scene.snapshotId or
    c.snapshotId~=f.snapshotId or
    tostring(c.targetActor)~=f.enemyId or
    tostring(c.actor)~=f.actorId or
    tostring(c.targetActor)~=e.enemyId or
    c.readOnlyContextOnly~=true or c.switchAttempted~=false or
    c.manualEPSBoundaryProven~=false then
  return result('HOLD_AUTOBATCH_R13_R27_ACTOR_TARGET_ACTION_MISMATCH') end
 local ok,target=pcall(p.r13.inspect,p.sprite,p.action,p.api,c)
 if not ok or type(target)~='table' or
    target.schema~='BGXAI_R13_TARGET_DEFENSE_OBSERVER_V1' or
    target.status~='TARGET_RAW_DEFENSE_FIELDS_CANDIDATE_ONLY' or
    target.rawDefenseFieldsComplete~=true or
    target.activeStatsNotTempDoubleRead~=true or
    target.nativeEvidenceAuthenticated~=false or
    target.liveReadVerified~=false or
    target.hostileTargetProven~=false or
    target.alternateSlotAPRVerified~=false or
    target.dispatchAuthorized~=false or
    target.weaponSwitchAuthorized~=false or
    target.sourceActor~=c.actor or target.targetActor~=c.targetActor or
    target.rawActionId~=c.actionRaw or
    target.selectedSlot~=c.selectedSlot or
    target.selectedAbility~=c.selectedAbility or
    target.snapshotId~=c.snapshotId or
    type(target.rawFields)~='table' then
  return result('HOLD_AUTOBATCH_R13_TARGET_DEFENSE_UNSTABLE',{
    r13Status=ok and type(target)=='table' and target.status or nil,
    r13Reason=ok and type(target)=='table' and target.reason or nil}) end
 local d=target.rawFields
 local base=d.m_nArmorClass
 if not integer(base,-50,100) then
  return result('HOLD_AUTOBATCH_R13_TARGET_AC_OUTSIDE_MODEL') end
 local acMap={}
 local mods={CRUSHING='m_nACCrushingMod',PIERCING='m_nACPiercingMod',
             SLASHING='m_nACSlashingMod',MISSILE='m_nACMissileMod'}
 for kind,field in pairs(mods) do
  local modifier=d[field]
  if not integer(modifier,-200,200) or
     not integer(base+modifier,-50,100) then
   return result('HOLD_AUTOBATCH_R13_TYPE_AC_UNSUPPORTED',{acKind=kind}) end
  acMap[kind]=base+modifier
 end
 -- R13 read these specific four fields; percent -> V3 fractional reduction.
 -- Unknown enhanced effects/absorption/immunity must NEVER be inferred.
 local resist={}
 local names={CRUSHING='m_nResistCrushing',PIERCING='m_nResistPiercing',
              SLASHING='m_nResistSlashing',MISSILE='m_nResistMissile'}
 for kind,field in pairs(names) do
  local raw=d[field]
  if not integer(raw,0,100) then
   return result('HOLD_AUTOBATCH_R13_RESISTANCE_OUTSIDE_MODEL',
     {resistanceKind=kind}) end
  resist[kind]=raw/100
 end
 local function copy(src)
  local v={}
  for k,x in pairs(src) do v[k]=x end
  return v
 end
 local cloned=copy(p.v3Scene)
 local newEnemy=copy(e)
 local newProtections=copy(e.protections)
 newProtections.resistance=copy(e.protections.resistance)
 for kind,value in pairs(resist) do newProtections.resistance[kind]=value end
 newEnemy.protections=newProtections
 newEnemy.armorClass=base
 newEnemy.targetArmorClassBaseCandidate=base
 newEnemy.targetArmorClassByAttackTypeCandidate=acMap
 newEnemy.targetTypeACModelStatus='R13_DERIVED_ATTACK_TYPE_AC_MODEL_ONLY'
 newEnemy.targetTypeACModelSnapshotId=f.snapshotId
 newEnemy.targetTypeACNativeAuthenticated=false
 cloned.enemy=newEnemy
 local advice=M.planAutoBatch(p.sprite,p.r37,p.contextReader,p.reader,
  p.r3,p.projection,p.scene,cloned,p.previousV3,p.v3)
 -- Never mutate the caller's scene and never manufacture target protections.
 advice.r13DefensesReadFromSameAttack=true
 advice.r13NativeRuntimeAuthenticated=false
 advice.r13SnapshotId=c.snapshotId
 advice.r13ActorId=c.actor
 advice.r13TargetId=c.targetActor
 advice.r13ActionId=c.actionRaw
 advice.r13AttackTypeACModel=acMap
 advice.r13PhysicalResistancesModel=resist
 advice.r13AllImmunitiesKnown=false
 advice.nativeEffectiveAlternateAprVerified=false
 advice.dispatchAuthorized=false
 advice.inventoryMoveAuthorized=false
 advice.executable=false
 advice.ordersSent=0
 return advice
end


-- Complete SOURCE-only join of ACTOR and TARGET in the SAME R27 started
-- action. Reuses existing R35 selected APR/THAC0 and R13 defensive reader.
-- Unlike EEex v1.3 AttackInfo, both use functions documented in EEex 1.1.7.
-- This rejects stale actor APR and actor changes; it does NOT calculate
-- effective APR/THAC0 for every alternative and does NOT authorize a switch.
function M.planAutoBatchWithActorTarget(p)
 if type(p)~='table' or type(p.r35)~='table' or
    type(p.r35.observe)~='function' or
    type(p.r37)~='table' or
    type(p.v3Scene)~='table' or
    type(p.v3Scene.actor)~='table' or
    type(p.v3Scene.weapons)~='table' or
    type(p.statsReader)~='function' then
  return result('HOLD_AUTOBATCH_ACTOR_TARGET_INPUT_INCOMPLETE') end
 if integer(p.r37.queuedActionsRaw,1,512) then
  -- Even actor-stat reads are unnecessary during an ongoing/queued action.
  return M.planAutoBatchWithR13(p)
 end
 local function observed()
  local success,o=pcall(p.r35.observe,p.sprite,p.statsReader)
  if not success or type(o)~='table' or
     o.schema~='BGXAI_R35_SELECTED_ENGINE_STATS_RO_V1' or
     o.status~='SELECTED_APR_THAC0_DOUBLE_READ_STABLE_PASSIVE' or
     o.source~='EEEX_ACTIVE_DERIVED_STATS_CURRENT_SELECTED' or
     o.actorRaw~=p.r37.actor or
     o.selectedSlotRaw~=p.r37.selectedWeaponRaw or
     o.selectedAbilityRaw~=p.r37.selectedAbilityRaw or
     o.liveSameCallbackDoubleRead~=true or
     o.activeStatsNotTempObserved~=true or
     o.otherSlotEffectiveAPRVerified~=false or
     o.dispatchAuthorized~=false or
     o.weaponSwitchAuthorized~=false or
     o.manualAndEPSOriginVerified~=false or
     o.matchedBuffContextVerified~=false or
     not integer(o.selectedTHAC0Raw,-100,100) or
     type(o.selectedAPRIfStandardDecoder)~='number' then
   return nil
  end
  return o
 end
 local first=observed()
 if not first then return result('HOLD_AUTOBATCH_R35_SELECTED_STATS_UNAVAILABLE') end
 local slot=first.selectedSlotRaw
 if not integer(slot,35,38) then
  return result('HOLD_AUTOBATCH_R35_SELECTED_QUICKSLOT_UNMAPPED') end
 local quick=p.r37.quickWeaponsRaw
 local row=type(quick)=='table' and quick[slot-34] or nil
 local found=nil
 for _,w in ipairs(p.v3Scene.weapons) do
  if type(w)=='table' and w.id==p.v3Scene.actor.selectedWeaponId then
   if found~=nil then
    return result('HOLD_AUTOBATCH_R35_SELECTED_MODEL_AMBIGUOUS') end
   found=w
  end
 end
 if type(row)~='table' or
    row.index~=slot or
    row.access~='OBJECT_RETURNED_UNVERIFIED' or
    type(row.itemResrefRaw)~='string' or
    type(found)~='table' or found.slot~='QUICKSLOT' or
    found.quickslotIndex~=slot-35 or
    found.resRef~=row.itemResrefRaw:upper() or
    type(found.apr)~='number' or
    found.apr~=first.selectedAPRIfStandardDecoder then
  return result('HOLD_AUTOBATCH_SELECTED_WEAPON_APR_OR_IDENTITY_MISMATCH',{
    selectedSlot=slot,
    selectedAprRaw=first.selectedAPRKeyRaw,
    selectedAprDecoded=first.selectedAPRIfStandardDecoder}) end
 local advice=M.planAutoBatchWithR13(p)
 if advice.status~='HOLD_AUTOBATCH_TARGET_RANKING_UNSTABLE' and
    advice.status~='STAGE_DECISION_AWAIT_INDEPENDENT_MANUAL_EPS_ROUND_PROOF' and
    advice.status~='KEEP_CURRENT_ACTION_OR_UNPROVEN_GAIN' and
    advice.status~='DEFER_KNOWN_NONEMPTY_ACTION_QUEUE' then
  return advice
 end
 -- An actor whose attack stats changed while R13/R37 looked at the target
 -- must not reuse a now-obsolete V3 preference token.
 local final=observed()
 if not final or first.actorRaw~=final.actorRaw or
    first.selectedSlotRaw~=final.selectedSlotRaw or
    first.selectedAbilityRaw~=final.selectedAbilityRaw or
    first.selectedAPRKeyRaw~=final.selectedAPRKeyRaw or
    first.selectedTHAC0Raw~=final.selectedTHAC0Raw then
  return result('HOLD_AUTOBATCH_ACTOR_STATS_DRIFT_DURING_TARGET_READ') end
 advice.r35SelectedAprObservedUnderEeexV117=true
 advice.r35SelectedAprModelMatched=true
 advice.r35SelectedApr=first.selectedAPRIfStandardDecoder
 advice.r35SelectedThac0Raw=first.selectedTHAC0Raw
 advice.r35OtherWeaponAprVerified=false
 advice.r35OtherWeaponThac0Verified=false
 advice.nativeEffectiveAlternateAprVerified=false
 advice.executable=false
 advice.inventoryMoveAuthorized=false
 advice.dispatchAuthorized=false
 advice.ordersSent=0
 return advice
end

-- Single-call native source bridge with NO new R37 listener.
-- Requires both an EEex 1.1.7 CItem first-ability view and an R3 game
-- resource audit. The latter must be supplied by a separately verified
-- static catalog staged through the existing updater; Python cannot run in
-- EEex Lua and is NEVER silently invoked here.
function M.planAutoBatchNativeAbility0(p)
 if type(p)~='table' or type(p.reader)~='table' or
    type(p.reader.captureNativeAbility0)~='function' or
    type(p.nativeApi)~='table' or
    type(p.nativeApi.toPtr)~='function' or
    type(p.nativeApi.read8)~='function' then
  return result('HOLD_NATIVE_BATCH_READER_OR_API_UNAVAILABLE') end
 local nativeReader={captureTopLevel=function(sprite,r37,contextReader)
  return p.reader.captureNativeAbility0(sprite,r37,contextReader,p.nativeApi)
 end}
 local x=M.planAutoBatch(p.sprite,p.r37,p.contextReader,nativeReader,
                        p.r3,p.projection,p.scene,p.v3Scene,
                        p.previousV3,p.v3)
 x.usedNativeAbility0Probe=x.inventoryCaptureCalls==1 and
   x.r3ItemSourcesCrosschecked==true
 x.nativeOtherAbilitiesRead=false
 x.engineFinalAlternateAPRVerified=false
 x.dispatchAuthorized=false
 x.inventoryMoveAuthorized=false
 x.executable=false
 x.ordersSent=0
 return x
end


-- Strict UNIVERSAL per-actor/per-target handoff review at a later observation.
-- It is deliberately a SOURCE-ONLY contract, not a trustworthy engine
-- attestation, a second observer, a dispatcher or an alternative stats reader.
-- 0 queued actions alone NEVER proves the active six-second attack ended.
-- Even mocked positive evidence only stages a final native R39 recheck.
function M.reviewPendingAtBoundary(decision,r37,scene,proof,previous)
 if type(decision)~='table' or
    (decision.status~='STAGE_DECISION_AWAIT_INDEPENDENT_MANUAL_EPS_ROUND_PROOF' and
     decision.status~='DEFER_KNOWN_NONEMPTY_ACTION_QUEUE') or
    decision.sourceOnly~=true or decision.readOnly~=true or
    decision.dispatchAuthorized~=false or decision.executable~=false or
    decision.inventoryMoveAuthorized~=false or
    type(decision.pendingWeaponChange)~='table' or
    type(r37)~='table' or
    r37.schema~='BGXAI_R27_SINGLE_CALLBACK_SELECTED_RO_V1' or
    r37.status~='CURRENT_SELECTED_SAME_CALLBACK_SOURCE_CANDIDATE' or
    r37.sameLuaListenerInvocation~=true or r37.queueSnapshotStable~=true or
    r37.dispatchAuthorized~=false or r37.ordersSent~=0 or
    r37.actionOriginVerified~=false or r37.manualEpsQueueVerified~=false or
    type(scene)~='table' then
  return result('HOLD_BOUNDARY_SOURCE_CONTRACT_INCOMPLETE') end
 local p=decision.pendingWeaponChange
 if not integer(p.actorId,1,2147483647) or
    not integer(p.targetActorId,1,2147483647) or
    p.actorId==p.targetActorId or
    p.actorId~=r37.actor or p.actorId~=scene.actorId or
    p.targetActorId~=scene.targetActorId or
    not integer(p.tick,0,1e12) or
    not integer(scene.tick,p.tick,1e12) or
    type(p.snapshotId)~='string' or #p.snapshotId==0 or
    type(scene.snapshotId)~='string' or #scene.snapshotId==0 or
    not integer(p.selectedWeaponAtDecisionRaw,0,65535) or
    not integer(p.selectedAbilityAtDecisionRaw,0,255) or
    p.modelOnly~=true or p.manualEpsOriginVerified~=false or
    p.safeRoundBoundaryVerified~=false or
    p.requireTypedNativeInstall~=true or
    type(p.weaponIdOrResref)~='string' or
    #p.weaponIdOrResref==0 or #p.weaponIdOrResref>128 then
  return result('HOLD_BOUNDARY_ACTOR_TARGET_OR_DECISION_DRIFT') end
 if p.kind=='SELECT_ALREADY_EQUIPPED_QUICKSLOT' then
  if not integer(p.targetSlot,0,3) or p.sourceSlot~=nil then
   return result('HOLD_BOUNDARY_WEAPON_OPERATION_INVALID') end
 elseif p.kind=='EQUIP_BACKPACK_TO_EMPTY_QUICKSLOT' then
  if not integer(p.sourceSlot,18,33) or
     not integer(p.targetSlot,35,38) or
     not ref(p.weaponIdOrResref) then
   return result('HOLD_BOUNDARY_WEAPON_OPERATION_INVALID') end
 else
  return result('HOLD_BOUNDARY_WEAPON_OPERATION_INVALID') end
 if not integer(r37.queuedActionsRaw,0,512) or
    not integer(r37.actionRaw,0,65535) then
  return result('HOLD_BOUNDARY_ACTION_STATE_UNKNOWN') end
 if p.selectedWeaponAtDecisionRaw~=r37.selectedWeaponRaw or
    p.selectedAbilityAtDecisionRaw~=r37.selectedAbilityRaw then
  return result('HOLD_BOUNDARY_SELECTED_WEAPON_DRIFT') end
 if r37.queuedActionsRaw>0 then
  return result('DEFER_BOUNDARY_NONEMPTY_ENGINE_QUEUE',
   {pendingWeaponChange=p,knownQueuedActions=r37.queuedActionsRaw}) end
 -- Includes the actual observed 105 -> 92 -> 134 sequence. Never interrupt
 -- an ongoing attack or infer an idle round from queuedActionsRaw == 0.
 if r37.actionRaw~=0 then
  return result('DEFER_BOUNDARY_ACTIVE_ENGINE_ACTION',
   {pendingWeaponChange=p,activeActionRaw=r37.actionRaw}) end
 if type(proof)~='table' or
    proof.source~='NATIVE_CURRENT_SESSION_RECHECK' or
    proof.actorId~=p.actorId or proof.targetActorId~=p.targetActorId or
    proof.snapshotId~=scene.snapshotId or
    not integer(proof.tick,p.tick,1e12) or
    proof.tick~=scene.tick or
    not integer(proof.roundEpoch,0,1e12) or
    proof.selectedWeaponRaw~=r37.selectedWeaponRaw or
    proof.selectedAbilityRaw~=r37.selectedAbilityRaw or
    proof.sameAreaHostileTargetVerified~=true or
    proof.equipmentIdentityStableVerified~=true then
  return result('HOLD_BOUNDARY_CURRENT_SESSION_IDENTITY_UNPROVEN') end
 -- A later action is never the same scoring instant. Original candidate
 -- MUST be re-ranked against the current actor/target/item/effect scene.
 -- An external proof flag is only a SOURCE-only hint, not native authority.
 if scene.tick>p.tick or scene.snapshotId~=p.snapshotId then
  if proof.originalSnapshotId~=p.snapshotId or
     proof.decisionReevaluatedAtBoundary~=true or
     proof.sameWinningWeaponAndTargetVerified~=true or
     proof.currentEffectAndInventoryFingerprintMatched~=true then
   return result('HOLD_BOUNDARY_LATER_SCENE_NEEDS_FRESH_RANKING') end
 end
 if previous~=nil then
  if type(previous)~='table' or
     not integer(previous.roundEpoch,0,1e12) or
     not integer(previous.actorId,1,2147483647) then
   return result('HOLD_BOUNDARY_PREVIOUS_DECISION_UNKNOWN') end
  if previous.actorId==p.actorId and
     previous.roundEpoch==proof.roundEpoch then
   return result('DEFER_BOUNDARY_SAME_ACTOR_ROUND_NO_OSCILLATION') end
 end
 if proof.nativeAlternateAprThac0Verified~=true or
    proof.targetImmunityAndEffectsVerified~=true or
    proof.classKitProficiencyAmmoVerified~=true then
  return result('HOLD_BOUNDARY_ALTERNATIVE_EFFECTIVE_STATS_UNPROVEN') end
 if proof.manualOrdersAbsentVerified~=true or
    proof.epsProtectedActionsAbsentVerified~=true or
    proof.safeRoundBoundaryVerified~=true or
    proof.existingR29V6ActionOwnerAbsentVerified~=true then
  return result('HOLD_BOUNDARY_MANUAL_EPS_ROUND_OR_EXISTING_SWITCH') end
 if p.kind=='EQUIP_BACKPACK_TO_EMPTY_QUICKSLOT' and
    (proof.currentUniqueItemInstanceVerified~=true or
     proof.emptyPermittedDestinationVerified~=true or
     proof.itemUsabilityAndChargesVerified~=true) then
  return result('HOLD_BOUNDARY_ITEM_INSTANCE_OR_DESTINATION_UNPROVEN') end
 -- Still source-only: caller-provided boolean claims are NOT native proof.
 -- The existing R39 guarded executor MUST recheck the exact engine state
 -- itself, including origin and round, before issuing any actual game order.
 return result('STAGED_STRICT_NATIVE_R39_RECHECK_REQUIRED_NO_DISPATCH',{
  pendingWeaponChange=p,actorId=p.actorId,targetActorId=p.targetActorId,
  proposedRoundEpoch=proof.roundEpoch,modelSnapshotId=p.snapshotId,
  boundarySnapshotId=scene.snapshotId,boundaryTick=scene.tick,
  decisionReevaluationRequired=scene.tick>p.tick or scene.snapshotId~=p.snapshotId,
  independentEngineEvidenceAuthenticated=false,
  nativeR39FinalRecheckStillRequired=true,engineActionCalls=0})
end




-- Reuse a FRESH V3/V4 ranked pending decision instead of trusting only a
-- caller-provided "sameWinningWeapon" flag. The replan must come from the
-- EXISTING planAutoBatch/planBattleDecision; no new scorer or observer.
-- This comparison is pure SOURCE logic: it never authenticates native stats.
function M.reviewReplannedPending(original,fresh,r37,scene,proof,previous)
 if type(original)~='table' or type(fresh)~='table' or
    type(original.pendingWeaponChange)~='table' or
    type(fresh.pendingWeaponChange)~='table' or
    original.schema~=M.schema or fresh.schema~=M.schema or
    original.readOnly~=true or fresh.readOnly~=true or
    original.sourceOnly~=true or fresh.sourceOnly~=true or
    original.executable~=false or fresh.executable~=false or
    original.dispatchAuthorized~=false or fresh.dispatchAuthorized~=false or
    original.inventoryMoveAuthorized~=false or fresh.inventoryMoveAuthorized~=false or
    original.ordersSent~=0 or fresh.ordersSent~=0 or
    (fresh.status~='STAGE_DECISION_AWAIT_INDEPENDENT_MANUAL_EPS_ROUND_PROOF' and
     fresh.status~='DEFER_KNOWN_NONEMPTY_ACTION_QUEUE') or
    type(scene)~='table' or type(proof)~='table' then
  return result('HOLD_REPLAN_DECISION_OR_NATIVE_CONTEXT_MISSING') end
 local a,b=original.pendingWeaponChange,fresh.pendingWeaponChange
 if not integer(a.actorId,1,2147483647) or
    a.actorId~=b.actorId or a.actorId~=scene.actorId or
    a.targetActorId~=b.targetActorId or a.targetActorId~=scene.targetActorId or
    not integer(a.tick,0,1e12) or
    not integer(b.tick,a.tick,1e12) or b.tick~=scene.tick or
    a.snapshotId==nil or b.snapshotId~=scene.snapshotId or
    not integer(a.selectedWeaponAtDecisionRaw,0,65535) or
    a.selectedWeaponAtDecisionRaw~=b.selectedWeaponAtDecisionRaw or
    a.selectedAbilityAtDecisionRaw~=b.selectedAbilityAtDecisionRaw then
  return result('HOLD_REPLAN_ACTOR_TARGET_CONTEXT_OR_WEAPON_DRIFT') end
 if a.kind~=b.kind or
    a.weaponIdOrResref~=b.weaponIdOrResref or
    a.modelWeaponId~=b.modelWeaponId or
    a.sourceSlot~=b.sourceSlot or a.targetSlot~=b.targetSlot then
  -- Never execute the OLD decision after the target/scoring priority changes.
  return result('KEEP_CURRENT_REPLAN_CHANGED_PREFERRED_WEAPON',{
   earlierKind=a.kind,freshKind=b.kind,
   replanActorId=scene.actorId,replanTargetId=scene.targetActorId}) end
 -- These three values are derived from a same-actor, same-target, same-item
 -- comparison of TWO planner decisions, NOT from caller booleans.
 local q={}
 for k,v in pairs(proof) do q[k]=v end
 q.originalSnapshotId=a.snapshotId
 q.decisionReevaluatedAtBoundary=true
 q.sameWinningWeaponAndTargetVerified=true
 -- Original native effect/equipment fingerprint still must independently
 -- prove no change. A model replan alone cannot set this field.
 q.currentEffectAndInventoryFingerprintMatched=
    proof.currentEffectAndInventoryFingerprintMatched
 local reviewed=M.reviewPendingAtBoundary(original,r37,scene,q,previous)
 reviewed.freshModelDecisionCompared=true
 reviewed.freshDecisionTick=b.tick
 reviewed.freshDecisionSnapshotId=b.snapshotId
 reviewed.nativeEffectiveAlternateAprVerified=false
 reviewed.dispatchAuthorized=false
 reviewed.inventoryMoveAuthorized=false
 reviewed.executable=false
 reviewed.ordersSent=0
 return reviewed
end



-- EEex v1.1.7 EEex_Trigger.lua lines 84-91 set
-- EEex_LuaTrigger_Object = aiBase DURING a native BCS trigger evaluation.
-- Existing R39 ALREADY uses EEex_LuaTrigger. This observer is intended
-- for that same evaluation, WITHOUT a second action-start listener.
-- No global installation, no auto-trigger, no engine actions.
local function readNativeField(o,k)
 if o==nil then return nil end
 local ok,v=pcall(function() return o[k] end)
 return ok and v or nil
end
local function nativeIdleReadOnce(sprite)
 local eq=readNativeField(sprite,'m_equipment')
 local cur=readNativeField(sprite,'m_curAction')
 local queued=readNativeField(sprite,'m_queuedActions')
 local actor=readNativeField(sprite,'m_id')
 local a=readNativeField(cur,'m_actionID')
 local q=readNativeField(queued,'m_nCount')
 local selected=readNativeField(eq,'m_selectedWeapon')
 local ability=readNativeField(eq,'m_selectedWeaponAbility')
 local executing=readNativeField(sprite,'m_bInActionExecution')
 local locked=readNativeField(sprite,'m_bNoInterrupt')
 if not integer(actor,1,2147483647) or
    not integer(a,0,65535) or not integer(q,0,512) or
    not integer(selected,0,65535) or not integer(ability,0,255) or
    not integer(executing,0,1) or not integer(locked,0,1) then
  return nil end
 return {actorId=actor,actionRaw=a,queuedActionsRaw=q,
  selectedWeaponRaw=selected,selectedAbilityRaw=ability,
  inActionExecutionRaw=executing,noInterruptRaw=locked}
end
function M.observeNativeLuaTriggerIdle(sprite,expectedActorId,r35,statsReader)
 if not integer(expectedActorId,1,2147483647) or
    type(r35)~='table' or type(r35.observe)~='function' or
    type(statsReader)~='function' then
  return result('HOLD_NATIVE_TRIGGER_ACTOR_OR_R35_ADAPTER_MISSING') end
 -- Two independent raw reads in ONE native trigger evaluation. This only
 -- establishes observation stability, never safe attack/round completion.
 local a=nativeIdleReadOnce(sprite)
 if a==nil or a.actorId~=expectedActorId then
  return result('HOLD_NATIVE_TRIGGER_RAW_ACTION_CONTEXT_UNAVAILABLE') end
 local b=nativeIdleReadOnce(sprite)
 if b==nil then return result('HOLD_NATIVE_TRIGGER_SECOND_RAW_READ_MISSING') end
 for _,key in ipairs({'actorId','actionRaw','queuedActionsRaw',
  'selectedWeaponRaw','selectedAbilityRaw','inActionExecutionRaw',
  'noInterruptRaw'}) do
  if a[key]~=b[key] then
   return result('HOLD_NATIVE_TRIGGER_ACTION_OR_EQUIPMENT_DRIFT') end
 end
 if a.queuedActionsRaw>0 then
  return result('DEFER_NATIVE_TRIGGER_NONEMPTY_QUEUE',{
   observedActorId=a.actorId,knownQueuedActions=a.queuedActionsRaw}) end
 if a.actionRaw~=0 or a.inActionExecutionRaw~=0 or
    a.noInterruptRaw~=0 then
  return result('DEFER_NATIVE_TRIGGER_ACTION_OR_INTERRUPT_LOCK',{
   observedActorId=a.actorId,activeActionRaw=a.actionRaw,
   inActionExecutionRaw=a.inActionExecutionRaw,
   noInterruptRaw=a.noInterruptRaw}) end
 -- Reuse the ORIGINAL R35 passive selected-only raw APR/THAC0 observer.
 -- It does not calculate counterfactual APR/THAC0 for another weapon.
 local ok,stats=pcall(r35.observe,sprite,statsReader)
 if not ok or type(stats)~='table' or
    stats.schema~='BGXAI_R35_SELECTED_ENGINE_STATS_RO_V1' or
    stats.status~='SELECTED_APR_THAC0_DOUBLE_READ_STABLE_PASSIVE' or
    stats.readOnly~=true or stats.ordersSent~=0 or
    stats.dispatchAuthorized~=false or
    stats.actorRaw~=a.actorId or
    stats.selectedSlotRaw~=a.selectedWeaponRaw or
    stats.selectedAbilityRaw~=a.selectedAbilityRaw or
    not integer(stats.selectedAPRKeyRaw,0,10) or
    not integer(stats.selectedTHAC0Raw,-100,100) then
  return result('HOLD_NATIVE_TRIGGER_R35_SELECTED_STATS_NOT_MATCHED') end
 local again=nativeIdleReadOnce(sprite)
 if again==nil then return result('HOLD_NATIVE_TRIGGER_AFTER_R35_READ_MISSING') end
 for _,key in ipairs({'actorId','actionRaw','queuedActionsRaw',
  'selectedWeaponRaw','selectedAbilityRaw','inActionExecutionRaw',
  'noInterruptRaw'}) do
  if a[key]~=again[key] then
   return result('HOLD_NATIVE_TRIGGER_CHANGED_DURING_SELECTED_STATS') end
 end
 return result('OBSERVED_NATIVE_TRIGGER_RAW_IDLE_NO_ROUND_PROOF',{
  observedActorId=a.actorId,observedActionRaw=0,
  observedQueuedActionsRaw=0,
  observedSelectedWeaponRaw=a.selectedWeaponRaw,
  observedSelectedAbilityRaw=a.selectedAbilityRaw,
  observedSelectedAPRKeyRaw=stats.selectedAPRKeyRaw,
  observedSelectedTHAC0Raw=stats.selectedTHAC0Raw,
  sourceObservation='EEEX_LUATRIGGER_CONTEXT_MODEL_NOT_DEPLOYED',
  noSecondObserverNeeded=true,selectedStatsR35Reused=true,
  independentEngineEvidenceAuthenticated=false,
  actorTargetBindingVerified=false,
  manualEpsOriginVerified=false,safeRoundBoundaryVerified=false,
  alternateEffectiveAPRVerified=false,
  nativeLuaTriggerRealGameVerified=false,
  actionQueueNotCleared=true,engineActionCalls=0})
end


-- Exact reusable link to the EEex v1.1.7 native BCS trigger's own actor.
-- EEex_Trigger.lua itself populates EEex_LuaTrigger_Object before evaluating
-- EEex_LuaTrigger, not a portrait index or a script-name heuristic.
-- Importing V4 doesn't register a listener, hook or trigger.
function M.observeExistingLuaTriggerBinding(expectedActorId,r35,statsReader)
 if type(_G)~='table' then
  return result('HOLD_EEEX_LUATRIGGER_CONTEXT_UNAVAILABLE') end
 local actor=rawget(_G,'EEex_LuaTrigger_Object')
 if actor==nil then
  return result('HOLD_EEEX_LUATRIGGER_CONTEXT_UNAVAILABLE') end
 local out=M.observeNativeLuaTriggerIdle(actor,expectedActorId,r35,statsReader)
 -- Even in a future native game call, binding only proves an actor pointer
 -- at trigger time; it does NOT authorize an action or a six-second boundary.
 out.triedExistingEEexLuaTriggerBinding=true
 out.luaTriggerGlobalRawActorPresent=true
 out.safeRoundBoundaryVerified=false
 out.manualEpsOriginVerified=false
 out.dispatchAuthorized=false
 out.inventoryMoveAuthorized=false
 out.executable=false
 out.ordersSent=0
 return out
end



-- Existing R37 callback and existing EEex 1.1.7 script-level RESREF API.
-- Pure read-only observation; NOT an action-origin/attack-round authority.
-- Reuse nativeIdleReadOnce and the R37 context; no listener or game commands.
local R37_SCRIPT_LEVEL={
 [0]={id=0,name='OVERRIDE'},[1]={id=1,name='AREA'},
 [2]={id=2,name='SPECIFICS'},[3]={id=4,name='CLASS'},
 [4]={id=5,name='RACE'},[5]={id=6,name='GENERAL'},
 [6]={id=7,name='DEFAULT'}
}
local R37_SCRIPT_READ_KEYS={
 'actorId','actionRaw','queuedActionsRaw','selectedWeaponRaw',
 'selectedAbilityRaw','inActionExecutionRaw','noInterruptRaw',
 'scriptRaw','responseSetRaw','responseNumberRaw'
}
local function nativeR37ScriptReadOnce(sprite)
 local s=nativeIdleReadOnce(sprite)
 if s==nil then return nil end
 s.scriptRaw=readNativeField(sprite,'m_curScriptNum')
 s.responseSetRaw=readNativeField(sprite,'m_curResponseSetNum')
 s.responseNumberRaw=readNativeField(sprite,'m_curResponseNum')
 if not integer(s.scriptRaw,0,6) or
    not integer(s.responseSetRaw,-1,1048575) or
    not integer(s.responseNumberRaw,-1,1048575) then return nil end
 return s
end
local function stableNativeR37Script(a,b)
 if type(a)~='table' or type(b)~='table' then return false end
 for _,key in ipairs(R37_SCRIPT_READ_KEYS) do
  if a[key]~=b[key] then return false end
 end
 return true
end
function M.observeR37CurrentScriptResRefRO(sprite,r37)
 if type(r37)~='table' or
    r37.schema~='BGXAI_R27_SINGLE_CALLBACK_SELECTED_RO_V1' or
    r37.status~='CURRENT_SELECTED_SAME_CALLBACK_SOURCE_CANDIDATE' or
    r37.readOnly~=true or r37.dispatchAuthorized~=false or
    r37.ordersSent~=0 or r37.sameLuaListenerInvocation~=true or
    r37.queueSnapshotStable~=true or
    r37.actionContextSnapshotStable~=true or
    r37.actionOriginVerified~=false or
    r37.manualEpsQueueVerified~=false or
    not integer(r37.actor,1,2147483647) or
    not integer(r37.partyIndex,0,5) or
    not integer(r37.actionRaw,0,65535) or
    not integer(r37.queuedActionsRaw,0,512) or
    not integer(r37.selectedWeaponRaw,0,65535) or
    not integer(r37.selectedAbilityRaw,0,255) or
    not integer(r37.currentScriptNumberRaw,0,6) then
  return result('HOLD_R37_SCRIPT_SOURCE_EVENT_CONTRACT_MISSING') end
 local api=rawget(_G,'EEex_AIBase_GetScriptLevelResRef')
 if type(api)~='function' then
  return result('HOLD_R37_SCRIPT_EEEX_RESREF_API_UNAVAILABLE') end
 local first=nativeR37ScriptReadOnce(sprite)
 if first==nil then
  return result('HOLD_R37_SCRIPT_NATIVE_CONTEXT_UNAVAILABLE') end
 if first.actorId~=r37.actor or
    first.actionRaw~=r37.actionRaw or
    first.queuedActionsRaw~=r37.queuedActionsRaw or
    first.selectedWeaponRaw~=r37.selectedWeaponRaw or
    first.selectedAbilityRaw~=r37.selectedAbilityRaw or
    first.scriptRaw~=r37.currentScriptNumberRaw then
  return result('HOLD_R37_SCRIPT_EVENT_NATIVE_CONTEXT_DRIFT') end
 local level=R37_SCRIPT_LEVEL[first.scriptRaw]
 if level==nil then return result('HOLD_R37_SCRIPT_UNKNOWN_SCRIPT_LEVEL') end
 local second=nativeR37ScriptReadOnce(sprite)
 if not stableNativeR37Script(first,second) then
  return result('HOLD_R37_SCRIPT_NATIVE_DOUBLE_READ_DRIFT') end
 -- EEex_AIBase.lua: function returns the script's actual CResRef.
 -- EEex_Debug.lua: raw >=3 maps to SCRLEV(raw+1).
 -- The observed slot is NOT proven to be the action's issuer: an already
 -- executing engine/manual/EPS action can outlive this script evaluation.
 local ok1,name1=pcall(api,sprite,level.id)
 if not ok1 or not ref(name1) then
  return result('HOLD_R37_SCRIPT_NATIVE_RESREF_UNAVAILABLE') end
 local third=nativeR37ScriptReadOnce(sprite)
 if not stableNativeR37Script(first,third) then
  return result('HOLD_R37_SCRIPT_CHANGED_DURING_RESREF_READ') end
 local ok2,name2=pcall(api,sprite,level.id)
 if not ok2 or name1~=name2 then
  return result('HOLD_R37_SCRIPT_RESREF_CHANGED_BETWEEN_READS') end
 local fourth=nativeR37ScriptReadOnce(sprite)
 if not stableNativeR37Script(first,fourth) then
  return result('HOLD_R37_SCRIPT_CHANGED_AFTER_RESREF_READ') end
 return result('OBSERVED_R37_SCRIPT_LEVEL_RESREF_NO_ACTION_ORIGIN_PROOF',{
  observedActorId=first.actorId,observedPartyIndex=r37.partyIndex,
  observedActionRaw=first.actionRaw,
  observedQueuedActionsRaw=first.queuedActionsRaw,
  observedSelectedWeaponRaw=first.selectedWeaponRaw,
  observedSelectedAbilityRaw=first.selectedAbilityRaw,
  observedScriptRaw=first.scriptRaw,
  resolvedScriptLevel=level.id,resolvedScriptLevelName=level.name,
  observedScriptResref=name1:upper(),
  observedResponseSetRaw=first.responseSetRaw,
  observedResponseNumberRaw=first.responseNumberRaw,
  nativeContextDoubleReadStable=true,nativeResrefDoubleReadStable=true,
  nativeSameCallbackActionOriginVerified=false,
  sameSessionScriptResrefInUserEETVerified=false,
  manualEpsOriginVerified=false,safeRoundBoundaryVerified=false,
  activeAttackRoundCompleteVerified=false,
  alternateEffectiveAPRVerified=false,
  existingR29V6ActionOwnerAbsentVerified=false,
  gameEngineOrdersSent=0,actionQueueNotCleared=true})
end

-- Unlike the older R49 hardcoded backpack SLOT_MISC5 and a future guessed
-- character Name(), this checker reads CURRENT top-level slots 0..38 of the
-- exact numeric actor provided to EEex_LuaTrigger. It is read-only and only
-- used when an existing V3/V4 preview is already staged. No new observer.
-- The physical scan reuses the SAME CItem top-level fields as V3: cResRef,
-- m_flags and m_useCount1/2/3. Resref+flags+uses is NOT native instance ID.
local function nativeTopLevel39(sprite)
 local eq=readNativeField(sprite,'m_equipment')
 local items=readNativeField(eq,'m_items')
 local get=readNativeField(items,'get')
 if type(get)~='function' then return nil end
 local out={}
 for slot=0,38 do
  local ok,item=pcall(get,items,slot)
  if not ok then return nil end
  if item==nil then
   out[slot]={slot=slot,status='EMPTY'}
  else
   local rr=readNativeField(item,'cResRef')
   local reader=readNativeField(rr,'get')
   if type(reader)~='function' then return nil end
   local rok,name=pcall(reader,rr)
   local flags=readNativeField(item,'m_flags')
   local u1=readNativeField(item,'m_useCount1')
   local u2=readNativeField(item,'m_useCount2')
   local u3=readNativeField(item,'m_useCount3')
   if not rok or not ref(name) or
      not integer(flags,0,4294967295) or
      not integer(u1,0,65535) or
      not integer(u2,0,65535) or
      not integer(u3,0,65535) then return nil end
   out[slot]={slot=slot,status='PRESENT_RAW',resref=name:upper(),
     flagsRaw=flags,useCount1Raw=u1,useCount2Raw=u2,useCount3Raw=u3}
  end
 end
 return out
end
local function nativeTopLevelEqual(a,b)
 if type(a)~='table' or type(b)~='table' then return false end
 for i=0,38 do
  local x,y=a[i],b[i]
  if type(x)~='table' or type(y)~='table' then return false end
  for _,key in ipairs({'slot','status','resref','flagsRaw',
    'useCount1Raw','useCount2Raw','useCount3Raw'}) do
   if x[key]~=y[key] then return false end
  end
 end
 return true
end
function M.verifyTopLevelItemAtNativeTrigger(preview,idle,sprite)
 if type(preview)~='table' or type(idle)~='table' or
    preview.schema~=M.schema or idle.schema~=M.schema or
    preview.status~='SOURCE_ONLY_UNIVERSAL_QUEUED_RESPONSE_PREVIEW' or
    idle.status~='OBSERVED_NATIVE_TRIGGER_RAW_IDLE_NO_ROUND_PROOF' or
    preview.readOnly~=true or idle.readOnly~=true or
    preview.sourceOnly~=true or idle.sourceOnly~=true or
    preview.executable~=false or idle.executable~=false or
    preview.dispatchAuthorized~=false or idle.dispatchAuthorized~=false or
    preview.ordersSent~=0 or idle.ordersSent~=0 or
    preview.actualGameActionsQueued~=0 or
    preview.requiresIndependentFinalNativeR39Proof~=true or
    not integer(preview.expectedActorId,1,2147483647) or
    preview.expectedActorId~=idle.observedActorId or
    preview.expectedSelectedWeaponRaw~=idle.observedSelectedWeaponRaw or
    preview.expectedSelectedAbilityRaw~=idle.observedSelectedAbilityRaw or
    not ref(preview.expectedWeaponResref) then
  return result('HOLD_NATIVE_ITEM_PREVIEW_OR_SELECTED_CONTEXT_UNVERIFIED') end
 local before=nativeIdleReadOnce(sprite)
 if before==nil or before.actorId~=preview.expectedActorId or
    before.selectedWeaponRaw~=preview.expectedSelectedWeaponRaw or
    before.selectedAbilityRaw~=preview.expectedSelectedAbilityRaw or
    before.actionRaw~=0 or before.queuedActionsRaw~=0 or
    before.inActionExecutionRaw~=0 or before.noInterruptRaw~=0 then
  return result('HOLD_NATIVE_ITEM_CURRENT_ACTOR_OR_ACTION_BUSY') end
 local first=nativeTopLevel39(sprite)
 if not first then return result('HOLD_NATIVE_ITEM_FIRST_39_SLOT_SCAN_UNAVAILABLE') end
 local second=nativeTopLevel39(sprite)
 if not second or not nativeTopLevelEqual(first,second) then
  return result('HOLD_NATIVE_ITEM_FULL_INVENTORY_DRIFT') end
 local after=nativeIdleReadOnce(sprite)
 if after==nil then return result('HOLD_NATIVE_ITEM_AFTER_SCAN_CONTEXT_UNAVAILABLE') end
 for _,key in ipairs({'actorId','actionRaw','queuedActionsRaw',
  'selectedWeaponRaw','selectedAbilityRaw','inActionExecutionRaw',
  'noInterruptRaw'}) do
  if before[key]~=after[key] then
   return result('HOLD_NATIVE_ITEM_ACTION_CONTEXT_CHANGED_DURING_SCAN') end
 end
 local name=preview.expectedWeaponResref:upper()
 local itemSlot,kind=preview.expectedTargetSlot,preview.engineActionName
 if kind=='SelectWeaponAbility' then
  if not integer(itemSlot,0,3) then
   return result('HOLD_NATIVE_ITEM_QUICK_SELECT_OUT_OF_BOUNDS') end
  itemSlot=35+itemSlot
  if first[itemSlot].status~='PRESENT_RAW' or
     first[itemSlot].resref~=name then
   return result('HOLD_NATIVE_ITEM_EQUIPPED_QUICKSLOT_CONTENT_CHANGED') end
 elseif kind=='XEquipItem' then
  local source=preview.expectedSourceSlot
  if not integer(source,18,33) or not integer(itemSlot,35,38) then
   return result('HOLD_NATIVE_ITEM_BACKPACK_OR_DESTINATION_OOB') end
  if first[source].status~='PRESENT_RAW' or
     first[source].resref~=name or
     first[itemSlot].status~='EMPTY' then
   return result('HOLD_NATIVE_ITEM_SOURCE_OR_EMPTY_DESTINATION_CHANGED') end
  local occurrences=0
  for i=0,38 do
   if first[i].status=='PRESENT_RAW' and first[i].resref==name then
    occurrences=occurrences+1 end
  end
  if occurrences~=1 then
   return result('HOLD_NATIVE_ITEM_RESREF_DUPLICATE_TOPLEVEL') end
 else
  return result('HOLD_NATIVE_ITEM_OPERATION_NOT_WHITELISTED') end
 -- This proof is PHYSICAL top-level only. It cannot prove item curse/quest
 -- status, final alternate APR/THAC0, manual/EPS authority or round boundary.
 return result('NATIVE_TRIGGER_TOPLEVEL_ITEM_RAW_DOUBLE_READ_NO_DISPATCH',{
  observedActorId=preview.expectedActorId,
  observedSourceSlot=preview.expectedSourceSlot,
  observedTargetSlot=itemSlot,
  observedWeaponResref=name,
  sourceAndDestinationRawChecked=true,
  allTopLevel39SlotsDoubleReadStable=true,
  sourceUsesFlagsAndChargesObserved=true,
  duplicateTopLevelResrefExcluded=kind=='XEquipItem',
  nativeEngineItemInstanceAuthenticated=false,
  offhandAndTwoHandUsabilityVerified=false,
  cursedOrQuestItemEligibilityVerified=false,
  itemTransferSemanticsVerified=false,
  nativeLuaTriggerRealGameVerified=false,
  safeRoundBoundaryVerified=false,
  manualEpsOriginVerified=false,
  engineFinalAlternativeStatsVerified=false,
  nativeR39FinalRecheckStillRequired=true,
  engineActionCalls=0,actualGameActionsQueued=0})
end

-- A new BCS trigger evaluation does not belong to the old R37
-- started-action listener invocation. NEVER fabricate an R37 event here.
-- Compare two ACTUAL existing planner decisions with the fresh selected
-- raw state, and return SOURCE-ONLY HOLD even on a clean model match.
function M.reviewReplannedAtNativeIdle(original,fresh,idle,scene)
 if type(original)~='table' or type(fresh)~='table' or
    type(idle)~='table' or type(scene)~='table' or
    type(original.pendingWeaponChange)~='table' or
    type(fresh.pendingWeaponChange)~='table' or
    original.schema~=M.schema or fresh.schema~=M.schema or
    original.readOnly~=true or fresh.readOnly~=true or
    original.sourceOnly~=true or fresh.sourceOnly~=true or
    original.dispatchAuthorized~=false or fresh.dispatchAuthorized~=false or
    original.executable~=false or fresh.executable~=false or
    original.ordersSent~=0 or fresh.ordersSent~=0 or
    idle.schema~=M.schema or
    idle.status~='OBSERVED_NATIVE_TRIGGER_RAW_IDLE_NO_ROUND_PROOF' or
    idle.dispatchAuthorized~=false or idle.ordersSent~=0 or
    idle.alternateEffectiveAPRVerified~=false or
    idle.safeRoundBoundaryVerified~=false or
    idle.manualEpsOriginVerified~=false or
    idle.independentEngineEvidenceAuthenticated~=false then
  return result('HOLD_NATIVE_IDLE_REPLAN_SOURCE_CONTRACT') end
 local a,b=original.pendingWeaponChange,fresh.pendingWeaponChange
 if not integer(a.actorId,1,2147483647) or
    a.actorId~=b.actorId or a.actorId~=idle.observedActorId or
    scene.actorId~=a.actorId or
    not integer(a.targetActorId,1,2147483647) or
    a.targetActorId~=b.targetActorId or
    scene.targetActorId~=a.targetActorId or
    not integer(a.tick,0,1e12) or
    not integer(b.tick,a.tick,1e12) or
    b.tick~=scene.tick or b.snapshotId~=scene.snapshotId or
    a.selectedWeaponAtDecisionRaw~=b.selectedWeaponAtDecisionRaw or
    b.selectedWeaponAtDecisionRaw~=idle.observedSelectedWeaponRaw or
    a.selectedAbilityAtDecisionRaw~=b.selectedAbilityAtDecisionRaw or
    b.selectedAbilityAtDecisionRaw~=idle.observedSelectedAbilityRaw then
  return result('HOLD_NATIVE_IDLE_REPLAN_ACTOR_TARGET_OR_CURRENT_WEAPON') end
 if a.kind~=b.kind or a.targetSlot~=b.targetSlot or
    a.sourceSlot~=b.sourceSlot or
    a.weaponIdOrResref~=b.weaponIdOrResref or
    a.modelWeaponId~=b.modelWeaponId then
  return result('KEEP_CURRENT_NATIVE_IDLE_REPLAN_WINNER_CHANGED') end
 return result('STAGE_NATIVE_IDLE_RERANK_MATCHED_PENDING_ENGINE_PROOFS',{
  observedActorId=a.actorId,observedTargetId=a.targetActorId,
  nativeSelectedAPRKeyRaw=idle.observedSelectedAPRKeyRaw,
  nativeSelectedTHAC0Raw=idle.observedSelectedTHAC0Raw,
  nativeRawIdleObservedButRoundUnproven=true,
  independentGameEngineProofStillNeeded=true,
  sourceOnly=true,executable=false,dispatchAuthorized=false,
  inventoryMoveAuthorized=false,ordersSent=0,engineActionCalls=0})
end

-- EEex v1.1.7 ALREADY implements QueueResponseStringOnAIBase() using
-- CAIScriptFile:ParseResponseString() + CGameAIBase:virtual_InsertAction().
-- DO NOT call that API here. It appends to the queue and cannot establish
-- manual/EPS ownership, actor identity or whether an attack round has ended.
-- The instant EEex executor is explicitly forbidden for weapon actions.
-- Build a quarantined, one-action SCRIPT STRING only, with NO actor-name
-- guards / per-party-slot BAF and NO native code execution.
function M.composeUniversalQueuedActionCandidate(review)
 if type(review)~='table' or
    review.schema~=M.schema or
    review.status~='STAGED_STRICT_NATIVE_R39_RECHECK_REQUIRED_NO_DISPATCH' or
    review.readOnly~=true or review.sourceOnly~=true or
    review.executable~=false or review.dispatchAuthorized~=false or
    review.inventoryMoveAuthorized~=false or review.ordersSent~=0 or
    review.engineActionCalls~=0 or
    review.independentEngineEvidenceAuthenticated~=false or
    review.nativeR39FinalRecheckStillRequired~=true or
    type(review.pendingWeaponChange)~='table' then
  return result('HOLD_UNIVERSAL_QUEUE_RESPONSE_NOT_STAGED') end
 local p=review.pendingWeaponChange
 if not integer(p.actorId,1,2147483647) or
    not integer(p.targetActorId,1,2147483647) or
    p.actorId==p.targetActorId or
    p.actorId~=review.actorId or
    p.targetActorId~=review.targetActorId or
    p.snapshotId~=review.modelSnapshotId or
    type(p.snapshotId)~='string' or #p.snapshotId==0 or
    type(review.boundarySnapshotId)~='string' or
    #review.boundarySnapshotId==0 or
    not integer(p.tick,0,1e12) or
    not integer(review.boundaryTick,p.tick,1e12) or
    not integer(review.proposedRoundEpoch,0,1e12) or
    type(review.decisionReevaluationRequired)~='boolean' or
    review.decisionReevaluationRequired~=(review.boundaryTick>p.tick or
      review.boundarySnapshotId~=p.snapshotId) or
    p.modelOnly~=true or p.manualEpsOriginVerified~=false or
    p.safeRoundBoundaryVerified~=false or
    p.requireTypedNativeInstall~=true then
  return result('HOLD_UNIVERSAL_QUEUE_ACTOR_TARGET_SESSION_MISMATCH') end
 local slots={'SLOT_WEAPON0','SLOT_WEAPON1','SLOT_WEAPON2',
              'SLOT_WEAPON3'}
 local response,engineAction
 if p.kind=='SELECT_ALREADY_EQUIPPED_QUICKSLOT' then
  if not integer(p.targetSlot,0,3) or
     p.sourceSlot~=nil or not ref(p.weaponIdOrResref) then
   return result('HOLD_UNIVERSAL_QUEUE_QUICKSLOT_INVALID') end
  -- SelectWeaponAbility is already native-compiled in the project's R29
  -- lineage. Only the whitelisted numeric slot is interpolated.
  engineAction='SelectWeaponAbility'
  response=engineAction..'('..slots[p.targetSlot+1]..',0)'
 elseif p.kind=='EQUIP_BACKPACK_TO_EMPTY_QUICKSLOT' then
  if not integer(p.sourceSlot,18,33) or
     not integer(p.targetSlot,35,38) or
     not ref(p.weaponIdOrResref) then
   return result('HOLD_UNIVERSAL_QUEUE_BACKPACK_OR_RESREF_INVALID') end
  -- XEquipItem acts by RESREF, not by raw source slot or item instance.
  -- R39 FINAL verification MUST prove singleton + lawful destination.
  -- "Myself" is resolved on the verified actor AIBase by the engine;
  -- never encode a fixed character or InPartySlot number here.
  engineAction='XEquipItem'
  response=engineAction..'("'..p.weaponIdOrResref:upper()..
           '",Myself,'..slots[p.targetSlot-34]..',EQUIP)'
 else
  return result('HOLD_UNIVERSAL_QUEUE_OPERATION_NOT_WHITELISTED') end
 return result('SOURCE_ONLY_UNIVERSAL_QUEUED_RESPONSE_PREVIEW',{
  responseStringPreview=response,engineActionName=engineAction,
  expectedActorId=p.actorId,expectedTargetActorId=p.targetActorId,
  expectedSnapshotId=p.snapshotId,expectedRoundEpoch=review.proposedRoundEpoch,
  expectedBoundarySnapshotId=review.boundarySnapshotId,
  expectedBoundaryTick=review.boundaryTick,
  deferredDecisionReevaluated=review.decisionReevaluationRequired,
  expectedSourceSlot=p.sourceSlot,expectedTargetSlot=p.targetSlot,
  expectedWeaponResref=p.weaponIdOrResref,
  expectedSelectedWeaponRaw=p.selectedWeaponAtDecisionRaw,
  expectedSelectedAbilityRaw=p.selectedAbilityAtDecisionRaw,
  dynamicParserReference='EEex_Action_QueueResponseStringOnAIBase',
  sourceAPI='Bubb13/EEex v1.1.7 EEex_Action.lua lines 56-77',
  actorBinding='Myself_ON_EXACT_VERIFIED_AI_BASE_ONLY',
  queuedNotInstant=true,nativeParserExecuted=false,
  nativeApiAvailableInUserEETVerified=false,
  nativeActorAndRoundOriginProven=false,
  itemTransferSemanticsVerified=false,
  requiresIndependentFinalNativeR39Proof=true,
  actualGameActionsQueued=0})
end


return M
