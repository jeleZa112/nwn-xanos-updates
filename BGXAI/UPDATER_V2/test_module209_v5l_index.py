"""BGXAI guarded onefile updater 209 immutable source and pinned module."""
from pathlib import Path
import hashlib,json
j=json.loads(Path("BGXAI/UPDATER_V2/MODULES_V1.json").read_text(encoding="utf8"))
assert j["schema"]==1 and j["branch"]=="bg-eet-ai"
mods=j["modules"]
assert len({m["code"] for m in mods})==len(mods)
assert mods[-2]["code"]==208 and mods[-1]["code"]==209
m=mods[-1]
assert m["label"]=="V5L radar live enemy physical resistance actor-first melee choice last179"
assert m["language"]=="python" and m["mode"]=="guarded"
assert m["approval"]=="INSTALL_BGXAI_V5L_RADAR_RESIST_GUARDED"
assert m["commit"]=="f506def8d2bbb7a5c7f67af004afbcd32180f8e3"
assert m["entry"]=="BGXAI/UPDATER_V2/BGXAI_MODULE209_V5L_RADAR_RESIST_GUARDED.py"
expect={
 "BGXAI/UPDATER_V2/BGXAI_MODULE209_V5L_RADAR_RESIST_GUARDED.py":(22836,"75692f022f46bc4b7a2ea1dbd434181ae33b856dc62b31d3ec983aabdbbbe4bb"),
 "BGXAI/BUILD/WEAPON_INVENTORY_HIT_CHANCE_RO_V1_20261205/M_BGXAW_V5L_TARGET_RESIST_SOURCE_ONLY.lua":(64022,"3174b48289836973a2565df9072f5649d4eb0ca026280ca4756092fd7160e084")
}
assert len(m["files"])==2
for entry in m["files"]:
 p=entry["path"]
 assert p in expect and (entry["size"],entry["sha256"])==expect[p]
 b=Path(p).read_bytes()
 assert len(b)==entry["size"] and hashlib.sha256(b).hexdigest()==entry["sha256"]
print("PASS BGXAI original updater209 immutable pinned module + native source")
