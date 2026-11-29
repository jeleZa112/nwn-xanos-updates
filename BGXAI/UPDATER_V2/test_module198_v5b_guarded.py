"""BGXAI guarded #198: exact prior user WeiDU168 proof, no mutation in CI."""
from __future__ import annotations
import importlib.util
import json
from pathlib import Path
import tempfile
import unittest
from unittest import mock

P=Path(__file__).resolve().with_name("BGXAI_MODULE198_V5B_UNIVERSAL_IDLE_GUARDED.py")
spec=importlib.util.spec_from_file_location("BGXAI_V5B_INSTALLER",P)
m=importlib.util.module_from_spec(spec); assert spec.loader
spec.loader.exec_module(m)

ROOT='~BGXV4Z/SETUP-BGXV4Z.TP2~ #0 #0 ~en_US~'
PREV='~BGXV5A/SETUP-BGXV5A.TP2~ #0 #0 ~en_US~'
NEXT='~BGXV5B/SETUP-BGXV5B.TP2~ #0 #0 ~en_US~'
HISTORY_PREV=['~BGXOLD/SETUP-BGXOLD.TP2~ #0 #0']*166+[ROOT,PREV]
HISTORY_NEXT=HISTORY_PREV+[NEXT]
PREV_PROOF={'schema':'BGXAI_V5A_KIT_MANUAL_LAST168_GUARDED_V1',
 'status':'V5A_KIT_MANUAL_INSTALLED_AWAITING_GAMEPLAY',
 'installed':True,'userApproved':True,'baseWeiDUCount':167,
 'newWeiDUComponent':168,'previousComponentPreserved':True,
 'originalR49Preserved':True,'DPLAYERUnchanged':True,
 'installedLuaSha256':m.OLD_SHA}
INST_PROOF={'schema':m.SCHEMA,
 'status':'V5B_UNIVERSAL_IDLE_INSTALLED_AWAITING_GAMEPLAY',
 'installed':True,'userApproved':True,'baseWeiDUCount':168,
 'newWeiDUComponent':169,'previousLuaSha256':m.OLD_SHA,
 'installedLuaSha256':m.NEW_SHA,'previousComponentPreserved':True}
SHA={m.CURRENT_LUA:m.OLD_SHA,m.DPLAYER:m.DPLAYER_SHA,m.BDDEFAI:m.BDDEFAI_SHA}

def file_data(p):
 name=p.as_posix()
 if name.endswith(m.PROOF_PREV):return json.dumps(PREV_PROOF).encode()
 if name.endswith(m.PROOF):return json.dumps(INST_PROOF).encode()
 raise AssertionError('unexpected fake proof '+name)

def hash_file(p,required=True):
 name=p.as_posix()
 for k,v in SHA.items():
  if name.endswith(k):return v
 raise AssertionError('unexpected fake SHA '+name)

class Guarded198(unittest.TestCase):
 def test_actual_source_pins_immutable(self):
  b=m.source()
  self.assertEqual(len(b),m.NEW_BYTES)
  self.assertEqual(m.digest(b),m.NEW_SHA)
  self.assertEqual(m.OLD_SHA,'8406e59218d5021eb007cf2da081e42e3f41d47edd16d622d276eb0d159ecea6')
  self.assertEqual(m.NEW_SHA,'cbad8d26ca639b8ea523e2ee27c7de8c1c7fc0f1dcc6a19c525f765235b882df')
  self.assertEqual(m.INSTALL,'INSTALL_BGXAI_V5B_NATIVE_LAST169')
  self.assertEqual(m.OPEN,'INSTALL_BGXAI_V5B_UNIVERSAL_IDLE_GUARDED')
 def test_tp2_only_replaces_lua(self):
  self.assertEqual(m.TP2_TEXT.count('COPY '),1)
  self.assertIn('COPY ~BGXV5B/staged/M_BGXAW.lua~ ~override/M_BGXAW.lua~',m.TP2_TEXT)
  for bad in ('DPLAYER.BCS','BDDEFAI.BCS','EXTEND_TOP','ACTION_IF','AT_NOW'):
   self.assertNotIn(bad,m.TP2_TEXT)
 def test_three_component_last_only_regex(self):
  self.assertTrue(m.LAST_ROOT.match(ROOT))
  self.assertTrue(m.LAST_PREV.match(PREV))
  self.assertTrue(m.LAST_NEXT.match(NEXT))
  self.assertFalse(m.LAST_NEXT.match(PREV))
  self.assertFalse(m.LAST_PREV.match(ROOT))
  self.assertFalse(m.LAST_ROOT.match(NEXT))
 def test_prev_requires_exact_v5a_168(self):
  with mock.patch.object(m,'history',return_value=HISTORY_PREV),mock.patch.object(m,'read',side_effect=file_data),mock.patch.object(m,'sha',side_effect=hash_file):
   p=m.predecessor(Path('/game'))
   self.assertEqual((p['count'],p['sha'],p['last']),(168,m.OLD_SHA,PREV))
 def test_prev_rejects_missing_wrong_or_extra(self):
  for h in (HISTORY_PREV[:-1],HISTORY_PREV[:-2]+[PREV,ROOT],HISTORY_NEXT):
   with mock.patch.object(m,'history',return_value=h):
    with self.assertRaisesRegex(m.Hold,'HOLD_V5B_REQUIRES_EXACT_V5A_LAST168'):
     m.predecessor(Path('/game'))
 def test_prev_rejects_proof_tampering(self):
  bad=dict(PREV_PROOF)
  bad['newWeiDUComponent']=167
  def proof_tampered(p):
   if p.as_posix().endswith(m.PROOF_PREV):return json.dumps(bad).encode()
   return file_data(p)
  with mock.patch.object(m,'history',return_value=HISTORY_PREV),mock.patch.object(m,'read',side_effect=proof_tampered),mock.patch.object(m,'sha',side_effect=hash_file):
   with self.assertRaises(m.Hold):m.predecessor(Path('/game'))
 def test_prev_rejects_dplayer_eps_drift(self):
  def bad_sha(p,required=True):
   if p.as_posix().endswith(m.BDDEFAI):return '0'*64
   return hash_file(p,required)
  with mock.patch.object(m,'history',return_value=HISTORY_PREV),mock.patch.object(m,'read',side_effect=file_data),mock.patch.object(m,'sha',side_effect=bad_sha):
   with self.assertRaises(m.Hold):m.predecessor(Path('/game'))
 def test_installed_requires_parent_and_169(self):
  SHA[m.CURRENT_LUA]=m.NEW_SHA
  try:
   with mock.patch.object(m,'history',return_value=HISTORY_NEXT),mock.patch.object(m,'read',side_effect=file_data),mock.patch.object(m,'sha',side_effect=hash_file):
    self.assertEqual(m.installed(Path('/game'))['newWeiDUComponent'],169)
  finally:SHA[m.CURRENT_LUA]=m.OLD_SHA
 def test_installed_rejects_original_last168(self):
  with mock.patch.object(m,'history',return_value=HISTORY_PREV):
   with self.assertRaisesRegex(m.Hold,'HOLD_V5B_NOT_EXACT_LAST169_AFTER_V5A'):
    m.installed(Path('/game'))
 def test_invalid_confirmation_never_checks_game(self):
  with mock.patch.object(m,'protect',side_effect=AssertionError('GAME ACCESSED')):
   for action in (m.install,m.undo):
    with self.assertRaises(m.Hold):action(Path('/game'),'invalid')
 def test_tampered_lua_refused(self):
  with tempfile.TemporaryDirectory() as td:
   f=Path(td)/'M_BGXAW_V5B.lua'
   f.write_bytes(m.source()+b'\n-- corrupted')
   with mock.patch.object(m,'SRC',f):
    with self.assertRaises(m.Hold):m.source()
 def test_read_only_status_requires_predecessor(self):
  with mock.patch.object(m,'protect'),mock.patch.object(m,'history',return_value=HISTORY_PREV),mock.patch.object(m,'predecessor',return_value={'count':168}):
   o=m.status(Path('/game'))
   self.assertFalse(o['gameModified'])
   self.assertEqual(o['status'],'V5B_READY_GUARDED_NOT_INSTALLED')

if __name__=='__main__':
 unittest.main(verbosity=2)
