"""Guarded V5L #179 source and receipt, no local Windows game."""
from pathlib import Path
import ast,hashlib,importlib.util,json
ROOT=Path("BGXAI/BUILD/WEAPON_INVENTORY_HIT_CHANCE_RO_V1_20261205")
PREV=ROOT/"M_BGXAW_V5K_TARGET_MELEE_SOURCE_ONLY.lua"
NEXT=ROOT/"M_BGXAW_V5L_TARGET_RESIST_SOURCE_ONLY.lua"
MODULE=Path("BGXAI/UPDATER_V2/BGXAI_MODULE209_V5L_RADAR_RESIST_GUARDED.py")
OLD_SHA="1a5ae780c0ed90abdbc8233778cc2aa18508ec2fb410d03633ecb4a4166eeaf4"
NEW_SHA="3174b48289836973a2565df9072f5649d4eb0ca026280ca4756092fd7160e084"
assert hashlib.sha256(PREV.read_bytes()).hexdigest()==OLD_SHA
assert hashlib.sha256(NEXT.read_bytes()).hexdigest()==NEW_SHA
assert len(NEXT.read_bytes())==64022
source=MODULE.read_text(encoding="utf8")
ast.parse(source)
for term in (
 "BGXAI_UPDATE.cmd",
 "BGXAI_V5L_RADAR_RESIST_LAST179_GUARDED_V1",
 'PARENT_PROOF="BGXV5K/PROOF.json"',
 'PROOF="BGXV5L/PROOF.json"',
 'OPEN="INSTALL_BGXAI_V5L_RADAR_RESIST_GUARDED"',
 'INSTALL="INSTALL_BGXAI_V5L_RADAR_RESIST_LAST179"',
 'ROLLBACK="ROLLBACK_BGXAI_V5L_LAST179_ONLY"',
 "HOLD_V5L_TYPED_INSTALL_REQUIRED",
 "HOLD_V5L_TYPED_LAST_ONLY_ROLLBACK_REQUIRED",
 'len(h)!=178 or not LAST_V5K.match(h[-1])',
 'len(h)!=179 or not LAST_V5L.match(h[-1])',
 '"baseWeiDUCount":178','"newWeiDUComponent":179',
 "noAutoRetry","noAutoRollback"):
 assert term in source,term
spec=importlib.util.spec_from_file_location("bgxai209",MODULE)
mod=importlib.util.module_from_spec(spec);spec.loader.exec_module(mod)
assert mod.SCHEMA=="BGXAI_V5L_RADAR_RESIST_LAST179_GUARDED_V1"
assert mod.OLD_SHA==OLD_SHA and mod.NEW_SHA==NEW_SHA and mod.NEW_BYTES==64022
assert mod.source()==NEXT.read_bytes()
# Mock user's exact V5K #178 proof; no game/process/filesystem access.
hist=["~X/SETUP-X.TP2~ #0 #0"]*171+[
 f"~BGX{step}/SETUP-BGX{step}.TP2~ #0 #0"
 for step in ("V5E","V5F","V5G","V5H","V5I","V5J","V5K")
]
assert len(hist)==178
proof={
"schema":"BGXAI_V5K_TARGET_MELEE_LAST178_GUARDED_V1",
"status":"V5K_TARGET_MELEE_INSTALLED_AWAITING_GAMEPLAY",
"installed":True,"userApproved":True,"baseWeiDUCount":177,
"newWeiDUComponent":178,"installedLuaSha256":OLD_SHA,
"classBcsSha256Unchanged":mod.CLASS_SHA,
"previousComponentPreserved":True,"existingOwnerReused":True,
"newOwnerAdded":False,"newListenerAdded":False,
"noActionCancellation":True,"stockFindTrapsScriptUnchanged":True,
"hitChanceProbeOnlyIdleTrigger":True,
"probeCandidatesNeverEquipped":True,"probeCandidatesNeverSelected":True,
"immunityOptionalForHitChance":True,"fistRecoveryEnabled":True,
"unarmedIdleMeleeRescueEnabled":True,
"targetMeleeHitChanceSwitchEnabled":True,
"baselineSnapshot":{
 mod.LUA:"86a31b71da06de3fd32a9b40acd2412d7c1ef8f6b20dbfd2b691046db417adac",
 mod.CLASS:mod.CLASS_SHA}
}
oldread,oldhist,oldsha=mod.read,mod.history,mod.sha
mod.history=lambda game:hist[:]
mod.read=lambda path,required=True:json.dumps(proof).encode() if str(path).replace("\\","/").endswith("BGXV5K/PROOF.json") else oldread(path,required)
expected={mod.LUA:OLD_SHA,mod.CLASS:mod.CLASS_SHA,
 mod.DPLAYER:mod.DPLAYER_SHA,mod.DPLAYER2:mod.DPLAYER2_SHA,
 mod.DPLAYER3:mod.DPLAYER3_SHA,mod.WTASIGHT:mod.WTASIGHT_SHA}
mod.sha=lambda path,required=True:next(
 (v for name,v in expected.items() if str(path).replace("\\","/").endswith(name)),None)
game=Path("/NO-WINDOWS-GAME")
assert mod.predecessor(game)["count"]==178
proof["targetMeleeHitChanceSwitchEnabled"]=False
try: mod.predecessor(game)
except mod.Hold as e: assert str(e)=="HOLD_V5L_V5K_PARENT_PROOF_MISMATCH",str(e)
else: raise AssertionError("parent proof tamper must HOLD")
proof["targetMeleeHitChanceSwitchEnabled"]=True
hist[-1]="~BGXV5J/SETUP-BGXV5J.TP2~ #0 #0"
try: mod.predecessor(game)
except mod.Hold as e: assert str(e)=="HOLD_V5L_REQUIRES_EXACT_V5K_LAST178",str(e)
else: raise AssertionError("unexpected WeiDU parent must HOLD")
mod.read,mod.history,mod.sha=oldread,oldhist,oldsha
print("PASS module209: existing onefile, immutable source, exact parent #178, fail-closed, no auto rollback")
print("module209 SHA256",hashlib.sha256(MODULE.read_bytes()).hexdigest())
print("module209 bytes",len(MODULE.read_bytes()))
