#!/usr/bin/env python3
"""BGXAI guarded 199 from installed V5B WeiDU169: idle-only actor-first
melee, compatible ammo, ranged launcher and lawful shield staging.
Same original onefile CMD; strict parent and backup SHA; no auto rollback.
No enemy action, EPS/manual queue intervention or mid-round swap.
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

SCHEMA="BGXAI_V5C_CLASS_ROUTE_LAST170_GUARDED_V1"
GAME=Path(r"C:\Games\BG_EET_FOXX_NEW")
SRC=Path(__file__).resolve().parents[2]/(
 "BGXAI/BUILD/WEAPON_INVENTORY_PRIORITY_V4_20261126/M_BGXAW_V5C_SOURCE_ONLY.lua")
OLD_SHA="cbad8d26ca639b8ea523e2ee27c7de8c1c7fc0f1dcc6a19c525f765235b882df"
NEW_SHA="74954857a9ea1077ed64af438094d9b7111bb2448dfe0da4f87ebdde595b495d"
NEW_BYTES=36935
BAF_SRC=Path(__file__).resolve().parents[2]/(
 "BGXAI/BUILD/WEAPON_INVENTORY_PRIORITY_V4_20261126/BGXAI_V4_UNIVERSAL_LUAACTION_SOURCE_ONLY.baf")
BAF_BYTES=1038
BAF_SHA="880af3f9bac07f84b4151fa89b53fa8fc1129cbfccc5949ee5fb2b945f37038a"
STAGE_BAF="BGXV5C/staged/CLASS_IDLE.baf"
WEIDU_SHA="0d17e26e3f3ef5b36796eb0ee8ae73cb851d8b62c9702c2e224da2945caafb75"
GAME_KEY_SHA="ad67498a222043421c39bcdb2026abf6cdf0fbd160cba51135ab61d6a85d9515"
DPLAYER_SHA="8cee1874ae9b6d269764e1c76edf6e9189583a02c66de5d4b2a4fee1388db2c3"
BDDEFAI_SHA="421ca9a8e47559be535713fea9404976eb9243033701892af4748d449961d241"
CURRENT_LUA="override/M_BGXAW.lua"
DPLAYER="override/DPLAYER.BCS"
BDDEFAI="override/BDDEFAI.BCS"
PROOF_PREV="BGXV5B/PROOF.json"
WORK="BGXV5C"
PROOF="BGXV5C/PROOF.json"
EXE="BGXV5C/setup-BGXV5C.exe"
TP2="BGXV5C/setup-BGXV5C.tp2"
STAGE="BGXV5C/staged/M_BGXAW.lua"
OPEN="INSTALL_BGXAI_V5C_CLASS_ROUTE_GUARDED"
INSTALL="INSTALL_BGXAI_V5C_NATIVE_LAST170"
ROLLBACK="ROLLBACK_BGXAI_V5C_LAST170_TO_V5B"
LAST_ROOT=re.compile(r"^~(?:[^~]*[/\\])?BGXV5A[/\\]SETUP-BGXV5A[.]TP2~\s+#0\s+#0(?:\s|$)",re.I)
LAST_PREV=re.compile(r"^~(?:[^~]*[/\\])?BGXV5B[/\\]SETUP-BGXV5B[.]TP2~\s+#0\s+#0(?:\s|$)",re.I)
LAST_NEXT=re.compile(r"^~(?:[^~]*[/\\])?BGXV5C[/\\]SETUP-BGXV5C[.]TP2~\s+#0\s+#0(?:\s|$)",re.I)
TP2_TEXT=(
 "BACKUP ~BGXV5C/backup~\n"
 "AUTHOR ~BGXAI V5C actor first idle universal equipment~\n"
 "BEGIN ~BGXAI V5C universal safe idle plus class BCS route~\n"
 "COPY ~BGXV5C/staged/M_BGXAW.lua~ ~override/M_BGXAW.lua~\n"
 "EXTEND_BOTTOM ~BDDEFAI.BCS~ ~BGXV5C/staged/CLASS_IDLE.baf~\n"
)
class Hold(ValueError): pass
def digest(b):return hashlib.sha256(b).hexdigest()
def path(game,name):
 if not name or name.startswith("/") or "\\" in name or ".." in name:
  raise Hold("HOLD_V5C_BAD_RESOURCE_PATH")
 p=game/name
 if game.resolve() not in p.resolve(strict=False).parents:
  raise Hold("HOLD_V5C_ESCAPE_GAME")
 return p
def read(p,required=True):
 if p.is_symlink() or (hasattr(p,"is_junction") and p.is_junction()):
  raise Hold("HOLD_V5C_SYMLINK_OR_REPARSE")
 if not p.is_file():
  if required:raise Hold("HOLD_V5C_REQUIRED_RESOURCE_ABSENT")
  return None
 return p.read_bytes()
def sha(p,required=True):
 b=read(p,required)
 return digest(b) if b is not None else None
def protect(game,closed=False):
 if os.name!="nt" or os.path.normcase(os.path.abspath(game))!=\
    os.path.normcase(os.path.abspath(GAME)) or game.is_symlink():
  raise Hold("HOLD_V5C_EXACT_WIN_EET_ONLY")
 if sha(path(game,"chitin.key"))!=GAME_KEY_SHA:
  raise Hold("HOLD_V5C_WRONG_GAME_CHITIN")
 if closed:
  proc=subprocess.run(["tasklist.exe","/FO","CSV","/NH"],
      capture_output=True,text=True,errors="replace",check=False,
      stdin=subprocess.DEVNULL,timeout=20)
  if proc.returncode!=0:raise Hold("HOLD_V5C_GAME_PROCESS_STATE_UNAVAILABLE")
  blockers={"baldur.exe","baldurii.exe","bg2ee.exe","infinityloader.exe",
     "weidu.exe","setup-bgxv4r.exe","setup-bgxv4u.exe","setup-bgxv4w.exe", "setup-bgxv4x.exe", "setup-bgxv4y.exe", "setup-bgxv4z.exe",
     "setup-bgxv5a.exe", "setup-bgxv5b.exe", "setup-bgxv5c.exe", "setup-enhanced-powergaming-scripts.exe"}
  if any(row and row[0].strip().lower() in blockers
         for row in csv.reader(io.StringIO(proc.stdout))):
   raise Hold("HOLD_V5C_GAME_LOADER_WEIDU_RUNNING")
def history(game):
 lines=read(path(game,"WeiDU.log")).decode(
     "utf-8-sig",errors="replace").splitlines()
 return [line.strip() for line in lines if line.lstrip().startswith("~")]
def source():
 raw=read(SRC)
 if len(raw)!=NEW_BYTES or digest(raw)!=NEW_SHA:
  raise Hold("HOLD_V5C_NATIVE_SOURCE_SHA_OR_SIZE_DRIFT")
 required=(b"local CLASS_RESTRICTION=",b"local RACE_RESTRICTION=",
    b"KIT_MASK_FOR_ACTOR=",b"kitRestrictionAllowed(actor,meta,name)",
    b"local function prepareAmmo(actor,first,launcher)",
    b"local function prepareLauncher(actor,first,launcher)",
    b"local function prepareShield(actor,first)",
    b"local function nextCandidate(actor,first)",
    b"ACTOR_SEEN id=",b"S.done[id][p.kind]=true",
    b"if S.frozen[id] then return false end",
    b"CombatCounter(0)",b"!See([EVILCUTOFF])",
    b"EEex_Action_QueueResponseStringOnAIBase",
    b"BGXAI_V4ActionGate",b"BGXAI_V4ActionRun",
    b"PHYSICAL_EQUIP_VERIFIED",b"parsedNativeAction",b"XEquipItem(",
    b"manualRearmEnabled=true",b"local function manualRearmGate(actor,id)")
 forbidden=(b"MANUAL_BACKPACK_REARM",
    b"S.consumed",b"ClearActions(",b"FillSlot(",
    b"EEex_Action_AddSpriteStartedActionListener(",
    b"ExecuteResponseStringOnAIBaseInstantly(")
 if any(k not in raw for k in required) or any(k in raw for k in forbidden):
  raise Hold("HOLD_V5C_NATIVE_STAGE_OR_MANUAL_OVERRIDE_UNSAFE")
 return raw

def class_source():
 raw=read(BAF_SRC)
 if len(raw)!=BAF_BYTES or digest(raw)!=BAF_SHA:
  raise Hold("HOLD_V5C_CLASS_BAF_SOURCE_DRIFT")
 for token in (b"InParty(Myself)",b"ActionListEmpty()",b"EEex_LuaTrigger(",
               b"BGXAI_V4ActionGate",b"EEex_LuaAction(",
               b"BGXAI_V4ActionRun",b"RESPONSE #100"):
  if token not in raw:raise Hold("HOLD_V5C_CLASS_BAF_GUARD_MISSING")
 if raw.count(b"\nIF\n")!=1 or raw.count(b"\nEND\n")!=1:
  raise Hold("HOLD_V5C_CLASS_BAF_NOT_SINGLE_LOW_PRIORITY_BLOCK")
 return raw

def predecessor(game):
 h=history(game)
 if len(h)!=169 or not LAST_PREV.match(h[-1]) or not LAST_ROOT.match(h[-2]):
  raise Hold("HOLD_V5C_REQUIRES_EXACT_V5B_LAST169")
 proof=json.loads(read(path(game,PROOF_PREV)).decode("utf-8"))
 if (type(proof) is not dict or
     proof.get("schema")!="BGXAI_V5B_UNIVERSAL_IDLE_LAST169_GUARDED_V1" or
     proof.get("status")!="V5B_UNIVERSAL_IDLE_INSTALLED_AWAITING_GAMEPLAY" or
     proof.get("installed") is not True or proof.get("userApproved") is not True or
     proof.get("baseWeiDUCount")!=168 or
     proof.get("newWeiDUComponent")!=169 or
     proof.get("previousComponentPreserved") is not True or
     proof.get("originalR49Preserved") is not True or
     proof.get("DPLAYERUnchanged") is not True or
     proof.get("installedLuaSha256")!=OLD_SHA or
     sha(path(game,CURRENT_LUA))!=OLD_SHA or
     sha(path(game,DPLAYER))!=DPLAYER_SHA or
     sha(path(game,BDDEFAI))!=BDDEFAI_SHA):
  raise Hold("HOLD_V5C_V5B_PROOF_OR_GAME_RESOURCES_DRIFT")
 return {"count":169,"sha":OLD_SHA,"proof":PROOF_PREV,"last":h[-1]}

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
   raise Hold("HOLD_V5C_BASELINE_RESOURCE_CHANGED")
def backup(game,snap):
 home=os.environ.get("USERPROFILE")
 if not home:raise Hold("HOLD_V5C_USERPROFILE_UNAVAILABLE")
 root=Path(home)/"Documents"/"BGXAI_BACKUPS"
 if root.is_symlink() or (hasattr(root,"is_junction") and root.is_junction()):
  raise Hold("HOLD_V5C_BACKUP_REPARSE")
 root.mkdir(parents=True,exist_ok=True)
 folder=Path(tempfile.mkdtemp(prefix="PRE_BGXV5C_",dir=root))
 for n,h in snap.items():
  if h is None:continue
  target=folder/n
  target.parent.mkdir(parents=True,exist_ok=True)
  shutil.copy2(path(game,n),target)
  if sha(target)!=h:raise Hold("HOLD_V5C_BACKUP_BYTE_SHA_MISMATCH")
 (folder/"SHA256.json").write_text(json.dumps(snap,indent=2),encoding="utf-8")
 return folder
def compiler(game):
 p=path(game,"setup-enhanced-powergaming-scripts.exe")
 if sha(p)!=WEIDU_SHA:raise Hold("HOLD_V5C_WEIDU_ORIGINAL_BINARY_DRIFT")
 return p
def call(game,uninstall=False):
 exe=path(game,EXE)
 if sha(exe)!=WEIDU_SHA:raise Hold("HOLD_V5C_STAGED_COMPILER_DRIFT")
 argv=[str(exe),"--noautoupdate","--no-exit-pause",
       "--game",str(game),"--use-lang","ru_ru",
       "--force-uninstall" if uninstall else "--force-install","0"]
 result=subprocess.run(argv,cwd=game,stdin=subprocess.DEVNULL,
    capture_output=True,text=True,errors="replace",check=False,timeout=240)
 output=(result.stdout or "")+"\n"+(result.stderr or "")
 if result.returncode!=0 or re.search(r"(?im)^\s*(ERROR:|FATAL ERROR:)",output):
  raise Hold("HOLD_V5C_NATIVE_WEIDU_STOP_PRESERVE_OUTPUT")
def installed(game):
 h=history(game)
 if (len(h)!=170 or not LAST_NEXT.match(h[-1]) or
     not LAST_PREV.match(h[-2]) or not LAST_ROOT.match(h[-3])):
  raise Hold("HOLD_V5C_NOT_EXACT_LAST170_AFTER_V5B")
 p=json.loads(read(path(game,PROOF)).decode("utf-8"))
 if (type(p) is not dict or p.get("schema")!=SCHEMA or
     p.get("status")!="V5C_CLASS_ROUTE_INSTALLED_AWAITING_GAMEPLAY" or
     p.get("installed") is not True or p.get("userApproved") is not True or
     p.get("baseWeiDUCount")!=169 or p.get("newWeiDUComponent")!=170 or
     p.get("previousLuaSha256")!=OLD_SHA or p.get("installedLuaSha256")!=NEW_SHA or
     p.get("previousComponentPreserved") is not True or
     sha(path(game,CURRENT_LUA))!=NEW_SHA or
     sha(path(game,DPLAYER))!=DPLAYER_SHA or
     p.get("classRoutingAppended") is not True or
     not isinstance(p.get("postClassBcsSha256"),str) or
     p.get("postClassBcsSha256")==BDDEFAI_SHA or
     sha(path(game,BDDEFAI))!=p.get("postClassBcsSha256")):
  raise Hold("HOLD_V5C_INSTALLED_NATIVE_PROOF_OR_RESOURCE_DRIFT")
 return p

def status(game):
 protect(game)
 h=history(game)
 if h and LAST_NEXT.match(h[-1]):
  p=installed(game)
  return {"schema":SCHEMA,"status":"V5C_CLASS_ROUTE_INSTALLED_AWAITING_GAMEPLAY",
    "installed":True,"newWeiDUComponent":170,"gameModified":False}
 prev=predecessor(game)
 return {"schema":SCHEMA,"status":"V5C_CLASS_ROUTE_READY_GUARDED_NOT_INSTALLED",
    "installed":False,"previousWeiDUCount":prev["count"],"gameModified":False}

def install(game,token):
 if token!=INSTALL:raise Hold("HOLD_V5C_EXACT_TYPED_INSTALL_REQUIRED")
 protect(game,closed=True)
 prev=predecessor(game)
 new=source()
 class_baf=class_source()
 for n in (WORK,STAGE,STAGE_BAF,TP2,EXE,PROOF):
  if path(game,n).exists():raise Hold("HOLD_V5C_STAGING_ALREADY_EXISTS")
 compiler(game)
 baseline=snapshot(game)
 saved=backup(game,baseline)
 protect(game,closed=True)
 if predecessor(game)!=prev:raise Hold("HOLD_V5C_PREINSTALL_PREDECESSOR_CHANGED")
 unchanged(game,baseline)
 path(game,WORK).mkdir(exist_ok=False)
 path(game,STAGE).parent.mkdir(parents=True,exist_ok=False)
 path(game,STAGE).write_bytes(new)
 path(game,STAGE_BAF).write_bytes(class_baf)
 path(game,TP2).write_text(TP2_TEXT,encoding="ascii",newline="\n")
 shutil.copy2(compiler(game),path(game,EXE))
 if (sha(path(game,STAGE))!=NEW_SHA or
     sha(path(game,STAGE_BAF))!=BAF_SHA or sha(path(game,EXE))!=WEIDU_SHA):
  raise Hold("HOLD_V5C_STAGING_NATIVE_SHA_DRIFT")
 protect(game,closed=True)
 if predecessor(game)!=prev:raise Hold("HOLD_V5C_PREINSTALL_STATE_CHANGED")
 unchanged(game,baseline)
 path(game,PROOF).write_text(json.dumps({
  "schema":SCHEMA,"status":"V5C_PENDING_WEIDU_MANUAL_REVIEW_IF_STOP",
  "backup":str(saved),"baselineSnapshot":baseline,
  "baseWeiDUCount":prev["count"],
  "previousLuaSha256":prev["sha"],"installedLuaSha256":NEW_SHA},indent=2),encoding="utf-8")
 # Native mutation begins; never auto-retry or auto-rollback on a failure.
 call(game)
 h=history(game)
 if (len(h)!=prev["count"]+1 or h[-2]!=prev["last"] or
     not LAST_NEXT.match(h[-1]) or sha(path(game,CURRENT_LUA))!=NEW_SHA or
     sha(path(game,BDDEFAI))==BDDEFAI_SHA):
  raise Hold("HOLD_V5C_POST_NATIVE_LAST_OR_LUA_DRIFT")
 unchanged(game,baseline,("WeiDU.log",CURRENT_LUA,BDDEFAI))
 class_hash=sha(path(game,BDDEFAI))
 evidence={
  "schema":SCHEMA,"status":"V5C_CLASS_ROUTE_INSTALLED_AWAITING_GAMEPLAY",
  "installed":True,"userApproved":True,"gameModified":True,
  "baseWeiDUCount":prev["count"],
  "newWeiDUComponent":prev["count"]+1,
  "previousComponentPreserved":True,
  "originalR49Preserved":True,"DPLAYERUnchanged":True,
  "previousLuaSha256":prev["sha"],"installedLuaSha256":NEW_SHA,
  "postClassBcsSha256":class_hash,"classRoutingAppended":True,
  "backup":str(saved),"baselineSnapshot":baseline,
  "ordersSentAtInstall":0,"gameplayEquippedVerified":False,
  "noAutoRetry":True,"noAutoRollback":True}
 path(game,PROOF).write_text(json.dumps(evidence,indent=2),encoding="utf-8")
 return evidence

def undo(game,token):
 if token!=ROLLBACK:raise Hold("HOLD_V5C_EXACT_LAST_ONLY_UNDO_TOKEN")
 protect(game,closed=True)
 p=installed(game)
 baseline=p["baselineSnapshot"]
 prev=p["baseWeiDUCount"]
 old=p["previousLuaSha256"]
 if (not isinstance(baseline,dict) or baseline.get(CURRENT_LUA)!=old):
  raise Hold("HOLD_V5C_RESTORE_PREIMAGE_MISSING")
 unchanged(game,baseline,("WeiDU.log",CURRENT_LUA,BDDEFAI))
 home=os.environ.get("USERPROFILE")
 root=Path(home)/"Documents"/"BGXAI_BACKUPS" if home else None
 back=Path(p.get("backup",""))
 if (root is None or back.parent!=root or
     not back.name.startswith("PRE_BGXV5C_") or
     back.is_symlink() or not back.is_dir()):
  raise Hold("HOLD_V5C_EXTERNAL_BACKUP_UNTRUSTED")
 if json.loads(read(back/"SHA256.json").decode("utf-8"))!=baseline:
  raise Hold("HOLD_V5C_BACKUP_INDEX_CHANGED")
 for n,expected in baseline.items():
  if expected is not None and sha(back/n)!=expected:
   raise Hold("HOLD_V5C_BACKUP_SOURCE_CHANGED")
 call(game,uninstall=True)
 h=history(game)
 if (len(h)!=prev or sha(path(game,CURRENT_LUA))!=old or
     sha(path(game,BDDEFAI))!=BDDEFAI_SHA or
     not LAST_PREV.match(h[-1])):
  raise Hold("HOLD_V5C_NATIVE_ROLLBACK_MANUAL_REVIEW")
 unchanged(game,baseline,("WeiDU.log",))
 p["status"]="V5C_ROLLED_BACK_TO_PARENT"
 p["installed"]=False
 p["rollbackUtc"]=datetime.now(timezone.utc).isoformat()
 path(game,PROOF).write_text(json.dumps(p,indent=2),encoding="utf-8")
 return {"schema":SCHEMA,"status":"V5C_RESTORED_LAST_PARENT",
         "installed":False,"gameModified":True,"noAutoRetry":True}

def main():
 p=argparse.ArgumentParser(description=__doc__)
 p.add_argument("--game",required=True,type=Path)
 p.add_argument("--onefile-hub-guarded",action="store_true")
 p.add_argument("--approved-token",default="")
 args=p.parse_args()
 if not args.onefile_hub_guarded or args.approved_token!=OPEN:
  print(json.dumps({"schema":SCHEMA,
      "status":"HOLD_V5C_ORIGINAL_ONEFILE_TYPED_APPROVAL"}))
  return 3
 print("V5C universal safe-idle equipment (melee / ammo / launcher / shield): "
       "0=exit, 1=status RO, 2=guarded install after V5B last169, 3=last-only rollback")
 choice=input("V5C choice [0]: ").strip()
 if choice not in ("1","2","3"):
  print(json.dumps({"schema":SCHEMA,"status":"V5C_CANCELLED_NO_WRITES"}))
  return 0
 op={"1":"status","2":"install","3":"rollback"}[choice]
 token=""
 if op!="status":
  expected=INSTALL if op=="install" else ROLLBACK
  token=input("Type "+expected+" exactly (Enter cancels): ").strip()
  if token!=expected:
   print(json.dumps({"schema":SCHEMA,"status":"V5C_DECLINED_NO_WRITES"}))
   return 0
 try:
  result={"status":status,"install":install,"rollback":undo}[op](
   args.game,token) if op!="status" else status(args.game)
  ret=0
 except (Hold,OSError,ValueError,TypeError,KeyError,AttributeError,
         subprocess.TimeoutExpired) as exc:
  reason=str(exc).split(":",1)[0]
  if not re.fullmatch(r"HOLD_[A-Z0-9_]{5,130}",reason):
   reason="HOLD_V5C_UNEXPECTED_NATIVE_STATE"
  result={"schema":SCHEMA,"status":"V5C_STOP_MANUAL_REVIEW","reason":reason,
          "gameModifiedUnknown":op!="status","ordersSent":0,
          "noAutoRetry":True,"noAutoRollback":True}
  ret=3
 print(json.dumps(result,ensure_ascii=False,indent=2))
 return ret
if __name__=="__main__":
 raise SystemExit(main())
