"""BGXAI V5K module208 protected no-game installer contract."""
from pathlib import Path
import hashlib,ast,importlib.util,json
ROOT=Path("BGXAI/BUILD/WEAPON_INVENTORY_HIT_CHANCE_RO_V1_20261205")
OLD=ROOT/"M_BGXAW_V5J_FIST_RESCUE_SOURCE_ONLY.lua"
NEW=ROOT/"M_BGXAW_V5K_TARGET_MELEE_SOURCE_ONLY.lua"
MODULE=Path("BGXAI/UPDATER_V2/BGXAI_MODULE208_V5K_TARGET_MELEE_GUARDED.py")
OLD_SHA="86a31b71da06de3fd32a9b40acd2412d7c1ef8f6b20dbfd2b691046db417adac"
NEW_SHA="1a5ae780c0ed90abdbc8233778cc2aa18508ec2fb410d03633ecb4a4166eeaf4"
assert hashlib.sha256(OLD.read_bytes()).hexdigest()==OLD_SHA
assert hashlib.sha256(NEW.read_bytes()).hexdigest()==NEW_SHA
assert len(NEW.read_bytes())==58411
text=MODULE.read_text(encoding="utf8")
ast.parse(text)
for key in (
 "BGXAI_UPDATE.cmd","BGXAI_V5K_TARGET_MELEE_LAST178_GUARDED_V1",
 'PARENT_PROOF="BGXV5J/PROOF.json"',
 'PROOF="BGXV5K/PROOF.json"',
 'OPEN="INSTALL_BGXAI_V5K_TARGET_MELEE_GUARDED"',
 'INSTALL="INSTALL_BGXAI_V5K_TARGET_MELEE_LAST178"',
 'ROLLBACK="ROLLBACK_BGXAI_V5K_LAST178_ONLY"',
 "HOLD_V5K_TYPED_INSTALL_REQUIRED",
 "HOLD_V5K_TYPED_LAST_ONLY_ROLLBACK_REQUIRED",
 'len(h)!=177 or not LAST_V5J.match(h[-1])',
 'len(h)!=178 or not LAST_V5K.match(h[-1])',
 '"baseWeiDUCount":177','"newWeiDUComponent":178',
 "noAutoRetry","noAutoRollback",
 ):
 assert key in text,key
assert text.count('"baseWeiDUCount":177')==2
spec=importlib.util.spec_from_file_location("bgxai_208",MODULE)
mod=importlib.util.module_from_spec(spec);spec.loader.exec_module(mod)
assert mod.SCHEMA=="BGXAI_V5K_TARGET_MELEE_LAST178_GUARDED_V1"
assert mod.OLD_SHA==OLD_SHA and mod.NEW_SHA==NEW_SHA and mod.NEW_BYTES==58411
assert mod.source()==NEW.read_bytes()
# Simulate exact installed V5J receipt, never access user Windows files.
history=["~X/SETUP-X.TP2~ #0 #0"]*171+[
 f"~BGX{stage}/SETUP-BGX{stage}.TP2~ #0 #0"
 for stage in ("V5E","V5F","V5G","V5H","V5I","V5J")
]
assert len(history)==177
proof={
 "schema":"BGXAI_V5J_FIST_RECOVERY_LAST177_GUARDED_V1",
 "status":"V5J_FIST_RECOVERY_INSTALLED_AWAITING_GAMEPLAY",
 "installed":True,"userApproved":True,
 "baseWeiDUCount":176,"newWeiDUComponent":177,
 "installedLuaSha256":OLD_SHA,"classBcsSha256Unchanged":mod.CLASS_SHA,
 "previousComponentPreserved":True,"existingOwnerReused":True,
 "newOwnerAdded":False,"newListenerAdded":False,
 "noActionCancellation":True,"stockFindTrapsScriptUnchanged":True,
 "hitChanceProbeOnlyIdleTrigger":True,
 "probeCandidatesNeverEquipped":True,"probeCandidatesNeverSelected":True,
 "immunityOptionalForHitChance":True,
 "fistRecoveryEnabled":True,"unarmedIdleMeleeRescueEnabled":True,
 "baselineSnapshot":{
   mod.LUA:"2408edfb14b5a79f1b13080b06be85b832c64d8c796b3eb93a60c6f6477879a4",
   mod.CLASS:mod.CLASS_SHA,
 }
}
realread,realhist,realsha=mod.read,mod.history,mod.sha
mod.history=lambda game:history[:]
mod.read=lambda path,required=True:json.dumps(proof).encode() if str(path).replace("\\","/").endswith("BGXV5J/PROOF.json") else realread(path,required)
expected={mod.LUA:OLD_SHA,mod.CLASS:mod.CLASS_SHA,
 mod.DPLAYER:mod.DPLAYER_SHA,mod.DPLAYER2:mod.DPLAYER2_SHA,
 mod.DPLAYER3:mod.DPLAYER3_SHA,mod.WTASIGHT:mod.WTASIGHT_SHA}
mod.sha=lambda path,required=True:next(
 (v for name,v in expected.items() if str(path).replace("\\","/").endswith(name)),None)
fake=Path("/NO-LOCAL-GAME")
assert mod.predecessor(fake)["count"]==177
proof["newWeiDUComponent"]=176
try: mod.predecessor(fake)
except mod.Hold as e: assert str(e)=="HOLD_V5K_V5J_PARENT_PROOF_MISMATCH",str(e)
else: raise AssertionError("tampered V5J proof must STOP")
proof["newWeiDUComponent"]=177
history[-1]="~BGXV5I/SETUP-BGXV5I.TP2~ #0 #0"
try: mod.predecessor(fake)
except mod.Hold as e: assert str(e)=="HOLD_V5K_REQUIRES_EXACT_V5J_LAST177",str(e)
else: raise AssertionError("wrong WeiDU parent must STOP")
mod.read,mod.history,mod.sha=realread,realhist,realsha
print("PASS module208 V5J #177 verified parent, onefile V5K #178 guarded no auto rollback")
print("module208 SHA256",hashlib.sha256(MODULE.read_bytes()).hexdigest())
print("module208 bytes",len(MODULE.read_bytes()))
