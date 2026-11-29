#!/usr/bin/env python3
"""BGXAI original one-file updater menu190: replace only installed V4 Lua.

Observed first real game test of #161: no member auto-equipped.
Concrete deltas: treat blank native CItem resref as empty; don't consume the
only action-phase attempt before revalidation; log each fail-closed gate once.
Reuse proven 189 DPLAYER.BCS without touching BCS, EPS, R49 or save files.
EXACT original #161 -> #162 only, external backup and typed rollback.
No auto-retry or auto-rollback. Any unknown state => STOP.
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

GAME=Path(r"C:\Games\BG_EET_FOXX_NEW")
ROOT=Path(__file__).resolve().parents[2]
LUA_SRC=ROOT/"BGXAI/BUILD/WEAPON_INVENTORY_PRIORITY_V4_20261126/M_BGXAW_V4R_SOURCE_ONLY.lua"
OLD_LUA_SHA="1e2e752c30a523c549c112a5337752102da2335a41ba967a08680c698a8eaaa2"
NEW_LUA_SHA="fa99b828f931e19e66cec9a961d600b37c6fb4905ca851a7c5032d5176c40322"
NEW_LUA_SIZE=11415
DPLAYER_SHA="8cee1874ae9b6d269764e1c76edf6e9189583a02c66de5d4b2a4fee1388db2c3"
BDDEFAI_SHA="421ca9a8e47559be535713fea9404976eb9243033701892af4748d449961d241"
WEIDU_SHA="0d17e26e3f3ef5b36796eb0ee8ae73cb851d8b62c9702c2e224da2945caafb75"
BASE_KEY_SHA="ad67498a222043421c39bcdb2026abf6cdf0fbd160cba51135ab61d6a85d9515"
PROOF_161="BGXV4/PROOF.json"
CURRENT_LUA="override/M_BGXAW.lua"
DPLAYER="override/DPLAYER.BCS"
BDDEFAI="override/BDDEFAI.BCS"
TP2="BGXV4R/setup-BGXV4R.tp2"
EXE="BGXV4R/setup-BGXV4R.exe"
STAGE="BGXV4R/staged/M_BGXAW.lua"
PROOF="BGXV4R/PROOF.json"
SCHEMA="BGXAI_V4R_EMPTY_NATIVE_CITEM_REF_LAST162_GUARDED_V1"
OPEN="INSTALL_BGXAI_V4R_NATIVE_REPAIR_GUARDED"
INSTALL="INSTALL_BGXAI_V4R_NATIVE_EMPTY_SLOT_FIX_AFTER_LAST161"
UNDO="ROLLBACK_BGXAI_V4R_RESTORE_ORIGINAL_LAST161_ONLY"
LAST161=re.compile(r"^~(?:[^~]*[/\\])?BGXV4[/\\]SETUP-BGXV4[.]TP2~\s+#0\s+#0(?:\s|$)",re.I)
LAST162=re.compile(r"^~(?:[^~]*[/\\])?BGXV4R[/\\]SETUP-BGXV4R[.]TP2~\s+#0\s+#0(?:\s|$)",re.I)
TP2_TEXT=(
 "BACKUP ~BGXV4R/backup~\n"
 "AUTHOR ~BGXAI V4R universal live empty CItem and one-shot repair~\n"
 "BEGIN ~BGXAI V4R native empty slot first working equip correction~\n"
 "COPY ~BGXV4R/staged/M_BGXAW.lua~ ~override/M_BGXAW.lua~\n"
)

class Hold(ValueError):pass
def sha(data):return hashlib.sha256(data).hexdigest()
def path(game,rel):
 if rel.startswith("/") or "\\" in rel or ".." in rel:return None
 p=game/rel
 if game.resolve() not in p.resolve(strict=False).parents:
  raise Hold("HOLD_V4R_PATH_OUTSIDE_GAME")
 return p
def file(p,required=True):
 if p is None or p.is_symlink() or (hasattr(p,"is_junction") and p.is_junction()):
  raise Hold("HOLD_V4R_REPARSE_OR_UNSAFE_PATH")
 if not p.is_file():
  if required:raise Hold("HOLD_V4R_REQUIRED_FILE_MISSING")
  return None
 return p.read_bytes()
def checksum(p,required=True):
 b=file(p,required)
 return sha(b) if b is not None else None
def ensure(game,close=False):
 if os.name!="nt" or os.path.normcase(os.path.abspath(game))!=\
    os.path.normcase(os.path.abspath(GAME)):
  raise Hold("HOLD_V4R_NOT_EXACT_ORIGINAL_WINDOWS_GAME")
 if game.is_symlink() or checksum(path(game,"chitin.key"))!=BASE_KEY_SHA:
  raise Hold("HOLD_V4R_GAME_KEY_CHANGED")
 if close:
  proc=subprocess.run(["tasklist.exe","/FO","CSV","/NH"],
        stdin=subprocess.DEVNULL,capture_output=True,text=True,errors="replace",
        timeout=20,check=False)
  if proc.returncode!=0:raise Hold("HOLD_V4R_CANNOT_PROVE_GAME_CLOSED")
  bad={"baldur.exe","bg2ee.exe","infinityloader.exe","weidu.exe",
       "setup-enhanced-powergaming-scripts.exe","setup-bgxv4.exe",
       "setup-bgxv4r.exe"}
  for row in csv.reader(io.StringIO(proc.stdout)):
   if row and row[0].strip().lower() in bad:
    raise Hold("HOLD_V4R_GAME_OR_COMPILER_RUNNING")
def history(game):
 raw=file(path(game,"WeiDU.log")).decode("utf-8-sig",errors="replace")
 return [z.strip() for z in raw.splitlines() if z.lstrip().startswith("~")]
def source():
 raw=file(LUA_SRC)
 if len(raw)!=NEW_LUA_SIZE or sha(raw)!=NEW_LUA_SHA:
  raise Hold("HOLD_V4R_PINNED_CORRECTION_SHA")
 for m in (b"if good and name=='' then return {empty=true} end",
           b"HOLD_NATIVE_INVENTORY_SLOT_",b"HOLD_MULTIPLE_UNRANKED_MELEE_CANDIDATES",
           b"BGXAI_V4ActionGate",b"BGXAI_V4ActionRun",
           b"EEex_Action_QueueResponseStringOnAIBase"):
  if m not in raw:raise Hold("HOLD_V4R_RUNTIME_REQUIRED_FIX_MISSING")
 if (b"EEex_Action_AddSpriteStartedActionListener(" in raw
      or b"ClearActions(" in raw):
  raise Hold("HOLD_V4R_NEW_LISTENER_OR_CLEAR_ACTIONS")
 return raw
def first_state(game):
 rows=history(game)
 if len(rows)!=161 or not LAST161.match(rows[-1]):
  raise Hold("HOLD_V4R_ORIGINAL_V4_NOT_EXACT_LAST161")
 p=json.loads(file(path(game,PROOF_161)).decode("utf-8"))
 if (type(p) is not dict or
     p.get("status")!="V4_GENERIC_IDLE_INSTALLED_AWAITING_ONE_GAMEPLAY"
     or p.get("installed") is not True or
     p.get("userApproved") is not True or
     p.get("originalR49Last160Preserved") is not True or
     p.get("gameplayEquippedVerified") is not False or
     p.get("luaSha256")!=OLD_LUA_SHA or
     p.get("installedDplayerSha256")!=DPLAYER_SHA):
  raise Hold("HOLD_V4R_189_INSTALLED_PROOF_UNTRUSTED")
 if checksum(path(game,CURRENT_LUA))!=OLD_LUA_SHA or \
    checksum(path(game,DPLAYER))!=DPLAYER_SHA or \
    checksum(path(game,BDDEFAI))!=BDDEFAI_SHA:
  raise Hold("HOLD_V4R_USER_INSTALLED_161_DRIFT")
 return p
def baseline(game):
 rels=("chitin.key","WeiDU.log",PROOF_161,CURRENT_LUA,
       DPLAYER,BDDEFAI,"override/M_BGXR27.lua",
       "override/M_BGXR46_WITNESS.lua")
 return {r:checksum(path(game,r),r in
    ("chitin.key","WeiDU.log",PROOF_161,CURRENT_LUA,DPLAYER,BDDEFAI))
    for r in rels}
def unchanged(game,d,exceptions=()):
 for name,h in d.items():
  if name not in exceptions and checksum(path(game,name),False)!=h:
   raise Hold("HOLD_V4R_UNRELATED_GAME_RESOURCE_DRIFT")
def backup(game,d):
 home=os.environ.get("USERPROFILE")
 if not home:raise Hold("HOLD_V4R_NO_USERPROFILE")
 parent=Path(home)/"Documents"/"BGXAI_BACKUPS"
 if parent.is_symlink() or (hasattr(parent,"is_junction") and parent.is_junction()):
  raise Hold("HOLD_V4R_BACKUP_REPARSE")
 parent.mkdir(parents=True,exist_ok=True)
 dest=Path(tempfile.mkdtemp(prefix="PRE_BGXV4R_",dir=parent))
 for rel,h in d.items():
  if h is None:continue
  target=dest/rel
  target.parent.mkdir(parents=True,exist_ok=True)
  shutil.copy2(path(game,rel),target)
  if checksum(target)!=h:raise Hold("HOLD_V4R_BACKUP_INTEGRITY_FAILED")
 (dest/"SHA256.json").write_text(json.dumps(d,indent=2),encoding="utf-8")
 return dest
def weidu_exe(game):
 p=path(game,"setup-enhanced-powergaming-scripts.exe")
 if checksum(p)!=WEIDU_SHA:
  raise Hold("HOLD_V4R_VERIFIED_WEIDU_BINARY_CHANGED")
 return p
def call_weidu(game,undo=False):
 if checksum(path(game,EXE))!=WEIDU_SHA:
  raise Hold("HOLD_V4R_STAGED_WEIDU_HASH")
 argv=[str(path(game,EXE)),"--noautoupdate","--no-exit-pause",
       "--game",str(game),"--use-lang","ru_ru",
       "--force-uninstall" if undo else "--force-install","0"]
 res=subprocess.run(argv,cwd=game,stdin=subprocess.DEVNULL,
      capture_output=True,text=True,errors="replace",timeout=240,check=False)
 out=(res.stdout or "")+"\n"+(res.stderr or "")
 if res.returncode!=0 or re.search(r"(?im)^\s*(ERROR:|FATAL ERROR:)",out):
  raise Hold("HOLD_V4R_WEIDU_MANUAL_REVIEW_NO_AUTORETRY")
def new_state(game):
 rows=history(game)
 if len(rows)!=162 or not LAST161.match(rows[-2]) or not LAST162.match(rows[-1]):
  raise Hold("HOLD_V4R_NOT_EXACT_LAST162_AFTER_161")
 p=json.loads(file(path(game,PROOF)).decode("utf-8"))
 if (type(p) is not dict or p.get("schema")!=SCHEMA or
     p.get("status")!="V4R_NATIVE_CORRECTION_INSTALLED_AWAITING_GAMEPLAY" or
     p.get("installed") is not True or p.get("userApproved") is not True or
     p.get("previousLuaSha256")!=OLD_LUA_SHA or
     p.get("installedLuaSha256")!=NEW_LUA_SHA or
     p.get("gameplayEquippedVerified") is not False):
  raise Hold("HOLD_V4R_PROOF_INVALID")
 if checksum(path(game,CURRENT_LUA))!=NEW_LUA_SHA or \
    checksum(path(game,DPLAYER))!=DPLAYER_SHA or \
    checksum(path(game,BDDEFAI))!=BDDEFAI_SHA:
  raise Hold("HOLD_V4R_INSTALLED_FILES_CHANGED")
 return p
def status(game):
 ensure(game)
 rows=history(game)
 if len(rows)==161:
  first_state(game)
  return {"schema":SCHEMA,"status":"V4R_NOT_INSTALLED_LAST161_RETAINED",
          "installed":False,"gameModified":False}
 x=new_state(game)
 return {"schema":SCHEMA,"status":"V4R_CORRECTION_LAST162_INSTALLED",
         "installed":True,"gameModified":False,"gameplayEquippedVerified":False}
def install(game,token):
 if token!=INSTALL:raise Hold("HOLD_V4R_TYPED_INSTALL_APPROVAL")
 ensure(game,True);first_state(game);new=source()
 for name in ("BGXV4R",TP2,EXE,STAGE,PROOF):
  if path(game,name).exists():
   raise Hold("HOLD_V4R_NAMESPACE_ALREADY_STAGED")
 weidu_exe(game)
 old=baseline(game)
 back=backup(game,old)
 ensure(game,True);first_state(game);unchanged(game,old)
 path(game,"BGXV4R").mkdir(exist_ok=False)
 path(game,STAGE).parent.mkdir(parents=True,exist_ok=False)
 path(game,STAGE).write_bytes(new)
 path(game,TP2).write_text(TP2_TEXT,encoding="ascii",newline="\n")
 shutil.copy2(weidu_exe(game),path(game,EXE))
 if checksum(path(game,STAGE))!=NEW_LUA_SHA or \
    checksum(path(game,EXE))!=WEIDU_SHA:
  raise Hold("HOLD_V4R_STAGED_RESOURCE_HASH")
 ensure(game,True);first_state(game);unchanged(game,old)
 path(game,PROOF).write_text(json.dumps({
   "schema":SCHEMA,"status":"V4R_PENDING_NATIVE_WEIDU_DO_NOT_RETRY",
   "backup":str(back),"baselineSnapshot":old,
   "previousLuaSha256":OLD_LUA_SHA,
   "installedLuaSha256":NEW_LUA_SHA},indent=2),encoding="utf-8")
 # From here native files can change. NEVER auto-rollback or auto-retry.
 call_weidu(game)
 rows=history(game)
 if len(rows)!=162 or not LAST161.match(rows[-2]) or not LAST162.match(rows[-1]):
  raise Hold("HOLD_V4R_NATIVE_POSTINSTALL_NOT_LAST162")
 if checksum(path(game,CURRENT_LUA))!=NEW_LUA_SHA:
  raise Hold("HOLD_V4R_LUA_NOT_REPLACED")
 unchanged(game,old,("WeiDU.log",CURRENT_LUA))
 info={"schema":SCHEMA,
    "status":"V4R_NATIVE_CORRECTION_INSTALLED_AWAITING_GAMEPLAY",
    "installed":True,"userApproved":True,"gameModified":True,
    "newWeiDUComponent":162,"previousComponent161Preserved":True,
    "originalR49Preserved":True,"DPLAYERUnchanged":True,
    "previousLuaSha256":OLD_LUA_SHA,"installedLuaSha256":NEW_LUA_SHA,
    "backup":str(back),"baselineSnapshot":old,
    "gameplayEquippedVerified":False,"ordersSentAtInstall":0,
    "noAutoRetry":True}
 path(game,PROOF).write_text(json.dumps(info,indent=2),encoding="utf-8")
 return info
def rollback(game,token):
 if token!=UNDO:raise Hold("HOLD_V4R_TYPED_LAST_ONLY_UNDO_REQUIRED")
 ensure(game,True);proof=new_state(game);old=proof["baselineSnapshot"]
 if type(old) is not dict or old.get(CURRENT_LUA)!=OLD_LUA_SHA:
  raise Hold("HOLD_V4R_ROLLBACK_PREIMAGE")
 unchanged(game,old,("WeiDU.log",CURRENT_LUA))
 back=Path(proof.get("backup",""))
 home=os.environ.get("USERPROFILE")
 parent=Path(home)/"Documents"/"BGXAI_BACKUPS" if home else None
 if (parent is None or back.parent!=parent or
     not back.name.startswith("PRE_BGXV4R_") or
     back.is_symlink() or not back.is_dir()):
  raise Hold("HOLD_V4R_BACKUP_NOT_OWNED")
 if json.loads(file(back/"SHA256.json").decode("utf-8"))!=old:
  raise Hold("HOLD_V4R_BACKUP_INDEX_DRIFT")
 for name,h in old.items():
  if h is not None and checksum(back/name)!=h:
   raise Hold("HOLD_V4R_BACKUP_RESOURCE_DRIFT")
 call_weidu(game,undo=True)
 rows=history(game)
 if len(rows)!=161 or not LAST161.match(rows[-1]):
  raise Hold("HOLD_V4R_ROLLBACK_NOT_LAST161")
 if checksum(path(game,CURRENT_LUA))!=OLD_LUA_SHA:
  raise Hold("HOLD_V4R_ROLLBACK_ORIGINAL_LUA_NOT_RESTORED")
 unchanged(game,old,("WeiDU.log",))
 proof["status"]="V4R_ROLLBACK_LAST161_VERIFIED"
 proof["installed"]=False
 proof["rolledBackUtc"]=datetime.now(timezone.utc).isoformat()
 path(game,PROOF).write_text(json.dumps(proof,indent=2),encoding="utf-8")
 return {"schema":SCHEMA,"status":"V4R_ROLLBACK_LAST161_VERIFIED",
   "installed":False,"gameModified":True,"noAutoRetry":True}
def main():
 p=argparse.ArgumentParser(description=__doc__)
 p.add_argument("--game",type=Path,required=True)
 p.add_argument("--onefile-hub-guarded",action="store_true")
 p.add_argument("--approved-token",default="")
 a=p.parse_args()
 if not a.onefile_hub_guarded or a.approved_token!=OPEN:
  print(json.dumps({"schema":SCHEMA,"status":"HOLD_V4R_ORIGINAL_ONEFILE_APPROVAL_REQUIRED"}))
  return 3
 print("V4R generic actor's empty CItem slot fix, original CMD: "
       "0=exit, 1=status RO, 2=guarded install #162, 3=last-only rollback")
 choice=input("V4R choice [0]: ").strip()
 if choice not in ("1","2","3"):
  print(json.dumps({"status":"V4R_CANCELLED_NO_GAME_WRITES"}))
  return 0
 operation={"1":"status","2":"install","3":"rollback"}[choice]
 token=""
 if operation!="status":
  expected=INSTALL if operation=="install" else UNDO
  token=input("Type "+expected+" exactly (ENTER cancels): ").strip()
  if token!=expected:
   print(json.dumps({"status":"V4R_EXPLICIT_APPROVAL_CANCELLED_NO_WRITES"}))
   return 0
 try:
  out={"status":status,"install":install,"rollback":rollback}[operation](
      a.game,token) if operation!="status" else status(a.game)
  rc=0
 except (Hold,OSError,ValueError,TypeError,KeyError,AttributeError,
         FileNotFoundError,subprocess.TimeoutExpired) as exc:
  reason=str(exc).split(":",1)[0]
  if not re.fullmatch(r"HOLD_[A-Z0-9_]{5,130}",reason):
   reason="HOLD_V4R_MANUAL_REVIEW_NATIVE_RESOURCE"
  out={"schema":SCHEMA,"status":"V4R_STOP_MANUAL_REVIEW",
    "reason":reason,"gameModifiedUnknown":operation!="status",
    "ordersSent":0,"noAutoRetry":True,"noAutoRollback":True}
  rc=3
 print(json.dumps(out,ensure_ascii=False,indent=2))
 return rc
if __name__=="__main__":
 raise SystemExit(main())
