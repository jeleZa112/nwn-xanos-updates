#!/usr/bin/env python3
"""BGXAI RO source-only candidate over user native compiled BCS, 30 Nov 2026.

Three-script candidate, NOT deployable without independent WeiDU/native compiler
validation, active-action origin proof, and a guarded typed installer.
Does NOT change files in EET, launch WeiDU, or produce installable game data.
No ClearActions/Stop, no midround weapon selection, no manual Player1 changes.

Reuses currently installed R29 and V6 actions, 4->6 switch threshold and V3
passive actor-first weapon scorer. Only closes NEW ranged attack dispatch when
party nonhero pure fighter already wielding ranged and enemy near (<=6).

The uploaded binaries remain the authority, never silently target new bytes.
"""
from __future__ import annotations
import argparse
import hashlib
import json
import re
from pathlib import Path

SOURCE_FILES = {
 "DPLAYER.BCS": (2023,"8cee1874ae9b6d269764e1c76edf6e9189583a02c66de5d4b2a4fee1388db2c3",3),
 "BDDEFAI.BCS": (2385890,"2e2d9b44f8ef023a6fa8c5989c78b3682b35b6c9eccd9df0da5d9f022a41527b",1167),
 "WTASIGHT.BCS": (1878,"ec50ad2e91a33aad4e4b6b1bc33ac87f0f02f4af49f9649b5cad6c36faeaa403",6),
}

class Hold(Exception): pass

def hash_(b): return hashlib.sha256(b).hexdigest()

# Native BGEE compiled script trigger IDs confirmed from user-provided BCS.
# 16451=InParty; 16528=InPartySlot; native byte strings are the authority.
OBJ_ME = '0 0 0 0 0 0 0 1 0 0 0 0 ""OB\n'
OBJ_NEAREST = '0 0 0 0 0 0 0 1 12 0 0 0 ""OB\n'
OBJ_LAST_ATTACKER = '0 0 0 0 0 0 0 1 10 0 0 0 ""OB\n'
OBJ_LAST_SEEN = '0 0 0 0 0 0 0 1 18 0 0 0 ""OB\n'
OBJ_PLAIN = '0 0 0 0 0 0 0 0 0 0 0 0 ""OB\n'

def tr(op,p0=0,neg=False,obj=OBJ_ME):
 return f'TR\n{op} {p0} {int(neg)} 0 0 "" "" OB\n{obj}TR\n'

def blocklist(raw):
 s=raw.decode('ascii')
 if not s.startswith('SC\nCR\n') or not s.endswith('CR\nSC\n'):
  raise Hold('HOLD_NATIVE_NOT_SC_CR_SCRIPT')
 blocks=re.findall(r'(?m)^CR\n([\s\S]*?)^CR\n',s)
 if not blocks or s.count('CR\n') != 2*len(blocks):
  raise Hold('HOLD_NATIVE_BLOCK_DELIMITERS_UNEXPECTED')
 return blocks

def rebuild(blocks):
 return ('SC\nCR\n'+'CR\nCR\n'.join(blocks)+'CR\nSC\n').encode('ascii')

def action_codes(block):
 return tuple(map(int,re.findall(r'(?m)^(?:100AC|AC)\n(\d+)OB',block)))

def expect_action(block,codes):
 if action_codes(block) != tuple(codes):
  raise Hold('HOLD_NATIVE_RESPONSE_ACTION_UNEXPECTED')

def inject_guard(block,object_text):
 # Guard newly queued attacks only. All legacy trigger/response bytes retained.
 # OR(5) !InParty(Me), !Class(FIGHTER), InPartySlot(Me,0),
 # !IsWeaponRanged(Me), !Range(same target,6).
 text='TR\n16521 5 0 0 0 "" "" OB\n'+OBJ_PLAIN+'TR\n'
 text+=tr(16451,0,True,OBJ_PLAIN)  # !InParty(Myself)
 text+=tr(16396,2,True)  # !Class(Myself,FIGHTER)
 text+=tr(16528,0,False) # Player1 always retains prior script action behavior
 text+=tr(16614,0,True) # !IsWeaponRanged(Myself)
 text+=tr(16408,6,True,object_text) # !Range(target,6)
 start='\nCO\nRS\n'
 if block.count(start)!=1:raise Hold('HOLD_NATIVE_NO_UNIQUE_GUARD_INSERTION')
 return block.replace(start,'\n'+text+'CO\nRS\n',1)

def mod_range(b, old, new):
 if b.count(old)!=1: raise Hold('HOLD_NATIVE_RANGE_NOT_EXACTLY_ONCE')
 return b.replace(old,new,1)

def mod_dplayer(bs):
 if len(bs)!=3:raise Hold('HOLD_DPLAYER_PARENT_BLOCK_COUNT')
 next=[]
 for i in range(2):
  b=bs[i]
  expect_action(b,[105])
  if 'TR\n16521 5 0 0 0 "" "" OB\n' not in b or 'LOCALSBGX38_GUARD' not in b:
   raise Hold('HOLD_DPLAYER_V6_CLOSE_GUARD_ABSENT')
  hero='CO\n'+tr(16528,0,False)+b[len('CO\n'):]
  # Global() includes a literal name; match exact installed native record.
  src='TR\n16399 1 1 0 0 "LOCALSBGX38_GUARD" "" OB\n'+OBJ_PLAIN+'TR\n'
  if b.count(src)!=1:raise Hold('HOLD_DPLAYER_F_GATE_NOT_UNIQUE')
  npc=('CO\n'+tr(16528,0,True)+b[len('CO\n'):])
  npc=npc.replace(src,'',1).replace(
      'TR\n16521 5 0 0 0 "" "" OB\n',
      'TR\n16521 4 0 0 0 "" "" OB\n',1)
  # Both branches preserve exact action105, only differ on hero slot and F rule.
  expect_action(hero,[105]);expect_action(npc,[105]);next.extend([hero,npc])
 next.append(bs[2]);expect_action(bs[2],[472]);return next

def mod_class(bs):
 if len(bs)!=1167:raise Hold('HOLD_CLASS_BASELINE_BLOCK_COUNT')
 out=list(bs)
 # Block 4: leave Khalid-specific R29 proof as-is; general fallback works anyway.
 expect_action(bs[3],[92])
 # First general close handoff: no invented weapon slot or actor-specific resref.
 expect_action(bs[4],[149]);b=bs[4]
 b=mod_range(b,'TR\n16408 4 0 0 0 "" "" OB\n'+OBJ_NEAREST,
               'TR\n16408 6 0 0 0 "" "" OB\n'+OBJ_NEAREST)
 f='TR\n16399 1 0 0 0 "LOCALSBGX38_GUARD" "" OB\n'+OBJ_PLAIN+'TR\n'
 if b.count(f)!=1:raise Hold('HOLD_CLASS_MELEE_F_GATE_UNEXPECTED')
 # Make defensive choice independent of F (only eligible party nonhero pure fighter,
 # idle, not healing/panicking/helpless and selected ranged, as already gated).
 b=b.replace(f,'',1)
 out[4]=b
 # Current class block7 can start new full ranged round at 4-6;
 # harmonize threat exclusion to 6. F on/off unchanged in attack branch.
 expect_action(bs[6],[105]);out[6]=mod_range(
  bs[6],'TR\n16408 4 1 0 0 "" "" OB\n'+OBJ_NEAREST,
        'TR\n16408 6 1 0 0 "" "" OB\n'+OBJ_NEAREST)
 # BGXP2 role 3/4 fallback 105; EPS/SCS selected branch 105.
 # These cannot issue NEW bow attacks at close for companions pure fighter.
 for n,target in [(1082,OBJ_LAST_SEEN),(1095,OBJ_LAST_SEEN),
                  (1164,OBJ_NEAREST),(1166,OBJ_NEAREST)]:
  b=bs[n-1]
  if 105 not in action_codes(b):raise Hold('HOLD_CLASS_EXPECTED_ATTACK105_ABSENT')
  out[n-1]=inject_guard(b,target)
 # Leave 6 complex BGXP2 role-based AttackReevaluate overrides 1053-1058
 # unchanged: they target party slot 21-26 with special 4-action prelude;
 # reinterpreting them as solo ranged commands would be unsafe.
 for n in range(1053,1059):
  if 134 not in action_codes(bs[n-1]):raise Hold('HOLD_CLASS_ROLE_ACTION_DRIFT')
  assert out[n-1]==bs[n-1]
 expect_action(bs[-1],[472]);assert out[-1]==bs[-1]
 return out

def mod_wtasight(bs):
 if len(bs)!=6:raise Hold('HOLD_WTASIGHT_6_EXPECTED')
 out=list(bs)
 expect_action(bs[3],[134]);expect_action(bs[4],[3])
 out[3]=inject_guard(bs[3],OBJ_NEAREST)
 out[4]=inject_guard(bs[4],OBJ_LAST_ATTACKER)
 return out

TRANSFORMS={"DPLAYER.BCS":mod_dplayer,"BDDEFAI.BCS":mod_class,"WTASIGHT.BCS":mod_wtasight}
EXPECTED_MODIFIED={"DPLAYER.BCS":[1,2],"BDDEFAI.BCS":[5,7,1082,1095,1164,1166],"WTASIGHT.BCS":[4,5]}

def preview(blobs):
 result={"schema":"BGXAI_CLOSE_RANGE_COORDINATED_NATIVE_PREVIEW_RO_V1",
         "status":"SOURCE_ONLY_NOT_DEPLOYABLE",
         "nativeCompilerExecuted":False,"gameModified":False,
         "ordersSent":0,"newActionOpcodeAdded":False,
         "player1ActionChanges":False,
         "attackRoundInterrupted":False,
         "noAutomaticRollback":True,
         "manualEpsActionOriginNotProven":True,"midRoundSelectionAuthorized":False,
         "note":"Native WeiDU compile and action-origin runtime safety pending; no installable candidate produced.",
         "scripts":{}}
 for name,(size,sha,nblocks) in SOURCE_FILES.items():
  b=blobs[name]
  if len(b)!=size or hash_(b)!=sha:raise Hold('HOLD_EXACT_USER_BCS_SHA_OR_LENGTH_'+name)
  initial=blocklist(b)
  if len(initial)!=nblocks or rebuild(initial)!=b:raise Hold('HOLD_BCS_CANONICAL_ROUNDTRIP_'+name)
  target=TRANSFORMS[name](initial)
  changed=[i+1 for i,(x,y) in enumerate(zip(initial,target)) if x!=y] if len(initial)==len(target) else EXPECTED_MODIFIED[name]
  if changed!=EXPECTED_MODIFIED[name]:raise Hold('HOLD_NATIVE_UNEXPECTED_MODIFIED_BLOCKS_'+name)
  if name!='DPLAYER.BCS' and any(action_codes(x)!=action_codes(y) for x,y in zip(initial,target)):
   raise Hold('HOLD_NATIVE_SCRIPT_ACTION_DRIFT_'+name)
  if name=='DPLAYER.BCS' and [action_codes(x) for x in target]!=[(105,),(105,),(105,),(105,),(472,)]:
   raise Hold('HOLD_DPLAYER_ACTION_SEQUENCE_DRIFT')
  candidate=rebuild(target)
  if len(blocklist(candidate))!=len(target):raise Hold('HOLD_NATIVE_REBUILD_FAILED')
  # This is a SHA preview only; bytes never written to installation / sandbox.
  result['scripts'][name]={"originalBytes":len(b),"originalSha256":sha,
     "originalBlocks":len(initial),"candidateBlocks":len(target),
     "modifiedOriginalBlocks":changed,"candidateBytes":len(candidate),
     "candidateSha256PreviewOnly":hash_(candidate),
     "unmodifiedOriginalBlocksByteIdentical":True,
     "nativeSemanticCompileValidated":False}
 return result

def main():
 parser=argparse.ArgumentParser(description=__doc__)
 parser.add_argument('--uploads-dir',type=Path,required=True,
                     help='read only dir containing 3 exact BCS from this session')
 args=parser.parse_args()
 try:
  blobs={x:(args.uploads_dir/x).read_bytes() for x in SOURCE_FILES}
  r=preview(blobs)
 except (Hold,OSError,UnicodeError,AssertionError) as e:
  r={"status":"HOLD_SOURCE_ONLY_NO_GAME_CHANGE", "reason":str(e).split(':')[0],
     "ordersSent":0,"gameModified":False,"nativeCompilerExecuted":False}
  print(json.dumps(r,indent=2));return 3
 print(json.dumps(r,ensure_ascii=False,indent=2));return 0
if __name__=='__main__':raise SystemExit(main())
