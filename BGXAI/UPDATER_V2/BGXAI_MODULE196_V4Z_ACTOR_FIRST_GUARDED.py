#!/usr/bin/env python3
"""BGXAI onefile 196: guarded native actor-first multiactor melee equipment.

Real user #166: Khalid's STAF01 was physically equipped once.
V4Z uses exact native385, actor-specific proficiency, ranked backpack candidates,
first empty weapon quickslot, verified physical move, bounded repeat.
Peaceful idle only; target-specific combat DPR is not installed.
One original updater, direct last166 V4X successor, no module195 prerequisite.
Backup and typed approval. No auto rollback on HOLD.
"""
from __future__ import annotations
import argparse
import csv
from datetime import datetime,timezone
import hashlib
import io
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

SCHEMA="BGXAI_V4Z_ACTOR_FIRST_DIRECT_LAST167_GUARDED_V1"
GAME=Path(r"C:\Games\BG_EET_FOXX_NEW")
SRC=Path(__file__).resolve().parents[2]/(
 "BGXAI/BUILD/WEAPON_INVENTORY_PRIORITY_V4_20261126/M_BGXAW_V4Z_SOURCE_ONLY.lua")
OLD_SHA="30146fc5a363d24be72237426799eeb7942f48d745deb227bdf7f1fb4271399c"
NEW_SHA="3daee73d7fa2ccc5049da78aa71120bc11890613731c62d8cba6fc48b577b3d1"
NEW_BYTES=26670
WEIDU_SHA="0d17e26e3f3ef5b36796eb0ee8ae73cb851d8b62c9702c2e224da2945caafb75"
GAME_KEY_SHA="ad67498a222043421c39bcdb2026abf6cdf0fbd160cba51135ab61d6a85d9515"
DPLAYER_SHA="8cee1874ae9b6d269764e1c76edf6e9189583a02c66de5d4b2a4fee1388db2c3"
BDDEFAI_SHA="421ca9a8e47559be535713fea9404976eb9243033701892af4748d449961d241"
CURRENT_LUA="override/M_BGXAW.lua"
DPLAYER="override/DPLAYER.BCS"
BDDEFAI="override/BDDEFAI.BCS"
PROOF_PREV="BGXV4X/PROOF.json"
WORK="BGXV4Z"
PROOF="BGXV4Z/PROOF.json"
EXE="BGXV4Z/setup-BGXV4Z.exe"
TP2="BGXV4Z/setup-BGXV4Z.tp2"
STAGE="BGXV4Z/staged/M_BGXAW.lua"
OPEN="INSTALL_BGXAI_V4Z_ACTOR_FIRST_GUARDED"
INSTALL="INSTALL_BGXAI_V4Z_ACTOR_FIRST_NATIVE_LAST167"
ROLLBACK="ROLLBACK_BGXAI_V4Z_RESTORE_LAST166_ONLY"
LAST166=re.compile(
 r"^~(?:[^~]*[/\\])?BGXV4X[/\\]SETUP-BGXV4X[.]TP2~\s+#0\s+#0(?:\s|$)",re.I)
LAST167=re.compile(
 r"^~(?:[^~]*[/\\])?BGXV4Z[/\\]SETUP-BGXV4Z[.]TP2~\s+#0\s+#0(?:\s|$)",re.I)
TP2_TEXT=(
 "BACKUP ~BGXV4Z/backup~\n"
 "AUTHOR ~BGXAI V4Z physical equipment manual rearm~\n"
 "BEGIN ~BGXAI V4Z native385 manual rearm max2 at safe idle~\n"
 "COPY ~BGXV4Z/staged/M_BGXAW.lua~ ~override/M_BGXAW.lua~\n"
)
class Hold(ValueError): pass
def digest(b):return hashlib.sha256(b).hexdigest()
def path(game,name):
 if not name or name.startswith("/") or "\\" in name or ".." in name:
  raise Hold("HOLD_V4Z_BAD_RESOURCE_PATH")
 p=game/name
 if game.resolve() not in p.resolve(strict=False).parents:
  raise Hold("HOLD_V4Z_ESCAPE_GAME")
 return p
def read(p,required=True):
 if p.is_symlink() or (hasattr(p,"is_junction") and p.is_junction()):
  raise Hold("HOLD_V4Z_SYMLINK_OR_REPARSE")
 if not p.is_file():
  if required:raise Hold("HOLD_V4Z_REQUIRED_RESOURCE_ABSENT")
  return None
 return p.read_bytes()
def sha(p,required=True):
 b=read(p,required)
 return digest(b) if b is not None else None
def protect(game,closed=False):
 if os.name!="nt" or os.path.normcase(os.path.abspath(game))!=\
    os.path.normcase(os.path.abspath(GAME)) or game.is_symlink():
  raise Hold("HOLD_V4Z_EXACT_WIN_EET_ONLY")
 if sha(path(game,"chitin.key"))!=GAME_KEY_SHA:
  raise Hold("HOLD_V4Z_WRONG_GAME_CHITIN")
 if closed:
  proc=subprocess.run(["tasklist.exe","/FO","CSV","/NH"],
      capture_output=True,text=True,errors="replace",check=False,
      stdin=subprocess.DEVNULL,timeout=20)
  if proc.returncode!=0:raise Hold("HOLD_V4Z_GAME_PROCESS_STATE_UNAVAILABLE")
  blockers={"baldur.exe","baldurii.exe","bg2ee.exe","infinityloader.exe",
     "weidu.exe","setup-bgxv4r.exe","setup-bgxv4u.exe","setup-bgxv4w.exe", "setup-bgxv4x.exe", "setup-bgxv4y.exe", "setup-bgxv4z.exe",
     "setup-enhanced-powergaming-scripts.exe"}
  if any(row and row[0].strip().lower() in blockers
         for row in csv.reader(io.StringIO(proc.stdout))):
   raise Hold("HOLD_V4Z_GAME_LOADER_WEIDU_RUNNING")
def history(game):
 lines=read(path(game,"WeiDU.log")).decode(
     "utf-8-sig",errors="replace").splitlines()
 return [line.strip() for line in lines if line.lstrip().startswith("~")]
def source():
 raw=read(SRC)
 if len(raw)!=NEW_BYTES or digest(raw)!=NEW_SHA:
  raise Hold("HOLD_V4Z_IMMUTABLE_NATIVE_ACTION_SOURCE_DRIFT")
 required=(b"local CLASS_RESTRICTION=",b"local RACE_RESTRICTION=",
           b"BGXAI_V4ActionGate",b"BGXAI_V4ActionRun",
           b"EEex_Action_QueueResponseStringOnAIBase",
           b"HOLD_ACTION472_CURRENT_CONTEXT_OR_ITEM_UNPROVEN",
           b"HOLD_ACTION472_NATIVE385_NOT_QUEUED",
            b"PHYSICAL_EQUIP_VERIFIED",b"parsedNativeAction",
           b"XEquipItem(",b"MANUAL_BACKPACK_REARM",b"manualRearmGate(",
           b"ACTOR_FIRST_RANKED",b"actorPips(",b"targetSlot=candidate.targetSlot")
 if any(k not in raw for k in required) or \
    b"S.prepared" in raw or b"expected.actor" in raw or \
    b"EEex_Action_AddSpriteStartedActionListener(" in raw or \
    b"ClearActions(" in raw:
  raise Hold("HOLD_V4Z_RUNTIME_SCRIPT_UNSAFE_OR_CROSS_CALL_IDENTITY")
 return raw

def last166(game):
 h=history(game)
 if len(h)!=166 or not LAST166.match(h[-1]):
  raise Hold("HOLD_V4Z_NOT_EXACT_USER_LAST166")
 p=json.loads(read(path(game,PROOF_PREV)).decode("utf-8"))
 if (type(p) is not dict or
     p.get("status")!="V4X_NATIVE_EQUIP_PHYSICAL_VERIFY_INSTALLED_AWAITING_GAMEPLAY" or
     p.get("installed") is not True or
     p.get("userApproved") is not True or
     p.get("previousComponent165Preserved") is not True or
     p.get("originalR49Preserved") is not True or
     p.get("DPLAYERUnchanged") is not True or
     p.get("installedLuaSha256")!=OLD_SHA or
     p.get("gameplayEquippedVerified") is not False or
     sha(path(game,CURRENT_LUA))!=OLD_SHA or
     sha(path(game,DPLAYER))!=DPLAYER_SHA or
     sha(path(game,BDDEFAI))!=BDDEFAI_SHA):
  raise Hold("HOLD_V4Z_LAST166_PROOF_OR_ORIGINAL_RESOURCES_DRIFT")
 return p

def snapshot(game):
 paths=("chitin.key","WeiDU.log",PROOF_PREV,CURRENT_LUA,
        DPLAYER,BDDEFAI,"override/M_BGXR27.lua",
        "override/M_BGXR46_WITNESS.lua")
 return {n:sha(path(game,n),required=n in (
         "chitin.key","WeiDU.log",PROOF_PREV,CURRENT_LUA,DPLAYER,BDDEFAI))
         for n in paths}
def unchanged(game,snap,except_names=()):
 for k,v in snap.items():
  if k not in except_names and sha(path(game,k),required=False)!=v:
   raise Hold("HOLD_V4Z_BASELINE_RESOURCE_CHANGED")
def backup(game,snap):
 home=os.environ.get("USERPROFILE")
 if not home:raise Hold("HOLD_V4Z_USERPROFILE_UNAVAILABLE")
 root=Path(home)/"Documents"/"BGXAI_BACKUPS"
 if root.is_symlink() or (hasattr(root,"is_junction") and root.is_junction()):
  raise Hold("HOLD_V4Z_BACKUP_REPARSE")
 root.mkdir(parents=True,exist_ok=True)
 folder=Path(tempfile.mkdtemp(prefix="PRE_BGXV4Z_",dir=root))
 for n,h in snap.items():
  if h is None:continue
  target=folder/n
  target.parent.mkdir(parents=True,exist_ok=True)
  shutil.copy2(path(game,n),target)
  if sha(target)!=h:raise Hold("HOLD_V4Z_BACKUP_BYTE_SHA_MISMATCH")
 (folder/"SHA256.json").write_text(json.dumps(snap,indent=2),encoding="utf-8")
 return folder
def compiler(game):
 p=path(game,"setup-enhanced-powergaming-scripts.exe")
 if sha(p)!=WEIDU_SHA:raise Hold("HOLD_V4Z_WEIDU_ORIGINAL_BINARY_DRIFT")
 return p
def call(game,uninstall=False):
 exe=path(game,EXE)
 if sha(exe)!=WEIDU_SHA:raise Hold("HOLD_V4Z_STAGED_COMPILER_DRIFT")
 argv=[str(exe),"--noautoupdate","--no-exit-pause",
       "--game",str(game),"--use-lang","ru_ru",
       "--force-uninstall" if uninstall else "--force-install","0"]
 result=subprocess.run(argv,cwd=game,stdin=subprocess.DEVNULL,
    capture_output=True,text=True,errors="replace",check=False,timeout=240)
 output=(result.stdout or "")+"\n"+(result.stderr or "")
 if result.returncode!=0 or re.search(r"(?im)^\s*(ERROR:|FATAL ERROR:)",output):
  raise Hold("HOLD_V4Z_NATIVE_WEIDU_STOP_PRESERVE_OUTPUT")
def last167(game):
 h=history(game)
 if len(h)!=167 or not LAST166.match(h[-2]) or not LAST167.match(h[-1]):
  raise Hold("HOLD_V4Z_NOT_EXACT_LAST167")
 p=json.loads(read(path(game,PROOF)).decode("utf-8"))
 if (type(p) is not dict or p.get("schema")!=SCHEMA or
     p.get("status")!="V4Z_ACTOR_FIRST_INSTALLED_AWAITING_GAMEPLAY" or
     p.get("installed") is not True or
     p.get("userApproved") is not True or
     p.get("previousLuaSha256")!=OLD_SHA or
     p.get("installedLuaSha256")!=NEW_SHA or
     p.get("gameplayEquippedVerified") is not False or
     p.get("previousComponent166Preserved") is not True or
     sha(path(game,CURRENT_LUA))!=NEW_SHA or
     sha(path(game,DPLAYER))!=DPLAYER_SHA or
     sha(path(game,BDDEFAI))!=BDDEFAI_SHA):
  raise Hold("HOLD_V4Z_ACTUAL_GAME_LAST167_OR_PROOF_INVALID")
 return p

def status(game):
 protect(game)
 h=history(game)
 if len(h)==166:
  last166(game)
  return {"schema":SCHEMA,"status":"V4Z_NOT_INSTALLED_LAST166_UNCHANGED",
          "installed":False,"gameModified":False}
 p=last167(game)
 return {"schema":SCHEMA,"status":"V4Z_INSTALLED_LAST167_AWAITING_GAMEPLAY",
         "installed":True,"gameModified":False,
         "gameplayEquippedVerified":False}
def install(game,token):
 if token!=INSTALL:raise Hold("HOLD_V4Z_EXACT_TYPED_INSTALL_REQUIRED")
 protect(game,closed=True)
 last166(game)
 new=source()
 for n in (WORK,STAGE,TP2,EXE,PROOF):
  if path(game,n).exists():raise Hold("HOLD_V4Z_STAGING_ALREADY_EXISTS")
 compiler(game)
 baseline=snapshot(game)
 saved=backup(game,baseline)
 protect(game,closed=True);last166(game);unchanged(game,baseline)
 path(game,WORK).mkdir(exist_ok=False)
 path(game,STAGE).parent.mkdir(parents=True,exist_ok=False)
 path(game,STAGE).write_bytes(new)
 path(game,TP2).write_text(TP2_TEXT,encoding="ascii",newline="\n")
 shutil.copy2(compiler(game),path(game,EXE))
 if sha(path(game,STAGE))!=NEW_SHA or sha(path(game,EXE))!=WEIDU_SHA:
  raise Hold("HOLD_V4Z_STAGING_NATIVE_ASSET_DRIFT")
 protect(game,closed=True);last166(game);unchanged(game,baseline)
 path(game,PROOF).write_text(json.dumps({
  "schema":SCHEMA,"status":"V4Z_PENDING_WEIDU_MANUAL_REVIEW_IF_STOP",
  "backup":str(saved),"baselineSnapshot":baseline,
  "previousLuaSha256":OLD_SHA,"installedLuaSha256":NEW_SHA},indent=2),encoding="utf-8")
 # Game mutation starts now. No automated rollback/retry under any condition.
 call(game)
 h=history(game)
 if len(h)!=167 or not LAST166.match(h[-2]) or not LAST167.match(h[-1]):
  raise Hold("HOLD_V4Z_AFTER_NATIVE_INSTALL_NOT_LAST167")
 if sha(path(game,CURRENT_LUA))!=NEW_SHA:
  raise Hold("HOLD_V4Z_RUNTIME_SOURCE_NOT_CHANGED")
 unchanged(game,baseline,("WeiDU.log",CURRENT_LUA))
 evidence={
  "schema":SCHEMA,
  "status":"V4Z_ACTOR_FIRST_INSTALLED_AWAITING_GAMEPLAY",
  "installed":True,"userApproved":True,"gameModified":True,
  "newWeiDUComponent":167,"previousComponent166Preserved":True,
  "originalR49Preserved":True,"DPLAYERUnchanged":True,
  "previousLuaSha256":OLD_SHA,"installedLuaSha256":NEW_SHA,
  "backup":str(saved),"baselineSnapshot":baseline,
  "ordersSentAtInstall":0,"gameplayEquippedVerified":False,
  "noAutoRetry":True}
 path(game,PROOF).write_text(json.dumps(evidence,indent=2),encoding="utf-8")
 return evidence
def undo(game,token):
 if token!=ROLLBACK:raise Hold("HOLD_V4Z_EXACT_LAST_ONLY_UNDO_TOKEN")
 protect(game,closed=True)
 p=last167(game)
 baseline=p["baselineSnapshot"]
 if not isinstance(baseline,dict) or baseline.get(CURRENT_LUA)!=OLD_SHA:
  raise Hold("HOLD_V4Z_RESTORE_PREIMAGE_MISSING")
 unchanged(game,baseline,("WeiDU.log",CURRENT_LUA))
 home=os.environ.get("USERPROFILE")
 root=Path(home)/"Documents"/"BGXAI_BACKUPS" if home else None
 back=Path(p.get("backup",""))
 if (root is None or back.parent!=root or
     not back.name.startswith("PRE_BGXV4Z_") or
     back.is_symlink() or not back.is_dir()):
  raise Hold("HOLD_V4Z_EXTERNAL_BACKUP_UNTRUSTED")
 if json.loads(read(back/"SHA256.json").decode("utf-8"))!=baseline:
  raise Hold("HOLD_V4Z_BACKUP_INDEX_CHANGED")
 for n,expected in baseline.items():
  if expected is not None and sha(back/n)!=expected:
   raise Hold("HOLD_V4Z_BACKUP_SOURCE_CHANGED")
 call(game,uninstall=True)
 h=history(game)
 if len(h)!=166 or not LAST166.match(h[-1]) or \
    sha(path(game,CURRENT_LUA))!=OLD_SHA:
  raise Hold("HOLD_V4Z_NATIVE_ROLLBACK_MANUAL_REVIEW")
 unchanged(game,baseline,("WeiDU.log",))
 p["status"]="V4Z_ROLLED_BACK_TO_LAST166"
 p["installed"]=False
 p["rollbackUtc"]=datetime.now(timezone.utc).isoformat()
 path(game,PROOF).write_text(json.dumps(p,indent=2),encoding="utf-8")
 return {"schema":SCHEMA,"status":"V4Z_RESTORED_LAST166",
         "installed":False,"gameModified":True,"noAutoRetry":True}
def main():
 p=argparse.ArgumentParser(description=__doc__)
 p.add_argument("--game",required=True,type=Path)
 p.add_argument("--onefile-hub-guarded",action="store_true")
 p.add_argument("--approved-token",default="")
 args=p.parse_args()
 if not args.onefile_hub_guarded or args.approved_token!=OPEN:
  print(json.dumps({"schema":SCHEMA,
      "status":"HOLD_V4Z_ORIGINAL_ONEFILE_TYPED_APPROVAL"}))
  return 3
 print("V4Z actor-first multi-actor equipment: "
       "0=exit, 1=status RO, 2=guarded install last167, 3=last-only rollback")
 choice=input("V4Z choice [0]: ").strip()
 if choice not in ("1","2","3"):
  print(json.dumps({"schema":SCHEMA,"status":"V4Z_CANCELLED_NO_WRITES"}))
  return 0
 op={"1":"status","2":"install","3":"rollback"}[choice]
 token=""
 if op!="status":
  expected=INSTALL if op=="install" else ROLLBACK
  token=input("Type "+expected+" exactly (Enter cancels): ").strip()
  if token!=expected:
   print(json.dumps({"schema":SCHEMA,"status":"V4Z_DECLINED_NO_WRITES"}))
   return 0
 try:
  result={"status":status,"install":install,"rollback":undo}[op](
   args.game,token) if op!="status" else status(args.game)
  ret=0
 except (Hold,OSError,ValueError,TypeError,KeyError,AttributeError,
         subprocess.TimeoutExpired) as exc:
  reason=str(exc).split(":",1)[0]
  if not re.fullmatch(r"HOLD_[A-Z0-9_]{5,130}",reason):
   reason="HOLD_V4Z_UNEXPECTED_NATIVE_STATE"
  result={"schema":SCHEMA,"status":"V4Z_STOP_MANUAL_REVIEW","reason":reason,
          "gameModifiedUnknown":op!="status","ordersSent":0,
          "noAutoRetry":True,"noAutoRollback":True}
  ret=3
 print(json.dumps(result,ensure_ascii=False,indent=2))
 return ret
if __name__=="__main__":
 raise SystemExit(main())
