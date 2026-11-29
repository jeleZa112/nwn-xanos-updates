local M=dofile("BGXAI/BUILD/WEAPON_INVENTORY_CONSERVATION_V1_20261126/BGXAI_TRANSFER_CONSERVATION_RO_V1.lua")
local n=0
local function t(name,fn)
 local ok,err=pcall(fn);assert(ok,name..": "..tostring(err));n=n+1;print("PASS "..name)
end
local function item(s,r,count)
 return {slot=s,status="PRESENT_RAW",resref=r,flagsRaw=1,
  useCount1Raw=count or 2,useCount2Raw=3,useCount3Raw=4}
end
local function snapshot()
 local x={status="TOPLEVEL_SLOTS_RAW_NOT_INSTANCE_PROOF",actorId=123,sessionToken="SESSA",sequence=10,slots={}}
 for s=0,38 do x.slots[s]={slot=s,status="EMPTY"} end
 x.slots[18]=item(18,"HAMM01")
 x.slots[35]=item(35,"BOW05")
 x.slots[12]=item(12,"AROW01",22)
 return x
end
local function clone(x)
 local y={status=x.status,actorId=x.actorId,sessionToken=x.sessionToken,sequence=11,slots={}}
 for s,v in pairs(x.slots) do
  y.slots[s]={};for k,z in pairs(v) do y.slots[s][k]=z end
 end
 return y
end
local function data()
 local b=snapshot();local a=clone(b)
 a.slots[36]=a.slots[18];a.slots[36].slot=36
 -- Must mutate ONLY new snapshot to avoid corrupting before.
 a.slots[18]={slot=18,status="EMPTY"}
 return b,a,{actorId=123,sourceSlot=18,targetSlot=36,resref="HAMM01",sessionToken="SESSA",beforeSequence=10,afterSequence=11}
end
local function check(x)
 assert(x.ordersSent==0 and x.executable==false and x.dispatchAuthorized==false
 and x.inventoryMoveAuthorized==false and x.weaponSwitchAuthorized==false
 and x.rollbackAuthorized==false and x.gameModified==false
 and x.engineTransferSemanticsVerified==false and x.liveEvidenceVerified==false)
end
t("exact_item_move_conserves_all_slots",function()
 local b,a,e=data();local x=M.verify(b,a,e)
 assert(x.status=="OBSERVED_EXACT_TOPLEVEL_CONSERVATION_ADVICE_ONLY"
 and x.topLevelConservationMatches and x.itemFlagsAndChargesUnchanged)
 check(x)
end)
t("nil_fails_closed",function()
 local x=M.verify();assert(x.status=="HOLD_INCOMPLETE_OR_CROSS_ACTOR");check(x)
end)
t("source_not_emptied",function()
 local b,a,e=data();a.slots[18]=item(18,"HAMM01")
 local x=M.verify(b,a,e);assert(x.status=="HOLD_SOURCE_NOT_EMPTIED");check(x)
end)
t("missing_destination",function()
 local b,a,e=data();a.slots[36]={slot=36,status="EMPTY"}
 local x=M.verify(b,a,e)
 assert(x.status=="HOLD_DESTINATION_ITEM_CHANGED_OR_MISSING");check(x)
end)
t("changed_charges",function()
 local b,a,e=data();a.slots[36].useCount1Raw=1
 local x=M.verify(b,a,e);assert(x.status=="HOLD_DESTINATION_ITEM_CHANGED_OR_MISSING");check(x)
end)
t("changed_flags",function()
 local b,a,e=data();a.slots[36].flagsRaw=9
 local x=M.verify(b,a,e);assert(x.status=="HOLD_DESTINATION_ITEM_CHANGED_OR_MISSING");check(x)
end)
t("unrelated_ammo_consumed",function()
 local b,a,e=data();a.slots[12].useCount1Raw=20
 local x=M.verify(b,a,e);assert(x.status=="HOLD_UNRELATED_ITEM_CHANGED" and x.unexpectedSlot==12);check(x)
end)
t("unrelated_shield_changed",function()
 local b,a,e=data();a.slots[9]=item(9,"SHLD03A")
 local x=M.verify(b,a,e);assert(x.status=="HOLD_UNRELATED_ITEM_CHANGED" and x.unexpectedSlot==9);check(x)
end)
t("cross_actor",function()
 local b,a,e=data();a.actorId=124
 local x=M.verify(b,a,e);assert(x.status=="HOLD_INCOMPLETE_OR_CROSS_ACTOR");check(x)
end)
t("duplicate_same_resref",function()
 local b,a,e=data();b.slots[19]=item(19,"HAMM01");a.slots[19]=item(19,"HAMM01")
 local x=M.verify(b,a,e);assert(x.status=="HOLD_DUPLICATE_OR_UNPROVEN_INSTANCE");check(x)
end)
t("occupied_target",function()
 local b,a,e=data();b.slots[36]=item(36,"STAF01")
 local x=M.verify(b,a,e);assert(x.status=="HOLD_PRECONDITION_NOT_MET");check(x)
end)
t("bad_source_slot",function()
 local b,a,e=data();e.sourceSlot=15
 local x=M.verify(b,a,e);assert(x.status=="HOLD_INCOMPLETE_OR_CROSS_ACTOR");check(x)
end)
t("bad_target_slot",function()
 local b,a,e=data();e.targetSlot=34
 local x=M.verify(b,a,e);assert(x.status=="HOLD_INCOMPLETE_OR_CROSS_ACTOR");check(x)
end)
t("incomplete_equipment_map",function()
 local b,a,e=data();a.slots[17]=nil
 local x=M.verify(b,a,e);assert(x.status=="HOLD_INCOMPLETE_OR_CROSS_ACTOR");check(x)
end)
t("unknown_item_fields",function()
 local b,a,e=data();a.slots[36].flagsRaw=nil
 local x=M.verify(b,a,e);assert(x.status=="HOLD_INCOMPLETE_OR_CROSS_ACTOR");check(x)
end)
t("unexpected_new_item",function()
 local b,a,e=data();a.slots[20]=item(20,"SW1H04")
 local x=M.verify(b,a,e);assert(x.status=="HOLD_UNRELATED_ITEM_CHANGED");check(x)
end)
 t("cross_session_snapshot",function()
 local b,a,e=data();a.sessionToken="SESSB"
 local x=M.verify(b,a,e);assert(x.status=="HOLD_INCOMPLETE_OR_CROSS_ACTOR");check(x)
end)
t("reversed_sequence",function()
 local b,a,e=data();a.sequence=9;e.afterSequence=9
 local x=M.verify(b,a,e);assert(x.status=="HOLD_INCOMPLETE_OR_CROSS_ACTOR");check(x)
end)
t("stale_expected_sequence",function()
 local b,a,e=data();e.afterSequence=12
 local x=M.verify(b,a,e);assert(x.status=="HOLD_INCOMPLETE_OR_CROSS_ACTOR");check(x)
end)
-- Reuse this SOURCE-ONLY conservation verifier for V5B quiver and
-- shield destinations; never touch an installed game or invoke XEquipItem.
local function staged(kind,dest,resref,quantity)
 local b=snapshot()
 b.slots[18]=item(18,resref,quantity)
 local a=clone(b)
 local itemAfter={}
 for k,v in pairs(b.slots[18]) do itemAfter[k]=v end
 itemAfter.slot=dest
 a.slots[dest]=itemAfter
 a.slots[18]={slot=18,status="EMPTY"}
 return b,a,{actorId=123,sourceSlot=18,targetSlot=dest,
  resref=resref,kind=kind,sessionToken="SESSA",
  beforeSequence=10,afterSequence=11}
end
t("ammo_to_empty_quiver11_full_conservation",function()
 local b,a,e=staged("AMMO",11,"AROW02",33)
 local x=M.verify(b,a,e)
 assert(x.status=="OBSERVED_EXACT_TOPLEVEL_CONSERVATION_ADVICE_ONLY"
  and x.topLevelConservationMatches and x.itemFlagsAndChargesUnchanged
  and x.moveKind=="AMMO")
 check(x)
end)
t("ammo_to_empty_quiver14_full_conservation",function()
 local b,a,e=staged("AMMO",14,"BOLT01",19)
 local x=M.verify(b,a,e)
 assert(x.status=="OBSERVED_EXACT_TOPLEVEL_CONSERVATION_ADVICE_ONLY"
  and x.moveKind=="AMMO")
 check(x)
end)
t("shield_to_empty_offhand9_full_conservation",function()
 local b,a,e=staged("SHIELD",9,"SHLD03A",0)
 local x=M.verify(b,a,e)
 assert(x.status=="OBSERVED_EXACT_TOPLEVEL_CONSERVATION_ADVICE_ONLY"
  and x.moveKind=="SHIELD")
 check(x)
end)
t("quiver_ignores_unspecified_move_kind_fail_closed",function()
 local b,a,e=staged(nil,11,"AROW02",20)
 local x=M.verify(b,a,e)
 assert(x.status=="HOLD_INCOMPLETE_OR_CROSS_ACTOR");check(x)
end)
t("shield_ignores_unspecified_move_kind_fail_closed",function()
 local b,a,e=staged(nil,9,"SHLD03A",0)
 local x=M.verify(b,a,e)
 assert(x.status=="HOLD_INCOMPLETE_OR_CROSS_ACTOR");check(x)
end)
t("ammo_item_cannot_declare_melee_for_quiver",function()
 local b,a,e=staged("MELEE",11,"AROW02",20)
 local x=M.verify(b,a,e)
 assert(x.status=="HOLD_INCOMPLETE_OR_CROSS_ACTOR");check(x)
end)
t("shield_kind_rejected_for_quiver",function()
 local b,a,e=staged("SHIELD",13,"SHLD03A",0)
 local x=M.verify(b,a,e)
 assert(x.status=="HOLD_INCOMPLETE_OR_CROSS_ACTOR");check(x)
end)
t("ammo_kind_rejected_for_shield_slot",function()
 local b,a,e=staged("AMMO",9,"AROW02",20)
 local x=M.verify(b,a,e)
 assert(x.status=="HOLD_INCOMPLETE_OR_CROSS_ACTOR");check(x)
end)
t("item_kind_cannot_equip_implicit_fist_slot10",function()
 local b,a,e=staged("SHIELD",10,"SHLD03A",0)
 local x=M.verify(b,a,e)
 assert(x.status=="HOLD_INCOMPLETE_OR_CROSS_ACTOR");check(x)
end)
t("ammo_stack_count_changed_during_quiver_transfer",function()
 local b,a,e=staged("AMMO",11,"AROW02",30)
 a.slots[11].useCount1Raw=29
 local x=M.verify(b,a,e)
 assert(x.status=="HOLD_DESTINATION_ITEM_CHANGED_OR_MISSING");check(x)
end)
t("shield_flags_changed_during_equip",function()
 local b,a,e=staged("SHIELD",9,"SHLD03A",0)
 a.slots[9].flagsRaw=9
 local x=M.verify(b,a,e)
 assert(x.status=="HOLD_DESTINATION_ITEM_CHANGED_OR_MISSING");check(x)
end)
t("quiver_move_with_different_other_quiver_is_hold",function()
 local b,a,e=staged("AMMO",11,"AROW02",30)
 a.slots[12].useCount1Raw=21
 local x=M.verify(b,a,e)
 assert(x.status=="HOLD_UNRELATED_ITEM_CHANGED" and x.unexpectedSlot==12);check(x)
end)
t("shield_move_with_unrelated_weapon_loss_is_hold",function()
 local b,a,e=staged("SHIELD",9,"SHLD03A",0)
 a.slots[35]={slot=35,status="EMPTY"}
 local x=M.verify(b,a,e)
 assert(x.status=="HOLD_UNRELATED_ITEM_CHANGED" and x.unexpectedSlot==35);check(x)
end)
t("quiver_move_to_occupied_destination_is_hold",function()
 local b,a,e=staged("AMMO",11,"AROW02",30)
 b.slots[11]=item(11,"BOLT01",6)
 local x=M.verify(b,a,e)
 assert(x.status=="HOLD_PRECONDITION_NOT_MET");check(x)
end)
t("duplicate_ammo_resref_across_quiver_and_backpack_is_hold",function()
 local b,a,e=staged("AMMO",11,"AROW01",30)
 local x=M.verify(b,a,e)
 assert(x.status=="HOLD_DUPLICATE_OR_UNPROVEN_INSTANCE");check(x)
end)
print("BGXAI item conservation "..n.." pure model tests PASS")
