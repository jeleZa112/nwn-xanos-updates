#!/usr/bin/env python3
"""Lossless relocation of the existing BGXAI class-script owner before FindTraps.

SOURCE ONLY. No game I/O, no installer, no new BCS/Lua owner.
The guarded module pins and rechecks the exact current user BCS.
"""
from __future__ import annotations
import hashlib
import re
from typing import Any

SCHEMA = "BGXAI_V5F_FINDTRAPS_PRIORITY_RELOCATION_SOURCE_V1"
PREFIX = b"SC\n"
SCRIPT_END = b"SC\n"
MAX_BCS_BYTES = 40_000_000
MAX_BLOCKS = 10_000
MAX_FINDTRAPS_BLOCKS = 4

class Hold(ValueError):
    pass

def sha(data: bytes) -> str:
    if type(data) is not bytes:
        raise Hold("HOLD_V5F_EXPECTED_IMMUTABLE_BCS_BYTES")
    return hashlib.sha256(data).hexdigest()

def split_bcs(raw: bytes) -> list[bytes]:
    """Losslessly split BCS blocks; each block retains its CR terminator."""
    if (type(raw) is not bytes or len(raw) < 15 or len(raw) > MAX_BCS_BYTES
            or not raw.startswith(b"SC\nCR\nCO\n")
            or not raw.endswith(b"CR\nSC\n")):
        raise Hold("HOLD_V5F_BAD_BCS_ENVELOPE")
    starts = [m.start(1) for m in re.finditer(rb"(?:^|\n)(CR\nCO\n)", raw)]
    if not starts or starts[0] != len(PREFIX):
        raise Hold("HOLD_V5F_MISSING_FIRST_BLOCK")
    blocks = [raw[a:b] for a, b in zip(starts, starts[1:] + [len(raw)])]
    if not 1 <= len(blocks) <= MAX_BLOCKS:
        raise Hold("HOLD_V5F_UNEXPECTED_BLOCK_COUNT")
    if PREFIX + b"".join(blocks) != raw:
        raise Hold("HOLD_V5F_NONLOSSLESS_BCS_SPLIT")
    if not blocks[-1].endswith(b"CR\nSC\n"):
        raise Hold("HOLD_V5F_BCS_TRAILER_NOT_ON_LAST_BLOCK")
    return blocks

def _body_blocks(blocks: list[bytes]) -> list[bytes]:
    """Detach only final SC; keep CR, which terminates the final BCS block."""
    if not blocks or not blocks[-1].endswith(b"CR\nSC\n"):
        raise Hold("HOLD_V5F_BCS_TRAILER_NOT_ON_LAST_BLOCK")
    body = list(blocks)
    body[-1] = body[-1][:-len(SCRIPT_END)]
    if not body[-1].endswith(b"CR\n"):
        raise Hold("HOLD_V5F_LAST_BLOCK_TERMINATOR_MISSING")
    return body

def _action_ids(block: bytes) -> list[int]:
    # Response actions only: <weight>AC then <opcode>OB.
    # Trigger records use TR ... OB and therefore cannot false-match.
    return [int(x) for x in re.findall(
        rb"(?m)^(?:100|[0-9]{1,2})AC\n([0-9]{1,4})OB$", block
    )]

def response_action_blocks(blocks: list[bytes], opcode: int) -> list[int]:
    """Return zero-based block indexes containing a response action opcode."""
    if type(opcode) is not int or not 0 <= opcode <= 65535:
        raise Hold("HOLD_V5F_BAD_RESPONSE_OPCODE")
    return [i for i, block in enumerate(blocks) if opcode in _action_ids(block)]

def _skill_mode(block: bytes) -> int | None:
    m = re.search(
        rb'(?m)^16399 ([0-9]{1,2}) [^\n]*"LOCALSBDAI_SKILL_MODE" "" OB$',
        block,
    )
    return int(m.group(1)) if m else None

def find_findtraps_blocks(blocks: list[bytes]) -> list[int]:
    """Find all known BDDEFAI FindTraps response blocks; reject unknown action13s.

    ACTION.IDS maps response opcode 13 to FindTraps(). Known BDAI routes
    carry LOCALSBDAI_SKILL_MODE 1/2, ActionListEmpty, OR(3), and
    THIEF_ALL(205)/MONK(20)/SHAMAN(21) class filters.
    """
    action13 = response_action_blocks(blocks, 13)
    if not action13:
        raise Hold("HOLD_V5F_FINDTRAPS_ACTION13_NOT_FOUND")
    if len(action13) > MAX_FINDTRAPS_BLOCKS:
        raise Hold("HOLD_V5F_TOO_MANY_FINDTRAPS_ACTION13_BLOCKS")
    modes: list[int] = []
    for i in action13:
        b = blocks[i]
        mode = _skill_mode(b)
        if mode not in (1, 2):
            raise Hold("HOLD_V5F_UNKNOWN_FINDTRAPS_SKILL_MODE")
        if _action_ids(b) != [13]:
            raise Hold("HOLD_V5F_FINDTRAPS_BLOCK_HAS_EXTRA_RESPONSE_ACTIONS")
        if (b"16427 0 0 0 0" not in b or
                b"16521 3 0 0 0" not in b or
                any((b"16396 " + str(c).encode("ascii") + b" 0") not in b
                    for c in (205, 20, 21))):
            raise Hold("HOLD_V5F_FINDTRAPS_CLASS_OR_IDLE_SIGNATURE_DRIFT")
        modes.append(mode)
    if len(set(modes)) != len(modes):
        raise Hold("HOLD_V5F_DUPLICATE_FINDTRAPS_SKILL_MODE")
    return sorted(action13)

def find_existing_owner(blocks: list[bytes]) -> int:
    """Find exactly one existing V4/V5 LuaAction472 owner; never add another."""
    hits = []
    partial = []
    for i, b in enumerate(blocks):
        has_gate = b"BGXAI_V4ActionGate" in b
        has_run = b"BGXAI_V4ActionRun" in b
        has_472 = 472 in _action_ids(b)
        if has_gate or has_run or has_472:
            if (has_gate and has_run and _action_ids(b) == [472] and
                    b"16451" in b and b"16427 0 0 0 0" in b and b"16654" in b):
                hits.append(i)
            else:
                partial.append(i)
    if partial:
        raise Hold("HOLD_V5F_PARTIAL_OR_UNKNOWN_LUAACTION472_OWNER")
    if len(hits) != 1:
        raise Hold("HOLD_V5F_EXISTING_BGXAI_OWNER_NOT_UNIQUE")
    return hits[0]

def relocate_before_findtraps(
    raw: bytes,
    *,
    expected_sha256: str | None = None,
    expected_blocks: int | None = None,
    require_owner_last: bool = True,
) -> tuple[bytes, dict[str, Any]]:
    """Move the existing final BGXAI owner before all known FindTraps blocks.

    The owner block itself is byte-identical. Every other block remains
    byte-identical and in the same relative order. No block is added/deleted.
    """
    if expected_sha256 is not None and sha(raw) != expected_sha256:
        raise Hold("HOLD_V5F_EXACT_CLASS_BCS_SHA_DRIFT")
    blocks = split_bcs(raw)
    if expected_blocks is not None and len(blocks) != expected_blocks:
        raise Hold("HOLD_V5F_EXACT_CLASS_BCS_BLOCK_COUNT_DRIFT")
    original_body = _body_blocks(blocks)
    owner = find_existing_owner(original_body)
    targets = find_findtraps_blocks(original_body)
    if require_owner_last and owner != len(original_body) - 1:
        raise Hold("HOLD_V5F_EXISTING_BGXAI_OWNER_NOT_LAST")
    first_target = targets[0]
    if owner < first_target:
        result = raw
        new_owner = owner
        status = "V5F_OWNER_ALREADY_BEFORE_FINDTRAPS_NO_CHANGE"
    else:
        owner_block = original_body[owner]
        new_body = list(original_body)
        new_body.pop(owner)
        # Owner is required to be final, so target indexes do not shift on pop.
        new_body.insert(first_target, owner_block)
        result = PREFIX + b"".join(new_body) + SCRIPT_END
        new_owner = first_target
        status = "V5F_EXISTING_OWNER_RELOCATED_BEFORE_FINDTRAPS"
    after = split_bcs(result)
    after_body = _body_blocks(after)
    if len(after) != len(blocks):
        raise Hold("HOLD_V5F_BLOCK_COUNT_CHANGED")
    if find_existing_owner(after_body) != new_owner:
        raise Hold("HOLD_V5F_RELOCATED_OWNER_NOT_FOUND")
    new_targets = find_findtraps_blocks(after_body)
    if any(new_owner >= i for i in new_targets):
        raise Hold("HOLD_V5F_OWNER_NOT_BEFORE_ALL_FINDTRAPS_BLOCKS")
    original_without_owner = [b for i, b in enumerate(original_body) if i != owner]
    result_without_owner = [b for i, b in enumerate(after_body) if i != new_owner]
    if original_without_owner != result_without_owner:
        raise Hold("HOLD_V5F_NONOWNER_BLOCKS_CHANGED_OR_REORDERED")
    if after_body[new_owner] != original_body[owner]:
        raise Hold("HOLD_V5F_OWNER_BYTES_CHANGED")
    report = {
        "schema": SCHEMA,
        "status": status,
        "originalSha256": sha(raw),
        "candidateSha256": sha(result),
        "originalBytes": len(raw),
        "candidateBytes": len(result),
        "oldBlockCount": len(blocks),
        "newBlockCount": len(after),
        "oldOwnerBlock": owner + 1,
        "newOwnerBlock": new_owner + 1,
        "findTrapsBlocksBefore": [i + 1 for i in targets],
        "findTrapsBlocksAfter": [i + 1 for i in new_targets],
        "findTrapsSkillModes": [_skill_mode(after_body[i]) for i in new_targets],
        "existingOwnerBlockByteIdentical": True,
        "allNonOwnerBlocksByteIdenticalAndSameRelativeOrder": True,
        "blockCountUnchanged": len(blocks) == len(after),
        "newOwnerAdded": False,
        "newLuaOwnerAdded": False,
        "gameModified": False,
        "installed": False,
        "ordersSent": 0,
    }
    return result, report
