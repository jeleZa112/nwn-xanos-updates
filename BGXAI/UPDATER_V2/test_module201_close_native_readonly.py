"""BGXAI 201: unit checks without altering game or native WeiDU installer."""
import importlib.util
from pathlib import Path
import hashlib
import subprocess
import tempfile
import types
import unittest
from unittest import mock

ROOT=Path(__file__).resolve().parent
p=ROOT/'BGXAI_MODULE201_CLOSE_NATIVE_READONLY.py'
spec=importlib.util.spec_from_file_location('bgxai201',p)
m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)

def sha(b):return hashlib.sha256(b).hexdigest()

class Module201(unittest.TestCase):
 def test_packaged_source_pins_to_exact_user_preview(self):
  source=m.source_module()
  self.assertEqual((m.SOURCE_SIZE,m.SOURCE_SHA),(9113,'0e89877868995ad9d5ff3bdcaff1d21a26a54f079e2f0b4b12f235388e60c294'))
  self.assertEqual(set(source.SOURCE_FILES),set(m.EXPECTED_CANDIDATES))
  self.assertEqual(source.EXPECTED_MODIFIED['BDDEFAI.BCS'],[5,7,1082,1095,1164,1166])
 def test_module_no_install_interface_or_bcs_override_writes(self):
  data=p.read_text()
  self.assertNotIn('--force-install',data)
  self.assertNotIn('--force-uninstall',data)
  self.assertNotIn('ClearActions(',data)
  self.assertNotIn('ROLLBACK_',data)
  self.assertNotIn('game/\'override',data)
  self.assertIn('TemporaryDirectory',data)
  self.assertIn('nextCombatInstallationAuthorized',data)
 def test_bad_source_drift_is_hold(self):
  with mock.patch.object(m,'SOURCE_SHA','0'*64):
   with self.assertRaisesRegex(m.Hold,'HOLD_201_PREVIEW_SOURCE_DRIFT'):
    m.source_module()
 def test_unsupported_game_blocks_before_any_read(self):
  if m.os.name=='nt':self.skipTest('Windows exact root check handled by game-path assertion')
  with mock.patch.object(m,'raw',side_effect=AssertionError('game read')) as reader:
   with self.assertRaisesRegex(m.Hold,'HOLD_201_WRONG_WINDOWS_EET'):
    m.verify_live(Path('/somewhere'))
   reader.assert_not_called()
 def test_native_weidu_failure_hold(self):
  with tempfile.TemporaryDirectory() as d:
   base=Path(d)
   with mock.patch.object(m.subprocess,'run',return_value=types.SimpleNamespace(returncode=1,stdout='ERROR: broken',stderr='')):
    with self.assertRaisesRegex(m.Hold,'HOLD_201_NATIVE_WEIDU_DECOMPILE_FAIL'):
     m.weidu_io(base/'weidu.exe',base,base,base/'a.bcs',base/'a.baf','DECOMPILE')
 def test_native_weidu_missing_output_hold(self):
  with tempfile.TemporaryDirectory() as d:
   base=Path(d)
   with mock.patch.object(m.subprocess,'run',return_value=types.SimpleNamespace(returncode=0,stdout='',stderr='')):
    with self.assertRaisesRegex(m.Hold,'HOLD_201_NATIVE_DECOMPILE_OUTPUT_ABSENT'):
     m.weidu_io(base/'weidu.exe',base,base,base/'a.bcs',base/'a.baf','DECOMPILE')
 def test_exact_uploads_in_memory_candidate_pins(self):
  if not all((ROOT/name).exists() for name in m.EXPECTED_CANDIDATES):
   self.skipTest('Private original BCS not committed to GitHub CI')
  v=m.source_module()
  for name in m.EXPECTED_CANDIDATES:
   src=(ROOT/name).read_bytes()
   candidate=v.rebuild(v.TRANSFORMS[name](v.blocklist(src)))
   self.assertEqual((len(candidate),sha(candidate)),m.EXPECTED_CANDIDATES[name][:2])
 def test_fake_temp_compiler_does_not_touch_original_bcs(self):
  if not all((ROOT/name).exists() for name in m.EXPECTED_CANDIDATES):
   self.skipTest('Private original BCS not committed to GitHub CI')
  v=m.source_module()
  with tempfile.TemporaryDirectory() as d:
   root=Path(d)
   (root/'override').mkdir()
   blob={}
   for name in m.EXPECTED_CANDIDATES:
    b=(ROOT/name).read_bytes();blob[name]=b
    (root/'override'/name).write_bytes(b)
   exe=root/'native.exe';exe.write_bytes(b'mock_native_weidu')
   snap={'override/'+name:sha(b) for name,b in blob.items()}
   produced={}
   def fake_native(exe_,game,folder,source,target,stage):
    key=source.name.split('.')[0].replace('candidate_','')
    if stage=='DECOMPILE':
     produced[key]=source.read_bytes()
     target.write_bytes(b'IF\n  True()\nTHEN\n  RESPONSE #100\n  NoAction()\nEND\n')
    else:
     target.write_bytes(produced[key])
   with mock.patch.object(m,'WEIDU_SHA',sha(exe.read_bytes())), mock.patch.object(m,'weidu_io',side_effect=fake_native):
    result=m.native_preview(root,v,blob,exe,snap)
   self.assertEqual(set(result),set(m.EXPECTED_CANDIDATES))
   for name,b in blob.items():self.assertEqual((root/'override'/name).read_bytes(),b)
 def test_main_requires_single_original_updater(self):
  with mock.patch('sys.argv',['script','--game','X:/fake']):
   self.assertEqual(m.main(),3)
 def test_native_import_does_not_start_game(self):
  with mock.patch.object(m.subprocess,'run',side_effect=AssertionError('should not run')) as run:
   m.source_module()
   run.assert_not_called()

if __name__=='__main__':unittest.main(verbosity=2)
