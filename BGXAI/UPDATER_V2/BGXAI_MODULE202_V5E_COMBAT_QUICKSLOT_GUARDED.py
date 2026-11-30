#!/usr/bin/env python3
"""BGXAI module 202: guarded V5D #171 -> V5E #172 NPC combat quickslots.
Installed V5D shared BDDEFAI low-priority route and V6 DPLAYER stay byte-identical.
Only replace BGXAI's M_BGXAW.lua to suppress Player1 slot0 equipment actions;
same existing V5D owner, no extra listener, cautious native combat switch.
Original SHA-pinned onefile BGXAI_UPDATE.cmd only. No auto retry or rollback.
"""
from __future__ import annotations

import argparse
import csv
from datetime import datetime, timezone
import hashlib
import io
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

SCHEMA = "BGXAI_V5E_COMBAT_QUICKSLOT_LAST172_GUARDED_V1"
GAME = Path(r"C:\Games\BG_EET_FOXX_NEW")
SOURCE = (Path(__file__).resolve().parents[2] /
          "BGXAI/BUILD/WEAPON_INVENTORY_PRIORITY_V4_20261126/M_BGXAW_V5E_SOURCE_ONLY.lua")
OLD_SHA = "aa20b5c2e519434d4a037271a794361f1d489019fa8000faaa94e7fb5c868135"
NEW_SHA = "2ad481f1fa3d9e4e0f014630ba98021108d84e616688f15e244c366e31f59234"
NEW_BYTES = 43409
CLASS_SHA = "2e2d9b44f8ef023a6fa8c5989c78b3682b35b6c9eccd9df0da5d9f022a41527b"
DPLAYER_SHA = "8cee1874ae9b6d269764e1c76edf6e9189583a02c66de5d4b2a4fee1388db2c3"
KEY_SHA = "ad67498a222043421c39bcdb2026abf6cdf0fbd160cba51135ab61d6a85d9515"
WEIDU_SHA = "0d17e26e3f3ef5b36796eb0ee8ae73cb851d8b62c9702c2e224da2945caafb75"
CURRENT_LUA = "override/M_BGXAW.lua"
DPLAYER = "override/DPLAYER.BCS"
CLASS_BCS = "override/BDDEFAI.BCS"
PREV_PROOF = "BGXV5D/PROOF.json"
PROOF = "BGXV5E/PROOF.json"
WORK = "BGXV5E"
EXE = "BGXV5E/setup-BGXV5E.exe"
TP2 = "BGXV5E/setup-BGXV5E.tp2"
STAGE = "BGXV5E/staged/M_BGXAW.lua"
OPEN = "INSTALL_BGXAI_V5E_COMBAT_QUICKSLOT_GUARDED"
INSTALL = "INSTALL_BGXAI_V5E_COMBAT_QUICKSLOT_LAST172"
ROLLBACK = "ROLLBACK_BGXAI_V5E_LAST172_TO_V5D"
LAST_ROOT = re.compile(r"^~(?:[^~]*[/\\])?BGXV5C[/\\]SETUP-BGXV5C[.]TP2~\s+#0\s+#0(?:\s|$)", re.I)
LAST_PREV = re.compile(r"^~(?:[^~]*[/\\])?BGXV5D[/\\]SETUP-BGXV5D[.]TP2~\s+#0\s+#0(?:\s|$)", re.I)
LAST_NEXT = re.compile(r"^~(?:[^~]*[/\\])?BGXV5E[/\\]SETUP-BGXV5E[.]TP2~\s+#0\s+#0(?:\s|$)", re.I)
TP2_TEXT = (
    "BACKUP ~BGXV5E/backup~\n"
    "AUTHOR ~BGXAI V5E NPC combat quickslot~\n"
    "BEGIN ~BGXAI V5E NPC combat quickslot source~\n"
    "COPY ~BGXV5E/staged/M_BGXAW.lua~ ~override/M_BGXAW.lua~\n"
)

class Hold(ValueError):
    pass

def digest(data):
    return hashlib.sha256(data).hexdigest()

def resource(game, name):
    if not name or name.startswith("/") or "\\" in name or ".." in name:
        raise Hold("HOLD_V5E_BAD_RESOURCE_PATH")
    p = game / name
    if game.resolve() not in p.resolve(strict=False).parents:
        raise Hold("HOLD_V5E_GAME_PATH_ESCAPE")
    return p

def read(path, required=True):
    if path.is_symlink() or (hasattr(path, "is_junction") and path.is_junction()):
        raise Hold("HOLD_V5E_REPARSE_OR_SYMLINK")
    if not path.is_file():
        if required:
            raise Hold("HOLD_V5E_RESOURCE_ABSENT")
        return None
    return path.read_bytes()

def sha(path, required=True):
    b = read(path, required)
    return digest(b) if b is not None else None

def protect(game, closed=False):
    if (os.name != "nt" or
        os.path.normcase(os.path.abspath(game)) != os.path.normcase(os.path.abspath(GAME)) or
        game.is_symlink()):
        raise Hold("HOLD_V5E_EXACT_WINDOWS_EET_ONLY")
    if sha(resource(game, "chitin.key")) != KEY_SHA:
        raise Hold("HOLD_V5E_WRONG_CHITIN_KEY")
    if closed:
        p = subprocess.run(["tasklist.exe", "/FO", "CSV", "/NH"], check=False,
                           stdin=subprocess.DEVNULL, capture_output=True,
                           text=True, errors="replace", timeout=20)
        if p.returncode != 0:
            raise Hold("HOLD_V5E_PROCESS_CHECK_UNAVAILABLE")
        blocked = {
            "baldur.exe", "baldurii.exe", "bg2ee.exe", "infinityloader.exe",
            "weidu.exe", "setup-enhanced-powergaming-scripts.exe",
            "setup-bgxv5a.exe", "setup-bgxv5b.exe", "setup-bgxv5c.exe",
            "setup-bgxv5d.exe", "setup-bgxv5e.exe"
        }
        if any(row and row[0].strip().lower() in blocked
               for row in csv.reader(io.StringIO(p.stdout))):
            raise Hold("HOLD_V5E_GAME_OR_INSTALLER_RUNNING")

def history(game):
    lines = read(resource(game, "WeiDU.log")).decode("utf-8-sig", errors="replace").splitlines()
    return [line.strip() for line in lines if line.lstrip().startswith("~")]

def source():
    b = read(SOURCE)
    if len(b) != NEW_BYTES or digest(b) != NEW_SHA:
        raise Hold("HOLD_V5E_NEW_SOURCE_SHA_OR_LENGTH")
    for k in (b"native('!InPartySlot(Myself,0)',actor)",
              b"local function isolated(actor)",
              b"local function prove(actor,phase)", b"BGXAI_V4ActionGate",
              b"BGXAI_V4ActionRun", b"ACTOR_SEEN id=",
              b"CombatCounter(0)", b"ModalState(NONE)", b"Action",
              b"local function manualRearmGate(actor,id)",
              b"local function nextCandidate(actor,first)",
              b"EEex_Action_QueueResponseStringOnAIBase",
              b"PHYSICAL_EQUIP_VERIFIED"):
        if k not in b:
            raise Hold("HOLD_V5E_REQUIRED_PLAYER1_GUARD_OR_GEAR_LOGIC_MISSING")
    for k in (b"ClearActions(", b"FillSlot(",
              b"ExecuteResponseStringOnAIBaseInstantly(",
              b"EEex_Action_AddSpriteStartedActionListener("):
        if k in b:
            raise Hold("HOLD_V5E_UNSAFE_SOURCE_COMMAND")
    if b.count(b"native('!InPartySlot(Myself,0)',actor)") != 2:
        raise Hold("HOLD_V5E_PLAYER1_SLOT_GUARD_NOT_UNIQUE")
    for required in (b"local function combatCandidate(actor,phase)",
                     b"local function runCombat(actor,id,armed)",
                     b"SelectWeaponAbility(SLOT_WEAPON",
                     b"combatQuickslotSwitchActive=true",
                     b"manualRearmEnabled=false",
                     b"return runCombat(actor,id,S.combatArm[id])"):
        if required not in b:
            raise Hold("HOLD_V5E_COMBAT_OWNER_OR_TRIGGER_MISSING")
    if b"if S.done[id] then manualRearmGate(actor,id)" in b:
        raise Hold("HOLD_V5E_UNSAFE_MANUAL_REARM")
    if b.count(b"rawset(_G,'BGXAI_V4ActionGate'") != 1 or b.count(b"rawset(_G,'BGXAI_V4ActionRun'") != 1:
        raise Hold("HOLD_V5E_DUPLICATE_GLOBAL_OWNER")
    return b

def predecessor(game):
    h = history(game)
    if len(h) != 171 or not LAST_PREV.match(h[-1]) or not LAST_ROOT.match(h[-2]):
        raise Hold("HOLD_V5E_REQUIRES_V5D_EXACT_LAST171")
    p = json.loads(read(resource(game, PREV_PROOF)).decode("utf-8"))
    if (type(p) is not dict or
        p.get("schema") != "BGXAI_V5D_NPC_GEAR_ONLY_LAST171_GUARDED_V1" or
        p.get("status") != "V5D_NPC_ONLY_INSTALLED_AWAITING_GAMEPLAY" or
        p.get("installed") is not True or
        p.get("userApproved") is not True or
        p.get("previousComponentPreserved") is not True or
        p.get("originalR49Preserved") is not True or
        p.get("previousClassRoutingPreserved") is not True or
        p.get("DPLAYERUnchanged") is not True or
        p.get("baseWeiDUCount") != 170 or
        p.get("newWeiDUComponent") != 171 or
        p.get("installedLuaSha256") != OLD_SHA or
        p.get("classBcsSha256Unchanged") != CLASS_SHA or
        sha(resource(game, CURRENT_LUA)) != OLD_SHA or
        sha(resource(game, CLASS_BCS)) != CLASS_SHA or
        sha(resource(game, DPLAYER)) != DPLAYER_SHA):
        raise Hold("HOLD_V5E_PARENT_V5D_PROOF_OR_SCRIPT_DRIFT")
    return {"count":171, "last":h[-1], "sha":OLD_SHA, "proof":PREV_PROOF}

def snapshot(game):
    files = ("chitin.key", "WeiDU.log", PREV_PROOF, CURRENT_LUA, DPLAYER,
             CLASS_BCS, "override/M_BGXR27.lua", "override/M_BGXR46_WITNESS.lua")
    essential = {"chitin.key", "WeiDU.log", PREV_PROOF, CURRENT_LUA,
                 DPLAYER, CLASS_BCS}
    return {p:sha(resource(game,p), required=p in essential) for p in files}

def unchanged(game, baseline, except_paths=()):
    for name, h in baseline.items():
        if name not in except_paths and sha(resource(game,name),required=False) != h:
            raise Hold("HOLD_V5E_BASELINE_GAME_RESOURCE_DRIFT")

def backup(game, baseline):
    home = os.environ.get("USERPROFILE")
    if not home:
        raise Hold("HOLD_V5E_USERPROFILE_MISSING")
    root = Path(home)/"Documents"/"BGXAI_BACKUPS"
    if root.is_symlink() or (hasattr(root,"is_junction") and root.is_junction()):
        raise Hold("HOLD_V5E_BACKUP_REPARSE")
    root.mkdir(parents=True,exist_ok=True)
    folder=Path(tempfile.mkdtemp(prefix="PRE_BGXV5E_",dir=root))
    for n,h in baseline.items():
        if h is None: continue
        to=folder/n
        to.parent.mkdir(parents=True,exist_ok=True)
        shutil.copy2(resource(game,n),to)
        if sha(to)!=h:
            raise Hold("HOLD_V5E_BACKUP_SHA_DIFFERENT")
    (folder/"SHA256.json").write_text(json.dumps(baseline,indent=2),encoding="utf-8")
    return folder

def compiler(game):
    p=resource(game,"setup-enhanced-powergaming-scripts.exe")
    if sha(p)!=WEIDU_SHA: raise Hold("HOLD_V5E_ORIGINAL_WEIDU_DRIFT")
    return p

def call(game,uninstall=False):
    exe=resource(game,EXE)
    if sha(exe)!=WEIDU_SHA: raise Hold("HOLD_V5E_STAGED_WEIDU_DRIFT")
    args=[str(exe),"--noautoupdate","--no-exit-pause","--game",str(game),
          "--use-lang","ru_ru","--force-uninstall" if uninstall else "--force-install","0"]
    p=subprocess.run(args,cwd=game,stdin=subprocess.DEVNULL,
                     capture_output=True,text=True,errors="replace",check=False,timeout=240)
    output=(p.stdout or "")+"\n"+(p.stderr or "")
    if p.returncode!=0 or re.search(r"(?im)^\s*(ERROR:|FATAL ERROR:)",output):
        raise Hold("HOLD_V5E_NATIVE_WEIDU_STOP_MANUAL_REVIEW")

def installed(game):
    h=history(game)
    if (len(h)!=172 or not LAST_NEXT.match(h[-1]) or
        not LAST_PREV.match(h[-2]) or not LAST_ROOT.match(h[-3])):
        raise Hold("HOLD_V5E_EXACT_LAST172_NOT_FOUND")
    p=json.loads(read(resource(game,PROOF)).decode("utf-8"))
    if (type(p) is not dict or p.get("schema")!=SCHEMA or
        p.get("status")!="V5E_COMBAT_QUICKSLOT_INSTALLED_AWAITING_GAMEPLAY" or
        p.get("installed") is not True or p.get("userApproved") is not True or
        p.get("baseWeiDUCount")!=171 or p.get("newWeiDUComponent")!=172 or
        p.get("previousLuaSha256")!=OLD_SHA or p.get("installedLuaSha256")!=NEW_SHA or
        p.get("previousClassRoutingPreserved") is not True or
        p.get("DPLAYERUnchanged") is not True or
        p.get("originalR49Preserved") is not True or
        sha(resource(game,CURRENT_LUA))!=NEW_SHA or
        sha(resource(game,DPLAYER))!=DPLAYER_SHA or
        sha(resource(game,CLASS_BCS))!=CLASS_SHA):
        raise Hold("HOLD_V5E_INSTALLED_PROOF_OR_RESOURCE_DRIFT")
    return p

def status(game):
    protect(game)
    h=history(game)
    if h and LAST_NEXT.match(h[-1]):
        installed(game)
        return {"schema":SCHEMA,"status":"V5E_COMBAT_QUICKSLOT_INSTALLED_AWAITING_GAMEPLAY",
                "installed":True,"newWeiDUComponent":172,"gameModified":False}
    p=predecessor(game)
    return {"schema":SCHEMA,"status":"V5E_COMBAT_QUICKSLOT_GUARDED_READY_TO_INSTALL",
            "installed":False,"previousWeiDUCount":p["count"],"gameModified":False}

def install(game,token):
    if token!=INSTALL:
        raise Hold("HOLD_V5E_EXACT_TYPED_INSTALL_REQUIRED")
    protect(game,closed=True)
    prev=predecessor(game)
    source_bytes=source()
    for n in (WORK,STAGE,TP2,EXE,PROOF):
        if resource(game,n).exists():
            raise Hold("HOLD_V5E_STAGING_ALREADY_PRESENT")
    compiler(game)
    baseline=snapshot(game)
    saved=backup(game,baseline)
    protect(game,closed=True)
    if predecessor(game)!=prev:
        raise Hold("HOLD_V5E_PARENT_CHANGED_BEFORE_STAGE")
    unchanged(game,baseline)
    resource(game,WORK).mkdir(exist_ok=False)
    resource(game,STAGE).parent.mkdir(parents=True,exist_ok=False)
    resource(game,STAGE).write_bytes(source_bytes)
    resource(game,TP2).write_text(TP2_TEXT,encoding="ascii",newline="\n")
    shutil.copy2(compiler(game),resource(game,EXE))
    if (sha(resource(game,STAGE))!=NEW_SHA or
        sha(resource(game,EXE))!=WEIDU_SHA):
        raise Hold("HOLD_V5E_STAGED_NATIVE_SHA_MISMATCH")
    protect(game,closed=True)
    if predecessor(game)!=prev: raise Hold("HOLD_V5E_PARENT_CHANGED_BEFORE_NATIVE")
    unchanged(game,baseline)
    resource(game,PROOF).write_text(json.dumps({
        "schema":SCHEMA,"status":"V5E_PENDING_NATIVE_REVIEW_IF_STOP",
        "backup":str(saved),"baselineSnapshot":baseline,
        "baseWeiDUCount":prev["count"],"previousLuaSha256":OLD_SHA,
        "installedLuaSha256":NEW_SHA},indent=2),encoding="utf-8")
    # Exactly one native mutation; no automatic retry or rollback after HOLD.
    call(game)
    h=history(game)
    if (len(h)!=172 or h[-2]!=prev["last"] or
        not LAST_NEXT.match(h[-1]) or
        sha(resource(game,CURRENT_LUA))!=NEW_SHA or
        sha(resource(game,CLASS_BCS))!=CLASS_SHA):
        raise Hold("HOLD_V5E_NATIVE_POST_COMPILE_CHECK")
    unchanged(game,baseline,("WeiDU.log",CURRENT_LUA))
    evidence={
        "schema":SCHEMA,"status":"V5E_COMBAT_QUICKSLOT_INSTALLED_AWAITING_GAMEPLAY",
        "installed":True,"userApproved":True,"gameModified":True,
        "baseWeiDUCount":171,"newWeiDUComponent":172,
        "previousComponentPreserved":True,"originalR49Preserved":True,
        "previousClassRoutingPreserved":True,"DPLAYERUnchanged":True,
        "previousLuaSha256":OLD_SHA,"installedLuaSha256":NEW_SHA,
        "classBcsSha256Unchanged":CLASS_SHA,
        "player1EquipmentExcludedByLuaNativeSlotGuard":True,
        "companionEquipLiveVerified":False,
        "backup":str(saved),"baselineSnapshot":baseline,
        "ordersSentAtInstall":0,"noAutoRetry":True,"noAutoRollback":True}
    resource(game,PROOF).write_text(json.dumps(evidence,indent=2),encoding="utf-8")
    return evidence

def undo(game,token):
    if token!=ROLLBACK:
        raise Hold("HOLD_V5E_EXACT_LAST_ONLY_ROLLBACK_TOKEN_REQUIRED")
    protect(game,closed=True)
    p=installed(game)
    baseline=p.get("baselineSnapshot")
    if (type(baseline) is not dict or
        baseline.get(CURRENT_LUA)!=OLD_SHA or
        baseline.get(CLASS_BCS)!=CLASS_SHA or
        baseline.get(DPLAYER)!=DPLAYER_SHA):
        raise Hold("HOLD_V5E_MISSING_RESTORE_HASHES")
    unchanged(game,baseline,("WeiDU.log",CURRENT_LUA))
    home=os.environ.get("USERPROFILE")
    root=Path(home)/"Documents"/"BGXAI_BACKUPS" if home else None
    back=Path(p.get("backup",""))
    if (root is None or back.parent!=root or
        not back.name.startswith("PRE_BGXV5E_") or
        not back.is_dir() or back.is_symlink()):
        raise Hold("HOLD_V5E_BACKUP_DIRECTORY_UNTRUSTED")
    if json.loads(read(back/"SHA256.json").decode("utf-8"))!=baseline:
        raise Hold("HOLD_V5E_BACKUP_MANIFEST_DRIFT")
    for n,expected in baseline.items():
        if expected is not None and sha(back/n)!=expected:
            raise Hold("HOLD_V5E_BACKUP_SOURCE_BYTES_DRIFT")
    call(game,uninstall=True)
    h=history(game)
    if (len(h)!=171 or not LAST_PREV.match(h[-1]) or
        sha(resource(game,CURRENT_LUA))!=OLD_SHA or
        sha(resource(game,CLASS_BCS))!=CLASS_SHA or
        sha(resource(game,DPLAYER))!=DPLAYER_SHA):
        raise Hold("HOLD_V5E_NATIVE_ROLLBACK_STOP_MANUAL_REVIEW")
    unchanged(game,baseline,("WeiDU.log",))
    p["status"]="V5E_ROLLED_BACK_TO_V5D_LAST171"
    p["installed"]=False
    p["rollbackUtc"]=datetime.now(timezone.utc).isoformat()
    resource(game,PROOF).write_text(json.dumps(p,indent=2),encoding="utf-8")
    return {"schema":SCHEMA,"status":"V5E_LAST_ONLY_RESTORED_V5D",
            "installed":False,"gameModified":True,
            "noAutoRetry":True}

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--game",required=True,type=Path)
    p.add_argument("--onefile-hub-guarded",action="store_true")
    p.add_argument("--approved-token",default="")
    args=p.parse_args()
    if not args.onefile_hub_guarded or args.approved_token!=OPEN:
        print(json.dumps({"schema":SCHEMA,
                          "status":"HOLD_V5E_ORIGINAL_ONEFILE_TYPED_APPROVAL"}))
        return 3
    print("V5E NPC combat quickslot, NPC equipment unchanged: "
          "0=exit, 1=status RO, 2=guarded install after V5D last171, 3=last-only rollback")
    choice=input("V5E choice [0]: ").strip()
    if choice not in ("1","2","3"):
        print(json.dumps({"schema":SCHEMA,"status":"V5E_CANCELLED_NO_WRITES"}))
        return 0
    op={"1":"status","2":"install","3":"rollback"}[choice]
    token=""
    if op!="status":
        expected=INSTALL if op=="install" else ROLLBACK
        token=input("Type "+expected+" exactly (Enter cancels): ").strip()
        if token!=expected:
            print(json.dumps({"schema":SCHEMA,"status":"V5E_DECLINED_NO_WRITES"}))
            return 0
    try:
        result={"status":status,"install":install,"rollback":undo}[op](
            args.game,token) if op!="status" else status(args.game)
        ret=0
    except (Hold,OSError,ValueError,TypeError,KeyError,AttributeError,
            subprocess.TimeoutExpired) as exc:
        reason=str(exc).split(":",1)[0]
        if not re.fullmatch(r"HOLD_[A-Z0-9_]{5,130}",reason):
            reason="HOLD_V5E_UNEXPECTED_NATIVE_STATE"
        result={"schema":SCHEMA,"status":"V5E_STOP_MANUAL_REVIEW",
                "reason":reason,"gameModifiedUnknown":op!="status",
                "ordersSent":0,"noAutoRetry":True,"noAutoRollback":True}
        ret=3
    print(json.dumps(result,ensure_ascii=False,indent=2))
    return ret

if __name__=="__main__":
    raise SystemExit(main())
