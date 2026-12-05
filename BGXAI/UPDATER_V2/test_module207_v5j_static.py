"""V5J source-only guarded module207 checks. No game writes or WeiDU run."""
from pathlib import Path
import ast,hashlib,importlib.util,json
ROOT=Path("BGXAI/BUILD/WEAPON_INVENTORY_HIT_CHANCE_RO_V1_20261205")
SCRIPT=Path("BGXAI/UPDATER_V2/BGXAI_MODULE207_V5J_FIST_RECOVERY_GUARDED.py")
OLD=ROOT/"M_BGXAW_V5I_API_GATE_SOURCE_ONLY.lua"
NEW=ROOT/"M_BGXAW_V5J_FIST_RESCUE_SOURCE_ONLY.lua"
OLD_SHA="2408edfb14b5a79f1b13080b06be85b832c64d8c796b3eb93a60c6f6477879a4"
NEW_SHA="86a31b71da06de3fd32a9b40acd2412d7c1ef8f6b20dbfd2b691046db417adac"
assert hashlib.sha256(OLD.read_bytes()).hexdigest()==OLD_SHA
assert hashlib.sha256(NEW.read_bytes()).hexdigest()==NEW_SHA
assert len(NEW.read_bytes())==54537
text=SCRIPT.read_text(encoding="utf-8")
ast.parse(text)
for tok in (
 'BGXAI_UPDATE.cmd',
 'PARENT_PROOF="BGXV5I/PROOF.json"',
 'PROOF="BGXV5J/PROOF.json"',
 'OPEN="INSTALL_BGXAI_V5J_FIST_RECOVERY_GUARDED"',
 'INSTALL="INSTALL_BGXAI_V5J_FIST_RECOVERY_LAST177"',
 'ROLLBACK="ROLLBACK_BGXAI_V5J_LAST177_ONLY"',
 'HOLD_V5J_TYPED_INSTALL_REQUIRED',
 'HOLD_V5J_TYPED_LAST_ONLY_ROLLBACK_REQUIRED',
 'len(h)!=176 or not LAST_V5I.match(h[-1])',
 'len(h)!=177 or not LAST_V5J.match(h[-1])',
 'not LAST_V5I.match(h[-2])',
 '"baseWeiDUCount":176',
 '"newWeiDUComponent":177',
 'noAutoRetry','noAutoRollback',
):
 assert tok in text,tok
assert text.count('"baseWeiDUCount":176')==2
assert "ClearActions(" not in NEW.read_text(encoding="utf-8")
spec=importlib.util.spec_from_file_location("guarded_v5j",SCRIPT)
mod=importlib.util.module_from_spec(spec)
spec.loader.exec_module(mod)
assert mod.SCHEMA=="BGXAI_V5J_FIST_RECOVERY_LAST177_GUARDED_V1"
assert mod.OLD_SHA==OLD_SHA and mod.NEW_SHA==NEW_SHA and mod.NEW_BYTES==54537
assert mod.source()==NEW.read_bytes()
# Simulated exact Windows parent receipt: no access to user's game.
hist=["~X/SETUP-X.TP2~ #0 #0"]*171+[
 f"~BGX{stage}/SETUP-BGX{stage}.TP2~ #0 #0" for stage in ("V5E","V5F","V5G","V5H","V5I")
]
assert len(hist)==176
proof={
 "schema":"BGXAI_V5I_OPTIONAL_IMMUNITY_LAST176_GUARDED_V1",
 "status":"V5I_OPTIONAL_IMMUNITY_INSTALLED_AWAITING_GAMEPLAY",
 "installed":True,"userApproved":True,
 "baseWeiDUCount":175,"newWeiDUComponent":176,
 "installedLuaSha256":OLD_SHA,"classBcsSha256Unchanged":mod.CLASS_SHA,
 "previousComponentPreserved":True,"existingOwnerReused":True,
 "newOwnerAdded":False,"newListenerAdded":False,
 "noActionCancellation":True,"stockFindTrapsScriptUnchanged":True,
 "hitChanceProbeOnlyIdleTrigger":True,"probeCandidatesNeverEquipped":True,
 "probeCandidatesNeverSelected":True,"immunityOptionalForHitChance":True,
 "baselineSnapshot":{
    mod.LUA:"4b149bd7969dddcd435087d037ac607ed374eaa5837324dc2dec5ceca24dcb6b",
    mod.CLASS:mod.CLASS_SHA,
 }
}
actual_hist,actual_read,actual_sha=mod.history,mod.read,mod.sha
mod.history=lambda game:hist[:]
mod.read=lambda path,required=True: json.dumps(proof).encode() if str(path).replace("\\","/").endswith("BGXV5I/PROOF.json") else actual_read(path,required)
expected={mod.LUA:OLD_SHA,mod.CLASS:mod.CLASS_SHA,mod.DPLAYER:mod.DPLAYER_SHA,
          mod.DPLAYER2:mod.DPLAYER2_SHA,mod.DPLAYER3:mod.DPLAYER3_SHA,
          mod.WTASIGHT:mod.WTASIGHT_SHA}
mod.sha=lambda path,required=True: next(
 (v for key,v in expected.items() if str(path).replace("\\","/").endswith(key)),None)
fake=Path("/TEST_NONEXISTENT_WINDOWS_GAME")
assert mod.predecessor(fake)["count"]==176
proof["newWeiDUComponent"]=175
try: mod.predecessor(fake)
except mod.Hold as e: assert str(e)=="HOLD_V5J_V5I_PARENT_PROOF_MISMATCH"
else: raise AssertionError("parent proof tamper must HOLD")
proof["newWeiDUComponent"]=176
hist[-1]="~BGXV5H/SETUP-BGXV5H.TP2~ #0 #0"
try: mod.predecessor(fake)
except mod.Hold as e: assert str(e)=="HOLD_V5J_REQUIRES_EXACT_V5I_LAST176"
else: raise AssertionError("wrong WeiDU parent must HOLD")
mod.history,mod.read,mod.sha=actual_hist,actual_read,actual_sha
print("PASS V5J module207: pinned source, exact WeiDU 176->177, parent proof gate, no auto rollback")
print("module207 SHA256",hashlib.sha256(SCRIPT.read_bytes()).hexdigest())
print("module207 bytes",len(SCRIPT.read_bytes()))
