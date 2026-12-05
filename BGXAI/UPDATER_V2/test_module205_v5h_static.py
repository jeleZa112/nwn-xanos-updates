from pathlib import Path
import re

root = Path("BGXAI/BUILD/WEAPON_INVENTORY_HIT_CHANCE_RO_V1_20261205")
src = (root / "M_BGXAW_V5H_HIT_CHANCE_PROBE_SOURCE_ONLY.lua").read_bytes()
base = Path("BGXAI/BUILD/WEAPON_INVENTORY_PRIORITY_V4_20261126/M_BGXAW_V5G_SOURCE_ONLY.lua").read_bytes()
mod = Path("BGXAI/UPDATER_V2/BGXAI_MODULE205_V5H_HIT_CHANCE_PROBE_RO_GUARDED.py").read_text(encoding="utf-8")

def require(ok, why):
    if not ok:
        raise AssertionError(why)

require('SCHEMA="BGXAI_V5H_HIT_CHANCE_PROBE_LAST175_GUARDED_V1"' in mod, "wrong V5H schema")
require('OLD_SHA="3a15cbfe332270d07c1db8f53e409f370dd3d0ceaa3f79c836929bbf437c75a2"' in mod, "V5G predecessor SHA not pinned")
require('NEW_SHA="4b149bd7969dddcd435087d037ac607ed374eaa5837324dc2dec5ceca24dcb6b"' in mod and "NEW_BYTES=52340" in mod, "exact V5H source SHA/length pin missing")
require('PARENT_PROOF="BGXV5G/PROOF.json"' in mod and 'PROOF="BGXV5H/PROOF.json"' in mod, "parent/current proof path mismatch")
require('OPEN="INSTALL_BGXAI_V5H_HIT_CHANCE_PROBE_RO_GUARDED"' in mod, "onefile approval token missing")
require('INSTALL="INSTALL_BGXAI_V5H_HIT_CHANCE_PROBE_LAST175"' in mod, "typed install token missing")
require('ROLLBACK="ROLLBACK_BGXAI_V5H_LAST175_ONLY"' in mod, "typed rollback token missing")
require('len(h)!=174 or not LAST_V5G.match(h[-1])' in mod, "must require exact V5G last component 174")
require('len(h)!=175 or not LAST_V5H.match(h[-1])' in mod, "must require V5H last component 175")
require('not LAST_V5G.match(h[-2])' in mod, "V5G predecessor must remain directly before V5H")
require('not back.name.startswith("PRE_BGXV5H_")' in mod, "last-only V5H backup path not enforced")
require('HOLD_V5H_TYPED_INSTALL_REQUIRED' in mod and 'HOLD_V5H_TYPED_LAST_ONLY_ROLLBACK_REQUIRED' in mod,
        "typed install/rollback gates missing")
require('noAutoRetry' in mod and 'noAutoRollback' in mod, "automatic retry/rollback must remain disabled")
require('BGXAI_UPDATE.cmd' in mod, "must reuse the single existing updater")
require('probeCandidatesNeverEquipped' in mod and 'probeCandidatesNeverSelected' in mod,
        "probe-only no-equip proof fields missing")
require('hitChanceProbeOnlyIdleTrigger' in mod and 'newListenerAdded' in mod,
        "existing idle callback / no-new-listener proof missing")
require('HIT_PROBE_IMMUNITY_RAW_UNVERIFIED' in src.decode("utf-8"), "V5H immunity caveat missing")
require(src.count(b"probeInventoryHitChance(actor,targetObj,target,a)") == 1, "V5H probe must have one existing-owner call site")
for token in (b"XEquipItem(", b"SelectWeaponAbility(", b"EEex_Action_QueueResponseStringOnAIBase"):
    require(src.count(token) == base.count(token), f"existing V5G behavior/action count changed: {token!r}")
require(b"EEex_Action_AddSpriteStartedActionListener(" not in src, "V5H must not add a listener")
print("PASS module205 V5H guarded installer static contract")
