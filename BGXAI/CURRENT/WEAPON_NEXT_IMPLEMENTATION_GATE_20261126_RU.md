# CRITICAL CORRECTION — 26.11.2026 V3

## 01.12.2026 — IMOEN: TRAP SEARCH IS A PROTECTED TASK; EXACT V5D HOLD GATE STILL UNPROVEN

**Correction / evidence reconciliation:** the prior chat reply described the modal gate as the established exact cause. That wording was too strong and is withdrawn. Canonical state remains `IMOEN_CAUSE_UNKNOWN` / `IMOEN_TRAP_SEARCH_EXPECTED_HOLD`, not a confirmed V5D runtime HOLD. Personal-context retrieval found no current-session `BGXAI_V4R*.log` or V5D runtime report for the 29–30.11 test; only older V4R(7) is available and is a different session.

**Exact source path already present in installed V5D candidate:** DPLAYER BAF requires `ActionListEmpty()` and calls the existing `BGXAI_V4ActionGate`. In `M_BGXAW_V5D_SOURCE_ONLY.lua`, `context(actor,'TRIGGER')` runs before `isolated()` and requires `m_curAction.m_actionID==0`, queued count 0, `m_bNoInterrupt==0`, and `m_bInActionExecution==0`. `isolated()` then checks `ModalState(NONE)` among the peaceful-idle gates. Thus Imoen can be held before the modal check (e.g. movement action 23 / nonempty queue) or by the modal check. The current live session has no actor-attributed snapshot proving which gate fired.

**Historical-only actor evidence (do not promote to current V5D):** older R27/V4R snapshot for actor `139135050`, partyIndex 4, recorded actionRaw 23 (movement), selectedWeaponRaw 10, quickweapon slots 35–38 empty, AROW01 x20 in quiver, 6 backpack items whose individual resrefs were not captured, STR 9, short-sword pips 1, short-bow pips 1. This supports multiple plausible gates and does not prove current backpack candidate eligibility or current V5D callback coverage.

**Engine semantics / safety decision:** BGEE manual says Find Traps remains active until another action is selected, and an action other than movement ends the mode. IESDP defines `XEquipItem` as BGEE script action 385. Therefore issuing `XEquipItem` while `DETECTTRAPS` is active would interrupt the task; do NOT remove `ModalState(NONE)`, add a `DETECTTRAPS` exception, or automatically re-enable Find Traps after equip (that could override a user's decision to stop searching and create a detection gap). Preserve the existing guard.

**Safe operational path:** when the user deliberately wants Imoen's initial gear staged, do it in a quiet interval after manually toggling Find Traps off and after her current movement/action has finished; allow the existing V5D idle path to run, then manually reactivate Find Traps. This is a one-time preparation, not an automatic interruption. It is conditional: if she still does not equip while genuinely idle with the mode off, the cause is not the trap modal alone and must remain `IMOEN_CAUSE_UNKNOWN` until an actor-attributed existing log identifies the next gate/candidate. Do not repeat Khalid tests, reinstall module200, or create module202.

**Current outcome:** no source/runtime code changed; no install, rollback, game write or order sent. Existing V5D #171 / original updater preserved. Existing V5D source test was extended to 18 cases and now explicitly exercises `context()` before `isolated()`: action23 movement, actions105/92/134, queue/noInterrupt/execution holds, action472-only action phase, Imoen slot4 with DETECTTRAPS held, and Imoen slot4 in safe idle with modal off. **SOURCE CI PASS** [run 46473403705](https://github.com/jeleZa112/nwn-xanos-updates/actions/runs/46473403705): all 18 cases pass on Lua 5.3, Lua 5.4 and LuaJIT, plus strict source-delta/BAF checks. This validates only source guard ordering; it does not identify the first live gate in the user's latest EET session or prove an eligible backpack item. The new web/manual references support the safety decision only, not current game state.

Sources: [BGEE manual — Find Traps mode](https://forums.beamdog.com/uploads/FileUpload/05/81c68bc0f572253a76ca721cb81f6a.pdf); [IESDP BGEE action 385 XEquipItem](https://iesdp.bgforge.net/scripting/actions/bgeeactions); [IESDP ModalState trigger](https://gibberlings3.github.io/iesdp/scripting/triggers/bgeetriggers.htm).


## 30.11.2026 — R37 RUNTIME SCRIPT RESREF ATTRIBUTION ADAPTER, SOURCE TESTED

**EXACT DONE SOURCE (NO GAME INSTALL):** the existing `BGXAI_BACKPACK16_PRIORITY_RO_V4.lua` now includes `M.observeR37CurrentScriptResRefRO(sprite,r37)`. It reuses its existing `nativeIdleReadOnce` actor/action/equipment reader plus the existing R37 single-callback schema. The function reads `m_curScriptNum`, `m_curResponseSetNum`, `m_curResponseNum` and two calls to the existing EEex 1.1.7 `EEex_AIBase_GetScriptLevelResRef` API, with 4 raw-context reads and changed-actor/action/queue/equipment/script/response rejection. It maps raw3→CLASS, raw5→GENERAL, raw6→DEFAULT, and does NOT guess a BCS name from an index alone.

**SOURCE CI PASS** on exact [commit 740e6f3](https://github.com/jeleZa112/nwn-xanos-updates/commit/740e6f386dfae42a705a13ab1e4586574f6582b0), [run 46466102619](https://github.com/jeleZa112/nwn-xanos-updates/actions/runs/46466102619), job `weapon-choice-no-game`: **170/170** synthetic V4 tests PASS on each of Lua 5.3, Lua 5.4 and LuaJIT, and the existing V3 test suite also passes. Nine new tests exercise action105, action92, action134, generic script levels, missing native API/response indices, actor/action/weapon/script drift, changing response/queue, changing/empty resref and idle-zero-queue false proof. Existing sources/installed V5D contract and old tests are preserved.

**STRICT PROOF BOUNDARIES:** The new adapter is uninstalled and not wired to a game callback. SOURCE CI proves syntactic/model behavior only; it does not show same-session native script resrefs on the user's EET and must not be reported as such. All returns have `dispatchAuthorized=false`, `gameModified=false`, `ordersSent=0`, and successful synthetic observations explicitly retain `nativeSameCallbackActionOriginVerified=false`, `sameSessionScriptResrefInUserEETVerified=false`, `manualEpsOriginVerified=false`, `safeRoundBoundaryVerified=false`, `activeAttackRoundCompleteVerified=false`. A raw script slot and current response index are not proof of who originally issued the current action, especially when EPS or manual actions can persist.

**PRIOR WORK GATE:** Already done: R37 real active 105→92→134→105 evidence, EEex raw→SCRLEV mapping, V3/V4 universal planner, V5D owner single-bridge preview, R3 BCS native PASS. Minimal missing delta: verified same-session script slot RESREF/response witness and independent manual/EPS/round boundary proof, not another test of module201, another listener, another updater or a new module202. Next action: continue source-only native proof design and reuse the existing R37/EEex callback when a guarded integration is justified; do not request user capture yet. No game commands/files changed.


## 30.11.2026 — SINGLE-OWNER UNIVERSAL V4 COMBAT PREVIEW IN EXISTING SOURCE BRIDGE

**EXACT NEW DELTA, NO NEW EXECUTOR/UPDATER/MODULE:** `M_BGXAI_V4_NATIVE_BCS_ACTION_BRIDGE_SOURCE_ONLY.lua` now has `M.previewExistingV5DSingleOwner(...)`, a pure source-only composition review. It validates the **existing V5D live-status contract**, preserves Player1 manual control and peaceful-idle routing, then for the combat SOURCE path calls the **existing** `BGXAI_BACKPACK16_PRIORITY_RO_V4.lua` methods `reviewReplannedPending` and `composeUniversalQueuedActionCandidate` (no new actor/target scorer). It returns an exact one-action preview only after the pre-existing V4 model and queue/active-action/target checks pass. It never binds/writes `BGXAI_V4ActionGate/Run`, invokes any existing V5D action, queues/executes game commands, registers a listener, or changes game files.

**Eight adversarial SOURCE regression cases** added to the existing `test_backpack16_priority_v4.lua`: V5D idle and Player1 preserved; all NPC party slots 1–5 and both already-equipped/backpack operations use the same source path; active 105/92/134 defer; EPS queue defers; wrong owner/actor/target HOLD; changed winning weapon invalidates pending; missing simulated proof HOLD; global names/queue untouched. These are Lua synthetic tests, **not native EET authority**. **SOURCE CI PASS** on the exact source commit [`660b2bb`](https://github.com/jeleZa112/nwn-xanos-updates/commit/660b2bb54794a9c4f588efaa82470e83a34ee14b): [workflow run 46453511363](https://github.com/jeleZa112/nwn-xanos-updates/actions/runs/46453511363), job `weapon-choice-no-game`, steps `Verify V4 only recommends, never acts` and `Run existing V3 and new V4 on 3 independent Lua engines` both passed. The workflow executes V3/V4 on Lua 5.3, 5.4 and LuaJIT. This is verified source CI only; native EET gameplay remains untested/uninstalled.

**LIMITS STILL OPEN:** This adds only an integration preview API to the pre-existing **uninstalled V4 bridge**; it does not wire the new method into the installed V5D's gate/run and does not make combat action available. Current WeiDU V5D #171, the original updater, its pins, M_BGXAW_V5D source, DPLAYER/BDDEFAI/WTASIGHT and save files are unchanged. No native manual/EPS/attack-round origin, alternate effective APR/THAC0, per-target effects or final response authorizations have been implemented. Future real design must use one owner with V5D idle behavior preserved; do **not** call the source preview from the installed Lua game module without native proof.


## 30.11.2026 — CURRENT-ROUND FINDING / UNIVERSAL PATH / DO NOT RE-TUNE V6

R37 Khalid sequence: seq7 action105/raw3 selectedWeapon12 (bow), seq8 action92/raw3 still selectedWeapon12, seq9 action134/raw5 selectedWeapon35 (sword), seq10 action105/raw6 selectedWeapon35. This trace contains one bow AttackOneRound before the switch; the next AttackOneRound is already with the sword. The user's report of about two extra arrows may be residual shots inside that in-flight round. `queuedActionsRaw=0` is not a safe boundary; V4 `reviewPendingAtBoundary` correctly defers on actionRaw 105/92/134. **Do not change V6/R29 or install the current close-range candidate without direct evidence of a new bow AttackOneRound after contact. Never cancel/clear the current round.**

The R3 BCS candidate uses `Class(Myself,FIGHTER)` and is limited to single-class fighter/kits and monks; it is not universal. Do not widen blindly to FIGHTER_ALL. The universal actor/target V3/V4 planner already exists; continue integrating it with the single V5D-owned LuaAction472 gate. V5D remains peaceful-idle only. The separate V4 bridge shares its globals and lacks native manual/EPS/round + alternate-stat/target proof ports, so do not install it independently or add a second listener.

---

## 30.11.2026 — R37 RAW SCRIPT NUMBER MAPPING RECOVERED

Do not treat `currentScriptNumberRaw` as a BCS filename. EEex `EEex_Debug.lua` maps raw `m_curScriptNum` to SCRLEV (`raw>=3 ? raw+1 : raw`); `EEex_AIBase.lua` maps SCRLEV 4=CLASS, 6=GENERAL, 7=DEFAULT. R37 Khalid trace: action105/raw3 → action92/raw3 → action134/raw5 → action105/raw6; selected weapon changes from bow (12) to sword (35) between seq8 and seq9. The 21-Nov saved-CRE snapshot lists CLASS=BDDEFAI, GENERAL=WTASIGHT, DEFAULT=DPLAYER, but runtime_state_verified=false; same-session resrefs and exact response block are still not proven. ActionSource pointer and manual/EPS ownership remain unknown.

Use this mapping to focus source audit on BDDEFAI→WTASIGHT→DPLAYER, without repeating R37. The current three-BCS candidate must only prevent a new ranged round at a safe boundary; never cancel the current AttackOneRound. A residual shot already inside the in-flight round may complete.

---

## 30.11.2026 — MODULE201 R3 NATIVE PASS; COMBAT INSTALL STILL BLOCKED

Native read-only validation on the user's EET now PASSes for the exact three coordinated candidates: BDDEFAI 1167 blocks, DPLAYER, and WTASIGHT; all decompile/recompile and byte-identical roundtrip checks succeeded. Exact user output records candidate SHA256 values in `BGXAI/CURRENT/00_CURRENT_STATUS.md`. `gameModified=false`, `installed=false`, `ordersSent=0`.

Do not repeat module201/R37 capture or treat native compile PASS as gameplay proof. `actionOriginVerified=false` and `attackRoundSafeBoundaryVerified=false` remain hard holds. The existing preview also inserts guards into WTASIGHT action134/3 blocks, not just action105; audit exact target/action semantics and the F-guard removal in BDDEFAI action149 before considering installation. Continue with the existing source and BCS audit; no new listener/updater/module202.

---
Previous source-only Inventory Prep V1/V2 used **WRONG** `15..34` as backpack. In BG(2)EE 15..17 are QUICK ITEM, 18..33 are **16 backpack** slots, 34 is magical weapon. **Do not use V1/V2 for any executor or install.** Corrected CODE + Lua5.3 offline tests are at `BGXAI/BUILD/WEAPON_INVENTORY_CORRECTED_V3_20261126/`; V3 still source-only, NOT connected to R37, NO active equipment move. Source: BG(2)EE CRE v1 Item Slots https://gibberlings3.github.io/iesdp/file_formats/ie_formats/cre_v1.htm . IMPORTANT: the public `ITMSLOTS.2DA` page is **PSTEE ONLY** (44..47 slots NOT BG(2)EE). `BGXAI_BACKPACK16_R37_RO_V3.lua` requires action/selection/queue/script double check before/after reading 18..33, but cannot prove safe current attack boundary or manual/EPS source. V2 CI denylist regex had an unmatched parenthesis; repaired with selftest, see .github/workflows. V3 local LuaTeX 5.3 after fix: 13/13 mock PASS; GH Actions still pending independent verification. Old entries below are historical, not active implementation authority.

---

# 26.11.2026 — USER PRIORITY CORRECTION: V6 ALREADY REDUCED CLOSE-RANGE SHOTS; ADD INVENTORY-AWARE AUTO-EQUIP

**MOST RECENT USER INSTRUCTIONS, overrides older "remove remaining extra arrow" priorities:** The combat round has a duration; a shot queued/committed inside it may be mechanically impossible to cancel without breaking attacks. Earlier project already optimized this: **V5 observed up to 3 extra close-range shots, V6 installed 21 Nov cut to at most 1 shot then sword**, and R37 real 26 Nov verified autonomous bow→sword. **Do not touch / tune V6 or R29 unless direct evidence shows NEW attack orders AFTER contact**. Stop/ClearActions/cancel queue are not acceptable solutions; 6-second attack round and per-weapon initiative. V6 native DPLAYER two-block patch deliberately vetoes NEW duplicate `AttackOneRound` close range, cannot cancel prior actions. Reference `BGXAI/CURRENT/BGXAI_R29_V6_LINEAGE_REPAIR_20261124_RU.md`, `BGXAI/CURRENT/BGXRANGED7_FUNCTIONAL_DPLAYER_PILOT_RU.md`, live R37.

**NEW SECOND REQUIREMENT:** AI should also **look through inventory/backpack for a more appropriate situational weapon**, not just 2/3/4 quickslots, and autonomously equip it if genuinely better; shield, poisoned attacks, vs-immunity, APR, temporary buffs, target resistances and manual/EPS action preservation matter. Official BGEE IESDP confirms `XEquipItem("HAMM01",Protagonist,SLOT_WEAPON1,EQUIP)` is available; `EquipItemEx` doesn't move item and `FillSlot` can destroy existing slot item, must never use `FillSlot`. Inventory slots 15..34, quick weapons 35..38, offhand 9; class quickslots capacity verified per actor.

**CURRENT COMPLETED SOURCE ONLY / TEST (no game changes):** module `BGXAI/BUILD/WEAPON_INVENTORY_PREP_V1_20261126/BGXAI_WEAPON_INVENTORY_PREP_RO_V1.lua` reuses EEex R2 raw item accessor, scans backpack 15..34, and proposes a verified-model candidate to an **empty permitted** quickweapon slot, no overwrite, uses V3/V4/V5 provenance and extensive fail-closed checks. 18 synthetic Lua tests with no engine action, CI on Lua5.3+5.4 **[PASS 45762553756](https://github.com/jeleZa112/nwn-xanos-updates/actions/runs/45762553756)**. `M.plan` remains source-only advisory `ordersSent=0`, no native live dispatch, no game installed. [Implementation/readiness README](../BUILD/WEAPON_INVENTORY_PREP_V1_20261126/README_RU.md).

**Next concrete engineering**: bridge backpack to existing R37 read-only callback WITHOUT another listener; reuse V3/V4/V5 effective scorer; safety-check *actual* XEquipItem transaction with unique instance/no quest/curse, item preservation, **first only empty quickslot**; later full-slot safe swap. Action origin/manual/EPS/protected queues must be proven; do not send actions/replace items now. One existing `BGXAI_UPDATE.cmd` only, typed approval / backup / last-only WeiDU for future LIVE; no BG Voice RU/BG_EET_RU/UI/save changes. No new real-game test is required from the user at this point.

---

# BGXAI — реальная следующая работа ПОСЛЕ R37 LIVE (26.11.2026)

**Верхний приоритет: улучшить уже РАБОТАЮЩИЙ автономный выбор вооружения; не добавлять ради версии очередного наблюдателя и не ломать R29/V6.** Этот файл — проектное решение / acceptance gates, НЕ новый устанавливаемый патч и НЕ доказательство улучшения в игре.

## Доказанные исходные условия из пользовательской реальной EET

- Игрок давал ручные команды только ДО начала боя, но не в течение боя. Халид сам изменил выбранное оружие с `selectedWeaponRaw=12` (стрелы `AROW01` из `BOW05`) на `selectedWeaponRaw=35` (`SW1H04`), а `SHLD03A` был в offhand-слоте 9 на всех снимках до/после. Нет свидетельств отдельного приказа на щит.
- `BGXAI_R37_CONSOLE_20261126T050555209778Z.log`: seq7 `actionRaw=105` (`AttackOneRound`), selected 12, ammo 20, `currentScriptNumberRaw=3`; seq8 `actionRaw=92` (**`SelectWeaponAbility`**), selected ещё 12, ammo уже **18**, script 3; seq9 `actionRaw=134` (`AttackReevaluate`), selected уже **35**, script 5; seq10 `actionRaw=105`, selected 35, script 6. `queuedActionsRaw=0` во всех, но это НЕ доказательство пустого активного действия. Источник action 92 EPS vs R29 точно не подтверждён (origin UNKNOWN).
- В этом бою был близкий выстрел с **`Дистанция: -8`**, который закончился промахом; другая стрела попала, нанеся 1 метательного урона. Далее меч нанёс **9 рубящего урона**, враг погиб. Значит, конкретная цель улучшения — устранить ИЗБЫТОЧНЫЕ НОВЫЕ стрелковые команды на ближней дистанции, а не прерывать уже летящую стрелу.
- APR selection raw `2` = **2.0 атаки/раунд** для лука, raw `7` = **1.5 атаки/раунд** для меча (декодер проекта уже существует). Нельзя численно сравнивать 7 > 2 или два разных контекста как финальные альтернативы.
- `BGXRANGED6` (DPLAYER.BCS) и `R29` (BDDEFAI.BCS) уже отмечены как установленные в канонической истории; скрипты РАЗНЫЕ, но overlap по поведению. R29 `BGXAI_R29_KHALID_BOW_TO_SWORD.baf` требует `ActionListEmpty()`, `MO_SpellCast`, F guard, class FIGHTER, именно `SW1H04/BOW05/AROW01`, врага в `Range(...,6)`, и выполняет ОДИН `SelectWeaponAbility(SLOT_WEAPON0,0)`. V6 исходный кандидат `BGXRANGED_V6_DPLAYER_CLOSE_GUARD_SOURCE_ONLY.baf` ограничивает два DPLAYER блока с `AttackOneRound` вблизи и НЕ отменяет существующее действие. Отдельная серверная копия .baf с SOURCE ONLY не заменяет факта установленного ранее эквивалентного BCS; состояние сравнивать по уже сохранённым хешам, не верить имени .baf.
- R37 passive LIVE PASS: 12 оригинальных callback и 12 advisory, 12/12 seq+party, 0 malformed, 0 orders, 7 invalidations включая 1 init, `actionOrigin=UNKNOWN`, `safeActionBoundaryVerified=false`. Еще одну копию R37 не устанавливать.

## Этап 1. Локализовать отправителя команды 92 в УЖЕ записанном бою

1. Просмотреть исходники/компиляционные блоки `BDDEFAI.BCS`, `DPLAYER.BCS`, R29 и EPS 18.4 (сохранённые live evidence/технические артефакты, не переустанавливать).
2. `currentScriptNumberRaw` теперь сопоставлен с SCRLEV по исходникам EEex: raw3→SCRLEV4/CLASS, raw5→SCRLEV6/GENERAL, raw6→SCRLEV7/DEFAULT. R37 seq7/8 (105/92) были CLASS, seq9 (134) GENERAL, seq10 (105) DEFAULT. Сохранённый CRE snapshot указывает CLASS=BDDEFAI, GENERAL=WTASIGHT, DEFAULT=DPLAYER, но `runtime_state_verified=false`; это вероятные владельцы, не same-session proof. `actionSourceRaw` недоступен, точный response block и manual/EPS origin не доказаны.
3. Если реальный отправитель уже переключает без сбоя, не дублировать даже новым Lua-перехватчиком. Отдельный unknown source блокирует потенциально конфликтующий активный switch.

## Этап 2. Малое функциональное улучшение без нарушения очереди

- Работать в существующем native BCS/R29-V6 контуре: **раньше предотвращать выдачу НОВОГО ненужного дальнего AttackOneRound вблизи**, но НЕ `Stop()`, `ClearActions()`, `Attack()` и не ускорять переключение путём прерывания уже выполняемой атаки.
- Прежде чем менять threshold 6 / 10, проверить, что BCS trigger обращается к ТОМУ ЖЕ врагу и что он активный/агрессивный, а range/hysteresis не приводит к метанию лук↔меч или бегу в опасный AoE.
- Ручной приказ, EPS heal/buff/cast, погибший/невидимый/дружелюбный target, паника, проклятое или недоступное оружие → **пропуск**, а не принудительное переключение.
- Добавлять только минимальное изменение, которое действительно делает поведение лучше, после source regression и разрешённой установки с внешним backup/WeiDU last-only; до доказательства этих условий **никаких игровых записей**.

## Этап 3. Универсальный выбор оружия для всей партии, а не только Халида

- Переиспользовать существующие V3 priority, V4 effects, V5 APR, NONINTERRUPT, R32 tables, R34 ITM, R35 current selected stats; не переписывать уже готовое. Провести надёжную связку launcher↔ammo, проверку активного класса/кита дуалов и мультиклассов, и фактических effect+APR выбранного/альтернативного слота. Не подменять живые значения офлайн-прогнозом.
- Поддержка дротики ↔ меч, праща + бонусы силы, отравленные боеприпасы, иммунитеты и магические эффекты, THAC0, APR с владением и бафами, штраф близкой дистанции, выбор обороны/щита, экономия расходников.
- Для слабых магов/воров в опасных AoE — предпочтение дистанции/отступления; для устойчивых воинов — ближний бой по сцене, не автоматический преследователь в паутину.
- Пересчёт оценки оружия не останавливает текущую атаку, лечение или каст, а ожидает подлинно безопасную границу действий.

## Порядок/критерий приемки

**Сейчас:** игроку НЕ требуется повторять R37 capture, R29 install или V6 install. Script-level origin частично локализован; продолжать точечный анализ same-session resrefs/response block, target identity и safe next-dispatch boundary по существующим данным. До доказательства EPS/manual ownership и безопасного изменения — CODE/ANALYSIS, не обещать DEPLOY.

**Следующий тест ТОЛЬКО после рабочего, проверенного минимального патча:** отдельный typed install в ТОМ ЖЕ `C:\Games\BG_EET_FOXX_NEW\BGXAI_UPDATE.cmd`; внешняя копия, SHA, WeiDU last-only. Live A/B на сохранении с тем же сценарием: лучник начинает огонь издалека, враг подходит; фиксировать число **новых** стрелковых приказов на дистанции melee и время/порядок `105→92→134→105`, отсутствие лишних выстрелов с `Дистанция:-8`, отсутствие простоя/прерывания уже начатой атаки, правильное использование `SW1H04` и штатного щита, возврат к луку на безопасной дистанции; сравнить с нынешним **исходным** R37. Не обещать ноль потерянных кадров без доступных timestamp/движковых снимков.

**Не трогать:** EET/EPS/пользовательские сейвы, BG_EET_RU, BG Voice RU, working heal/AoE/friendly guard, оригинальный CMD до готового минимального patch и его тестов.

### Документация кодов действий

- IESDP BG(2)EE ACTIONS: https://gibberlings3.github.io/iesdp/scripting/actions/bgeeactions.htm
- Script action 92 = SelectWeaponAbility; 105 = AttackOneRound; 134 = AttackReevaluate.
