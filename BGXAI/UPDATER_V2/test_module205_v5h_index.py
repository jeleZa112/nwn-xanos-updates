from pathlib import Path
import hashlib
import json
import re

root=Path(".")
idx=json.loads((root/"BGXAI/UPDATER_V2/MODULES_V1.json").read_text(encoding="utf-8"))
mods=idx.get("modules",[])
codes=[m.get("code") for m in mods]
assert len(codes)==len(set(codes)), "duplicate module code"
matches=[m for m in mods if m.get("code")==205]
assert len(matches)==1, "module205 must be present exactly once"
m=matches[0]
assert m.get("mode")=="guarded" and m.get("language")=="python"
assert m.get("approval")=="INSTALL_BGXAI_V5H_HIT_CHANCE_PROBE_RO_GUARDED"
assert re.fullmatch(r"[0-9a-f]{40}",m.get("commit","")), "module asset commit must be immutable SHA"
assert m.get("entry")=="BGXAI/UPDATER_V2/BGXAI_MODULE205_V5H_HIT_CHANCE_PROBE_RO_GUARDED.py"
assert len(m.get("files",[]))==2, "module205 must pin only script and V5H Lua source"
for item in m["files"]:
    p=root/item["path"]
    b=p.read_bytes()
    assert len(b)==item["size"], f"size mismatch: {item['path']}"
    assert hashlib.sha256(b).hexdigest()==item["sha256"], f"SHA256 mismatch: {item['path']}"
script=(root/m["entry"]).read_text(encoding="utf-8")
assert 'OPEN="INSTALL_BGXAI_V5H_HIT_CHANCE_PROBE_RO_GUARDED"' in script
print("PASS MODULES_V1 module205 entry, exact file SHA256 and size")
