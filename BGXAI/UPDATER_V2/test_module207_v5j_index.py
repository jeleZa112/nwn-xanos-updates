"""Module207 immutable two-file manifest, source-only check."""
from pathlib import Path
import hashlib,json
data=json.loads(Path("BGXAI/UPDATER_V2/MODULES_V1.json").read_text(encoding="utf-8"))
assert data["schema"]==1 and data["branch"]=="bg-eet-ai"
mods=data["modules"]
assert len({m["code"] for m in mods})==len(mods)
assert mods[-1]["code"]==207
m=mods[-1]
assert m["label"]=="V5J NPC fist recovery + safe melee equip existing owner last177"
assert m["language"]=="python" and m["mode"]=="guarded"
assert m["approval"]=="INSTALL_BGXAI_V5J_FIST_RECOVERY_GUARDED"
assert m["commit"]=="ea11dc6970b7d090c12fbb97ff67586f917491dd"
assert m["entry"]=="BGXAI/UPDATER_V2/BGXAI_MODULE207_V5J_FIST_RECOVERY_GUARDED.py"
expect={
"BGXAI/UPDATER_V2/BGXAI_MODULE207_V5J_FIST_RECOVERY_GUARDED.py":(21096,"7cad8c7b3b581b9539568518759b88832a8b21fa5dd13ddcc1b8b60484b6338c"),
"BGXAI/BUILD/WEAPON_INVENTORY_HIT_CHANCE_RO_V1_20261205/M_BGXAW_V5J_FIST_RESCUE_SOURCE_ONLY.lua":(54537,"86a31b71da06de3fd32a9b40acd2412d7c1ef8f6b20dbfd2b691046db417adac"),
}
assert len(m["files"])==2
for row in m["files"]:
 path=row["path"]
 assert path in expect and (row["size"],row["sha256"])==expect[path]
 payload=Path(path).read_bytes()
 assert len(payload)==row["size"] and hashlib.sha256(payload).hexdigest()==row["sha256"]
print("PASS module207 one-file updater index and pinned two immutable assets")
