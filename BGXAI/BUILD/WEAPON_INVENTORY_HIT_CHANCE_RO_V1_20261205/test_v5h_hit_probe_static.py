from pathlib import Path

ROOT = Path("BGXAI/BUILD/WEAPON_INVENTORY_HIT_CHANCE_RO_V1_20261205")
BASE = Path("BGXAI/BUILD/WEAPON_INVENTORY_PRIORITY_V4_20261126/M_BGXAW_V5G_SOURCE_ONLY.lua")
CANDIDATE = ROOT / "M_BGXAW_V5H_HIT_CHANCE_PROBE_SOURCE_ONLY.lua"

base = BASE.read_text(encoding="utf-8")
src = CANDIDATE.read_text(encoding="utf-8")

def require(condition, message):
    if not condition:
        raise AssertionError(message)

start = src.index("local function probeInventoryHitChance")
end = src.index("local function combatCandidate", start)
probe = src[start:end]
stable_start = src.index("local function hitProbeStable")
stable_end = src.index("local function hitProbeKey", stable_start)
stable = src[stable_start:stable_end]

require("if phase=='TRIGGER' then probeInventoryHitChance(actor,targetObj,target,a) end" in src,
        "probe must run only in existing idle TRIGGER phase")
require("pcall(hitFn,actor,targetObj,handle,0,false)" in probe,
        "candidate GetWeaponHitChance must receive the unequipped CItem handle")
require("pcall(immuneFn,actor,targetObj,destination,handle,0)" in probe,
        "candidate immunity must use a hypothetical main-hand quickslot")
require("HIT_PROBE_IMMUNITY_RAW_UNVERIFIED" in probe,
        "candidate immunity slot semantics must remain unverified")
require("hitProbeStable(actor,targetObj,targetId,first,selected,ability)" in probe and
        "stableEqual(first,after)" in stable and "context(actor,'TRIGGER')" in stable,
        "inventory and existing idle callback context must be rechecked")
require("m_bAllowEffectListCall" in stable and "combatTargetId(actor)~=targetId" in stable,
        "stable stats and same target must be checked")
require("simpleUsableItem(actor,x.resref,'ANY_PHYSICAL',true)" in probe,
        "only actor-usable single-ability physical items may be probed")
require("meta.abilities==1" in probe and "meta.firstAbilityAttackTypeRaw==1" in probe,
        "ability-0 physical attack filter missing")

for forbidden in ("XEquipItem", "SelectWeaponAbility", "ClearActions",
                  "EEex_Action_QueueResponseStringOnAIBase", "ActionOverride",
                  "Infinity_OnLoad", "EEex_Action_AddSpriteStartedActionListener"):
    require(forbidden not in probe, f"probe helper contains forbidden action/hook: {forbidden}")

for token in ("XEquipItem", "SelectWeaponAbility",
              "EEex_Action_QueueResponseStringOnAIBase",
              "EEex_GameState_AddDestroyedListener"):
    require(src.count(token) == base.count(token),
            f"existing owner/action/lifecycle count changed for {token}")

require(src.count("EEex_Action_AddSpriteStartedActionListener") ==
        base.count("EEex_Action_AddSpriteStartedActionListener"),
        "a second started-action listener was introduced")
require("hitProbeCache={}" in src and "S.hitProbeCache={}" in src,
        "one-shot cache must initialize and reset with existing game lifecycle")
require("local function combatTargetObject(actor)" in src,
        "same target object resolver missing")
require("diagnostic('HIT_PROBE_BATCH_DONE_TARGET'" in probe,
        "bounded batch completion evidence missing")

print("PASS V5H read-only integration static contract")
