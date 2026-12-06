#!/usr/bin/env python3
"""BGXAI V5L: actor-first and current target's physical resistances via
EEex CGameSprite:getActiveStats(), the same live stats as BG2RadarOverlay.
ITM V1 physical attack type; only already-equipped quickslot weapons.
Same pinned BGXAI_UPDATE.cmd, exact guarded V5K #178 -> V5L #179.
No extra owner, listener, process scanner or auto rollback.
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

SCHEMA="BGXAI_V5L_RADAR_RESIST_LAST179_GUARDED_V1"
GAME=Path(r"C:\Games\BG_EET_FOXX_NEW")
SOURCE=(Path(__file__).resolve().parents[2] /
        "BGXAI/BUILD/WEAPON_INVENTORY_HIT_CHANCE_RO_V1_20261205/M_BGXAW_V5L_TARGET_RESIST_SOURCE_ONLY.lua")
OLD_SHA="1a5ae780c0ed90abdbc8233778cc2aa18508ec2fb410d03633ecb4a4166eeaf4"
NEW_SHA="3174b48289836973a2565df9072f5649d4eb0ca026280ca4756092fd7160e084"
NEW_BYTES=64022
CLASS_SHA="6e24e4ef8bcd2bd5c9ae460ddb9440e58dba2fdfc2d99199ccb90e6cdd9b4a00"
KEY_SHA="ad67498a222043421c39bcdb2026abf6cdf0fbd160cba51135ab61d6a85d9515"
WEIDU_SHA="0d17e26e3f3ef5b36796eb0ee8ae73cb851d8b62c9702c2e224da2945caafb75"
DPLAYER_SHA="8cee1874ae9b6d269764e1c76edf6e9189583a02c66de5d4b2a4fee1388db2c3"
DPLAYER2_SHA="e4c2c748c1e472de4baca22b136adb486f2ca11b37d0feeba24e75db7c6e3ea5"
DPLAYER3_SHA="4807abc4f1e444d202e63bf869f53bba1d6f7e37b3b5fb242f7242cd6ce02a48"
WTASIGHT_SHA="ec50ad2e91a33aad4e4b6b1bc33ac87f0f02f4af49f9649b5cad6c36faeaa403"
LUA="override/M_BGXAW.lua"
CLASS="override/BDDEFAI.BCS"
DPLAYER="override/DPLAYER.BCS"
DPLAYER2="override/DPLAYER2.BCS"
DPLAYER3="override/DPLAYER3.BCS"
WTASIGHT="override/WTASIGHT.BCS"
IMOEN="override/IMOEN_.BCS"
PARENT_PROOF="BGXV5K/PROOF.json"
PROOF="BGXV5L/PROOF.json"
WORK="BGXV5L"
STAGE="BGXV5L/staged/M_BGXAW.lua"
TP2="BGXV5L/setup-BGXV5L.tp2"
EXE="BGXV5L/setup-BGXV5L.exe"
OPEN="INSTALL_BGXAI_V5L_RADAR_RESIST_GUARDED"
INSTALL="INSTALL_BGXAI_V5L_RADAR_RESIST_LAST179"
ROLLBACK="ROLLBACK_BGXAI_V5L_LAST179_ONLY"
LAST_V5E=re.compile(r"^~(?:[^~]*[/\\])?BGXV5E[/\\]SETUP-BGXV5E[.]TP2~\s+#0\s+#0(?:\s|$)",re.I)
LAST_V5F=re.compile(r"^~(?:[^~]*[/\\])?BGXV5F[/\\]SETUP-BGXV5F[.]TP2~\s+#0\s+#0(?:\s|$)",re.I)
LAST_V5G=re.compile(r"^~(?:[^~]*[/\\])?BGXV5G[/\\]SETUP-BGXV5G[.]TP2~\s+#0\s+#0(?:\s|$)",re.I)
LAST_V5H=re.compile(r"^~(?:[^~]*[/\\])?BGXV5H[/\\]SETUP-BGXV5H[.]TP2~\s+#0\s+#0(?:\s|$)",re.I)
LAST_V5I=re.compile(r"^~(?:[^~]*[/\\])?BGXV5I[/\\]SETUP-BGXV5I[.]TP2~\s+#0\s+#0(?:\s|$)",re.I)
LAST_V5J=re.compile(r"^~(?:[^~]*[/\\])?BGXV5J[/\\]SETUP-BGXV5J[.]TP2~\s+#0\s+#0(?:\s|$)",re.I)
LAST_V5K=re.compile(r"^~(?:[^~]*[/\\])?BGXV5K[/\\]SETUP-BGXV5K[.]TP2~\s+#0\s+#0(?:\s|$)",re.I)
LAST_V5L=re.compile(r"^~(?:[^~]*[/\\])?BGXV5L[/\\]SETUP-BGXV5L[.]TP2~\s+#0\s+#0(?:\s|$)",re.I)
TP2_TEXT=(
 "BACKUP ~BGXV5L/backup~\n"
 "AUTHOR ~BGXAI V5L live target physical resistances via active stats~\n"
 "BEGIN ~BGXAI V5L same owner resistance-based equipped melee choice~\n"
 "COPY ~BGXV5L/staged/M_BGXAW.lua~ ~override/M_BGXAW.lua~\n"
)

class Hold(ValueError): pass

def digest(b: bytes)->str:
    return hashlib.sha256(b).hexdigest()

def resource(game:Path,name:str)->Path:
    if not name or name.startswith("/") or "\\" in name or ".." in name:
        raise Hold("HOLD_V5L_BAD_RESOURCE_PATH")
    p=game/name
    if game.resolve() not in p.resolve(strict=False).parents:
        raise Hold("HOLD_V5L_GAME_PATH_ESCAPE")
    return p

def read(p:Path,required:bool=True)->bytes|None:
    if p.is_symlink() or (hasattr(p,"is_junction") and p.is_junction()):
        raise Hold("HOLD_V5L_REPARSE_OR_SYMLINK")
    if not p.is_file():
        if required: raise Hold("HOLD_V5L_RESOURCE_ABSENT")
        return None
    return p.read_bytes()

def sha(p:Path,required:bool=True)->str|None:
    b=read(p,required)
    return digest(b) if b is not None else None

def protect(game:Path,closed:bool=False)->None:
    if (os.name!="nt" or
        os.path.normcase(os.path.abspath(game))!=os.path.normcase(os.path.abspath(GAME)) or
        game.is_symlink()):
        raise Hold("HOLD_V5L_EXACT_WINDOWS_EET_ONLY")
    if sha(resource(game,"chitin.key"))!=KEY_SHA:
        raise Hold("HOLD_V5L_CHITIN_KEY_DRIFT")
    if closed:
        p=subprocess.run(["tasklist.exe","/FO","CSV","/NH"],check=False,
            stdin=subprocess.DEVNULL,capture_output=True,text=True,
            errors="replace",timeout=20)
        if p.returncode!=0:
            raise Hold("HOLD_V5L_PROCESS_CHECK_UNAVAILABLE")
        forbidden={"baldur.exe","baldurii.exe","bg2ee.exe","infinityloader.exe",
          "weidu.exe","setup-enhanced-powergaming-scripts.exe",
          "setup-bgxv5d.exe","setup-bgxv5e.exe","setup-bgxv5f.exe",
          "setup-bgxv5g.exe","setup-bgxv5h.exe","setup-bgxv5l.exe"}
        if any(row and row[0].strip().lower() in forbidden
               for row in csv.reader(io.StringIO(p.stdout))):
            raise Hold("HOLD_V5L_GAME_OR_INSTALLER_RUNNING")

def history(game:Path)->list[str]:
    b=read(resource(game,"WeiDU.log"))
    return [x.strip() for x in b.decode("utf-8-sig",errors="replace").splitlines()
            if x.lstrip().startswith("~")]

def source()->bytes:
    b=read(SOURCE)
    if len(b)!=NEW_BYTES or digest(b)!=NEW_SHA:
        raise Hold("HOLD_V5L_SOURCE_LENGTH_OR_SHA")
    required=(
      b"local function probeInventoryHitChance",
      b"if phase=='TRIGGER' then probeInventoryHitChance(actor,targetObj,target,a) end",
      b"pcall(hitFn,actor,targetObj,handle,0,false)",
      b"pcall(immuneFn,actor,targetObj,destination,handle,0)",
      b"HIT_PROBE_IMMUNITY_RAW_UNVERIFIED",
      b"HOLD_HIT_PROBE_HIT_CHANCE_API_UNAVAILABLE",
      b"HIT_PROBE_IMMUNITY_API_UNAVAILABLE_OPTIONAL",
      b"if destination~=nil and immuneFn then",
      b"local function hitProbeStable",
      b"simpleUsableItem(actor,x.resref,'ANY_PHYSICAL',true)",
      b"meta.abilities==1",
      b"local function gearModalAllowed(actor)",
      b"FINDTRAPS_RESUMED_AFTER_NATIVE385",
      b"manualRearmEnabled=false",
      b"findTrapsModalGearEnabled=true",
      b"return runCombat(actor,id,S.combatArm[id])",
      b"XEquipItem(",
       b"FIST_RECOVER_MELEE",
       b"FIST_RECOVER_LAUNCHER",
       b"local function unarmedIdleRescue(actor)",
       b"if c then c.kind='MELEE' end",
        b"local function targetMeleeSwitch(actor,targetObj,targetId,first,selected,phase)",
        b"mode='TARGET_MELEE'",
        b"oldImmune or chance>=oldChance+15",
        b"local function targetResistSnapshot(target)",
        b"local function exactMeleeDamageType(itemName,meta)",
        b"local function targetResistanceMeleeSwitch(actor,targetObj,targetId,first,selected,phase)",
        b"targetResistanceMeleeSwitch(actor,targetObj,target,a,sel,phase)",
        b"oldRes>=100 and resistance<=50",
    )
    if any(token not in b for token in required):
        raise Hold("HOLD_V5L_REQUIRED_EXISTING_OWNER_OR_PROBE_MISSING")
    forbidden=(b"ClearActions(",b"Stop()",b"m_nModalState",
       b"EEex_Sprite_SetModalState",b"EEex_Action_AddSpriteStartedActionListener(",
       b"ExecuteResponseStringAsAIBaseInstantly(",
       b"EEex_Action_ExecuteResponseStringAsAIBaseInstantly(")
    if any(token in b for token in forbidden):
        raise Hold("HOLD_V5L_UNSAFE_ACTION_CANCEL_OR_NEW_LISTENER")
    if (b.count(b"rawset(_G,'BGXAI_V4ActionGate'")!=1 or
        b.count(b"rawset(_G,'BGXAI_V4ActionRun'")!=1 or
        b.count(b"native('!InPartySlot(Myself,0)',actor)")!=3 or
        b.count(b"probeInventoryHitChance(actor,targetObj,target,a)")!=1):
        raise Hold("HOLD_V5L_DUPLICATE_OWNER_OR_PLAYER1_OR_PROBE_DRIFT")
    return b

def predecessor(game:Path)->dict:
    h=history(game)
    if (len(h)!=178 or not LAST_V5K.match(h[-1]) or
        not LAST_V5J.match(h[-2]) or not LAST_V5I.match(h[-3]) or
        not LAST_V5H.match(h[-4]) or not LAST_V5G.match(h[-5]) or
        not LAST_V5F.match(h[-6]) or not LAST_V5E.match(h[-7])):
        raise Hold("HOLD_V5L_REQUIRES_EXACT_V5K_LAST178")
    p=json.loads(read(resource(game,PARENT_PROOF)).decode("utf-8"))
    if (type(p) is not dict or
        p.get("schema")!="BGXAI_V5K_TARGET_MELEE_LAST178_GUARDED_V1" or
        p.get("status")!="V5K_TARGET_MELEE_INSTALLED_AWAITING_GAMEPLAY" or
        p.get("installed") is not True or p.get("userApproved") is not True or
        p.get("baseWeiDUCount")!=177 or p.get("newWeiDUComponent")!=178 or
        p.get("installedLuaSha256")!=OLD_SHA or
        p.get("classBcsSha256Unchanged")!=CLASS_SHA or
        p.get("previousComponentPreserved") is not True or
        p.get("existingOwnerReused") is not True or
        p.get("newOwnerAdded") is not False or p.get("newListenerAdded") is not False or
        p.get("noActionCancellation") is not True or
        p.get("stockFindTrapsScriptUnchanged") is not True or
        p.get("hitChanceProbeOnlyIdleTrigger") is not True or
        p.get("probeCandidatesNeverEquipped") is not True or
        p.get("probeCandidatesNeverSelected") is not True or
        p.get("immunityOptionalForHitChance") is not True or
        p.get("fistRecoveryEnabled") is not True or
        p.get("unarmedIdleMeleeRescueEnabled") is not True or
        p.get("targetMeleeHitChanceSwitchEnabled") is not True):
        raise Hold("HOLD_V5L_V5K_PARENT_PROOF_MISMATCH")
    baseline=p.get("baselineSnapshot")
    if (type(baseline) is not dict or
        baseline.get(LUA)!="86a31b71da06de3fd32a9b40acd2412d7c1ef8f6b20dbfd2b691046db417adac" or
        baseline.get(CLASS)!=CLASS_SHA):
        raise Hold("HOLD_V5L_V5K_BASELINE_SNAPSHOT_DRIFT")
    expected={LUA:OLD_SHA,CLASS:CLASS_SHA,DPLAYER:DPLAYER_SHA,
              DPLAYER2:DPLAYER2_SHA,DPLAYER3:DPLAYER3_SHA,WTASIGHT:WTASIGHT_SHA}
    if any(sha(resource(game,n))!=v for n,v in expected.items()):
        raise Hold("HOLD_V5L_V5K_LUA_OR_BCS_DRIFT")
    return {"count":178,"last":h[-1],"parent":p}

def compiler(game:Path)->Path:
    p=resource(game,"setup-enhanced-powergaming-scripts.exe")
    if sha(p)!=WEIDU_SHA:
        raise Hold("HOLD_V5L_WEIDU_DRIFT")
    return p

def snapshot(game:Path)->dict[str,str|None]:
    files=("chitin.key","WeiDU.log",PARENT_PROOF,LUA,CLASS,DPLAYER,DPLAYER2,
           DPLAYER3,WTASIGHT,IMOEN,"setup-enhanced-powergaming-scripts.exe")
    return {n:sha(resource(game,n),required=n!=IMOEN) for n in files}

def unchanged(game:Path,before:dict,except_names=())->None:
    if any(sha(resource(game,n),required=False)!=h
           for n,h in before.items() if n not in except_names):
        raise Hold("HOLD_V5L_NATIVE_BASELINE_DRIFT")

def backup(game:Path,before:dict)->Path:
    home=os.environ.get("USERPROFILE")
    if not home: raise Hold("HOLD_V5L_PROFILE_MISSING")
    root=Path(home)/"Documents"/"BGXAI_BACKUPS"
    if root.is_symlink() or (hasattr(root,"is_junction") and root.is_junction()):
        raise Hold("HOLD_V5L_BACKUP_REPARSE")
    root.mkdir(parents=True,exist_ok=True)
    folder=Path(tempfile.mkdtemp(prefix="PRE_BGXV5L_",dir=root))
    for name,expected in before.items():
        if expected is None: continue
        to=folder/name
        to.parent.mkdir(parents=True,exist_ok=True)
        shutil.copy2(resource(game,name),to)
        if sha(to)!=expected: raise Hold("HOLD_V5L_BACKUP_SHA_MISMATCH")
    (folder/"SHA256.json").write_text(json.dumps(before,indent=2),encoding="utf-8")
    return folder

def native(game:Path,uninstall:bool=False)->None:
    p=resource(game,EXE)
    if sha(p)!=WEIDU_SHA: raise Hold("HOLD_V5L_STAGED_WEIDU_DRIFT")
    cmd=[str(p),"--noautoupdate","--no-exit-pause","--game",str(game),
         "--use-lang","ru_ru",
         "--force-uninstall" if uninstall else "--force-install","0"]
    out=subprocess.run(cmd,cwd=game,stdin=subprocess.DEVNULL,capture_output=True,
                       text=True,errors="replace",check=False,timeout=240)
    log=(out.stdout or "")+"\n"+(out.stderr or "")
    if out.returncode!=0 or re.search(r"(?im)^\s*(ERROR:|FATAL ERROR:)",log):
        print("WEIDU_OUTPUT_TAIL_BEGIN\n"+log[-4000:]+"\nWEIDU_OUTPUT_TAIL_END")
        raise Hold("HOLD_V5L_NATIVE_WEIDU_STOP_MANUAL_REVIEW")

def installed(game:Path)->dict:
    h=history(game)
    if (len(h)!=179 or not LAST_V5L.match(h[-1]) or
        not LAST_V5K.match(h[-2]) or not LAST_V5J.match(h[-3]) or
        not LAST_V5I.match(h[-4]) or not LAST_V5H.match(h[-5]) or
        not LAST_V5G.match(h[-6]) or not LAST_V5F.match(h[-7]) or
        not LAST_V5E.match(h[-8])):
        raise Hold("HOLD_V5L_EXACT_LAST179_NOT_FOUND")
    p=json.loads(read(resource(game,PROOF)).decode("utf-8"))
    if (type(p) is not dict or p.get("schema")!=SCHEMA or
        p.get("status")!="V5L_RADAR_RESIST_INSTALLED_AWAITING_GAMEPLAY" or
        p.get("installed") is not True or p.get("userApproved") is not True or
        p.get("baseWeiDUCount")!=178 or p.get("newWeiDUComponent")!=179 or
        p.get("previousLuaSha256")!=OLD_SHA or p.get("installedLuaSha256")!=NEW_SHA or
        p.get("classBcsSha256Unchanged")!=CLASS_SHA or
        p.get("previousComponentPreserved") is not True or
        p.get("existingOwnerReused") is not True or p.get("newOwnerAdded") is not False or
        p.get("noActionCancellation") is not True or
        p.get("stockFindTrapsScriptUnchanged") is not True or
        p.get("hitChanceProbeOnlyIdleTrigger") is not True or
        p.get("probeCandidatesNeverEquipped") is not True or
        p.get("probeCandidatesNeverSelected") is not True or
        p.get("newListenerAdded") is not False or
        p.get("immunityOptionalForHitChance") is not True or
        p.get("fistRecoveryEnabled") is not True or
        p.get("unarmedIdleMeleeRescueEnabled") is not True or
        p.get("targetMeleeHitChanceSwitchEnabled") is not True or
        p.get("targetResistanceSwitchEnabled") is not True or
        p.get("noExternalRadarProcess") is not True or
        p.get("targetResistanceSwitchEnabled") is not True or
        p.get("noExternalRadarProcess") is not True or
        sha(resource(game,LUA))!=NEW_SHA or sha(resource(game,CLASS))!=CLASS_SHA or
        sha(resource(game,DPLAYER))!=DPLAYER_SHA):
        raise Hold("HOLD_V5L_INSTALLED_PROOF_OR_NATIVE_DRIFT")
    before=p.get("baselineSnapshot")
    if type(before) is not dict or before.get(LUA)!=OLD_SHA or before.get(CLASS)!=CLASS_SHA:
        raise Hold("HOLD_V5L_BASELINE_PROOF_MISSING")
    unchanged(game,before,("WeiDU.log",LUA))
    return p

def status(game:Path)->dict:
    protect(game)
    h=history(game)
    if h and LAST_V5L.match(h[-1]):
        installed(game)
        return {"schema":SCHEMA,"status":"V5L_RADAR_RESIST_INSTALLED_AWAITING_GAMEPLAY",
                "installed":True,"newWeiDUComponent":179,"gameModified":False}
    parent=predecessor(game)
    source()
    compiler(game)
    return {"schema":SCHEMA,"status":"V5L_RADAR_RESIST_SOURCE_READY",
            "installed":False,"previousWeiDUCount":parent["count"],
            "sourceSha256":NEW_SHA,"classBcsSha256":CLASS_SHA,
            "probeReadOnly":True,"probeOnlyIdleTrigger":True,
            "newListenerAdded":False,"gameModified":False,"ordersSent":0}

def preflight(game:Path)->dict:
    p=status(game)
    if p["installed"] is True:
        return p
    if any(resource(game,n).exists() for n in (WORK,TP2,STAGE,EXE,PROOF)):
        raise Hold("HOLD_V5L_STAGE_EXISTS")
    return {**p,"status":"V5L_RADAR_RESIST_PREFLIGHT_PASS",
            "existingOwnerReused":True,"newOwnerAdded":False,
            "probeReadOnly":True,"probeOnlyIdleTrigger":True,
            "probeCandidatesNeverEquipped":True,"probeCandidatesNeverSelected":True,
            "candidateImmunitySlotSemanticsVerified":False,
            "immunityOptionalForHitChance":True,
            "fistRecoveryEnabled":True,"unarmedIdleMeleeRescueEnabled":True,
            "targetMeleeHitChanceSwitchEnabled":True,
            "targetResistanceSwitchEnabled":True,"noExternalRadarProcess":True,
            "nativeHitChanceApiPresenceProven":False,
            "noActionDispatch":True,"newListenerAdded":False}

def install(game:Path,token:str)->dict:
    if token!=INSTALL: raise Hold("HOLD_V5L_TYPED_INSTALL_REQUIRED")
    protect(game,closed=True)
    preflight(game)
    parent=predecessor(game)
    new_source=source()
    before=snapshot(game)
    save=backup(game,before)
    protect(game,closed=True)
    if predecessor(game)["last"]!=parent["last"]:
        raise Hold("HOLD_V5L_PARENT_CHANGED")
    unchanged(game,before)
    resource(game,WORK).mkdir(exist_ok=False)
    resource(game,STAGE).parent.mkdir(parents=True,exist_ok=False)
    resource(game,STAGE).write_bytes(new_source)
    resource(game,TP2).write_text(TP2_TEXT,encoding="ascii",newline="\n")
    shutil.copy2(compiler(game),resource(game,EXE))
    if (sha(resource(game,STAGE))!=NEW_SHA or
        sha(resource(game,EXE))!=WEIDU_SHA or
        read(resource(game,TP2))!=TP2_TEXT.encode("ascii")):
        raise Hold("HOLD_V5L_STAGED_SOURCE_OR_WEIDU_DRIFT")
    protect(game,closed=True)
    unchanged(game,before)
    if predecessor(game)["last"]!=parent["last"]:
        raise Hold("HOLD_V5L_PARENT_CHANGED_BEFORE_NATIVE")
    resource(game,PROOF).write_text(json.dumps({
       "schema":SCHEMA,"status":"V5L_PENDING_NATIVE_REVIEW_IF_STOP",
       "backup":str(save),"baselineSnapshot":before,
       "baseWeiDUCount":178,"previousLuaSha256":OLD_SHA,
       "candidateLuaSha256":NEW_SHA},indent=2),encoding="utf-8")
    # One native WeiDU write only. No automatic retry or rollback on failure.
    native(game)
    h=history(game)
    if (len(h)!=179 or h[-2]!=parent["last"] or not LAST_V5L.match(h[-1]) or
        sha(resource(game,LUA))!=NEW_SHA or sha(resource(game,CLASS))!=CLASS_SHA):
        raise Hold("HOLD_V5L_NATIVE_POST_INSTALL_MISMATCH")
    unchanged(game,before,("WeiDU.log",LUA))
    result={
       "schema":SCHEMA,
       "status":"V5L_RADAR_RESIST_INSTALLED_AWAITING_GAMEPLAY",
       "installed":True,"userApproved":True,"gameModified":True,
       "baseWeiDUCount":178,"newWeiDUComponent":179,
       "previousComponentPreserved":True,
       "previousLuaSha256":OLD_SHA,"installedLuaSha256":NEW_SHA,
       "classBcsSha256Unchanged":CLASS_SHA,
       "existingOwnerReused":True,"newOwnerAdded":False,
       "noActionCancellation":True,"stockFindTrapsScriptUnchanged":True,
       "hitChanceProbeOnlyIdleTrigger":True,
       "probeCandidatesNeverEquipped":True,"probeCandidatesNeverSelected":True,
       "candidateImmunitySlotSemanticsVerified":False,
       "immunityOptionalForHitChance":True,
       "fistRecoveryEnabled":True,"unarmedIdleMeleeRescueEnabled":True,
            "targetMeleeHitChanceSwitchEnabled":True,
            "targetResistanceSwitchEnabled":True,"noExternalRadarProcess":True,
       "targetMeleeHitChanceSwitchEnabled":True,
       "targetResistanceSwitchEnabled":True,"noExternalRadarProcess":True,
       "nativeHitChanceApiPresenceProven":False,
       "newListenerAdded":False,"ordersSentAtInstall":0,
       "backup":str(save),"baselineSnapshot":before,
       "noAutoRetry":True,"noAutoRollback":True}
    resource(game,PROOF).write_text(json.dumps(result,indent=2),encoding="utf-8")
    return result

def rollback(game:Path,token:str)->dict:
    if token!=ROLLBACK: raise Hold("HOLD_V5L_TYPED_LAST_ONLY_ROLLBACK_REQUIRED")
    protect(game,closed=True)
    p=installed(game)
    before=p["baselineSnapshot"]
    unchanged(game,before,("WeiDU.log",LUA))
    home=os.environ.get("USERPROFILE")
    root=Path(home)/"Documents"/"BGXAI_BACKUPS" if home else None
    back=Path(p.get("backup",""))
    if (root is None or back.parent!=root or
        not back.name.startswith("PRE_BGXV5L_") or
        not back.is_dir() or back.is_symlink()):
        raise Hold("HOLD_V5L_BACKUP_INVALID")
    if json.loads(read(back/"SHA256.json").decode("utf-8"))!=before:
        raise Hold("HOLD_V5L_BACKUP_MANIFEST_DRIFT")
    for n,want in before.items():
        if want is None:
            if (back/n).exists(): raise Hold("HOLD_V5L_UNEXPECTED_BACKUP_ENTRY")
        elif sha(back/n)!=want: raise Hold("HOLD_V5L_BACKUP_FILE_DRIFT")
    native(game,uninstall=True)
    h=history(game)
    if (len(h)!=178 or not LAST_V5K.match(h[-1]) or
        sha(resource(game,LUA))!=OLD_SHA or sha(resource(game,CLASS))!=CLASS_SHA):
        raise Hold("HOLD_V5L_NATIVE_ROLLBACK_MANUAL_REVIEW")
    unchanged(game,before,("WeiDU.log",))
    p["installed"]=False
    p["status"]="V5L_ROLLED_BACK_TO_V5K_LAST178"
    p["rollbackUtc"]=datetime.now(timezone.utc).isoformat()
    resource(game,PROOF).write_text(json.dumps(p,indent=2),encoding="utf-8")
    return {"schema":SCHEMA,"status":"V5L_LAST_ONLY_RESTORED_V5K",
            "installed":False,"gameModified":True,"noAutoRetry":True}

def main()->int:
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--game",required=True,type=Path)
    parser.add_argument("--onefile-hub-guarded",action="store_true")
    parser.add_argument("--approved-token",default="")
    args=parser.parse_args()
    if not args.onefile_hub_guarded or args.approved_token!=OPEN:
        print(json.dumps({"schema":SCHEMA,"status":"HOLD_V5L_ORIGINAL_ONEFILE_APPROVAL"}))
        return 3
    print("BGXAI V5L read-only inventory hit-chance probe (existing V5G owner):")
    print("0=exit, 1=status RO, 2=preflight RO, 3=install typed, 4=last-only rollback")
    choice=input("V5L choice [0]: ").strip()
    if choice not in ("1","2","3","4"):
        print(json.dumps({"schema":SCHEMA,"status":"V5L_CANCELLED_NO_WRITES"}))
        return 0
    name={"1":"status","2":"preflight","3":"install","4":"rollback"}[choice]
    token=""
    if name in ("install","rollback"):
        expect=INSTALL if name=="install" else ROLLBACK
        token=input("Type "+expect+" exactly (Enter cancels): ").strip()
        if token!=expect:
            print(json.dumps({"schema":SCHEMA,"status":"V5L_DECLINED_NO_WRITES"}))
            return 0
    try:
        if name=="status": result=status(args.game)
        elif name=="preflight": result=preflight(args.game)
        elif name=="install": result=install(args.game,token)
        else: result=rollback(args.game,token)
        rc=0
    except (Hold,OSError,ValueError,TypeError,KeyError,AttributeError,
            subprocess.TimeoutExpired) as exc:
        reason=str(exc).split(":",1)[0]
        if not re.fullmatch(r"HOLD_[A-Z0-9_]{5,130}",reason):
            reason="HOLD_V5L_UNEXPECTED_NATIVE_STATE"
        result={"schema":SCHEMA,"status":"V5L_STOP_MANUAL_REVIEW","reason":reason,
                "gameModifiedUnknown":name in ("install","rollback"),
                "ordersSent":0,"noAutoRetry":True,"noAutoRollback":True}
        rc=3
    print(json.dumps(result,ensure_ascii=False,indent=2))
    return rc

if __name__=="__main__":
    raise SystemExit(main())
