"""Validate immutable module206 assets and existing onefile Hub schema, source only."""
from pathlib import Path
import hashlib
import json
import re

root=Path(".")
index=json.loads((root/"BGXAI/UPDATER_V2/MODULES_V1.json").read_text(encoding="utf-8"))
mods=index.get("modules",[])
assert index.get("schema")==1 and index.get("branch")=="bg-eet-ai"
assert 1<=len(mods)<=100 and len({x["code"] for x in mods})==len(mods)
assert mods[-1]["code"]==206
matches=[m for m in mods if m.get("code")==206]
assert len(matches)==1
m=matches[0]
assert m.get("label")=="V5I optional immunity API gate existing owner last176"
assert re.fullmatch(r"[A-Za-z0-9 .:_()/+-]{3,90}",m["label"])
assert m.get("language")=="python" and m.get("mode")=="guarded"
assert m.get("approval")=="INSTALL_BGXAI_V5I_OPTIONAL_IMMUNITY_RO_GUARDED"
assert m.get("commit")=="49dbcd64742e4ecf142a30434a4a9295c244fb20"
assert m.get("entry")=="BGXAI/UPDATER_V2/BGXAI_MODULE206_V5I_OPTIONAL_IMMUNITY_GUARDED.py"
assert len(m["files"])==2
expected={
"BGXAI/UPDATER_V2/BGXAI_MODULE206_V5I_OPTIONAL_IMMUNITY_GUARDED.py":
 (20829,"da3b0b7fc0b2bfa83e365b3e45df9676b17c4cdf379f902ab22f184f92393248"),
"BGXAI/BUILD/WEAPON_INVENTORY_HIT_CHANCE_RO_V1_20261205/M_BGXAW_V5I_API_GATE_SOURCE_ONLY.lua":
 (52925,"2408edfb14b5a79f1b13080b06be85b832c64d8c796b3eb93a60c6f6477879a4")}
for a in m["files"]:
 p=a["path"]
 assert p in expected and a["size"]==expected[p][0] and a["sha256"]==expected[p][1]
 b=(root/p).read_bytes()
 assert len(b)==a["size"] and hashlib.sha256(b).hexdigest()==a["sha256"]
assert m["entry"] in expected
print("PASS MODULES_V1 single-updater guarded module206 with SHA-pinned asset commit and two exact files")
