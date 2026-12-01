#!/usr/bin/env python3
"""BGXAI module203: relocate the EXISTING NPC gear owner before FindTraps.

No second Lua owner, no new BAF block, no ModalState bypass, no FindTraps
disable/re-enable. It moves the existing BDDEFAI LuaAction472 block from
the last script position to immediately before the first BDAI FindTraps
(action13) block, so peaceful gear staging gets its safe chance before the
native class script enters trap-search mode.

Original onefile BGXAI updater only. Guarded, exact-hash, last-component-only.
No automatic retry or rollback.
"""
from __future__ import annotations

import argparse
import csv
from datetime import datetime, timezone
import hashlib
import importlib.util
import io
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

SCHEMA = "BGXAI_V5F_FINDTRAPS_PRIORITY_LAST173_GUARDED_V1"
GAME = Path(r"C:\Games\BG_EET_FOXX_NEW")
HELPER = (Path(__file__).resolve().parents[2] /
          "BGXAI/BUILD/WEAPON_INVENTORY_PRIORITY_V4_20261126/"
          "BGXAI_V5F_FINDTRAPS_PRIORITY_RELOCATE_SOURCE_ONLY.py")
HELPER_SHA = "742784bc8fa18d13383f4d30bce7e2c83ac4947d8d53a05cc6e3299d7d49a550"
HELPER_BYTES = 8321

CLASS_SHA = "2e2d9b44f8ef023a6fa8c5989c78b3682b35b6c9eccd9df0da5d9f022a41527b"
CLASS_BLOCKS = 1167
DPLAYER_SHA = "8cee1874ae9b6d269764e1c76edf6e9189583a02c66de5d4b2a4fee1388db2c3"
DPLAYER2_SHA = "e4c2c748c1e472de4baca22b136adb486f2ca11b37d0feeba24e75db7c6e3ea5"
DPLAYER3_SHA = "4807abc4f1e444d202e63bf869f53bba1d6f7e37b3b5fb242f7242cd6ce02a48"
WTASIGHT_SHA = "ec50ad2e91a33aad4e4b6b1bc33ac87f0f02f4af49f9649b5cad6c36faeaa403"
LUA_SHA = "2ad481f1fa3d9e4e0f014630ba98021108d84e616688f15e244c366e31f59234"
KEY_SHA = "ad67498a222043421c39bcdb2026abf6cdf0fbd160cba51135ab61d6a85d9515"
WEIDU_SHA = "0d17e26e3f3ef5b36796eb0ee8ae73cb851d8b62c9702c2e224da2945caafb75"

CLASS_BCS = "override/BDDEFAI.BCS"
DPLAYER = "override/DPLAYER.BCS"
DPLAYER2 = "override/DPLAYER2.BCS"
DPLAYER3 = "override/DPLAYER3.BCS"
WTASIGHT = "override/WTASIGHT.BCS"
IMOEN_OVERRIDE = "override/IMOEN_.BCS"
LUA = "override/M_BGXAW.lua"
PREV_PROOF = "BGXV5E/PROOF.json"
PROOF = "BGXV5F/PROOF.json"
WORK = "BGXV5F"
EXE = "BGXV5F/setup-BGXV5F.exe"
TP2 = "BGXV5F/setup-BGXV5F.tp2"
STAGE = "BGXV5F/staged/BDDEFAI.BCS"

OPEN = "INSTALL_BGXAI_V5F_FINDTRAPS_PRIORITY_GUARDED"
INSTALL = "INSTALL_BGXAI_V5F_RELOCATE_EXISTING_OWNER_BEFORE_FINDTRAPS_LAST173"
ROLLBACK = "ROLLBACK_BGXAI_V5F_LAST173_TO_V5E"

LAST_V5C = re.compile(r"^~(?:[^~]*[/\\])?BGXV5C[/\\]SETUP-BGXV5C[.]TP2~\s+#0\s+#0(?:\s|$)", re.I)
LAST_V5D = re.compile(r"^~(?:[^~]*[/\\])?BGXV5D[/\\]SETUP-BGXV5D[.]TP2~\s+#0\s+#0(?:\s|$)", re.I)
LAST_V5E = re.compile(r"^~(?:[^~]*[/\\])?BGXV5E[/\\]SETUP-BGXV5E[.]TP2~\s+#0\s+#0(?:\s|$)", re.I)
LAST_V5F = re.compile(r"^~(?:[^~]*[/\\])?BGXV5F[/\\]SETUP-BGXV5F[.]TP2~\s+#0\s+#0(?:\s|$)", re.I)

TP2_TEXT = (
    "BACKUP ~BGXV5F/backup~\n"
    "AUTHOR ~BGXAI V5F FindTraps priority~\n"
    "BEGIN ~BGXAI V5F relocate existing NPC gear owner before FindTraps~\n"
    "COPY ~BGXV5F/staged/BDDEFAI.BCS~ ~override/BDDEFAI.BCS~\n"
)

class Hold(ValueError):
    pass

def digest(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()

def resource(game: Path, name: str) -> Path:
    if not name or name.startswith("/") or "\\" in name or ".." in name:
        raise Hold("HOLD_V5F_BAD_RESOURCE_PATH")
    p = game / name
    if game.resolve() not in p.resolve(strict=False).parents:
        raise Hold("HOLD_V5F_GAME_PATH_ESCAPE")
    return p

def read(path: Path, required: bool = True) -> bytes | None:
    if path.is_symlink() or (hasattr(path, "is_junction") and path.is_junction()):
        raise Hold("HOLD_V5F_REPARSE_OR_SYMLINK")
    if not path.is_file():
        if required:
            raise Hold("HOLD_V5F_RESOURCE_ABSENT")
        return None
    return path.read_bytes()

def sha(path: Path, required: bool = True) -> str | None:
    data = read(path, required)
    return digest(data) if data is not None else None

def protect(game: Path, closed: bool = False) -> None:
    if (os.name != "nt" or
        os.path.normcase(os.path.abspath(game)) != os.path.normcase(os.path.abspath(GAME)) or
        game.is_symlink()):
        raise Hold("HOLD_V5F_EXACT_WINDOWS_EET_ONLY")
    if sha(resource(game, "chitin.key")) != KEY_SHA:
        raise Hold("HOLD_V5F_WRONG_CHITIN_KEY")
    if closed:
        p = subprocess.run(
            ["tasklist.exe", "/FO", "CSV", "/NH"], check=False,
            stdin=subprocess.DEVNULL, capture_output=True, text=True,
            errors="replace", timeout=20
        )
        if p.returncode != 0:
            raise Hold("HOLD_V5F_PROCESS_CHECK_UNAVAILABLE")
        blocked = {
            "baldur.exe", "baldurii.exe", "bg2ee.exe", "infinityloader.exe",
            "weidu.exe", "setup-enhanced-powergaming-scripts.exe",
            "setup-bgxv5a.exe", "setup-bgxv5b.exe", "setup-bgxv5c.exe",
            "setup-bgxv5d.exe", "setup-bgxv5e.exe", "setup-bgxv5f.exe"
        }
        if any(row and row[0].strip().lower() in blocked
               for row in csv.reader(io.StringIO(p.stdout))):
            raise Hold("HOLD_V5F_GAME_OR_INSTALLER_RUNNING")

def history(game: Path) -> list[str]:
    lines = read(resource(game, "WeiDU.log")).decode(
        "utf-8-sig", errors="replace"
    ).splitlines()
    return [line.strip() for line in lines if line.lstrip().startswith("~")]

def load_helper():
    b = read(HELPER)
    if len(b) != HELPER_BYTES or digest(b) != HELPER_SHA:
        raise Hold("HOLD_V5F_RELOCATOR_SOURCE_SHA_OR_LENGTH")
    for forbidden in (b"open(", b"Path(", b"subprocess", b"socket", b"urllib",
                      b"requests", b"os.", b"write_bytes", b"write_text"):
        if forbidden in b:
            raise Hold("HOLD_V5F_RELOCATOR_NOT_PURE_SOURCE_ONLY")
    spec = importlib.util.spec_from_file_location("bgxai_v5f_relocator", HELPER)
    if spec is None or spec.loader is None:
        raise Hold("HOLD_V5F_RELOCATOR_IMPORT_UNAVAILABLE")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    for name in ("relocate_before_findtraps", "find_findtraps_blocks",
                 "find_existing_owner", "response_action_blocks", "Hold"):
        if not hasattr(module, name):
            raise Hold("HOLD_V5F_RELOCATOR_API_DRIFT")
    return module

def predecessor(game: Path) -> dict:
    h = history(game)
    if (len(h) != 172 or not LAST_V5E.match(h[-1]) or
            not LAST_V5D.match(h[-2]) or not LAST_V5C.match(h[-3])):
        raise Hold("HOLD_V5F_REQUIRES_V5E_EXACT_LAST172")
    p = json.loads(read(resource(game, PREV_PROOF)).decode("utf-8"))
    if (type(p) is not dict or
        p.get("schema") != "BGXAI_V5E_COMBAT_QUICKSLOT_LAST172_GUARDED_V1" or
        p.get("status") != "V5E_COMBAT_QUICKSLOT_INSTALLED_AWAITING_GAMEPLAY" or
        p.get("installed") is not True or p.get("userApproved") is not True or
        p.get("baseWeiDUCount") != 171 or p.get("newWeiDUComponent") != 172 or
        p.get("previousComponentPreserved") is not True or
        p.get("previousClassRoutingPreserved") is not True or
        p.get("DPLAYERUnchanged") is not True or
        p.get("originalR49Preserved") is not True or
        p.get("installedLuaSha256") != LUA_SHA or
        p.get("classBcsSha256Unchanged") != CLASS_SHA or
        sha(resource(game, LUA)) != LUA_SHA or
        sha(resource(game, CLASS_BCS)) != CLASS_SHA or
        sha(resource(game, DPLAYER)) != DPLAYER_SHA):
        raise Hold("HOLD_V5F_PARENT_V5E_PROOF_OR_SCRIPT_DRIFT")
    return {"count": 172, "last": h[-1]}

def compiler(game: Path) -> Path:
    p = resource(game, "setup-enhanced-powergaming-scripts.exe")
    if sha(p) != WEIDU_SHA:
        raise Hold("HOLD_V5F_ORIGINAL_WEIDU_DRIFT")
    return p

def snapshot(game: Path) -> dict[str, str]:
    files = (
        "chitin.key", "WeiDU.log", PREV_PROOF, LUA, DPLAYER, DPLAYER2,
        DPLAYER3, CLASS_BCS, WTASIGHT, IMOEN_OVERRIDE,
        "setup-enhanced-powergaming-scripts.exe"
    )
    return {p: sha(resource(game, p), required=p != IMOEN_OVERRIDE) for p in files}

def unchanged(game: Path, baseline: dict[str, str], except_paths=()) -> None:
    for name, expected in baseline.items():
        if name not in except_paths and sha(resource(game, name), required=False) != expected:
            raise Hold("HOLD_V5F_BASELINE_GAME_RESOURCE_DRIFT")

def preview(game: Path) -> tuple[bytes, dict, dict[str, str]]:
    protect(game)
    parent = predecessor(game)
    compiler(game)
    baseline = snapshot(game)
    if (baseline[DPLAYER] != DPLAYER_SHA or
        baseline[DPLAYER2] != DPLAYER2_SHA or
        baseline[DPLAYER3] != DPLAYER3_SHA or
        baseline[WTASIGHT] != WTASIGHT_SHA or
        baseline[LUA] != LUA_SHA or baseline[CLASS_BCS] != CLASS_SHA):
        raise Hold("HOLD_V5F_NATIVE_BCS_OR_LUA_BASELINE_DRIFT")
    if resource(game, WORK).exists():
        raise Hold("HOLD_V5F_STAGING_ALREADY_PRESENT")
    helper = load_helper()
    # The existing Imoen override/default scripts must not independently start
    # FindTraps before the shared class-script owner gets its safe staging chance.
    # Scan all exact same-install BCS files available in override; IMOEN_ is optional
    # because some EET resources are resolved from the game BIF rather than override.
    scanned_scripts = []
    for script in (DPLAYER, DPLAYER2, DPLAYER3, WTASIGHT, IMOEN_OVERRIDE):
        script_bytes = read(resource(game, script), required=script != IMOEN_OVERRIDE)
        if script_bytes is None:
            continue
        script_blocks = helper.split_bcs(script_bytes)
        if helper.response_action_blocks(script_blocks, 13):
            raise Hold("HOLD_V5F_FINDTRAPS_ACTION_OUTSIDE_BDDEFAI")
        scanned_scripts.append(script)
    original = read(resource(game, CLASS_BCS))
    candidate, report = helper.relocate_before_findtraps(
        original, expected_sha256=CLASS_SHA,
        expected_blocks=CLASS_BLOCKS, require_owner_last=True
    )
    if (report.get("status") != "V5F_EXISTING_OWNER_RELOCATED_BEFORE_FINDTRAPS" or
        report.get("oldOwnerBlock") != CLASS_BLOCKS or
        1 not in report.get("findTrapsSkillModes", []) or
        any(x not in (1, 2) for x in report.get("findTrapsSkillModes", [])) or
        report.get("candidateSha256") != digest(candidate) or
        report.get("originalSha256") != CLASS_SHA or
        report.get("originalBytes") != report.get("candidateBytes") or
        report.get("oldBlockCount") != CLASS_BLOCKS or
        report.get("newBlockCount") != CLASS_BLOCKS or
        report.get("blockCountUnchanged") is not True or
        report.get("allNonOwnerBlocksByteIdenticalAndSameRelativeOrder") is not True or
        report.get("existingOwnerBlockByteIdentical") is not True or
        report.get("newOwnerAdded") is not False or
        report.get("newLuaOwnerAdded") is not False or
        report.get("gameModified") is not False or
        report.get("ordersSent") != 0):
        raise Hold("HOLD_V5F_RELOCATION_PROOF_INCOMPLETE")
    if digest(candidate) == CLASS_SHA:
        raise Hold("HOLD_V5F_RELOCATION_NO_BYTE_DELTA")
    report["findTrapsScriptsScanned"] = scanned_scripts
    report["findTrapsAction13OutsideScripts"] = []
    if parent["count"] != 172:
        raise Hold("HOLD_V5F_PARENT_COUNT_DRIFT")
    return candidate, report, baseline

def status(game: Path) -> dict:
    protect(game)
    h = history(game)
    if h and LAST_V5F.match(h[-1]):
        p = installed(game)
        return {
            "schema": SCHEMA, "status": "V5F_FINDTRAPS_PRIORITY_INSTALLED_AWAITING_GAMEPLAY",
            "installed": True, "newWeiDUComponent": 173,
            "ownerNewBlock": p["ownerNewBlock"],
            "findTrapsBlocksAfter": p["findTrapsBlocksAfter"],
            "findTrapsSkillModes": p["findTrapsSkillModes"],
            "gameModified": False
        }
    candidate, report, baseline = preview(game)
    return {
        "schema": SCHEMA, "status": "V5F_FINDTRAPS_PRIORITY_GUARDED_READY",
        "installed": False, "previousWeiDUCount": 172,
        "originalClassBcsSha256": baseline[CLASS_BCS],
        "candidateClassBcsSha256": digest(candidate),
        "oldOwnerBlock": report["oldOwnerBlock"],
        "newOwnerBlock": report["newOwnerBlock"],
        "findTrapsBlocksBefore": report["findTrapsBlocksBefore"],
        "findTrapsBlocksAfter": report["findTrapsBlocksAfter"],
        "findTrapsSkillModes": report["findTrapsSkillModes"],
        "findTrapsScriptsScanned": report["findTrapsScriptsScanned"],
        "findTrapsAction13OutsideScripts": [],
        "blockCountUnchanged": True,
        "allNonOwnerBlocksByteIdentical": True,
        "gameModified": False, "ordersSent": 0
    }

def backup(game: Path, baseline: dict[str, str]) -> Path:
    home = os.environ.get("USERPROFILE")
    if not home:
        raise Hold("HOLD_V5F_USERPROFILE_MISSING")
    root = Path(home) / "Documents" / "BGXAI_BACKUPS"
    if root.is_symlink() or (hasattr(root, "is_junction") and root.is_junction()):
        raise Hold("HOLD_V5F_BACKUP_REPARSE")
    root.mkdir(parents=True, exist_ok=True)
    folder = Path(tempfile.mkdtemp(prefix="PRE_BGXV5F_", dir=root))
    for name, expected in baseline.items():
        if expected is None:
            continue
        to = folder / name
        to.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(resource(game, name), to)
        if sha(to) != expected:
            raise Hold("HOLD_V5F_BACKUP_SHA_DIFFERENT")
    (folder / "SHA256.json").write_text(
        json.dumps(baseline, indent=2), encoding="utf-8"
    )
    return folder

def call(game: Path, uninstall: bool = False) -> None:
    exe = resource(game, EXE)
    if sha(exe) != WEIDU_SHA:
        raise Hold("HOLD_V5F_STAGED_WEIDU_DRIFT")
    args = [
        str(exe), "--noautoupdate", "--no-exit-pause", "--game", str(game),
        "--use-lang", "ru_ru",
        "--force-uninstall" if uninstall else "--force-install", "0"
    ]
    p = subprocess.run(
        args, cwd=game, stdin=subprocess.DEVNULL, capture_output=True,
        text=True, errors="replace", check=False, timeout=240
    )
    output = (p.stdout or "") + "\n" + (p.stderr or "")
    if (p.returncode != 0 or
            re.search(r"(?im)^\s*(ERROR:|FATAL ERROR:)", output)):
        print("WEIDU_OUTPUT_TAIL_BEGIN")
        print(output[-4000:])
        print("WEIDU_OUTPUT_TAIL_END")
        raise Hold("HOLD_V5F_NATIVE_WEIDU_STOP_MANUAL_REVIEW")

def installed(game: Path) -> dict:
    h = history(game)
    if (len(h) != 173 or not LAST_V5F.match(h[-1]) or
            not LAST_V5E.match(h[-2]) or not LAST_V5D.match(h[-3]) or
            not LAST_V5C.match(h[-4])):
        raise Hold("HOLD_V5F_EXACT_LAST173_NOT_FOUND")
    p = json.loads(read(resource(game, PROOF)).decode("utf-8"))
    if (type(p) is not dict or p.get("schema") != SCHEMA or
        p.get("status") != "V5F_FINDTRAPS_PRIORITY_INSTALLED_AWAITING_GAMEPLAY" or
        p.get("installed") is not True or p.get("userApproved") is not True or
        p.get("baseWeiDUCount") != 172 or p.get("newWeiDUComponent") != 173 or
        p.get("previousClassBcsSha256") != CLASS_SHA or
        p.get("DPLAYERUnchanged") is not True or
        p.get("DPLAYER2Unchanged") is not True or
        p.get("DPLAYER3Unchanged") is not True or
        p.get("WTASIGHTUnchanged") is not True or
        p.get("newOwnerAdded") is not False or
        p.get("newLuaOwnerAdded") is not False or
        p.get("findTrapsAction13OutsideScripts") != [] or
        not set((DPLAYER, DPLAYER2, DPLAYER3, WTASIGHT)).issubset(
            set(p.get("findTrapsScriptsScanned", []))) or
        p.get("V5ELuaUnchanged") is not True or
        p.get("modalStateGuardUnchanged") is not True or
        p.get("noActionCancellation") is not True or
        sha(resource(game, CLASS_BCS)) != p.get("installedClassBcsSha256") or
        sha(resource(game, LUA)) != LUA_SHA or
        sha(resource(game, DPLAYER)) != DPLAYER_SHA or
        sha(resource(game, DPLAYER2)) != DPLAYER2_SHA or
        sha(resource(game, DPLAYER3)) != DPLAYER3_SHA or
        sha(resource(game, WTASIGHT)) != WTASIGHT_SHA):
        raise Hold("HOLD_V5F_INSTALLED_PROOF_OR_RESOURCE_DRIFT")
    helper = load_helper()
    baseline = p.get("baselineSnapshot")
    if type(baseline) is not dict:
        raise Hold("HOLD_V5F_INSTALLED_BASELINE_SNAPSHOT_MISSING")
    unchanged(game, baseline, ("WeiDU.log", CLASS_BCS))
    current = read(resource(game, CLASS_BCS))
    _, report = helper.relocate_before_findtraps(
        current, expected_sha256=digest(current),
        expected_blocks=CLASS_BLOCKS, require_owner_last=False
    )
    if (report.get("status") != "V5F_OWNER_ALREADY_BEFORE_FINDTRAPS_NO_CHANGE" or
        report.get("candidateSha256") != digest(current) or
        report.get("newOwnerBlock") != p.get("ownerNewBlock") or
        report.get("findTrapsBlocksAfter") != p.get("findTrapsBlocksAfter")):
        raise Hold("HOLD_V5F_INSTALLED_PRIORITY_NOT_PROVEN")
    return p

def install(game: Path, token: str) -> dict:
    if token != INSTALL:
        raise Hold("HOLD_V5F_EXACT_TYPED_INSTALL_REQUIRED")
    protect(game, closed=True)
    candidate, report, baseline = preview(game)
    for name in (WORK, PROOF, TP2, EXE, STAGE):
        if resource(game, name).exists():
            raise Hold("HOLD_V5F_STAGING_ALREADY_PRESENT")
    saved = backup(game, baseline)
    protect(game, closed=True)
    unchanged(game, baseline)
    resource(game, WORK).mkdir(exist_ok=False)
    resource(game, STAGE).parent.mkdir(parents=True, exist_ok=False)
    resource(game, STAGE).write_bytes(candidate)
    resource(game, TP2).write_text(TP2_TEXT, encoding="ascii", newline="\n")
    shutil.copy2(compiler(game), resource(game, EXE))
    if (sha(resource(game, STAGE)) != digest(candidate) or
            sha(resource(game, EXE)) != WEIDU_SHA or
            read(resource(game, TP2)) != TP2_TEXT.encode("ascii")):
        raise Hold("HOLD_V5F_STAGED_NATIVE_SHA_MISMATCH")
    protect(game, closed=True)
    unchanged(game, baseline)
    pending = {
        "schema": SCHEMA, "status": "V5F_PENDING_NATIVE_REVIEW_IF_STOP",
        "backup": str(saved), "baselineSnapshot": baseline,
        "baseWeiDUCount": 172, "previousClassBcsSha256": CLASS_SHA,
        "candidateClassBcsSha256": digest(candidate),
        "oldOwnerBlock": report["oldOwnerBlock"],
        "ownerNewBlock": report["newOwnerBlock"],
        "findTrapsBlocksBefore": report["findTrapsBlocksBefore"],
        "findTrapsBlocksAfter": report["findTrapsBlocksAfter"],
        "findTrapsSkillModes": report["findTrapsSkillModes"],
        "blockCountUnchanged": True,
        "allNonOwnerBlocksByteIdentical": True,
        "existingOwnerBlockByteIdentical": True,
        "newOwnerAdded": False, "newLuaOwnerAdded": False,
        "findTrapsScriptsScanned": report["findTrapsScriptsScanned"],
        "findTrapsAction13OutsideScripts": [],
        "modalStateGuardUnchanged": True, "noActionCancellation": True,
        "ordersSentAtInstall": 0,
        "noAutoRetry": True, "noAutoRollback": True
    }
    resource(game, PROOF).write_text(json.dumps(pending, indent=2), encoding="utf-8")
    # Exactly one native mutation. On HOLD, do not auto-retry or auto-rollback.
    call(game)
    h = history(game)
    if (len(h) != 173 or not LAST_V5F.match(h[-1]) or
            not LAST_V5E.match(h[-2]) or
            sha(resource(game, CLASS_BCS)) != digest(candidate)):
        raise Hold("HOLD_V5F_NATIVE_POST_INSTALL_CHECK")
    unchanged(game, baseline, ("WeiDU.log", CLASS_BCS))
    helper = load_helper()
    _, installed_report = helper.relocate_before_findtraps(
        read(resource(game, CLASS_BCS)),
        expected_sha256=digest(candidate), expected_blocks=CLASS_BLOCKS,
        require_owner_last=False
    )
    if installed_report.get("status") != "V5F_OWNER_ALREADY_BEFORE_FINDTRAPS_NO_CHANGE":
        raise Hold("HOLD_V5F_NATIVE_INSTALLED_ORDER_NOT_CONFIRMED")
    evidence = {
        "schema": SCHEMA,
        "status": "V5F_FINDTRAPS_PRIORITY_INSTALLED_AWAITING_GAMEPLAY",
        "installed": True, "userApproved": True, "gameModified": True,
        "baseWeiDUCount": 172, "newWeiDUComponent": 173,
        "previousComponentPreserved": True,
        "previousClassBcsSha256": CLASS_SHA,
        "installedClassBcsSha256": digest(candidate),
        "oldOwnerBlock": report["oldOwnerBlock"],
        "ownerNewBlock": report["newOwnerBlock"],
        "findTrapsBlocksBefore": report["findTrapsBlocksBefore"],
        "findTrapsBlocksAfter": installed_report["findTrapsBlocksAfter"],
        "findTrapsSkillModes": installed_report["findTrapsSkillModes"],
        "blockCountUnchanged": True,
        "allNonOwnerBlocksByteIdentical": True,
        "existingOwnerBlockByteIdentical": True,
        "newOwnerAdded": False, "newLuaOwnerAdded": False,
        "findTrapsScriptsScanned": report["findTrapsScriptsScanned"],
        "findTrapsAction13OutsideScripts": [],
        "modalStateGuardUnchanged": True, "noActionCancellation": True,
        "V5ELuaUnchanged": True,
        "DPLAYERUnchanged": True, "DPLAYER2Unchanged": True,
        "DPLAYER3Unchanged": True, "WTASIGHTUnchanged": True,
        "previousV5EComponentPreserved": True,
        "backup": str(saved), "baselineSnapshot": baseline,
        "ordersSentAtInstall": 0,
        "gameplayEquipVerified": False,
        "FindTrapsGameplayPreserved": False,
        "noAutoRetry": True, "noAutoRollback": True
    }
    resource(game, PROOF).write_text(json.dumps(evidence, indent=2), encoding="utf-8")
    return evidence

def undo(game: Path, token: str) -> dict:
    if token != ROLLBACK:
        raise Hold("HOLD_V5F_EXACT_LAST_ONLY_ROLLBACK_TOKEN_REQUIRED")
    protect(game, closed=True)
    p = installed(game)
    baseline = p.get("baselineSnapshot")
    if (type(baseline) is not dict or
        baseline.get(CLASS_BCS) != CLASS_SHA or
        baseline.get(LUA) != LUA_SHA or
        baseline.get(DPLAYER) != DPLAYER_SHA):
        raise Hold("HOLD_V5F_MISSING_RESTORE_HASHES")
    unchanged(game, baseline, ("WeiDU.log", CLASS_BCS))
    home = os.environ.get("USERPROFILE")
    root = Path(home) / "Documents" / "BGXAI_BACKUPS" if home else None
    back = Path(p.get("backup", ""))
    if (root is None or back.parent != root or
            not back.name.startswith("PRE_BGXV5F_") or
            not back.is_dir() or back.is_symlink()):
        raise Hold("HOLD_V5F_BACKUP_DIRECTORY_UNTRUSTED")
    if json.loads(read(back / "SHA256.json").decode("utf-8")) != baseline:
        raise Hold("HOLD_V5F_BACKUP_MANIFEST_DRIFT")
    for name, expected in baseline.items():
        if expected is None:
            if (back / name).exists():
                raise Hold("HOLD_V5F_UNEXPECTED_OPTIONAL_BACKUP_FILE")
            continue
        if sha(back / name) != expected:
            raise Hold("HOLD_V5F_BACKUP_SOURCE_BYTES_DRIFT")
    call(game, uninstall=True)
    h = history(game)
    if (len(h) != 172 or not LAST_V5E.match(h[-1]) or
            sha(resource(game, CLASS_BCS)) != CLASS_SHA or
            sha(resource(game, LUA)) != LUA_SHA or
            sha(resource(game, DPLAYER)) != DPLAYER_SHA):
        raise Hold("HOLD_V5F_NATIVE_ROLLBACK_STOP_MANUAL_REVIEW")
    unchanged(game, baseline, ("WeiDU.log",))
    p["status"] = "V5F_ROLLED_BACK_TO_V5E_LAST172"
    p["installed"] = False
    p["rollbackUtc"] = datetime.now(timezone.utc).isoformat()
    resource(game, PROOF).write_text(json.dumps(p, indent=2), encoding="utf-8")
    return {
        "schema": SCHEMA, "status": "V5F_LAST_ONLY_RESTORED_V5E",
        "installed": False, "gameModified": True,
        "noAutoRetry": True, "noAutoRollback": True
    }

def main() -> int:
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--game", required=True, type=Path)
    p.add_argument("--onefile-hub-guarded", action="store_true")
    p.add_argument("--approved-token", default="")
    args = p.parse_args()
    if not args.onefile_hub_guarded or args.approved_token != OPEN:
        print(json.dumps({"schema": SCHEMA,
                          "status": "HOLD_V5F_ORIGINAL_ONEFILE_TYPED_APPROVAL"}))
        return 3
    print("V5F: 0=exit, 1=status RO, 2=preflight RO, 3=install typed, 4=last-only rollback")
    choice = input("V5F choice [0]: ").strip()
    if choice not in ("1", "2", "3", "4"):
        print(json.dumps({"schema": SCHEMA, "status": "V5F_CANCELLED_NO_WRITES"}))
        return 0
    op = {"1": "status", "2": "preflight", "3": "install", "4": "rollback"}[choice]
    token = ""
    if op in ("install", "rollback"):
        expected = INSTALL if op == "install" else ROLLBACK
        token = input("Type " + expected + " exactly (Enter cancels): ").strip()
        if token != expected:
            print(json.dumps({"schema": SCHEMA, "status": "V5F_DECLINED_NO_WRITES"}))
            return 0
    try:
        if op == "status":
            result = status(args.game)
        elif op == "preflight":
            candidate, report, baseline = preview(args.game)
            result = {
                "schema": SCHEMA, "status": "V5F_READONLY_PREVIEW_PASS",
                "installed": False, "originalClassBcsSha256": baseline[CLASS_BCS],
                "candidateClassBcsSha256": digest(candidate),
                "oldOwnerBlock": report["oldOwnerBlock"],
                "newOwnerBlock": report["newOwnerBlock"],
                "findTrapsBlocksBefore": report["findTrapsBlocksBefore"],
                "findTrapsBlocksAfter": report["findTrapsBlocksAfter"],
                "findTrapsSkillModes": report["findTrapsSkillModes"],
                "findTrapsScriptsScanned": report["findTrapsScriptsScanned"],
                "findTrapsAction13OutsideScripts": [],
                "blockCountUnchanged": True,
                "allNonOwnerBlocksByteIdentical": True,
                "newLuaOwnerAdded": False, "gameModified": False,
                "ordersSent": 0
            }
        elif op == "install":
            result = install(args.game, token)
        else:
            result = undo(args.game, token)
        ret = 0
    except (Hold, OSError, ValueError, TypeError, KeyError, AttributeError,
            subprocess.TimeoutExpired) as exc:
        reason = str(exc).split(":", 1)[0]
        if not re.fullmatch(r"HOLD_[A-Z0-9_]{5,130}", reason):
            reason = "HOLD_V5F_UNEXPECTED_NATIVE_STATE"
        result = {
            "schema": SCHEMA, "status": "V5F_STOP_MANUAL_REVIEW",
            "reason": reason, "gameModifiedUnknown": op in ("install", "rollback"),
            "ordersSent": 0, "noAutoRetry": True, "noAutoRollback": True
        }
        ret = 3
    print(json.dumps(result, ensure_ascii=False, indent=2))
    return ret

if __name__ == "__main__":
    raise SystemExit(main())
