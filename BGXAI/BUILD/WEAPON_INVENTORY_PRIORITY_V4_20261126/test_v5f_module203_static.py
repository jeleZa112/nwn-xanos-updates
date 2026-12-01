#!/usr/bin/env python3
from __future__ import annotations

import ast
import importlib.util
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[3]
MODULE_PATH = ROOT / "BGXAI/UPDATER_V2/BGXAI_MODULE203_V5F_FINDTRAPS_PRIORITY_GUARDED.py"
HELPER_PATH = ROOT / "BGXAI/BUILD/WEAPON_INVENTORY_PRIORITY_V4_20261126/BGXAI_V5F_FINDTRAPS_PRIORITY_RELOCATE_SOURCE_ONLY.py"

spec = importlib.util.spec_from_file_location("bgxai_v5f_module203", MODULE_PATH)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)

class V5FModule203Static(unittest.TestCase):
    def test_pinned_helper_loads_and_is_source_only(self):
        helper = module.load_helper()
        self.assertEqual(helper.SCHEMA, "BGXAI_V5F_FINDTRAPS_PRIORITY_RELOCATION_SOURCE_V1")
        raw = HELPER_PATH.read_bytes()
        self.assertEqual(len(raw), module.HELPER_BYTES)
        self.assertEqual(module.digest(raw), module.HELPER_SHA)
        for forbidden in (b"subprocess", b"socket", b"urllib", b"requests",
                          b"write_bytes", b"write_text", b"open("):
            self.assertNotIn(forbidden, raw)

    def test_exact_current_v5e_parent_pins(self):
        self.assertEqual(module.CLASS_SHA, "2e2d9b44f8ef023a6fa8c5989c78b3682b35b6c9eccd9df0da5d9f022a41527b")
        self.assertEqual(module.CLASS_BLOCKS, 1167)
        self.assertEqual(module.LUA_SHA, "2ad481f1fa3d9e4e0f014630ba98021108d84e616688f15e244c366e31f59234")
        self.assertEqual(module.DPLAYER_SHA, "8cee1874ae9b6d269764e1c76edf6e9189583a02c66de5d4b2a4fee1388db2c3")
        self.assertEqual(module.DPLAYER2_SHA, "e4c2c748c1e472de4baca22b136adb486f2ca11b37d0feeba24e75db7c6e3ea5")
        self.assertEqual(module.DPLAYER3_SHA, "4807abc4f1e444d202e63bf869f53bba1d6f7e37b3b5fb242f7242cd6ce02a48")
        self.assertEqual(module.WTASIGHT_SHA, "ec50ad2e91a33aad4e4b6b1bc33ac87f0f02f4af49f9649b5cad6c36faeaa403")

    def test_tp2_copies_only_the_relocated_existing_bddefai(self):
        lines = [x.strip() for x in module.TP2_TEXT.splitlines() if x.strip()]
        copies = [x for x in lines if x.startswith("COPY ")]
        self.assertEqual(copies, [
            "COPY ~BGXV5F/staged/BDDEFAI.BCS~ ~override/BDDEFAI.BCS~"
        ])
        self.assertFalse(any(x.startswith("EXTEND_") for x in lines))
        self.assertFalse(any("M_BGXAW.lua" in x for x in lines))
        self.assertFalse(any("DPLAYER.BCS" in x or "WTASIGHT.BCS" in x for x in lines))

    def test_preflight_checks_all_other_findtraps_owners(self):
        src = MODULE_PATH.read_text(encoding="utf-8")
        for required in (
            "helper.response_action_blocks(script_blocks, 13)",
            "for script in (DPLAYER, DPLAYER2, DPLAYER3, WTASIGHT, IMOEN_OVERRIDE)",
            "expected_sha256=CLASS_SHA",
            "expected_blocks=CLASS_BLOCKS",
            "require_owner_last=True",
            "HOLD_V5F_FINDTRAPS_ACTION_OUTSIDE_BDDEFAI",
        ):
            self.assertIn(required, src)

    def test_install_and_rollback_are_single_explicit_weidu_calls(self):
        tree = ast.parse(MODULE_PATH.read_text(encoding="utf-8"))
        functions = {n.name:n for n in tree.body if isinstance(n, ast.FunctionDef)}
        def calls(fn):
            return [n for n in ast.walk(fn) if isinstance(n, ast.Call)]
        install_calls = [n for n in calls(functions["install"])
                         if isinstance(n.func, ast.Name) and n.func.id == "call"]
        rollback_calls = [n for n in calls(functions["undo"])
                          if isinstance(n.func, ast.Name) and n.func.id == "call"]
        self.assertEqual(len(install_calls), 1)
        self.assertEqual(len(rollback_calls), 1)
        self.assertFalse(any(k.arg == "uninstall" for k in install_calls[0].keywords))
        self.assertTrue(any(k.arg == "uninstall" and isinstance(k.value, ast.Constant)
                            and k.value.value is True for k in rollback_calls[0].keywords))

    def test_no_attack_cancellation_or_second_owner(self):
        src = MODULE_PATH.read_text(encoding="utf-8")
        for forbidden in (
            "ClearActions(", "FillSlot(", "ExecuteResponseStringOnAIBaseInstantly(",
            "EEex_Action_AddSpriteStartedActionListener(", "SelectWeaponAbility(",
            "ModalState(DETECTTRAPS)"
        ):
            self.assertNotIn(forbidden, src)
        self.assertIn('"newLuaOwnerAdded": False', src)
        self.assertIn('"V5ELuaUnchanged": True', src)

    def test_original_updater_and_existing_component_chain_are_pinned(self):
        self.assertEqual(module.OPEN, "INSTALL_BGXAI_V5F_FINDTRAPS_PRIORITY_GUARDED")
        self.assertEqual(module.INSTALL, "INSTALL_BGXAI_V5F_RELOCATE_EXISTING_OWNER_BEFORE_FINDTRAPS_LAST173")
        self.assertEqual(module.ROLLBACK, "ROLLBACK_BGXAI_V5F_LAST173_TO_V5E")
        self.assertEqual(module.PROOF, "BGXV5F/PROOF.json")
        self.assertIn("BGXV5E", module.LAST_V5E.pattern)

if __name__ == "__main__":
    unittest.main(verbosity=2)
