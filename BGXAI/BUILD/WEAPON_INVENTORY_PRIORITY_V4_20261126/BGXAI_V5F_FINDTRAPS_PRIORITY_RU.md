# BGXAI V5F — gear owner before Find Traps

**Status:** source-only implementation and guarded module prepared; NOT installed in the user's game.

## Problem and prior work

- Installed gameplay source remains V5E in **M_BGXAW.lua**, WeiDU component **#172**.
- The existing single BGXAI BCS owner is the **EEex_LuaTrigger** / **EEex_LuaAction** pair **BGXAI_V4ActionGate** / **BGXAI_V4ActionRun**, native action **472**, currently audited as the final **BDDEFAI.BCS** block **#1167**.
- V5E intentionally requires a genuinely safe idle state, including **ModalState(NONE)**. Removing that guard or equipping while **DETECTTRAPS** is active could terminate the thief's Find Traps mode. V5F does not change or bypass that safety condition.
- The user's live feedback is authoritative: weapons were already given to Imoen, but she did not equip them. Do not ask for another transfer or repeat Khalid's test.

## Find Traps source evidence

**ACTION.IDS** maps response action **13** to **FindTraps()**.

Two earlier user-provided BCS snapshots show the class-script owner:

| Evidence snapshot | BDDEFAI blocks | FindTraps action13 blocks |
|---|---:|---|
| **BG_EET_AUDIT_02_QUESTS_AI.zip** | 322 | **#297**, BDAI skill mode 1 |
| Older Library **BDDEFAI.BCS**, SHA **86d80953be464a3f10da8e1dc031b907801860b7f1f15b3ea6fb9d25e485f3f5** | 1,057 | **#983** mode 1 and **#1046** mode 2 |

The saved CRE route for Imoen is **override=IMOEN_**, **class=BDDEFAI**, **default=DPLAYER2**. The earlier BCS archive contains no response action13 in **IMOEN_** or **DPLAYER2**; the class script contains the BDAI Find Traps route.

**Current exact baseline:** the later user-supplied **BDDEFAI.BCS** is pinned as SHA256 **2e2d9b44f8ef023a6fa8c5989c78b3682b35b6c9eccd9df0da5d9f022a41527b**, 1,167 blocks. Module202/V5E installation preserved this file and the existing action472 owner. The raw bytes of this exact 1,167-block file were not materialized in this source-authoring session, so no current target block number is claimed. Module203 performs the authoritative exact-SHA, block-count, unique-signature and cross-script checks on the user's installed file before any write; any mismatch is HOLD.

## Minimal delta

V5F moves the **existing final action472 owner block** to immediately before the first known BDAI Find Traps action13 block in **BDDEFAI.BCS**.

- No new BAF block, Lua owner, listener, or updater.
- No change to **M_BGXAW.lua**, **DPLAYER.BCS**, **DPLAYER2.BCS**, **DPLAYER3.BCS**, or **WTASIGHT.BCS**.
- The module scans those scripts and optional **override/IMOEN_.BCS** for an action13 response. If another script can start Find Traps, it stops rather than guessing.
- Existing V5E **ModalState(NONE)**, action/queue/no-interrupt, combat, EPS, panic/helpless, and Player1 guards remain unchanged.
- If Imoen is already in Find Traps mode, the moved block returns false and leaves the mode alone. At a later safe, non-modal idle boundary, the block gets priority before the native Find Traps action; it stages eligible gear through the existing V5E owner. When there is no gear delta, the native script starts Find Traps normally.
- No automatic Find Traps off/on sequence, no action cancellation, no attack orders.

## Relocation invariants

The pure helper:

1. Requires a well-formed BCS envelope and lossless split.
2. Finds exactly one existing action472 owner by both Lua function markers and its idle BCS guards.
3. Finds all action13 response blocks and requires the known BDAI skill-mode/class signature (mode 1/2, ActionListEmpty, OR(3), THIEF_ALL/MONK/SHAMAN).
4. Rejects unknown/duplicate action13 routes, unknown modes, duplicate owners, or owner-position drift.
5. Moves the existing owner bytes before the first Find Traps block.
6. Verifies unchanged block count, byte-identical owner, and byte-identical non-owner blocks in the same relative order.
7. Has no file, network, process, game, or action side effects.

## Test results

- **test_v5f_findtraps_priority_relocate.py**: **17/17 PASS**.
- **test_v5f_module203_static.py**: **7/7 PASS**.
- Full older Library BCS, 1,057 blocks: action13 targets **#983/#1046**; synthetic existing owner moved **#1058 -> #983**; targets become **#984/#1047**; all non-owner blocks remain byte-identical.
- Archived BCS, 322 blocks: action13 target **#297**; synthetic existing owner moved **#323 -> #297**; target becomes **#298**; all non-owner blocks remain byte-identical.
- Python syntax compile: PASS.
- The exact current 1,167-block BCS is intentionally checked by module203 at runtime; it has not been changed or claimed PASS here.

## Guarded deployment

The existing one-file updater receives module **#203** only. If approved and if all exact checks pass, it creates WeiDU component **#173** (**BGXV5F**) by copying the staged, losslessly relocated **BDDEFAI.BCS**.

- Predecessor must be exact V5E component **#172**.
- Game and WeiDU must be closed.
- Install requires the exact typed token inside the module.
- The module creates an external byte-verified backup.
- One WeiDU install call only; no automatic retry or rollback.
- Rollback is last-component-only **#173 -> #172** and requires a separate typed token.
- Gameplay remains **AWAITING_LIVE_TEST** until Imoen is observed equipping while her Find Traps task remains protected.

**No game write, install, rollback, or AI order was performed while preparing this source.**
