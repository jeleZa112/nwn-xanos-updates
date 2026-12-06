"""V5K guarded one-file updater manifest, pinned commit and assets."""
from pathlib import Path
import hashlib,json
j=json.loads(Path("BGXAI/UPDATER_V2/MODULES_V1.json").read_text(encoding="utf8"))
assert j["schema"]==1 and j["branch"]=="bg-eet-ai"
ms=j["modules"]
assert len({x["code"] for x in ms})==len(ms)
assert ms[-2]["code"]==207 and ms[-1]["code"]==208
m=ms[-1]
assert m["label"]=="V5K actor-first target-specific equipped melee choice last178"
assert m["language"]=="python" and m["mode"]=="guarded"
assert m["approval"]=="INSTALL_BGXAI_V5K_TARGET_MELEE_GUARDED"
assert m["commit"]=="85c6da87a27d979dddebab24776ac5ac68fd1fe4"
assert m["entry"]=="BGXAI/UPDATER_V2/BGXAI_MODULE208_V5K_TARGET_MELEE_GUARDED.py"
expected={
"BGXAI/UPDATER_V2/BGXAI_MODULE208_V5K_TARGET_MELEE_GUARDED.py":(21719,"8fd0a8e4442771e49969ee3b029b4a413bd89a8f3a3a9550ba61a714fc279781"),
"BGXAI/BUILD/WEAPON_INVENTORY_HIT_CHANCE_RO_V1_20261205/M_BGXAW_V5K_TARGET_MELEE_SOURCE_ONLY.lua":(58411,"1a5ae780c0ed90abdbc8233778cc2aa18508ec2fb410d03633ecb4a4166eeaf4")
}
assert len(m["files"])==2
for row in m["files"]:
 path=row["path"]
 assert path in expected and (row["size"],row["sha256"])==expected[path]
 blob=Path(path).read_bytes()
 assert len(blob)==row["size"] and hashlib.sha256(blob).hexdigest()==row["sha256"]
print("PASS module208 onefile index exact pinned immutable two assets")
