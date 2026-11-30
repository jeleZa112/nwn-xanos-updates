local M=dofile("BGXAI/BUILD/WEAPON_INVENTORY_PRIORITY_V4_20261126/BGXAI_BACKPACK16_PRIORITY_RO_V4.lua")
local n=0
local function test(name,fn)
 local ok,e=pcall(fn);assert(ok,name..": "..tostring(e));n=n+1;print("PASS "..name)
end
local function item(s,name)
 return {slot=s,status="PRESENT_RAW",resref=name,flagsRaw=0,
  useCount1Raw=0,useCount2Raw=0,useCount3Raw=0}
end
local function data()
 local bag={status="BACKPACK16_RAW_NOT_INSTANCE_PROOF",actorId=123,slots={}}
 for s=18,33 do bag.slots[s]={slot=s,status="EMPTY"} end
 bag.slots[18]=item(18,"HAMM01")
 local quick={}
 for s=35,38 do quick[s]={slot=s,status="EMPTY"} end
 quick[35]=item(35,"BOW05")
 local other={}
 for s=0,17 do other[s]={slot=s,status="EMPTY"} end
 other[34]={slot=34,status="EMPTY"}
 local scene={actorId=123,tick=100,targetResref="GIBBER",
  snapshotId="EET-run-1",itemModelProvenance="V3_V4_V5",
  targetHostilityVerified=true,targetIdentityStable=true,
  sameAreaVerified=true,protectionEvidenceVerified=true,
  currentWeaponScoreVerified=true,currentWeaponScore=3,
  weaponSlotCapacity=4,selectedWeaponStillSame=true,
  currentEquipmentFingerprintStable=true,r37ActionContextStable=true}
 local candidates={{sourceSlot=18,resref="HAMM01",
  predictedUtility=9,snapshotId="EET-run-1",modelProvenance="V3_V4_V5",
  usabilityVerified=true,identifiedVerified=true,notCursedVerified=true,
  notQuestItemVerified=true,offhandCompatibilityVerified=true,
  ammoAndLauncherVerified=true,protectionsAccountedVerified=true}}
 return bag,quick,other,scene,candidates
end
local function run(b,q,o,s,c) return M.plan(b,q,o,s,c) end
local function contract(x)
 assert(x.readOnly and x.sourceOnly and x.executable==false and
  x.ordersSent==0 and x.localsWritten==0 and
  x.weaponSwitchAuthorized==false and x.dispatchAuthorized==false and
  x.inventoryMoveAuthorized==false and x.itemTransferSemanticsVerified==false and
  x.engineFinalAlternativeStatsVerified==false and
  x.manualEpsOriginVerified==false and x.safeActionBoundaryVerified==false and
  x.fullItemInstanceIdentityVerified==false and x.gameModified==false)
end
test("dryrun_valid_unique_hammer",function()
 local b,q,o,s,c=data();local x=run(b,q,o,s,c)
 assert(x.status=="ADVISE_BACKPACK16_TO_EMPTY_QUICKSLOT_DRYRUN_ONLY"
   and x.sourceSlot==18 and x.targetSlot==36
   and x.topLevelResrefOccurrences==1
   and x.entireInventoryUniquenessVerified==false)
 contract(x)
end)
test("fails_closed_nil",function()local x=run();assert(x.status=="HOLD_INPUT_SNAPSHOT_INCOMPLETE");contract(x)end)
test("rejects_wrong_v1_20_slot_map",function()
 local b,q,o,s,c=data();b.slots[15]={slot=15,status="EMPTY"}
 local x=run(b,q,o,s,c);assert(x.status=="HOLD_BACKPACK16_EXTRA_SLOT");contract(x)
end)
test("rejects_candidate_quickitem_slot",function()
 local b,q,o,s,c=data();c[1].sourceSlot=15
 local x=run(b,q,o,s,c);assert(x.status=="HOLD_CANDIDATE_LIST_AMBIGUOUS");contract(x)
end)
test("rejects_duplicate_in_shield_slot",function()
 local b,q,o,s,c=data();o[9]=item(9,"HAMM01")
 local x=run(b,q,o,s,c);assert(x.status=="HOLD_RESREF_DUPLICATED_IN_TOP_LEVEL_SLOTS");contract(x)
end)
test("rejects_duplicate_in_quick_item_slot",function()
 local b,q,o,s,c=data();o[15]=item(15,"HAMM01")
 local x=run(b,q,o,s,c);assert(x.status=="HOLD_RESREF_DUPLICATED_IN_TOP_LEVEL_SLOTS");contract(x)
end)
test("rejects_duplicate_in_magic_slot",function()
 local b,q,o,s,c=data();o[34]=item(34,"HAMM01")
 local x=run(b,q,o,s,c);assert(x.status=="HOLD_RESREF_DUPLICATED_IN_TOP_LEVEL_SLOTS");contract(x)
end)
test("rejects_duplicate_in_quickweapon",function()
 local b,q,o,s,c=data();q[37]=item(37,"HAMM01")
 local x=run(b,q,o,s,c);assert(x.status=="HOLD_RESREF_DUPLICATED_IN_TOP_LEVEL_SLOTS");contract(x)
end)
test("rejects_unknown_other_slot",function()
 local b,q,o,s,c=data();o[9]=nil
 local x=run(b,q,o,s,c);assert(x.status=="HOLD_REMAINING_EQUIPMENT_INCOMPLETE");contract(x)
end)
test("no_overwrite_quickslots",function()
 local b,q,o,s,c=data()
 for i=36,38 do q[i]=item(i,"SW1H01")end
 local x=run(b,q,o,s,c);assert(x.status=="HOLD_ALL_PERMITTED_QUICKSLOTS_OCCUPIED");contract(x)
end)
test("only_2_permitted_quickslots",function()
 local b,q,o,s,c=data();s.weaponSlotCapacity=2;q[36]=item(36,"SW1H04")
 local x=run(b,q,o,s,c);assert(x.status=="HOLD_ALL_PERMITTED_QUICKSLOTS_OCCUPIED");contract(x)
end)
test("rejects_stale_action_context",function()
 local b,q,o,s,c=data();s.r37ActionContextStable=false
 local x=run(b,q,o,s,c);assert(x.status=="HOLD_EQUIPMENT_OR_ACTION_CONTEXT_DRIFT");contract(x)
end)
test("rejects_unknown_enemy",function()
 local b,q,o,s,c=data();s.targetHostilityVerified=false
 local x=run(b,q,o,s,c);assert(x.status=="HOLD_SCENE_OR_MODEL_NOT_PROVEN");contract(x)
end)
test("rejects_unproven_poison_effects",function()
 local b,q,o,s,c=data();c[1].protectionsAccountedVerified=false
 local x=run(b,q,o,s,c);assert(x.status=="HOLD_CANDIDATE_NOT_VERIFIED");contract(x)
end)
test("rejects_cursed_weapon",function()
 local b,q,o,s,c=data();c[1].notCursedVerified=false
 local x=run(b,q,o,s,c);assert(x.status=="HOLD_CANDIDATE_NOT_VERIFIED");contract(x)
end)
test("rejects_ammo_pair",function()
 local b,q,o,s,c=data();c[1].ammoAndLauncherVerified=false
 local x=run(b,q,o,s,c);assert(x.status=="HOLD_CANDIDATE_NOT_VERIFIED");contract(x)
end)
test("no_meaningful_gain",function()
 local b,q,o,s,c=data();c[1].predictedUtility=4
 local x=run(b,q,o,s,c);assert(x.status=="KEEP_CURRENT_NO_MEANINGFUL_GAIN");contract(x)
end)
test("rejects_ambiguous_candidate_list",function()
 local b,q,o,s,c=data();c[2]=c[1]
 local x=run(b,q,o,s,c);assert(x.status=="HOLD_CANDIDATE_LIST_AMBIGUOUS");contract(x)
end)
test("rejects_bad_target_area",function()
 local b,q,o,s,c=data();s.sameAreaVerified=false
 local x=run(b,q,o,s,c);assert(x.status=="HOLD_SCENE_OR_MODEL_NOT_PROVEN");contract(x)
end)
test("never_executes_even_if_caller_claims_safe",function()
 local b,q,o,s,c=data();s.manualEpsOriginVerified=true
 s.safeActionBoundaryVerified=true;s.engineFinalAlternativeStatsVerified=true
 local x=run(b,q,o,s,c);assert(x.status=="ADVISE_BACKPACK16_TO_EMPTY_QUICKSLOT_DRYRUN_ONLY");contract(x)
end)
-- V3 already uses zero hysteresis for a provably useless current attack.
-- The backpack planner must match that rule, without granting dispatch.
test("verified_target_immune_allows_small_positive_backpack_alternative",function()
 local b,q,o,s,c=data()
 s.currentWeaponScore=0
 s.currentWeaponUnusableVerified=true
 s.currentWeaponUnusableReason="VERIFIED_TARGET_WEAPON_IMMUNITY"
 c[1].predictedUtility=0.25
 local x=run(b,q,o,s,c)
 assert(x.status=="ADVISE_BACKPACK16_TO_EMPTY_QUICKSLOT_DRYRUN_ONLY"
    and x.scoreMargin==0 and x.estimatedGain==0.25)
 contract(x)
end)
test("unproven_zero_does_not_bypass_hysteresis",function()
 local b,q,o,s,c=data()
 s.currentWeaponScore=0
 c[1].predictedUtility=0.25
 local x=run(b,q,o,s,c)
 assert(x.status=="KEEP_CURRENT_NO_MEANINGFUL_GAIN")
 contract(x)
end)
test("caller_claim_without_v3_reason_is_hold",function()
 local b,q,o,s,c=data()
 s.currentWeaponScore=0
 s.currentWeaponUnusableVerified=true
 c[1].predictedUtility=0.25
 local x=run(b,q,o,s,c)
 assert(x.status=="HOLD_CURRENT_WEAPON_UNUSABLE_EVIDENCE_INCOMPLETE")
 contract(x)
end)
test("unverified_reason_is_hold",function()
 local b,q,o,s,c=data()
 s.currentWeaponScore=0
 s.currentWeaponUnusableVerified=false
 s.currentWeaponUnusableReason="VERIFIED_TARGET_WEAPON_IMMUNITY"
 local x=run(b,q,o,s,c)
 assert(x.status=="HOLD_CURRENT_WEAPON_UNUSABLE_EVIDENCE_INCOMPLETE")
 contract(x)
end)
test("inconsistent_positive_current_score_is_hold",function()
 local b,q,o,s,c=data()
 s.currentWeaponScore=3
 s.currentWeaponUnusableVerified=true
 s.currentWeaponUnusableReason="VERIFIED_TARGET_WEAPON_IMMUNITY"
 local x=run(b,q,o,s,c)
 assert(x.status=="HOLD_CURRENT_WEAPON_STATUS_INCONSISTENT")
 contract(x)
end)
test("known_useless_but_negative_alternative_is_hold",function()
 local b,q,o,s,c=data()
 s.currentWeaponScore=-3
 s.currentWeaponUnusableVerified=true
 s.currentWeaponUnusableReason="VERIFIED_NO_EFFECTIVE_DAMAGE_OR_EFFECT"
 c[1].predictedUtility=-0.5
 local x=run(b,q,o,s,c)
 assert(x.status=="HOLD_NO_POSITIVE_BACKPACK_ALTERNATIVE")
 contract(x)
end)
test("unknown_unusable_reason_cannot_bypass_threshold",function()
 local b,q,o,s,c=data()
 s.currentWeaponScore=0
 s.currentWeaponUnusableVerified=true
 s.currentWeaponUnusableReason="POSSIBLY_RESISTANT"
 c[1].predictedUtility=0.25
 local x=run(b,q,o,s,c)
 assert(x.status=="HOLD_CURRENT_WEAPON_UNUSABLE_EVIDENCE_INCOMPLETE")
 contract(x)
end)
-- Compose the ALREADY EXISTING V3 target ranker with the V4 16-slot planner.
-- This is a modeled snapshot; all approvals remain forbidden.
local V3=dofile('BGXAI/patchsets/ranged_fighter_guarded_20261119/BGXAI_WEAPON_PRIORITY_LUA_V3.lua')
local function v3v4()
 local b,q,o,s,c=data()
 s.snapshotId='SNAP1';s.targetActorId=222
 c[1].snapshotId='SNAP1';c[1].predictedUtility=nil
 local vm={frame={tick=100,area='AR001',actorId='123',enemyId='222',
    snapshotId='SNAP1',equipmentFingerprint='EQ1',protectionFingerprint='PR1',
    combatFingerprint='C1',selectedWeaponId='BOW',
    captureContract='COMPLETE_EFFECTIVE_SNAPSHOT',
    completeEquipmentObserved=true,completeQuiverObserved=true,
    completeTargetObserved=true},
   actor={actorId='123',area='AR001',currentTargetId='222',
    selectedWeaponId='BOW',observationVerified=true,handsMode='SINGLE',
    nearRangedEnemy=false,canSustainMelee=true,pathSafeVerified=true,
    manualOrderActive=false,epsBusy=false,healingReserved=false,
    currentlyCasting=false,originVerified='AI',
    traitProfile={verified=true,snapshotId='SNAP1',modFingerprint='EET',
     activeClassesVerified=true,raceClassKitBonusesIncluded=true}},
   enemy={enemyId='222',area='AR001',observationVerified=true,
    hostileVerified=true,visibleVerified=true,armorClass=0,
    protections={snapshotId='SNAP1',observed=true,
     immuneDamageTypes={},minimumEnchantment=0,magicalWeaponsBlocked=false,
     normalWeaponsBlocked=false,missilesBlocked=false,
     resistance={SLASHING=0,PIERCING=0,CRUSHING=0,MISSILE=0}}},
   quickslotIds={'BOW',false,false,false},
   weapons={{id='BOW',slot='QUICKSLOT',quickslotIndex=0,resRef='BOW05',
    snapshotId='SNAP1',modFingerprint='EET',mode='RANGED',damageType='MISSILE',
    weaponGroup='LONG_BOW',usableVerified=true,equippedWeaponSlotVerified=true,
    ammoVerified=true,ammunitionModel='SELF',ammoCount=20,
    inRange=true,rangedClosePenaltyAccounted=true,
    finalTHAC0=20,avgDamageOnHit=2,apr=1,enchantment=0,magical=false,
    switchCost=0,resourceCost=0,retaliationRisk=0,movementCost=0,
    extraEffectValue=0,combatCostsVerified=true,statBasis='FINAL_EFFECTIVE',
    finalCombatStatsVerified=true,
    allRaceClassKitProficiencyBonusesIncluded=true}}}
 c[1].weaponModel={id='BAG_HAMM',slot='BACKPACK',sourceSlot=18,
   resRef='HAMM01',snapshotId='SNAP1',modFingerprint='EET',
   modelProvenance='V3_V4_V5',
   counterfactualBasis='MODEL_ONLY_NOT_NATIVE_EFFECTIVE',
   alternativeEffectiveStatsLiveVerified=false,
   usableVerified=true,identifiedVerified=true,notCursedVerified=true,
   notQuestItemVerified=true,offhandCompatibilityVerified=true,
   ammoAndLauncherVerified=true,protectionsAccountedVerified=true,
   mode='MELEE',weaponGroup='WAR_HAMMER',damageType='CRUSHING',
   inRange=true,finalTHAC0=10,apr=2,avgDamageOnHit=7,
   enchantment=0,magical=false,statBasis='FINAL_EFFECTIVE',
   finalCombatStatsVerified=true,
   allRaceClassKitProficiencyBonusesIncluded=true,
   combatCostsVerified=true,switchCost=0,resourceCost=0,
   retaliationRisk=0,movementCost=0,extraEffectValue=0}
 return b,q,o,s,c,vm
end
local function linked(b,q,o,s,c,vm,p)
 return M.planWithV3(b,q,o,s,c,vm,p,V3)
end
local function stable(b,q,o,s,c,vm)
 local first=linked(b,q,o,s,c,vm,nil)
 assert(first.status=='HOLD_V3_V4_TARGET_RANKING_UNSTABLE' and
        type(first.v3Next)=='table')
 contract(first)
 s.tick=101;vm.frame.tick=101
 return linked(b,q,o,s,c,vm,first.v3Next)
end
test('v3_v4_same_target_backpack_advice_only',function()
 local b,q,o,s,c,vm=v3v4()
 local x=stable(b,q,o,s,c,vm)
 assert(x.status=='ADVISE_BACKPACK16_TO_EMPTY_QUICKSLOT_DRYRUN_ONLY')
 assert(x.sourceSlot==18 and x.targetSlot==36 and x.candidateResref=='HAMM01')
 assert(x.v3V4Link=='SAME_ACTOR_TARGET_BACKPACK_MODEL_ONLY')
 assert(x.estimatedGain>7 and x.scoreMargin==2)
 assert(c[1].predictedUtility==nil)
 contract(x)
end)
test('v3_v4_target_id_changed_hold',function()
 local b,q,o,s,c,vm=v3v4()
 s.targetActorId=333
 local x=linked(b,q,o,s,c,vm,nil)
 assert(x.status=='HOLD_V3_V4_ACTOR_TARGET_FRAME_MISMATCH')
 contract(x)
end)
test('v3_v4_external_score_cannot_overwrite_v3',function()
 local b,q,o,s,c,vm=v3v4()
 c[1].predictedUtility=999
 local x=stable(b,q,o,s,c,vm)
 assert(x.status=='HOLD_V3_V4_EXTERNAL_OR_MISMATCHED_SCORE')
 contract(x)
end)
test('v3_v4_unknown_counterfactual_apr_hold',function()
 local b,q,o,s,c,vm=v3v4()
 c[1].weaponModel.apr=nil
 local x=stable(b,q,o,s,c,vm)
 assert(x.status=='HOLD_V3_V4_BACKPACK_TARGET_MODEL_UNVERIFIED')
 contract(x)
end)
test('v3_v4_quickslot_identity_mismatch_hold',function()
 local b,q,o,s,c,vm=v3v4()
 vm.weapons[1].resRef='WRONG'
 local x=linked(b,q,o,s,c,vm,nil)
 assert(x.status=='HOLD_V3_V4_QUICKSLOT_IDENTITY_DRIFT')
 contract(x)
end)
test('v3_v4_verified_current_missile_immunity_allows_positive_hammer',function()
 local b,q,o,s,c,vm=v3v4()
 vm.enemy.protections.missilesBlocked=true
 local x=stable(b,q,o,s,c,vm)
 assert(x.status=='ADVISE_BACKPACK16_TO_EMPTY_QUICKSLOT_DRYRUN_ONLY')
 assert(x.scoreMargin==0 and x.estimatedGain>0)
 contract(x)
end)
test('v3_v4_caller_current_score_cannot_launder_gain',function()
 local b,q,o,s,c,vm=v3v4()
 s.currentWeaponScore=99999;s.currentWeaponScoreVerified=true
 local x=stable(b,q,o,s,c,vm)
 assert(x.status=='ADVISE_BACKPACK16_TO_EMPTY_QUICKSLOT_DRYRUN_ONLY')
 assert(x.estimatedGain>7)
 contract(x)
end)
-- Regression: evaluate the backpack against the BEST available quickslot,
-- not just the currently selected (possibly depleted or immune) weapon.
local function equipped_sword(b,q,o,s,c,vm,apr,thac0,dmg)
 q[36]=item(36,'SW1H04')
 vm.quickslotIds[2]='SWORD'
 local w={}
 for k,v in pairs(vm.weapons[1]) do w[k]=v end
 w.id='SWORD';w.quickslotIndex=1;w.resRef='SW1H04'
 w.mode='MELEE';w.damageType='SLASHING';w.weaponGroup='LONG_SWORD'
 w.finalTHAC0=thac0;w.apr=apr;w.avgDamageOnHit=dmg
 w.enchantment=1;w.magical=true
 vm.weapons[2]=w
end
test('already_equipped_stronger_than_backpack_no_inventory_move',function()
 local b,q,o,s,c,vm=v3v4()
 equipped_sword(b,q,o,s,c,vm,4,3,10)
 local x=stable(b,q,o,s,c,vm)
 assert(x.status=='PREFER_ALREADY_EQUIPPED_QUICKSLOT_NO_INVENTORY_MOVE')
 assert(x.bestEquippedWeaponId=='SWORD' and x.suggestedQuickslotIndex==1)
 assert(x.bestEquippedScoreModel>x.selectedScoreModel)
 contract(x)
end)
test('backpack_stronger_than_all_already_equipped',function()
 local b,q,o,s,c,vm=v3v4()
 equipped_sword(b,q,o,s,c,vm,2,12,4)
 local x=stable(b,q,o,s,c,vm)
 assert(x.status=='ADVISE_BACKPACK16_TO_EMPTY_QUICKSLOT_DRYRUN_ONLY')
 assert(x.bestEquippedWeaponId=='SWORD' and x.sourceSlot==18)
 assert(x.estimatedGain>x.scoreMargin)
 contract(x)
end)
test('immune_selected_still_prefers_effective_equipped_over_weak_backpack',function()
 local b,q,o,s,c,vm=v3v4()
 vm.enemy.protections.missilesBlocked=true
 equipped_sword(b,q,o,s,c,vm,2,7,7)
 local x=stable(b,q,o,s,c,vm)
 assert(x.status=='PREFER_ALREADY_EQUIPPED_QUICKSLOT_NO_INVENTORY_MOVE')
 assert(x.bestEquippedScoreModel>6)
 contract(x)
end)
-- R37's EXISTING single-callback raw schema is index/itemResrefRaw,
-- not slot/resrefRaw; its offhand is a singleton, never an array.
local R37Bag=dofile('BGXAI/BUILD/WEAPON_INVENTORY_CORRECTED_V3_20261126/BGXAI_BACKPACK16_R37_RO_V3.lua')
local function r37_fixture()
 local bag,quick,other,scene,candidates,v3Scene=v3v4()
 local slots={}
 for slot=0,38 do
  local x=slot>=18 and slot<=33 and bag.slots[slot] or
          slot>=35 and quick[slot] or other[slot]
  slots[slot]=x
 end
 local items={get=function(self,slot)
  local x=slots[slot]
  if x==nil or x.status=='EMPTY' then return nil end
  return {cResRef={get=function()return x.resref end},m_flags=0,
   m_useCount1=0,m_useCount2=0,m_useCount3=0}
 end}
 local actor={m_id=123,m_equipment={m_items=items}}
 local function raw(slot,kind,ordinal)
  local x=slots[slot]
  local t={index=slot,kind=kind,ordinal=ordinal,
    access=x.status=='EMPTY' and 'NULL' or 'OBJECT_RETURNED_UNVERIFIED'}
  if x.status~='EMPTY' then
   t.itemResrefRaw=x.resref
   t.resrefAccess='RAW_RESREF_RETURNED_UNVERIFIED'
   t.useCount1Raw=0;t.useCount2Raw=0;t.useCount3Raw=0;t.flagsRaw=0
  end
  return t
 end
 local obs={schema='BGXAI_R27_SINGLE_CALLBACK_SELECTED_RO_V1',
  status='CURRENT_SELECTED_SAME_CALLBACK_SOURCE_CANDIDATE',
  readOnly=true,ordersSent=0,dispatchAuthorized=false,
  weaponSwitchAuthorized=false,sameLuaListenerInvocation=true,
  rawInventoryDoubleReadConsistent=true,
  selectedDerivedStatsDoubleReadConsistent=true,
  queueSnapshotStable=true,actionContextSnapshotStable=true,
  actionOriginVerified=false,manualEpsQueueVerified=false,
  actor=123,partyIndex=1,actionRaw=105,selectedWeaponRaw=35,
  selectedAbilityRaw=0,queuedActionsRaw=0,currentScriptNumberRaw=4,
  quickWeaponsRaw={},quiversRaw={}}
 for i=1,4 do
  obs.quickWeaponsRaw[i]=raw(34+i,'QUICKWEAPON',i-1)
  obs.quiversRaw[i]=raw(10+i,'QUIVER',i-1)
 end
 obs.offhandRaw=raw(9,'OFFHAND_OR_SHIELD',0)
 local ctx=function()
  return {actorId=123,actionRaw=105,selectedWeaponRaw=35,
   selectedAbilityRaw=0,queuedActionsRaw=0,currentScriptNumberRaw=4}
 end
 return actor,obs,ctx,bag,quick,other,scene,candidates,v3Scene,slots
end
test('r37_full_real_top_level_raw_map_for_v4',function()
 local sprite,obs,ctx=r37_fixture()
 local x=R37Bag.captureTopLevel(sprite,obs,ctx)
 assert(x.status=='TOPLEVEL0_38_AND_R37_STABLE_ADVICE_ONLY')
 assert(x.topLevelSlotsCount==39 and x.backpack.slots[18].resref=='HAMM01')
 assert(x.quick[35].resref=='BOW05' and x.other[9].status=='EMPTY')
 assert(x.alternativeAPRVerified==false and x.sameTickProven==false)
 assert(x.dispatchAuthorized==false and x.inventoryMoveAuthorized==false)
end)
test('r37_full_map_rejects_raw_selected_weapon_mismatch',function()
 local sprite,obs,ctx=r37_fixture()
 obs.quickWeaponsRaw[1].itemResrefRaw='SW1H04'
 local x=R37Bag.captureTopLevel(sprite,obs,ctx)
 assert(x.status=='HOLD_TOPLEVEL_R37_GEAR_CHANGED')
 assert(x.dispatchAuthorized==false)
end)
test('r37_full_map_rejects_mutating_item_reads',function()
 local sprite,obs,ctx=r37_fixture()
 local get=sprite.m_equipment.m_items.get
 local seen=0
 sprite.m_equipment.m_items.get=function(self,slot)
  if slot==35 then
   seen=seen+1
   if seen==2 then
    return {cResRef={get=function()return 'SW1H04' end},
      m_flags=0,m_useCount1=0,m_useCount2=0,m_useCount3=0}
   end
  end
  return get(self,slot)
 end
 local x=R37Bag.captureTopLevel(sprite,obs,ctx)
 assert(x.status=='HOLD_TOPLEVEL_ITEM_CHANGED')
 assert(x.dispatchAuthorized==false)
end)
test('r37_to_v3_v4_target_aware_no_new_listener',function()
 local sprite,obs,ctx,b,q,o,s,c,vm=r37_fixture()
 local one=M.planWithR37(sprite,obs,ctx,R37Bag,s,c,vm,nil,V3)
 assert(one.status=='HOLD_V3_V4_TARGET_RANKING_UNSTABLE'
        and type(one.v3Next)=='table')
 contract(one)
 s.tick=101;vm.frame.tick=101
 local x=M.planWithR37(sprite,obs,ctx,R37Bag,s,c,vm,one.v3Next,V3)
 assert(x.status=='ADVISE_BACKPACK16_TO_EMPTY_QUICKSLOT_DRYRUN_ONLY')
 assert(x.r37InventoryMap=='ON_DEMAND_TOPLEVEL0_38_SOURCE_ONLY')
 assert(x.sourceSlot==18 and x.targetSlot==36 and x.candidateResref=='HAMM01')
 assert(x.nativeInventoryInstanceAuthenticated==false)
 contract(x)
end)
test('r37_v4_rejects_laundered_native_or_dispatch_claim',function()
 local sprite,obs,ctx,b,q,o,s,c,vm=r37_fixture()
 local forged={captureTopLevel=function()
  return {status='TOPLEVEL0_38_AND_R37_STABLE_ADVICE_ONLY',
   readOnly=true,sourceOnly=true,dispatchAuthorized=true,
   inventoryMoveAuthorized=false}
 end}
 local x=M.planWithR37(sprite,obs,ctx,forged,s,c,vm,nil,V3)
 assert(x.status=='HOLD_R37_TOPLEVEL_RAW_MAP_UNVERIFIED')
 contract(x)
end)
-- Actual batch delta: enumerate R3 ITM for ALL 16 observed backpack slots;
-- choose a stronger ready weapon even without a backpack candidate; produce
-- one queued, noninterrupting source-only decision for either weapon route.
local function r3_snapshot(raw,weaponName,attackType)
 local map={}
 for slot=0,38 do
  local x=slot>=18 and slot<=33 and raw.backpack.slots[slot] or
          slot>=35 and raw.quick[slot] or raw.other[slot]
  map[tostring(slot)]={slot=slot,status=x.status,resref=x.resref}
 end
 local items={}
 for slot=18,33 do
  local x=raw.backpack.slots[slot]
  if x.status=='PRESENT_RAW' then
   items[x.resref]={item={schema='BGXAI_ITM_RAW_V1',
      abilities={{attackTypeRaw=attackType or 1}}},
      provenance={origin='CURRENT_GAME_BIFF'}}
  end
 end
 return {inventoryLinkSchema='BGXAI_R3_R37_TOPLEVEL_ITM_JOIN_SOURCE_ONLY_V1',
   sourceKind='CURRENT_GAME',status='ITM_NATIVE_ALL_ITEMS_RAW_READ',
   nativeRuntimeInventorySnapshotAuthenticated=false,
   nativeCurrentAlternativeAPRVerified=false,
   dispatchAuthorized=false,inventoryTransferAuthorized=false,
   inventoryRawMap=map,items=items}
end
local function modeled_from(fixture,force)
 local base=fixture[8][1].weaponModel
 return function(slot,observed,itm)
  local w={}
  for k,v in pairs(base) do w[k]=v end
  w.sourceSlot=slot;w.resRef=observed.resref;w.id='BAG_'..tostring(slot)
  if force then force(w) end
  return {status='MODELED_WEAPON_CANDIDATE',abilityIndex=0,weaponModel=w,
   usabilityVerified=true,identifiedVerified=true,notCursedVerified=true,
   notQuestItemVerified=true,offhandCompatibilityVerified=true,
   ammoAndLauncherVerified=true,protectionsAccountedVerified=true}
 end
end
test('ready_slot_better_even_if_backpack_candidates_empty',function()
 local b,q,o,s,c,vm=v3v4()
 equipped_sword(b,q,o,s,c,vm,4,3,10)
 local first=linked(b,q,o,s,{},vm,nil)
 assert(first.status=='HOLD_V3_V4_TARGET_RANKING_UNSTABLE')
 s.tick=101;vm.frame.tick=101
 local x=linked(b,q,o,s,{},vm,first.v3Next)
 assert(x.status=='PREFER_ALREADY_EQUIPPED_QUICKSLOT_NO_INVENTORY_MOVE')
 assert(x.suggestedQuickslotIndex==1 and x.backpackCandidateCount==0)
 contract(x)
end)
test('no_backpack_no_better_ready_keeps_current_without_hold',function()
 local b,q,o,s,c,vm=v3v4()
 local first=linked(b,q,o,s,{},vm,nil)
 assert(first.status=='HOLD_V3_V4_TARGET_RANKING_UNSTABLE')
 s.tick=101;vm.frame.tick=101
 local x=linked(b,q,o,s,{},vm,first.v3Next)
 assert(x.status=='KEEP_CURRENT_NO_BACKPACK_CANDIDATE')
 contract(x)
end)
test('r3_auto_discovers_item_and_scores_without_external_score',function()
 local sprite,obs,ctx,b,q,o,s,c,vm=r37_fixture()
 local raw=R37Bag.captureTopLevel(sprite,obs,ctx)
 local r3=r3_snapshot(raw)
 local fixture={sprite,obs,ctx,b,q,o,s,c,vm}
 local candidates,err=M.prepare16FromR3(raw,r3,modeled_from(fixture))
 assert(err==nil and #candidates==1)
 assert(candidates[1].resref=='HAMM01' and candidates[1].sourceSlot==18)
 assert(candidates[1].predictedUtility==nil)
 local first=M.planWithV3(raw.backpack,raw.quick,raw.other,s,candidates,vm,nil,V3)
 assert(first.status=='HOLD_V3_V4_TARGET_RANKING_UNSTABLE')
 s.tick=101;vm.frame.tick=101
 local final=M.planWithV3(raw.backpack,raw.quick,raw.other,s,candidates,vm,first.v3Next,V3)
 assert(final.status=='ADVISE_BACKPACK16_TO_EMPTY_QUICKSLOT_DRYRUN_ONLY')
 contract(final)
end)
test('r3_enumerates_every_one_of_16_backpack_slots_in_one_batch',function()
 local sprite,obs,ctx,b,q,o,s,c,vm,slots=r37_fixture()
 for i=18,33 do slots[i]=item(i,string.format('H%05d',i)) end
 local raw=R37Bag.captureTopLevel(sprite,obs,ctx)
 assert(raw.status=='TOPLEVEL0_38_AND_R37_STABLE_ADVICE_ONLY')
 local fixture={sprite,obs,ctx,b,q,o,s,c,vm}
 local names,err=M.prepare16FromR3(raw,r3_snapshot(raw),modeled_from(fixture))
 assert(err==nil and #names==16)
 for i=1,16 do assert(names[i].sourceSlot==i+17) end
end)
test('r3_projector_can_skip_nonweapon_without_fake_candidate',function()
 local sprite,obs,ctx=r37_fixture()
 local raw=R37Bag.captureTopLevel(sprite,obs,ctx)
 local names,err=M.prepare16FromR3(raw,r3_snapshot(raw),function()
  return {status='CANNOT_USE_OR_NOT_WEAPON'}
 end)
 assert(err==nil and #names==0)
end)
test('r3_refuses_stale_weapon_map_with_correct_actor_but_wrong_weapon',function()
 local sprite,obs,ctx,b,q,o,s,c,vm=r37_fixture()
 local raw=R37Bag.captureTopLevel(sprite,obs,ctx)
 local r3=r3_snapshot(raw);r3.inventoryRawMap['35'].resref='SW1H04'
 local fixture={sprite,obs,ctx,b,q,o,s,c,vm}
 local x,err=M.prepare16FromR3(raw,r3,modeled_from(fixture))
 assert(x==nil and err=='HOLD_R3_TOPLEVEL_ITEM_CHANGED_OR_UNMAPPED')
end)
test('r3_rejects_forged_native_alternative_stats',function()
 local sprite,obs,ctx,b,q,o,s,c,vm=r37_fixture()
 local raw=R37Bag.captureTopLevel(sprite,obs,ctx)
 local fixture={sprite,obs,ctx,b,q,o,s,c,vm}
 local x,err=M.prepare16FromR3(raw,r3_snapshot(raw),modeled_from(fixture,function(w)
  w.alternativeEffectiveStatsLiveVerified=true end))
 assert(x==nil and err=='HOLD_R3_PROJECTED_WEAPON_NOT_SOURCE_BOUND')
end)
test('r3_actual_itm_attack_type_must_match_mode',function()
 local sprite,obs,ctx,b,q,o,s,c,vm=r37_fixture()
 local raw=R37Bag.captureTopLevel(sprite,obs,ctx)
 local fixture={sprite,obs,ctx,b,q,o,s,c,vm}
 local x,err=M.prepare16FromR3(raw,r3_snapshot(raw,nil,2),modeled_from(fixture))
 assert(x==nil and err=='HOLD_R3_ITEM_ABILITY_MODE_MISMATCH')
end)
test('r3_refuses_unattested_or_partial_resource_audit',function()
 local sprite,obs,ctx,b,q,o,s,c,vm=r37_fixture()
 local raw=R37Bag.captureTopLevel(sprite,obs,ctx)
 local r3=r3_snapshot(raw);r3.status='ITM_NATIVE_PARTIAL_HOLD'
 local fixture={sprite,obs,ctx,b,q,o,s,c,vm}
 local x,err=M.prepare16FromR3(raw,r3,modeled_from(fixture))
 assert(x==nil and err=='HOLD_R3_16_SLOT_INPUT_OR_PROVENANCE_INCOMPLETE')
end)
test('battle_decision_ready_quickslot_never_dispatches',function()
 local sprite,obs,ctx,b,q,o,s,c,vm=r37_fixture()
 local x=M.planBattleDecision({status='PREFER_ALREADY_EQUIPPED_QUICKSLOT_NO_INVENTORY_MOVE',
  readOnly=true,sourceOnly=true,executable=false,dispatchAuthorized=false,
  inventoryMoveAuthorized=false,suggestedQuickslotIndex=1,
  bestEquippedWeaponId='SWORD',bestEquippedResref='SW1H04'},obs,s)
 assert(x.status=='STAGE_DECISION_AWAIT_INDEPENDENT_MANUAL_EPS_ROUND_PROOF')
 assert(x.pendingWeaponChange.kind=='SELECT_ALREADY_EQUIPPED_QUICKSLOT')
 assert(x.pendingWeaponChange.targetSlot==1)
 contract(x)
end)
test('battle_decision_backpack_deferred_when_engine_queue_nonempty',function()
 local sprite,obs,ctx,b,q,o,s,c,vm=r37_fixture()
 obs.queuedActionsRaw=2
 local x=M.planBattleDecision({status='ADVISE_BACKPACK16_TO_EMPTY_QUICKSLOT_DRYRUN_ONLY',
  readOnly=true,sourceOnly=true,executable=false,dispatchAuthorized=false,
  inventoryMoveAuthorized=false,sourceSlot=18,targetSlot=36,
  candidateResref='HAMM01',topLevelResrefOccurrences=1,
  topLevelItemMappingComplete=true},obs,s)
 assert(x.status=='DEFER_KNOWN_NONEMPTY_ACTION_QUEUE')
 assert(x.pendingWeaponChange.kind=='EQUIP_BACKPACK_TO_EMPTY_QUICKSLOT')
 assert(x.pendingWeaponChange.sourceSlot==18 and x.queuedActionsRaw==2)
 assert(x.engineActionCalls==0 and x.actionQueueCleared==false)
 contract(x)
end)
test('battle_decision_forged_authority_or_origin_fails_closed',function()
 local sprite,obs,ctx,b,q,o,s,c,vm=r37_fixture()
 local bad={status='ADVISE_BACKPACK16_TO_EMPTY_QUICKSLOT_DRYRUN_ONLY',
  readOnly=true,sourceOnly=true,executable=false,dispatchAuthorized=true,
  inventoryMoveAuthorized=false,sourceSlot=18,targetSlot=36,
  candidateResref='HAMM01',topLevelResrefOccurrences=1,
  topLevelItemMappingComplete=true}
 local x=M.planBattleDecision(bad,obs,s)
 assert(x.status=='HOLD_BATTLE_EVIDENCE_OR_ACTION_CONTEXT_INCOMPLETE')
 contract(x)
 bad.dispatchAuthorized=false;obs.actionOriginVerified=true
 local y=M.planBattleDecision(bad,obs,s)
 assert(y.status=='HOLD_BATTLE_EVIDENCE_OR_ACTION_CONTEXT_INCOMPLETE')
 contract(y)
end)
test('autobatch_known_busy_skips_39_slot_scan_and_rank_completely',function()
 local sprite,obs,ctx,b,q,o,s,c,vm=r37_fixture()
 obs.queuedActionsRaw=3
 local called=0
 local reader={captureTopLevel=function()called=called+1;error('scan forbidden')end}
 local x=M.planAutoBatch(sprite,obs,ctx,reader,{},function()error('projection')end,
                        s,vm,nil,V3)
 assert(x.status=='PRESERVE_KNOWN_ACTION_QUEUE_NO_SCAN')
 assert(x.knownQueuedActions==3 and x.inventoryCaptureCalls==0)
 assert(x.scorerCalls==0 and called==0)
 contract(x)
end)
test('autobatch_automatically_discovers_and_stages_backpack_weapon',function()
 local sprite,obs,ctx,b,q,o,s,c,vm=r37_fixture()
 local raw=R37Bag.captureTopLevel(sprite,obs,ctx)
 local r3=r3_snapshot(raw)
 local fixture={sprite,obs,ctx,b,q,o,s,c,vm}
 local project=modeled_from(fixture)
 local initial=M.planAutoBatch(sprite,obs,ctx,R37Bag,r3,project,s,vm,nil,V3)
 assert(initial.status=='HOLD_AUTOBATCH_TARGET_RANKING_UNSTABLE')
 assert(initial.candidateCount==1 and type(initial.v3Next)=='table')
 s.tick=101;vm.frame.tick=101
 local final=M.planAutoBatch(sprite,obs,ctx,R37Bag,r3,project,s,vm,initial.v3Next,V3)
 assert(final.status=='STAGE_DECISION_AWAIT_INDEPENDENT_MANUAL_EPS_ROUND_PROOF')
 assert(final.pendingWeaponChange.kind=='EQUIP_BACKPACK_TO_EMPTY_QUICKSLOT')
 assert(final.pendingWeaponChange.sourceSlot==18)
 assert(final.pendingWeaponChange.targetSlot==36)
 assert(final.candidateCount==1 and final.inventoryCaptureCalls==1)
 assert(final.r3ItemSourcesCrosschecked and final.nativeEffectiveAlternateAprVerified==false)
 contract(final)
end)
test('autobatch_empty_eligible_candidates_keeps_weapon',function()
 local sprite,obs,ctx,b,q,o,s,c,vm=r37_fixture()
 local r3=r3_snapshot(R37Bag.captureTopLevel(sprite,obs,ctx))
 local skip=function()return {status='CANNOT_USE_OR_NOT_WEAPON'}end
 local initial=M.planAutoBatch(sprite,obs,ctx,R37Bag,r3,skip,s,vm,nil,V3)
 assert(initial.status=='HOLD_AUTOBATCH_TARGET_RANKING_UNSTABLE')
 s.tick=101;vm.frame.tick=101
 local x=M.planAutoBatch(sprite,obs,ctx,R37Bag,r3,skip,s,vm,initial.v3Next,V3)
 assert(x.status=='KEEP_CURRENT_ACTION_OR_UNPROVEN_GAIN')
 assert(x.candidateCount==0)
 contract(x)
end)
test('autobatch_forged_r3_item_map_blocks_all_scoring',function()
 local sprite,obs,ctx,b,q,o,s,c,vm=r37_fixture()
 local r3=r3_snapshot(R37Bag.captureTopLevel(sprite,obs,ctx))
 r3.inventoryRawMap['18'].resref='CHEAT01'
 local projectCalls=0
 local x=M.planAutoBatch(sprite,obs,ctx,R37Bag,r3,function()
   projectCalls=projectCalls+1;return {} end,s,vm,nil,V3)
 assert(x.status=='HOLD_AUTOBATCH_R3_ITEM_JOIN')
 assert(x.reason=='HOLD_R3_TOPLEVEL_ITEM_CHANGED_OR_UNMAPPED')
 assert(projectCalls==0)
 contract(x)
end)
test('autobatch_rejects_other_actor_and_forged_manual_origin',function()
 local sprite,obs,ctx,b,q,o,s,c,vm=r37_fixture()
 local r3=r3_snapshot(R37Bag.captureTopLevel(sprite,obs,ctx))
 local fixture={sprite,obs,ctx,b,q,o,s,c,vm}
 s.actorId=999
 local x=M.planAutoBatch(sprite,obs,ctx,R37Bag,r3,modeled_from(fixture),s,vm,nil,V3)
 assert(x.status=='HOLD_AUTOBATCH_EVENT_CONTRACT_INCOMPLETE')
 contract(x)
 s.actorId=123;obs.actionOriginVerified=true
 local y=M.planAutoBatch(sprite,obs,ctx,R37Bag,r3,modeled_from(fixture),s,vm,nil,V3)
 assert(y.status=='HOLD_AUTOBATCH_EVENT_CONTRACT_INCOMPLETE')
 contract(y)
end)
test('autobatch_refuses_changed_r37_snapshot_mid_scan',function()
 local sprite,obs,ctx,b,q,o,s,c,vm=r37_fixture()
 local r3=r3_snapshot(R37Bag.captureTopLevel(sprite,obs,ctx))
 local fixture={sprite,obs,ctx,b,q,o,s,c,vm}
 local bad={captureTopLevel=function()
   return {status='HOLD_TOPLEVEL_ITEM_CHANGED',readOnly=true,
           sourceOnly=true,dispatchAuthorized=false}
 end}
 local x=M.planAutoBatch(sprite,obs,ctx,bad,r3,modeled_from(fixture),s,vm,nil,V3)
 assert(x.status=='HOLD_AUTOBATCH_R37_RAW_SNAPSHOT')
 assert(x.r37CaptureStatus=='HOLD_TOPLEVEL_ITEM_CHANGED')
 contract(x)
end)

-- R13 is the OLD, read-only target defense reader. This bridge uses its
-- double-read on native-action candidate 105/134; R3 still owns item ITM.
local R13=dofile('BGXAI/BUILD/R13_1_TARGET_DEFENSE_SOURCE_ONLY/BGXAI_R13_TARGET_DEFENSE_OBSERVER.lua')
local function with_r13()
 local sprite,obs,context,bag,quick,other,scene,candidates,v3Scene=r37_fixture()
 sprite.m_equipment.m_selectedWeapon=35
 sprite.m_equipment.m_selectedWeaponAbility=0
 local getter=sprite.m_equipment.m_items.get
 local stableItems={}
 sprite.m_equipment.m_items.get=function(self,slot)
  if stableItems[slot]==nil then stableItems[slot]=getter(self,slot) end
  return stableItems[slot]
 end
 local action={m_actionID=105,m_acteeID={m_Instance=222}}
 local target={m_id=222,m_bAllowEffectListCall=1,isSprite=function()return true end}
 local stats={m_nArmorClass=0,m_nACCrushingMod=0,m_nACPiercingMod=-1,
  m_nACSlashingMod=-3,m_nACMissileMod=4,
  m_nResistCrushing=0,m_nResistPiercing=0,
  m_nResistSlashing=0,m_nResistMissile=40}
 local api={GameObject_Get=function(id)return id==222 and target or nil end,
  GetActiveStats=function()return stats end}
 local contextR13={sessionId='S1',snapshotId='SNAP1',sequence=1,
  actor=123,targetActor=222,actionRaw=105,
  selectedSlot=35,selectedAbility=0,
  readOnlyContextOnly=true,switchAttempted=false,manualEPSBoundaryProven=false}
 local raw=R37Bag.captureTopLevel(sprite,obs,context)
 assert(raw.status=='TOPLEVEL0_38_AND_R37_STABLE_ADVICE_ONLY')
 local f={sprite,obs,context,bag,quick,other,scene,candidates,v3Scene}
 local calls=0
 local proxy={inspect=function(...)
  calls=calls+1
  return R13.inspect(...)
 end}
 local p={sprite=sprite,action=action,api=api,context=contextR13,
  r13=proxy,r37=obs,contextReader=context,reader=R37Bag,
  r3=r3_snapshot(raw),projection=modeled_from(f),
  scene=scene,v3Scene=v3Scene,previousV3=nil,v3=V3}
 return p,stats,target,function()return calls end
end
test('r13_real_action105_to_full_16_slot_weapon_choice_same_target',function()
 local p,stats,target,calls=with_r13()
 local beforeAC=p.v3Scene.enemy.armorClass
 local beforeRes=p.v3Scene.enemy.protections.resistance.MISSILE
 local initial=M.planAutoBatchWithR13(p)
 assert(initial.status=='HOLD_AUTOBATCH_TARGET_RANKING_UNSTABLE')
 assert(type(initial.v3Next)=='table')
 assert(initial.r13DefensesReadFromSameAttack and initial.r13ActionId==105)
 assert(initial.r13AttackTypeACModel.MISSILE==4)
 assert(initial.r13AttackTypeACModel.SLASHING==-3)
 assert(initial.r13PhysicalResistancesModel.MISSILE==0.4)
 -- Caller is NOT mutated; only cloned V3 scene receives raw R13 armor.
 assert(p.v3Scene.enemy.armorClass==beforeAC)
 assert(p.v3Scene.enemy.protections.resistance.MISSILE==beforeRes)
 p.scene.tick=101;p.v3Scene.frame.tick=101;p.previousV3=initial.v3Next
 local out=M.planAutoBatchWithR13(p)
 assert(out.status=='STAGE_DECISION_AWAIT_INDEPENDENT_MANUAL_EPS_ROUND_PROOF')
 assert(out.pendingWeaponChange.kind=='EQUIP_BACKPACK_TO_EMPTY_QUICKSLOT')
 assert(out.pendingWeaponChange.sourceSlot==18 and out.r13TargetId==222)
 assert(out.r13NativeRuntimeAuthenticated==false and out.r13AllImmunitiesKnown==false)
 assert(calls()==2)
 contract(out)
end)
test('r13_action134_context_remains_observed_only',function()
 local p=with_r13()
 p.action.m_actionID=134;p.context.actionRaw=134;p.r37.actionRaw=134
 local oldCtx=p.contextReader
 p.contextReader=function()
  local x=oldCtx();x.actionRaw=134;return x
 end
 local initial=M.planAutoBatchWithR13(p)
 assert(initial.status=='HOLD_AUTOBATCH_TARGET_RANKING_UNSTABLE')
 assert(initial.r13ActionId==134)
 contract(initial)
end)
test('r13_nonattack_weapon_selection_92_does_not_bypass_target_guard',function()
 local p=with_r13()
 p.action.m_actionID=92;p.context.actionRaw=92;p.r37.actionRaw=92
 local x=M.planAutoBatchWithR13(p)
 assert(x.status=='HOLD_AUTOBATCH_R13_TARGET_DEFENSE_UNSTABLE')
 assert(x.r13Reason=='NOT_AN_ATTACK_CANDIDATE_ACTION')
 contract(x)
end)
test('r13_target_temporarily_recalculating_stats_blocks_full_batch',function()
 local p,stats,target=with_r13()
 target.m_bAllowEffectListCall=0
 local calls=0
 p.reader={captureTopLevel=function()calls=calls+1;error('no scan')end}
 local x=M.planAutoBatchWithR13(p)
 assert(x.status=='HOLD_AUTOBATCH_R13_TARGET_DEFENSE_UNSTABLE')
 assert(x.r13Reason=='TARGET_ACTIVE_STATS_TEMP_OR_EFFECTS_IN_PROGRESS')
 assert(calls==0)
 contract(x)
end)
test('r13_target_or_action_mismatch_cannot_make_weapon_decision',function()
 local p=with_r13()
 p.context.targetActor=333
 local x=M.planAutoBatchWithR13(p)
 assert(x.status=='HOLD_AUTOBATCH_R13_R27_ACTOR_TARGET_ACTION_MISMATCH')
 contract(x)
 p.context.targetActor=222
 p.action.m_acteeID.m_Instance=333
 local y=M.planAutoBatchWithR13(p)
 assert(y.status=='HOLD_AUTOBATCH_R13_TARGET_DEFENSE_UNSTABLE')
 contract(y)
end)
test('r13_negative_resistance_not_clamped_into_normal_damage',function()
 local p,stats=with_r13()
 stats.m_nResistMissile=-15
 local x=M.planAutoBatchWithR13(p)
 assert(x.status=='HOLD_AUTOBATCH_R13_RESISTANCE_OUTSIDE_MODEL')
 contract(x)
end)
test('r13_outside_supported_attack_type_AC_is_HOLD',function()
 local p,stats=with_r13()
 stats.m_nACMissileMod=-99
 local x=M.planAutoBatchWithR13(p)
 assert(x.status=='HOLD_AUTOBATCH_R13_TYPE_AC_UNSUPPORTED')
 contract(x)
end)
test('r13_busy_action_queue_disables_even_target_probe',function()
 local p,stats,target,calls=with_r13()
 p.r37.queuedActionsRaw=2
 local scans=0
 p.reader={captureTopLevel=function()scans=scans+1;error('not allowed')end}
 local x=M.planAutoBatchWithR13(p)
 assert(x.status=='PRESERVE_KNOWN_ACTION_QUEUE_NO_SCAN')
 assert(x.knownQueuedActions==2 and x.r13ObserveCalls==0)
 assert(scans==0 and calls()==0)
 contract(x)
end)

local R35=dofile('BGXAI/BUILD/R35_NATURAL_SELECTED_APR_RO_20261126/BGXAI_R35_SELECTED_ENGINE_STATS_RO.lua')
local function with_actor_target()
 local p,stats,target,probes=with_r13()
 p.sprite.m_bAllowEffectListCall=1
 local active={m_nNumberOfAttacks=1,m_nTHAC0=20}
 local actorReads=0
 p.r35=R35
 p.statsReader=function()
  actorReads=actorReads+1
  return active
 end
 return p,active,stats,target,probes,function()return actorReads end
end
test('real_R35_actor_APR_and_R13_enemy_and_R3_bag_one_batch',function()
 local p,active,stats,target,probes,actorReads=with_actor_target()
 local initial=M.planAutoBatchWithActorTarget(p)
 assert(initial.status=='HOLD_AUTOBATCH_TARGET_RANKING_UNSTABLE')
 assert(initial.r35SelectedAprObservedUnderEeexV117)
 assert(initial.r35SelectedApr==1 and initial.r35SelectedThac0Raw==20)
 assert(initial.r13DefensesReadFromSameAttack and initial.r13TargetId==222)
 assert(probes()==1 and actorReads()==4)
 p.scene.tick=101;p.v3Scene.frame.tick=101;p.previousV3=initial.v3Next
 local final=M.planAutoBatchWithActorTarget(p)
 assert(final.status=='STAGE_DECISION_AWAIT_INDEPENDENT_MANUAL_EPS_ROUND_PROOF')
 assert(final.pendingWeaponChange.kind=='EQUIP_BACKPACK_TO_EMPTY_QUICKSLOT')
 assert(final.r35OtherWeaponAprVerified==false)
 assert(final.r35OtherWeaponThac0Verified==false)
 assert(probes()==2 and actorReads()==8)
 contract(final)
end)
test('real_R35_current_APR_mismatch_rejects_fake_actor_weapon_model',function()
 local p,active,stats,target,probes=with_actor_target()
 active.m_nNumberOfAttacks=7 -- encoded 1.5 APR vs caller-supplied model 1
 local x=M.planAutoBatchWithActorTarget(p)
 assert(x.status=='HOLD_AUTOBATCH_SELECTED_WEAPON_APR_OR_IDENTITY_MISMATCH')
 assert(x.selectedAprDecoded==1.5 and probes()==0)
 contract(x)
end)
test('real_R35_processing_active_effects_blocks_actor_scoring',function()
 local p,active,stats,target,probes=with_actor_target()
 p.sprite.m_bAllowEffectListCall=0
 local x=M.planAutoBatchWithActorTarget(p)
 assert(x.status=='HOLD_AUTOBATCH_R35_SELECTED_STATS_UNAVAILABLE')
 assert(probes()==0)
 contract(x)
end)
test('actor_APR_changes_during_enemy_probe_invalidates_bag_decision',function()
 local p,active,stats,target,probes=with_actor_target()
 local reader=p.api.GetActiveStats
 p.api.GetActiveStats=function(...)
  active.m_nNumberOfAttacks=2
  return reader(...)
 end
 local x=M.planAutoBatchWithActorTarget(p)
 assert(x.status=='HOLD_AUTOBATCH_ACTOR_STATS_DRIFT_DURING_TARGET_READ')
 assert(probes()==1 and x.dispatchAuthorized==false)
 contract(x)
end)
test('known_queued_attack_skips_both_actor_and_enemy_stats',function()
 local p,active,stats,target,probes,actorReads=with_actor_target()
 p.r37.queuedActionsRaw=3
 local x=M.planAutoBatchWithActorTarget(p)
 assert(x.status=='PRESERVE_KNOWN_ACTION_QUEUE_NO_SCAN')
 assert(probes()==0 and actorReads()==0 and x.r13ObserveCalls==0)
 contract(x)
end)
test('R35_selected_slot_ITM_identity_mismatch_blocks_target_scan',function()
 local p,active,stats,target,probes=with_actor_target()
 p.r37.quickWeaponsRaw[1].itemResrefRaw='STAF01'
 local x=M.planAutoBatchWithActorTarget(p)
 assert(x.status=='HOLD_AUTOBATCH_SELECTED_WEAPON_APR_OR_IDENTITY_MISMATCH')
 assert(probes()==0)
 contract(x)
end)

-- Native runtime R37 item ability0/cProf evidence. Uses ONLY existing R37
-- capture and R3 file parser; no Python execution or second EEex listener.
local function native_r37_safety(x)
 assert(x.readOnly==true and x.sourceOnly==true and
  x.ordersSent==0 and x.dispatchAuthorized==false and
  x.weaponSwitchAuthorized==false and x.inventoryMoveAuthorized==false and
  x.gameModified==false and x.cachedAdvisoryCanBeExecuted==false)
end
local function native_ability_fixture()
 local sprite,obs,ctx,bag,quick,other,scene,c,vm=r37_fixture()
 local previous=sprite.m_equipment.m_items.get
 local cached={}
 local bytes={}
 local counts={}
 local getterCalls=0
 local function add(slot,item)
  local addr=100000+slot*256
  local ability={addr=addr+128}
  local header={addr=addr,abilityCount=counts[slot] or 1}
  header.getAbility=function(_,index)
   getterCalls=getterCalls+1
   if index~=0 then error('unsafe second ability requested') end
   return ability
  end
  item.pRes={pHeader=header}
  bytes[addr+0x31]=slot==18 and 97 or 104
  bytes[addr+128]=slot==18 and 1 or 2
 end
 sprite.m_equipment.m_items.get=function(self,slot)
  local item=cached[slot]
  if item then return item end
  item=previous(self,slot)
  if item then
   cached[slot]=item
   add(slot,item)
  end
  return item
 end
 local api={toPtr=function(o)return o.addr end,
  read8=function(ptr) if bytes[ptr]==nil then error('unmapped ptr') end
  return bytes[ptr] end}
 local native=R37Bag.captureNativeAbility0(sprite,obs,ctx,api)
 local r3=r3_snapshot(native)
 r3.items['HAMM01'].item.proficiencyIdRaw=97
 r3.items['BOW05']={item={schema='BGXAI_ITM_RAW_V1',rawOnly=true,
  proficiencyIdRaw=104,abilities={{attackTypeRaw=2}}},
  provenance={origin='CURRENT_GAME_BIFF'}}
 r3.items['HAMM01'].item.rawOnly=true
 local fixture={sprite,obs,ctx,bag,quick,other,scene,c,vm}
 return {sprite=sprite,obs=obs,ctx=ctx,bag=bag,quick=quick,other=other,
  scene=scene,candidates=c,vm=vm,api=api,native=native,r3=r3,
  bytes=bytes,counts=counts,cached=cached,
  getAbilityCalls=function()return getterCalls end,
  projection=modeled_from(fixture)}
end
test('native_r37_engine_citem_single_ability_16_plus_4_proof',function()
 local f=native_ability_fixture()
 local x=f.native
 assert(x.status=='TOPLEVEL0_38_AND_R37_STABLE_ADVICE_ONLY')
 assert(x.nativeAbility0Count==2 and x.nativeAbility0SingleCount==2)
 assert(x.nativeAbility0[18].firstAbilityAttackTypeRaw==1)
 assert(x.nativeAbility0[18].proficiencyIdRaw==97)
 assert(x.nativeAbility0[35].firstAbilityAttackTypeRaw==2)
 assert(x.nativeAbility0[35].proficiencyIdRaw==104)
 assert(x.nativeAbility0Source=='EEEX117_ENGINE_CITEM_FIRST_ABILITY_RAW')
 assert(x.engineFinalAlternateAPRVerified==false and
  x.nativeResourceShaVerified==false and x.nativeItemInstanceAuthenticated==false)
 assert(f.getAbilityCalls()==2)
 native_r37_safety(x)
end)
test('native_r37_r3_v3v4_one_call_scores_actual_item_types',function()
 local f=native_ability_fixture()
 local p={sprite=f.sprite,r37=f.obs,contextReader=f.ctx,
  reader=R37Bag,nativeApi=f.api,r3=f.r3,projection=f.projection,
  scene=f.scene,v3Scene=f.vm,previousV3=nil,v3=V3}
 local a=M.planAutoBatchNativeAbility0(p)
 assert(a.status=='HOLD_AUTOBATCH_TARGET_RANKING_UNSTABLE')
 p.scene.tick=101;p.v3Scene.frame.tick=101;p.previousV3=a.v3Next
 local b=M.planAutoBatchNativeAbility0(p)
 assert(b.status=='STAGE_DECISION_AWAIT_INDEPENDENT_MANUAL_EPS_ROUND_PROOF')
 assert(b.pendingWeaponChange.kind=='EQUIP_BACKPACK_TO_EMPTY_QUICKSLOT')
 assert(b.usedNativeAbility0Probe==true)
 assert(b.nativeOtherAbilitiesRead==false and b.engineFinalAlternateAPRVerified==false)
 contract(b)
end)
test('native_r37_r3_prof_id_mismatch_FAIL_CLOSED',function()
 local f=native_ability_fixture()
 f.r3.items['HAMM01'].item.proficiencyIdRaw=104
 local excluded,reason=M.validateNativeAbility0AgainstR3(f.native,f.r3)
 assert(excluded==nil and reason=='HOLD_NATIVE_R3_PROFICIENCY_OR_ATTACK_TYPE_MISMATCH')
end)
test('native_r37_r3_attack_type_mismatch_FAIL_CLOSED',function()
 local f=native_ability_fixture()
 f.r3.items['HAMM01'].item.abilities[1].attackTypeRaw=2
 local excluded,reason=M.validateNativeAbility0AgainstR3(f.native,f.r3)
 assert(excluded==nil and reason=='HOLD_NATIVE_R3_PROFICIENCY_OR_ATTACK_TYPE_MISMATCH')
end)
test('native_r37_r3_resref_replaced_HOLD',function()
 local f=native_ability_fixture()
 f.native.nativeAbility0[18].resref='SW1H04'
 local excluded,reason=M.validateNativeAbility0AgainstR3(f.native,f.r3)
 assert(excluded==nil and reason=='HOLD_NATIVE_R3_ABILITY_COUNT_OR_IDENTITY_MISMATCH')
end)
test('native_r37_cannot_run_during_nonempty_action_queue',function()
 local f=native_ability_fixture()
 f.obs.queuedActionsRaw=1
 local x=R37Bag.captureNativeAbility0(f.sprite,f.obs,f.ctx,f.api)
 assert(x.status=='HOLD_NATIVE_ITM_EVENT_OR_QUEUE_NOT_QUIET')
 native_r37_safety(x)
end)
test('native_r37_missing_engine_read8_rejects_without_fake_values',function()
 local f=native_ability_fixture()
 local x=R37Bag.captureNativeAbility0(f.sprite,f.obs,f.ctx,{
  toPtr=f.api.toPtr,read8=false})
 assert(x.status=='HOLD_NATIVE_ITM_EEEX117_READER_MISSING')
 native_r37_safety(x)
end)
test('native_r37_second_ability_never_dereferenced',function()
 local f=native_ability_fixture()
 -- In this source mock, changing the existing CItem header is enough to
 -- emulate a valid native resource with two ability headers.
 f.cached[18].pRes.pHeader.abilityCount=2
 local before=f.getAbilityCalls()
 local native=R37Bag.captureNativeAbility0(f.sprite,f.obs,f.ctx,f.api)
 assert(native.status=='TOPLEVEL0_38_AND_R37_STABLE_ADVICE_ONLY')
 assert(native.nativeAbility0[18].status=='SKIP_MULTIPLE_ABILITIES_UNSAFE_EEEX117_STRIDE')
 assert(native.nativeAbility0[18].firstAbilityAttackTypeRaw==nil)
 assert(f.getAbilityCalls()==before+1) -- the ready bow index0 only
 local r3=r3_snapshot(native)
 r3.items['HAMM01'].item.abilities={{attackTypeRaw=1},{attackTypeRaw=2}}
 r3.items['HAMM01'].item.proficiencyIdRaw=97
 r3.items['HAMM01'].item.rawOnly=true
 r3.items['BOW05']={item={schema='BGXAI_ITM_RAW_V1',
  rawOnly=true,proficiencyIdRaw=104,abilities={{attackTypeRaw=2}}},
  provenance={origin='CURRENT_GAME_BIFF'}}
 local excluded,reason=M.validateNativeAbility0AgainstR3(native,r3)
 assert(reason==nil and excluded[18]==true)
end)
test('native_r37_detects_proficiency_drift_midreading',function()
 local f=native_ability_fixture()
 local ptr=100000+18*256+0x31
 local n=0
 local read=f.api.read8
 f.api.read8=function(p)
  if p==ptr then n=n+1;if n>=2 then return 99 end end
  return read(p)
 end
 local out=R37Bag.captureNativeAbility0(f.sprite,f.obs,f.ctx,f.api)
 assert(out.status=='HOLD_NATIVE_ITM_ATTACK_OR_PROF_DRIFT')
 native_r37_safety(out)
end)
test('native_r37_resource_ability_count_not_matching_R3_hold',function()
 local f=native_ability_fixture()
 f.native.nativeAbility0[18].abilityCountRaw=2
 local excluded,reason=M.validateNativeAbility0AgainstR3(f.native,f.r3)
 assert(excluded==nil and reason=='HOLD_NATIVE_R3_ABILITY_COUNT_OR_IDENTITY_MISMATCH')
end)
test('native_r37_CItem_present_but_missing_pRes_holds',function()
 local f=native_ability_fixture()
 f.cached[18].pRes=nil
 local x=R37Bag.captureNativeAbility0(f.sprite,f.obs,f.ctx,f.api)
 assert(x.status=='HOLD_NATIVE_ITM_HEADER_UNREADABLE')
 native_r37_safety(x)
end)
test('native_r37_known_busy_skips_all_live_item_reading',function()
 local f=native_ability_fixture()
 f.obs.queuedActionsRaw=4
 local p={sprite=f.sprite,r37=f.obs,contextReader=f.ctx,reader=R37Bag,
 nativeApi=f.api,r3=f.r3,projection=f.projection,scene=f.scene,
 v3Scene=f.vm,previousV3=nil,v3=V3}
 local prior=f.getAbilityCalls()
 local x=M.planAutoBatchNativeAbility0(p)
 assert(x.status=='PRESERVE_KNOWN_ACTION_QUEUE_NO_SCAN')
 assert(x.inventoryCaptureCalls==0 and f.getAbilityCalls()==prior)
 contract(x)
end)
-- Universal R39-boundary review consumes the EXISTING V4 pending decision.
-- No engine commands can be issued by any test, even with forged booleans.
local function boundary_fixture(actor_id,operation)
 local sprite,obs,ctx,b,q,o,s,c,vm=r37_fixture()
 if actor_id~=nil then obs.actor=actor_id;s.actorId=actor_id end
 local advice
 if operation=='backpack' then
  advice={status='ADVISE_BACKPACK16_TO_EMPTY_QUICKSLOT_DRYRUN_ONLY',
   readOnly=true,sourceOnly=true,executable=false,
   dispatchAuthorized=false,inventoryMoveAuthorized=false,
   sourceSlot=18,targetSlot=36,candidateResref='HAMM01',
   topLevelResrefOccurrences=1,topLevelItemMappingComplete=true}
 else
  advice={status='PREFER_ALREADY_EQUIPPED_QUICKSLOT_NO_INVENTORY_MOVE',
   readOnly=true,sourceOnly=true,executable=false,
   dispatchAuthorized=false,inventoryMoveAuthorized=false,
   suggestedQuickslotIndex=1,bestEquippedWeaponId='SWORD',bestEquippedResref='SW1H04'}
 end
 local stage=M.planBattleDecision(advice,obs,s)
 assert(stage.pendingWeaponChange and
  stage.status=='STAGE_DECISION_AWAIT_INDEPENDENT_MANUAL_EPS_ROUND_PROOF')
 local proof={source='NATIVE_CURRENT_SESSION_RECHECK',
  actorId=s.actorId,targetActorId=s.targetActorId,
  snapshotId=s.snapshotId,tick=s.tick,roundEpoch=7,
  selectedWeaponRaw=obs.selectedWeaponRaw,
  selectedAbilityRaw=obs.selectedAbilityRaw,
  sameAreaHostileTargetVerified=true,
  equipmentIdentityStableVerified=true,
  nativeAlternateAprThac0Verified=true,
  targetImmunityAndEffectsVerified=true,
  classKitProficiencyAmmoVerified=true,
  manualOrdersAbsentVerified=true,
  epsProtectedActionsAbsentVerified=true,
  safeRoundBoundaryVerified=true,
  existingR29V6ActionOwnerAbsentVerified=true,
  currentUniqueItemInstanceVerified=true,
  emptyPermittedDestinationVerified=true,
  itemUsabilityAndChargesVerified=true}
 return stage,obs,s,proof
end
test('boundary_zero_queue_active_attack_105_defers',function()
 local d,r,s,p=boundary_fixture()
 assert(r.queuedActionsRaw==0 and r.actionRaw==105)
 local x=M.reviewPendingAtBoundary(d,r,s,p)
 assert(x.status=='DEFER_BOUNDARY_ACTIVE_ENGINE_ACTION')
 contract(x)
end)
test('boundary_weapon_switch_92_and_attack_134_never_interrupt',function()
 for _,a in ipairs({92,134}) do
  local d,r,s,p=boundary_fixture();r.actionRaw=a
  local x=M.reviewPendingAtBoundary(d,r,s,p)
  assert(x.status=='DEFER_BOUNDARY_ACTIVE_ENGINE_ACTION')
  contract(x)
 end
end)
test('boundary_known_queued_eps_attack_defers',function()
 local d,r,s,p=boundary_fixture();r.queuedActionsRaw=2;r.actionRaw=0
 local x=M.reviewPendingAtBoundary(d,r,s,p)
 assert(x.status=='DEFER_BOUNDARY_NONEMPTY_ENGINE_QUEUE')
 contract(x)
end)
test('boundary_actor_or_target_stale_fails_closed',function()
 local d,r,s,p=boundary_fixture();r.actionRaw=0;p.targetActorId=p.targetActorId+1
 local x=M.reviewPendingAtBoundary(d,r,s,p)
 assert(x.status=='HOLD_BOUNDARY_CURRENT_SESSION_IDENTITY_UNPROVEN')
 contract(x)
 local d2,r2,s2,p2=boundary_fixture();r2.actionRaw=0;s2.actorId=999
 local y=M.reviewPendingAtBoundary(d2,r2,s2,p2)
 assert(y.status=='HOLD_BOUNDARY_ACTOR_TARGET_OR_DECISION_DRIFT')
 contract(y)
end)
test('boundary_unknown_counterfactual_apr_does_not_arm',function()
 local d,r,s,p=boundary_fixture();r.actionRaw=0
 p.nativeAlternateAprThac0Verified=false
 local x=M.reviewPendingAtBoundary(d,r,s,p)
 assert(x.status=='HOLD_BOUNDARY_ALTERNATIVE_EFFECTIVE_STATS_UNPROVEN')
 contract(x)
end)
test('boundary_manual_eps_or_existing_R29_V6_owner_unproven',function()
 local d,r,s,p=boundary_fixture();r.actionRaw=0
 p.epsProtectedActionsAbsentVerified=false
 local x=M.reviewPendingAtBoundary(d,r,s,p)
 assert(x.status=='HOLD_BOUNDARY_MANUAL_EPS_ROUND_OR_EXISTING_SWITCH')
 contract(x)
 p.epsProtectedActionsAbsentVerified=true
 p.existingR29V6ActionOwnerAbsentVerified=false
 local y=M.reviewPendingAtBoundary(d,r,s,p)
 assert(y.status=='HOLD_BOUNDARY_MANUAL_EPS_ROUND_OR_EXISTING_SWITCH')
 contract(y)
end)
test('boundary_backpack_requires_native_instance_and_empty_slot',function()
 local d,r,s,p=boundary_fixture(nil,'backpack');r.actionRaw=0
 p.currentUniqueItemInstanceVerified=false
 local x=M.reviewPendingAtBoundary(d,r,s,p)
 assert(x.status=='HOLD_BOUNDARY_ITEM_INSTANCE_OR_DESTINATION_UNPROVEN')
 contract(x)
 p.currentUniqueItemInstanceVerified=true
 p.emptyPermittedDestinationVerified=false
 local y=M.reviewPendingAtBoundary(d,r,s,p)
 assert(y.status=='HOLD_BOUNDARY_ITEM_INSTANCE_OR_DESTINATION_UNPROVEN')
 contract(y)
end)
test('boundary_avoids_repeat_per_actor_in_same_round',function()
 local d,r,s,p=boundary_fixture();r.actionRaw=0
 local x=M.reviewPendingAtBoundary(d,r,s,p,{actorId=s.actorId,roundEpoch=7})
 assert(x.status=='DEFER_BOUNDARY_SAME_ACTOR_ROUND_NO_OSCILLATION')
 contract(x)
end)
test('boundary_generic_two_actor_source_only_strict_native_recheck',function()
 for _,id in ipairs({123,777}) do
  for _,op in ipairs({'ready','backpack'}) do
   local d,r,s,p=boundary_fixture(id,op);r.actionRaw=0
   local x=M.reviewPendingAtBoundary(d,r,s,p)
   assert(x.status=='STAGED_STRICT_NATIVE_R39_RECHECK_REQUIRED_NO_DISPATCH')
   assert(x.actorId==id and x.pendingWeaponChange.actorId==id)
   assert(x.nativeR39FinalRecheckStillRequired==true)
   assert(x.independentEngineEvidenceAuthenticated==false)
   contract(x)
  end
 end
end)
test('boundary_forged_dispatch_permission_never_passes',function()
 local d,r,s,p=boundary_fixture();r.actionRaw=0
 d.dispatchAuthorized=true
 local x=M.reviewPendingAtBoundary(d,r,s,p)
 assert(x.status=='HOLD_BOUNDARY_SOURCE_CONTRACT_INCOMPLETE')
 contract(x)
end)


-- R39 alternative: built-in EEex 1.1.7 dynamic queued-response API.
-- Tests never invoke it. The proposed string is NOT permission to act.
local function queued_fixture(actor,op)
 local d,r,s,p=boundary_fixture(actor,op);r.actionRaw=0
 local x=M.reviewPendingAtBoundary(d,r,s,p)
 assert(x.status=='STAGED_STRICT_NATIVE_R39_RECHECK_REQUIRED_NO_DISPATCH')
 contract(x)
 return x
end
test('queue_response_universal_two_actors_both_weapon_operations',function()
 for _,id in ipairs({123,777}) do
  local ready=M.composeUniversalQueuedActionCandidate(queued_fixture(id,'ready'))
  assert(ready.status=='SOURCE_ONLY_UNIVERSAL_QUEUED_RESPONSE_PREVIEW')
  assert(ready.expectedActorId==id and ready.expectedTargetActorId~=id)
  assert(ready.responseStringPreview=='SelectWeaponAbility(SLOT_WEAPON1,0)')
  assert(ready.actualGameActionsQueued==0 and ready.queuedNotInstant)
  assert(ready.nativeParserExecuted==false and
    ready.requiresIndependentFinalNativeR39Proof==true)
  contract(ready)
  local equip=M.composeUniversalQueuedActionCandidate(queued_fixture(id,'backpack'))
  assert(equip.status=='SOURCE_ONLY_UNIVERSAL_QUEUED_RESPONSE_PREVIEW')
  assert(equip.expectedActorId==id and equip.expectedSourceSlot==18)
  assert(equip.responseStringPreview=='XEquipItem("HAMM01",Myself,SLOT_WEAPON1,EQUIP)')
  assert(equip.actualGameActionsQueued==0 and
    equip.nativeApiAvailableInUserEETVerified==false)
  contract(equip)
 end
end)
test('queue_response_only_whitelisted_quickslot_coordinates',function()
 for i=0,3 do
  local x=queued_fixture();x.pendingWeaponChange.targetSlot=i
  local p=M.composeUniversalQueuedActionCandidate(x)
  assert(p.responseStringPreview=='SelectWeaponAbility(SLOT_WEAPON'..i..',0)')
  contract(p)
 end
 for i=35,38 do
  local x=queued_fixture(nil,'backpack');x.pendingWeaponChange.targetSlot=i
  local p=M.composeUniversalQueuedActionCandidate(x)
  assert(p.responseStringPreview=='XEquipItem("HAMM01",Myself,SLOT_WEAPON'..
        (i-35)..',EQUIP)')
  contract(p)
 end
end)
test('queue_response_does_not_translate_backpack_slot_as_quickslot',function()
 local x=queued_fixture(nil,'backpack')
 x.pendingWeaponChange.targetSlot=18
 local p=M.composeUniversalQueuedActionCandidate(x)
 assert(p.status=='HOLD_UNIVERSAL_QUEUE_BACKPACK_OR_RESREF_INVALID')
 contract(p)
end)
test('queue_response_rejects_stale_actor_and_target',function()
 local x=queued_fixture();x.pendingWeaponChange.actorId=456
 local p=M.composeUniversalQueuedActionCandidate(x)
 assert(p.status=='HOLD_UNIVERSAL_QUEUE_ACTOR_TARGET_SESSION_MISMATCH')
 contract(p)
 local y=queued_fixture();y.targetActorId=y.targetActorId+1
 local q=M.composeUniversalQueuedActionCandidate(y)
 assert(q.status=='HOLD_UNIVERSAL_QUEUE_ACTOR_TARGET_SESSION_MISMATCH')
 contract(q)
end)
test('queue_response_rejects_backpack_resref_injection',function()
 for _,v in ipairs({'HAMM01") Stop()', 'HAMM01;Stop()', '', 'HAMM01/S'}) do
  local x=queued_fixture(nil,'backpack')
  x.pendingWeaponChange.weaponIdOrResref=v
  local p=M.composeUniversalQueuedActionCandidate(x)
  assert(p.status=='HOLD_UNIVERSAL_QUEUE_BACKPACK_OR_RESREF_INVALID')
  contract(p)
 end
end)
test('queue_response_does_not_turn_pending_or_fake_permissions_into_actions',function()
 local d,r,s,p=boundary_fixture()
 local pending=M.planBattleDecision({status='PREFER_ALREADY_EQUIPPED_QUICKSLOT_NO_INVENTORY_MOVE',
  readOnly=true,sourceOnly=true,executable=false,dispatchAuthorized=false,
  inventoryMoveAuthorized=false,suggestedQuickslotIndex=1,
  bestEquippedWeaponId='SWORD',bestEquippedResref='SW1H04'},r,s)
 local x=M.composeUniversalQueuedActionCandidate(pending)
 assert(x.status=='HOLD_UNIVERSAL_QUEUE_RESPONSE_NOT_STAGED')
 contract(x)
 local y=queued_fixture();y.independentEngineEvidenceAuthenticated=true
 local z=M.composeUniversalQueuedActionCandidate(y)
 assert(z.status=='HOLD_UNIVERSAL_QUEUE_RESPONSE_NOT_STAGED')
 contract(z)
end)
test('queue_response_no_execute_on_active_round_or_eps_queue',function()
 local d,r,s,p=boundary_fixture()
 r.actionRaw=105
 local staged=M.reviewPendingAtBoundary(d,r,s,p)
 local x=M.composeUniversalQueuedActionCandidate(staged)
 assert(x.status=='HOLD_UNIVERSAL_QUEUE_RESPONSE_NOT_STAGED')
 contract(x)
 r.actionRaw=0;r.queuedActionsRaw=3
 local another=M.reviewPendingAtBoundary(d,r,s,p)
 local y=M.composeUniversalQueuedActionCandidate(another)
 assert(y.status=='HOLD_UNIVERSAL_QUEUE_RESPONSE_NOT_STAGED')
 contract(y)
end)
test('queue_response_source_never_calls_any_eeex_action_or_game_writer',function()
 local source=assert(io.open('BGXAI/BUILD/WEAPON_INVENTORY_PRIORITY_V4_20261126/BGXAI_BACKPACK16_PRIORITY_RO_V4.lua','rb')):read('*a')
 assert(not source:match('EEex_Action_QueueResponseStringOnAIBase%s*%('))
 assert(not source:match('EEex_Action_ExecuteResponseStringOnAIBaseInstantly%s*%('))
 assert(not source:match('XEquipItem%s*%('))
 assert(not source:match('SelectWeaponAbility%s*%('))
 assert(not source:match('ClearActions%s*%('))
end)


-- Delayed 105->idle transition: the old V4 required p.tick==scene.tick,
-- which made any later action time impossible. Fresh target/item ranking
-- is now mandatory, and a change of selected weapon invalidates the plan.
local function delayed_fixture(op)
 local d,r,s,p=boundary_fixture(123,op);r.actionRaw=0
 s.tick=s.tick+1
 s.snapshotId='EET-run-1-next'
 p.tick=s.tick;p.snapshotId=s.snapshotId
 p.originalSnapshotId=d.pendingWeaponChange.snapshotId
 p.decisionReevaluatedAtBoundary=true
 p.sameWinningWeaponAndTargetVerified=true
 p.currentEffectAndInventoryFingerprintMatched=true
 return d,r,s,p
end
test('boundary_delayed_tick_reranked_new_snapshot',function()
 for _,op in ipairs({'ready','backpack'}) do
  local d,r,s,p=delayed_fixture(op)
  local x=M.reviewPendingAtBoundary(d,r,s,p)
  assert(x.status=='STAGED_STRICT_NATIVE_R39_RECHECK_REQUIRED_NO_DISPATCH')
  assert(x.boundaryTick==101 and x.boundarySnapshotId=='EET-run-1-next')
  assert(x.decisionReevaluationRequired==true)
  local queue=M.composeUniversalQueuedActionCandidate(x)
  assert(queue.status=='SOURCE_ONLY_UNIVERSAL_QUEUED_RESPONSE_PREVIEW')
  assert(queue.deferredDecisionReevaluated==true)
  assert(queue.expectedBoundaryTick==101 and
    queue.expectedBoundarySnapshotId=='EET-run-1-next')
  contract(x);contract(queue)
 end
end)
test('boundary_delayed_tick_without_fresh_decision_holds',function()
 local d,r,s,p=delayed_fixture('ready')
 for _,key in ipairs({'originalSnapshotId','decisionReevaluatedAtBoundary',
  'sameWinningWeaponAndTargetVerified',
  'currentEffectAndInventoryFingerprintMatched'}) do
  local saved=p[key];p[key]=nil
  local x=M.reviewPendingAtBoundary(d,r,s,p)
  assert(x.status=='HOLD_BOUNDARY_LATER_SCENE_NEEDS_FRESH_RANKING')
  contract(x);p[key]=saved
 end
end)
test('boundary_delayed_tick_cannot_forge_same_old_snapshot',function()
 local d,r,s,p=delayed_fixture()
 p.originalSnapshotId='OTHER-SESSION'
 local x=M.reviewPendingAtBoundary(d,r,s,p)
 assert(x.status=='HOLD_BOUNDARY_LATER_SCENE_NEEDS_FRESH_RANKING')
 contract(x)
end)
test('boundary_backward_time_or_fake_proof_tick_holds',function()
 local d,r,s,p=delayed_fixture()
 s.tick=d.pendingWeaponChange.tick-1
 local x=M.reviewPendingAtBoundary(d,r,s,p)
 assert(x.status=='HOLD_BOUNDARY_ACTOR_TARGET_OR_DECISION_DRIFT')
 contract(x)
 local d2,r2,s2,p2=delayed_fixture()
 p2.tick=p2.tick+1
 local y=M.reviewPendingAtBoundary(d2,r2,s2,p2)
 assert(y.status=='HOLD_BOUNDARY_CURRENT_SESSION_IDENTITY_UNPROVEN')
 contract(y)
end)
test('boundary_selected_weapon_or_ability_drift_invalidates_plan',function()
 local d,r,s,p=delayed_fixture()
 r.selectedWeaponRaw=r.selectedWeaponRaw+1
 p.selectedWeaponRaw=r.selectedWeaponRaw
 local x=M.reviewPendingAtBoundary(d,r,s,p)
 assert(x.status=='HOLD_BOUNDARY_SELECTED_WEAPON_DRIFT')
 contract(x)
 local d2,r2,s2,p2=delayed_fixture()
 r2.selectedAbilityRaw=r2.selectedAbilityRaw+1
 p2.selectedAbilityRaw=r2.selectedAbilityRaw
 local y=M.reviewPendingAtBoundary(d2,r2,s2,p2)
 assert(y.status=='HOLD_BOUNDARY_SELECTED_WEAPON_DRIFT')
 contract(y)
end)
test('boundary_delayed_changed_enemy_rejected_even_if_reranked_claimed',function()
 local d,r,s,p=delayed_fixture()
 s.targetActorId=s.targetActorId+1
 local x=M.reviewPendingAtBoundary(d,r,s,p)
 assert(x.status=='HOLD_BOUNDARY_ACTOR_TARGET_OR_DECISION_DRIFT')
 contract(x)
end)
test('queue_response_rejects_forged_time_and_boundary_flags',function()
 local d,r,s,p=delayed_fixture()
 local x=M.reviewPendingAtBoundary(d,r,s,p)
 assert(x.status=='STAGED_STRICT_NATIVE_R39_RECHECK_REQUIRED_NO_DISPATCH')
 x.boundaryTick=d.pendingWeaponChange.tick-1
 local a=M.composeUniversalQueuedActionCandidate(x)
 assert(a.status=='HOLD_UNIVERSAL_QUEUE_ACTOR_TARGET_SESSION_MISMATCH')
 contract(a)
 local d2,r2,s2,p2=delayed_fixture()
 local y=M.reviewPendingAtBoundary(d2,r2,s2,p2)
 y.decisionReevaluationRequired=false
 local b=M.composeUniversalQueuedActionCandidate(y)
 assert(b.status=='HOLD_UNIVERSAL_QUEUE_ACTOR_TARGET_SESSION_MISMATCH')
 contract(b)
end)
test('boundary_zero_tick_same_context_legacy_still_sourceonly',function()
 local d,r,s,p=boundary_fixture();r.actionRaw=0
 local x=M.reviewPendingAtBoundary(d,r,s,p)
 assert(x.status=='STAGED_STRICT_NATIVE_R39_RECHECK_REQUIRED_NO_DISPATCH')
 assert(x.decisionReevaluationRequired==false and
   x.boundarySnapshotId==d.pendingWeaponChange.snapshotId)
 contract(x)
end)


local function fresh_model_decision(op,weapon)
 local d,r,s,p=boundary_fixture(123,op)
 r.actionRaw=0
 s.tick=s.tick+2
 s.snapshotId='EET-run-1-after-action'
 p.tick=s.tick
 p.snapshotId=s.snapshotId
 p.currentEffectAndInventoryFingerprintMatched=true
 local advice
 if op=='backpack' then
  advice={status='ADVISE_BACKPACK16_TO_EMPTY_QUICKSLOT_DRYRUN_ONLY',
   readOnly=true,sourceOnly=true,executable=false,
   dispatchAuthorized=false,inventoryMoveAuthorized=false,
   sourceSlot=18,targetSlot=36,candidateResref=weapon or 'HAMM01',
   topLevelResrefOccurrences=1,topLevelItemMappingComplete=true}
 else
  advice={status='PREFER_ALREADY_EQUIPPED_QUICKSLOT_NO_INVENTORY_MOVE',
   readOnly=true,sourceOnly=true,executable=false,
   dispatchAuthorized=false,inventoryMoveAuthorized=false,
   suggestedQuickslotIndex=1,bestEquippedWeaponId=weapon or 'SWORD',bestEquippedResref='SW1H04'}
 end
 local fresh=M.planBattleDecision(advice,r,s)
 assert(fresh.pendingWeaponChange and fresh.pendingWeaponChange.tick==s.tick)
 return d,fresh,r,s,p
end
test('replanned_real_two_v4_decisions_match_and_stage_only',function()
 for _,op in ipairs({'ready','backpack'}) do
  local d,f,r,s,p=fresh_model_decision(op)
  p.decisionReevaluatedAtBoundary=false
  p.sameWinningWeaponAndTargetVerified=false
  p.originalSnapshotId='BAD-FORGED-ORIGINAL'
  local x=M.reviewReplannedPending(d,f,r,s,p)
  assert(x.status=='STAGED_STRICT_NATIVE_R39_RECHECK_REQUIRED_NO_DISPATCH')
  assert(x.freshModelDecisionCompared==true)
  assert(x.freshDecisionTick==s.tick and x.freshDecisionSnapshotId==s.snapshotId)
  local q=M.composeUniversalQueuedActionCandidate(x)
  assert(q.status=='SOURCE_ONLY_UNIVERSAL_QUEUED_RESPONSE_PREVIEW')
  assert(q.actualGameActionsQueued==0 and q.nativeParserExecuted==false)
  contract(x);contract(q)
 end
end)
test('replanned_changed_best_weapon_keeps_action_not_stale_switch',function()
 for _,op in ipairs({'ready','backpack'}) do
  local d,f,r,s,p=fresh_model_decision(op,'AXE01')
  local x=M.reviewReplannedPending(d,f,r,s,p)
  assert(x.status=='KEEP_CURRENT_REPLAN_CHANGED_PREFERRED_WEAPON')
  assert(M.composeUniversalQueuedActionCandidate(x).status==
   'HOLD_UNIVERSAL_QUEUE_RESPONSE_NOT_STAGED')
  contract(x)
 end
end)
test('replanned_changed_target_or_actor_not_transferable',function()
 local d,f,r,s,p=fresh_model_decision('ready')
 f.pendingWeaponChange.targetActorId=f.pendingWeaponChange.targetActorId+1
 local x=M.reviewReplannedPending(d,f,r,s,p)
 assert(x.status=='HOLD_REPLAN_ACTOR_TARGET_CONTEXT_OR_WEAPON_DRIFT')
 contract(x)
 local d2,f2,r2,s2,p2=fresh_model_decision('ready')
 f2.pendingWeaponChange.actorId=777
 local y=M.reviewReplannedPending(d2,f2,r2,s2,p2)
 assert(y.status=='HOLD_REPLAN_ACTOR_TARGET_CONTEXT_OR_WEAPON_DRIFT')
 contract(y)
end)
test('replanned_no_effect_fingerprint_proof_still_holds',function()
 local d,f,r,s,p=fresh_model_decision('ready')
 p.currentEffectAndInventoryFingerprintMatched=false
 local x=M.reviewReplannedPending(d,f,r,s,p)
 assert(x.status=='HOLD_BOUNDARY_LATER_SCENE_NEEDS_FRESH_RANKING')
 contract(x)
end)
test('replanned_selected_slot_changed_cannot_reuse_old_preference',function()
 local d,f,r,s,p=fresh_model_decision('ready')
 f.pendingWeaponChange.selectedWeaponAtDecisionRaw=36
 local x=M.reviewReplannedPending(d,f,r,s,p)
 assert(x.status=='HOLD_REPLAN_ACTOR_TARGET_CONTEXT_OR_WEAPON_DRIFT')
 contract(x)
end)
test('replanned_genuine_queued_attack_defers_without_queue_write',function()
 local d,f,r,s,p=fresh_model_decision('ready')
 r.queuedActionsRaw=2
 local x=M.reviewReplannedPending(d,f,r,s,p)
 assert(x.status=='DEFER_BOUNDARY_NONEMPTY_ENGINE_QUEUE')
 assert(x.ordersSent==0)
 contract(x)
end)


-- The engine BCS EEex_LuaTrigger_Object is independent of the older R37
-- started-action callback. Test the real existing R35 selected-stats module;
-- no EEex native functions, installer or game writes are invoked.
local R35=dofile('BGXAI/BUILD/R35_NATURAL_SELECTED_APR_RO_20261126/BGXAI_R35_SELECTED_ENGINE_STATS_RO.lua')
local function native_idle_fixture(actor)
 local x={m_id=actor or 123,m_curAction={m_actionID=0},
  m_queuedActions={m_nCount=0},m_equipment={
   m_selectedWeapon=35,m_selectedWeaponAbility=0},
  m_bInActionExecution=0,m_bNoInterrupt=0,
  m_bAllowEffectListCall=1}
 local reader=function(sprite)
  return {m_nNumberOfAttacks=7,m_nTHAC0=20} end
 return x,reader
end
test('luatrigger_raw_idle_generic_actor_real_R35',function()
 for _,id in ipairs({123,777}) do
  local sprite,read=native_idle_fixture(id)
  local r=M.observeNativeLuaTriggerIdle(sprite,id,R35,read)
  assert(r.status=='OBSERVED_NATIVE_TRIGGER_RAW_IDLE_NO_ROUND_PROOF')
  assert(r.observedActorId==id and r.observedActionRaw==0 and
   r.observedQueuedActionsRaw==0 and r.observedSelectedWeaponRaw==35 and
   r.observedSelectedAPRKeyRaw==7 and r.observedSelectedTHAC0Raw==20)
  assert(r.safeRoundBoundaryVerified==false and
   r.manualEpsOriginVerified==false and
   r.alternateEffectiveAPRVerified==false and
   r.nativeLuaTriggerRealGameVerified==false and
   r.independentEngineEvidenceAuthenticated==false)
  contract(r)
 end
end)
test('luatrigger_raw_idle_active_attack_and_switch_defer_before_stats',function()
 for _,action in ipairs({105,92,134,31,149}) do
  local sprite,reader=native_idle_fixture()
  sprite.m_curAction.m_actionID=action
  local called=false
  local r=M.observeNativeLuaTriggerIdle(sprite,123,R35,function(...)
   called=true;return reader(...) end)
  assert(r.status=='DEFER_NATIVE_TRIGGER_ACTION_OR_INTERRUPT_LOCK')
  assert(r.activeActionRaw==action and not called);contract(r)
 end
end)
test('luatrigger_raw_idle_nonempty_eps_queue_defers',function()
 local sprite,reader=native_idle_fixture()
 sprite.m_queuedActions.m_nCount=2
 local r=M.observeNativeLuaTriggerIdle(sprite,123,R35,reader)
 assert(r.status=='DEFER_NATIVE_TRIGGER_NONEMPTY_QUEUE')
 assert(r.knownQueuedActions==2);contract(r)
end)
test('luatrigger_raw_idle_execution_and_nointerrupt_flags_defer',function()
 for _,flag in ipairs({'m_bInActionExecution','m_bNoInterrupt'}) do
  local sprite,reader=native_idle_fixture()
  sprite[flag]=1
  local r=M.observeNativeLuaTriggerIdle(sprite,123,R35,reader)
  assert(r.status=='DEFER_NATIVE_TRIGGER_ACTION_OR_INTERRUPT_LOCK')
  contract(r)
 end
end)
test('luatrigger_raw_idle_invalid_or_different_actor_holds',function()
 local sprite,reader=native_idle_fixture()
 for _,id in ipairs({0,-1,123.5,777}) do
  local r=M.observeNativeLuaTriggerIdle(sprite,id,R35,reader)
  assert(r.status=='HOLD_NATIVE_TRIGGER_ACTOR_OR_R35_ADAPTER_MISSING' or
   r.status=='HOLD_NATIVE_TRIGGER_RAW_ACTION_CONTEXT_UNAVAILABLE')
  contract(r)
 end
 local r=M.observeNativeLuaTriggerIdle(sprite,123,nil,reader)
 assert(r.status=='HOLD_NATIVE_TRIGGER_ACTOR_OR_R35_ADAPTER_MISSING')
 contract(r)
end)
test('luatrigger_raw_idle_unknown_queue_flags_are_not_treated_as_zero',function()
 for _,k in ipairs({'m_curAction','m_queuedActions','m_equipment',
  'm_bInActionExecution','m_bNoInterrupt'}) do
  local sprite,reader=native_idle_fixture()
  sprite[k]=nil
  local r=M.observeNativeLuaTriggerIdle(sprite,123,R35,reader)
  assert(r.status=='HOLD_NATIVE_TRIGGER_RAW_ACTION_CONTEXT_UNAVAILABLE')
  contract(r)
 end
end)
test('luatrigger_raw_idle_detects_double_read_weapon_drift',function()
 local sprite,reader=native_idle_fixture()
 local reads=0
 sprite.m_equipment=setmetatable({m_selectedWeaponAbility=0},{
  __index=function(_,key)
   if key=='m_selectedWeapon' then
    reads=reads+1;return reads==1 and 35 or 36 end
  end})
 local r=M.observeNativeLuaTriggerIdle(sprite,123,R35,reader)
 assert(r.status=='HOLD_NATIVE_TRIGGER_ACTION_OR_EQUIPMENT_DRIFT')
 contract(r)
end)
test('luatrigger_raw_idle_real_R35_rejects_effect_recalculation',function()
 local sprite,reader=native_idle_fixture()
 sprite.m_bAllowEffectListCall=0
 local r=M.observeNativeLuaTriggerIdle(sprite,123,R35,reader)
 assert(r.status=='HOLD_NATIVE_TRIGGER_R35_SELECTED_STATS_NOT_MATCHED')
 contract(r)
end)
test('luatrigger_raw_idle_native_state_changed_during_R35_stats',function()
 local sprite,_=native_idle_fixture()
 local calls=0
 local reader=function()
  calls=calls+1
  if calls==2 then sprite.m_queuedActions.m_nCount=1 end
  return {m_nNumberOfAttacks=7,m_nTHAC0=20} end
 local r=M.observeNativeLuaTriggerIdle(sprite,123,R35,reader)
 assert(r.status=='HOLD_NATIVE_TRIGGER_CHANGED_DURING_SELECTED_STATS')
 contract(r)
end)
test('luatrigger_raw_idle_fake_selected_stats_schema_cannot_pass',function()
 local sprite,reader=native_idle_fixture()
 local mock={observe=function()return {
   schema='FAKE',status='SELECTED_APR_THAC0_DOUBLE_READ_STABLE_PASSIVE',
   readOnly=true,ordersSent=0,dispatchAuthorized=false,actorRaw=123,
   selectedSlotRaw=35,selectedAbilityRaw=0,
   selectedAPRKeyRaw=7,selectedTHAC0Raw=20}end}
 local r=M.observeNativeLuaTriggerIdle(sprite,123,mock,reader)
 assert(r.status=='HOLD_NATIVE_TRIGGER_R35_SELECTED_STATS_NOT_MATCHED')
 contract(r)
end)
test('native_luatrigger_idle_compare_two_model_decisions_never_dispatches',function()
 local d,f,r,s,p=fresh_model_decision('ready')
 local sprite,reader=native_idle_fixture()
 sprite.m_equipment.m_selectedWeapon=d.pendingWeaponChange.selectedWeaponAtDecisionRaw
 sprite.m_equipment.m_selectedWeaponAbility=d.pendingWeaponChange.selectedAbilityAtDecisionRaw
 local raw=M.observeNativeLuaTriggerIdle(sprite,123,R35,reader)
 assert(raw.status=='OBSERVED_NATIVE_TRIGGER_RAW_IDLE_NO_ROUND_PROOF')
 local x=M.reviewReplannedAtNativeIdle(d,f,raw,s)
 assert(x.status=='STAGE_NATIVE_IDLE_RERANK_MATCHED_PENDING_ENGINE_PROOFS')
 assert(x.nativeRawIdleObservedButRoundUnproven==true and
   x.independentGameEngineProofStillNeeded==true)
 contract(x)
end)
test('native_luatrigger_idle_replan_new_winner_or_target_holds',function()
 local d,f,r,s,p=fresh_model_decision('ready','AXE01')
 local sprite,reader=native_idle_fixture()
 sprite.m_equipment.m_selectedWeapon=d.pendingWeaponChange.selectedWeaponAtDecisionRaw
 sprite.m_equipment.m_selectedWeaponAbility=d.pendingWeaponChange.selectedAbilityAtDecisionRaw
 local raw=M.observeNativeLuaTriggerIdle(sprite,123,R35,reader)
 local x=M.reviewReplannedAtNativeIdle(d,f,raw,s)
 assert(x.status=='KEEP_CURRENT_NATIVE_IDLE_REPLAN_WINNER_CHANGED')
 contract(x)
 local d2,f2,r2,s2,p2=fresh_model_decision('ready')
 f2.pendingWeaponChange.targetActorId=f2.pendingWeaponChange.targetActorId+1
 local y=M.reviewReplannedAtNativeIdle(d2,f2,raw,s2)
 assert(y.status=='HOLD_NATIVE_IDLE_REPLAN_ACTOR_TARGET_OR_CURRENT_WEAPON')
 contract(y)
end)
test('native_luatrigger_idle_missing_or_forged_proofs_never_stage',function()
 local d,f,r,s,p=fresh_model_decision('ready')
 local sprite,reader=native_idle_fixture()
 sprite.m_equipment.m_selectedWeapon=d.pendingWeaponChange.selectedWeaponAtDecisionRaw
 sprite.m_equipment.m_selectedWeaponAbility=d.pendingWeaponChange.selectedAbilityAtDecisionRaw
 local raw=M.observeNativeLuaTriggerIdle(sprite,123,R35,reader)
 raw.safeRoundBoundaryVerified=true
 local x=M.reviewReplannedAtNativeIdle(d,f,raw,s)
 assert(x.status=='HOLD_NATIVE_IDLE_REPLAN_SOURCE_CONTRACT')
 contract(x)
 local y=M.reviewReplannedAtNativeIdle(d,f,{},s)
 assert(y.status=='HOLD_NATIVE_IDLE_REPLAN_SOURCE_CONTRACT')
 contract(y)
end)


test('native_luatrigger_global_binding_exact_actor_sourceonly',function()
 local prior=rawget(_G,'EEex_LuaTrigger_Object')
 local ok,err=pcall(function()
  local sprite,reader=native_idle_fixture(777)
  rawset(_G,'EEex_LuaTrigger_Object',sprite)
  local x=M.observeExistingLuaTriggerBinding(777,R35,reader)
  assert(x.status=='OBSERVED_NATIVE_TRIGGER_RAW_IDLE_NO_ROUND_PROOF')
  assert(x.observedActorId==777 and x.triedExistingEEexLuaTriggerBinding)
  assert(x.luaTriggerGlobalRawActorPresent==true and
    x.manualEpsOriginVerified==false and x.safeRoundBoundaryVerified==false)
  contract(x)
 end)
 rawset(_G,'EEex_LuaTrigger_Object',prior)
 assert(ok,tostring(err))
end)
test('native_luatrigger_global_binding_missing_or_wrong_actor_fails_closed',function()
 local prior=rawget(_G,'EEex_LuaTrigger_Object')
 local ok,err=pcall(function()
  rawset(_G,'EEex_LuaTrigger_Object',nil)
  local sprite,reader=native_idle_fixture(777)
  local empty=M.observeExistingLuaTriggerBinding(777,R35,reader)
  assert(empty.status=='HOLD_EEEX_LUATRIGGER_CONTEXT_UNAVAILABLE')
  contract(empty)
  rawset(_G,'EEex_LuaTrigger_Object',sprite)
  local wrong=M.observeExistingLuaTriggerBinding(123,R35,reader)
  assert(wrong.status=='HOLD_NATIVE_TRIGGER_RAW_ACTION_CONTEXT_UNAVAILABLE')
  assert(wrong.dispatchAuthorized==false and wrong.ordersSent==0)
  contract(wrong)
 end)
 rawset(_G,'EEex_LuaTrigger_Object',prior)
 assert(ok,tostring(err))
end)
test('native_luatrigger_global_binding_active_round_never_dispatches',function()
 local prior=rawget(_G,'EEex_LuaTrigger_Object')
 local ok,err=pcall(function()
  local sprite,reader=native_idle_fixture()
  sprite.m_curAction.m_actionID=105
  rawset(_G,'EEex_LuaTrigger_Object',sprite)
  local busy=M.observeExistingLuaTriggerBinding(123,R35,reader)
  assert(busy.status=='DEFER_NATIVE_TRIGGER_ACTION_OR_INTERRUPT_LOCK')
  assert(busy.dispatchAuthorized==false and busy.ordersSent==0)
  contract(busy)
 end)
 rawset(_G,'EEex_LuaTrigger_Object',prior)
 assert(ok,tostring(err))
end)


test('ready_model_id_must_bind_real_inventory_resref',function()
 local d,r,s,p=boundary_fixture();r.actionRaw=0
 local a={status='PREFER_ALREADY_EQUIPPED_QUICKSLOT_NO_INVENTORY_MOVE',
  readOnly=true,sourceOnly=true,executable=false,dispatchAuthorized=false,
  inventoryMoveAuthorized=false,suggestedQuickslotIndex=1,
  bestEquippedWeaponId='SWORD'}
 local hold=M.planBattleDecision(a,r,s)
 assert(hold.status=='HOLD_READY_WEAPON_INTENT_INVALID')
 contract(hold)
 a.bestEquippedResref='SW1H04'
 local ok=M.planBattleDecision(a,r,s)
 assert(ok.pendingWeaponChange.modelWeaponId=='SWORD')
 assert(ok.pendingWeaponChange.weaponIdOrResref=='SW1H04')
 contract(ok)
end)
test('ready_replan_same_resref_but_other_model_is_stale',function()
 local d,f,r,s,p=fresh_model_decision('ready','AXE01')
 local x=M.reviewReplannedPending(d,f,r,s,p)
 assert(x.status=='KEEP_CURRENT_REPLAN_CHANGED_PREFERRED_WEAPON')
 assert(M.composeUniversalQueuedActionCandidate(x).dispatchAuthorized==false)
 contract(x)
end)
test('legitimate_mod_resref_with_hash_allowed_but_injection_denied',function()
 local d,r,s,p=boundary_fixture(nil,'backpack');r.actionRaw=0
 for _,name in ipairs({'C#GREY','C#GR-01'}) do
  d.pendingWeaponChange.weaponIdOrResref=name
  local reviewed=M.reviewPendingAtBoundary(d,r,s,p)
  assert(reviewed.status=='STAGED_STRICT_NATIVE_R39_RECHECK_REQUIRED_NO_DISPATCH')
  local preview=M.composeUniversalQueuedActionCandidate(reviewed)
  assert(preview.responseStringPreview==
     'XEquipItem("'..name..'",Myself,SLOT_WEAPON1,EQUIP)')
  contract(preview)
 end
 d.pendingWeaponChange.weaponIdOrResref='C#GREY")Stop()'
 local forbidden=M.reviewPendingAtBoundary(d,r,s,p)
 assert(forbidden.status=='HOLD_BOUNDARY_WEAPON_OPERATION_INVALID')
 contract(forbidden)
end)
test('V3_V4_ready_score_preserves_actual_slot_resref',function()
 local b,q,o,s,c,vm=v3v4()
 equipped_sword(b,q,o,s,c,vm,4,3,10)
 local p=stable(b,q,o,s,c,vm)
 assert(p.status=='PREFER_ALREADY_EQUIPPED_QUICKSLOT_NO_INVENTORY_MOVE')
 assert(p.bestEquippedWeaponId=='SWORD')
 assert(p.bestEquippedResref=='SW1H04')
 contract(p)
end)


local function native_item(name,uses)
 return {cResRef={get=function()return name end},m_flags=1,
  m_useCount1=uses or 0,m_useCount2=0,m_useCount3=0}
end
local function physical_fixture(op)
 local preview=M.composeUniversalQueuedActionCandidate(queued_fixture(123,op))
 assert(preview.status=='SOURCE_ONLY_UNIVERSAL_QUEUED_RESPONSE_PREVIEW')
 local sprite,reader=native_idle_fixture(123)
 sprite.m_equipment.m_selectedWeapon=preview.expectedSelectedWeaponRaw
 sprite.m_equipment.m_selectedWeaponAbility=preview.expectedSelectedAbilityRaw
 local t={[18]=native_item('HAMM01',1),[35]=native_item('BOW05',0)}
 if op~='backpack' then t[36]=native_item('SW1H04',0) end
 sprite.m_equipment.m_items={get=function(_,slot)return t[slot] end}
 local idle=M.observeNativeLuaTriggerIdle(sprite,123,R35,reader)
 assert(idle.status=='OBSERVED_NATIVE_TRIGGER_RAW_IDLE_NO_ROUND_PROOF')
 return preview,idle,sprite,t
end
test('native_39slot_trigger_source_and_empty_destination_match',function()
 local p,id,s,t=physical_fixture('backpack')
 local out=M.verifyTopLevelItemAtNativeTrigger(p,id,s)
 assert(out.status=='NATIVE_TRIGGER_TOPLEVEL_ITEM_RAW_DOUBLE_READ_NO_DISPATCH')
 assert(out.observedSourceSlot==18 and out.observedTargetSlot==36)
 assert(out.observedWeaponResref=='HAMM01')
 assert(out.allTopLevel39SlotsDoubleReadStable==true and
   out.duplicateTopLevelResrefExcluded==true)
 assert(out.nativeEngineItemInstanceAuthenticated==false and
   out.safeRoundBoundaryVerified==false and out.actualGameActionsQueued==0)
 contract(out)
end)
test('native_39slot_trigger_already_equipped_quickslot_verified',function()
 local p,id,s,t=physical_fixture('ready')
 local out=M.verifyTopLevelItemAtNativeTrigger(p,id,s)
 assert(out.status=='NATIVE_TRIGGER_TOPLEVEL_ITEM_RAW_DOUBLE_READ_NO_DISPATCH')
 assert(out.observedTargetSlot==36 and out.observedSourceSlot==nil)
 assert(out.observedWeaponResref=='SW1H04')
 contract(out)
 t[36]=native_item('DAGG01')
 local stale=M.verifyTopLevelItemAtNativeTrigger(p,id,s)
 assert(stale.status=='HOLD_NATIVE_ITEM_EQUIPPED_QUICKSLOT_CONTENT_CHANGED')
 contract(stale)
end)
test('native_39slot_trigger_rejects_duplicate_or_occupied_destination',function()
 local p,id,s,t=physical_fixture('backpack')
 t[30]=native_item('HAMM01')
 local duplicate=M.verifyTopLevelItemAtNativeTrigger(p,id,s)
 assert(duplicate.status=='HOLD_NATIVE_ITEM_RESREF_DUPLICATE_TOPLEVEL')
 contract(duplicate)
 t[30]=nil;t[36]=native_item('SW1H04')
 local occupied=M.verifyTopLevelItemAtNativeTrigger(p,id,s)
 assert(occupied.status=='HOLD_NATIVE_ITEM_SOURCE_OR_EMPTY_DESTINATION_CHANGED')
 contract(occupied)
end)
test('native_39slot_trigger_rejects_item_drift_between_two_scans',function()
 local p,id,s,t=physical_fixture('backpack')
 local initial=s.m_equipment.m_items.get
 local reads=0
 s.m_equipment.m_items.get=function(self,slot)
  if slot==18 then
   reads=reads+1
   if reads==2 then t[18]=native_item('HAMM01',7) end
  end
  return initial(self,slot)
 end
 local out=M.verifyTopLevelItemAtNativeTrigger(p,id,s)
 assert(out.status=='HOLD_NATIVE_ITEM_FULL_INVENTORY_DRIFT')
 contract(out)
end)
test('native_39slot_trigger_rejects_eps_action_added_during_scan',function()
 local p,id,s,t=physical_fixture('backpack')
 local initial=s.m_equipment.m_items.get
 local reads=0
 s.m_equipment.m_items.get=function(self,slot)
  if slot==38 then
   reads=reads+1
   if reads==2 then s.m_curAction.m_actionID=105 end
  end
  return initial(self,slot)
 end
 local out=M.verifyTopLevelItemAtNativeTrigger(p,id,s)
 assert(out.status=='HOLD_NATIVE_ITEM_ACTION_CONTEXT_CHANGED_DURING_SCAN')
 contract(out)
end)
test('native_39slot_trigger_rejects_actor_or_selection_changed',function()
 local p,id,s,t=physical_fixture('backpack')
 s.m_id=777
 local actor=M.verifyTopLevelItemAtNativeTrigger(p,id,s)
 assert(actor.status=='HOLD_NATIVE_ITEM_CURRENT_ACTOR_OR_ACTION_BUSY')
 contract(actor)
 s.m_id=123;s.m_equipment.m_selectedWeapon=777
 local selected=M.verifyTopLevelItemAtNativeTrigger(p,id,s)
 assert(selected.status=='HOLD_NATIVE_ITEM_CURRENT_ACTOR_OR_ACTION_BUSY')
 contract(selected)
end)
test('native_39slot_trigger_resref_with_hash_dash_no_equip',function()
 local p,id,s,t=physical_fixture('backpack')
 p.expectedWeaponResref='C#GR-01'
 t[18]=native_item('C#GR-01',4)
 local out=M.verifyTopLevelItemAtNativeTrigger(p,id,s)
 assert(out.status=='NATIVE_TRIGGER_TOPLEVEL_ITEM_RAW_DOUBLE_READ_NO_DISPATCH')
 assert(out.observedWeaponResref=='C#GR-01')
 assert(out.ordersSent==0 and out.nativeR39FinalRecheckStillRequired)
 contract(out)
end)


-- Real EEex v1.1.7 separates LuaTrigger IF actor and LuaAction (472) RESPONSE
-- actor. Mock only: no live game or BCS install, no other project files touched.
local BPATH='BGXAI/BUILD/WEAPON_INVENTORY_PRIORITY_V4_20261126/M_BGXAI_V4_NATIVE_BCS_ACTION_BRIDGE_SOURCE_ONLY.lua'
local BTOKEN='INSTALL_BGXAI_V4_UNIVERSAL_NATIVE_ACTION_AFTER_EVIDENCE'
local function bridge_fixture()
 local bridge=dofile(BPATH)
 local preview,idle,sprite,t=physical_fixture('ready')
 local e=9
 local queued={}
 local grant=true
 local ports={
  getEpoch=function()return e end,
  getLivePreview=function(actor)return preview end,
  getItemReadOnlyProof=function(actor,p)
   return M.verifyTopLevelItemAtNativeTrigger(p,idle,actor) end,
  approveNativeRoundAndManualEPS=function()return grant end,
  approveNativeAlternateEffectStats=function()return grant end,
  finalRecheck=function(actor,p)
   if not grant then return false end
   return {nativeActorIdentityVerified=true,
    nativeManualEpsRoundSafe=true,equipmentAndTargetUnchanged=true,
    observedActorId=actor.m_id,observedEpoch=e,
    observedRoundEpoch=p.expectedRoundEpoch,
    observedCurrentActionRaw=actor.m_curAction.m_actionID,
    observedQueueCount=actor.m_queuedActions.m_nCount,
    observedNoInterruptRaw=actor.m_bNoInterrupt}
  end,
  queueNativeResponse=function(response,actor)
   queued[#queued+1]={action=response,id=actor.m_id}
   return true
  end,
 }
 return bridge,preview,idle,sprite,queued,ports,
   function(value)e=value end,function(value)grant=value end
end
local function withLuaActionGlobals(sprite,fn)
 local oldTrigger=rawget(_G,'EEex_LuaTrigger_Object')
 local oldAction=rawget(_G,'EEex_LuaAction_Object')
 local ok,err=pcall(function()
  rawset(_G,'EEex_LuaTrigger_Object',sprite)
  rawset(_G,'EEex_LuaAction_Object',sprite)
  fn()
 end)
 rawset(_G,'EEex_LuaTrigger_Object',oldTrigger)
 rawset(_G,'EEex_LuaAction_Object',oldAction)
 assert(ok,tostring(err))
end
test('native_action472_source_bridge_inert_without_installer',function()
 local b,p,id,s,queued,ports=bridge_fixture()
 assert(b.installed==false and b.sourceOnly==true)
 withLuaActionGlobals(s,function()
  assert(b.nativeTrigger()==false)
  assert(b.nativeAction()==-1)
 end)
 assert(#queued==0 and b.queueCalls==0)
end)
test('native_action472_source_bridge_mock_exact_actor',function()
 local b,p,id,s,queued,ports=bridge_fixture()
 assert(b.prepare(ports,BTOKEN,true).status==
   'PREPARED_EXACT_NATIVE_BCS_ACTION_PHASE_NO_COMMAND')
 withLuaActionGlobals(s,function()
  assert(b.nativeTrigger()==true)
  assert(b.nativeTrigger()==false)
  s.m_curAction.m_actionID=472
  assert(b.nativeAction()==-1)
  assert(b.nativeAction()==-1)
 end)
 assert(#queued==1 and queued[1].action==p.responseStringPreview)
 assert(b.queueCalls==1 and b.ordersAttempted==1)
 assert(b.installed==false)
end)
test('native_action472_two_eeex_wrappers_same_actor_requires_final_native_attestation',function()
 local b,p,id,s,queued,ports=bridge_fixture()
 assert(b.prepare(ports,BTOKEN,true).executorActive)
 withLuaActionGlobals(s,function()
  assert(b.nativeTrigger()==true)
  s.m_curAction.m_actionID=472
  -- A newly exposed Lua wrapper is NOT the same Lua object as in trigger.
  local secondWrapper=setmetatable({}, {__index=s})
  assert(secondWrapper~=s and secondWrapper.m_id==s.m_id)
  rawset(_G,'EEex_LuaAction_Object',secondWrapper)
  assert(b.nativeAction()==-1)
 end)
 assert(#queued==1 and b.queueCalls==1)
 assert(b.installed==false)
end)
test('native_action472_identical_actor_id_without_native_proof_never_queues',function()
 for _,bad in ipairs({'nativeActorIdentityVerified','nativeManualEpsRoundSafe',
                       'equipmentAndTargetUnchanged','observedEpoch',
                       'observedRoundEpoch','observedActorId'}) do
  local b,p,id,s,queued,ports=bridge_fixture()
  local original=ports.finalRecheck
  ports.finalRecheck=function(actor,preview)
   local proof=original(actor,preview)
   if bad=='observedEpoch' or bad=='observedRoundEpoch'
      or bad=='observedActorId' then proof[bad]=proof[bad]+1
   else proof[bad]=false end
   return proof
  end
  assert(b.prepare(ports,BTOKEN,true).executorActive)
  withLuaActionGlobals(s,function()
   assert(b.nativeTrigger()==true)
   s.m_curAction.m_actionID=472
   rawset(_G,'EEex_LuaAction_Object',setmetatable({}, {__index=s}))
   assert(b.nativeAction()==-1)
  end)
  assert(#queued==0 and b.queueCalls==0,bad)
 end
end)
test('native_action472_boolean_final_recheck_rejected_without_attestation',function()
 local b,p,id,s,queued,ports=bridge_fixture()
 ports.finalRecheck=function()return true end
 assert(b.prepare(ports,BTOKEN,true).executorActive)
 withLuaActionGlobals(s,function()
  assert(b.nativeTrigger()==true)
  s.m_curAction.m_actionID=472
  assert(b.nativeAction()==-1)
 end)
 assert(#queued==0 and b.queueCalls==0)
end)
test('native_action472_source_bridge_wrong_action_cannot_queue',function()
 local b,p,id,s,queued,ports=bridge_fixture()
 assert(b.prepare(ports,BTOKEN,true).executorActive)
 withLuaActionGlobals(s,function()
  assert(b.nativeTrigger()==true)
  s.m_curAction.m_actionID=105
  assert(b.nativeAction()==-1)
 end)
 assert(#queued==0 and b.queueCalls==0)
end)
test('native_action472_source_bridge_session_epoch_change_blocks_queue',function()
 local b,p,id,s,queued,ports,setEpoch=bridge_fixture()
 assert(b.prepare(ports,BTOKEN,true).executorActive)
 withLuaActionGlobals(s,function()
  assert(b.nativeTrigger()==true)
  s.m_curAction.m_actionID=472
  setEpoch(10)
  assert(b.nativeAction()==-1)
 end)
 assert(#queued==0 and b.queueCalls==0)
end)
test('native_action472_source_bridge_eps_origin_hold_and_forged_preview',function()
 local b,p,id,s,queued,ports,setEpoch,setGrant=bridge_fixture()
 assert(b.prepare(ports,BTOKEN,true).executorActive)
 setGrant(false)
 withLuaActionGlobals(s,function()
  assert(b.nativeTrigger()==false)
  setGrant(true)
  p.responseStringPreview='SelectWeaponAbility(SLOT_WEAPON1,0);Stop()'
  assert(b.nativeTrigger()==false)
  p.responseStringPreview='SelectWeaponAbility(SLOT_WEAPON1,0)'
  assert(b.nativeTrigger()==true)
  s.m_curAction.m_actionID=472
  s.m_queuedActions.m_nCount=2
  assert(b.nativeAction()==-1)
 end)
 assert(#queued==0)
end)
test('native_action472_source_bridge_one_attempt_per_round',function()
 local b,p,id,s,queued,ports=bridge_fixture()
 assert(b.prepare(ports,BTOKEN,true).executorActive)
 withLuaActionGlobals(s,function()
  assert(b.nativeTrigger()==true)
  s.m_curAction.m_actionID=472
  assert(b.nativeAction()==-1)
  s.m_curAction.m_actionID=0
  assert(b.nativeTrigger()==false) -- same round, no requeue flood
  p.expectedRoundEpoch=p.expectedRoundEpoch+1
  assert(b.nativeTrigger()==true)  -- next separately approved round candidate
 end)
 assert(#queued==1 and b.queueCalls==1)
end)


test('native_action472_owned_bcs_globals_bind_and_unbind',function()
 local oldGate,oldRun=rawget(_G,'BGXAI_V4ActionGate'),
  rawget(_G,'BGXAI_V4ActionRun')
 assert(oldGate==nil and oldRun==nil)
 local b,p,id,s,queued,ports=bridge_fixture()
 assert(b.prepare(ports,BTOKEN,true).executorActive)
 local bound=b.bindBCSGlobals()
 assert(bound.status=='NATIVE_BCS_GLOBALS_BOUND_NO_COMMAND')
 assert(type(rawget(_G,'BGXAI_V4ActionGate'))=='function')
 assert(type(rawget(_G,'BGXAI_V4ActionRun'))=='function')
 withLuaActionGlobals(s,function()
  assert(rawget(_G,'BGXAI_V4ActionGate')()==true)
  s.m_curAction.m_actionID=472
  assert(rawget(_G,'BGXAI_V4ActionRun')()==-1)
 end)
 assert(#queued==1)
 local out=b.unbindBCSGlobals()
 assert(out.status=='OWN_BCS_GLOBALS_UNBOUND_NO_QUEUE_ACTION')
 assert(rawget(_G,'BGXAI_V4ActionGate')==nil)
 assert(rawget(_G,'BGXAI_V4ActionRun')==nil)
end)
test('native_action472_refuses_to_replace_foreign_bcs_globals',function()
 local b,p,id,s,queued,ports=bridge_fixture()
 assert(b.prepare(ports,BTOKEN,true).executorActive)
 local foreign=function()return false end
 local old=rawget(_G,'BGXAI_V4ActionGate')
 assert(old==nil)
 rawset(_G,'BGXAI_V4ActionGate',foreign)
 local result=b.bindBCSGlobals()
 assert(result.status=='HOLD_FOREIGN_OR_DUPLICATE_BCS_GLOBAL')
 assert(rawget(_G,'BGXAI_V4ActionGate')==foreign)
 assert(b.unbindBCSGlobals().status=='HOLD_NOT_OWNED_BCS_GLOBALS')
 assert(rawget(_G,'BGXAI_V4ActionGate')==foreign)
 rawset(_G,'BGXAI_V4ActionGate',nil)
 assert(#queued==0)
end)


-- V5D composite PREVIEW: identical V5D source and both existing BCS
-- globals remain untouched. Source-only routing, not runtime integration.
local function v5d_owner_fixture()
 return {schema='BGXAI_V5D_ACTOR_FIRST_RANKED_MULTIACTOR_EMPTY_SLOT_V1',
  active=true,scope='ACTOR_FIRST_SAFE_IDLE_MELEE_AMMO_LAUNCHER_SHIELD_ONLY',
  manualOverridePreserved='strict_idle_only',
  manualEpsAndCombatInstructionsNeverCleared=true,
  targetSpecificDPRRankingInstalled=false,
  version='V5D_NPC_ONLY_SAFE_IDLE_NO_COMBAT_SWITCH'}
end
local function composite_fixture(operation)
 local b=dofile(BPATH)
 local d,f,r,s,p=fresh_model_decision(operation or 'ready')
 local actor={actorId=s.actorId,partySlot=r.partyIndex,phase='COMBAT'}
 return b,v5d_owner_fixture(),actor,d,f,r,s,p
end
local function composite_contract(x)
 assert(x.readOnly==true and x.sourceOnly==true and
  x.installed==false and x.gameModified==false and x.ordersSent==0 and
  x.compositeSourceOnly==true and x.compositeInstalled==false and
  x.originalV5DGlobalOwnerPreserved==true and
  x.existingV5DIdleUnmodified==true and
  x.combatDispatchEnabled==false and
  x.originalGameActionsQueued==0 and
  x.nativeManualEpsRoundOriginVerified==false and
  x.nativeAlternateEffectsAndStatsVerified==false and
  x.nativeFinalRecheckVerified==false and
  x.globalBindingsWritten==0 and
  x.previewIsNotNativePermission==true)
end
test('composite_single_owner_preserves_peaceful_v5d_and_player1',function()
 local b,v,a,d,f,r,s,p=composite_fixture('ready')
 local oldGate,oldRun=rawget(_G,'BGXAI_V4ActionGate'),
  rawget(_G,'BGXAI_V4ActionRun')
 a.phase='PEACEFUL_IDLE'
 local idle=b.previewExistingV5DSingleOwner(v,a,d,f,r,s,p,nil,M)
 assert(idle.status=='PRESERVE_V5D_IDLE_OWNER_NO_DISPATCH')
 assert(idle.nativeIdleGateNotCalled==true)
 composite_contract(idle)
 a.partySlot=0
 local hero=b.previewExistingV5DSingleOwner(v,a,d,f,r,s,p,nil,M)
 assert(hero.status=='PRESERVE_PLAYER1_MANUAL_NO_DISPATCH')
 composite_contract(hero)
 assert(rawget(_G,'BGXAI_V4ActionGate')==oldGate and
        rawget(_G,'BGXAI_V4ActionRun')==oldRun)
end)
test('composite_fighter_thief_mage_uses_one_universal_source_route',function()
 for _,op in ipairs({'ready','backpack'}) do
  for _,partySlot in ipairs({1,2,3,4,5}) do
   local b,v,a,d,f,r,s,p=composite_fixture(op)
   a.partySlot=partySlot;r.partyIndex=partySlot
   local x=b.previewExistingV5DSingleOwner(v,a,d,f,r,s,p,nil,M)
   assert(x.status=='COMBAT_UNIVERSAL_V4_PREVIEW_NO_DISPATCH',
          op..' slot='..partySlot..' status='..tostring(x.status))
   assert(x.actorTargetSourceOnlyRanked and x.nativePermissionAbsent)
   assert(x.expectedActorId==s.actorId and
          x.expectedTargetActorId==s.targetActorId)
   assert(x.proposedEngineAction==(op=='ready'
         and 'SelectWeaponAbility' or 'XEquipItem'))
   assert(type(x.responseStringPreview)=='string')
   composite_contract(x)
  end
 end
end)
test('composite_active_attack_switch_reevaluate_always_defers',function()
 for _,action in ipairs({105,92,134}) do
  local b,v,a,d,f,r,s,p=composite_fixture()
  r.actionRaw=action
  local x=b.previewExistingV5DSingleOwner(v,a,d,f,r,s,p,nil,M)
  assert(x.status=='DEFER_COMPOSITE_V4_BOUNDARY_NO_DISPATCH')
  assert(x.modelBoundaryStatus=='DEFER_BOUNDARY_ACTIVE_ENGINE_ACTION')
  assert(x.responseStringPreview==nil)
  composite_contract(x)
 end
end)
test('composite_nonempty_eps_queue_defers_even_when_no_active_action',function()
 local b,v,a,d,f,r,s,p=composite_fixture()
 r.queuedActionsRaw=3
 local x=b.previewExistingV5DSingleOwner(v,a,d,f,r,s,p,nil,M)
 assert(x.status=='DEFER_COMPOSITE_V4_BOUNDARY_NO_DISPATCH')
 assert(x.modelBoundaryStatus=='DEFER_BOUNDARY_NONEMPTY_ENGINE_QUEUE')
 composite_contract(x)
end)
test('composite_invalid_ownership_or_actor_or_target_cannot_route',function()
 local b,v,a,d,f,r,s,p=composite_fixture()
 v.active=false
 local x=b.previewExistingV5DSingleOwner(v,a,d,f,r,s,p,nil,M)
 assert(x.status=='HOLD_COMPOSITE_V5D_OWNER_STATUS_UNVERIFIED')
 composite_contract(x)
 v.active=true;a.actorId=a.actorId+1
 local y=b.previewExistingV5DSingleOwner(v,a,d,f,r,s,p,nil,M)
 assert(y.status=='HOLD_COMPOSITE_ACTOR_TARGET_CONTEXT_DRIFT')
 composite_contract(y)
 a.actorId=s.actorId;s.targetActorId=s.actorId
 local z=b.previewExistingV5DSingleOwner(v,a,d,f,r,s,p,nil,M)
 assert(z.status=='HOLD_COMPOSITE_ACTOR_TARGET_CONTEXT_DRIFT')
 composite_contract(z)
end)
test('composite_changed_weapon_cannot_reuse_stale_plan',function()
 local b,v,a,d,f,r,s,p=composite_fixture('ready')
 f.pendingWeaponChange.weaponIdOrResref='AXE01'
 local x=b.previewExistingV5DSingleOwner(v,a,d,f,r,s,p,nil,M)
 assert(x.status=='DEFER_COMPOSITE_V4_BOUNDARY_NO_DISPATCH')
 assert(x.modelBoundaryStatus=='KEEP_CURRENT_REPLAN_CHANGED_PREFERRED_WEAPON')
 assert(x.responseStringPreview==nil)
 composite_contract(x)
end)
test('composite_forged_engine_proof_never_authorizes_queue',function()
 local b,v,a,d,f,r,s,p=composite_fixture()
 p.nativeAlternateAprThac0Verified=false
 local x=b.previewExistingV5DSingleOwner(v,a,d,f,r,s,p,nil,M)
 assert(x.status=='DEFER_COMPOSITE_V4_BOUNDARY_NO_DISPATCH')
 assert(x.modelBoundaryStatus=='HOLD_BOUNDARY_ALTERNATIVE_EFFECTIVE_STATS_UNPROVEN')
 composite_contract(x)
 local y=b.previewExistingV5DSingleOwner(v,a,d,f,r,s,p,nil,
  {schema=M.schema})
 assert(y.status=='HOLD_COMPOSITE_EXISTING_V4_PLANNER_MISSING')
 composite_contract(y)
end)
test('composite_source_does_not_write_or_bind_v5d_globals',function()
 local bridge=assert(io.open(BPATH,'rb'))
 local content=bridge:read('*a');bridge:close()
 assert(content:find('previewExistingV5DSingleOwner',1,true))
 assert(content:find('HOLD_FOREIGN_OR_DUPLICATE_BCS_GLOBAL',1,true))
 local b,v,a,d,f,r,s,p=composite_fixture()
 local globalGate,globalRun=rawget(_G,'BGXAI_V4ActionGate'),
  rawget(_G,'BGXAI_V4ActionRun')
 for i=1,3 do
  local x=b.previewExistingV5DSingleOwner(v,a,d,f,r,s,p,nil,M)
  composite_contract(x)
 end
 assert(rawget(_G,'BGXAI_V4ActionGate')==globalGate and
        rawget(_G,'BGXAI_V4ActionRun')==globalRun)
 assert(b.queueCalls==0 and b.ordersAttempted==0)
end)


-- Source-only R37 script-resref attribution: no new listener or dispatch.
local function native_r37_script_fixture(rawScript,actionID)
 local sprite,r37=r37_fixture()
 local names={[0]='KHALID',[1]='AREA01',[2]='SPEC01',
  [4]='BDDEFAI',[5]='RACE01',[6]='WTASIGHT',[7]='DPLAYER'}
 sprite.m_curAction={m_actionID=actionID or 105}
 sprite.m_queuedActions={m_nCount=0}
 sprite.m_bNoInterrupt=0;sprite.m_bInActionExecution=1
 sprite.m_equipment.m_selectedWeapon=r37.selectedWeaponRaw
 sprite.m_equipment.m_selectedWeaponAbility=r37.selectedAbilityRaw
 sprite.m_curScriptNum=rawScript or 3
 sprite.m_curResponseSetNum=12;sprite.m_curResponseNum=7
 r37.actionRaw=sprite.m_curAction.m_actionID
 r37.currentScriptNumberRaw=sprite.m_curScriptNum
 return sprite,r37,names
end
local function with_native_script_api(api,fn)
 local k='EEex_AIBase_GetScriptLevelResRef'
 local old=rawget(_G,k)
 rawset(_G,k,api)
 local ok,err=pcall(fn)
 rawset(_G,k,old)
 assert(ok,tostring(err))
end
local function script_origin_contract(x)
 contract(x)
 assert(x.gameModified==false and x.ordersSent==0 and
  x.dispatchAuthorized==false and x.inventoryMoveAuthorized==false)
end
test('r37_script_raw3_class_action105_retains_origin_unknown',function()
 local sprite,r37,names=native_r37_script_fixture(3,105)
 with_native_script_api(function(s,level)return names[level]end,function()
  local x=M.observeR37CurrentScriptResRefRO(sprite,r37)
  assert(x.status=='OBSERVED_R37_SCRIPT_LEVEL_RESREF_NO_ACTION_ORIGIN_PROOF')
  assert(x.resolvedScriptLevel==4 and x.resolvedScriptLevelName=='CLASS')
  assert(x.observedScriptResref=='BDDEFAI' and x.observedActionRaw==105)
  assert(x.observedResponseSetRaw==12 and x.observedResponseNumberRaw==7)
  assert(x.nativeSameCallbackActionOriginVerified==false and
    x.sameSessionScriptResrefInUserEETVerified==false and
    x.safeRoundBoundaryVerified==false and
    x.activeAttackRoundCompleteVerified==false)
  script_origin_contract(x)
 end)
end)
test('r37_script_raw3_class_action92_still_unknown_command_owner',function()
 local sprite,r37,names=native_r37_script_fixture(3,92)
 with_native_script_api(function(s,level)return names[level]end,function()
  local x=M.observeR37CurrentScriptResRefRO(sprite,r37)
  assert(x.status=='OBSERVED_R37_SCRIPT_LEVEL_RESREF_NO_ACTION_ORIGIN_PROOF')
  assert(x.observedActionRaw==92 and x.resolvedScriptLevel==4)
  assert(x.manualEpsOriginVerified==false)
  script_origin_contract(x)
 end)
end)
test('r37_script_raw5_general134_and_raw6_default105',function()
 for _,spec in ipairs({{5,134,6,'WTASIGHT','GENERAL'},
                         {6,105,7,'DPLAYER','DEFAULT'}}) do
  local sprite,r37,names=native_r37_script_fixture(spec[1],spec[2])
  with_native_script_api(function(s,level)return names[level]end,function()
   local x=M.observeR37CurrentScriptResRefRO(sprite,r37)
   assert(x.status=='OBSERVED_R37_SCRIPT_LEVEL_RESREF_NO_ACTION_ORIGIN_PROOF')
   assert(x.resolvedScriptLevel==spec[3] and
     x.observedScriptResref==spec[4] and
     x.resolvedScriptLevelName==spec[5])
   script_origin_contract(x)
  end)
 end
end)
test('r37_script_other_valid_raw_levels_remain_generic',function()
 for _,spec in ipairs({{0,0},{1,1},{2,2},{4,5}}) do
  local sprite,r37,names=native_r37_script_fixture(spec[1],0)
  with_native_script_api(function(s,level)return names[level]end,function()
   local x=M.observeR37CurrentScriptResRefRO(sprite,r37)
   assert(x.status=='OBSERVED_R37_SCRIPT_LEVEL_RESREF_NO_ACTION_ORIGIN_PROOF')
   assert(x.resolvedScriptLevel==spec[2] and
     x.observedScriptResref==names[spec[2]])
   script_origin_contract(x)
  end)
 end
end)
test('r37_script_missing_native_api_and_response_fields_hold',function()
 local sprite,r37,names=native_r37_script_fixture(3,105)
 with_native_script_api(nil,function()
  local x=M.observeR37CurrentScriptResRefRO(sprite,r37)
  assert(x.status=='HOLD_R37_SCRIPT_EEEX_RESREF_API_UNAVAILABLE')
  script_origin_contract(x)
 end)
 sprite.m_curResponseNum=nil
 with_native_script_api(function(s,level)return names[level]end,function()
  local x=M.observeR37CurrentScriptResRefRO(sprite,r37)
  assert(x.status=='HOLD_R37_SCRIPT_NATIVE_CONTEXT_UNAVAILABLE')
  script_origin_contract(x)
 end)
end)
test('r37_script_action_weapon_script_context_drift_refused',function()
 for _,change in ipairs({'action','selected','script'}) do
  local sprite,r37,names=native_r37_script_fixture(3,105)
  if change=='action' then sprite.m_curAction.m_actionID=134
  elseif change=='selected' then sprite.m_equipment.m_selectedWeapon=12
  else sprite.m_curScriptNum=5 end
  with_native_script_api(function(s,level)return names[level]end,function()
   local x=M.observeR37CurrentScriptResRefRO(sprite,r37)
   assert(x.status=='HOLD_R37_SCRIPT_EVENT_NATIVE_CONTEXT_DRIFT')
   script_origin_contract(x)
  end)
 end
end)
test('r37_script_mutated_response_or_queue_refused',function()
 local sprite,r37,names=native_r37_script_fixture(3,105)
 with_native_script_api(function(s,level)
  s.m_curResponseNum=8
  return names[level]
 end,function()
  local x=M.observeR37CurrentScriptResRefRO(sprite,r37)
  assert(x.status=='HOLD_R37_SCRIPT_CHANGED_DURING_RESREF_READ')
  script_origin_contract(x)
 end)
 local sprite2,r372,names2=native_r37_script_fixture(3,105)
 sprite2.m_queuedActions.m_nCount=1
 with_native_script_api(function(s,level)return names2[level]end,function()
  local x=M.observeR37CurrentScriptResRefRO(sprite2,r372)
  assert(x.status=='HOLD_R37_SCRIPT_EVENT_NATIVE_CONTEXT_DRIFT')
  script_origin_contract(x)
 end)
end)
test('r37_script_resref_changed_or_missing_rejected',function()
 local sprite,r37,names=native_r37_script_fixture(3,105)
 local n=0
 with_native_script_api(function(s,level)
  n=n+1;return n==1 and 'BDDEFAI' or 'OTHER'
 end,function()
  local x=M.observeR37CurrentScriptResRefRO(sprite,r37)
  assert(x.status=='HOLD_R37_SCRIPT_RESREF_CHANGED_BETWEEN_READS')
  script_origin_contract(x)
 end)
 with_native_script_api(function(s,level)return ''end,function()
  local x=M.observeR37CurrentScriptResRefRO(sprite,r37)
  assert(x.status=='HOLD_R37_SCRIPT_NATIVE_RESREF_UNAVAILABLE')
  script_origin_contract(x)
 end)
end)
test('r37_script_idle_zero_queue_never_proves_round_end',function()
 local sprite,r37,names=native_r37_script_fixture(6,0)
 sprite.m_bInActionExecution=0
 with_native_script_api(function(s,level)return names[level]end,function()
  local x=M.observeR37CurrentScriptResRefRO(sprite,r37)
  assert(x.status=='OBSERVED_R37_SCRIPT_LEVEL_RESREF_NO_ACTION_ORIGIN_PROOF')
  assert(x.observedActionRaw==0 and x.observedQueuedActionsRaw==0)
  assert(x.safeRoundBoundaryVerified==false and
   x.activeAttackRoundCompleteVerified==false and
   x.manualEpsOriginVerified==false)
  script_origin_contract(x)
 end)
end)

print("BGXAI BACKPACK16 PRIORITY V4 "..n.." synthetic tests PASS")
