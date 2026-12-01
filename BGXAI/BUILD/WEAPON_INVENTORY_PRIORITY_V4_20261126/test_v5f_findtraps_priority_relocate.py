#!/usr/bin/env python3
from __future__ import annotations

import hashlib
import importlib.util
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parent
HELPER = ROOT / "BGXAI_V5F_FINDTRAPS_PRIORITY_RELOCATE_SOURCE_ONLY.py"
FIX = ROOT / "fixtures"

spec = importlib.util.spec_from_file_location("v5f_relocator", HELPER)
m = importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)

MODE1 = (FIX / "BDDEFAI_FINDTRAPS_MODE1_BLOCK_983_FROM_86D80953.txt").read_bytes()
MODE2 = (FIX / "BDDEFAI_FINDTRAPS_MODE2_BLOCK_1046_FROM_86D80953.txt").read_bytes()

OWNER = (
    b"CR\nCO\n"
    b"TR\n16451 0 0 0 0 \"\" \"\" OB\n"
    b"0 0 0 0 0 0 0 0 0 0 0 0 \"\"OB\n"
    b"TR\n16427 0 0 0 0 \"\" \"\" OB\n"
    b"0 0 0 0 0 0 0 0 0 0 0 0 \"\"OB\n"
    b"TR\n16654 0 0 0 0 \"return type(BGXAI_V4ActionGate)=='function' and BGXAI_V4ActionGate()\" \"\" OB\n"
    b"0 0 0 0 0 0 0 0 0 0 0 0 \"\"OB\n"
    b"CO\nRS\nRE\n100AC\n472OB\n"
    b"0 0 0 0 0 0 0 0 0 0 0 0 \"\"OB\n"
    b"OB\n0 0 0 0 0 0 0 0 0 0 0 0 \"\"OB\n"
    b"OB\n0 0 0 0 0 0 0 0 0 0 0 0 \"\"OB\n"
    b"0 0 0 0 0 \"if type(BGXAI_V4ActionRun)=='function' then return BGXAI_V4ActionRun() end\" \"\" AC\n"
    b"RE\nRS\nCR\n"
)
FILLER = b"CR\nCO\nTR\n16427 0 0 0 0 \"\" \"\" OB\nCO\nRS\nRE\n100AC\n30OB\nAC\nRE\nRS\nCR\n"

def envelope(blocks):
    return b"SC\n" + b"".join(blocks) + b"SC\n"

def fixture_bcs(owner_last=True):
    blocks = [MODE1, FILLER, MODE2, OWNER]
    if not owner_last:
        blocks = [OWNER, MODE1, FILLER, MODE2]
    return envelope(blocks)

class V5FFindTrapsRelocation(unittest.TestCase):
    def test_exact_real_mode1_and_mode2_signatures(self):
        self.assertEqual(m._action_ids(MODE1), [13])
        self.assertEqual(m._action_ids(MODE2), [13])
        self.assertEqual(m._skill_mode(MODE1), 1)
        self.assertEqual(m._skill_mode(MODE2), 2)
        self.assertEqual(m.find_findtraps_blocks([MODE1, MODE2]), [0, 1])

    def test_existing_owner_moves_before_both_findtraps_blocks(self):
        raw = fixture_bcs()
        before = m.split_bcs(raw)
        moved, report = m.relocate_before_findtraps(
            raw, expected_sha256=m.sha(raw), expected_blocks=4
        )
        after = m.split_bcs(moved)
        after_body = m._body_blocks(after)
        self.assertEqual(report["status"], "V5F_EXISTING_OWNER_RELOCATED_BEFORE_FINDTRAPS")
        self.assertEqual(report["oldOwnerBlock"], 4)
        self.assertEqual(report["newOwnerBlock"], 1)
        self.assertEqual(report["findTrapsBlocksBefore"], [1, 3])
        self.assertEqual(report["findTrapsBlocksAfter"], [2, 4])
        self.assertEqual(report["findTrapsSkillModes"], [1, 2])
        self.assertEqual(len(before), len(after))
        self.assertEqual(after_body[0], OWNER)
        self.assertEqual([b for b in after_body if b != OWNER],
                         [b for b in m._body_blocks(before) if b != OWNER])
        self.assertTrue(report["allNonOwnerBlocksByteIdenticalAndSameRelativeOrder"])
        self.assertTrue(report["existingOwnerBlockByteIdentical"])
        self.assertFalse(report["newOwnerAdded"])
        self.assertFalse(report["newLuaOwnerAdded"])
        self.assertFalse(report["gameModified"])
        self.assertEqual(report["ordersSent"], 0)

    def test_response_action_indexer_ignores_trigger_opcode_13(self):
        # A trigger may contain numeric 13; only response action records count.
        trigger_only = b"CR\nCO\nTR\n13 0 0 0 0 \"\" \"\" OB\nCO\nRS\nRE\n100AC\n30OB\nAC\nRE\nRS\nCR\n"
        self.assertEqual(m.response_action_blocks([trigger_only], 13), [])
        self.assertEqual(m.response_action_blocks([MODE1, MODE2], 13), [0, 1])

    def test_archived_322_block_findtraps_mode1_signature_is_supported(self):
        # Exact archived BDDEFAI block 297 (older 322-block snapshot).
        archived = (
            b"CR\nCO\n"
            b'TR\n16399 1 0 0 0 "LOCALSBDAI_SKILL_MODE" "" OB\n'
            b'0 0 0 0 0 0 0 0 0 0 0 0 ""OB\n'
            b'TR\n16427 0 0 0 0 "" "" OB\n'
            b'0 0 0 0 0 0 0 0 0 0 0 0 ""OB\n'
            b'TR\n16451 0 0 0 0 "" "" OB\n'
            b'0 0 0 0 0 0 0 1 0 0 0 0 ""OB\n'
            b'TR\n16412 0 1 0 0 "" "" OB\n'
            b'200 0 0 0 0 0 0 0 0 0 0 0 ""OB\n'
            b'TR\n16585 2 1 0 0 "" "" OB\n'
            b'0 0 0 0 0 0 0 0 0 0 0 0 ""OB\n'
            b'TR\n16585 3 1 0 0 "" "" OB\n'
            b'0 0 0 0 0 0 0 0 0 0 0 0 ""OB\n'
            b'TR\n16521 3 0 0 0 "" "" OB\n'
            b'0 0 0 0 0 0 0 0 0 0 0 0 ""OB\n'
            b'TR\n16396 205 0 0 0 "" "" OB\n'
            b'0 0 0 0 0 0 0 1 0 0 0 0 ""OB\n'
            b'TR\n16396 20 0 0 0 "" "" OB\n'
            b'0 0 0 0 0 0 0 1 0 0 0 0 ""OB\n'
            b'TR\n16396 21 0 0 0 "" "" OB\n'
            b'0 0 0 0 0 0 0 1 0 0 0 0 ""OB\n'
            b'CO\nRS\nRE\n100AC\n13OB\n'
            b'0 0 0 0 0 0 0 0 0 0 0 0 ""OB\n'
            b'OB\n0 0 0 0 0 0 0 0 0 0 0 0 ""OB\n'
            b'OB\n0 0 0 0 0 0 0 0 0 0 0 0 ""OB\n'
            b'0 0 0 0 0 "" "" AC\nRE\nRS\n'
        )
        self.assertEqual(m._skill_mode(archived), 1)
        self.assertEqual(m._action_ids(archived), [13])
        self.assertEqual(m.find_findtraps_blocks([archived]), [0])

    def test_owner_already_before_findtraps_is_readonly_noop(self):
        raw = fixture_bcs(owner_last=False)
        moved, report = m.relocate_before_findtraps(
            raw, expected_sha256=m.sha(raw), expected_blocks=4,
            require_owner_last=False
        )
        self.assertEqual(moved, raw)
        self.assertEqual(report["status"], "V5F_OWNER_ALREADY_BEFORE_FINDTRAPS_NO_CHANGE")
        self.assertEqual(report["originalSha256"], report["candidateSha256"])

    def test_exact_sha_pin_mismatch_holds(self):
        with self.assertRaisesRegex(m.Hold, "HOLD_V5F_EXACT_CLASS_BCS_SHA_DRIFT"):
            m.relocate_before_findtraps(fixture_bcs(), expected_sha256="0"*64)

    def test_exact_block_count_mismatch_holds(self):
        with self.assertRaisesRegex(m.Hold, "HOLD_V5F_EXACT_CLASS_BCS_BLOCK_COUNT_DRIFT"):
            m.relocate_before_findtraps(fixture_bcs(), expected_blocks=1167)

    def test_missing_findtraps_holds(self):
        raw = envelope([FILLER, OWNER])
        with self.assertRaisesRegex(m.Hold, "HOLD_V5F_FINDTRAPS_ACTION13_NOT_FOUND"):
            m.relocate_before_findtraps(raw, expected_sha256=m.sha(raw))

    def test_unknown_action13_source_holds(self):
        unknown = b"CR\nCO\nTR\n16427 0 0 0 0 \"\" \"\" OB\nCO\nRS\nRE\n100AC\n13OB\nAC\nRE\nRS\n"
        raw = envelope([unknown, OWNER])
        with self.assertRaisesRegex(m.Hold, "HOLD_V5F_UNKNOWN_FINDTRAPS_SKILL_MODE"):
            m.relocate_before_findtraps(raw, expected_sha256=m.sha(raw))

    def test_extra_action_in_findtraps_block_holds(self):
        extra = MODE1.replace(
            b"100AC\n13OB\n",
            b"100AC\n13OB\n100AC\n30OB\n", 1
        )
        raw = envelope([extra, OWNER])
        with self.assertRaisesRegex(m.Hold, "HOLD_V5F_FINDTRAPS_BLOCK_HAS_EXTRA_RESPONSE_ACTIONS"):
            m.relocate_before_findtraps(raw, expected_sha256=m.sha(raw))

    def test_duplicate_skill_mode_holds(self):
        raw = envelope([MODE1, MODE1, OWNER])
        with self.assertRaisesRegex(m.Hold, "HOLD_V5F_DUPLICATE_FINDTRAPS_SKILL_MODE"):
            m.relocate_before_findtraps(raw, expected_sha256=m.sha(raw))

    def test_unknown_skill_mode_holds(self):
        mode3 = MODE1.replace(
            b'16399 1 0 0 0 "LOCALSBDAI_SKILL_MODE"',
            b'16399 3 0 0 0 "LOCALSBDAI_SKILL_MODE"', 1
        )
        raw = envelope([mode3, OWNER])
        with self.assertRaisesRegex(m.Hold, "HOLD_V5F_UNKNOWN_FINDTRAPS_SKILL_MODE"):
            m.relocate_before_findtraps(raw, expected_sha256=m.sha(raw))

    def test_missing_owner_holds(self):
        raw = envelope([MODE1, FILLER])
        with self.assertRaisesRegex(m.Hold, "HOLD_V5F_EXISTING_BGXAI_OWNER_NOT_UNIQUE"):
            m.relocate_before_findtraps(raw, expected_sha256=m.sha(raw))

    def test_duplicate_owner_holds(self):
        raw = envelope([MODE1, OWNER, OWNER])
        with self.assertRaisesRegex(m.Hold, "HOLD_V5F_EXISTING_BGXAI_OWNER_NOT_UNIQUE"):
            m.relocate_before_findtraps(raw, expected_sha256=m.sha(raw))

    def test_partial_owner_or_unrecognized_472_holds(self):
        partial = OWNER.replace(b"BGXAI_V4ActionRun", b"OTHER")
        raw = envelope([MODE1, partial])
        with self.assertRaisesRegex(m.Hold, "HOLD_V5F_PARTIAL_OR_UNKNOWN_LUAACTION472_OWNER"):
            m.relocate_before_findtraps(raw, expected_sha256=m.sha(raw))

    def test_owner_not_last_holds(self):
        raw = envelope([MODE1, OWNER, FILLER])
        with self.assertRaisesRegex(m.Hold, "HOLD_V5F_EXISTING_BGXAI_OWNER_NOT_LAST"):
            m.relocate_before_findtraps(raw, expected_sha256=m.sha(raw))

    def test_bad_envelope_holds(self):
        with self.assertRaisesRegex(m.Hold, "HOLD_V5F_BAD_BCS_ENVELOPE"):
            m.relocate_before_findtraps(b"not a BCS")

if __name__ == "__main__":
    unittest.main(verbosity=2)
