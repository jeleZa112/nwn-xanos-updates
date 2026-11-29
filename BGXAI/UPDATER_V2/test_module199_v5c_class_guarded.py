"""BGXAI module199 fail-closed source/packaging tests, NEVER modify EET."""
import importlib.util
import json
from pathlib import Path
import tempfile
import unittest
from unittest import mock

FILE=Path(__file__).with_name('BGXAI_MODULE199_V5C_CLASS_GUARDED.py')
spec=importlib.util.spec_from_file_location('bgxai_199',FILE)
m=importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)
ROOT='~BGXV5A/SETUP-BGXV5A.TP2~ #0 #0 ~ru_RU~'
PREV='~BGXV5B/SETUP-BGXV5B.TP2~ #0 #0 ~ru_RU~'
NEXT='~BGXV5C/SETUP-BGXV5C.TP2~ #0 #0 ~ru_RU~'
H_PREV=['~BGXOLD/SETUP-BGXOLD.TP2~ #0 #0']*167+[ROOT,PREV]
H_NEXT=H_PREV+[NEXT]
P_PREV={'schema':'BGXAI_V5B_UNIVERSAL_IDLE_LAST169_GUARDED_V1',
 'status':'V5B_UNIVERSAL_IDLE_INSTALLED_AWAITING_GAMEPLAY',
 'installed':True,'userApproved':True,'baseWeiDUCount':168,
 'newWeiDUComponent':169,'previousComponentPreserved':True,
 'originalR49Preserved':True,'DPLAYERUnchanged':True,
 'installedLuaSha256':m.OLD_SHA}
P_NEXT={'schema':m.SCHEMA,
 'status':'V5C_CLASS_ROUTE_INSTALLED_AWAITING_GAMEPLAY',
 'installed':True,'userApproved':True,'baseWeiDUCount':169,
 'newWeiDUComponent':170,'previousLuaSha256':m.OLD_SHA,
 'installedLuaSha256':m.NEW_SHA,'previousComponentPreserved':True,
 'classRoutingAppended':True,'postClassBcsSha256':'f'*64}
def read(p,required=True):
 name=str(p).replace('\\','/')
 if name.endswith(m.PROOF_PREV):return json.dumps(P_PREV).encode()
 if name.endswith(m.PROOF):return json.dumps(P_NEXT).encode()
 raise AssertionError('Unmocked read '+name)
def sha_pre(p,required=True):
 name=str(p).replace('\\','/')
 if name.endswith(m.CURRENT_LUA):return m.OLD_SHA
 if name.endswith(m.DPLAYER):return m.DPLAYER_SHA
 if name.endswith(m.BDDEFAI):return m.BDDEFAI_SHA
 raise AssertionError('Unmocked SHA '+name)
def sha_post(p,required=True):
 name=str(p).replace('\\','/')
 if name.endswith(m.CURRENT_LUA):return m.NEW_SHA
 if name.endswith(m.DPLAYER):return m.DPLAYER_SHA
 if name.endswith(m.BDDEFAI):return P_NEXT['postClassBcsSha256']
 raise AssertionError('Unmocked SHA '+name)
class Guarded199(unittest.TestCase):
 def test_source_pins_actual_v5c_source(self):
  b=m.source()
  self.assertEqual((len(b),m.digest(b)),(36935,'74954857a9ea1077ed64af438094d9b7111bb2448dfe0da4f87ebdde595b495d'))
  self.assertIn(b'local function manualRearmGate(actor,id)',b)
  self.assertIn(b'EXTEND_BOTTOM' if False else b'CombatCounter(0)',b)
 def test_reuses_existing_single_universal_baf_by_sha(self):
  b=m.class_source()
  self.assertEqual((len(b),m.digest(b)),(1038,'880af3f9bac07f84b4151fa89b53fa8fc1129cbfccc5949ee5fb2b945f37038a'))
  self.assertNotIn(b'InPartySlot(Myself,0)',b)
  self.assertEqual(b.count(b'RESPONSE #100'),1)
 def test_tp2_extends_only_shared_class_script_bottom(self):
  self.assertEqual(m.TP2_TEXT.count('COPY '),1)
  self.assertEqual(m.TP2_TEXT.count('EXTEND_BOTTOM '),1)
  self.assertIn('EXTEND_BOTTOM ~BDDEFAI.BCS~ ~BGXV5C/staged/CLASS_IDLE.baf~',m.TP2_TEXT)
  self.assertNotIn('EXTEND_TOP',m.TP2_TEXT)
  self.assertNotIn('DPLAYER.BCS',m.TP2_TEXT)
  self.assertNotIn('IMOEN',m.TP2_TEXT)
 def test_last_169_170_chain(self):
  self.assertTrue(m.LAST_ROOT.match(ROOT))
  self.assertTrue(m.LAST_PREV.match(PREV))
  self.assertTrue(m.LAST_NEXT.match(NEXT))
  self.assertFalse(m.LAST_NEXT.match(PREV))
 def test_exact_parent_v5b_proof_no_game_modify(self):
  with mock.patch.object(m,'history',return_value=H_PREV),mock.patch.object(m,'read',side_effect=read),mock.patch.object(m,'sha',side_effect=sha_pre):
   self.assertEqual(m.predecessor(Path('/game'))['count'],169)
 def test_wrong_parent_or_extra_component_fails_closed(self):
  for h in (H_PREV[:-1],H_PREV[:-2]+[PREV,ROOT],H_NEXT):
   with mock.patch.object(m,'history',return_value=h):
    with self.assertRaisesRegex(m.Hold,'HOLD_V5C_REQUIRES_EXACT_V5B_LAST169'):
     m.predecessor(Path('/game'))
 def test_wrong_prior_game_lua_or_class_resource_fails(self):
  def wrong_sha(p,required=True):
   if str(p).endswith(m.BDDEFAI):return '0'*64
   return sha_pre(p,required)
  with mock.patch.object(m,'history',return_value=H_PREV),mock.patch.object(m,'read',side_effect=read),mock.patch.object(m,'sha',side_effect=wrong_sha):
   with self.assertRaisesRegex(m.Hold,'HOLD_V5C_V5B_PROOF_OR_GAME_RESOURCES_DRIFT'):
    m.predecessor(Path('/game'))
 def test_previous_proof_tamper_halts(self):
  def bad(p,required=True):
   if str(p).endswith(m.PROOF_PREV):
    x=dict(P_PREV);x['baseWeiDUCount']=167
    return json.dumps(x).encode()
   return read(p,required)
  with mock.patch.object(m,'history',return_value=H_PREV),mock.patch.object(m,'read',side_effect=bad),mock.patch.object(m,'sha',side_effect=sha_pre):
   with self.assertRaises(m.Hold):m.predecessor(Path('/game'))
 def test_installed_enforces_both_native_resource_hashes(self):
  with mock.patch.object(m,'history',return_value=H_NEXT),mock.patch.object(m,'read',side_effect=read),mock.patch.object(m,'sha',side_effect=sha_post):
   self.assertEqual(m.installed(Path('/game'))['newWeiDUComponent'],170)
 def test_installed_rejects_missing_native_class_proof(self):
  def corrupt(p,required=True):
   if str(p).endswith(m.PROOF):
    x=dict(P_NEXT);x['postClassBcsSha256']=m.BDDEFAI_SHA
    return json.dumps(x).encode()
   return read(p,required)
  with mock.patch.object(m,'history',return_value=H_NEXT),mock.patch.object(m,'read',side_effect=corrupt),mock.patch.object(m,'sha',side_effect=sha_post):
   with self.assertRaises(m.Hold):m.installed(Path('/game'))
 def test_installed_rejects_actual_class_bytes_drift(self):
  def wrong_sha(p,required=True):
   if str(p).endswith(m.BDDEFAI):return m.BDDEFAI_SHA
   return sha_post(p,required)
  with mock.patch.object(m,'history',return_value=H_NEXT),mock.patch.object(m,'read',side_effect=read),mock.patch.object(m,'sha',side_effect=wrong_sha):
   with self.assertRaises(m.Hold):m.installed(Path('/game'))
 def test_bad_confirmation_has_no_native_game_contact(self):
  with mock.patch.object(m,'protect',side_effect=AssertionError('game contact')) as check:
   for fn in (m.install,m.undo):
    with self.assertRaises(m.Hold):fn(Path('/game'),'NOT_APPROVED')
   self.assertEqual(check.call_count,0)
 def test_source_and_class_baf_drift_are_denied(self):
  for attr,method in (('SRC',m.source),('BAF_SRC',m.class_source)):
   with tempfile.TemporaryDirectory() as root:
    path=Path(root)/'changed.txt'
    path.write_bytes(b'corrupted')
    with mock.patch.object(m,attr,path):
     with self.assertRaises(m.Hold):method()
 def test_readonly_status_has_no_install_side_effect(self):
  with mock.patch.object(m,'protect'),mock.patch.object(m,'history',return_value=H_PREV),mock.patch.object(m,'predecessor',return_value={'count':169}):
   r=m.status(Path('/game'))
   self.assertFalse(r['gameModified'])
   self.assertFalse(r['installed'])
   self.assertEqual(r['status'],'V5C_CLASS_ROUTE_READY_GUARDED_NOT_INSTALLED')
if __name__=='__main__':
 unittest.main(verbosity=2)
