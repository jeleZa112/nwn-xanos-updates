# BG Voice RU — каноническое состояние проекта

**CHECKPOINT: R30.14.2 — 2026-12-06 — GITHUB CANONICAL INITIALIZED.**  
**Главный источник актуального состояния:** этот файл в GitHub, ветка `bg-voice-ru`.  
**Предыдущая проверенная точка:** R30.14.1 от 06.12.2026.  
**Текущий приоритет:** проверить английские source WAV SHA только для подготовленных 48 Sound ID и выполнить scene/text duplicate-leak QA. Benchmark пока PROVISIONAL; TTS training и game deployment не выполнены.

---

## 1. GitHub — единственный источник актуального состояния

- Repository: `jeleZa112/nwn-xanos-updates`
- Branch: `bg-voice-ru`
- Canonical file: `BG_VOICE_RU/CURRENT/PROJECT_STATE.md`
- Снимки в ChatGPT Project, старые ZIP/MD/JSON и пересказы чатов не обновляются автоматически. Они могут быть полезными доказательствами, но не заменяют более свежую версию этого файла.
- Старый полный Project snapshot: `BG_VOICE_RU_PROJECT_STATE.md`, 3,843 строки, 433,390 байт, SHA256 `2531c78cff066d5b91b77293b02ece1e8d847c6999ca0e1521c1c66814946c29`. Он остаётся историческим подробным источником в Project, но не является канонической точкой восстановления.

### При старте каждого нового чата

1. Прочитать этот файл из GitHub branch `bg-voice-ru`; записать blob SHA и ссылку.
2. Сверить его с более свежими первичными отчётами, архивами, JSON, SHA256 и решениями пользователя в текущем Project.
3. Продолжить с первого незавершённого действия. Не повторять успешные проверки, генерации, ASR, экспорты или аудиты.
4. Разделять CODE / TEST / DEPLOY / LIVE. Подготовленный код, selftest и ZIP не доказывают Windows runtime, GPU inference или установку в игру.
5. При недоступной истории писать HISTORY_INCOMPLETE / DATA_NOT_AVAILABLE, а не NOT_IMPLEMENTED.

### После каждого существенного результата

1. Перед записью заново прочитать этот файл и использовать его текущий blob SHA.
2. Объединить изменения с актуальным содержимым, сохранить чужие изменения, предыдущие решения, ошибки, отрицательные результаты и SHA.
3. Обновить только этот канонический файл и создать commit в `bg-voice-ru`.
4. Повторно прочитать файл и проверить публикацию. Сообщить ссылку на commit и полный SHA.
5. При неудаче явно сообщить `CHECKPOINT_NOT_SAVED`; не выдавать подготовленный текст за сохранённый.

### Неизменяемые правила

Не менять оригинальные WAV, утверждённые озвучки, установленные игровые файлы, BGXAI, BG EET RU или игровые настройки без отдельного разрешения. Не устанавливать новые кандидаты автоматически. История старых состояний сохраняется коммитами этого файла.

---

## 2. Цель и границы проекта

Создать качественную, узнаваемую русскую озвучку Baldur’s Gate EET/EE и видеозаставок: постоянная идентичность персонажей, контекстная актёрская подача, точный текст, проверенные ударения, естественный темп и сохранение смеха/дыхания/других звуковых событий.

Разделять два независимых контура:
- **GAME VOICE:** игровые Sound ID и библиотека 7,206 реплик.
- **CINEMATIC / VIDEO:** отдельные ключи `movie_id + cue_id`; не объединять их с игровым Sound ID.

Защита: оригинальное английское аудио, существующие Stable/Per_line WAV, принятые человеческие варианты, модели и игровые файлы неизменяемы без отдельного разрешения. Генерация — только отдельные кандидаты; установка — только после отдельного разрешения.

---

## 3. Обязательные политики

### 3.1. MASS SYNTHESIS FIRST

Пользовательское правило `BGVOICE_ELIOT_MASS_SYNTHESIS_FIRST_V1`: приоритет — массовое улучшение системы синтеза, а не бесконечная адресная правка тысяч реплик.

Перед новым тестом/моделью/TTS:
- PRIOR WORK + SUCCESS/FAIL REUSE;
- сохранить лучший ранее подтверждённый baseline и отрицательные контроли;
- применить общий метод к категории ошибок;
- заморозить разнообразный benchmark 30–50 Sound ID с независимым holdout;
- оценить реальные WAV слепым человеческим способом;
- только после доказанного системного результата решать вопрос о редких индивидуальных исключениях.

Не повторять тот же режим, текст, reference, prompt и seed после известного FAIL без нового причинного фактора. Относительное предпочтение A/B не является абсолютным одобрением и не становится автоматически SFT gold.

Каноническая политика: `BG_VOICE_RU/POLICIES/BGVOICE_ELIOT_PROGRAM_SCALE_SYNTHESIS_POLICY_V1_RU.md`.  
GitHub blob SHA проверенной копии: `005f91f62d3400caeb5d325dec89599e68d0fd2e`.  
Исходный policy SHA256: `a18831807725f302e47ab9bf47f6361009e856c48b4bb27ab11d0187f7ec56f2`.  
Machine gates SHA256: `d4d809efaee9b45b68f1cbbe9c6aa7dc9522cc7b7a1d527b953c2b8c72a94cb8`.

### 3.2. PRIOR WORK GATE

До новой реализации или теста обязательно проверить существующий код, обновляторы, отчёты, архивы, receipts и SHA. Зафиксировать: уже сделано → доказательство → что сработало/не сработало → минимальная новая дельта. Не строить параллельные системы и не просить повторно уже доступные данные.

### 3.3. RU-only human review

Пользователь оценивает только русский текст и русское аудио. Нельзя просить слушать, расшифровывать или оценивать английскую речь. Ассистент отвечает за проверку английского источника, смысла, говорящего, имён, перевода и соответствия сцене. Если источник не подтверждён — HISTORY_INCOMPLETE / ASR_HYPOTHESIS_ONLY.

Review policy file SHA256: `443b62880ee7389db3d56c3a65a301eab7f68d9b39ad656adc9364c4c8985554`.

### 3.4. Решения и реестр

Кинематографический JSON — источник истины; Markdown — читаемая проекция. Решения append-only: новые события добавляются, старые не стираются. Защищённые WAV проверяются по точному SHA. `REWORK` относится к конкретному WAV/SHA, а не автоматически ко всему cue.

---

## 4. GAME VOICE — текущее состояние

### 4.1. R30.7 / Evidence Hub R5

Проверенная база:
- 7,206 Sound ID соединены с точным RU text registry, двумя RU WAV SHA и ASR.
- 14,412/14,412 Windows RU SHA сохранены в evidence.
- 759 человеческих review решений сопоставлены: 707 exact selected WAV SHA, 40 без selected SHA, 10 other/special SHA, 2 cinematic records вне игрового реестра.
- 707 selected/alternate pairs имеют provenance; 592 APPROVE exact-SHA, 115 KEEP_* defect, 10 clean multi-axis positive controls, 100 low-ASR concerns.
- 759 относительных решений не являются 759 абсолютными gold labels. SFT gold пока 0.
- Actor-group split: 415 train / 88 dev / 89 test — предварительно; сцены ещё не проверены.
- Исследовательский, непроизводственный logistic relative-selection probe: 65.17% accuracy на 89 test pairs против 51.69% у always-STABLE baseline. Production ranker не сохранён.
- WavLM/ECAPA калибровки не прошли; их предсказания не являются ground truth и не должны автоматически выбирать голос.
- Никаких новых весов модели не обучено. Не запускать GPU training на псевдометках.

### 4.2. R30.9–R30.13 — реальные аудиодоказательства и решения

- R30.9: 14/14 русских WAV и 4/4 английских reference WAV физически SHA-проверены. AERIE09 имеет объективный boundary cue, но пользователь подтвердил естественный конец; не делать auto-fade/cut.
- R30.10: шесть точечных человеческих проверок сохранены. ASR false alarms: AERIE05, AERIE07, OH81736, OH86174. AERIE08 имеет текст-аудио расхождение («Ах-х» vs слышимое «Хм»); не включать в SFT без согласования полного произнесённого текста. Не считать непроверенные ударения подтверждёнными.
- R30.13: Windows archive с 6 новыми generated candidates и 9 blind WAV прошёл SHA 6/6; WAV физически проверены. OH86185: C = REFERENCE_ONLY, человеческая оценка 5/5 и absolute accepted; сохранить как защищённый кандидат/positive anchor, но не устанавливать в игру автоматически. OH85857: все варианты отклонены; пользователь слышит `дЕлами` даже при входном `дела́ми`. OH80870: все варианты отклонены; пользователь слышит `проигранна`; заметка о `Шаар` сохраняется без навязывания нового написания.
- Тот же EN-reference-only / style-prompt A/B повторять нельзя: он не исправил русское ударение и не доказал пользу acting-style.
- Нет обучения весов, нет установки в игру, оригинальные WAV не изменялись.

### 4.3. R30.14.1 — benchmark roster

Из существующего R5 master сформирован source-only пакет:
- `ELIOT_BENCHMARK_48_SOURCE_ONLY_V1_20261206.zip`
- SHA256: `6c541ab4f27759258ba128fc9e2fd85df34c503b4d855478604a5c093425880a`
- 48 реальных Sound ID, 24 voice groups.
- 16 development, 12 provisional holdout speaker-seen, 12 provisional holdout speaker-unseen, 8 protected regression-only.
- 48/48 русских Stable + Per_line исторических SHA найдены в R5.
- English reference SHA не подтверждены независимым источником; scene/text duplicate leakage ещё не проверен. Holdout пока provisional. Benchmark не заморожен и не PASS.

**Следующее действие GAME VOICE:** проверить EN WAV SHA только для этих 48 ID, используя уже существующие файлы/отчёты; затем выполнить scene/text duplicate-leak QA. При отсутствии источника отметить DATA_NOT_AVAILABLE. Не повторять полный 7,206-ID / 14,412-WAV scan, старый ASR, R27–R30 tests, старые A/B или генерации.

---

## 5. ELIOT — архитектура и ограничения

Существующие сильные части, которые следует переиспользовать:
- VoxCPM2 Hi-Fi — основной baseline голоса актёра; true Hi-Fi требует точного EN actor WAV, prompt WAV и human-verified prompt transcript.
- VoxCPM2 Controllable — выборочная актёрская подача; не превращать один хороший пример в универсальный preset.
- Shtorm-VoxCPM2-RU — фонетический диагностический маршрут; положительные примеры сохранять как regression controls.
- RUAccent + curated lexicon + SHA-bound human gate — текстовая/орфоэпическая подсказка, но не доказательство фактически произнесённого ударения.
- Tempo Guard V2 / VAD / word timestamps — read-only сигнал о темпе и временных границах, не автоматическая оценка актёрской игры.
- Faster-Whisper — проверка содержания и примерных временных меток, не подтверждение ударений или качества актёрской игры.
- ECAPA/WavLM — не использовать для автоматического production score после провала калибровки.

Аудит существующих наработок R1 от 04.12.2026: SHA256 `4b0cccfd2add1d41609f10c68add8a869c31d83846fb89a4defc8154547d7dc7`. Вывод: сильная оркестрация/QA и несколько полезных генераторных маршрутов, но подтверждённой универсальной обученной TTS-модели нет. R13 Qwen3 LoRA — технический/CPU selftest, не реальное обучение речи. SODCIN01 G01 V3.1 был реальным GPU экспериментом, но провалил timing gate; не считать готовой озвучкой.

---

## 6. CINEMATIC / VIDEO — отдельный контур

### 6.1. Источники и правила

- JSON registry: `BGVOICE_CINEMATIC_DECISION_REGISTRY_V1.json`, version 1.0.4, updated 2026-12-03; SHA256 `c6f9361a5b8b0572ef1b24e0c98f3630a17e4b86eda117ed57b9e137b837ef93`. JSON — source of truth; Markdown projection SHA256 `ab6d02e10b8c7e71fa4ed610571a43f729a0fe80ad85a0d98c8315974b6c2834`.
- Movie state snapshot SHA256 `ff1dafcc7d6109acb0576cc76285242367086248a0db96bed0f8afc956f3ed45`; updated document's latest section is 2026-12-03.
- Эталон качества snapshot SHA256 `5cc9e92f8140b9871da02183acba80f72ab9765d5f4cd08389e68a468b70f153`; это стандарт качества и исторический контекст, но не замена текущим LIVE receipts.
- Original SODCIN01 OGG archived source SHA256 `544bbd8880e9fdd7065e72ec0922a902d8d72db561151bf8656250071f0e5aac`; archived source verified. Current live game WBM not verified.
- 11 historical English ASR hypotheses are hypotheses only, none human-verified. Exact approved Russian subtitle text was not recovered; local Lua strrefs are candidates only. Final mix not approved; game install not allowed; final TTS not allowed.

### 6.2. SODCIN01 cue protection

- G02 narrator B pilot SHA `7c5b747e0ae3a2c778b5d6890d14a46bb493960d0e2398a2fc59170c9b4756ff`: approved as voice-reference pilot only, not final film approval; text remains HOLD.
- G03 OLD_RU, G04 V3_C, G05 NEXT4_PHONETIC, G06 OLD_RU, G09 OLD_RU are protected user-selected takes; do not regenerate.
- G08 voice accepted, but text not approved.
- G10 REWORK_STRESS applies to a specific old candidate; do not generalize to the entire cue.
- G01 has a tentative user preference; ACCENT_A ACTING rework package is source-only and awaits Windows GPU run. Package SHA256 `18e3818a381cd428690a8cb72605f5c09d08822b7d91a30b6ec23ec8b262e39a`. No actual generation or human approval from this package yet.
- G07/G11 variant-level preference events do not establish an exact approved take/SHA; do not infer one.
- Registry next safe action: run only the prepared G01 retake using existing QWEN5_RUNTIME, then audit actual WAV SHA, ASR/word timing, spoken stress and Russian human listening. No game write, final mix or automatic approval.
- RU-only review: user sees Russian text/audio only; assistant owns all English source and transcript QA.

---

## 7. Protected decisions and known negative results

- Preserve the 759 relative review decisions and their event history. Do not convert APPROVE into absolute gold.
- Preserve positive anchors: OH86185 accepted new candidate; OH94242-B strong controllable example; OH80325, OH86187, OH81736-A, OH89882-A, OH86174-A positive examples; OH80338-A near-ready but acting lower.
- OH85857 Shtorm C remains a useful phonetic positive control for `дела́ми`; a different EN-reference-only route failed. Do not erase either result.
- OH80870 Shtorm C remains a positive diagnostic control; later VoxCPM2 candidates were rejected. Keep the distinction.
- IMOEN75 is a protected approved voice reference; do not replace.
- KHALD11: user preferred old Stable; Hi-Fi is not a universal winner.
- Sarevok: Per_line selected for D1SARE01, D1SARE02, SAREVO09; SAREVO09 adult reference, D1SARE01 supplemental. D1SARE02 word «одного» requires checking without changing voice identity.
- AERIE09: objective endpoint cue remains in metrics, but user heard a natural complete ending; no automatic edit.
- Keep ASR false alarms and text/audio mismatch records; do not silently normalize them.
- No new TTS model weights, no SFT gold, no game deployment.

---

## 8. Source snapshots and provenance

These are historical/supporting Project files, not live mirrors. Compare their content only when relevant; this canonical file remains the current status source.

| File | SHA256 | Role |
|---|---|---|
| `BG_VOICE_RU_PROJECT_STATE.md` | `2531c78cff066d5b91b77293b02ece1e8d847c6999ca0e1521c1c66814946c29` | Full 3,843-line R30.14.1 source snapshot |
| `VIDEO_PROJECT_STATE_CURRENT_UPDATED_2026-12-03.md` | `ff1dafcc7d6109acb0576cc76285242367086248a0db96bed0f8afc956f3ed45` | Cinematic/video history |
| `BGVOICE_USER_REVIEW_POLICY_20261202.md` | `443b62880ee7389db3d56c3a65a301eab7f68d9b39ad656adc9364c4c8985554` | RU-only user review rule |
| `BGVOICE_CINEMATIC_DECISION_REGISTRY_V1.json` | `c6f9361a5b8b0572ef1b24e0c98f3630a17e4b86eda117ed57b9e137b837ef93` | Cinematic append-only decision source |
| `BGVOICE_CINEMATIC_DECISION_REGISTRY_V1_RU.md` | `ab6d02e10b8c7e71fa4ed610571a43f729a0fe80ad85a0d98c8315974b6c2834` | Human-readable registry projection |
| `ELIOT_EXISTING_WORK_AUDIT_R1_20261204.md` | `4b0cccfd2add1d41609f10c68add8a869c31d83846fb89a4defc8154547d7dc7` | Existing-work audit; superseded where newer R30 evidence exists |
| `ЭЛИОТ_ЭТАЛОН_BG_VOICE_RU.md` | `5cc9e92f8140b9871da02183acba80f72ab9765d5f4cd08389e68a468b70f153` | Quality standard / historical decisions |

---

## 9. Current resume actions

### Main game voice — first action
Verify English-reference WAV SHA for only the 48 Sound IDs in `ELIOT_BENCHMARK_48_SOURCE_ONLY_V1_20261206.zip`, then scene/text duplicate-leak QA. Reuse existing Windows files and receipts. If unavailable, mark DATA_NOT_AVAILABLE. Do not rebuild the 48-ID roster or rescan the full 7,206-ID corpus.

### Cinematic — separate queue
The prepared SODCIN01 G01 retake package is source-only. Do not claim Windows GPU generation, approval, final mix or installation. If the user asks to continue this queue, use the existing package and QWEN5_RUNTIME; do not regenerate protected cues or expose English audio to the user.

### Global no-repeat / no-write rules
No repeated R30.13 EN-reference-only/style A/B. No full 14,412-WAV ASR. No model training on current pseudo-labels. No game write. No original WAV edits. No new parallel updater. Keep all new candidates isolated and SHA-bound.

**Resume status:** `R30.14.2 = GITHUB_CANONICAL_CREATED + R30.14.1_RECONCILED + 48_ID_EN_SHA_AND_SCENE_LEAK_QA_PENDING + CINEMATIC_G01_SOURCE_ONLY + NO_SFT_GOLD + NO_TTS_TRAINING + NO_GAME_WRITE`.


---

## 10. R30.14.3 — SODCIN01 G01 ELIOT R4 prepared; runtime pending (2026-12-06)

### 10.1. Prior-work reconciliation

Latest user goal: continue Russian video-intro translation/voice work. Immediate active cue remains `SODCIN01_G01`, because its Russian voice is the current unresolved human review item. Other SODCIN01 cues retain their existing protections and text-approval HOLDs; do not regenerate protected takes.

Recent human decisions:
- V4.3.1 remains the best user-preferred G01 voice/rasp baseline, but its Russian prosody has unwanted sharp/high emphasis on some words.
- V4.7 rejected by user ("хуже всех").
- ELIOT Hybrid R1 A/B did not beat V4.3.1.
- Prosody R2 A/B held for lexical/ASR mismatch.
- R3 D rejected by user because two different voice identities were joined in one sentence.
- A processed V4.3.1 smooth preview was supplied but is NOT user-approved.
- Explicit requirement: no cross-generation speech joins; one narrator identity and one continuous speech take.

### 10.2. R4 package — verified artifact, not generated audio

Exact package present in current workspace:
`ELIOT_BGVOICE_G01_ONE_VOICE_R4_WINDOWS_RUN_20261206.zip`

- ZIP SHA256: `6049756bcdb91068a7736aed6c8f9323dfaa21bb9f41d5004ed956fc1e2b1236`.
- ZIP CRC: PASS; 13 entries.
- Python compile of `RUN_ELIOT_G01_R4.py`: PASS.
- Code SHA256: `b975aa1a0ca0aea07ac4e7c25d4fa50bb650ec5a8849d00ef356cad9b5df4843`.
- Plan SHA256: `6ecc101afa5da0d2445c09ac5c0ebac8340b163d4dcd75903de96abccf6440a5`.
- Three full-sentence same-reference speech candidates: A controllable, B Hi-Fi, C reference-only. Same locked V4.3.1 voice reference; no foreign G04 voice prompt; no speech stitching.
- Separate same-reference experimental chuckle generation. This is unproven: literal words / spoken "хе-хе" instead of nonverbal chuckle are failure; generated laugh never auto-approved. Original SAREVO40 chuckle remains immutable comparison control.
- Candidate review only. No game/movie writes, no overwrites, no downloads, no model installs.
- Package contains only locked input/reference WAVs and internal EN QA cue; **no generated output WAVs**. Thus Windows RTX 4060 runtime and all new audio remain PENDING.

### 10.3. Next action

User needs to run this existing package once on Windows:
1. Extract to a new isolated folder.
2. Run `START_HERE.cmd`.
3. Send the generated `SEND_TO_CHATGPT_ELIOT_G01_ONE_VOICE_R4_*.zip` report from Downloads.
4. Audit receipts and SHA for each output, Russian lexical content, word timing, speech duration <= 5.06 s, total <= 6.60 s, pitch diagnostics, voice continuity by listening, and whether synthetic laugh is truly nonverbal.
5. Present Russian-only blind listening options. Never ask the user to review English audio.
6. Preserve V4.3.1 and original chuckle. Do not claim R4 success until real GPU output and human review.

### 10.4. Status separation

- CODE: R4 package and runner prepared; compile PASS.
- TEST: static ZIP/code checks PASS; dummy orchestration only per build audit, not acoustic proof.
- DEPLOY: not done.
- LIVE: no game or movie files changed.
- TTS/GPU: not run in current environment.
- Human approval: none for R4.

**Resume status:** `R30.14.3 = CINEMATIC_SODCIN01_G01_R4_PACKAGE_READY + WINDOWS_GPU_RUN_PENDING + NO_NEW_WAV + NO_FINAL_MIX + NO_GAME_WRITE`.


---

## 10. R30.14.2 — 48-ID EN SHA capture and leakage screen (2026-12-06)

**Input evidence:** user-run read-only archive `SEND_TO_CHATGPT_ELIOT_48_SOURCE_QA_20261206_210829.zip`; archive SHA256 `aae822f14cf3429002301a8c9384bf2ae3be523dced9a843e63be172be38f711`. ZIP CRC PASS; all 7 entries listed in `SHA256_MANIFEST.json` independently match. The source R5 archive SHA matches `794fb3a281e27f2865c538ad12cd5b5a59fe9a26d21c3b56f2d256ee0015edfc`; benchmark roster ZIP matches `6c541ab4f27759258ba128fc9e2fd85df34c503b4d855478604a5c093425880a`.

### 10.1 English reference WAV — captured, not retroactively pre-verified
- 48/48 selected Sound IDs have a resolved EN WAV path, captured live SHA256, R5 byte-size match, and readable WAV header.
- 48 unique paths and 48 unique audio SHA256; no exact audio duplicate in the 48-ID roster.
- All 48 are mono, 16 kHz, 16-bit PCM in the reported headers.
- **Important distinction:** R5 did not contain an expected per-cue English audio SHA. This run records a new current Windows SHA baseline and confirms path/size/header; it does not compare to an older expected EN WAV SHA. `registry_english_source_sha256_not_en_reference_sha256` is not an audio SHA and must never be substituted.

### 10.2 Text/audio duplicate screen
- Reported cross-split exact EN audio duplicates: 0.
- Exact EN text pairs: 0; near EN text candidates: 0; exact RU registry-text pairs: 0.
- These are exact/near lexical and exact-audio screens only; they do not prove semantic or scene independence. Russian registry text remains unverified as actually spoken for 48/48; SFT gold remains 0.

### 10.3 Timecode/scene coverage — HOLD, with a console count correction
- The two discovered copies of `V7_ORIGINAL_TIMECODES.csv` are byte-identical (493,726 bytes; SHA256 `fd4d6d22d86e061f9207d89d772a6e00f54e88674f7fc199d523e1516562aeda`; 2,113 rows). The two copies of `VOICE_OWNER_AUDIT_V2.csv` are byte-identical (5,473,555 bytes; SHA256 `87c95ac22a20ff4b7098dcf536b29147595b94b7f4e13bd2a5e9bc1bcaff32d2`; 16,035 rows).
- V7 schema has `character, video, number, resource, english_start_s, english_end_s, ...`; no explicit scene ID. The audit file has `strref` and ownership fields, but no scene/time columns. Source discovery reports schema detection as not usable for a complete scene map; scene IDs found: 0.
- **Correct coverage:** 34 total roster IDs have start/end timecodes, of which 3 are regression-only. Therefore only **31/40 development+holdout IDs** have start/end timecodes (development 13/16, speaker-seen 8/12, speaker-unseen 10/12); **9/40 remain unmapped**: `D1SARE01, IMOENJ50, OH102426, OH80894, OH81461, OH82465, OH88056, PPDRIM07, VICONIB3`. The console line `TIME_MAP_IDS: 34 / 40 non-regression target` overstates coverage; the JSON and row-level files support 31/40, not 34/40.
- No scene IDs are present for any of the 40 development/holdout targets. Scene-level leakage is therefore **not cleared**.
- One cross-split proximity flag: `IMOEN74` DEVELOPMENT → `IMOEN75` REGRESSION_ONLY, same `NPC_IMOEN_EN.mp4`, gap 0.45 s; intervals do not overlap. This is a candidate adjacency, not proof of same narrative scene. AERIE95/AERIE96 are also 0.45 s apart in the same video but both are DEVELOPMENT (within-split, not a holdout leak). Among the 31 time-mapped development/holdout IDs, no same-video development↔holdout overlap or <5 s adjacency was found; this cannot clear the 9 unmapped IDs or the absent scene map.

### 10.4 Gate verdict and next minimal step
- `EN_SHA_CAPTURED_48_OF_48` / `EN_SIZE_MATCH_48_OF_48` / `WAV_HEADER_READABLE_48_OF_48` / `48_UNIQUE_EN_SHA` / `LEXICAL_DUPLICATE_SCREEN_ZERO_FLAGS`.
- `SCENE_LEAKAGE_HOLD` / `TIME_MAP_31_OF_40` / `SCENE_ID_0_OF_40` / `RU_SPOKEN_TEXT_VERIFIED_0_OF_48` / `SFT_GOLD_0` / `FIRST_PASS_ACCEPTANCE_NOT_MEASURED`.
- **Benchmark remains PROVISIONAL and NOT FROZEN.** Do not start model A/B as if the holdout were fully independent; do not train; do not run TTS; do not regenerate or edit source WAVs.
- Next safe step: targeted read-only discovery of existing scene/timecode metadata for the 9 unmapped development/holdout IDs and any explicit scene identifiers in the existing `03_TIMECODES_AND_REPORTS` source folder. Use only the 48-ID roster/40 non-regression targets; no 7,206/14,412 full scan. If no source exists, record `DATA_NOT_AVAILABLE` and keep scene gate HOLD. Correct the console summary to 31/40.

**Safety receipt:** TTS=False; model loading=False; GPU=False; audio written=False; source modified=False; game accessed/modified=False; Russian WAV rehashed=False; full-corpus scan=False.

**Game Voice resume status:** `EN_SHA_48_CAPTURED + EXACT_DUPLICATE_SCREEN_CLEAN + TIME_MAP_31_OF_40 + SCENE_ID_0_OF_40 + BENCHMARK_NOT_FROZEN + TARGETED_SCENE_METADATA_DISCOVERY_NEXT + NO_TTS + NO_TRAINING + NO_GAME_WRITE`.

### 10.5 Prepared next step — targeted scene metadata discovery
- Prepared `ELIOT_SCENE_METADATA_DISCOVERY_V1_20261206.zip`; SHA256 `10b57e3d98c7cf4f206edf72d5ff9a9e9b817c697c9c96b2c85b7765e9848096`.
- Scans only metadata extensions CSV/TSV/JSON/JSONL/TXT/MD/LOG/XML/YAML under the existing `03_TIMECODES_AND_REPORTS` directory and matches only the already selected 48 IDs. It does not open WAV/MP4/OGG/archives or scan the 7,206/14,412 audio corpus.
- Script syntax check PASS; synthetic read-only tests PASS for tab-separated V7-style `resource` ID + start/end + explicit `scene_id`, and for target IDs inside JSON arrays. CSV delimiter handling corrected for tabs. This is CODE + synthetic TEST only; it has not run on the user's Windows data yet.
- **Next action:** user runs `START_SCENE_DISCOVERY_READONLY.cmd` and returns the ZIP from `OUTPUT`. If no explicit scene metadata exists for the remaining targets, record `DATA_NOT_AVAILABLE`; keep the scene-leakage gate HOLD.



---

## 11. R30.14.4 — SODCIN01 G01 R4 real CUDA run; detailed report pending (2026-12-06)

### 11.1. Runtime receipt from user console

- R4 self-test PASS; source SHA256 gate PASS.
- Same-voice, one-uncut-speech generation per candidate PASS.
- Separate synthetic laughter experiment PASS as a generation step only.
- Earlier preferred V4.3.1 F0 rise reproduced: 6.76 semitones (diagnostic observation; not a voice-quality verdict).
- No game/movie writes PASS.
- Real local VoxCPM2 model loaded once on CUDA device cuda:0, dtype bfloat16. Model snapshot: 32279effe8c19989596f05d353d1447f51d9e915.
- User console report: SEND_TO_CHATGPT_ELIOT_G01_ONE_VOICE_R4_20261206_132614_512012.zip
- Report SHA256: aa18db51b7576e57b29a3b6fe4c9f84175cda869a889f22355239cc38fe3035b.
- The report ZIP itself has NOT yet been attached/inspected in this chat. Do not claim its contents were audited.

### 11.2. Speech results (console summary only)

- A: 5.44 s, WER 0.1111, SAFE_HOLD. Target duration is 4.20–5.06 s; A is over max.
- B: 4.48 s, WER 0.1111, SAFE_HOLD. Duration is inside range, but status still HOLD.
- C: 3.84 s, WER 0.1111, SAFE_HOLD. C is below min duration.
- WER ceiling in plan is 0.25, so 0.1111 alone does not explain SAFE_HOLD. The runner also requires every critical token and a permitted SAREVOK name variant; it can additionally HOLD on ending F0 warning. Exact ASR tokens, candidate F0, detailed hold reasons and timing JSON are in the missing run report and must not be guessed.
- B is currently the only duration-compliant speech candidate, but it is NOT cleared for human review until its lexical/ending gates are inspected in the actual report.

### 11.3. Laughter

- Same-reference synthetic laugh generation completed.
- Console status: LAUGH_SAME_VOICE_GENERATED_EXPERIMENTAL_NOT_VALIDATED.
- This is not proof that the output is a natural nonverbal chuckle. Must inspect actual laugh WAV and ASR laughter QA; human listening remains mandatory.
- Original SAREVO40 chuckle remains immutable control.

### 11.4. Next action — exact missing evidence

User to attach the existing Windows report:
SEND_TO_CHATGPT_ELIOT_G01_ONE_VOICE_R4_20261206_132614_512012.zip
Expected location on user's PC: Downloads.

After receipt: verify ZIP CRC and SHA; inspect RESULTS, QA, logs, actual A/B/C WAVs, exact ASR token lists, candidate F0 diagnostics, duration and laugh ASR. Then prepare the smallest targeted next run only for the failed gates. Do not repeat successful source checks or full R4 generation without evidence.

### 11.5. State separation

- CODE: R4 runner/package verified; package ZIP SHA256 6049756bcdb91068a7736aed6c8f9323dfaa21bb9f41d5004ed956fc1e2b1236.
- TEST: static package checks PASS; real Windows CUDA inference occurred; speech/laugh output QA remains HOLD.
- DEPLOY: not done.
- LIVE: no game/movie write.
- Human approval: none for R4 candidates.
- Original/approved WAVs: protected and unchanged.

**Resume status:** R30.14.4 = REAL_CUDA_R4_RUN_CONFIRMED + A_DURATION_FAIL + B_DURATION_PASS_BUT_OTHER_GATE_HOLD + C_DURATION_FAIL + SYNTH_LAUGH_EXPERIMENTAL_PENDING_QA + RUN_REPORT_ZIP_PENDING.


---

## 12. R30.14.5 — R4 report fully audited; no approved candidate (2026-12-06)

### 12.1. Report integrity

- Uploaded report: \`SEND_TO_CHATGPT_ELIOT_G01_ONE_VOICE_R4_20261206_132614_512012.zip\`.
- ZIP SHA256 verified: \`aa18db51b7576e57b29a3b6fe4c9f84175cda869a889f22355239cc38fe3035b\` (matches prior console receipt).
- ZIP CRC: PASS; 13 entries.
- Real generated WAVs extracted and verified against \`GENERATION_RECEIPT.json\`:
  - A speech SHA256 \`895dfd4acd533b4121009b36721d00803d055f22916ea5f0c2bf2eb5ce7f81fa\`, 5.44 s.
  - B speech SHA256 \`da383205dc482723a1f523c134ac601ef99798970dff82da8d165b3eaa0cb5fa\`, 4.48 s.
  - B + original chuckle SHA256 \`3345f3e6e97580c665e37663ad999b6f6fc5ae7ea50f8dbd54f33df2effbdfa9\`, 6.02 s.
  - C speech SHA256 \`1e8191b0e5d5b8f219ed02d4203d2df922c5b7a0b5ba5f70f3add69778a0dc7a\`, 3.84 s.
  - Synthetic laugh SHA256 \`6c059b1ff579dfa51e4f702c7c1c9c67b5a9822ab9e41a4346659135e7168de1\`, 13.12 s.
- WAVs are 48 kHz mono PCM. Actual run used local VoxCPM2 CUDA; no game/movie write.

### 12.2. Exact SAFE_HOLD causes

- A: \`TIMING_OUTSIDE_4p20_5p06_SPEECH\`; 5.44 s, pitch end-minus-start +1.64 semitones, no F0 warning. Too long.
- B: \`ENDING_F0_STILL_RISES\`; 4.48 s and timing gate PASS, but pitch end-minus-start +4.42 semitones, end P90 271 Hz, F0 warning true. This reproduces the unwanted bright/rising ending and correctly remains HOLD.
- C: \`TIMING_OUTSIDE_4p20_5p06_SPEECH\`; 3.84 s, pitch end-minus-start -1.42 semitones, no F0 warning. Too short.
- All speech ASR outputs have WER 0.1111, with one systematic ASR token difference: expected \`саревок\`, actual \`соревок\`. This may be ASR spelling normalization rather than a real spoken-word error; human Russian review is required. Word timing exists for all candidates.
- All candidates used the same locked \`V4_3_1_RU_SPEECH_VOICE_REFERENCE.wav\`; no cross-generation speech splice occurred. Human approval remains false.
- B + original chuckle total 6.02 s is within the 6.60 s cue limit, but inherits B's F0 HOLD; not an approved final take.

### 12.3. Synthetic laugh result

- Generated separate same-reference laugh, but duration is 13.12 s and \`duration_ok=false\`.
- ASR status: \`INCONCLUSIVE_ASR_FAILED_2_\`.
- Status remains \`SYNTHETIC_LAUGH_TEST_PENDING_HUMAN_NOT_APPROVED\`. It is not a validated nonverbal chuckle and must not replace original SAREVO40.
- Do not rerun a full laugh synthesis blindly. First inspect the laugh WAV / generator settings and determine why it produced 13.12 s; next attempt should be a bounded short nonverbal chuckle with explicit duration stop, but only after prior-work review of the existing laugh generation path.

### 12.4. Listening review package

- Created Russian-only review bundle: \`ELIOT_G01_R4_RU_REVIEW_VERIFIED_20261206.zip\`.
- Bundle SHA256: \`d2b68b51445b5d506bf4b052fdd6dcfd3aff2d6e1dff074f21be7cf1e3d068aa\`.
- Contains A/B/C speech, B+original chuckle, synthetic laugh experiment, status, receipts, ASR JSONs, SHA manifest and RU-only HTML player.
- This is a listening/review bundle, not an approval or deployment artifact.

### 12.5. Next minimal action

1. Present the Russian-only A/B/C and B+original-chuckle listening bundle; user reviews Russian audio only.
2. B is the only timing-compliant speech candidate, but its rising ending is the critical unresolved defect. Do not select it automatically.
3. Do not repeat A/B/C same seeds or full R4 route. Use the report's exact hold reasons to design one causal next test: retain same voice reference and one continuous utterance, control final phrase prosody without stitching different voices, and enforce the 4.20–5.06 s speech window.
4. Keep synthetic laugh separate; do not merge it with speech until it passes duration and nonverbal QA.
5. After user review, append the exact variant/SHA decision to the cinematic JSON registry as well as this state file; do not silently treat preference as final approval.

### 12.6. State separation

- CODE: R4 code/package unchanged.
- TEST: real CUDA inference and report audited; all speech candidates SAFE_HOLD; laugh experimental and overlong.
- DEPLOY: not done.
- LIVE: no game/movie writes.
- Human approval: none.
- Original/approved WAVs: unchanged.

**Resume status:** R30.14.5 = R4_REPORT_SHA_AND_CRC_PASS + A_TOO_LONG + B_F0_RISE_HOLD + C_TOO_SHORT + LAUGH_13_12S_UNVALIDATED + RU_REVIEW_BUNDLE_READY + NO_APPROVAL + NO_GAME_WRITE.


---

## 13. R30.14.6 — GAME VOICE priority correction: no video dependency (2026-12-06)

**User correction:** The active objective in this chat is the GAME VOICE / 7,206 Sound ID mass-synthesis system. Do not redirect the user into video/scene inspection as a prerequisite. The separate CINEMATIC / VIDEO queue remains separate and must not displace the mass-synthesis goal.

### 13.1 What is already complete
- The 48-ID read-only QA archive `SEND_TO_CHATGPT_ELIOT_48_SOURCE_QA_20261206_210829.zip` was received and verified: SHA256 `aae822f14cf3429002301a8c9384bf2ae3be523dced9a843e63be172be38f711`; ZIP CRC PASS; all seven manifest entries match.
- English source WAV paths/SHA captured for 48/48; R5 byte sizes match 48/48; readable WAV headers 48/48; 48 unique audio SHA; exact audio duplicates 0. Important: these are live captured hashes, not comparisons to historical expected EN audio SHA, because R5 did not contain per-cue expected EN WAV SHA.
- Exact/near English text duplicate screen and exact Russian registry text duplicate screen returned zero candidate pairs. This is not proof of semantic/scene independence.
- 48-ID roster is available with 16 DEVELOPMENT, 12 provisional HOLDOUT_SPEAKER_SEEN, 12 provisional HOLDOUT_SPEAKER_UNSEEN and 8 REGRESSION_ONLY. It contains Russian text registry, English text registry, per-character EN reference paths and historical Stable/Per_line Russian WAV SHA.

### 13.2 Correction to the previous next-step recommendation
- `ELIOT_SCENE_METADATA_DISCOVERY_V1_20261206.zip` was prepared because the scene/timecode leakage gate remained unresolved. **It is not required for the next GAME VOICE development experiment. Do not ask the user to run it now; no video, MP4, scene or timecode review is a prerequisite to improving the TTS system.**
- Scene/timecode mapping may later qualify the strength of an independent holdout claim, but it does not block a development-only batch comparison of already selected text/audio inputs. Keep the old scene gate recorded as HOLD; do not claim scene independence or benchmark freeze.
- The separate cinematic R4/SODCIN01 queue and its Russian-only review bundle are unrelated to this mass GAME VOICE objective. Do not conflate their per-cue retakes with the 7,206-line generator project.

### 13.3 Actual next work — system-level batch synthesis
- Start a single multi-line, multi-character development batch using existing source records and existing local model installations; no new downloads, no training and no changes to source/approved WAVs.
- Reuse the existing R30 model registry and exact API distinctions: VoxCPM2 Hi-Fi (EN reference + prompt WAV + transcript where the transcript contract is satisfied); VoxCPM2 Controllable (EN reference-only mode); Shtorm-VoxCPM2-RU as a model-specific phonetic route using its own `+` stress syntax. Never pass Shtorm `+` markers to base VoxCPM2; do not mislabel reference-only as true Hi-Fi.
- Before constructing the runner, inspect/reuse the existing V6/V6.1/V71/R30 generator code and all receipts; do not create a parallel updater or repeat old one-ID A/B experiments. Use one shared text/lexicon preparation stage, with model-specific renderers and immutable input SHA.
- Proposed early batch pool: DEVELOPMENT + speaker-seen validation items plus protected regression controls (including OH85857, OH80870, OH86185), approximately 30–40 lines after exact roster reconciliation. Keep the 12 speaker-unseen items locked for the final independent voice-generalization check; do not tune on them. The exact roster and control inclusion must be verified from the source CSV before code is authored.
- Batch outputs go only to a new isolated candidate directory. Automatically check missing/extra words, duration, clipping/silence, abrupt endings, F0/prosody warnings and pronunciation-risk tokens. ASR/F0 metrics are triage only, not proof of correct stress, voice identity or acting. Prepare one compact Russian-only blind-review page for the most informative candidates.
- Measure first-pass acceptance and defects by model, character, length and error class. Do not promote a model based on one cue. Do not train LoRA or modify weights until this batch demonstrates a repeatable system-level limit.

### 13.4 Explicit current blockers and non-blockers
- **Not a blocker:** video/scene metadata package; full 7,206/14,412 rescan; further EN WAV SHA capture; more generic preflight.
- **Real blockers before Windows GPU batch:** exact existing model/runtime paths and revisions must be matched to the receipts; prompt-transcript contract must be satisfied for every Hi-Fi job or that job must use a correctly labelled alternative mode; all 30–40 job texts and model-specific stress markup must pass static validation; existing generator modules must be reused or adapted without changing protected files.
- No verified universal TTS winner exists yet. No 85–90% first-pass acceptance has been measured. No new weights have been trained. No game deployment is authorized.

**Resume status:** `R30.14.6 = GAME_VOICE_MASS_SYNTHESIS_PRIORITY_RESTORED + EN_REFERENCE_SHA_48_CAPTURED + VIDEO_SCENE_DISCOVERY_NONBLOCKING + DEVELOPMENT_BATCH_DESIGN_NEXT + 12_SPEAKER_UNSEEN_LOCKED + NO_NEW_TRAINING + NO_GAME_WRITE`.


---

## 13. R30.14.6 — SODCIN01 G01 R4 user rejection and phonetic rework (2026-12-06)

### 13.1. New human listening feedback

- User explicitly rejects the R4 synthetic laugh: it sounds like gasping/struggling, not laughter.
- User additionally reports a hiss/whisper-like artifact, described exactly as `шепение на букв А`. The exact word/take position is not unambiguously identified; do not assign it to R4 A/B/C or a specific phoneme without clarification.
- User reports incorrect spoken stress on `погубил`.
- Important source fact: R4 TTS input already contained the acute stress mark `погуби́л`; explicit written stress did not guarantee correct spoken stress.

### 13.2. R4 evidence and negative results retained

- R4 report SHA256 `aa18db51b7576e57b29a3b6fe4c9f84175cda869a889f22355239cc38fe3035b`; ZIP CRC PASS.
- A: 5.44 s; SHA `895dfd4acd533b4121009b36721d00803d055f22916ea5f0c2bf2eb5ce7f81fa`; SAFE_HOLD duration.
- B: 4.48 s; SHA `da383205dc482723a1f523c134ac601ef99798970dff82da8d165b3eaa0cb5fa`; SAFE_HOLD because ending F0 still rises +4.42 semitones.
- C: 3.84 s; SHA `1e8191b0e5d5b8f219ed02d4203d2df922c5b7a0b5ba5f70f3add69778a0dc7a`; SAFE_HOLD duration.
- Synthetic laugh: 13.12 s; SHA `6c059b1ff579dfa51e4f702c7c1c9c67b5a9822ab9e41a4346659135e7168de1`; ASR output a prolonged HMMMM-like token at 7.54–8.94 s and did not validate nonverbal laughter. Human decision: REJECTED.

### 13.3. Prior-work reconciliation

- Historical V4.3.2 ending correction SHA `e618574a6cfe1df1bbb00eb9fadf954cde6869aae7b23868e8e51634bde814b0` is now reconciled from the later Markdown registry 1.0.9 and full project snapshot: later user decision was REJECTED_AS_SHOUT. Earlier consent to a narrow correction was not final approval.
- R4 synthetic laugh route used the unvalidated VoxCPM2 `[chuckle]` text tag. Do not repeat the same route/settings.
- Preserve the original SAREVO40 chuckle unchanged: SHA `fe4e376da3f7c8640991c0f8c7ca5faba68fd8c82dd47dab7c34e83fca501568`, 1.46 s. It remains the comparison/control audio.
- Prior R3 D remains rejected because it joined different voice identities. No cross-generation speech stitching.

### 13.4. Next action

Run PRIOR WORK GATE over existing RUAccent/Shtorm/phonetic evidence before another GPU run. Then prepare one consolidated R5 package rather than a sequence of isolated retries:
- one continuous full-sentence take per candidate, same locked V4.3.1 identity reference;
- explicit independent spoken-stress verification for `погубил` (ASR word correctness is insufficient);
- diagnose and remove the user-reported hiss/whisper artifact without erasing the accepted rasp;
- avoid rising/sharp terminal cadence;
- 4.20–5.06 s speech window;
- preserve original SAREVO40 chuckle; synthetic laughter remains a separate research experiment and R4 route is rejected.

### 13.5. Registry synchronization and safety

- Human-readable GitHub Markdown projection updated to registry 1.0.10.
- Append-only event file: `BG_VOICE_RU/CURRENT/CINEMATIC_REGISTRY_EVENTS/20261206_SODCIN01_G01_R4_USER_REVIEW.json`.
- Full JSON registry 1.0.10 was prepared locally (SHA256 `9e7f62ec190e6163c139a6f975c305b304444de0652cc783c94236194356a36a`), but the repository's root JSON is an older 1.0.2 snapshot while the newer 1.0.8 source snapshot is not yet in GitHub. Do not overwrite the root JSON with the stale version. Full JSON mirror sync remains pending; append-only event is preserved in GitHub.
- CODE/TEST only; no new TTS run in this checkpoint. DEPLOY not done. LIVE unchanged. No game/movie writes, no original WAV changes, no final mix, no human approval.

**Resume status:** `R30.14.6 = R4_LAUGH_REJECTED + R4_SPEECH_PHONETIC_REWORK + V4.3.2_REJECTION_RECONCILED + ORIGINAL_SAREVO40_CHUCKLE_PROTECTED + R5_PRIOR_WORK_GATE_PENDING + JSON_MIRROR_SYNC_PENDING + NO_GAME_WRITE`.


---

## 14. R30.14.7 — R4 causal prior-work gate completed; R5 design bounded (2026-12-06)

### 14.1. Exact causes found in existing R4 code

- Synthetic laugh route was VoxCPM2 text: `(A brief, low, raspy, nonverbal chuckle, without any spoken words.)[chuckle]`. The R4 README itself states that this tag was not confirmed in the installed model. Selftest checked that literal `хе-хе` was absent; it did not prove that the model supports `[chuckle]`. Actual output was 13.12 s, ASR found a prolonged HMMMM-like token, and the user heard gasping rather than laughter. This exact route is a confirmed negative control; do not repeat.
- R4 candidate A's acting direction explicitly included `Speak steadily, quietly and naturally`. If the user's phrase «шепение на букв А» refers to candidate A, this is a plausible cause of whisper-like delivery. Remove `quietly` and explicitly prohibit whispering; keep natural speaking volume.
- R4 candidate B reused the V4.3.1 Russian speech WAV as both reference and Hi-Fi prompt. That WAV already contains the unwanted rising prosody; B ended at +4.42 semitones. Do not use it as the only prosody prompt when trying to remove its own cadence.
- R4 target text already contained `погуби́л`; the user's spoken-stress correction is not solved by adding the same written accent mark again.

### 14.2. Existing methods reconciled — no repeats

- V4.3.1: protected G04 V3_C identity reference + same-actor SAREVO10 acting prompt; user preferred its voice/rasp, but reported bright/sharp emphasis and a rising contour.
- V4.4: G04 identity and prompt from the same calm narrator take; user considered it too soft.
- V4.3.2: isolated ending correction later rejected as shout.
- V4.7: rejected by user as worst.
- R3 D: rejected because it joined different voice identities. No speech stitching ever again.
- Original SAREVO40 nonverbal chuckle remains protected and usable; do not replace it with R4 synthetic laugh.

### 14.3. Bounded R5 design — not yet generated

If proceeding with another G01 voice pass, make one consolidated Windows run with two complete, uninterrupted speech candidates:
- A: protected G04 V3_C identity reference; controllable restrained/ominous delivery, accepted slight rasp, natural speaking volume; no whisper, no shout, no sharp word attacks, no rising ending. Do not use the R4 word `quietly`.
- B: same protected G04 identity reference plus same-actor SAREVO10 prompt, lower CFG than V4.3.1; full utterance in one pass.
- Reuse original SAREVO40 chuckle unchanged (1.46 s); no synthetic laugh generation in R5.
- Speech target 4.20–5.06 s; full cue <=6.60 s; ASR for lexical/timing only.
- Spoken stress on `погубил` gets a separate diagnostic. TeraAnaly may be run only if the existing local runtime/weights are verified; it remains a hypothesis until calibrated. RUAccent/Accentik and ASR are not acoustic stress proof.
- No cross-generation joins, no game/movie writes, no original WAV changes, no final mix, no automatic approval.

**One unresolved wording detail:** the user's phrase «шепение на букв А» is preserved exactly. The R5 design treats it as a possible whisper defect in candidate A, but does not claim that interpretation is certain.

**Resume status:** `R30.14.7 = R4_LAUGH_ROUTE_NEGATIVE_CONTROL + R4_A_QUIETLY_PROMPT_IDENTIFIED + R4_B_INHERITED_RISING_PROSODY + SPOKEN_STRESS_GATE_REQUIRED + R5_TWO_CANDIDATE_DESIGN_READY_NOT_GENERATED + ORIGINAL_SAREVO40_PROTECTED`.
