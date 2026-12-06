"""V5K strict three source edits from already proven installed V5J #177."""
from pathlib import Path
import hashlib
ROOT=Path("BGXAI/BUILD/WEAPON_INVENTORY_HIT_CHANCE_RO_V1_20261205")
parent=(ROOT/"M_BGXAW_V5J_FIST_RESCUE_SOURCE_ONLY.lua").read_bytes()
child=(ROOT/"M_BGXAW_V5K_TARGET_MELEE_SOURCE_ONLY.lua").read_bytes()
assert hashlib.sha256(parent).hexdigest()=="86a31b71da06de3fd32a9b40acd2412d7c1ef8f6b20dbfd2b691046db417adac"
p=parent.decode("utf8")
edits=[
("-- BGXAI V5J SOURCE ONLY: FIST-to-weapon selection and bounded NPC gear rescue; NOT installed.","-- BGXAI V5K SOURCE ONLY: actor-first + target-aware equipped-melee optimization.\n-- V5J fist recovery and all existing hard safety guards retained.\n-- Requires actual EEex hit and immunity functions; never guesses missing APIs.\n-- Only consider an already-equipped, actor-legal other melee slot while idle.\n-- No backpack candidate is equipped/selected from the read-only probe.\n-- BGXAI V5J SOURCE ONLY: FIST-to-weapon selection and bounded NPC gear rescue; NOT installed."),
("local function combatCandidate(actor,phase)\\n","-- V5K: only switch between already-equipped melee quickslots when both\n-- native hit-chance and weapon-immunity results support a better candidate.\n-- Actor eligibility/proficiency is evaluated FIRST; target second.\n-- No claimed DPR: a 15-percentage-point hit improvement is a conservative\n-- to-hit-only criterion, not a proof of total damage superiority.\nlocal function targetMeleeSwitch(actor,targetObj,targetId,first,selected,phase)\n if not int(selected,35,38) or\n    fld(actor,'m_bAllowEffectListCall')~=1 then return nil end\n local api=rawget(_G,'EEex')\n local hitFn=api and fld(api,'GetWeaponHitChance')\n local immuneFn=api and fld(api,'IsImmuneToWeapon')\n if type(hitFn)~='function' or type(immuneFn)~='function' then\n  diagnostic('HOLD_TARGET_MELEE_NATIVE_HIT_OR_IMMUNITY_API_MISSING')\n  return nil end\n local old=first[selected]\n if not old or old.empty then return nil end\n local offhand=first[9].empty~=true\n local oldRank=actorRank(actor,old.resref,offhand,'MELEE')\n if not oldRank then return nil end\n local oldHandle=hitProbeItemHandle(actor,selected,old)\n if not oldHandle then return nil end\n local function stable()\n  if context(actor,phase)~=fld(actor,'m_id') or\n     not combatSafe(actor) or\n     combatTargetId(actor)~=targetId or\n     fld(targetObj,'m_id')~=targetId or\n     fld(fld(actor,'m_equipment'),'m_selectedWeapon')~=selected or\n     fld(actor,'m_bAllowEffectListCall')~=1 then return false end\n  local after=inventory(actor)\n  return after~=nil and stableEqual(first,after)\n end\n if not stable() then return nil end\n local oldOK,oldChance=pcall(hitFn,actor,targetObj,oldHandle,0,false)\n local oldImmuneOK,oldImmune=pcall(immuneFn,actor,targetObj,selected,oldHandle,0)\n if not stable() or not oldOK or not int(oldChance,0,100) or\n    not oldImmuneOK or type(oldImmune)~='boolean' then\n  diagnostic('HOLD_TARGET_MELEE_BASELINE_UNVERIFIED')\n  return nil end\n local best=nil\n local ambiguous=false\n for slot=35,38 do\n  if slot~=selected then\n   local x=first[slot]\n   if x and not x.empty and\n      x.resref~=old.resref then\n    local rank=actorRank(actor,x.resref,offhand,'MELEE')\n    if rank and (oldImmune or rank.pips>=oldRank.pips) then\n     local handle=hitProbeItemHandle(actor,slot,x)\n     if not handle then return nil end\n     local hitOK,chance=pcall(hitFn,actor,targetObj,handle,0,false)\n     local immOK,immune=pcall(immuneFn,actor,targetObj,slot,handle,0)\n     if not stable() then\n      diagnostic('HOLD_TARGET_MELEE_ACTOR_OR_TARGET_DRIFT')\n      return nil end\n     if hitOK and int(chance,0,100) and\n        immOK and type(immune)=='boolean' and not immune and\n        (oldImmune or chance>=oldChance+15) then\n      if not best or chance>best.hit then\n       best={slot=slot,resref=x.resref,pips=rank.pips,hit=chance}\n       ambiguous=false\n      elseif chance==best.hit then\n       ambiguous=true\n      end\n     end\n    end\n   end\n  end\n end\n if not stable() or ambiguous or not best then return nil end\n diagnostic('TARGET_MELEE_NATIVE_ADVANTAGE_'..old.resref..\n   '_PCT'..oldChance..'_IMMUNE'..tostring(oldImmune)..\n   '_TO_'..best.resref..'_PCT'..best.hit)\n return {slot=best.slot,resref=best.resref,pips=best.pips}\nend\n\nlocal function combatCandidate(actor,phase)\n"),
("  c=launcher;mode='FAR_LAUNCHER'\n end\n if not c then return nil end","  c=launcher;mode='FAR_LAUNCHER'\n elseif close and not ranged and int(sel,35,38) then\n  -- Target-aware path cannot override an existing ranged->melee rescue.\n  -- Requires observed item-specific native odds and immunity for both slots.\n  local better=targetMeleeSwitch(actor,targetObj,target,a,sel,phase)\n  if better then c=better;mode='TARGET_MELEE' end\n end\n if not c then return nil end")
]
# The string above intentionally contains a Lua newline marker; assert exact source.
edits[1]=(edits[1][0].replace("\\\\n","\\n"),edits[1][1])
for before,after in edits:
 assert p.count(before)==1,(before[:80],p.count(before))
 p=p.replace(before,after,1)
assert p.encode()==child,"Source differs from only three explicit edits"
s=child.decode("utf8")
for token in ("local function targetMeleeSwitch(actor,targetObj,targetId,first,selected,phase)",
              "local better=targetMeleeSwitch(actor,targetObj,target,a,sel,phase)",
              "mode='TARGET_MELEE'","oldImmune or chance>=oldChance+15",
              "rank.pips>=oldRank.pips","int(selected,35,38)",
              "HOLD_TARGET_MELEE_NATIVE_HIT_OR_IMMUNITY_API_MISSING"):
 assert token in s,token
for token in ("EEex_Action_AddSpriteStartedActionListener(",
              "ClearActions(","ExecuteResponseStringAsAIBaseInstantly(",
              "EEex_Action_ExecuteResponseStringAsAIBaseInstantly("):
 assert token not in s,token
assert s.count("EEex_Action_QueueResponseStringOnAIBase")==parent.decode().count("EEex_Action_QueueResponseStringOnAIBase")
assert s.count("rawset(_G,'BGXAI_V4ActionGate'")==1
assert s.count("rawset(_G,'BGXAI_V4ActionRun'")==1
print("PASS V5K exact THREE source-only deltas from immutable V5J #177")
print("V5K SHA256",hashlib.sha256(child).hexdigest())
print("V5K bytes",len(child))
