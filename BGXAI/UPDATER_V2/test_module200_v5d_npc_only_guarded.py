"""BGXAI module200 fail-closed onefile source tests. No game writes."""
import importlib.util
import json
from pathlib import Path
import tempfile
import unittest
from unittest import mock

FILE=Path(__file__).with_name("BGXAI_MODULE200_V5D_NPC_ONLY_GUARDED.py")
spec=importlib.util.spec_from_file_location("bgxai_200",FILE)
m=importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)
ROOT="~BGXV5B/SETUP-BGXV5B.TP2~ #0 #0 ~ru_RU~"
PREV="~BGXV5C/SETUP-BGXV5C.TP2~ #0 #0 ~ru_RU~"
NEXT="~BGXV5D/SETUP-BGXV5D.TP2~ #0 #0 ~ru_RU~"
H_PREV=["~BGXOLD/SETUP-BGXOLD.TP2~ #0 #0"]*168+[ROOT,PREV]
H_NEXT=H_PREV+[NEXT]
P_PREV={
 "schema":"BGXAI_V5C_CLASS_ROUTE_LAST170_GUARDED_V1",
 "status":"V5C_CLASS_ROUTE_INSTALLED_AWAITING_GAMEPLAY",
 "installed":True,"userApproved":True,
 "previousComponentPreserved":True,"originalR49Preserved":True,
 "classRoutingAppended":True,"DPLAYERUnchanged":True,
 "baseWeiDUCount":169,"newWeiDUComponent":170,
 "installedLuaSha256":m.OLD_SHA,"postClassBcsSha256":m.CLASS_SHA
}
P_NEXT={
 "schema":m.SCHEMA,"status":"V5D_NPC_ONLY_INSTALLED_AWAITING_GAMEPLAY",
 "installed":True,"userApproved":True,"baseWeiDUCount":170,
 "newWeiDUComponent":171,"previousLuaSha256":m.OLD_SHA,
 "installedLuaSha256":m.NEW_SHA,"previousClassRoutingPreserved":True,
 "DPLAYERUnchanged":True,"originalR49Preserved":True
}

def read(p,required=True):
 name=str(p).replace("\\","/")
 if name.endswith(m.PREV_PROOF):return json.dumps(P_PREV).encode()
 if name.endswith(m.PROOF):return json.dumps(P_NEXT).encode()
 raise AssertionError("unmocked read "+name)

def sha_pre(p,required=True):
 name=str(p).replace("\\","/")
 if name.endswith(m.CURRENT_LUA):return m.OLD_SHA
 if name.endswith(m.CLASS_BCS):return m.CLASS_SHA
 if name.endswith(m.DPLAYER):return m.DPLAYER_SHA
 raise AssertionError("unmocked SHA "+name)

def sha_post(p,required=True):
 name=str(p).replace("\\","/")
 if name.endswith(m.CURRENT_LUA):return m.NEW_SHA
 if name.endswith(m.CLASS_BCS):return m.CLASS_SHA
 if name.endswith(m.DPLAYER):return m.DPLAYER_SHA
 raise AssertionError("unmocked SHA "+name)

class Guarded200(unittest.TestCase):
 def test_v5d_source_pinned_real_bytes(self):
  b=m.source()
  self.assertEqual(len(b),37194)
  self.assertEqual(m.digest(b),"aa20b5c2e519434d4a037271a794361f1d489019fa8000faaa94e7fb5c868135")
  self.assertEqual(b.count(b"native('!InPartySlot(Myself,0)',actor)"),1)
  self.assertIn(b"BGXAI_V4ActionGate",b)
 def test_native_source_exactly_v5c_plus_protagonist_exclusion(self):
  from pathlib import Path
  old=(m.SOURCE.parent/"M_BGXAW_V5C_SOURCE_ONLY.lua").read_text()
  new=m.SOURCE.read_text()
  clean=new.replace("BGXAI V5D","BGXAI V5C").replace("BGXAI_V5D","BGXAI_V5C")
  clean=clean.replace("V5D_NPC_ONLY_SAFE_IDLE_NO_COMBAT_SWITCH",
                      "V5C_SOURCE_ONLY_REARM_AND_SHIELD_BOW_NO_COMBAT_SWITCH")
  marker=(" -- Player1 owns all weapons/equipment manually; never queue BGXAI gear on slot 0.\n"
   " -- Native actor-local BCS condition: BGEE InPartySlot(Player1,0).\n"
   " -- Must apply at both TRIGGER and ACTION phase through prove() / isolated().\n"
   " return native('!InPartySlot(Myself,0)',actor) and\n"
   "  native('CombatCounter(0)',actor) and")
  self.assertIn(marker,clean)
  clean=clean.replace(marker," return native('CombatCounter(0)',actor) and")
  self.assertEqual(clean,old)
 def test_tp2_changes_lua_only_no_bcs_append_or_override(self):
  self.assertEqual(m.TP2_TEXT.count("COPY "),1)
  self.assertNotIn("EXTEND_",m.TP2_TEXT)
  self.assertNotIn("BDDEFAI",m.TP2_TEXT)
  self.assertNotIn("DPLAYER",m.TP2_TEXT)
  self.assertNotIn("SPELL",m.TP2_TEXT)
  self.assertIn("COPY ~BGXV5D/staged/M_BGXAW.lua~ ~override/M_BGXAW.lua~",m.TP2_TEXT)
 def test_exact_parent_chain_169_170_171(self):
  self.assertEqual(len(H_PREV),170)
  self.assertTrue(m.LAST_ROOT.match(ROOT))
  self.assertTrue(m.LAST_PREV.match(PREV))
  self.assertTrue(m.LAST_NEXT.match(NEXT))
  self.assertFalse(m.LAST_NEXT.match(PREV))
 def test_parent_v5c_user_native_proof(self):
  with mock.patch.object(m,"history",return_value=H_PREV),\
   mock.patch.object(m,"read",side_effect=read),\
   mock.patch.object(m,"sha",side_effect=sha_pre):
   self.assertEqual(m.predecessor(Path("/game"))["count"],170)
 def test_wrong_parent_extra_component_order_hold(self):
  for h in (H_PREV[:-1],H_PREV[:-2]+[PREV,ROOT],H_NEXT):
   with mock.patch.object(m,"history",return_value=h):
    with self.assertRaisesRegex(m.Hold,"HOLD_V5D_REQUIRES_V5C_EXACT_LAST170"):
     m.predecessor(Path("/game"))
 def test_parent_class_bcs_drift_hold(self):
  def bad(p,required=True):
   if str(p).endswith(m.CLASS_BCS):return "0"*64
   return sha_pre(p,required)
  with mock.patch.object(m,"history",return_value=H_PREV),\
   mock.patch.object(m,"read",side_effect=read),\
   mock.patch.object(m,"sha",side_effect=bad):
   with self.assertRaisesRegex(m.Hold,"HOLD_V5D_PARENT_V5C_PROOF_OR_SCRIPT_DRIFT"):
    m.predecessor(Path("/game"))
 def test_parent_proof_drift_hold(self):
  def bad(p,required=True):
   if str(p).endswith(m.PREV_PROOF):
    x=dict(P_PREV);x["classRoutingAppended"]=False
    return json.dumps(x).encode()
   return read(p,required)
  with mock.patch.object(m,"history",return_value=H_PREV),\
   mock.patch.object(m,"read",side_effect=bad),\
   mock.patch.object(m,"sha",side_effect=sha_pre):
   with self.assertRaises(m.Hold):m.predecessor(Path("/game"))
 def test_existing_installed_171_proves_class_unchanged(self):
  with mock.patch.object(m,"history",return_value=H_NEXT),\
   mock.patch.object(m,"read",side_effect=read),\
   mock.patch.object(m,"sha",side_effect=sha_post):
   self.assertEqual(m.installed(Path("/game"))["newWeiDUComponent"],171)
 def test_installed_171_wrong_class_bcs_hold(self):
  def bad(p,required=True):
   if str(p).endswith(m.CLASS_BCS):return "0"*64
   return sha_post(p,required)
  with mock.patch.object(m,"history",return_value=H_NEXT),\
   mock.patch.object(m,"read",side_effect=read),\
   mock.patch.object(m,"sha",side_effect=bad):
   with self.assertRaisesRegex(m.Hold,"HOLD_V5D_INSTALLED_PROOF_OR_RESOURCE_DRIFT"):
    m.installed(Path("/game"))
 def test_install_bad_confirmation_no_game_contact(self):
  with mock.patch.object(m,"protect",side_effect=AssertionError("game contacted")) as x:
   with self.assertRaises(m.Hold):m.install(Path("/game"),"BAD")
   with self.assertRaises(m.Hold):m.undo(Path("/game"),"BAD")
   self.assertEqual(x.call_count,0)
 def test_corrupt_source_denied_before_protect(self):
  with tempfile.TemporaryDirectory() as d:
   p=Path(d)/"source.lua";p.write_text("broken")
   with mock.patch.object(m,"SOURCE",p):
    with self.assertRaisesRegex(m.Hold,"HOLD_V5D_NEW_SOURCE_SHA_OR_LENGTH"):
     m.source()
 def test_status_readonly_parent(self):
  with mock.patch.object(m,"protect"),\
   mock.patch.object(m,"history",return_value=H_PREV),\
   mock.patch.object(m,"predecessor",return_value={"count":170}):
   res=m.status(Path("/game"))
   self.assertFalse(res["gameModified"])
   self.assertFalse(res["installed"])
 def test_only_one_native_install_no_automatic_rollback(self):
  source=FILE.read_text()
  body=source[source.index("def install("):source.index("\ndef undo(")]
  self.assertEqual(body.count("    call(game)\n"),1)
  self.assertNotIn("call(game,uninstall=True)",body)
  self.assertNotIn("undo(game,",body)
  self.assertIn("noAutoRetry",body)
  self.assertIn("noAutoRollback",body)
 def test_protect_game_running_and_windows_exact(self):
  with mock.patch.object(m.os,"name","posix"):
   with self.assertRaisesRegex(m.Hold,"HOLD_V5D_EXACT_WINDOWS_EET_ONLY"):
    m.protect(Path("/game"),closed=False)
 def test_no_source_changed_game_outside_lua_quickslots(self):
  text=m.TP2_TEXT.upper()
  self.assertNotIn("BDDEFAI",text)
  self.assertNotIn("DPLAYER",text)
  self.assertNotIn("CHITIN",text)
  self.assertNotIn("CRE",text)
  self.assertNotIn("GAM",text)
if __name__=="__main__":
 unittest.main(verbosity=2)
