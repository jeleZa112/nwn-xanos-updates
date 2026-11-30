"""Source-only V6 replay; guard fix must preserve Player1 and running attacks."""
from itertools import product
from pathlib import Path
import re
import unittest

ROOT=Path(__file__).parent
OLD=ROOT/"BGXRANGED_V6_DPLAYER_CLOSE_GUARD_SOURCE_ONLY.baf"
NEW=ROOT/"BGXAI_CLOSE_GUARD_F_INDEPENDENT_CANDIDATE_SOURCE_ONLY.baf"
F='    !Global("BGX38_GUARD","LOCALS",1)\n'

def blocks(source):
    return re.findall(r"(?m)^IF\n[\s\S]*?^END\n",source)

def baseline():
    b=blocks(OLD.read_text(encoding="utf-8"))
    if len(b)!=2:
        raise AssertionError("Original V6 source changed")
    return b

class CloseGuardFIndependentSourceOnly(unittest.TestCase):
    def test_exactly_four_blocks_split_from_original_two(self):
        old=baseline()
        got=blocks(NEW.read_text(encoding="utf-8"))
        self.assertEqual(len(got),4)
        want=[]
        for b in old:
            self.assertEqual(b.count(F),1)
            self.assertEqual(b.count("  OR(5)\n"),1)
            want.append(b.replace("IF\n","IF\n  InPartySlot(Myself,0)\n",1))
            want.append(b.replace("IF\n","IF\n  !InPartySlot(Myself,0)\n",1)
                        .replace("  OR(5)\n","  OR(4)\n",1)
                        .replace(F,"",1))
        self.assertEqual(got,want)

    def test_hero_preserves_original_guard_semantics_exactly(self):
        got=blocks(NEW.read_text(encoding="utf-8"))
        for idx in (0,2):
            self.assertIn("  InPartySlot(Myself,0)\n",got[idx])
            self.assertEqual(got[idx].count(F),1)
            self.assertIn("  OR(5)\n",got[idx])
            self.assertEqual(got[idx].count("AttackOneRound("),1)

    def test_npc_guard_is_independent_of_f(self):
        got=blocks(NEW.read_text(encoding="utf-8"))
        for idx in (1,3):
            self.assertIn("  !InPartySlot(Myself,0)\n",got[idx])
            self.assertNotIn("BGX38_GUARD",got[idx])
            self.assertIn("  OR(4)\n",got[idx])
            self.assertIn("  !IsWeaponRanged(Myself)\n",got[idx])
            self.assertIn("  !Class(Myself,FIGHTER)\n",got[idx])
            self.assertEqual(got[idx].count("AttackOneRound("),1)

    def test_full_boolean_truth_table_only_intended_difference(self):
        # All 64 possible actor/F/range states, both original attack blocks
        # share the five-way gate. No hidden check of manual action origin.
        differences=0
        for hero,party,fighter,f_active,ranged_weapon,near in product((False,True),repeat=6):
            if hero and not party:
                continue
            old=(not party or not fighter or not f_active or
                 not ranged_weapon or not near)
            new=(old if hero else
                 (not party or not fighter or not ranged_weapon or not near))
            intended=(not hero and party and fighter and not f_active and
                      ranged_weapon and near)
            self.assertEqual(old!=new,intended)
            if intended:
                self.assertTrue(old)
                self.assertFalse(new)
                differences+=1
        self.assertEqual(differences,1)

    def test_exact_action_code_not_modified(self):
        old=baseline()
        new=blocks(NEW.read_text(encoding="utf-8"))
        for i,b in enumerate(old):
            old_response=b.split("THEN\n",1)[1]
            self.assertEqual(new[2*i].split("THEN\n",1)[1],old_response)
            self.assertEqual(new[2*i+1].split("THEN\n",1)[1],old_response)
            self.assertEqual(old_response.count("AttackOneRound("),1)

    def test_preconditions_actor_target_not_dropped(self):
        new=blocks(NEW.read_text(encoding="utf-8"))
        for b in new[:2]:
            for requirement in (
                "InWeaponRange(NearestEnemyOf(Myself))",
                "ActionListEmpty()",
                "!InParty(NearestEnemyOf(Myself))",
                "!Allegiance(NearestEnemyOf(Myself),GOODCUTOFF)"):
                self.assertIn(requirement,b)
        for b in new[2:]:
            for requirement in (
                "AttackedBy([ANYONE],DEFAULT)",
                "!InParty(LastAttackerOf(Myself))",
                "!Allegiance(LastAttackerOf(Myself),GOODCUTOFF)"):
                self.assertIn(requirement,b)

    def test_legacy_v6_source_unchanged_and_no_new_updater(self):
        s=NEW.read_text(encoding="utf-8")
        self.assertIn("SOURCE ONLY",s)
        self.assertIn("NOT INSTALLED",s)
        self.assertIn("8cee1874ae9b6d269764e1c76edf6e9189583a02c66de5d4b2a4fee1388db2c3",s)
        for command in ("ClearActions(","Stop()","FillSlot(","XEquipItem(",
                        "SelectWeaponAbility(","EquipMostDamagingMelee(",
                        "GlobalTimer(","SetGlobal("):
            self.assertNotIn(command,s)
        self.assertEqual(s.count("AttackOneRound("),4)

if __name__=="__main__":
    unittest.main(verbosity=2)
