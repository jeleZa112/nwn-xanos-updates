#!/usr/bin/env python3
"""BGXAI original onefile 193: remove EEex trigger/action userdata handoff.

Actual user #164 EEex log: STAF01 is eligible, 26 repeated actions472,
but no queued XEquip. Last source stored Lua userdata in S.prepared[id]
and rejected callback wrapper identity via expected.actor~=actor SILENTLY.
Lua EEex action472 now independently proves current actor/inventory and
queues once. It logs action-phase causes and checks native queue length.
All item/actor/scene guards stay; no manual/EPS action interruption.
Only override/M_BGXAW.lua is replaced via WeiDU last164 -> last165,
typed and externally backed up. No auto retry or rollback.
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

SCHEMA="BGXAI_V4W_NATIVE_SINGLE_CALLBACK_LAST165_GUARDED_V1"
GAME=Path(r"C:\Games\BG_EET_FOXX_NEW")
SRC=Path(__file__).resolve().parents[2]/(
 "BGXAI/BUILD/WEAPON_INVENTORY_PRIORITY_V4_20261126/M_BGXAW_V4W_SOURCE_ONLY.lua")
OLD_SHA="31b5515e22b94ee5ae949efcc0f974aecc0c47097f197c4bcc6076c821768c07"
NEW_SHA="4df1a6710c9337f9efc9f5fe2106d6740da9655a69c4b286848c82a58839f9c5"
NEW_BYTES=16922
WEIDU_SHA="0d17e26e3f3ef5b36796eb0ee8ae73cb851d8b62c9702c2e224da2945caafb75"
GAME_KEY_SHA="ad67498a222043421c39bcdb2026abf6cdf0fbd160cba51135ab61d6a85d9515"
DPLAYER_SHA="8cee1874ae9b6d269764e1c76edf6e9189583a02c66de5d4b2a4fee1388db2c3"
BDDEFAI_SHA="421ca9a8e47559be535713fea9404976eb9243033701892af4748d449961d241"
CURRENT_LUA="override/M_BGXAW.lua"
DPLAYER="override/DPLAYER.BCS"
BDDEFAI="override/BDDEFAI.BCS"
PROOF_PREV="BGXV4V/PROOF.json"
WORK="BGXV4W"
PROOF="BGXV4W/PROOF.json"
EXE="BGXV4W/setup-BGXV4W.exe"
TP2="BGXV4W/setup-BGXV4W.tp2"
STAGE="BGXV4W/staged/M_BGXAW.lua"
OPEN="INSTALL_BGXAI_V4W_NATIVE_DISPATCH_BRIDGE_GUARDED"
INSTALL="INSTALL_BGXAI_V4W_NATIVE_CURRENT_ACTION165"
ROLLBACK="ROLLBACK_BGXAI_V4W_RESTORE_LAST164_ONLY"
LAST164=re.compile(
 r"^~(?:[^~]*[/\\])?BGXV4V[/\\]SETUP-BGXV4V[.]TP2~\s+#0\s+#0(?:\s|$)",re.I)
LAST165=re.compile(
 r"^~(?:[^~]*[/\\])?BGXV4W[/\\]SETUP-BGXV4W[.]TP2~\s+#0\s+#0(?:\s|$)",re.I)
TP2_TEXT=(
 "BACKUP ~BGXV4W/backup~\n"
 "AUTHOR ~BGXAI V4W single-action native equipment dispatch~\n"
 "BEGIN ~BGXAI V4W independent actor item action472 proof and equip~\n"
 "COPY ~BGXV4W/staged/M_BGXAW.lua~ ~override/M_BGXAW.lua~\n"
)
class Hold(ValueError): pass
def digest(b):return hashlib.sha256(b).hexdigest()
def path(game,name):
 if not name or name.startswith("/") or "\\" in name or ".." in name:
  raise Hold("HOLD_V4W_BAD_RESOURCE_PATH")
 p=game/name
 if game.resolve() not in p.resolve(strict=False).parents:
  raise Hold("HOLD_V4W_ESCAPE_GAME")
 return p
def read(p,required=True):
 if p.is_symlink() or (hasattr(p,"is_junction") and p.is_junction()):
  raise Hold("HOLD_V4W_SYMLINK_OR_REPARSE")
 if not p.is_file():
  if required:raise Hold("HOLD_V4W_REQUIRED_RESOURCE_ABSENT")
  return None
 return p.read_bytes()
def sha(p,required=True):
 b=read(p,required)
 return digest(b) if b is not None else None
def protect(game,closed=False):
 if os.name!="nt" or os.path.normcase(os.path.abspath(game))!=\
    os.path.normcase(os.path.abspath(GAME)) or game.is_symlink():
  raise Hold("HOLD_V4W_EXACT_WIN_EET_ONLY")
 if sha(path(game,"chitin.key"))!=GAME_KEY_SHA:
  raise Hold("HOLD_V4W_WRONG_GAME_CHITIN")
 if closed:
  proc=subprocess.run(["tasklist.exe","/FO","CSV","/NH"],
      capture_output=True,text=True,errors="replace",check=False,
      stdin=subprocess.DEVNULL,timeout=20)
  if proc.returncode!=0:raise Hold("HOLD_V4W_GAME_PROCESS_STATE_UNAVAILABLE")
  blockers={"baldur.exe","baldurii.exe","bg2ee.exe","infinityloader.exe",
     "weidu.exe","setup-bgxv4r.exe","setup-bgxv4u.exe","setup-bgxv4w.exe",
     "setup-enhanced-powergaming-scripts.exe"}
  if any(row and row[0].strip().lower() in blockers
         for row in csv.reader(io.StringIO(proc.stdout))):
   raise Hold("HOLD_V4W_GAME_LOADER_WEIDU_RUNNING")
def history(game):
 lines=read(path(game,"WeiDU.log")).decode(
     "utf-8-sig",errors="replace").splitlines()
 return [line.strip() for line in lines if line.lstrip().startswith("~")]
def source():
 raw=read(SRC)
 if len(raw)!=NEW_BYTES or digest(raw)!=NEW_SHA:
  raise Hold("HOLD_V4W_IMMUTABLE_NATIVE_ACTION_SOURCE_DRIFT")
 required=(b"local CLASS_RESTRICTION=",b"local RACE_RESTRICTION=",
           b"BGXAI_V4ActionGate",b"BGXAI_V4ActionRun",
           b"EEex_Action_QueueResponseStringOnAIBase",
           b"HOLD_ACTION472_CURRENT_CONTEXT_OR_ITEM_UNPROVEN",
           b"HOLD_ACTION472_NO_QUEUED_NATIVE_ACTION_AFTER_PARSE",
           b"XEquipItem(")
 if any(k not in raw for k in required) or \
    b"S.prepared" in raw or b"expected.actor" in raw or \
    b"EEex_Action_AddSpriteStartedActionListener(" in raw or \
    b"ClearActions(" in raw:
  raise Hold("HOLD_V4W_RUNTIME_SCRIPT_UNSAFE_OR_CROSS_CALL_IDENTITY")
 return raw

def last164(game):
 h=history(game)
 if len(h)!=164 or not LAST164.match(h[-1]):
  raise Hold("HOLD_V4W_NOT_EXACT_USER_LAST164")
 p=json.loads(read(path(game,PROOF_PREV)).decode("utf-8"))
 if (type(p) is not dict or
     p.get("status")!="V4V_NATIVE_EFFECTS_FIXED_AWAITING_GAMEPLAY" or
     p.get("installed") is not True or
     p.get("userApproved") is not True or
     p.get("previousComponent163Preserved") is not True or
     p.get("originalR49Preserved") is not True or
     p.get("DPLAYERUnchanged") is not True or
     p.get("installedLuaSha256")!=OLD_SHA or
     p.get("gameplayEquippedVerified") is not False or
     sha(path(game,CURRENT_LUA))!=OLD_SHA or
     sha(path(game,DPLAYER))!=DPLAYER_SHA or
     sha(path(game,BDDEFAI))!=BDDEFAI_SHA):
  raise Hold("HOLD_V4W_LAST164_PROOF_OR_ORIGINAL_RESOURCES_DRIFT")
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
   raise Hold("HOLD_V4W_BASELINE_RESOURCE_CHANGED")
def backup(game,snap):
 home=os.environ.get("USERPROFILE")
 if not home:raise Hold("HOLD_V4W_USERPROFILE_UNAVAILABLE")
 root=Path(home)/"Documents"/"BGXAI_BACKUPS"
 if root.is_symlink() or (hasattr(root,"is_junction") and root.is_junction()):
  raise Hold("HOLD_V4W_BACKUP_REPARSE")
 root.mkdir(parents=True,exist_ok=True)
 folder=Path(tempfile.mkdtemp(prefix="PRE_BGXV4W_",dir=root))
 for n,h in snap.items():
  if h is None:continue
  target=folder/n
  target.parent.mkdir(parents=True,exist_ok=True)
  shutil.copy2(path(game,n),target)
  if sha(target)!=h:raise Hold("HOLD_V4W_BACKUP_BYTE_SHA_MISMATCH")
 (folder/"SHA256.json").write_text(json.dumps(snap,indent=2),encoding="utf-8")
 return folder
def compiler(game):
 p=path(game,"setup-enhanced-powergaming-scripts.exe")
 if sha(p)!=WEIDU_SHA:raise Hold("HOLD_V4W_WEIDU_ORIGINAL_BINARY_DRIFT")
 return p
def call(game,uninstall=False):
 exe=path(game,EXE)
 if sha(exe)!=WEIDU_SHA:raise Hold("HOLD_V4W_STAGED_COMPILER_DRIFT")
 argv=[str(exe),"--noautoupdate","--no-exit-pause",
       "--game",str(game),"--use-lang","ru_ru",
       "--force-uninstall" if uninstall else "--force-install","0"]
 result=subprocess.run(argv,cwd=game,stdin=subprocess.DEVNULL,
    capture_output=True,text=True,errors="replace",check=False,timeout=240)
 output=(result.stdout or "")+"\n"+(result.stderr or "")
 if result.returncode!=0 or re.search(r"(?im)^\s*(ERROR:|FATAL ERROR:)",output):
  raise Hold("HOLD_V4W_NATIVE_WEIDU_STOP_PRESERVE_OUTPUT")
def last165(game):
 h=history(game)
 if len(h)!=165 or not LAST164.match(h[-2]) or not LAST165.match(h[-1]):
  raise Hold("HOLD_V4W_NOT_EXACT_LAST165")
 p=json.loads(read(path(game,PROOF)).decode("utf-8"))
 if (type(p) is not dict or p.get("schema")!=SCHEMA or
     p.get("status")!="V4W_NATIVE_DISPATCH_BRIDGE_INSTALLED_AWAITING_GAMEPLAY" or
     p.get("installed") is not True or
     p.get("userApproved") is not True or
     p.get("previousLuaSha256")!=OLD_SHA or
     p.get("installedLuaSha256")!=NEW_SHA or
     p.get("gameplayEquippedVerified") is not False or
     p.get("previousComponent164Preserved") is not True or
     sha(path(game,CURRENT_LUA))!=NEW_SHA or
     sha(path(game,DPLAYER))!=DPLAYER_SHA or
     sha(path(game,BDDEFAI))!=BDDEFAI_SHA):
  raise Hold("HOLD_V4W_ACTUAL_GAME_LAST165_OR_PROOF_INVALID")
 return p

def status(game):
 protect(game)
 h=history(game)
 if len(h)==164:
  last164(game)
  return {"schema":SCHEMA,"status":"V4W_NOT_INSTALLED_LAST164_UNCHANGED",
          "installed":False,"gameModified":False}
 p=last165(game)
 return {"schema":SCHEMA,"status":"V4W_INSTALLED_LAST165_AWAITING_GAMEPLAY",
         "installed":True,"gameModified":False,
         "gameplayEquippedVerified":False}
def install(game,token):
 if token!=INSTALL:raise Hold("HOLD_V4W_EXACT_TYPED_INSTALL_REQUIRED")
 protect(game,closed=True)
 last164(game)
 new=source()
 for n in (WORK,STAGE,TP2,EXE,PROOF):
  if path(game,n).exists():raise Hold("HOLD_V4W_STAGING_ALREADY_EXISTS")
 compiler(game)
 baseline=snapshot(game)
 saved=backup(game,baseline)
 protect(game,closed=True);last164(game);unchanged(game,baseline)
 path(game,WORK).mkdir(exist_ok=False)
 path(game,STAGE).parent.mkdir(parents=True,exist_ok=False)
 path(game,STAGE).write_bytes(new)
 path(game,TP2).write_text(TP2_TEXT,encoding="ascii",newline="\n")
 shutil.copy2(compiler(game),path(game,EXE))
 if sha(path(game,STAGE))!=NEW_SHA or sha(path(game,EXE))!=WEIDU_SHA:
  raise Hold("HOLD_V4W_STAGING_NATIVE_ASSET_DRIFT")
 protect(game,closed=True);last164(game);unchanged(game,baseline)
 path(game,PROOF).write_text(json.dumps({
  "schema":SCHEMA,"status":"V4W_PENDING_WEIDU_MANUAL_REVIEW_IF_STOP",
  "backup":str(saved),"baselineSnapshot":baseline,
  "previousLuaSha256":OLD_SHA,"installedLuaSha256":NEW_SHA},indent=2),encoding="utf-8")
 # Game mutation starts now. No automated rollback/retry under any condition.
 call(game)
 h=history(game)
 if len(h)!=165 or not LAST164.match(h[-2]) or not LAST165.match(h[-1]):
  raise Hold("HOLD_V4W_AFTER_NATIVE_INSTALL_NOT_LAST165")
 if sha(path(game,CURRENT_LUA))!=NEW_SHA:
  raise Hold("HOLD_V4W_RUNTIME_SOURCE_NOT_CHANGED")
 unchanged(game,baseline,("WeiDU.log",CURRENT_LUA))
 evidence={
  "schema":SCHEMA,
  "status":"V4W_NATIVE_DISPATCH_BRIDGE_INSTALLED_AWAITING_GAMEPLAY",
  "installed":True,"userApproved":True,"gameModified":True,
  "newWeiDUComponent":165,"previousComponent164Preserved":True,
  "originalR49Preserved":True,"DPLAYERUnchanged":True,
  "previousLuaSha256":OLD_SHA,"installedLuaSha256":NEW_SHA,
  "backup":str(saved),"baselineSnapshot":baseline,
  "ordersSentAtInstall":0,"gameplayEquippedVerified":False,
  "noAutoRetry":True}
 path(game,PROOF).write_text(json.dumps(evidence,indent=2),encoding="utf-8")
 return evidence
def undo(game,token):
 if token!=ROLLBACK:raise Hold("HOLD_V4W_EXACT_LAST_ONLY_UNDO_TOKEN")
 protect(game,closed=True)
 p=last165(game)
 baseline=p["baselineSnapshot"]
 if not isinstance(baseline,dict) or baseline.get(CURRENT_LUA)!=OLD_SHA:
  raise Hold("HOLD_V4W_RESTORE_PREIMAGE_MISSING")
 unchanged(game,baseline,("WeiDU.log",CURRENT_LUA))
 home=os.environ.get("USERPROFILE")
 root=Path(home)/"Documents"/"BGXAI_BACKUPS" if home else None
 back=Path(p.get("backup",""))
 if (root is None or back.parent!=root or
     not back.name.startswith("PRE_BGXV4W_") or
     back.is_symlink() or not back.is_dir()):
  raise Hold("HOLD_V4W_EXTERNAL_BACKUP_UNTRUSTED")
 if json.loads(read(back/"SHA256.json").decode("utf-8"))!=baseline:
  raise Hold("HOLD_V4W_BACKUP_INDEX_CHANGED")
 for n,expected in baseline.items():
  if expected is not None and sha(back/n)!=expected:
   raise Hold("HOLD_V4W_BACKUP_SOURCE_CHANGED")
 call(game,uninstall=True)
 h=history(game)
 if len(h)!=164 or not LAST164.match(h[-1]) or \
    sha(path(game,CURRENT_LUA))!=OLD_SHA:
  raise Hold("HOLD_V4W_NATIVE_ROLLBACK_MANUAL_REVIEW")
 unchanged(game,baseline,("WeiDU.log",))
 p["status"]="V4W_ROLLED_BACK_TO_LAST164"
 p["installed"]=False
 p["rollbackUtc"]=datetime.now(timezone.utc).isoformat()
 path(game,PROOF).write_text(json.dumps(p,indent=2),encoding="utf-8")
 return {"schema":SCHEMA,"status":"V4W_RESTORED_LAST164",
         "installed":False,"gameModified":True,"noAutoRetry":True}
def main():
 p=argparse.ArgumentParser(description=__doc__)
 p.add_argument("--game",required=True,type=Path)
 p.add_argument("--onefile-hub-guarded",action="store_true")
 p.add_argument("--approved-token",default="")
 args=p.parse_args()
 if not args.onefile_hub_guarded or args.approved_token!=OPEN:
  print(json.dumps({"schema":SCHEMA,
      "status":"HOLD_V4W_ORIGINAL_ONEFILE_TYPED_APPROVAL"}))
  return 3
 print("V4W actor-local action472 dispatch: "
       "0=exit, 1=status RO, 2=guarded install last165, 3=last-only rollback")
 choice=input("V4W choice [0]: ").strip()
 if choice not in ("1","2","3"):
  print(json.dumps({"schema":SCHEMA,"status":"V4W_CANCELLED_NO_WRITES"}))
  return 0
 op={"1":"status","2":"install","3":"rollback"}[choice]
 token=""
 if op!="status":
  expected=INSTALL if op=="install" else ROLLBACK
  token=input("Type "+expected+" exactly (Enter cancels): ").strip()
  if token!=expected:
   print(json.dumps({"schema":SCHEMA,"status":"V4W_DECLINED_NO_WRITES"}))
   return 0
 try:
  result={"status":status,"install":install,"rollback":undo}[op](
   args.game,token) if op!="status" else status(args.game)
  ret=0
 except (Hold,OSError,ValueError,TypeError,KeyError,AttributeError,
         subprocess.TimeoutExpired) as exc:
  reason=str(exc).split(":",1)[0]
  if not re.fullmatch(r"HOLD_[A-Z0-9_]{5,130}",reason):
   reason="HOLD_V4W_UNEXPECTED_NATIVE_STATE"
  result={"schema":SCHEMA,"status":"V4W_STOP_MANUAL_REVIEW","reason":reason,
          "gameModifiedUnknown":op!="status","ordersSent":0,
          "noAutoRetry":True,"noAutoRollback":True}
  ret=3
 print(json.dumps(result,ensure_ascii=False,indent=2))
 return ret
if __name__=="__main__":
 raise SystemExit(main())
