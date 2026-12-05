"""V5J strict delta from pinned V5I: fist quickslot fallback + unarmed NPC idle rescue."""
from pathlib import Path
import hashlib
root=Path("BGXAI/BUILD/WEAPON_INVENTORY_HIT_CHANCE_RO_V1_20261205")
old=(root/"M_BGXAW_V5I_API_GATE_SOURCE_ONLY.lua").read_bytes()
new=(root/"M_BGXAW_V5J_FIST_RESCUE_SOURCE_ONLY.lua").read_bytes()
assert hashlib.sha256(old).hexdigest()=="2408edfb14b5a79f1b13080b06be85b832c64d8c796b3eb93a60c6f6477879a4", "V5I immutable parent changed"
expect=old.decode("utf-8")
changes=[
(
"-- BGXAI V5I SOURCE ONLY: V5H existing-owner API gate correction; NOT installed.",
"""-- BGXAI V5J SOURCE ONLY: FIST-to-weapon selection and bounded NPC gear rescue; NOT installed.
-- V5I hit-chance probe preserved; reuse current native385 and native92 only.
-- No extra owner/listener; no attack/action cancellation; Player1 untouched.
-- BGXAI V5I SOURCE ONLY: V5H existing-owner API gate correction; NOT installed."""
),
(
"local ORDINARY_MELEE={",
"""-- Emergency equipment staging is permitted only for an AI-controlled NPC
-- that is currently unarmed, at a truly empty action boundary, and sees
-- a hostile target. All prior independent item/queue/proficiency gates apply.
-- The normal isolated() preparation path remains unchanged.
local function unarmedIdleRescue(actor)
 if fld(fld(actor,'m_equipment'),'m_selectedWeapon')~=10 then return false end
 return native('!InPartySlot(Myself,0)',actor) and
  native('!GlobalTimerNotExpired("MO_SpellCast","LOCALS")',actor) and
  native('ModalState(NONE)',actor) and
  native('!StateCheck(Myself,STATE_PANIC)',actor) and
  native('!StateCheck(Myself,STATE_HELPLESS)',actor) and
  native('!CombatCounter(0)',actor) and
  native('See(NearestEnemyOf(Myself))',actor)
end
local ORDINARY_MELEE={"""
),
(
"""local function prove(actor,phase)
 local id=context(actor,phase)
 if not id then return nil end
 if not isolated(actor) then return nil end
 local a=inventory(actor)
 local b=inventory(actor)
 if not stableEqual(a,b) then return nil end
 local c=nextCandidate(actor,a)
 if not c then return nil end
 local again=context(actor,phase)
 if again~=id then return nil end
 return {id=id,actor=actor,item=c.resref,slot=c.slot,
         targetSlot=c.targetSlot,actorPips=c.pips,kind=c.kind}
end""",
"""local function prove(actor,phase)
 local id=context(actor,phase)
 if not id then return nil end
 local peaceful=isolated(actor)
 local rescue=not peaceful and unarmedIdleRescue(actor)
 if not peaceful and not rescue then return nil end
 local a=inventory(actor)
 local b=inventory(actor)
 if not stableEqual(a,b) then return nil end
 local c=nil
 if rescue then
  -- No bow/shield/ammo swap in a fight. Equip only the strictly best
  -- unique, actor-proven melee weapon at a genuinely idle boundary.
  c=inventoryCandidate(actor,a)
  if c then c.kind='MELEE' end
 else c=nextCandidate(actor,a) end
 if not c then return nil end
 local again=context(actor,phase)
 if again~=id or (rescue and not unarmedIdleRescue(actor)) then return nil end
 return {id=id,actor=actor,item=c.resref,slot=c.slot,
         targetSlot=c.targetSlot,actorPips=c.pips,kind=c.kind,
         unarmedRescue=rescue}
end"""
),
(
""" if close and ranged and melee then c=melee;mode='CLOSE_MELEE'
 elseif far and not ranged and launcher and
        native('CanEquipRanged()',actor) then""",
""" if sel==10 and far and launcher and native('CanEquipRanged()',actor) then
  c=launcher;mode='FIST_RECOVER_LAUNCHER'
 elseif sel==10 and melee then
  c=melee;mode='FIST_RECOVER_MELEE'
 elseif close and ranged and melee then c=melee;mode='CLOSE_MELEE'
 elseif far and not ranged and launcher and
        native('CanEquipRanged()',actor) then"""
)
]
for a,b in changes:
 assert expect.count(a)==1,("source delta failed",a[:60])
 expect=expect.replace(a,b,1)
assert new.decode("utf-8")==expect,"V5J source changes outside reviewed 4 edits"
s=new.decode("utf-8")
assert s.count("EEex_Action_AddSpriteStartedActionListener")==old.decode("utf-8").count("EEex_Action_AddSpriteStartedActionListener")
assert s.count("EEex_Action_QueueResponseStringOnAIBase")==old.decode("utf-8").count("EEex_Action_QueueResponseStringOnAIBase")
assert s.count("ClearActions")==old.decode("utf-8").count("ClearActions")
assert "if fld(fld(actor,'m_equipment'),'m_selectedWeapon')~=10 then return false end" in s
assert "native('!InPartySlot(Myself,0)',actor)" in s
assert "c=inventoryCandidate(actor,a)" in s and "if c then c.kind='MELEE' end" in s
assert "mode='FIST_RECOVER_MELEE'" in s and "mode='FIST_RECOVER_LAUNCHER'" in s
assert "HOLD_HIT_PROBE_HIT_CHANCE_API_UNAVAILABLE" in s
print("PASS V5J V5I parent fixed SHA and EXACT four reviewed code deltas; no new native owner/dispatch/cancellation")
print("V5J SHA256",hashlib.sha256(new).hexdigest())
print("V5J bytes",len(new))
