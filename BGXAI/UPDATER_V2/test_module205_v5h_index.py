from pathlib import Path
import hashlib
import json
import re

root=Path(".")
idx=json.loads((root/"BGXAI/UPDATER_V2/MODULES_V1.json").read_text(encoding="utf-8"))
mods=idx.get("modules",[])
assert idx.get("schema")==1 and idx.get("channel")=="BGXAI_ONEFILE_MODULES_V2"
assert idx.get("branch")=="bg-eet-ai"
assert len(mods)<=100
label_re=re.compile(r"[A-Za-z0-9 .:_()/+-]{3,90}")
path_re=re.compile(r"BGXAI/(?:UPDATER_V2|BUILD|patchsets)/[A-Za-z0-9_./-]{1,210}")
for entry in mods:
    assert isinstance(entry.get("code"),int) and 180<=entry["code"]<=899, "invalid module code"
    assert isinstance(entry.get("label"),str) and label_re.fullmatch(entry["label"]), f"invalid label for module {entry.get('code')}"
    assert entry.get("language") in ("python","powershell"), f"invalid language for module {entry.get('code')}"
    assert entry.get("mode") in ("readonly","guarded"), f"invalid mode for module {entry.get('code')}"
    assert re.fullmatch(r"[a-f0-9]{40}",entry.get("commit","")), f"invalid immutable commit for module {entry.get('code')}"
    assets=entry.get("files")
    assert isinstance(assets,list) and 1<=len(assets)<=30, f"invalid assets for module {entry.get('code')}"
    paths=set()
    for asset in assets:
        remote=asset.get("path","")
        assert path_re.fullmatch(remote) and ".." not in remote and "//" not in remote and not remote.endswith("/") and "\\" not in remote, f"invalid path for module {entry.get('code')}: {remote}"
        assert isinstance(asset.get("size"),int) and 1<=asset["size"]<=1000000, f"invalid size for {remote}"
        assert re.fullmatch(r"[a-f0-9]{64}",asset.get("sha256","")), f"invalid SHA256 for {remote}"
        assert remote not in paths, f"duplicate asset path for module {entry.get('code')}"
        paths.add(remote)
    assert entry.get("entry") in paths, f"entry not pinned for module {entry.get('code')}"
    expected_ext=".py" if entry["language"]=="python" else ".ps1"
    assert entry["entry"].endswith(expected_ext), f"entry extension mismatch for module {entry.get('code')}"
    if entry["mode"]=="guarded":
        assert re.fullmatch(r"(?:INSTALL|ROLLBACK)_BGXAI_[A-Z0-9_]{8,100}",entry.get("approval","")), f"invalid approval for module {entry.get('code')}"
codes=[m.get("code") for m in mods]
assert len(codes)==len(set(codes)), "duplicate module code"
matches=[m for m in mods if m.get("code")==205]
assert len(matches)==1, "module205 must be present exactly once"
m=matches[0]
assert m.get("mode")=="guarded" and m.get("language")=="python"
assert m.get("approval")=="INSTALL_BGXAI_V5H_HIT_CHANCE_PROBE_RO_GUARDED"
assert m.get("label")=="V5H read-only backpack hit chance probe existing V5G owner last175"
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
print("PASS MODULES_V1 strict Hub schema for all entries; module205 entry, exact file SHA256 and size")
