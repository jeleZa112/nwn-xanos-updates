#!/usr/bin/env python3
"""Original BGXAI_UPDATE.cmd / V2 module 188: native EEex LuaAction(472) compile.

FIRST UNFINISHED REAL-EET GATE, NOT A REPEAT OF OLD R39 LuaTrigger.
Compiles universal V4 BAF using the EXISTING verified V3 WeiDU backend in
a disposable TEMP directory. Never edits game scripts, EPS, chitin.key,
WeiDU.log, saves, locals, mod tables or the updater.
No game action; no implicit install, rollback, retry or mock approvals.
"""
from __future__ import annotations

import argparse
import hashlib
import importlib.util
import json
import os
from pathlib import Path
import re

SCHEMA = "BGXAI_V2_MODULE188_V4_LUAACTION472_NATIVE_RO_V1"
REL = "BGXAI/BUILD/WEAPON_INVENTORY_PRIORITY_V4_20261126/"
BAF = REL + "BGXAI_V4_UNIVERSAL_LUAACTION_SOURCE_ONLY.baf"
HELPER = ("BGXAI/BUILD/WEAPON_XEQUIP_V3_NATIVE_RO_20261127/"
          "BGXAI_XEQUIP_V3_NATIVE_COMPILE_RO.py")
BACKEND = ("BGXAI/patchsets/ranged_fighter_guarded_20261119/"
           "BGXAI_WEAPON_NATIVE_COMPILE_PREFLIGHT_RO.py")
GAME = Path(r"C:\Games\BG_EET_FOXX_NEW")
STAGED_ROOT = Path(__file__).resolve().parents[2]
TEMP_NAME = "BGXV4NAT.baf"  # 8-char native Infinity Engine resref

class Hold(ValueError):
    pass

def digest(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()

def load_pinned_v3(path: Path):
    if path.is_symlink() or not path.is_file() or path.name != Path(HELPER).name:
        raise Hold("HOLD_V4_NATIVE_ORIGINAL_V3_HELPER_MISSING")
    spec = importlib.util.spec_from_file_location("bgxai_native_original_v3", path)
    if spec is None or spec.loader is None:
        raise Hold("HOLD_V4_NATIVE_V3_IMPORT")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    for name in ("close_game_proof", "pinned_compiler", "load_backend"):
        if not callable(getattr(module, name, None)):
            raise Hold("HOLD_V4_NATIVE_REUSABLE_V3_API")
    return module

def checked_baf(path: Path) -> bytes:
    if path.is_symlink() or not path.is_file() or path.name != Path(BAF).name:
        raise Hold("HOLD_V4_NATIVE_SOURCE_MISSING")
    data = path.read_bytes()
    if not 600 <= len(data) <= 2048:
        raise Hold("HOLD_V4_NATIVE_BAF_UNEXPECTED_LENGTH")
    try:
        txt = data.decode("ascii")
    except UnicodeDecodeError as exc:
        raise Hold("HOLD_V4_NATIVE_BAF_NON_ASCII") from exc
    if (len(re.findall(r"(?m)^IF\s*$", txt)) != 1 or
        len(re.findall(r"(?m)^THEN\s*$", txt)) != 1 or
        len(re.findall(r"(?m)^END\s*$", txt)) != 1 or
        txt.count('EEex_LuaTrigger("') != 1 or
        txt.count('EEex_LuaAction("') != 1 or
        "BGXAI_V4ActionGate()" not in txt or
        "BGXAI_V4ActionRun()" not in txt or
        "InParty(Myself)" not in txt or
        "ActionListEmpty()" not in txt):
        raise Hold("HOLD_V4_NATIVE_UNIVERSAL_472_BAF_CONTRACT")
    # BAF header comments mention prohibited legacy keywords by name.
    # Evaluate ENGINE code only, not explanatory comments.
    code = "\n".join(line for line in txt.splitlines()
                     if not line.lstrip().startswith("//"))
    forbidden = (
        "Name(", "InPartySlot(", "Race(", "Class(", "STAF01",
        "XEquipItem(", "SelectWeaponAbility(", "ClearActions(",
        "ActionOverride(", "Attack(", "SetGlobal(", "SetGlobalTimer(",
        "Continue()", "ForceSpell(", "CreateItem(", "FillSlot(",
    )
    if any(token in code for token in forbidden):
        raise Hold("HOLD_V4_NATIVE_ACTOR_SPECIFIC_OR_ACTION_IN_SOURCE")
    return data

def run(game: Path, *, root: Path = STAGED_ROOT) -> dict:
    if os.name != "nt" or os.path.normcase(os.path.abspath(game)) != \
       os.path.normcase(os.path.abspath(GAME)):
        raise Hold("HOLD_V4_NATIVE_REAL_WINDOWS_EET_ONLY")
    if game.is_symlink() or not (game / "chitin.key").is_file():
        raise Hold("HOLD_V4_NATIVE_EXACT_EET_MISSING")
    # The V2 hub already verified each of these assets by exact size, commit
    # and SHA256 BEFORE staging them outside the game root.
    baf = checked_baf(root / BAF)
    v3 = load_pinned_v3(root / HELPER)
    v3.close_game_proof()
    weidu = v3.pinned_compiler(game)
    backend = v3.load_backend(root / BACKEND)

    # Reuse the existing isolated compiler without copying it or modifying
    # the global upstream source. Full source is pinned by hub SHA manifest.
    original_check = backend.source_check
    original_name = backend.TEMP_SOURCE_NAME
    try:
        def exact_check(source: Path, game_root: Path) -> dict:
            actual = backend.checked_file(Path(source), required=True)
            src = Path(source).resolve(strict=True)
            base = game_root.resolve(strict=True)
            if (src == base or base in src.parents or
                actual != baf or digest(actual) != digest(baf)):
                raise backend.Hold("HOLD_V4_NATIVE_SOURCE_DRIFT_OR_GAME_OVERLAP")
            return {
                "sha256": digest(baf), "size": len(baf),
                "blocks": 1, "actionCount": 1,
            }
        backend.source_check = exact_check
        backend.TEMP_SOURCE_NAME = TEMP_NAME
        result = backend.compile_readonly(game, root / BAF, weidu)
    finally:
        backend.source_check = original_check
        backend.TEMP_SOURCE_NAME = original_name

    ok = (
        result.get("status") == "NATIVE_WEIDU_COMPILED_TEMP_ONLY"
        and result.get("nativeSymbolsAcceptedByCompiler") is True
        and result.get("watchedFilesChanged") is False
        and result.get("temporaryOutputRemoved") is True
        and isinstance(result.get("compiledSha256"), str)
    )
    out = {
        "schema": SCHEMA,
        "status": ("V4_NATIVE_EET_ACTION472_COMPILED_TEMP_ONLY_NO_INSTALL"
                   if ok else "HOLD_V4_NATIVE_LUAACTION472_COMPILER"),
        "compilerNativeStatus": result.get("status"),
        "compilerExitCode": result.get("exitCode"),
        "compilerOutputTail": (result.get("compilerOutputTail") or "")[-900:],
        "bafSha256": digest(baf),
        "bafBytes": len(baf),
        "compiledBcsSha256": result.get("compiledSha256") if ok else None,
        "nativeLuaTriggerAndAction472Compiled": bool(ok),
        "currentGameIDSCompatibilityProven": bool(ok),
        "watchedFilesChanged": result.get("watchedFilesChanged"),
        "wholeGameTreeChecked": False,
        "temporaryOutputRemoved": result.get("temporaryOutputRemoved"),
        "reusedExistingNativeCompiler": True,
        "r49R50InstallationUnchanged": True,
        "manualEPSRoundAndWeaponSafetyVerified": False,
        "assignedPlayerBCSVerified": False,
        "gameModified": False if result.get("watchedFilesChanged") is False else None,
        "installed": False,
        "dispatchAuthorized": False,
        "ordersSent": 0,
        "noAutoRetry": True,
        "next": ("INTEGRATE_NATIVE_OWNER_AND_EFFECT_PROOFS_THEN_GUARDED_INSTALL"
                 if ok else "PRESERVE_CONSOLE_DO_NOT_RETRY_OR_ROLLBACK"),
    }
    return out

def main(argv=None) -> int:
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--game", type=Path, required=True)
    p.add_argument("--onefile-hub-source-only", action="store_true")
    args = p.parse_args(argv)
    try:
        if not args.onefile_hub_source_only:
            raise Hold("HOLD_V4_NATIVE_ONEFILE_READONLY_ONLY")
        out = run(args.game)
    except (Hold, OSError, ValueError, TypeError, AttributeError) as ex:
        out = {
            "schema": SCHEMA,
            "status": "HOLD_V4_NATIVE_REAL_EET_NOT_VERIFIED",
            "reason": (str(ex).split(":", 1)[0] if isinstance(ex, Hold)
                       else "HOLD_V4_NATIVE_BACKEND_OR_GAME"),
            "gameModified": False,
            "installed": False,
            "ordersSent": 0,
            "noAutoRetry": True,
        }
    print(json.dumps(out, ensure_ascii=False, indent=2))
    return 0 if out["status"] == \
        "V4_NATIVE_EET_ACTION472_COMPILED_TEMP_ONLY_NO_INSTALL" else 3

if __name__ == "__main__":
    raise SystemExit(main())
