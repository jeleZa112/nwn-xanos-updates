"""BGXAI V5E module202 source tests; no actual EET or game changes."""
import importlib.util
import json
from pathlib import Path
import tempfile
import unittest
from unittest import mock

FILE=Path(__file__).with_name("BGXAI_MODULE202_V5E_COMBAT_QUICKSLOT_GUARDED.py")
spec=importlib.util.spec_from_file_location("bgxai_202",FILE)
m=importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)
ROOT="~BGXV5C/SETUP-BGXV5C.TP2~ #0 #0 ~ru_RU~"
PREV="~BGXV5D/SETUP-BGXV5D.TP2~ #0 #0 ~ru_RU~"
NEXT="~BGXV5E/SETUP-BGXV5E.TP2~ #0 #0 ~ru_RU~"
H_PREV=["~BGXOLD/SETUP-BGXOLD.TP2~ #0 #0"]*169+[ROOT,PREV]
H_NEXT=H_PREV+[NEXT]
P_PREV={
 "schema":"BGXAI_V5D_NPC_GEAR_ONLY_LAST171_GUARDED_V1",
 "status":"V5D_NPC_ONLY_INSTALLED_AWAITING_GAMEPLAY",
 "installed":True,"userApproved":True,
 "previousComponentPreserved":True,"originalR49Preserved":True,
 "previousClassRoutingPreserved":True,"DPLAYERUnchanged":True,
 "baseWeiDUCount":170,"newWeiDUComponent":171,
 "installedLuaSha256":m.OLD_SHA,"classBcsSha256Unchanged":m.CLASS_SHA
}
P_NEXT={
 "schema":m.SCHEMA,"status":"V5E_COMBAT_QUICKSLOT_INSTALLED_AWAITING_GAMEPLAY",
 "installed":True,"userApproved":True,"baseWeiDUCount":171,
 "newWeiDUComponent":172,"previousLuaSha256":m.OLD_SHA,
 "installedLuaSha256":m.NEW_SHA,"previousClassRoutingPreserved":True,
 "DPLAYERUnchanged":True,"originalR49Preserved":True
}
def mockread(path,required=True):
 name=str(path).replace("\\","/")
 if name.endswith(m.PREV_PROOF):return json.dumps(P_PREV).encode()
 if name.endswith(m.PROOF):return json.dumps(P_NEXT).encode()
 raise AssertionError("unmocked read "+name)
def shas(path,installed=False,required=True):
 name=str(path).replace("\\","/")
 if name.endswith(m.CURRENT_LUA):return m.NEW_SHA if installed else m.OLD_SHA
 if name.endswith(m.CLASS_BCS):return m.CLASS_SHA
 if name.endswith(m.DPLAYER):return m.DPLAYER_SHA
 raise AssertionError("unmocked sha "+name)

class Guard202(unittest.TestCase):
 def test_source_bytes_and_sha_guard_match(self):
  data=m.source()
  self.assertEqual(len(data),43409)
  self.assertEqual(m.digest(data),"2ad481f1fa3d9e4e0f014630ba98021108d84e616688f15e244c366e31f59234")
  self.assertEqual(data.count(b"native('!InPartySlot(Myself,0)',actor)"),2)
  self.assertIn(b"combatQuickslotSwitchActive=true",data)
  self.assertNotIn(b"if S.done[id] then manualRearmGate(actor,id)",data)
 def test_single_existing_globals_no_listener_or_attack_reset(self):
  src=m.SOURCE.read_text()
  for name in ("BGXAI_V4ActionGate","BGXAI_V4ActionRun"):
   self.assertEqual(src.count("rawset(_G,'"+name+"'"),1)
  for forbidden in ("ClearActions(","ActionOverride(",
   "ExecuteResponseStringOnAIBaseInstantly(",
   "EEex_Action_AddSpriteStartedActionListener("):
   self.assertNotIn(forbidden,src)
  self.assertIn("local function runCombat(actor,id,armed)",src)
  self.assertIn("if S.combatArm[id] then",src)
  self.assertIn("targetSpecificDPRRankingInstalled=false",src)
 def test_uses_exact_existing_v5d_and_lua_only_copy(self):
  self.assertEqual(m.TP2_TEXT.count("COPY "),1)
  self.assertIn("COPY ~BGXV5E/staged/M_BGXAW.lua~ ~override/M_BGXAW.lua~",m.TP2_TEXT)
  self.assertNotIn("EXTEND_",m.TP2_TEXT)
  self.assertNotIn("BDDEFAI",m.TP2_TEXT)
  self.assertNotIn("DPLAYER",m.TP2_TEXT)
  self.assertEqual(m.OLD_SHA,"aa20b5c2e519434d4a037271a794361f1d489019fa8000faaa94e7fb5c868135")
 def test_component_chain_170_171_172(self):
  self.assertEqual(len(H_PREV),171)
  self.assertEqual(len(H_NEXT),172)
  self.assertTrue(m.LAST_ROOT.match(ROOT))
  self.assertTrue(m.LAST_PREV.match(PREV))
  self.assertTrue(m.LAST_NEXT.match(NEXT))
 def test_parent_v5d_exact_proof_and_bcs_unmodified(self):
  with mock.patch.object(m,"history",return_value=H_PREV),\
   mock.patch.object(m,"read",side_effect=mockread),\
   mock.patch.object(m,"sha",side_effect=shas):
   self.assertEqual(m.predecessor(Path("/game"))["count"],171)
 def test_parent_wrong_len_or_order_holds(self):
  for h in [H_PREV[:-1],H_PREV[:-2]+[PREV,ROOT],H_NEXT]:
   with mock.patch.object(m,"history",return_value=h):
    with self.assertRaises(m.Hold):
     m.predecessor(Path("/game"))
 def test_parent_proof_tampered_holds(self):
  def readbad(path,required=True):
   name=str(path).replace("\\","/")
   if name.endswith(m.PREV_PROOF):
    p=dict(P_PREV);p["previousClassRoutingPreserved"]=False
    return json.dumps(p).encode()
   return mockread(path,required)
  with mock.patch.object(m,"history",return_value=H_PREV),\
   mock.patch.object(m,"read",side_effect=readbad),\
   mock.patch.object(m,"sha",side_effect=shas):
   with self.assertRaises(m.Hold):
    m.predecessor(Path("/game"))
 def test_extra_component_blocks_install(self):
  with mock.patch.object(m,"history",return_value=H_NEXT):
   with self.assertRaises(m.Hold):
    m.predecessor(Path("/game"))
 def test_installed_last172_exact_proof(self):
  with mock.patch.object(m,"history",return_value=H_NEXT),\
   mock.patch.object(m,"read",side_effect=mockread),\
   mock.patch.object(m,"sha",side_effect=lambda p,required=True:shas(p,True,required)):
   self.assertEqual(m.installed(Path("/game"))["newWeiDUComponent"],172)
 def test_installed_dplayer_drift_holds(self):
  def bad(path,required=True):
   if str(path).endswith(m.DPLAYER):return "0"*64
   return shas(path,True,required)
  with mock.patch.object(m,"history",return_value=H_NEXT),\
   mock.patch.object(m,"read",side_effect=mockread),\
   mock.patch.object(m,"sha",side_effect=bad):
   with self.assertRaises(m.Hold):
    m.installed(Path("/game"))
 def test_source_tampered_prevents_native_mutation(self):
  with tempfile.TemporaryDirectory() as d:
   p=Path(d)/"source.lua";p.write_text("broken")
   with mock.patch.object(m,"SOURCE",p):
    with self.assertRaises(m.Hold):m.source()
 def test_wrong_typed_token_does_not_touch_game(self):
  with mock.patch.object(m,"protect",side_effect=AssertionError("CONTACT")) as x:
   with self.assertRaises(m.Hold):m.install(Path("/game"),"WRONG")
   with self.assertRaises(m.Hold):m.undo(Path("/game"),"WRONG")
   self.assertEqual(x.call_count,0)
 def test_only_one_install_no_automatic_rollback(self):
  source=FILE.read_text()
  body=source[source.index("def install("):source.index("\ndef undo(")]
  self.assertEqual(body.count("    call(game)\n"),1)
  self.assertNotIn("call(game,uninstall=True)",body)
  self.assertNotIn("undo(game,",body)
 def test_status_parent_readonly(self):
  with mock.patch.object(m,"protect"),\
   mock.patch.object(m,"history",return_value=H_PREV),\
   mock.patch.object(m,"predecessor",return_value={"count":171}):
   d=m.status(Path("/game"))
   self.assertFalse(d["gameModified"])
   self.assertFalse(d["installed"])
if __name__=="__main__":
 unittest.main(verbosity=2)
