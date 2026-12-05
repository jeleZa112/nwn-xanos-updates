"""V5I source-only regression: V5H pin remains immutable; only API gate changes."""
from pathlib import Path
from hashlib import sha256

root = Path("BGXAI/BUILD/WEAPON_INVENTORY_HIT_CHANCE_RO_V1_20261205")
parent = (root / "M_BGXAW_V5H_HIT_CHANCE_PROBE_SOURCE_ONLY.lua").read_bytes()
assert sha256(parent).hexdigest() == (
    "4b149bd7969dddcd435087d037ac607ed374eaa5837324dc2dec5ceca24dcb6b"
), "V5H installed/module205 SHA-pinned source must never change"
candidate = (root / "M_BGXAW_V5I_API_GATE_SOURCE_ONLY.lua").read_text(encoding="utf-8")
expect = parent.decode("utf-8")
changes = [
(
"-- BGXAI V5G: narrow DETECTTRAPS-to-native385 equip; same V5E owner/combat.",
"""-- BGXAI V5I SOURCE ONLY: V5H existing-owner API gate correction; NOT installed.
-- Keep original V5H SHA-pinned source immutable. Unverified immunity is OPTIONAL
-- for read-only hit-chance measurement. NO new native action, hook or listener.
-- BGXAI V5G: narrow DETECTTRAPS-to-native385 equip; same V5E owner/combat."""
),
(
""" if type(hitFn)~='function' or type(immuneFn)~='function' then
  diagnostic('HOLD_HIT_PROBE_NATIVE_API_UNAVAILABLE')
  S.hitProbeCache[id]=key
  return false end""",
""" if type(hitFn)~='function' then
  diagnostic('HOLD_HIT_PROBE_HIT_CHANCE_API_UNAVAILABLE')
  if type(immuneFn)~='function' then
   diagnostic('HIT_PROBE_IMMUNITY_API_UNAVAILABLE_OPTIONAL')
  end
  S.hitProbeCache[id]=key
  return false end
 if type(immuneFn)~='function' then
  -- Unverified immunity slot semantics cannot veto the primary hit probe.
  diagnostic('HIT_PROBE_IMMUNITY_API_UNAVAILABLE_OPTIONAL')
  immuneFn=nil
 end"""
),
(
" local baseImmuneOk,baseImmune=pcall(immuneFn,actor,targetObj,selected,selectedHandle,ability)",
""" local baseImmuneOk,baseImmune=false,nil
 if immuneFn then
  baseImmuneOk,baseImmune=pcall(immuneFn,actor,targetObj,selected,selectedHandle,ability)
 end"""
),
(
"""    if destination~=nil then
     immuneOk,immune=pcall(immuneFn,actor,targetObj,destination,handle,0)""",
"""    if destination~=nil and immuneFn then
     immuneOk,immune=pcall(immuneFn,actor,targetObj,destination,handle,0)"""
),
]
for before, after in changes:
    assert expect.count(before) == 1, "expected source needle missing or ambiguous"
    expect = expect.replace(before, after, 1)
assert candidate == expect, "V5I changes outside four reviewed source-only edits"
section = candidate.split("local function probeInventoryHitChance(actor,targetObj,targetId,first)", 1)[1]
section = section.split("local function combatCandidate(actor,phase)", 1)[0]
assert "HOLD_HIT_PROBE_HIT_CHANCE_API_UNAVAILABLE" in section
assert "HIT_PROBE_IMMUNITY_API_UNAVAILABLE_OPTIONAL" in section
assert "if destination~=nil and immuneFn then" in section
assert "if immuneFn then\n  baseImmuneOk,baseImmune=pcall" in section
assert "pcall(hitFn,actor,targetObj,handle,0,false)" in section
assert "hitProbeStable(actor,targetObj,targetId,first,selected,ability)" in section
assert "HIT_PROBE_IMMUNITY_RAW_UNVERIFIED" in section
for forbidden in (
    "XEquipItem", "SelectWeaponAbility", "ClearActions", "ActionOverride",
    "EEex_Action_QueueResponseStringOnAIBase", "EEex_Action_AddSpriteStartedActionListener",
):
    assert forbidden not in section, f"no engine dispatch in probe: {forbidden}"
assert candidate.count("EEex_Action_AddSpriteStartedActionListener") == (
    parent.decode("utf-8").count("EEex_Action_AddSpriteStartedActionListener")
)
print("PASS V5I parent pin unchanged, exact four edits, no new action/owner, optional immunity")
print("V5I candidate SHA256", sha256(candidate.encode("utf-8")).hexdigest())
print("V5I source-only bytes", len(candidate.encode("utf-8")))
