#!/usr/bin/env python3
"""BGXAI 201: three-script coherent close-threat native WeiDU read-only preflight.

Runs via ORIGINAL SHA-pinned BGXAI_UPDATE.cmd; no installation/rollback.
Only the user's exact EET, V5D #171 state and precise BCS bytes are accepted.
Candidate BCS are generated and compiled/redecompiled inside OS TEMP ONLY.
An already running attack, manual/EPS origin, and combat live status remain UNPROVEN.
"""
from __future__ import annotations
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import importlib.util

GAME=Path(r'C:\Games\BG_EET_FOXX_NEW')
KEY_SHA='ad67498a222043421c39bcdb2026abf6cdf0fbd160cba51135ab61d6a85d9515'
WEIDU_SHA='0d17e26e3f3ef5b36796eb0ee8ae73cb851d8b62c9702c2e224da2945caafb75'
SCRIPT_NAME='BGXAI_CLOSE_RANGE_COHERENT_NATIVE_PREVIEW_RO.py'
SOURCE_SIZE=9113
SOURCE_SHA='0e89877868995ad9d5ff3bdcaff1d21a26a54f079e2f0b4b12f235388e60c294'
PROOF='BGXV5D/PROOF.json'
CURRENT_LUA='override/M_BGXAW.lua'
LUA_SHA='aa20b5c2e519434d4a037271a794361f1d489019fa8000faaa94e7fb5c868135'
SCHEMA='BGXAI_201_NATIVE_CLOSE_COORDINATED_READONLY_V1'
LAST=re.compile(r'^~(?:[^~]*[/\\])?BGXV5D[/\\]SETUP-BGXV5D[.]TP2~\s+#0\s+#0(?:\s|$)',re.I)
PINS={
 'override/DPLAYER.BCS':(2023,'8cee1874ae9b6d269764e1c76edf6e9189583a02c66de5d4b2a4fee1388db2c3',3),
 'override/BDDEFAI.BCS':(2385890,'2e2d9b44f8ef023a6fa8c5989c78b3682b35b6c9eccd9df0da5d9f022a41527b',1167),
 'override/WTASIGHT.BCS':(1878,'ec50ad2e91a33aad4e4b6b1bc33ac87f0f02f4af49f9649b5cad6c36faeaa403',6)
}
EXPECTED_CANDIDATES={
 'DPLAYER.BCS':(3542,'5be2d3d96febad8f3073dcdac371d3c511a9d9607ca7b820638b4c7f3bcfd6a0',5),
 'BDDEFAI.BCS':(2387211,'bf773a0480d874ee81d568bc00d9fc1eddda805836edfa059bff538af90c3e29',1167),
 'WTASIGHT.BCS':(2576,'bff4b6e5a449f30eb28b9e6b8e84a6afbaa9cd9606ad3065baccb4d897580e66',6)
}
class Hold(ValueError):
 def __init__(self, reason, diagnostic=None):
  super().__init__(reason)
  self.diagnostic=diagnostic


def digest(b):return hashlib.sha256(b).hexdigest()

def raw(path):
 if path.is_symlink() or (hasattr(path,'is_junction') and path.is_junction()):
  raise Hold('HOLD_201_SYMLINK_JUNCTION')
 if not path.is_file():raise Hold('HOLD_201_SOURCE_ABSENT')
 return path.read_bytes()

def verify_live(game):
 if os.name!='nt' or os.path.normcase(os.path.abspath(game))!=os.path.normcase(os.path.abspath(GAME)) or game.is_symlink():
  raise Hold('HOLD_201_WRONG_WINDOWS_EET')
 if digest(raw(game/'chitin.key'))!=KEY_SHA:raise Hold('HOLD_201_WRONG_CHITIN_KEY')
 records=raw(game/'WeiDU.log').decode('utf-8-sig',errors='replace').splitlines()
 history=[line.strip() for line in records if line.lstrip().startswith('~')]
 if len(history)!=171 or not LAST.match(history[-1]):
  raise Hold('HOLD_201_NEEDS_V5D_EXACT_LAST171')
 p=json.loads(raw(game/PROOF).decode('utf-8'))
 if (type(p) is not dict or
     p.get('schema')!='BGXAI_V5D_NPC_GEAR_ONLY_LAST171_GUARDED_V1' or
     p.get('status')!='V5D_NPC_ONLY_INSTALLED_AWAITING_GAMEPLAY' or
     p.get('installed') is not True or p.get('userApproved') is not True or
     p.get('baseWeiDUCount')!=170 or p.get('newWeiDUComponent')!=171 or
     p.get('installedLuaSha256')!=LUA_SHA or
     p.get('previousClassRoutingPreserved') is not True or
     p.get('DPLAYERUnchanged') is not True):
  raise Hold('HOLD_201_V5D_PROOF_UNVERIFIED')
 if digest(raw(game/CURRENT_LUA))!=LUA_SHA:raise Hold('HOLD_201_V5D_LUA_DRIFT')
 blobs={}
 for name,(size,sha,_) in PINS.items():
  b=raw(game/name)
  if len(b)!=size or digest(b)!=sha:raise Hold('HOLD_201_NATIVE_BASELINE_DRIFT_'+Path(name).stem)
  blobs[Path(name).name]=b
 exe=game/'setup-enhanced-powergaming-scripts.exe'
 if digest(raw(exe))!=WEIDU_SHA:raise Hold('HOLD_201_NATIVE_WEIDU_DRIFT')
 tracked=['chitin.key','WeiDU.log',PROOF,CURRENT_LUA,*PINS.keys()]
 snap={k:digest(raw(game/k)) for k in tracked}
 return blobs,exe,snap

def source_module():
 source=Path(__file__).with_name(SCRIPT_NAME)
 blob=raw(source)
 if len(blob)!=SOURCE_SIZE or digest(blob)!=SOURCE_SHA:
  raise Hold('HOLD_201_PREVIEW_SOURCE_DRIFT')
 spec=importlib.util.spec_from_file_location('bgxai201_native_preview',source)
 if spec is None or spec.loader is None:raise Hold('HOLD_201_IMPORT_UNAVAILABLE')
 mod=importlib.util.module_from_spec(spec)
 spec.loader.exec_module(mod)
 if sorted(mod.SOURCE_FILES)!=sorted(EXPECTED_CANDIDATES):
  raise Hold('HOLD_201_PREVIEW_CONTRACT_DRIFT')
 return mod

def weidu_io(exe,game,folder,source,target,stage):
 # WeiDU 251 command-line BAF/BCS compilation uses --out DIRECTORY.
 # It generates target basename from the INPUT (input.baf -> input.bcs).
 # Never assume --out /absolute/OTHER_NAME.BCS renames a compiled script.
 # One input directory and one separate initially empty output directory:
 # no chance an old .BCS can satisfy a missing-output check.
 if (stage not in ('DECOMPILE','RECOMPILE') or
     len(source.stem)>8 or len(target.stem)>8 or
     source.stem.lower()!=target.stem.lower() or
     source.suffix.lower()!=('.bcs' if stage=='DECOMPILE' else '.baf') or
     target.suffix.lower()!=('.baf' if stage=='DECOMPILE' else '.bcs') or
     source.parent==target.parent or
     folder not in source.parents or folder not in target.parents or
     not source.is_file() or not target.parent.is_dir() or target.exists()):
  raise Hold('HOLD_201_INVALID_TEMP_SCRIPT_NAMES_OR_OUTPUT_DIRECTORY')
 cmd=[str(exe),'--noautoupdate','--no-exit-pause',
      '--game',str(game),'--use-lang','ru_ru',
      '--out',str(target.parent),str(source)]
 proc=subprocess.run(cmd,cwd=folder,stdin=subprocess.DEVNULL,
                     capture_output=True,text=True,errors='replace',
                     timeout=300,check=False)
 output=(proc.stdout or '')+'\n'+(proc.stderr or '')
 bad_return=proc.returncode!=0
 bad_log=bool(re.search(r'(?im)^\s*(ERROR:|FATAL ERROR:)',output))
 missing=target.is_symlink() or not target.is_file()
 if bad_return or bad_log or missing:
  files=sorted(str(x.relative_to(folder)) for x in folder.rglob('*')
               if x.is_file() and x.suffix.lower() in ('.bcs','.baf'))
  diagnosis={'phase':stage,'exitCode':proc.returncode,
             'inputName':source.name,'expectedOutputName':target.name,
             'outputDirectory':target.parent.name,
             'tempScriptFiles':files[:12],
             'weiduOutputTail':output[-1100:]}
  reason=('HOLD_201_NATIVE_WEIDU_'+stage+'_FAIL' if bad_return or bad_log
          else 'HOLD_201_NATIVE_'+stage+'_OUTPUT_ABSENT')
  raise Hold(reason,diagnosis)


def native_preview(game,preview,blobs,exe,snapshot):
 # Temp data are outside game tree, all bytes erased on exit.
 stats={}
 with tempfile.TemporaryDirectory(prefix='BGXAI_201_NATIVE_RO_') as folder:
  temp=Path(folder)
  compiler=temp/'weidu.exe'
  shutil.copy2(exe,compiler)
  if digest(raw(compiler))!=WEIDU_SHA:raise Hold('HOLD_201_TEMP_WEIDU_COPY_DRIFT')
  for name in sorted(blobs):
   src=blobs[name]
   candidate=preview.rebuild(preview.TRANSFORMS[name](preview.blocklist(src)))
   size,sha,nblocks=EXPECTED_CANDIDATES[name]
   if len(candidate)!=size or digest(candidate)!=sha:
    raise Hold('HOLD_201_CANDIDATE_PIN_DRIFT_'+Path(name).stem)
   # Three disjoint TEMP locations per script: decompiled source and
   # recompiled BCS can never overwrite old candidate or satisfy themselves.
   work=temp/Path(name).stem
   for d in ('native','decompiled','inputbaf','compiled'):
    (work/d).mkdir(parents=True)
   raw_native=work/'native'/'SOURCE.BCS'
   raw_native.write_bytes(candidate)
   baf=work/'decompiled'/'SOURCE.baf'
   weidu_io(compiler,game,work,raw_native,baf,'DECOMPILE')
   if not b'IF\r' in raw(baf) and not b'IF\n' in raw(baf):
    raise Hold('HOLD_201_DECOMPILED_BAF_MISSING_IF')
   compile_src=work/'inputbaf'/'CHECK.baf'
   compile_src.write_bytes(raw(baf))
   compiled=work/'compiled'/'CHECK.bcs'
   weidu_io(compiler,game,work,compile_src,compiled,'RECOMPILE')
   compiled_bytes=raw(compiled)
   if compiled_bytes!=candidate:
    raise Hold('HOLD_201_NATIVE_RECOMPILE_NOT_BYTE_IDENTICAL_'+Path(name).stem)
   if len(preview.blocklist(compiled_bytes))!=nblocks:
    raise Hold('HOLD_201_COMPILED_BLOCKS_DRIFT')
   stats[name]={'nativeDecompile':True,'nativeRecompile':True,
                'exactByteRoundtrip':True,'candidateSha256':sha,
                'compiledBlocks':nblocks,'originalSha256':digest(src)}
   # Verify every game script and its install proof remains untouched.
   for k,v in snapshot.items():
    if digest(raw(game/k))!=v:raise Hold('HOLD_201_GAME_CHANGED_DURING_READONLY')
 return stats

def run(game):
 source=source_module()
 blobs,exe,snapshot=verify_live(game)
 # The user-file 13-case source proof and exact SHA pins are folded into preview.
 result=source.preview(blobs)
 if result.get('status')!='SOURCE_ONLY_NOT_DEPLOYABLE':
  raise Hold('HOLD_201_SOURCE_PREVIEW_NOT_FAILCLOSED')
 stats=native_preview(game,source,blobs,exe,snapshot)
 for k,v in snapshot.items():
  if digest(raw(game/k))!=v:raise Hold('HOLD_201_POST_GAME_RESOURCE_DRIFT')
 return {'schema':SCHEMA,'status':'BGXAI_201_NATIVE_READONLY_PASS',
         'nativeWeiDUValidated':True,'gameModified':False,'installed':False,
         'gameplayVerified':False,'actionOriginVerified':False,
         'attackRoundSafeBoundaryVerified':False,
         'nextCombatInstallationAuthorized':False,'ordersSent':0,
         'module200WeiDU171Verified':True,
         'originalUpdaterUnchanged':True,'nativeScriptResults':stats}

def main():
 p=argparse.ArgumentParser(description=__doc__)
 p.add_argument('--game',type=Path,required=True)
 p.add_argument('--onefile-hub-source-only',action='store_true')
 args=p.parse_args()
 if not args.onefile_hub_source_only:
  print(json.dumps({'schema':SCHEMA,'status':'HOLD_201_ONEFILE_HUB_ONLY'}));return 3
 try:
  outcome=run(args.game)
  code=0
 except (Hold,OSError,UnicodeError,ValueError,TypeError,KeyError,
         subprocess.TimeoutExpired,AssertionError) as exc:
  why=str(exc).split(':',1)[0]
  if not re.fullmatch(r'HOLD_201_[A-Z0-9_]{5,130}',why):
   why='HOLD_201_NATIVE_UNEXPECTED_RESULT'
  outcome={'schema':SCHEMA,'status':'BGXAI_201_READONLY_HOLD',
           'reason':why,'gameModifiedUnknown':True,'nativeWeiDUValidated':False,
           'installed':False,'ordersSent':0,'noAutoRetry':True,'noAutoRollback':True}
  if isinstance(exc,Hold) and isinstance(exc.diagnostic,dict):
   outcome['nativeDiagnostics']=exc.diagnostic
  code=3
 print(json.dumps(outcome,ensure_ascii=False,indent=2))
 return code

if __name__=='__main__':raise SystemExit(main())
