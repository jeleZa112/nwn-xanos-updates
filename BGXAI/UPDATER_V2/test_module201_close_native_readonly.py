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
   base=Path(d);src=base/'source';out=base/'output';src.mkdir();out.mkdir()
   (src/'CHECK.bcs').write_bytes(b'SC')
   with mock.patch.object(m.subprocess,'run',return_value=types.SimpleNamespace(returncode=1,stdout='ERROR: broken',stderr='')):
    with self.assertRaisesRegex(m.Hold,'HOLD_201_NATIVE_WEIDU_DECOMPILE_FAIL'):
     m.weidu_io(base/'weidu.exe',base,base,src/'CHECK.bcs',out/'CHECK.baf','DECOMPILE')
 def test_native_weidu_missing_output_hold(self):
  with tempfile.TemporaryDirectory() as d:
   base=Path(d);src=base/'source';out=base/'output';src.mkdir();out.mkdir()
   (src/'CHECK.bcs').write_bytes(b'SC')
   with mock.patch.object(m.subprocess,'run',return_value=types.SimpleNamespace(returncode=0,stdout='',stderr='')):
    with self.assertRaisesRegex(m.Hold,'HOLD_201_NATIVE_DECOMPILE_OUTPUT_ABSENT'):
     m.weidu_io(base/'weidu.exe',base,base,src/'CHECK.bcs',out/'CHECK.baf','DECOMPILE')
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
    key=folder.name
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

 def test_weidu_explicit_locale_and_short_temp_names(self):
  with tempfile.TemporaryDirectory() as d:
   base=Path(d);src=base/'native';dst=base/'decompiled';src.mkdir();dst.mkdir()
   (src/'SOURCE.BCS').write_bytes(b'SC')
   ran=[]
   def fake_run(argv,**kw):
    ran.append((argv,kw))
    (dst/'SOURCE.baf').write_text('IF\n True()\nTHEN\n RESPONSE #100\n NoAction()\nEND\n')
    return types.SimpleNamespace(returncode=0,stdout='OK',stderr='')
   with mock.patch.object(m.subprocess,'run',side_effect=fake_run):
    m.weidu_io(base/'weidu.exe',base,base,src/'SOURCE.BCS',dst/'SOURCE.baf','DECOMPILE')
   self.assertEqual(len(ran),1)
   argv,kwargs=ran[0]
   self.assertIn('--noautoupdate',argv)
   self.assertIn('--no-exit-pause',argv)
   self.assertEqual(argv[argv.index('--use-lang')+1],'ru_ru')
   self.assertEqual(argv[argv.index('--out')+1],str(dst))
   self.assertNotIn(str(dst/'SOURCE.baf'),argv)
   self.assertTrue(kwargs['cwd']==base)
 def test_weidu_invalid_too_long_stem_blocked_without_run(self):
  with tempfile.TemporaryDirectory() as d:
   base=Path(d);src=base/'native';dst=base/'decompiled';src.mkdir();dst.mkdir()
   with mock.patch.object(m.subprocess,'run',side_effect=AssertionError('must not run')) as native:
    with self.assertRaisesRegex(m.Hold,'HOLD_201_INVALID_TEMP_SCRIPT_NAMES_OR_OUTPUT_DIRECTORY'):
     m.weidu_io(base/'weidu.exe',base,base,src/'candidate_BDDEFAI.BCS',dst/'candidate_BDDEFAI.baf','DECOMPILE')
    native.assert_not_called()
 def test_missing_output_exposes_bounded_native_diagnostic(self):
  with tempfile.TemporaryDirectory() as d:
   base=Path(d);src=base/'native';dst=base/'decompiled';src.mkdir();dst.mkdir()
   (src/'SOURCE.BCS').write_bytes(b'SC\nCR\n')
   with mock.patch.object(m.subprocess,'run',return_value=types.SimpleNamespace(
      returncode=0,stdout='No output in target folder',stderr='')):
    with self.assertRaises(m.Hold) as result:
     m.weidu_io(base/'weidu.exe',base,base,src/'SOURCE.BCS',dst/'SOURCE.baf','DECOMPILE')
   hold=result.exception
   self.assertEqual(str(hold),'HOLD_201_NATIVE_DECOMPILE_OUTPUT_ABSENT')
   self.assertEqual(hold.diagnostic['expectedOutputName'],'SOURCE.baf')
   self.assertEqual(hold.diagnostic['outputDirectory'],'decompiled')
   self.assertIn('No output',hold.diagnostic['weiduOutputTail'])
   self.assertEqual(hold.diagnostic['tempScriptFiles'],['native/SOURCE.BCS'])
 def test_real_three_scripts_preview_against_new_temp_layout(self):
  if not all((ROOT/name).exists() for name in m.EXPECTED_CANDIDATES):
   self.skipTest('Private native BCS unavailable in GitHub CI')
  source=m.source_module()
  seen=[]
  def fake_io(exe,game,folder,s,t,stage):
   self.assertLessEqual(len(s.stem),8)
   self.assertLessEqual(len(t.stem),8)
   self.assertTrue(folder.name in ('BDDEFAI','DPLAYER','WTASIGHT'))
   self.assertTrue(folder in s.parents and folder in t.parents)
   self.assertNotEqual(s.parent,t.parent)
   seen.append((folder.name,stage))
   if stage=='DECOMPILE':
    self.cache=s.read_bytes()
    t.write_text('IF\n True()\nTHEN\n RESPONSE #100\n NoAction()\nEND\n')
   else:t.write_bytes(self.cache)
  with tempfile.TemporaryDirectory() as d:
   game=Path(d);(game/'override').mkdir()
   blobs={name:(ROOT/name).read_bytes() for name in m.EXPECTED_CANDIDATES}
   snap={}
   for name,b in blobs.items():
    (game/'override'/name).write_bytes(b)
    snap['override/'+name]=sha(b)
   exe=game/'weidu.exe';exe.write_bytes(b'fake_weidu_executable')
   with mock.patch.object(m,'WEIDU_SHA',sha(exe.read_bytes())),mock.patch.object(m,'weidu_io',side_effect=fake_io):
    m.native_preview(game,source,blobs,exe,snap)
   for name,b in blobs.items():self.assertEqual((game/'override'/name).read_bytes(),b)
  self.assertEqual(len(seen),6)
  self.assertEqual(set(n for n,_ in seen),set(n.rsplit('.',1)[0] for n in m.EXPECTED_CANDIDATES))

 def test_recompile_output_is_distinct_from_native_input(self):
  with tempfile.TemporaryDirectory() as d:
   root=Path(d);(root/'in').mkdir();(root/'out').mkdir()
   (root/'in'/'CHECK.baf').write_text('IF\nTrue()\nTHEN\nRESPONSE #100\nNoAction()\nEND\n')
   calls=[]
   def native_cli(cmd,**kw):
    calls.append(cmd)
    (root/'out'/'CHECK.bcs').write_bytes(b'SC\nCR\n')
    return types.SimpleNamespace(returncode=0,stdout='OK',stderr='')
   with mock.patch.object(m.subprocess,'run',side_effect=native_cli):
    m.weidu_io(root/'weidu.exe',root,root,root/'in'/'CHECK.baf',root/'out'/'CHECK.bcs','RECOMPILE')
   self.assertEqual(len(calls),1)
   self.assertEqual(calls[0][calls[0].index('--out')+1],str(root/'out'))
   self.assertNotIn('RESULT.BCS',' '.join(calls[0]))


if __name__=='__main__':unittest.main(verbosity=2)
