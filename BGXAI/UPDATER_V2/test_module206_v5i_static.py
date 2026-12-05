"""Source-only safety and exact V5H(#175)->V5I(#176) transition; no game writes."""
from pathlib import Path
import ast
import hashlib
import importlib.util
import json
import re

root=Path("BGXAI/BUILD/WEAPON_INVENTORY_HIT_CHANCE_RO_V1_20261205")
script=Path("BGXAI/UPDATER_V2/BGXAI_MODULE206_V5I_OPTIONAL_IMMUNITY_GUARDED.py")
newfile=root/"M_BGXAW_V5I_API_GATE_SOURCE_ONLY.lua"
oldfile=root/"M_BGXAW_V5H_HIT_CHANCE_PROBE_SOURCE_ONLY.lua"
assert hashlib.sha256(oldfile.read_bytes()).hexdigest()=="4b149bd7969dddcd435087d037ac607ed374eaa5837324dc2dec5ceca24dcb6b"
assert hashlib.sha256(newfile.read_bytes()).hexdigest()=="2408edfb14b5a79f1b13080b06be85b832c64d8c796b3eb93a60c6f6477879a4"
assert len(newfile.read_bytes())==52925
text=script.read_text(encoding="utf-8")
ast.parse(text)
assert 'BGXAI_UPDATE.cmd' in text
assert 'PARENT_PROOF="BGXV5H/PROOF.json"' in text
assert 'PROOF="BGXV5I/PROOF.json"' in text
assert 'OPEN="INSTALL_BGXAI_V5I_OPTIONAL_IMMUNITY_RO_GUARDED"' in text
assert 'INSTALL="INSTALL_BGXAI_V5I_OPTIONAL_IMMUNITY_LAST176"' in text
assert 'ROLLBACK="ROLLBACK_BGXAI_V5I_LAST176_ONLY"' in text
assert 'HOLD_V5I_TYPED_INSTALL_REQUIRED' in text and 'HOLD_V5I_TYPED_LAST_ONLY_ROLLBACK_REQUIRED' in text
assert text.count('"baseWeiDUCount":175')==2
assert 'len(h)!=175 or not LAST_V5H.match(h[-1])' in text
assert 'len(h)!=176 or not LAST_V5I.match(h[-1])' in text
assert 'not LAST_V5H.match(h[-2])' in text
assert 'if (len(h)!=175 or not LAST_V5H.match(h[-1])' in text
assert 'noAutoRetry' in text and 'noAutoRollback' in text
assert 'm_queuedActions' in newfile.read_text(encoding="utf-8")
assert "probeInventoryHitChance(actor,targetObj,target,a)" in newfile.read_text(encoding="utf-8")
spec=importlib.util.spec_from_file_location("guarded_v5i",script)
m=importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)
assert m.SCHEMA=="BGXAI_V5I_OPTIONAL_IMMUNITY_LAST176_GUARDED_V1"
assert m.OLD_SHA=="4b149bd7969dddcd435087d037ac607ed374eaa5837324dc2dec5ceca24dcb6b"
assert m.NEW_SHA=="2408edfb14b5a79f1b13080b06be85b832c64d8c796b3eb93a60c6f6477879a4"
assert m.NEW_BYTES==52925
assert m.source()==newfile.read_bytes()

# Real predecessor proof field contract, simulated read-only installed snapshot.
parts=["~X/SETUP-PLACEHOLDER.TP2~ #0 #0"]*171
for stage in ["V5E","V5F","V5G","V5H"]:
    parts.append(f"~BGX{stage}/SETUP-BGX{stage}.TP2~ #0 #0")
assert len(parts)==175
proof={
 "schema":"BGXAI_V5H_HIT_CHANCE_PROBE_LAST175_GUARDED_V1",
 "status":"V5H_HIT_CHANCE_PROBE_INSTALLED_AWAITING_GAMEPLAY",
 "installed":True,"userApproved":True,"baseWeiDUCount":174,"newWeiDUComponent":175,
 "installedLuaSha256":m.OLD_SHA,"classBcsSha256Unchanged":m.CLASS_SHA,
 "previousComponentPreserved":True,"existingOwnerReused":True,
 "newOwnerAdded":False,"newListenerAdded":False,"noActionCancellation":True,
 "stockFindTrapsScriptUnchanged":True,"hitChanceProbeOnlyIdleTrigger":True,
 "probeCandidatesNeverEquipped":True,"probeCandidatesNeverSelected":True,
 "baselineSnapshot":{
  m.LUA:"3a15cbfe332270d07c1db8f53e409f370dd3d0ceaa3f79c836929bbf437c75a2",
  m.CLASS:m.CLASS_SHA
 }
}
actual_read=m.read
actual_sha=m.sha
actual_history=m.history
m.history=lambda game:parts[:]
m.read=lambda path,required=True: json.dumps(proof).encode() if str(path).endswith("BGXV5H/PROOF.json") else actual_read(path,required)
expected={m.LUA:m.OLD_SHA,m.CLASS:m.CLASS_SHA,m.DPLAYER:m.DPLAYER_SHA,
          m.DPLAYER2:m.DPLAYER2_SHA,m.DPLAYER3:m.DPLAYER3_SHA,m.WTASIGHT:m.WTASIGHT_SHA}
m.sha=lambda path,required=True:expected.get(str(path).split("/")[-2]+"/"+str(path).split("/")[-1],
                                             expected.get(str(path).split("/")[-1],None))
# Instead of the fake path structure above, compare tail resource keys exactly.
m.sha=lambda path,required=True:next(
 (v for key,v in expected.items() if str(path).replace("\\","/").endswith(key)),
 None)
fake=Path("/BGXAI-SOURCE-ONLY")
assert m.predecessor(fake)["count"]==175
proof["newWeiDUComponent"]=174
try:
    m.predecessor(fake)
except m.Hold as exc:
    assert str(exc)=="HOLD_V5I_V5H_PARENT_PROOF_MISMATCH"
else:
    raise AssertionError("invalid parent proof must HOLD")
proof["newWeiDUComponent"]=175
parts[-1]="~BGXV5G/SETUP-BGXV5G.TP2~ #0 #0"
try:
    m.predecessor(fake)
except m.Hold as exc:
    assert str(exc)=="HOLD_V5I_REQUIRES_EXACT_V5H_LAST175"
else:
    raise AssertionError("wrong last WeiDU owner must HOLD")

# No native invocation, no external Windows file reads or writes during test.
m.read=actual_read
m.sha=actual_sha
m.history=actual_history
print("PASS module206: exact source SHA, V5H guarded parent, last175->176, fail-closed proof, no auto rollback")
print("module206 SHA256",hashlib.sha256(script.read_bytes()).hexdigest())
print("module206 size",len(script.read_bytes()))
