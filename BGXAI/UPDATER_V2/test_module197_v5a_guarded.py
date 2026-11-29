"""BGXAI 197: test EXACT guarded source and evidence gates, never mutate EET."""
from __future__ import annotations
import importlib.util
import json
import pathlib
import tempfile
import unittest
from unittest import mock

P=pathlib.Path(__file__).resolve().with_name("BGXAI_MODULE197_V5A_KIT_MANUAL_GUARDED.py")
spec=importlib.util.spec_from_file_location("BGXAI_V5A_INSTALLER",P)
m=importlib.util.module_from_spec(spec)
assert spec.loader
spec.loader.exec_module(m)

PREV='~BGXV4Z/SETUP-BGXV4Z.TP2~ #0 #0 ~en_US~'
NEXT='~BGXV5A/SETUP-BGXV5A.TP2~ #0 #0 ~en_US~'
HISTORY_PREV=['~BGXOLD/SETUP-BGXOLD.TP2~ #0 #0']*166+[PREV]
HISTORY_NEXT=HISTORY_PREV+[NEXT]
PREV_PROOF={
 'schema':'BGXAI_V4Z_ACTOR_FIRST_DIRECT_LAST167_GUARDED_V1',
 'status':'V4Z_ACTOR_FIRST_INSTALLED_AWAITING_GAMEPLAY',
 'installed':True,'userApproved':True,'previousComponentPreserved':True,
 'originalR49Preserved':True,'DPLAYERUnchanged':True,'installedLuaSha256':m.OLD_SHA
}
INST_PROOF={
 'schema':m.SCHEMA,'status':'V5A_KIT_MANUAL_INSTALLED_AWAITING_GAMEPLAY',
 'installed':True,'userApproved':True,'baseWeiDUCount':167,
 'newWeiDUComponent':168,'previousLuaSha256':m.OLD_SHA,
 'installedLuaSha256':m.NEW_SHA,'previousComponentPreserved':True
}
SHAS={m.CURRENT_LUA:m.OLD_SHA,m.DPLAYER:m.DPLAYER_SHA,m.BDDEFAI:m.BDDEFAI_SHA}

def supplied_file(p):
 name=p.as_posix()
 if name.endswith(m.PROOF_PREV):return json.dumps(PREV_PROOF).encode()
 if name.endswith(m.PROOF):return json.dumps(INST_PROOF).encode()
 raise AssertionError('unexpected read '+name)

def pinned_hash(p,required=True):
 n=p.as_posix()
 for path,hash in SHAS.items():
  if n.endswith(path):return hash
 raise AssertionError('unexpected SHA '+n)

class Guarded197(unittest.TestCase):
 def test_real_sha_source_and_token(self):
  src=m.source()
  self.assertEqual(len(src),m.NEW_BYTES)
  self.assertEqual(m.digest(src),m.NEW_SHA)
  self.assertEqual(m.OLD_SHA,'3daee73d7fa2ccc5049da78aa71120bc11890613731c62d8cba6fc48b577b3d1')
  self.assertEqual(m.NEW_SHA,'8406e59218d5021eb007cf2da081e42e3f41d47edd16d622d276eb0d159ecea6')
  self.assertEqual(m.INSTALL,'INSTALL_BGXAI_V5A_KIT_NATIVE_LAST168')
  self.assertEqual(m.OPEN,'INSTALL_BGXAI_V5A_KIT_MANUAL_GUARDED')
 def test_safe_tp2_changes_only_one_lua(self):
  tp=m.TP2_TEXT
  self.assertEqual(tp.count('COPY '),1)
  self.assertIn('COPY ~BGXV5A/staged/M_BGXAW.lua~ ~override/M_BGXAW.lua~',tp)
  for bad in ('DPLAYER.BCS','BDDEFAI.BCS','EXTEND_TOP','ACTION_IF','AT_NOW'):
   self.assertNotIn(bad,tp)
  self.assertNotIn('MANUAL_BACKPACK_REARM',m.source().decode('ascii'))
 def test_last_only_regex(self):
  self.assertTrue(m.LAST_PREV.match(PREV))
  self.assertTrue(m.LAST_NEXT.match(NEXT))
  self.assertFalse(m.LAST_NEXT.match(PREV))
  self.assertFalse(m.LAST_PREV.match(NEXT))
 def test_predecessor_valid_v4z_user_count(self):
  with mock.patch.object(m,'history',return_value=HISTORY_PREV), mock.patch.object(m,'read',side_effect=supplied_file),mock.patch.object(m,'sha',side_effect=pinned_hash):
   proof=m.predecessor(pathlib.Path('/game'))
   self.assertEqual((proof['count'],proof['sha'],proof['last']),(167,m.OLD_SHA,PREV))
 def test_predecessor_rejects_old_or_extra_weidu(self):
  with mock.patch.object(m,'history',return_value=HISTORY_PREV[:-1]):
   with self.assertRaisesRegex(m.Hold,'HOLD_V5A_REQUIRES_V4Z_EXACT_LAST167'):
    m.predecessor(pathlib.Path('/game'))
  with mock.patch.object(m,'history',return_value=HISTORY_NEXT):
   with self.assertRaises(m.Hold):m.predecessor(pathlib.Path('/game'))
 def test_predecessor_rejects_baseline_sha_drift(self):
  def bad_sha(p,required=True):
   v=pinned_hash(p,required)
   return '0'*64 if p.as_posix().endswith(m.DPLAYER) else v
  with mock.patch.object(m,'history',return_value=HISTORY_PREV),mock.patch.object(m,'read',side_effect=supplied_file),mock.patch.object(m,'sha',side_effect=bad_sha):
   with self.assertRaisesRegex(m.Hold,'HOLD_V5A_PREDECESSOR_PROOF_OR_SHA_DRIFT'):
    m.predecessor(pathlib.Path('/game'))
 def test_installed_is_last168_and_v4z_parent(self):
  SHAS[m.CURRENT_LUA]=m.NEW_SHA
  try:
   with mock.patch.object(m,'history',return_value=HISTORY_NEXT),mock.patch.object(m,'read',side_effect=supplied_file),mock.patch.object(m,'sha',side_effect=pinned_hash):
    self.assertEqual(m.installed(pathlib.Path('/game'))['newWeiDUComponent'],168)
  finally:SHAS[m.CURRENT_LUA]=m.OLD_SHA
 def test_installed_rejects_wrong_last(self):
  with mock.patch.object(m,'history',return_value=HISTORY_PREV):
   with self.assertRaisesRegex(m.Hold,'HOLD_V5A_NOT_LAST168_AFTER_V4Z'):
    m.installed(pathlib.Path('/game'))
 def test_bad_tokens_precede_any_protect_or_write(self):
  with mock.patch.object(m,'protect',side_effect=AssertionError('GAME ACCESSED')):
   for action,t in ((m.install,'bad'),(m.undo,'bad')):
    with self.assertRaises(m.Hold):action(pathlib.Path('/game'),t)
 def test_tampered_native_lua_hold(self):
  with tempfile.TemporaryDirectory() as td:
   f=pathlib.Path(td)/'M_BGXAW_V5A.lua'
   f.write_bytes(m.source()+b'\n-- injected')
   with mock.patch.object(m,'SRC',f):
    with self.assertRaises(m.Hold):m.source()
 def test_status_requires_exact_predecessor_without_writes(self):
  with mock.patch.object(m,'protect'),mock.patch.object(m,'history',return_value=HISTORY_PREV),mock.patch.object(m,'predecessor',return_value={'count':167}):
   r=m.status(pathlib.Path('/game'))
   self.assertFalse(r['gameModified'])
   self.assertEqual(r['status'],'V5A_READY_GUARDED_NOT_INSTALLED')

if __name__=='__main__':
 unittest.main(verbosity=2)
