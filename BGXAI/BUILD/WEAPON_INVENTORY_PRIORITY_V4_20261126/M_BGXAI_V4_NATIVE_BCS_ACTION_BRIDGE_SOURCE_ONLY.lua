-- BGXAI V4 universal BCS LuaTrigger -> LuaAction bridge.
-- SOURCE ONLY. NOT INSTALLED. Nothing is registered or queued by loading.
-- Reuse the engine-provided actor objects from native EEex 1.1.7;
-- DO NOT create a second started-action listener or a new updater.
--
-- EEex_Trigger.lua 84..91: EEex_LuaTrigger_Object = exact aiBase.
-- EEex_Action.lua 259..268: EEex_LuaAction_Object = exact aiBase;
-- action ID 472, returns EEex_Action_ReturnType.ACTION_DONE (-1).
-- EEex_Action.lua 56..77: queueResponseStringOnAIBase appends actions;
-- NEVER use ExecuteResponseStringOnAIBaseInstantly.
--
-- A future typed installer must place the generic BAF in an actually
-- executed, LOWEST-priority player script after EPS, and provide read-only
-- native proofs of manual ownership / round boundary / alternate effective
-- APR and actual item eligibility. NO assumption that empty queue proves this.
local M={schema='BGXAI_V4_NATIVE_BCS_ACTION_PHASE_SOURCE_ONLY_V1',
  sourceOnly=true,installed=false,readOnly=true,
  executorActive=false,ordersAttempted=0,queueCalls=0}
local PENDING={}
local ATTEMPTED={}
local epochBound=nil
local installedPorts=nil
local TOKEN='INSTALL_BGXAI_V4_UNIVERSAL_NATIVE_ACTION_AFTER_EVIDENCE'
local function integer(x,lo,hi)
 return type(x)=='number' and x==x and x%1==0 and x>=lo and x<=hi
end
local function field(x,k)
 if x==nil then return nil end
 local ok,v=pcall(function() return x[k] end)
 return ok and v or nil
end
local function report(status,fields)
 local o={schema=M.schema,status=status,sourceOnly=true,readOnly=true,
   installed=false,gameModified=false,dispatchAuthorized=false,
   engineActionActuallyPerformed=false,executorActive=M.executorActive,
   ordersSent=0,actionQueueCleared=false,oneUpdaterOnly=true}
 if fields then for k,v in pairs(fields) do o[k]=v end end
 return o
end
local function portsValid(p)
 return type(p)=='table' and
   type(p.getEpoch)=='function' and
   type(p.getLivePreview)=='function' and
   type(p.getItemReadOnlyProof)=='function' and
   type(p.approveNativeRoundAndManualEPS)=='function' and
   type(p.approveNativeAlternateEffectStats)=='function' and
   type(p.finalRecheck)=='function' and
   type(p.queueNativeResponse)=='function'
end
-- This merely enables a PREPARED in-memory candidate; it does NOT install a
-- BCS, register globals or activate a native game script. This function must
-- be called only by a separate, approved, exact SHA-pinned installer.
function M.prepare(p,typed,installedNativeAndBackupVerified)
 if typed~=TOKEN or installedNativeAndBackupVerified~=true then
  return report('HOLD_EXACT_NATIVE_INSTALL_AND_BACKUP_REQUIRED') end
 if M.executorActive then
  return report('HOLD_DUPLICATE_NATIVE_BRIDGE_PREPARE') end
 if not portsValid(p) then return report('HOLD_NATIVE_PORTS_UNAVAILABLE') end
 local ok,e=pcall(p.getEpoch)
 if not ok or not integer(e,1,2147483647) then
  return report('HOLD_NATIVE_SESSION_EPOCH_UNVERIFIED') end
 epochBound=e;installedPorts=p;M.executorActive=true
 return report('PREPARED_EXACT_NATIVE_BCS_ACTION_PHASE_NO_COMMAND')
end
local function epoch()
 if not installedPorts then return nil end
 local ok,e=pcall(installedPorts.getEpoch)
 if not ok or not integer(e,1,2147483647) then return nil end
 return e
end
local function permit(phase,sprite,preview)
 local p=installedPorts
 if not p or not M.executorActive then return false end
 -- All three independent authorities must agree AGAIN at action phase.
 -- The V4 model itself never sets these engine-grounded proof flags.
 local ok1,round=pcall(p.approveNativeRoundAndManualEPS,phase,sprite,preview)
 local ok2,effects=pcall(p.approveNativeAlternateEffectStats,phase,sprite,preview)
 if not ok1 or round~=true or not ok2 or effects~=true then return false end
 return true
end
local function previewValid(v,id)
 if type(v)~='table' or
    v.schema~='BGXAI_BACKPACK16_PRIORITY_ADVISORY_V4' or
    v.status~='SOURCE_ONLY_UNIVERSAL_QUEUED_RESPONSE_PREVIEW' or
    v.sourceOnly~=true or v.readOnly~=true or
    v.executable~=false or v.dispatchAuthorized~=false or
    v.inventoryMoveAuthorized~=false or v.ordersSent~=0 or
    v.actualGameActionsQueued~=0 or
    v.requiresIndependentFinalNativeR39Proof~=true or
    v.expectedActorId~=id or
    type(v.responseStringPreview)~='string' or
    type(v.expectedWeaponResref)~='string' or
    not integer(v.expectedBoundaryTick,0,1e12) or
    not integer(v.expectedRoundEpoch,0,1e12) then return false end
 -- Never trust arbitrary script fragments, even from the model.
 local action=v.engineActionName
 if action=='SelectWeaponAbility' then
  local slot=v.expectedTargetSlot
  return integer(slot,0,3) and
    v.expectedSourceSlot==nil and
    v.responseStringPreview==
      'SelectWeaponAbility(SLOT_WEAPON'..slot..',0)'
 elseif action=='XEquipItem' then
  local source,slot=v.expectedSourceSlot,v.expectedTargetSlot
  local res=v.expectedWeaponResref
  return integer(source,18,33) and integer(slot,35,38) and
    #res>0 and #res<=8 and not res:find('[^%w_#%-]') and
    v.responseStringPreview==
      'XEquipItem("'..res:upper()..'",Myself,SLOT_WEAPON'..
      (slot-35)..',EQUIP)'
 end
 return false
end
-- Called ONLY in the low-priority EEex_LuaTrigger IF branch of a future
-- guarded universal BAF. The returned true only authorizes an inert
-- EEex_LuaAction BCS response, not native queue execution.
function M.nativeTrigger()
 local sprite=rawget(_G,'EEex_LuaTrigger_Object')
 local id=field(sprite,'m_id')
 if not M.executorActive or not integer(id,1,2147483647) then return false end
 local e=epoch()
 if not e or e~=epochBound then PENDING={};ATTEMPTED={};return false end
 local ok,v=pcall(installedPorts.getLivePreview,sprite)
 if not ok or not previewValid(v,id) then return false end
 local ok2,item=pcall(installedPorts.getItemReadOnlyProof,sprite,v)
 if not ok2 or type(item)~='table' or
    item.schema~='BGXAI_BACKPACK16_PRIORITY_ADVISORY_V4' or
    item.status~='NATIVE_TRIGGER_TOPLEVEL_ITEM_RAW_DOUBLE_READ_NO_DISPATCH' or
    item.observedActorId~=id or
    item.observedWeaponResref~=v.expectedWeaponResref:upper() or
    item.allTopLevel39SlotsDoubleReadStable~=true or
    item.ordersSent~=0 or item.dispatchAuthorized~=false then return false end
 if not permit('BCS_TRIGGER',sprite,v) then return false end
 local prior=ATTEMPTED[id]
 if prior and prior.epoch==e and
    prior.roundEpoch==v.expectedRoundEpoch then return false end
 -- Token is memory-local, one-shot, actor+session-bound; no actor LOCALS.
 -- Identical script evaluation cannot arm an action twice.
 if PENDING[id] then return false end
 -- EEex may hand LuaTrigger and LuaAction different wrappers for the
 -- SAME native sprite. Store stable actor ID/epoch, not Lua userdata identity.
 -- A separate action-phase native identity+manual/EPS attestation is mandatory.
 PENDING[id]={epoch=e,actor=id,
   action=v.responseStringPreview,preview=v}
 return true
end
-- Called ONLY from EEex_LuaAction RESPONSE, after BCS has picked its block.
-- For any HOLD, return ACTION_DONE and DO NOT clear/replace the action queue.
function M.nativeAction()
 local sprite=rawget(_G,'EEex_LuaAction_Object')
 local id=field(sprite,'m_id')
 if not integer(id,1,2147483647) then
  return -1 end -- upstream EEex_Action_ReturnType.ACTION_DONE
 local state=PENDING[id]
 if not state then return -1 end
 -- Consume BEFORE running any external code: no repeated enqueue on failure.
 PENDING[id]=nil
 M.ordersAttempted=M.ordersAttempted+1
 ATTEMPTED[id]={epoch=state.epoch,roundEpoch=state.preview.expectedRoundEpoch}
 if not M.executorActive or state.actor~=id or
    state.epoch~=epochBound or epoch()~=state.epoch or
    not previewValid(state.preview,id) then return -1 end
 -- Current action MUST be native EEex_LuaAction (472), not attack 105/134,
 -- previous select weapon 92 or a manual / EPS script action.
 local action=field(field(sprite,'m_curAction'),'m_actionID')
 local queue=field(field(sprite,'m_queuedActions'),'m_nCount')
 local interrupt=field(sprite,'m_bNoInterrupt')
 if action~=472 or queue~=0 or interrupt~=0 then return -1 end
 if not permit('BCS_ACTION',sprite,state.preview) then return -1 end
 -- A Boolean "true" is NOT sufficient. An independently implemented
 -- native port must attest same session/actor/round, the current action,
 -- unchanged selected weapon/target/equipment, and manual/EPS permission.
 -- No such native port is installed or implemented by this source preview.
 local ok,proof=pcall(installedPorts.finalRecheck,sprite,state.preview)
 if not ok or type(proof)~='table' or
    proof.nativeActorIdentityVerified~=true or
    proof.nativeManualEpsRoundSafe~=true or
    proof.equipmentAndTargetUnchanged~=true or
    proof.observedActorId~=id or
    proof.observedEpoch~=state.epoch or
    proof.observedRoundEpoch~=state.preview.expectedRoundEpoch or
    proof.observedCurrentActionRaw~=472 or
    proof.observedQueueCount~=0 or
    proof.observedNoInterruptRaw~=0 then return -1 end
 -- Actual native queue appending is only reachable after 2-phase proof.
 -- The separately typed installer is not yet implemented; do not claim
 -- this path can be exercised in user's EET by loading this file.
 local queued,accepted=pcall(installedPorts.queueNativeResponse,
                            state.action,sprite)
 if queued and accepted==true then M.queueCalls=M.queueCalls+1 end
 return -1
end

-- A future SHA-checked, typed installer should call prepare() first, then
-- bindBCSGlobals() only AFTER the existing R40 lifecycle is proven. This
-- bind step supplies the EXACT two function names expected by the generic
-- BAF. It does not register any listener or issue an engine action.
local ownedGate,ownedRun=nil,nil
function M.bindBCSGlobals()
 if not M.executorActive or installedPorts==nil or
    epoch()==nil or epoch()~=epochBound then
  return report('HOLD_GLOBAL_BRIDGE_NO_VERIFIED_SESSION') end
 if rawget(_G,'BGXAI_V4ActionGate')~=nil or
    rawget(_G,'BGXAI_V4ActionRun')~=nil then
  return report('HOLD_FOREIGN_OR_DUPLICATE_BCS_GLOBAL') end
 local gate=function()return M.nativeTrigger()end
 local run=function()return M.nativeAction()end
 rawset(_G,'BGXAI_V4ActionGate',gate)
 rawset(_G,'BGXAI_V4ActionRun',run)
 if rawget(_G,'BGXAI_V4ActionGate')~=gate or
    rawget(_G,'BGXAI_V4ActionRun')~=run then
  if rawget(_G,'BGXAI_V4ActionGate')==gate then
   rawset(_G,'BGXAI_V4ActionGate',nil) end
  if rawget(_G,'BGXAI_V4ActionRun')==run then
   rawset(_G,'BGXAI_V4ActionRun',nil) end
  return report('HOLD_BCS_GLOBAL_BIND_FAILED') end
 ownedGate,ownedRun=gate,run
 return report('NATIVE_BCS_GLOBALS_BOUND_NO_COMMAND',{
  bcsGlobalsBoundToThisModule=true,ordersSent=0})
end
-- A session destroy / exact rollback must invalidate this bridge without
-- deleting any global installed by another mod or another BGXAI version.
function M.unbindBCSGlobals()
 if ownedGate==nil or ownedRun==nil or
    rawget(_G,'BGXAI_V4ActionGate')~=ownedGate or
    rawget(_G,'BGXAI_V4ActionRun')~=ownedRun then
  return report('HOLD_NOT_OWNED_BCS_GLOBALS') end
 rawset(_G,'BGXAI_V4ActionGate',nil)
 rawset(_G,'BGXAI_V4ActionRun',nil)
 ownedGate,ownedRun=nil,nil
 PENDING={};ATTEMPTED={}
 installedPorts=nil;epochBound=nil;M.executorActive=false
 return report('OWN_BCS_GLOBALS_UNBOUND_NO_QUEUE_ACTION',{
  bcsGlobalsBoundToThisModule=false})
end


-- COMPOSITE SINGLE-OWNER SOURCE REVIEW: V5D #171 remains the ONLY owner
-- of BGXAI_V4ActionGate/Run. This is NOT a runtime hook or a global wrapper.
-- It does not invoke V5D's idle gate/run, nativeTrigger/nativeAction,
-- EEex action queue, or any game method. It only joins the EXISTING V4
-- actor-target replan and queued-response PREVIEW after user tests proved
-- that installing a second owner would collide with V5D.
local function compositeReport(status,detail)
 local out=report(status,{
   compositeSourceOnly=true,compositeInstalled=false,
   originalV5DGlobalOwnerPreserved=true,
   existingV5DIdleUnmodified=true,
   combatDispatchEnabled=false,
   originalGameActionsQueued=0,
   nativeManualEpsRoundOriginVerified=false,
   nativeAlternateEffectsAndStatsVerified=false,
   nativeFinalRecheckVerified=false,
   globalBindingsWritten=0,
   previewIsNotNativePermission=true,
 })
 if type(detail)=='table' then
  for k,v in pairs(detail) do out[k]=v end
 end
 return out
end

-- The "phase" below is a source-test hint, NOT proof of CombatCounter,
-- modal state, action origin, or a round boundary. No branch authorizes
-- queueing. Future real wiring MUST remain in the SINGLE V5D gate/run owner,
-- with native proofs before allowing even the combat branch.
function M.previewExistingV5DSingleOwner(v5d,actor,original,fresh,r37,
                                        scene,proof,previous,planner)
 if type(v5d)~='table' or
    v5d.schema~='BGXAI_V5D_ACTOR_FIRST_RANKED_MULTIACTOR_EMPTY_SLOT_V1' or
    v5d.version~='V5D_NPC_ONLY_SAFE_IDLE_NO_COMBAT_SWITCH' or
    v5d.scope~='ACTOR_FIRST_SAFE_IDLE_MELEE_AMMO_LAUNCHER_SHIELD_ONLY' or
    v5d.active~=true or
    v5d.manualOverridePreserved~='strict_idle_only' or
    v5d.manualEpsAndCombatInstructionsNeverCleared~=true or
    v5d.targetSpecificDPRRankingInstalled~=false then
  return compositeReport('HOLD_COMPOSITE_V5D_OWNER_STATUS_UNVERIFIED')
 end
 if type(actor)~='table' or
    not integer(actor.actorId,1,2147483647) or
    not integer(actor.partySlot,0,5) then
  return compositeReport('HOLD_COMPOSITE_ACTOR_ID_OR_PARTY_SLOT')
 end
 if actor.partySlot==0 then
  return compositeReport('PRESERVE_PLAYER1_MANUAL_NO_DISPATCH',{
   expectedActorId=actor.actorId,routeHint='MANUAL_PLAYER1',
   modelOnly=true})
 end
 if actor.phase=='PEACEFUL_IDLE' then
  return compositeReport('PRESERVE_V5D_IDLE_OWNER_NO_DISPATCH',{
   expectedActorId=actor.actorId,routeHint='EXISTING_V5D_IDLE',
   nativeIdleGateNotCalled=true,modelOnly=true})
 end
 if actor.phase~='COMBAT' then
  return compositeReport('HOLD_COMPOSITE_PHASE_NOT_ATTESTED')
 end
 if type(r37)~='table' or r37.actor~=actor.actorId or
    r37.partyIndex~=actor.partySlot or
    type(scene)~='table' or scene.actorId~=actor.actorId or
    not integer(scene.targetActorId,1,2147483647) or
    scene.targetActorId==actor.actorId then
  return compositeReport('HOLD_COMPOSITE_ACTOR_TARGET_CONTEXT_DRIFT')
 end
 if type(planner)~='table' or
    planner.schema~='BGXAI_BACKPACK16_PRIORITY_ADVISORY_V4' or
    type(planner.reviewReplannedPending)~='function' or
    type(planner.composeUniversalQueuedActionCandidate)~='function' then
  return compositeReport('HOLD_COMPOSITE_EXISTING_V4_PLANNER_MISSING')
 end
 -- Same existing universal V4 scorer / real replan contract; nothing
 -- actor-specific, class-specific, or based on a name/portrait.
 local ok,review=pcall(planner.reviewReplannedPending,
                      original,fresh,r37,scene,proof,previous)
 if not ok or type(review)~='table' or
    review.sourceOnly~=true or review.readOnly~=true or
    review.executable~=false or review.dispatchAuthorized~=false or
    review.ordersSent~=0 then
  return compositeReport('HOLD_COMPOSITE_V4_REPLAN_FAILED_CLOSED')
 end
 if review.status~='STAGED_STRICT_NATIVE_R39_RECHECK_REQUIRED_NO_DISPATCH' then
  return compositeReport('DEFER_COMPOSITE_V4_BOUNDARY_NO_DISPATCH',{
   modelBoundaryStatus=review.status,expectedActorId=actor.actorId,
   expectedTargetActorId=scene.targetActorId,routeHint='COMBAT_REVIEW_ONLY'})
 end
 local ok2,preview=pcall(planner.composeUniversalQueuedActionCandidate,review)
 if not ok2 or not previewValid(preview,actor.actorId) or
    preview.expectedTargetActorId~=scene.targetActorId or
    preview.nativeActorAndRoundOriginProven~=false or
    preview.nativeApiAvailableInUserEETVerified~=false or
    preview.actualGameActionsQueued~=0 or
    preview.nativeParserExecuted~=false then
  return compositeReport('HOLD_COMPOSITE_WHITELISTED_V4_PREVIEW_INVALID')
 end
 return compositeReport('COMBAT_UNIVERSAL_V4_PREVIEW_NO_DISPATCH',{
   expectedActorId=actor.actorId,
   expectedTargetActorId=scene.targetActorId,
   routeHint='COMBAT_REVIEW_ONLY',
   modelBoundaryStatus=review.status,
   proposedEngineAction=preview.engineActionName,
   responseStringPreview=preview.responseStringPreview,
   actorTargetSourceOnlyRanked=true,
   nativePermissionAbsent=true})
end

function M.status()
 return report('UNINSTALLED_NATIVE_ACTION_BRIDGE_SOURCE_ONLY',{
  pendingCount=0,ordersAttempted=M.ordersAttempted,
  mockOrFutureQueueCalls=M.queueCalls,
  nativeAction472SourceVerified=true,
  currentGameNativeAction472Compiled=false,
  nativeRoundAndManualEPSLiveVerified=false,
  alternateEffectiveStatsLiveVerified=false})
end
return M
