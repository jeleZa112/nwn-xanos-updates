## 05.12.2026 — BGXAI V5J (MODULE 207) ONEFILE SOURCE/CI PASS; USER GAME STILL V5I #176

**User live failure:** With the supplied custom test save user saw the expanded inventory, but Khalid fought using fists while the sword remained available; do not request repeating that test. Independently inspected exact local input `BALDUR(4).gam` (SHA256 `fcc7e8d7f0d4b0de6b2b19569e422d54867c4f140746e29254aea56564bd88a2`) and prior modified `BGXAI_KHALID_TACTICAL_SETS/BALDUR.GAM` (SHA256 `8eed1f03b7d7ae9f3871079b512485ab8bd9d8919cce471c1d57994279ead0fe`). In modified GAM, *HALID saved partyIndex=2 has `SW1H04` in quickslot 35, `BOW05` in 36, `SHLD03A` shield9, `AROW01` quiver12, `STAF01` backpack19, six new candidates backpack20–25, CRE saved selected quick weapon index=0. The GAM alone cannot prove what engine selected during the user's failed live fight or whether they manually moved gear after loading.

**Root CODE delta confirmed in installed V5I:** `combatCandidate()` only switched to melee when enemy was close AND current weapon was ranged; an unarmed selected fist (runtime selected slot10) counted as not-ranged and never selected a ready sword. `isolated()` forbids equipment transfer during combat; `manualRearmGate` is intentionally not called to preserve manual overrides. Therefore equipped weapon may remain unused and backpack-only weapon cannot be retrieved in combat by the old path. The previous instruction to test hit chances with all weapon slots empty was incorrect.

**V5J code created & tested:** `BGXAI/BUILD/WEAPON_INVENTORY_HIT_CHANCE_RO_V1_20261205/M_BGXAW_V5J_FIST_RESCUE_SOURCE_ONLY.lua`, SHA256 `86a31b71da06de3fd32a9b40acd2412d7c1ef8f6b20dbfd2b691046db417adac`, 54537 bytes. Exactly four controlled changes from immutable V5I source `2408edfb14b5a79f1b13080b06be85b832c64d8c796b3eb93a60c6f6477879a4`: header, narrowly gated `unarmedIdleRescue(actor)`, existing `prove` additional melee-only rescue candidate, and FIST_RECOVER_MELEE/FIST_RECOVER_LAUNCHER in existing combat selection. Fist recovery only for NPCs, empty action queue and truly idle 0/472 boundary, valid enemy and unique actor-usable weapon; no action cancellation or new listener; Player1 and V5I hit-chance probe remain protected. Cannot promise success mid-attack if the actor never reaches an idle boundary; no forced cancellation.

**ONE protected upgrade prepared:** same `BGXAI_UPDATE.cmd` manifest module207 `BGXAI/UPDATER_V2/BGXAI_MODULE207_V5J_FIST_RECOVERY_GUARDED.py`, SHA256 `7cad8c7b3b581b9539568518759b88832a8b21fa5dd13ddcc1b8b60484b6338c`, 21096 bytes, immutable asset commit `ea11dc6970b7d090c12fbb97ff67586f917491dd`. Requires the user's exact V5I WeiDU last #176, proof/status/hash and current EET binary SHA; guarded next #177, typed approval, backup, last-only rollback available only by separate explicit typed action. No automatic retry or rollback. No second updater, save edit or changes to V5I installed files have occurred.

**CI PASS:** [GitHub Actions 47518490406](https://github.com/jeleZa112/nwn-xanos-updates/actions/runs/47518490406): same source Lua syntax across 5.3, 5.4, LuaJIT; actual closure mock 10 fist/equip safety cases per runtime; previous V5I hit probe 6 regression cases per runtime; static exact four edits/immutable parent; Python guarded module207 proof, source and no-auto-rollback tests; manifest two asset SHA/size tests. All passed. Earlier intermediate fixture failures resolved before the final PASS, without live game writes.

**STATUS:** V5J CODE / CI / single updater manifest READY. USER GAME DEPLOY = NO (V5I #176 remains installed), V5J LIVE = NO. Only next action: close EET/InfinityLoader, run ORIGINAL `C:\Games\BG_EET_FOXX_NEW\BGXAI_UPDATE.cmd`, select `207`, type outer `INSTALL_BGXAI_V5J_FIST_RECOVERY_GUARDED`, choose inner `3` and type `INSTALL_BGXAI_V5J_FIST_RECOVERY_LAST177`. The install option includes its own preflight; do not rerun tests 198–206, do not rollback on HOLD/STOP. After a successful install, ONE meaningful live check with the existing custom save (do not regenerate it, no manual sword removal required) and send only current EEex.log if the fist bug remains. Full target-specific DPR ranking not yet deployed; do not claim it is.

## 05.12.2026 — KHALID TACTICAL SETS TEST SAVE PREPARED

User re-uploaded `BALDUR(4).gam` and `BALDUR(1).SAV`. Exact source SHA256:
- GAM: `fcc7e8d7f0d4b0de6b2b19569e422d54867c4f140746e29254aea56564bd88a2`, 185732 bytes.
- SAV: `86feed636fdf8456397dd4cb1344975d4444232ca5271ffe2d0c944236032695`, 28559 bytes.

Khalid (party record `*HALID`, death variable `Khalid`) had:
`HELM01, CHAN04, SHLD03A, SW1H04, BOW05, STAF01, AROW01(20), POTN08`.
`SW1H04` remains in quick weapon slot 35 and remains the selected baseline; `BOW05` remains in slot 36; shield remains equipped; `STAF01` remains in backpack; `AROW01` stack 20 remains in quiver; potion unchanged.

Added six candidates to Khalid's backpack (inventory cells 3–8), copying 20-byte item records from existing NPC CRE records in this same GAM, with no fabricated resrefs:
- `BOW03` from `*ORAN` — longbow candidate (existing same-GAM resource; use current `AROW01` arrows).
- `AX1H01` from `*AGAIN` — axe.
- `BLUN01` from `*UAYLE_` — club / crushing.
- `BLUN04` from `*ICONI` — mace / crushing.
- `SW1H07` from `*ONTAR` — short sword / piercing.
- `SPER01` from `*ALYG8` — spear / piercing / two-handed.

Tactical groups available in backpack for V5H/V5I evaluation:
- sword + shield: `SW1H04`;
- axe + shield: `AX1H01`;
- crushing one-hand + shield: `BLUN01` / `BLUN04`;
- piercing one-hand + shield: `SW1H07`;
- reach/piercing two-handed: `SPER01`;
- reach/crushing two-handed: `STAF01`;
- ranged longbow: `BOW03 + AROW01`;
- ranged shortbow: `BOW05 + AROW01`.
No candidate was automatically equipped. No gameplay command was sent.

**Binary edit performed only in a separate output copy, not in the source attachment or installed game.** Khalid CRE item count changed 8→14; six 20-byte item records inserted before effects; effects offset and CRE size updated; six backpack slot indices assigned. All affected later GAM CRE offsets and section offsets shifted by +120 bytes. `BALDUR.SAV` was copied unchanged.

Structural validation:
- GAM `GAMEV2.0`, output 185852 bytes, SHA256 `8eed1f03b7d7ae9f3871079b512485ab8bd9d8919cce471c1d57994279ead0fe`.
- All 6 party and 46 non-party CRE entries parsed; CRE boundaries and offsets validated; no overlaps.
- Every non-Khalid CRE byte-identical to original at its shifted offset.
- Khalid CRE byte-identical to original after removing the six inserted item records and restoring the intentionally changed item count/effects offset/backpack references.
- Khalid has 14 inventory items; 14 live inventory slot references are valid and unique; original eight item records preserved.
- SAV archive parses as 6 valid entries and remains byte-identical.
- Delivery ZIP includes `BALDUR.GAM`, unchanged `BALDUR.SAV`, `README_RU.txt`, `KHALID_WEAPON_SETS.json`; ZIP testzip PASS. ZIP SHA256 `bd05863ff671839d61ab50b94dcde6400553804f3ee3f993048482e632def0a4`.

**Status:** `SAVE_EDITED_STRUCTURAL_VALIDATION_PASS_AWAITING_GAME_LOAD`. This is not yet a game-load PASS, not V5H/V5I runtime PASS, and not proof of current installed ITM effect hashes. The five candidate ITMs were compared at basic-field level against the saved older project ITM archive snapshot; this does not replace verification of current installed resources. Do not reinstall modules or run rollback. Next user step: open this separate test save, confirm six new items appear in Khalid's backpack, then provide the V5H/V5I result once; no need to rearrange inventory manually.

**Private save files were not committed to GitHub.** Only this status and hashes are recorded.

## 05.12.2026 — USER WINDOWS V5I #176 STATUS/PREFLIGHT PASS; LIVE TEST NEXT

**Authoritative user console from BG_EET_FOXX_NEW:** same updater listed modules through 206. User entered module206, passed the outer guarded confirmation, then selected inner option `2` (read-only preflight). Result:
`V5I_OPTIONAL_IMMUNITY_INSTALLED_AWAITING_GAMEPLAY`, `installed=true`, `newWeiDUComponent=176`, `gameModified=false`.

**Interpretation verified against module206 source:** `preflight()` calls `status()`; when WeiDU history already ends in exact V5I #176, it returns the installed status directly. It does NOT install. The `installed()` verifier only returns success after checking exactly 176 WeiDU entries; V5I #176 last, V5H #175 immediately before it (and V5G/V5F/V5E preceding); V5I proof schema/status/userApproved/base count/new count; pinned previous/installed Lua SHA; unchanged class BCS and DPLAYER; preserved previous component; existing owner reused; no new owner/listener; stock FindTraps unchanged; probe only on idle trigger; candidates never equipped or selected; optional-immunity gate flag true; baseline snapshot and unchanged-file checks. Therefore the user's local installation of V5I #176 is **confirmed by module status/preflight**, although this particular option-2 invocation made no writes (`gameModified=false`).

**CODE/DEPLOY/LIVE:** V5I source and CI PASS; DEPLOY #176 confirmed locally; LIVE V5I hit-chance measurement still pending. Do NOT repeat module206 install, do NOT run rollback, and do NOT repeat the old V5H test as a blind replay.

**NEXT MINIMUM USER TEST:** Keep V5I #176 installed. Start EET normally through InfinityLoader and load the already-prepared save. Use one NPC companion other than Player1, not in FindTraps/modal mode, with a valid weapon already selected/equipped and one distinct, uncharged, single-ability physical weapon in backpack slots 18..33, not duplicated anywhere in slots 0..38. Let the companion see a hostile enemy while the normal idle trigger can run; do not manually order an attack or weapon switch during the brief probe window. Do not alter Imoen's trap-search mode for this test. Close the game normally and send the current game's `EEex.log` (or lines containing `HIT_PROBE_` / `HOLD_HIT_PROBE_`).

**Expected V5I evidence:** if `EEex.GetWeaponHitChance` exists and accepts the selected/backpack CItems, expect `HIT_PROBE_BASELINE_TARGET...`, one or more `HIT_PROBE_CANDIDATE_TARGET...`, and `HIT_PROBE_BATCH_DONE_TARGET...`. If only optional `EEex.IsImmuneToWeapon` is absent, `HIT_PROBE_IMMUNITY_API_UNAVAILABLE_OPTIONAL` is informational and must NOT veto hit measurement. If the primary API is absent, the specific fail-closed result is `HOLD_HIT_PROBE_HIT_CHANCE_API_UNAVAILABLE`; do not invent hit percentages or a fallback. Preserve any actor/target/state HOLD lines as well.

## 05.12.2026 — V5I OPTIONAL IMMUNITY GATE FIX SOURCE CI PASS; NOT INSTALLED

**GLOBAL PRIOR WORK GATE:** Original V5H user test already completed (see next entry below): installed WeiDU #175, loaded corrected save, Khalid selected SW1H04/slot35, auto-switched bow to sword and killed target. Hit probe returned `HOLD_HIT_PROBE_NATIVE_API_UNAVAILABLE`; source confirmed one AND gate requiring both hit and optional immunity APIs. No further user replay of the same fight or save changes justified.

**NEW SOURCE ONLY:** `BGXAI/BUILD/WEAPON_INVENTORY_HIT_CHANCE_RO_V1_20261205/M_BGXAW_V5I_API_GATE_SOURCE_ONLY.lua`. SHA256 `2408edfb14b5a79f1b13080b06be85b832c64d8c796b3eb93a60c6f6477879a4`, **52,925 bytes**. Derived from immutable module205 V5H source SHA256 `4b149bd7969dddcd435087d037ac607ed374eaa5837324dc2dec5ceca24dcb6b` (52,340 bytes). Exactly four narrowly scoped source edits: source-only header, hit API availability checked separately from optional immunity, baseline immunity `pcall` conditional, candidate immunity `pcall` conditional. `GetWeaponHitChance` missing => `HOLD_HIT_PROBE_HIT_CHANCE_API_UNAVAILABLE` and fail closed; `IsImmuneToWeapon` missing => `HIT_PROBE_IMMUNITY_API_UNAVAILABLE_OPTIONAL` but continue read-only hit measurement if primary API exists. All actor/target/inventory/queue/stability checks, V5G equipment/FindTraps and combat behavior remain untouched.

**NEW TESTS + CI:** `test_v5i_api_gate_static.py` checks exact four-diff transformation from the pinned V5H parent and forbids any new probe engine dispatch/listener; `test_v5i_api_gate_mock.lua` calls actual V5I probe closure with simulated actor state, proving 6/6 cases: hit-only, hit missing, both missing, both available, API throwing, and state drift fail-close. CI [GitHub Actions 47513266982](https://github.com/jeleZa112/nwn-xanos-updates/actions/runs/47513266982) **SUCCESS**, 6/6 on Lua 5.3, 6/6 on Lua 5.4, 6/6 on LuaJIT = 18 case executions; syntax on all 3, parent SHA pinned and exact-diff safety PASS. Workflow `.github/workflows/bgxai-v5i-api-gate-source-only.yml`. Earlier CI [47513214001](https://github.com/jeleZa112/nwn-xanos-updates/actions/runs/47513214001) FAILED in mock fixture because diagnostic dedup used same unspecified actor ID; corrected test to set actual per-fixture `S.currentActorId` (commit `611f95d`); no production-code change due this fixture correction.

**STATUS:** CODE PASS, SOURCE/MOCK TEST PASS; native EET/API presence **UNKNOWN**, DEPLOY **NO**, V5I LIVE **NO**. Actual V5H #175 remains installed, unmodified; no user game, WeiDU, saves, EPS, BG_EET_RU, updater or module205 manifest modified. Existing single `BGXAI_UPDATE.cmd` preserved. Do not claim success for hit scoring, do not equip staff or change Khalid's shield, and do not use unverified immunity field as decision input.

**NEXT MINIMUM STEP:** A future separately approved SHA-pinned last-only V5I guarded deployment would be required to read actual `HIT_PROBE_HIT_CHANCE_API_UNAVAILABLE` vs successful baseline/candidate in EET. Before any new installer, verify actual installed EEex native API availability/namespace rather than assuming `EEex.GetWeaponHitChance` exists. If primary API is genuinely missing, stop and investigate a supported read-only target-specific hit API; do not invent computed hit percentages. No blind repeat of V5H gameplay or automatic rollback.

## 05.12.2026 — USER LIVE V5H #175: GAME LOADED; HIT-PROBE HOLD (API GATE), NO RETEST OF SAVE NEEDED

**Authoritative new user log:** `BGXAI_V4R(9).log`, 141471 bytes, SHA256 `0ed135a3b8b617db7855bb4a4bc86b572fffdf7a4b877468019977877dd9653f`. Keep raw log private; do not commit its personal filesystem paths or full contents.

**CODE/DEPLOY/LIVE:** V5H #175 remains installed per prior typed receipt. EET v2.6.6.0 initialized, actual gameplay and combat were seen. For Khalid `actor=139331661`, `partyIndex=2`: current equipped `SW1H04` at 35, `BOW05` at 36, `AROW01` at quiver12 and shield `SHLD03A` at offhand9. Initial selectedWeaponRaw=35 (sequences 1..4), ranged selection=12 (5..6), final selectedWeaponRaw=35 (7..8). The old raw invalid 65513 was not observed in this runtime trace. Ammunition went 20 -> 18, and combat journal records two ranged misses (one at range penalty -8) followed by sword SW1H04 hit for 5 and enemy death. This confirms playable load/real weapon selection, **NOT** an independent binary before/after proof of the claimed exact six GAM-byte edits.

**STAFF:** `STAF01` was seen by existing V5D actor item scan, but the log has no per-backpack slot mapping: `BGXINV3 backpackPresentCount=2` does NOT identify the second backpack cell. V5D reports `HOLD_ITEM_TWO_HANDED_MELEE_OFFHAND_UNPROVEN_STAF01` because Khalid has offhand shield `SHLD03A`; this is a conservative EQUIP gate, distinct from the read-only hit-chance probe. Do not claim the staff was hit-chance-scored or that a staff item was automatically equipped.

**ACTUAL V5H RUNTIME:** Khalid `HOLD_HIT_PROBE_NATIVE_API_UNAVAILABLE`; another actor `HOLD_HIT_PROBE_SELECTED_OR_DERIVED_STATS_INVALID`. No `HIT_PROBE_BASELINE_TARGET`, `HIT_PROBE_CANDIDATE_TARGET` or `HIT_PROBE_BATCH_DONE_TARGET` occurred in this log. The V5E diagnostic prefix is inherited and is not proof of older V5E installation. Source `M_BGXAW_V5H_HIT_CHANCE_PROBE_SOURCE_ONLY.lua` `probeInventoryHitChance()` checks BOTH `type(EEex.GetWeaponHitChance)=='function'` AND `type(EEex.IsImmuneToWeapon)=='function'`, returning the SAME HOLD if **either** is unavailable. Therefore the log **does not identify which one is missing**; the secondary, unverified immunity API can block the primary hit-chance experiment. This is the first newly demonstrated source gate. The previous 75/75 synthetic success remains valid but did not cover the local EEex namespace contract.

**Separate issue:** one `Error loading menu ... ']' expected near 'icon'` at startup is a UI menu parse error, not proven to cause the hit-probe HOLD; the game continued to combat.

**PRIOR WORK / NEXT MINIMUM DELTA:** Already done = corrected save loaded, initial selected slot 35 proven, V5H #175 installed and live diagnostic returned HOLD. Do NOT request the same saved-file edit, another module205 install, another blind combat repetition, or an automatic rollback. Next source-only step: split API availability diagnostics into `hitFn` and `immuneFn` with no side effects, make optional unverified immunity diagnostic unable to veto hit-chance baseline/candidate measurement if `hitFn` exists; keep full read-only fail-closed inventory/queue/actor/target checks. If hitFn itself is absent, investigate real EEex 1.1.7 exported API and B3AttackInfo contract, without inventing fallback or issuing any combat action. Only then build SHA-pinned same-updater guarded last-only candidate with fresh explicit typed approval for a NEW game modification. Keep current V5H running unchanged until safe candidate exists.

## 05.12.2026 — USER WINDOWS V5H #175 INSTALL PASS; RUNTIME PROBE NEXT

**Authoritative user console from BG_EET_FOXX_NEW:** module205 V5H inner choice `3`, exact typed approval `INSTALL_BGXAI_V5H_HIT_CHANCE_PROBE_LAST175`; result `V5H_HIT_CHANCE_PROBE_INSTALLED_AWAITING_GAMEPLAY`, `installed=true`, `userApproved=true`, `gameModified=true`, base WeiDU #174 → new #175.

**Verified installation invariants:** previous V5G component preserved; previous Lua SHA256 `3a15cbfe332270d07c1db8f53e409f370dd3d0ceaa3f79c836929bbf437c75a2` → installed V5H Lua SHA256 `4b149bd7969dddcd435087d037ac607ed374eaa5837324dc2dec5ceca24dcb6b`; class BCS SHA unchanged `6e24e4ef8bcd2bd5c9ae460ddb9440e58dba2fdfc2d99199ccb90e6cdd9b4a00`; `existingOwnerReused=true`; `newOwnerAdded=false`; `newListenerAdded=false`; `noActionCancellation=true`; `stockFindTrapsScriptUnchanged=true`; `hitChanceProbeOnlyIdleTrigger=true`; `probeCandidatesNeverEquipped=true`; `probeCandidatesNeverSelected=true`; `ordersSentAtInstall=0`; `noAutoRetry=true`; `noAutoRollback=true`.

**Backup:** `C:\Users\Drevo\Documents\BGXAI_BACKUPS\PRE_BGXV5H_t47ojt4x`. Baseline `WeiDU.log` SHA256 `84a1eaafbb26506fd0ca6c85c80942a98316a14e676a8299eabc766a6c30925f`; `chitin.key` `ad67498a222043421c39bcdb2026abf6cdf0fbd160cba51135ab61d6a85d9515`; parent V5G proof `79d2a1e368b813150abc61b63c5c53020921b1aa8bcde2a69913205a9ed91b15`.

**Interpretation:** `candidateImmunitySlotSemanticsVerified=false` remains intentional. `IsImmuneToWeapon` is only logged as raw/unverified using a hypothetical free quickslot; it is not used for filtering/ranking. The actual runtime test is whether `EEex.GetWeaponHitChance` returns valid 0..100 values for backpack CItems.

**NEXT USER TEST:** Keep V5H #175 installed. Start EET through the usual InfinityLoader, load a save, keep BGXAI enabled. Use one NPC companion other than Player1, not currently in FindTraps/modal mode, with a selected weapon already equipped and at least one distinct, uncharged, single-ability physical weapon in backpack slots 18..33 (not duplicated elsewhere in slots 0..38). Let that companion see a hostile enemy; do not manually order an attack or weapon change during the brief probe window. The probe only runs during the existing idle TRIGGER window with empty action queue and no modal/panic/helpless state. Do not disable Imoen's trap-search mode just for this test; use another eligible companion. After the encounter, close the game normally and retrieve `<game folder>\EEex.log`; filter for `[BGXAI V5E]` lines containing `HIT_PROBE_` or `HOLD_HIT_PROBE_`, then send the log or filtered text. Expected evidence: `HIT_PROBE_BASELINE_TARGET...`, one or more `HIT_PROBE_CANDIDATE_TARGET...`, and `HIT_PROBE_BATCH_DONE_TARGET...`. If only HOLD lines appear, preserve those too. No further install, rollback, updater action, or repeated preflight is needed.

**State:** CODE/TEST/SOURCE PASS; Windows PREFLIGHT PASS; DEPLOY #175 PASS; LIVE runtime probe pending. No further code change authorized/needed until the real EEex log is reviewed.

## 05.12.2026 — USER WINDOWS V5H MODULE205 READONLY PREFLIGHT PASS

**User supplied actual console output from BG_EET_FOXX_NEW:** same original BGXAI_UPDATE.cmd verified pinned updater `079ab8fbee0e`; verified `branch-raw` manifest, modules through 205, 201 NATIVE_OUTDIR_R3 pin correct. Module205 outer guarded entry token accepted. Inner choice `2` returned `V5H_READONLY_PREVIEW_PASS`.

**Exact live-machine preflight evidence:** `installed=false`; `previousWeiDUCount=174`; source SHA256 `4b149bd7969dddcd435087d037ac607ed374eaa5837324dc2dec5ceca24dcb6b`; class BCS SHA256 `6e24e4ef8bcd2bd5c9ae460ddb9440e58dba2fdfc2d99199ccb90e6cdd9b4a00`; `probeReadOnly=true`; `probeOnlyIdleTrigger=true`; `newListenerAdded=false`; `gameModified=false`; `ordersSent=0`; `existingOwnerReused=true`; `newOwnerAdded=false`; `probeCandidatesNeverEquipped=true`; `probeCandidatesNeverSelected=true`; `noActionDispatch=true`.

**Interpretation of `candidateImmunitySlotSemanticsVerified=false`: EXPECTED / intentionally unresolved, not a failed preflight.** Both `preflight()` and install receipt explicitly set this false. The candidate `EEex.IsImmuneToWeapon` call uses the first free quickslot as a hypothetical main-hand destination; its slot semantics are unverified. Lua emits `HIT_PROBE_IMMUNITY_RAW_UNVERIFIED...` only. It is diagnostic-only and does not filter candidates, rank/select weapons, or change combat. The actual V5H runtime goal is to determine whether native `EEex.GetWeaponHitChance` returns recognizable target-specific results for unequipped backpack CItems. Do not treat raw immunity as proven.

**State:** user has NOT installed V5H. WeiDU remains #174. No game files modified and no orders sent by preflight. CODE/TEST/SOURCE and Windows PREFLIGHT PASS; DEPLOY/LIVE pending.

**Next action, only with user's deliberate local approval:** close Baldur's Gate and InfinityLoader, run same BGXAI_UPDATE.cmd → module205 → option `3` and enter exact inner token `INSTALL_BGXAI_V5H_HIT_CHANCE_PROBE_LAST175`. This performs one guarded WeiDU component #175 install, reuses existing V5G owner, adds no listener, sends no gameplay orders, and has no auto retry/rollback. If not ready, exit; do not choose rollback. After successful install, collect one actor-attributed in-game report against a hostile target and inspect raw `HIT_PROBE_CANDIDATE_TARGET...` / `HIT_PROBE_BATCH_DONE...` diagnostics. Do not use immunity raw field as a proven result.

# BGXAI — Inventory CItem hit-chance probe V1

Дата: 05.12.2026. Branch: bg-eet-ai.

## Результат

**CODE: SOURCE PASS. TEST: 25/25 на Lua 5.3, 25/25 на Lua 5.4, 25/25 на LuaJIT. DEPLOY: НЕТ. LIVE: НЕТ.**

Добавлен модуль:
- BGXAI/BUILD/WEAPON_INVENTORY_HIT_CHANCE_RO_V1_20261205/BGXAI_WEAPON_INVENTORY_HIT_CHANCE_RO_V1.lua
- test_inventory_hit_chance_ro_v1.lua
- README_RU.md
- workflow .github/workflows/bgxai-weapon-inventory-hit-chance-ro-v1.yml

Initial probe commit: 4c01d0de18c0a49fb37762b2c79c84607452215f. Final expanded source/test commit: 77be52204acb5f0e4a3afac59781fb5a0cc0be8e.
Final CI: https://github.com/jeleZa112/nwn-xanos-updates/actions/runs/47508628742 — SUCCESS, 25/25 x3 Lua runtimes (75/75 total) + static source safety PASS.

## Prior Work Gate

Не дублировались:
- R11 selected-only EEex.GetWeaponHitChance / IsImmuneToWeapon probe;
- R12 target-bound selected-hit crosscheck;
- R37 single existing callback, 39-slot inventory snapshot and native ability-0 evidence;
- R3 current-game ITM/BIFF catalog;
- V4 validateNativeAbility0AgainstR3 and 16-slot planner;
- V5G existing single owner.

## Новая дельта

Один explicit on-demand source-only вызов принимает тот же actor, target, action 105/134, R27 sample, R37 native ability-0 snapshot, R3 metadata и V4 validator. Поддерживаются current-game R3/R37 join и module180 static catalog: для module180 current chitin SHA сверяется, а live inventory map строится только из R37; saved-GAM inventory map не используется как runtime-доказательство.

За один bounded pass:
1. Проверяет same actor/target/action, стабильный выбранный слот, m_bAllowEffectListCall=1, пустую очередь и исходный R27 callback contract.
2. Сверяет R37 top-level slots 0..38 с R3 inventoryRawMap.
3. Переиспользует V4.validateNativeAbility0AgainstR3; допускает только уникальные single-ability physical CItems из backpack 18..33.
4. Отсекает multi-ability, nonphysical, charged/stacked, нестандартные flags и дубли ResRef.
5. Снимает baseline выбранного оружия против той же цели.
6. Для каждого кандидата вызывает EEex.GetWeaponHitChance(source,target,backpackCItem,0,false) — именно это ещё не подтверждено в пользовательской EET.
7. Исследовательский EEex.IsImmuneToWeapon вызов использует первый свободный quickslot как предполагаемое main-hand место. Его slot semantics помечена UNVERIFIED; не использовать это поле как доказанную иммунность.
8. После каждого вызова повторно проверяет actor/target/action, selected weapon, queue, stable-derived-stats gate и raw поля CItem.

Никаких XEquipItem, SelectWeaponAbility, Attack, Stop, ClearActions, item movement, LOCALS/file writes, listener registration, auto-load или второго updater. Изменения в пользовательскую игру и BGXAI_UPDATE.cmd не вносились.

## Что тесты доказывают

Только модельные/source-контракты:
- несколько невыбранных CItem проходят через один batch;
- baseline выбранного оружия и target-specific raw hit chance сравниваются;
- неоднозначные и неподходящие предметы пропускаются;
- дрейф actor/target/action/selection/CItem приводит к HOLD;
- ошибки API дают PARTIAL/HOLD;
- никаких игровых команд или мутаций не производится.

Моки не исполняют реальный native EEex и не подтверждают, что GetWeaponHitChance принимает CItem из рюкзака в установленной EET.

## Следующий шаг

1. Встроить этот модуль как вызываемую функцию в существующий R27 callback owner, не добавляя listener.
2. Проверить, как текущий единый BGXAI_UPDATE.cmd может безопасно передать R3 current-game catalog и V4 source в этот вызов. Не создавать второй updater.
3. Подготовить только typed guarded read-only deployment candidate; не ставить его автоматически.
4. После разрешённой установки получить один actor-attributed report в реальном бою. Успех — API возвращает распознаваемые результаты для нескольких разных backpack CItems по одной цели, при этом selected slot/action/queue/inventory не меняются.
5. Отдельно подтвердить slot semantics IsImmuneToWeapon. До этого иммунность кандидата остаётся raw/unverified.

Полный weapon ranking, APR/THAC0/effects/launcher-ammo, EPS/manual ownership и safe round boundary остаются HOLD.


## V5H — existing V5G owner integration + guarded module205 (05.12.2026)

**CODE/SOURCE + CI PASS. DEPLOY: NO. LIVE: NO.** The standalone R27/R37/V4 probe above remains source-only. For a practical one-time EET runtime check, created a separate V5H source candidate derived from the already user-confirmed V5G owner:

- Source: BGXAI/BUILD/WEAPON_INVENTORY_HIT_CHANCE_RO_V1_20261205/M_BGXAW_V5H_HIT_CHANCE_PROBE_SOURCE_ONLY.lua
- Previous installed V5G SHA256: 3a15cbfe332270d07c1db8f53e409f370dd3d0ceaa3f79c836929bbf437c75a2
- V5H source SHA256: 4b149bd7969dddcd435087d037ac607ed374eaa5837324dc2dec5ceca24dcb6b; bytes 52340.
- It keeps the existing V5G M_BGXAW owner and existing gear/combat behavior. A diagnostic-only batch runs from the existing combatCandidate TRIGGER phase, only while actor is idle, action/queue are empty, derived stats are stable, and a concrete target is resolved.
- It scans unique suitable physical single-ability backpack CItems, obtains selected-weapon baseline and candidate hit chance against the same target, and logs raw values. The probe does not select/equip candidates, clear actions, send attacks, change the queue or register a listener. Existing V5G equipment actions remain as before.
- Candidate IsImmuneToWeapon uses a hypothetical empty main-hand quickslot; slot semantics remain explicitly UNVERIFIED. No ranking or combat decision uses the diagnostic.

**CI:** [run 47510252862](https://github.com/jeleZa112/nwn-xanos-updates/actions/runs/47510252862) SUCCESS. Includes 25/25 tests on Lua 5.3, Lua 5.4 and LuaJIT; V5H syntax pass on all three; static no-new-listener/existing-owner checks; module205 Python syntax/static guards; manifest SHA/size validation.

**Same single updater — module205 added to BGXAI/UPDATER_V2/MODULES_V1.json.**
- Code 205, guarded, approval token INSTALL_BGXAI_V5H_HIT_CHANCE_PROBE_RO_GUARDED.
- Module asset commit: 3302f6e536002c18ee9b7e8a0a88338d1b8c5c82.
- Module script SHA256 bc7dbb066b9f41fc5aa937f4683b9ff0386b77f08169613d78517287aae4de8e, bytes 19727.
- V5H Lua SHA256/size as above.
- Expected transition: exact current V5G WeiDU last #174 → V5H #175. Typed install token: INSTALL_BGXAI_V5H_HIT_CHANCE_PROBE_LAST175. Last-only rollback token: ROLLBACK_BGXAI_V5H_LAST175_ONLY.
- Module205 preflights exact V5G parent proof, current M_BGXAW SHA, class/BCS invariants, game/InfinityLoader closed state, backup path and WeiDU history. Any mismatch = HOLD. No auto retry or auto rollback.
- Only the module manifest was extended; BGXAI_UPDATE.cmd and BGXAI_HUB_V2.ps1 were not rewritten. No WeiDU install, game-file write or rollback has been performed.

### Next user-side step

Run the existing C:\Games\BG_EET_FOXX_NEW\BGXAI_UPDATE.cmd with network access, select module 205, then choose 2 (read-only preflight). Send the resulting JSON. Do not choose install until the preflight result is PASS. If module205 is not listed, do not run another module; the updater may be using its older offline fallback index.


## 05.12.2026 — MODULE205 MANIFEST COMPATIBILITY FIX

**User-side first attempt:** existing BGXAI_UPDATE.cmd loaded local verified index only through 204. Remote branch-raw and branch-CDN manifest both failed with HOLD_UPDATER_V2_INVALID_MODULE_ENTRY; immutable fallback was correctly rejected as stale. User stopped at the menu and did not install anything.

**Root cause:** module205 label contained a comma. BGXAI_HUB_V2.ps1 Check-Index restricts labels to ^[A-Za-z0-9 .:_()/+-]{3,90}$. All other module205 fields were valid. Both pinned assets were confirmed present and identical at immutable asset commit 3302f6e536002c18ee9b7e8a0a88338d1b8c5c82:
- guarded installer: 19,727 bytes, SHA256 bc7dbb066b9f41fc5aa937f4683b9ff0386b77f08169613d78517287aae4de8e
- V5H Lua source: 52,340 bytes, SHA256 4b149bd7969dddcd435087d037ac607ed374eaa5837324dc2dec5ceca24dcb6b

**Fix:** changed only module205 label to V5H read-only backpack hit chance probe existing V5G owner last175. Added strict manifest regression checks mirroring every Check-Index constraint for all entries 180–205. CI https://github.com/jeleZa112/nwn-xanos-updates/actions/runs/47510703853 SUCCESS: 25/25 x3 Lua runtimes; V5H syntax x3; source-only/no-new-listener checks; module205 guarded installer checks; all MODULES_V1 strict schema entries; exact module205 SHA/size checks.

**No updater or game changes:** BGXAI_UPDATE.cmd and BGXAI_HUB_V2.ps1 are unchanged; no WeiDU install, game-file write, order or rollback was run. The stale immutable fallback remains fail-closed by design. Since the branch manifest is now valid and ahead of the user's cached 204 index, the next online run should accept branch-raw/branch-CDN and list module205.

**Next:** rerun the same C:\Games\BG_EET_FOXX_NEW\BGXAI_UPDATE.cmd with network access. Confirm the header says verified branch-raw or branch-cdn index and modules through 205. Select 205 → option 2 only (read-only preflight). Send JSON. Do not choose install until preflight PASS.