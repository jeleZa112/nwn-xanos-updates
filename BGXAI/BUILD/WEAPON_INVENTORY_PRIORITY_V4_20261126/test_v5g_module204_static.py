#!/usr/bin/env python3
"""Source/guard tests for existing-owner V5G module204, with zero game writes."""
from __future__ import annotations
import importlib.util
import hashlib
import json
from pathlib import Path
import re
import unittest
from unittest.mock import patch

HERE=Path(__file__).resolve().parent
MOD=HERE.parents[1]/"UPDATER_V2"/"BGXAI_MODULE204_V5G_FINDTRAPS_MODAL_GUARDED.py"
SPEC=importlib.util.spec_from_file_location("bgxai_v5g_module204",MOD)
assert SPEC and SPEC.loader
M=importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(M)

class SourceGate(unittest.TestCase):
    def test_01_real_pinned_lua_source(self):
        b=M.source()
        self.assertEqual(len(b),M.NEW_BYTES)
        self.assertEqual(M.digest(b),M.NEW_SHA)
        self.assertEqual(M.OLD_SHA,"2ad481f1fa3d9e4e0f014630ba98021108d84e616688f15e244c366e31f59234")
    def test_02_single_existing_owner(self):
        b=M.source()
        self.assertEqual(b.count(b"rawset(_G,'BGXAI_V4ActionGate'"),1)
        self.assertEqual(b.count(b"rawset(_G,'BGXAI_V4ActionRun'"),1)
        self.assertNotIn(b"ClearActions(",b)
        self.assertNotIn(b"m_nModalState",b)
    def test_03_guarded_exact_v5f_parent(self):
        s=MOD.read_text()
        self.assertIn('len(h)!=173',s)
        self.assertIn('LAST_V5F.match(h[-1])',s)
        self.assertIn('p.get("ownerNewBlock")!=1002',s)
        self.assertIn('p.get("findTrapsBlocksAfter")!=[1003,1097]',s)
        self.assertIn('p.get("newWeiDUComponent")!=173',s)
        self.assertIn('p.get("V5ELuaUnchanged") is not True',s)
        self.assertIn('p.get("noActionCancellation") is not True',s)
    def test_04_only_lua_copy(self):
        s=MOD.read_text()
        self.assertIn("COPY ~BGXV5G/staged/M_BGXAW.lua~ ~override/M_BGXAW.lua~",s)
        self.assertEqual(s.count("COPY ~BGXV5G/staged/"),1)
        self.assertNotIn("COPY ~BGXV5G/staged/BDDEFAI.BCS",s)
    def test_05_no_install_without_exact_token(self):
        with self.assertRaisesRegex(M.Hold,"HOLD_V5G_TYPED_INSTALL_REQUIRED"):
            M.install(M.GAME,"")
        with self.assertRaisesRegex(M.Hold,"HOLD_V5G_TYPED_LAST_ONLY_ROLLBACK_REQUIRED"):
            M.rollback(M.GAME,"")
    def test_06_existing_run_native_one_call(self):
        s=MOD.read_text()
        self.assertIn('native(game)\n    h=history(game)',s)
        self.assertIn('native(game,uninstall=True)\n    h=history(game)',s)
        self.assertIn('noAutoRollback":True',s)
    def test_07_status_readonly_fake(self):
        ready={"schema":M.SCHEMA,"status":"V5G_GUARDED_SOURCE_READY",
               "installed":False,"gameModified":False,"ordersSent":0}
        class FakePath:
            def exists(self):return False
        with patch.object(M,"status",return_value=ready),patch.object(M,"resource",return_value=FakePath()):
            got=M.preflight(M.GAME)
        self.assertEqual(got["status"],"V5G_READONLY_PREVIEW_PASS")
        self.assertFalse(got["gameModified"])
        self.assertFalse(got["findTrapsResumeNativeGameplayVerified"])
    def test_08_status_unchanged_when_installed(self):
        installed={"schema":M.SCHEMA,"status":"V5G_FINDTRAPS_MODAL_INSTALLED_AWAITING_GAMEPLAY",
                   "installed":True,"gameModified":False}
        with patch.object(M,"status",return_value=installed):
            self.assertEqual(M.preflight(M.GAME),installed)
    def test_09_cannot_install_on_linux_or_wrong_game(self):
        with self.assertRaises(M.Hold):
            M.protect(Path("/tmp/not-the-user-game"),closed=True)
    def test_10_native_bcs_pin_and_backup(self):
        s=MOD.read_text()
        self.assertIn("CLASS_SHA=",s)
        self.assertIn("DPLAYER2_SHA=",s)
        self.assertIn("WTASIGHT_SHA=",s)
        self.assertIn("PRE_BGXV5G_",s)
        self.assertIn('unchanged(game,before,("WeiDU.log",LUA))',s)
    def test_11_no_unsafe_modal_mutation(self):
        b=M.source()
        self.assertIn(b"native('ModalState(DETECTTRAPS)',actor)",b)
        self.assertIn(b"if S.trapResume[id] then",b)
        self.assertIn(b"local wasDetectTraps=native('ModalState(DETECTTRAPS)',actor)",b)
        self.assertNotIn(b"ClearActions(",b)
    def test_12_old_next_owner_unchanged_by_bcs(self):
        self.assertTrue(re.fullmatch(r"[0-9a-f]{64}",M.CLASS_SHA))
        self.assertEqual(M.CLASS_SHA,"6e24e4ef8bcd2bd5c9ae460ddb9440e58dba2fdfc2d99199ccb90e6cdd9b4a00")
    def test_14_module204_manifest_sha256_and_size(self):
        root=HERE.parents[2]
        index=json.loads((root/"BGXAI/UPDATER_V2/MODULES_V1.json").read_text(encoding="utf-8"))
        entries=[x for x in index["modules"] if x["code"]==204]
        self.assertEqual(len(entries),1)
        e=entries[0]
        self.assertEqual(e["entry"],str(MOD.relative_to(root)).replace("\\","/"))
        self.assertEqual(e["approval"],M.OPEN)
        self.assertEqual(e["mode"],"guarded")
        self.assertEqual(e["commit"],"72ae83d6899efea7d444f96eaacdcdc5609bd940")
        for item in e["files"]:
            b=(root/item["path"]).read_bytes()
            self.assertEqual(len(b),item["size"])
            self.assertEqual(hashlib.sha256(b).hexdigest(),item["sha256"])
        self.assertEqual(len(e["files"]),2)
    def test_13_no_script_injection_user_data(self):
        code=MOD.read_text()
        self.assertIn('args.approved_token!=OPEN',code)
        self.assertIn('token!=INSTALL',code)
        self.assertIn('token!=ROLLBACK',code)

if __name__=="__main__":
    unittest.main()
