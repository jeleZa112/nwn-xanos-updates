"""V5L single-owner source gates: native current-target derived-stat API, no offsets."""
from pathlib import Path
import hashlib
root=Path("BGXAI/BUILD/WEAPON_INVENTORY_HIT_CHANCE_RO_V1_20261205")
parent=(root/"M_BGXAW_V5K_TARGET_MELEE_SOURCE_ONLY.lua").read_bytes()
candidate=(root/"M_BGXAW_V5L_TARGET_RESIST_SOURCE_ONLY.lua").read_bytes()
assert hashlib.sha256(parent).hexdigest()=="1a5ae780c0ed90abdbc8233778cc2aa18508ec2fb410d03633ecb4a4166eeaf4"
p,c=parent.decode(),candidate.decode()
assert c.endswith(p[:10]) is False # file is extended, not accidentally identical
assert c.count("rawset(_G,'BGXAI_V4ActionGate'")==p.count("rawset(_G,'BGXAI_V4ActionGate'")==1
assert c.count("rawset(_G,'BGXAI_V4ActionRun'")==p.count("rawset(_G,'BGXAI_V4ActionRun'")==1
assert c.count("EEex_Action_QueueResponseStringOnAIBase")==p.count("EEex_Action_QueueResponseStringOnAIBase")
for forbidden in ("ClearActions(","Stop()","EEex_Action_AddSpriteStartedActionListener(","ExecuteResponseStringAsAIBaseInstantly(",
                  "EEex_Action_ExecuteResponseStringAsAIBaseInstantly(","ReadProcessMemory(", "OpenProcess(", "0x1DC8"):
 assert forbidden not in c,forbidden
for required in (
 "local function targetResistSnapshot(target)",
 "local function exactMeleeDamageType(itemName,meta)",
 "local function targetResistanceMeleeSwitch(actor,targetObj,targetId,first,selected,phase)",
 "fld(target,'getActiveStats')",
 "m_nResistPiercing","m_nResistCrushing","m_nResistSlashing","m_nResistMissile",
 "readU16(ability+0x1c)",
 "typeId=1,4",
 "oldRes>=100 and resistance<=50",
 "rank.pips>=oldRank.pips and delta>=50 and resistance<=25",
 "targetMeleeSwitch(actor,targetObj,target,a,sel,phase) or",
 "targetResistanceMeleeSwitch(actor,targetObj,target,a,sel,phase)",
 "combatTargetId(actor)~=targetId",
 "not combatSafe(actor)",
):
 assert required in c,required
# The V5K portion is identical modulo the bounded new header and one inserted
# helper before the exact V5K scorer, plus one short 'or' expression.
head_end=c.index("-- BGXAI V5K SOURCE ONLY:")
header=c[:head_end]
assert "BG2RadarOverlay" in header
base=c[head_end:]
first=base.index("-- BG2 Radar Overlay (MIT")
last=base.index("-- V5K: only switch",first)
helper=base[first:last]
assert helper.count("local function targetResistanceMeleeSwitch(")==1
base=base[:first]+base[last:]
new_join="local better=targetMeleeSwitch(actor,targetObj,target,a,sel,phase) or\\n   targetResistanceMeleeSwitch(actor,targetObj,target,a,sel,phase)"
old_join="local better=targetMeleeSwitch(actor,targetObj,target,a,sel,phase)"
assert base.count(new_join.replace("\\n","\n"))==1
base=base.replace(new_join.replace("\\n","\n"),old_join)
assert base==p,"Unexpected drift outside bounded V5L helper and scorer call"
assert "licensed" not in helper # no code copied from the radar
print("PASS V5L reviewed delta from immutable V5K, same native action owner, no external process")
print("V5L SHA256",hashlib.sha256(candidate).hexdigest())
print("V5L bytes",len(candidate))
