#!/usr/bin/env python3
"""BGXAI one original CMD module189: LIVE universal idle weaponless equip.

Unlike old R48/R49 personal STAF01, this is generic for ANY party actor and
ANY single plain, unrestricted melee weapon in their actual backpack.
APPROVAL REQUIRED. We never silently install, auto retry or auto rollback.
Installs EXACT already native-compiled V4 BAF after DPLAYER.BCS via WeiDU,
and one M_BGXAW.lua EEex auto-load module. Source is pinned by V2 hub.
Does NOT replace EPS, R49, R27, existing action listener, or saved games.
Not yet a combat optimizer: no target-specific APR/DPR/defense ranking.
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

SCHEMA="BGXAI_V4_GENERIC_IDLE_EQUIP_LAST160_TO161_GUARDED_V1"
GAME=Path(r"C:\Games\BG_EET_FOXX_NEW")
REPO=Path(__file__).resolve().parents[2]
V4DIR=REPO/"BGXAI/BUILD/WEAPON_INVENTORY_PRIORITY_V4_20261126"
BAF_SOURCE=V4DIR/"BGXAI_V4_UNIVERSAL_LUAACTION_SOURCE_ONLY.baf"
LUA_SOURCE=V4DIR/"M_BGXAW.lua"
BAF_SHA="880af3f9bac07f84b4151fa89b53fa8fc1129cbfccc5949ee5fb2b945f37038a"
BAF_BYTES=1038
LUA_SHA="1e2e752c30a523c549c112a5337752102da2335a41ba967a08680c698a8eaaa2"
LUA_BYTES=10440
WEIDU_SHA="0d17e26e3f3ef5b36796eb0ee8ae73cb851d8b62c9702c2e224da2945caafb75"
ROOT="BGXV4"
BAF_STAGE="BGXV4/staged/BGX_V4_IDLE.baf"
LUA_STAGE="BGXV4/staged/M_BGXAW.lua"
TP2="BGXV4/setup-BGXV4.tp2"
EXE="BGXV4/setup-BGXV4.exe"
PROOF="BGXV4/PROOF.json"
GAME_LUA="override/M_BGXAW.lua"
DPLAYER="override/DPLAYER.BCS"
BDDEFAI="override/BDDEFAI.BCS"
HIST="WeiDU.log"
R49_PROOF="BGXR49/PROOF.json"
INSTALL="INSTALL_BGXAI_V4_UNIVERSAL_IDLE_FROM_BACKPACK_LAST160"
ROLLBACK="ROLLBACK_BGXAI_V4_IDLE_RESTORE_R49_LAST160_ONLY"
OPEN="INSTALL_BGXAI_V4_OPEN_GUARDED_MENU_NO_GAME_WRITES"
LAST160=re.compile(r"^~(?:[^~]*[/\\])?BGXR49[/\\]SETUP-BGXR49[.]TP2~\s+#0\s+#0(?:\s|$)",re.I)
LAST161=re.compile(r"^~(?:[^~]*[/\\])?BGXV4[/\\]SETUP-BGXV4[.]TP2~\s+#0\s+#0(?:\s|$)",re.I)
TP2_TEXT=(
 "BACKUP ~BGXV4/backup~\n"
 "AUTHOR ~BGXAI V4 universal actor, bounded idle ordinary item auto-equip~\n"
 "BEGIN ~BGXAI V4 generic peaceful single ordinary backpack weapon~\n"
 "COPY ~BGXV4/staged/M_BGXAW.lua~ ~override/M_BGXAW.lua~\n"
 "EXTEND_BOTTOM ~DPLAYER.BCS~ ~BGXV4/staged/BGX_V4_IDLE.baf~\n"
)
class Hold(ValueError):
 pass
def sha(data:bytes)->str:
 return hashlib.sha256(data).hexdigest()
def rel(game:Path,where:str)->Path:
 if "\\" in where or ".." in where or not where or where.startswith("/"):
  raise Hold("HOLD_V4_BAD_LOCAL_RELATIVE_PATH")
 p=game/where
 if game.resolve() not in p.resolve(strict=False).parents:
  raise Hold("HOLD_V4_PATH_ESCAPES_GAME")
 return p
def protected(game:Path,*,closed=False):
 if os.name!="nt" or os.path.normcase(os.path.abspath(game))!= \
    os.path.normcase(os.path.abspath(GAME)) or game.is_symlink():
  raise Hold("HOLD_V4_EXACT_WINDOWS_EET_ONLY")
 key=rel(game,"chitin.key")
 if not key.is_file() or key.is_symlink():
  raise Hold("HOLD_V4_GAME_CHITIN_UNAVAILABLE")
 if closed:
  x=subprocess.run(["tasklist.exe","/FO","CSV","/NH"],capture_output=True,
     text=True,errors="replace",timeout=20,check=False)
  if x.returncode!=0:raise Hold("HOLD_V4_RUNNING_PROCESSES_UNREADABLE")
  blockers={"baldur.exe","bg2ee.exe","infinityloader.exe","weidu.exe",
    "setup-enhanced-powergaming-scripts.exe","setup-bgxr49.exe",
    "setup-bgxv4.exe"}
  if any(row and row[0].strip().lower() in blockers
         for row in csv.reader(io.StringIO(x.stdout))):
   raise Hold("HOLD_V4_GAME_OR_WEIDU_RUNNING")
def read(p:Path,required=True)->bytes|None:
 if p.is_symlink() or (hasattr(p,"is_junction") and p.is_junction()):
  raise Hold("HOLD_V4_REPARSE_FILE")
 if not p.exists():
  if required:raise Hold("HOLD_V4_REQUIRED_FILE_MISSING_"+p.name.upper())
  return None
 if not p.is_file():
  raise Hold("HOLD_V4_NOT_FILE")
 return p.read_bytes()
def digest_file(p:Path,required=True)->str|None:
 b=read(p,required)
 return sha(b) if b is not None else None
def source():
 b=read(BAF_SOURCE)
 if len(b)!=BAF_BYTES or sha(b)!=BAF_SHA:
  raise Hold("HOLD_V4_ALREADY_NATIVE_COMPILED_BAF_DRIFT")
 c=read(LUA_SOURCE)
 if len(c)!=LUA_BYTES or sha(c)!=LUA_SHA:
  raise Hold("HOLD_V4_UNIVERSAL_RUNTIME_SOURCE_PIN_DRIFT")
 # No Lua user name, class-specific logic or another action-start listener.
 if (b"EEex_Action_AddSpriteStartedActionListener" in c or
     b"BGXAI_V4ActionGate" not in c or
     b"BGXAI_V4ActionRun" not in c or
     b"XEquipItem" not in c or
     b"scriptName" in c):
  raise Hold("HOLD_V4_RUNTIME_UNIVERSAL_CONTRACT")
 return b,c
def history(game:Path)->list[str]:
 lines=read(rel(game,HIST)).decode("utf-8-sig",errors="replace").splitlines()
 return [l.strip() for l in lines if l.lstrip().startswith("~")]
def original_160(game:Path):
 h=history(game)
 if len(h)!=160 or not LAST160.match(h[-1]):
  raise Hold("HOLD_V4_ORIGINAL_R49_NOT_LAST160")
 p=json.loads(read(rel(game,R49_PROOF)).decode("utf-8"))
 if (type(p)!=dict or
     p.get("status")!="R49_BACKPACK16_ONE_STAF01_INSTALLED_AWAITING_GAME" or
     p.get("installed") is not True or
     p.get("approved") is not True or
     p.get("originalR48Last159Preserved") is not True or
     p.get("actualXEquipPerformed") is not False or
     digest_file(rel(game,BDDEFAI))!=p.get("installedBcsSHA256")):
  raise Hold("HOLD_V4_R49_LAST160_PROOF_OR_BDDEFAI_MISMATCH")
 return p
def snapshot(game:Path)->dict:
 paths=("chitin.key",HIST,R49_PROOF,BDDEFAI,DPLAYER,
        "override/M_BGXR27.lua","override/M_BGXR46_WITNESS.lua")
 return {p:digest_file(rel(game,p),p in
                     ("chitin.key",HIST,R49_PROOF,BDDEFAI)) for p in paths}
def unchanged(game:Path,values:dict,exclude:tuple=()):
 for p,d in values.items():
  if p not in exclude and digest_file(rel(game,p),False)!=d:
   raise Hold("HOLD_V4_GAME_PREIMAGE_CHANGED_"+p.replace("/","_"))
def backup(game:Path,snap:dict):
 home=os.environ.get("USERPROFILE")
 if not home:raise Hold("HOLD_V4_NO_USERPROFILE")
 d=Path(home)/"Documents"/"BGXAI_BACKUPS"
 if d.is_symlink() or (hasattr(d,"is_junction") and d.is_junction()):
  raise Hold("HOLD_V4_EXTERNAL_BACKUP_REPARSE")
 d.mkdir(parents=True,exist_ok=True)
 dest=Path(tempfile.mkdtemp(prefix="PRE_BGXV4_",dir=d))
 for p,digest in snap.items():
  if digest is not None:
   target=dest/p
   target.parent.mkdir(parents=True,exist_ok=True)
   shutil.copy2(rel(game,p),target)
   if sha(read(target))!=digest:raise Hold("HOLD_V4_BACKUP_COPY_SHA")
 (dest/"SHA256.json").write_text(json.dumps(snap,indent=2),
     encoding="utf-8")
 return dest
def weidu_source(game:Path)->Path:
 p=rel(game,"setup-enhanced-powergaming-scripts.exe")
 if digest_file(p)!=WEIDU_SHA:raise Hold("HOLD_V4_NATIVE_WEIDU_25100_PIN_DRIFT")
 return p
def preflight(game:Path):
 protected(game,closed=True)
 original_160(game)
 source()
 if rel(game,GAME_LUA).exists():
  raise Hold("HOLD_V4_GENERIC_RUNTIME_ALREADY_EXISTS")
 for f in (ROOT,BAF_STAGE,LUA_STAGE,TP2,EXE,PROOF):
  if rel(game,f).exists():
   raise Hold("HOLD_V4_NAMESPACE_ALREADY_PRESENT")
 weidu_source(game)
 return snapshot(game)
def call_weidu(game:Path,uninstall=False):
 exe=rel(game,EXE)
 if digest_file(exe)!=WEIDU_SHA:
  raise Hold("HOLD_V4_STAGED_WEIDU_EXECUTABLE_DRIFT")
 args=[str(exe),"--noautoupdate","--no-exit-pause",
       "--game",str(game),"--use-lang","ru_ru",
       "--force-uninstall" if uninstall else "--force-install","0"]
 proc=subprocess.run(args,cwd=game,stdin=subprocess.DEVNULL,
      capture_output=True,text=True,errors="replace",
      timeout=240,check=False)
 output=(proc.stdout or "")+"\n"+(proc.stderr or "")
 if proc.returncode!=0 or re.search(r"(?im)^\s*(ERROR:|FATAL ERROR:)",output):
  raise Hold("HOLD_V4_NATIVE_WEIDU_INSTALL_MANUAL_REVIEW")
def proof(game:Path)->dict:
 x=json.loads(read(rel(game,PROOF)).decode("utf-8"))
 if (type(x)!=dict or x.get("schema")!=SCHEMA or
     x.get("status")!="V4_GENERIC_IDLE_INSTALLED_AWAITING_ONE_GAMEPLAY" or
     x.get("installed") is not True or
     x.get("userApproved") is not True or
     x.get("originalR49Last160Preserved") is not True or
     x.get("bafSha256")!=BAF_SHA or
     x.get("luaSha256")!=LUA_SHA or
     x.get("gameplayEquippedVerified") is not False):
  raise Hold("HOLD_V4_INSTALLED_PROOF_CONTRACT")
 return x
def current_161(game:Path):
 h=history(game)
 if len(h)!=161 or not LAST160.match(h[-2]) or not LAST161.match(h[-1]):
  raise Hold("HOLD_V4_NOT_LAST161_AFTER_R49")
 return proof(game)
def status(game:Path):
 protected(game,closed=False)
 h=history(game)
 if len(h)==160:
  original_160(game)
  if rel(game,GAME_LUA).exists():
   raise Hold("HOLD_V4_R49_LAST160_WITH_STALE_LUA")
  if rel(game,PROOF).exists():
   prior=json.loads(read(rel(game,PROOF)).decode("utf-8"))
   if prior.get("schema")!=SCHEMA or prior.get("status")!= \
      "V4_ROLLBACK_RESTORED_R49_LAST160" or prior.get("installed") is not False:
    raise Hold("HOLD_V4_STAGED_OR_UNACCOUNTED_PROOF")
   return {"schema":SCHEMA,"status":"V4_ROLLED_BACK_R49_LAST160",
      "installed":False,"gameModified":False,"ordersSent":0}
  return {"schema":SCHEMA,"status":"V4_NOT_INSTALLED_ORIGINAL_R49_LAST160",
     "installed":False,"gameModified":False,"ordersSent":0}
 x=current_161(game)
 if digest_file(rel(game,GAME_LUA))!=LUA_SHA or \
     digest_file(rel(game,DPLAYER))!=x["installedDplayerSha256"]:
  raise Hold("HOLD_V4_INSTALLED_DPLAYER_OR_LUA_DRIFT")
 if digest_file(rel(game,BDDEFAI))!=x["baselineSnapshot"][BDDEFAI]:
  raise Hold("HOLD_V4_R49_SCRIPT_CHANGED")
 return {"schema":SCHEMA,"status":"V4_GENERIC_IDLE_LAST161_INSTALLED",
         "installed":True,"gameModified":False,"ordersSent":0,
         "gameplayEquippedVerified":False}
def install(game:Path,token:str):
 if token!=INSTALL:raise Hold("HOLD_V4_TYPED_INSTALL_APPROVAL_REQUIRED")
 snap=preflight(game)
 saved=backup(game,snap)
 protected(game,closed=True)
 original_160(game)
 unchanged(game,snap)
 baf,lua=source()
 rel(game,ROOT).mkdir(exist_ok=False)
 rel(game,BAF_STAGE).parent.mkdir(parents=True,exist_ok=False)
 rel(game,BAF_STAGE).write_bytes(baf)
 rel(game,LUA_STAGE).write_bytes(lua)
 rel(game,TP2).write_text(TP2_TEXT,encoding="ascii",newline="\n")
 shutil.copy2(weidu_source(game),rel(game,EXE))
 if (digest_file(rel(game,BAF_STAGE))!=BAF_SHA or
     digest_file(rel(game,LUA_STAGE))!=LUA_SHA or
     digest_file(rel(game,EXE))!=WEIDU_SHA):
  raise Hold("HOLD_V4_STAGED_IMMUTABLE_ASSET_CHANGED")
 protected(game,closed=True)
 original_160(game)
 unchanged(game,snap)
 rel(game,PROOF).write_text(json.dumps({
  "schema":SCHEMA,"status":"V4_PENDING_NATIVE_INSTALL_DO_NOT_RETRY",
  "baselineSnapshot":snap,"externalBackup":str(saved),
  "bafSha256":BAF_SHA,"luaSha256":LUA_SHA},indent=2),encoding="utf-8")
 # Actual game mutation begins HERE; on failure NEVER unattended retry/undo.
 call_weidu(game)
 rows=history(game)
 if len(rows)!=161 or not LAST160.match(rows[-2]) or \
    not LAST161.match(rows[-1]):
  raise Hold("HOLD_V4_POSTINSTALL_NOT_EXACT_LAST161")
 if digest_file(rel(game,GAME_LUA))!=LUA_SHA:
  raise Hold("HOLD_V4_EEEX_M_LUA_NOT_INSTALLED")
 result=digest_file(rel(game,DPLAYER))
 if result==snap[DPLAYER] or result is None:
  raise Hold("HOLD_V4_DPLAYER_BCS_NOT_EXTENDED")
 unchanged(game,snap,(HIST,DPLAYER))
 out={"schema":SCHEMA,
   "status":"V4_GENERIC_IDLE_INSTALLED_AWAITING_ONE_GAMEPLAY",
   "installed":True,"userApproved":True,"gameModified":True,
   "originalR49Last160Preserved":True,"nativeCompiledV4BafPreviouslyPass":True,
   "scope":"ONE_ORDINARY_UNRESTRICTED_MELEE_FROM_BACKPACK_WHEN_UNARMED",
   "targetSpecificDPRRankingInstalled":False,
   "baselineSnapshot":snap,"externalBackup":str(saved),
   "bafSha256":BAF_SHA,"luaSha256":LUA_SHA,
   "installedDplayerSha256":result,
   "ordersSentAtInstall":0,"gameplayEquippedVerified":False,
   "noAutoRetry":True}
 rel(game,PROOF).write_text(json.dumps(out,indent=2),encoding="utf-8")
 return out
def rollback(game:Path,token:str):
 if token!=ROLLBACK:raise Hold("HOLD_V4_EXACT_LAST161_ROLLBACK_TOKEN")
 protected(game,closed=True)
 x=current_161(game)
 if digest_file(rel(game,GAME_LUA))!=LUA_SHA or \
    digest_file(rel(game,DPLAYER))!=x.get("installedDplayerSha256"):
  raise Hold("HOLD_V4_ROLLBACK_NEW_RESOURCES_DRIFT")
 snap=x["baselineSnapshot"]
 if not isinstance(snap,dict) or DPLAYER not in snap or HIST not in snap:
  raise Hold("HOLD_V4_ROLLBACK_PREIMAGE_MISSING")
 unchanged(game,snap,(HIST,DPLAYER))
 home=os.environ.get("USERPROFILE")
 back=Path(x.get("externalBackup",""))
 if (not home or back.parent!=(Path(home)/"Documents"/"BGXAI_BACKUPS")
     or not back.name.startswith("PRE_BGXV4_") or not back.is_dir()
     or back.is_symlink()):
  raise Hold("HOLD_V4_ROLLBACK_BACKUP_PATH_UNTRUSTED")
 if json.loads(read(back/"SHA256.json").decode("utf-8"))!=snap:
  raise Hold("HOLD_V4_ROLLBACK_BACKUP_INDEX_DRIFT")
 for p,digest in snap.items():
  if digest is not None and sha(read(back/p))!=digest:
   raise Hold("HOLD_V4_ROLLBACK_BACKUP_SHA_CHANGED")
 call_weidu(game,uninstall=True)
 rows=history(game)
 if len(rows)!=160 or not LAST160.match(rows[-1]):
  raise Hold("HOLD_V4_ROLLBACK_WEIDU_NOT_R49_LAST160")
 if rel(game,GAME_LUA).exists() or digest_file(rel(game,DPLAYER),False)!=snap[DPLAYER]:
  raise Hold("HOLD_V4_ROLLBACK_EEEX_OR_DPLAYER_NOT_RESTORED")
 unchanged(game,snap,(HIST,))
 x["status"]="V4_ROLLBACK_RESTORED_R49_LAST160"
 x["installed"]=False
 x["gameplayEquippedVerified"]=False
 x["rolledBackUtc"]=datetime.now(timezone.utc).isoformat()
 rel(game,PROOF).write_text(json.dumps(x,indent=2),encoding="utf-8")
 return {"schema":SCHEMA,"status":"V4_ROLLBACK_R49_LAST160_VERIFIED",
  "installed":False,"gameModified":True,"ordersSent":0,"noAutoRetry":True}
def main():
 p=argparse.ArgumentParser(description=__doc__)
 p.add_argument("--game",type=Path,required=True)
 p.add_argument("--onefile-hub-guarded",action="store_true")
 p.add_argument("--approved-token",default="")
 a=p.parse_args()
 if not a.onefile_hub_guarded or a.approved_token!=OPEN:
  print(json.dumps({"schema":SCHEMA,"status":"HOLD_V4_ONEFILE_APPROVAL_REQUIRED",
    "gameModified":False,"ordersSent":0}))
  return 3
 print("BGXAI V4 universal idle equip (same original CMD): "
       "0=cancel [default], 1=status RO, 2=install #161 typed, "
       "3=rollback last161 typed")
 choice=input("V4 choice [0]: ").strip()
 if choice not in ("1","2","3"):
  print(json.dumps({"schema":SCHEMA,"status":"V4_USER_CANCELLED_NO_WRITES",
     "gameModified":False,"ordersSent":0}))
  return 0
 kind={"1":"status","2":"install","3":"rollback"}[choice]
 token=""
 if kind in ("install","rollback"):
  expected=INSTALL if kind=="install" else ROLLBACK
  token=input("Type "+expected+" exactly (Enter cancels): ").strip()
  if token!=expected:
   print(json.dumps({"schema":SCHEMA,"status":"V4_EXACT_APPROVAL_DECLINED_NO_WRITES",
      "gameModified":False,"ordersSent":0}))
   return 0
 try:
  if kind=="status": result=status(a.game)
  elif kind=="install": result=install(a.game,token)
  else: result=rollback(a.game,token)
  rc=0
 except (Hold,FileNotFoundError,ValueError,TypeError,OSError,KeyError,
         AttributeError,subprocess.TimeoutExpired) as ex:
  name=str(ex).split(":",1)[0]
  if not re.fullmatch(r"HOLD_[A-Z0-9_]{5,130}",name):
   name="HOLD_V4_NATIVE_GAME_MANUAL_REVIEW"
  result={"schema":SCHEMA,"status":"V4_STOP_MANUAL_REVIEW",
   "reason":name,"gameModifiedUnknown":kind!="status",
   "installed":None,"ordersSent":0,"noAutoRetry":True,
   "noAutoRollback":True}
  rc=3
 print(json.dumps(result,ensure_ascii=False,indent=2))
 return rc
if __name__=="__main__":
 raise SystemExit(main())
