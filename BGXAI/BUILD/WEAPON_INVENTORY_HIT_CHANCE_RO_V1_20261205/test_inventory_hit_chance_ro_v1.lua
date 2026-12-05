local root="BGXAI/BUILD/WEAPON_INVENTORY_HIT_CHANCE_RO_V1_20261205/"
local M=dofile(root.."BGXAI_WEAPON_INVENTORY_HIT_CHANCE_RO_V1.lua")
local V4=dofile("BGXAI/BUILD/WEAPON_INVENTORY_PRIORITY_V4_20261126/BGXAI_BACKPACK16_PRIORITY_RO_V4.lua")
local n=0
local function test(name,fn)
 local ok,e=pcall(fn);assert(ok,name..": "..tostring(e))
 n=n+1;print("PASS INVENTORY HIT CHANCE "..n.." "..name)
end
local function item(name,flags,a,b,c)
 return {cResRef={get=function()return name end},m_flags=flags or 0,
  m_useCount1=a or 0,m_useCount2=b or 0,m_useCount3=c or 0}
end
local function fixture()
 local objects={}
 local raw={status="TOPLEVEL0_38_AND_R37_STABLE_ADVICE_ONLY",actorId=1001,
  rawInventoryDoubleRead=true,r37QuickQuiverOffhandMatched=true,
  nativeAbility0Source="EEEX117_ENGINE_CITEM_FIRST_ABILITY_RAW",
  nativeAbility0EEexVersionAssumed="v1.1.7",nativeAbility0={},
  nativeAbility0Count=0,nativeAbility0SingleCount=0,nativeAbility0MultiUnsafeCount=0,
  engineFinalAlternateAPRVerified=false,nativeItemInstanceAuthenticated=false,nativeResourceShaVerified=false,
  dispatchAuthorized=false,inventoryMoveAuthorized=false,
  backpack={slots={}},quick={},other={}}
 for s=0,38 do
  local x={slot=s,status="EMPTY"}
  if s>=18 and s<=33 then raw.backpack.slots[s]=x
  elseif s>=35 and s<=38 then raw.quick[s]=x else raw.other[s]=x end
 end
 local r3={inventoryLinkSchema="BGXAI_R3_R37_TOPLEVEL_ITM_JOIN_SOURCE_ONLY_V1",
  sourceKind="CURRENT_GAME",status="ITM_NATIVE_ALL_ITEMS_RAW_READ",
  nativeRuntimeInventorySnapshotAuthenticated=false,nativeCurrentAlternativeAPRVerified=false,
  dispatchAuthorized=false,inventoryTransferAuthorized=false,inventoryRawMap={},items={}}
 local function add(s,name,attack,prof,abilityCount,flags,a,b,c)
  objects[s]=item(name,flags,a,b,c)
  local x={slot=s,status="PRESENT_RAW",resref=name,flagsRaw=flags or 0,
   useCount1Raw=a or 0,useCount2Raw=b or 0,useCount3Raw=c or 0}
  if s>=18 and s<=33 then raw.backpack.slots[s]=x
  elseif s>=35 and s<=38 then raw.quick[s]=x else raw.other[s]=x end
  if (s>=18 and s<=33) or (s>=35 and s<=38) then
   local abilities={}
   for i=1,abilityCount do abilities[i]={attackTypeRaw=i==1 and attack or 0} end
   raw.nativeAbility0[s]={slot=s,resref=name,abilityCountRaw=abilityCount,
    firstAbilityAttackTypeRaw=abilityCount==1 and attack or nil,
    proficiencyIdRaw=abilityCount==1 and prof or nil,
    status=abilityCount>1 and "SKIP_MULTIPLE_ABILITIES_UNSAFE_EEEX117_STRIDE" or
     ((attack==1 or attack==2) and "SINGLE_PHYSICAL_ATTACK_ABILITY_RAW" or "SKIP_NONPHYSICAL_ABILITY_RAW"),
    engineFinalAlternateAPRVerified=false}
   raw.nativeAbility0Count=raw.nativeAbility0Count+1
   if abilityCount==1 then raw.nativeAbility0SingleCount=raw.nativeAbility0SingleCount+1
   else raw.nativeAbility0MultiUnsafeCount=raw.nativeAbility0MultiUnsafeCount+1 end
   r3.items[name]={item={schema="BGXAI_ITM_RAW_V1",rawOnly=true,itemTypeRaw=1,
    proficiencyIdRaw=prof,abilities=abilities},provenance={origin="CURRENT_GAME_BIFF"}}
  end
 end
 add(18,"HAMM01",1,97,1)
 add(19,"SW1H04",1,101,1)
 add(20,"XBOW01",2,104,1)
 add(21,"SPELL01",0,0,1)
 add(22,"MULTI01",1,97,2)
 add(23,"CHARGE1",1,97,1,0,1,0,0)
 add(24,"FLAGGED",1,97,1,2,0,0,0)
 add(25,"DUPL01",1,97,1)
 add(26,"DUPL01",1,97,1)
 add(35,"BOW05",2,104,1)
 for s=0,38 do
  local x=(s>=18 and s<=33) and raw.backpack.slots[s] or
   ((s>=35 and s<=38) and raw.quick[s] or raw.other[s])
  r3.inventoryRawMap[tostring(s)]={slot=s,status=x.status,resref=x.resref}
 end
 local items={get=function(_,s)return objects[s] end}
 local source={m_id=1001,m_bAllowEffectListCall=1,m_curAction={m_actionID=105},
  m_queuedActions={m_nCount=0},m_equipment={m_selectedWeapon=35,
   m_selectedWeaponAbility=0,m_items=items}}
 local target={m_id=2002}
 local action={m_actionID=105,m_acteeID={m_Instance=2002}}
 local r37={schema="BGXAI_R27_SINGLE_CALLBACK_SELECTED_RO_V1",
  status="CURRENT_SELECTED_SAME_CALLBACK_SOURCE_CANDIDATE",actor=1001,actionRaw=105,
  selectedWeaponRaw=35,selectedAbilityRaw=0,queuedActionsRaw=0,
  sameLuaListenerInvocation=true,queueSnapshotStable=true,actionContextSnapshotStable=true,
  rawInventoryDoubleReadConsistent=true,selectedDerivedStatsDoubleReadConsistent=true,
  dispatchAuthorized=false,ordersSent=0,actionOriginVerified=false,manualEpsQueueVerified=false}
 local calls={hit={},immune={}}
 local chances={BOW05=60,HAMM01=85,SW1H04=75,XBOW01=55,DUPL01=50}
 local immune={BOW05=false,HAMM01=true,SW1H04=false,XBOW01=false,DUPL01=false}
 local eeex={
  GetWeaponHitChance=function(src,tgt,w,a,left)
   assert(src==source and tgt==target and left==false)
   local name=w.cResRef.get()
   calls.hit[#calls.hit+1]={resref=name,ability=a}
   return chances[name],"reason:"..name
  end,
  IsImmuneToWeapon=function(src,tgt,slot,w,a)
   assert(src==source and tgt==target and a==0)
   local name=w.cResRef.get()
   calls.immune[#calls.immune+1]={slot=slot,resref=name}
   return immune[name]
  end}
 local context={sessionId="EET_SESSION_1",snapshotId="SNAPSHOT_1",sequence=1,
  actor=1001,targetActor=2002,readOnlyProbeConsent=true,
  sameExistingR27Callback=true,manualEPSBoundaryProven=false,switchAttempted=false}
 return {source=source,target=target,action=action,r37=r37,raw=raw,r3=r3,v4=V4,
  eeex=eeex,context=context,calls=calls,objects=objects}
end
local function run(f)
 return M.inspect(f.source,f.target,f.action,f.eeex,f.r37,f.raw,f.r3,f.v4,f.context)
end
local function safe(x)
 assert(x.installed==false and x.sourceOnly==true and x.readOnly==true)
 assert(x.executable==false and x.dispatchAuthorized==false and x.weaponSwitchAuthorized==false)
 assert(x.inventoryMoveAuthorized==false and x.ordersSent==0 and x.localsWritten==0)
 assert(x.actionQueueCleared==false and x.currentActionPreserved==true and x.actionQueueUntouched==true)
 assert(x.selectionMutated==false and x.inventoryMutated==false and x.gameModified==false)
 assert(x.nativeEvidenceAuthenticated==false and x.effectiveWeaponRankingAuthorized==false)
 assert(x.alternateSlotAPRVerified==false and x.alternateSlotTHAC0Verified==false)
end
test("batch probes three unique physical inventory items",function()
 local f=fixture();local x=run(f);safe(x)
 assert(x.status=="CANDIDATE_HIT_CHANCE_RAW_BATCH_COMPLETE" and x.candidateCount==3)
 assert(x.candidateHitChanceReturnedCount==3 and #f.calls.hit==4 and #f.calls.immune==4)
 assert(x.candidateRows[1].slot==18 and x.candidateRows[1].rawHitChancePercent==85)
 assert(x.candidateRows[1].deltaVsSelectedHitChance==25)
 assert(x.candidateRows[1].rawIsImmuneToWeapon==true)
 assert(x.candidateRows[1].candidateImmunityVerified==false)
 assert(x.candidateRows[1].immunitySlotArgument==36)
end)
test("selected baseline is measured against same target",function()
 local f=fixture();local x=run(f);safe(x)
 assert(x.selectedBaselineHitChancePercent==60 and x.selectedSlot==35)
 assert(f.calls.hit[1].resref=="BOW05")
end)
test("reuse existing V4 ability and proficiency validator",function()
 local f=fixture();local x=run(f);safe(x)
 assert(f.v4.schema=="BGXAI_BACKPACK16_PRIORITY_ADVISORY_V4")
 assert(x.candidatesEnumerated==16)
end)
test("nonphysical multi charged flagged and duplicate items are skipped",function()
 local f=fixture();local x=run(f);safe(x)
 local reasons={};for _,v in ipairs(x.skippedCandidates) do reasons[v.slot]=v.reason end
 assert(reasons[21]=="NATIVE_SINGLE_PHYSICAL_ABILITY_NOT_PROVEN")
 assert(reasons[22]=="NATIVE_SINGLE_PHYSICAL_ABILITY_NOT_PROVEN")
 assert(reasons[23]=="CHARGED_OR_STACKED_ITEM_SKIPPED")
 assert(reasons[24]=="NONSTANDARD_ITEM_FLAGS")
 assert(reasons[25]=="RESREF_NOT_UNIQUE_IN_TOPLEVEL_INVENTORY")
 assert(reasons[26]=="RESREF_NOT_UNIQUE_IN_TOPLEVEL_INVENTORY")
end)
test("wrong actor target or action binding holds before API call",function()
 local f=fixture();f.context.targetActor=9999
 local x=run(f);safe(x);assert(x.status=="HOLD" and #f.calls.hit==0)
end)
test("action target mismatch holds",function()
 local f=fixture();f.action.m_acteeID.m_Instance=3003
 local x=run(f);safe(x);assert(x.status=="HOLD" and #f.calls.hit==0)
end)
test("unsupported action id holds",function()
 local f=fixture();f.action.m_actionID=92
 local x=run(f);safe(x);assert(x.status=="HOLD" and #f.calls.hit==0)
end)
test("nonempty queue holds",function()
 local f=fixture();f.r37.queuedActionsRaw=1
 local x=run(f);safe(x);assert(x.status=="HOLD" and #f.calls.hit==0)
end)
test("unstable derived stats hold",function()
 local f=fixture();f.source.m_bAllowEffectListCall=0
 local x=run(f);safe(x);assert(x.status=="HOLD" and #f.calls.hit==0)
end)
test("selected slot mismatch holds",function()
 local f=fixture();f.source.m_equipment.m_selectedWeapon=36
 local x=run(f);safe(x);assert(x.status=="HOLD" and #f.calls.hit==0)
end)
test("missing R3 item metadata holds",function()
 local f=fixture();f.r3.items.HAMM01=nil
 local x=run(f);safe(x);assert(x.status=="HOLD")
end)
test("R3 and R37 top-level map mismatch holds",function()
 local f=fixture();f.r3.inventoryRawMap["18"].resref="OTHER01"
 local x=run(f);safe(x);assert(x.status=="HOLD")
end)
test("native proficiency mismatch holds",function()
 local f=fixture();f.r3.items.HAMM01.item.proficiencyIdRaw=111
 local x=run(f);safe(x);assert(x.status=="HOLD")
end)
test("one failed candidate API call yields partial batch",function()
 local f=fixture();local old=f.eeex.GetWeaponHitChance
 f.eeex.GetWeaponHitChance=function(src,tgt,w,a,left)
  if w.cResRef.get()=="HAMM01" then error("unsupported") end
  return old(src,tgt,w,a,left)
 end
 local x=run(f);safe(x)
 assert(x.status=="CANDIDATE_HIT_CHANCE_RAW_BATCH_PARTIAL")
 assert(x.candidateHitChanceReturnedCount==2)
 assert(x.candidateRows[1].candidateSlotHitChanceStatus=="GETWEAPONHITCHANCE_CALL_FAILED")
end)
test("invalid hit chance is rejected",function()
 local f=fixture();f.eeex.GetWeaponHitChance=function()return 101,"bad"end
 local x=run(f);safe(x)
 assert(x.status=="CANDIDATE_HIT_CHANCE_RAW_BATCH_PARTIAL" and x.candidateHitChanceReturnedCount==0)
end)
test("immunity slot semantics remain explicitly unverified",function()
 local f=fixture();local x=run(f);safe(x)
 assert(x.candidateImmunitySlotSemanticsVerified==false)
 assert(x.candidateRows[1].immunitySlotArgumentSemanticsVerified==false)
 assert(x.candidateRows[1].candidateImmunityVerified==false)
end)
test("no empty quickslot still permits hit chance but skips candidate immunity",function()
 local f=fixture()
 for s=36,38 do
  local name="FULL0"..s;f.objects[s]=item(name)
  f.raw.quick[s]={slot=s,status="PRESENT_RAW",resref=name,flagsRaw=0,
   useCount1Raw=0,useCount2Raw=0,useCount3Raw=0}
  f.raw.nativeAbility0[s]={slot=s,resref=name,abilityCountRaw=1,
   firstAbilityAttackTypeRaw=1,proficiencyIdRaw=97,
   status="SINGLE_PHYSICAL_ATTACK_ABILITY_RAW",engineFinalAlternateAPRVerified=false}
  f.raw.nativeAbility0Count=f.raw.nativeAbility0Count+1
  f.raw.nativeAbility0SingleCount=f.raw.nativeAbility0SingleCount+1
  f.r3.items[name]={item={schema="BGXAI_ITM_RAW_V1",rawOnly=true,
   proficiencyIdRaw=97,abilities={{attackTypeRaw=1}}}}
  f.r3.inventoryRawMap[tostring(s)]={slot=s,status="PRESENT_RAW",resref=name}
 end
 local x=run(f);safe(x)
 assert(x.status=="CANDIDATE_HIT_CHANCE_RAW_BATCH_COMPLETE")
 assert(x.candidateImmunityReturnedCount==0)
 assert(x.candidateRows[1].candidateImmunityStatus=="NO_EMPTY_QUICKSLOT_FOR_MAINHAND_IMMUNITY_ARGUMENT")
end)
test("selection drift during candidate call holds",function()
 local f=fixture();local old=f.eeex.GetWeaponHitChance;local once=false
 f.eeex.GetWeaponHitChance=function(src,tgt,w,a,left)
  if w.cResRef.get()=="HAMM01" and not once then once=true;src.m_equipment.m_selectedWeapon=36 end
  return old(src,tgt,w,a,left)
 end
 local x=run(f);safe(x);assert(x.status=="HOLD")
end)
test("action drift during candidate call holds",function()
 local f=fixture();local old=f.eeex.GetWeaponHitChance;local once=false
 f.eeex.GetWeaponHitChance=function(src,tgt,w,a,left)
  if w.cResRef.get()=="HAMM01" and not once then once=true;src.m_curAction.m_actionID=92 end
  return old(src,tgt,w,a,left)
 end
 local x=run(f);safe(x);assert(x.status=="HOLD")
end)
test("candidate CItem drift during call holds",function()
 local f=fixture();local old=f.eeex.GetWeaponHitChance;local once=false
 f.eeex.GetWeaponHitChance=function(src,tgt,w,a,left)
  if w.cResRef.get()=="HAMM01" and not once then once=true;w.m_useCount1=1 end
  return old(src,tgt,w,a,left)
 end
 local x=run(f);safe(x);assert(x.status=="HOLD")
end)
test("module180 static catalog joins live R37 map without trusting saved inventory map",function()
 local f=fixture()
 local status={}
 for name in pairs(f.r3.items) do status[name]="ITM_RAW_PARSED_LINKED_RESOURCES_PRESENT" end
 local saved={
  schema="BGXAI_R3_GAM_SAVED_PARTY_STATIC_LUA_V1",
  status="SAVED_PARTY_CATALOG_NON_EXECUTABLE",
  sourceKind="SAVED_GAM_WITH_CURRENT_GAME_RESOURCE_BYTES",
  items=f.r3.items,sourceResourceStatusByResref=status,
  nativeResourceCoverageComplete=true,allPresentInventoryItemsHaveNativeITM=true,
  unresolvedItemsCannotBeRankedOrEquipped=true,liveInventorySnapshotAuthenticated=false,
  alternateSlotEffectiveAprVerified=false,alternateSlotEffectiveThac0Verified=false,
  targetImmunitiesAndProtectionsVerified=false,manualEpsRoundBoundaryVerified=false,
  dispatchAuthorized=false,inventoryMoveAuthorized=false,executable=false,
  gameModified=false,ordersSent=0,chitinSha256=string.rep("a",64),
  gamSha256=string.rep("b",64),
  partyMembers={{partyIndex=0,inventoryRawMapFromSavedGAM={
   [18]={slot=18,status="EMPTY",resref=nil}
  }}}
 }
 f.r3=saved;f.context.currentChitinSha256=saved.chitinSha256
 local x=run(f);safe(x)
 assert(x.status=="CANDIDATE_HIT_CHANCE_RAW_BATCH_COMPLETE")
 assert(x.r3CatalogOrigin=="MODULE180_SAVED_GAM_STATIC_CURRENT_GAME_RESOURCES_PLUS_R37_LIVE_MAP")
 assert(x.catalogGAMSha256==saved.gamSha256)
 assert(x.liveInventoryMapOrigin=="R37_CURRENT_CALLBACK")
 assert(x.savedGamInventoryMapUsed==false)
end)
test("module180 catalog rejects mismatched current chitin hash",function()
 local f=fixture()
 local status={};for name in pairs(f.r3.items) do status[name]="ITM_RAW_PARSED_LINKED_RESOURCES_PRESENT" end
 local saved={schema="BGXAI_R3_GAM_SAVED_PARTY_STATIC_LUA_V1",
  status="SAVED_PARTY_CATALOG_NON_EXECUTABLE",
  sourceKind="SAVED_GAM_WITH_CURRENT_GAME_RESOURCE_BYTES",
  items=f.r3.items,sourceResourceStatusByResref=status,
  nativeResourceCoverageComplete=true,allPresentInventoryItemsHaveNativeITM=true,
  unresolvedItemsCannotBeRankedOrEquipped=true,liveInventorySnapshotAuthenticated=false,
  alternateSlotEffectiveAprVerified=false,alternateSlotEffectiveThac0Verified=false,
  targetImmunitiesAndProtectionsVerified=false,manualEpsRoundBoundaryVerified=false,
  dispatchAuthorized=false,inventoryMoveAuthorized=false,executable=false,
  gameModified=false,ordersSent=0,chitinSha256=string.rep("a",64),
  gamSha256=string.rep("b",64)}
 f.r3=saved;f.context.currentChitinSha256=string.rep("c",64)
 local x=run(f);safe(x)
 assert(x.status=="HOLD" and #f.calls.hit==0)
end)
test("module180 catalog skips a resource with unresolved linked spell",function()
 local f=fixture()
 local status={};for name in pairs(f.r3.items) do status[name]="ITM_RAW_PARSED_LINKED_RESOURCES_PRESENT" end
 local saved={schema="BGXAI_R3_GAM_SAVED_PARTY_STATIC_LUA_V1",
  status="SAVED_PARTY_CATALOG_NON_EXECUTABLE",
  sourceKind="SAVED_GAM_WITH_CURRENT_GAME_RESOURCE_BYTES",
  items=f.r3.items,sourceResourceStatusByResref=status,
  nativeResourceCoverageComplete=true,allPresentInventoryItemsHaveNativeITM=true,
  unresolvedItemsCannotBeRankedOrEquipped=true,liveInventorySnapshotAuthenticated=false,
  alternateSlotEffectiveAprVerified=false,alternateSlotEffectiveThac0Verified=false,
  targetImmunitiesAndProtectionsVerified=false,manualEpsRoundBoundaryVerified=false,
  dispatchAuthorized=false,inventoryMoveAuthorized=false,executable=false,
  gameModified=false,ordersSent=0,chitinSha256=string.rep("a",64),
  gamSha256=string.rep("b",64)}
 saved.sourceResourceStatusByResref.HAMM01="LINKED_SPELL_RESOURCE_UNAVAILABLE"
 f.r3=saved;f.context.currentChitinSha256=saved.chitinSha256
 local x=run(f);safe(x)
 assert(x.status=="CANDIDATE_HIT_CHANCE_RAW_BATCH_COMPLETE")
 assert(x.candidateCount==2)
 local found=false
 for _,row in ipairs(x.skippedCandidates) do
  if row.slot==18 then found=row.reason=="R3_RESOURCE_OR_LINKED_SPELL_NOT_FULLY_PARSED" end
 end
 assert(found)
end)
test("manual EPS and round boundary are never fabricated",function()
 local f=fixture();local x=run(f);safe(x)
 assert(x.manualEPSOriginVerified==false and x.safeRoundBoundaryVerified==false)
end)
test("no hooks or global API registration",function()
 local f=fixture();local before=_G.EEex
 local x=run(f);safe(x);assert(_G.EEex==before and M.installed==false)
end)
print(("INVENTORY HIT CHANCE total %d/%d PASS"):format(n,n))
