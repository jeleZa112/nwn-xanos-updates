# ELIOT SOUND 6.2.1 — Windows runtime PASS (01.12.2026)

## Канонический результат последнего запуска

Пользователь запустил существующий `BG_VOICE_UPDATE.cmd --check-update --eliot-update` в PowerShell с `ELIOT_SOUND_ROOT` и `ELIOT_PYTHON` (существующее окружение VoxCPM2).

Подтверждённый вывод:

```text
AUTO UPDATE: up_to_date_4.10.2
AUTO UPDATE: using verified local engine 4.10.2
ELIOT_UPDATER_SELFTEST_PASS 1.1.2 PATH_GUARD SHA ATOMIC_WRITE
ELIOT_SELFTEST_PYTHON ...\.venv\Scripts\python.exe NUMPY 2.4.6
ELIOT_SOUND_UPDATER_APPLIED 6.2.1
MASTER_SELFTEST_PASS FILES 303
BACKUP NOT_NEEDED_ALREADY_CURRENT
RECEIPT ...\RUN_OUTPUT\UPDATER\ELIOT_SOUND_UPDATE_RECEIPT.json
NO_GPU_NO_TTS_NO_WAV_WRITES_NO_GAME_WRITES
BG Voice RU offline updater exit code: 0
```

**STATUS: WINDOWS_RUNTIME_PASS / DEPLOY PASS / SELFTEST PASS** для единого обновлятора BG Voice RU 4.10.2 → ELIOT SOUND 6.2.1; канонический канал ELIOT updater 1.1.2.

Этап отладки интеграции обновлятора ЗАКРЫТ. Не просить повторно диагностические тесты `MASTER_SHA256.json`, CP1251, NumPy или перезапуск обновления без нового конкретного сбоя. До этого статуса проверки были SAFE_HOLD; это исторические ошибки, не текущий блокер.

## Сохранность и границы PASS

- 303 файла проверены встроенным `MASTER_SELFTEST_PASS`; код возврата 0.
- В журнале `BACKUP NOT_NEEDED_ALREADY_CURRENT`: повторной замены уже актуальных файлов не требовалось.
- Новые WAV/TTS и GPU-генерация **не** производились, игровые файлы **не** изменялись.
- Это подтверждает техническую установку, а **не** совершенство русской озвучки, ударений, актёрской подачи или готовность 8 адресных дублей.
- Предыдущие 18 аудиокандидатов, человеческие оценки и GOOD_LOCKED OH80325 / OH86187 не пересоздавать.

## Первый незавершённый этап — русская орфоэпия

Английские референсы OH86185 / OH85857 / OH80870 прошли машинную проверку в предыдущей контрольной точке (EN Machine Verification V2, 3/3); не требовать от пользователя прослушивания английского.

Теперь использовать **пункт 3** текущего `START_ELIOT_MASTER.cmd`: `RUSSIAN STRESS / YO DRAFT` (RUAccent CPU, no GPU). Он формирует/переиспользует `RUACCENT_TARGETED_DRAFT.json` и `RU_PRONUNCIATION_VERIFIED.json` для трёх ID. Машинный текстовый прогноз НЕ является подтверждением реально произнесённого ударения. Не устанавливать `verified=true` автоматически.

Следующий контроль: проверить черновик RUAccent и словарь/контекст на трёх конкретных текстах — OH86185 (кое-что), OH85857 (дела́ми, Кабрина), OH80870 (прои́грана, Шар). Затем guarded preflight 8 новых кандидатов. **Не запускать GPU-генерацию пока русская проверка не выполнена.**

Предыдущие 297-file checkpoint и альтернативный установщик в `CHECKPOINT_RU.md` — отдельный исторический маршрут; не путать с подтверждённым Windows runtime 303-file ELIOT updater 1.1.2.

## Правила продолжения

GLOBAL PRIOR WORK GATE; не повторять уже подтверждённые работы. При SAFE_HOLD/STOP не делать автоматический rollback/retry. Один автообновлятор; никаких ручных ZIP-замен без необходимости.


## User listening feedback — three targeted lines (2026-12-01)

The user has now listened to the generated/review candidates and supplied these direct findings. Treat them as **USER_LISTENING_FEEDBACK**, not objective acoustic measurement and not final approval for game deployment:

| Sound ID / line | Best current candidate identified by user | User's assessment | Status |
|---|---|---|---|
| OH86185 — «кое-что» | Exact candidate filename not supplied in this message; user says it is the only variant with acceptable «кое-что» | The word is acceptable, but the whole utterance has an audible accent | BEST_WORD_ONLY / ACCENT_REVIEW; candidate identity unresolved |
| OH85857 — «делами» | `OH85857__C_SHTORM_PHONETIC` | «делами» is the only acceptable pronunciation; the candidate lacks the original voice/acting effect | PHONETIC_REFERENCE_ONLY / TIMBRE_AND_ACTING_FAIL |
| OH80870 — «битва проиграна» | `NEW C_SHTORM_STRESS_DIAGNOSTIC` (mode/model shown as `shtorm`) | The only acceptable version of «битва проиграна» among reviewed candidates | STRESS_REFERENCE_ONLY / ORIGINAL_VOICE_NOT_YET_CONFIRMED |

### Interpretation / method update

- The best phonetic realization currently comes from Shtorm diagnostics, but Shtorm is **not** the final speaker-identity target.
- Do not promote Shtorm candidates to final voice merely because the target word is clearer. Preserve the original English actor's timbre, cadence, pauses and character effect as a separate acceptance gate.
- For OH85857, use `OH85857__C_SHTORM_PHONETIC` as the pronunciation/diction reference only. The next comparison must use the existing true Hi-Fi route with the original English reference WAV **and** its matching prompt WAV plus a verified spoken English transcript; keep `дела́ми` and natural pace. Do not use the old reference-only files historically named `A_HIFI` as true Hi-Fi evidence.
- For OH80870, use `NEW C_SHTORM_STRESS_DIAGNOSTIC` as a phonetic/stress reference only. Reproduce the user's accepted «битва проиграна» realization while testing the original voice identity separately through true Hi-Fi. Keep dictionary stress `би́тва`, `прои́грана`; no orthographic rewriting to imitate a model error.
- For OH86185, preserve the user's best-known word realization as a target, but the exact candidate ID/name must be recovered from the review report before any reuse. Improve the utterance's Russian accent/diction without changing the lexical text or approved English actor identity. Do not guess which WAV the user meant.
- No additional broad model sweep. The next generation, if needed, is a narrow controlled comparison on these three IDs, using existing candidate WAVs as references and reusing all available ASR/ECAPA/timing caches. No overwrites; no changes to protected `OH80325` / `OH86187` or the previous 18 candidates.

### Current gates

- User listening: received for the three observations above.
- Exact candidate ID for OH86185: MISSING_FROM_MESSAGE; recover from user's review ZIP/report before reuse.
- True Hi-Fi actor/timbre comparison: NOT_YET_PASSED for these three results.
- Acoustic stress verification of actual WAVs: NOT_MEASURED by this user message; listening feedback is not a calibrated acoustic test.
- Model weights fine-tuning: NOT_PERFORMED.
- Game/deployment: NOT_APPROVED; no WAV replacement or game writes.
- Updater integration: remains closed at `BG_VOICE_UPDATE.cmd` / ELIOT updater 1.1.2 / MASTER SELFTEST 303 PASS. No second updater or standalone PowerShell generator.

## Next concrete step

Recover the exact OH86185 candidate filename from the review package; then prepare a **single, narrow true-Hi-Fi follow-up batch** for OH86185/OH85857/OH80870, using each Shtorm/word-level winner only as a phonetic reference and the corresponding original English actor sample as the speaker reference. Verify prompt audio/text alignment and tempo before GPU generation. Do not ask the user to listen to English; use the already available English transcript evidence and report any unresolved alignment as HOLD. User listens only to the resulting Russian A/B candidates.


## Verified English prompt transcripts — no user English listening needed

The exact current `EN_REFERENCE_TRANSCRIPTS_VERIFIED.json` was found in the conversation files. All three target transcripts have `verified=true` under the project's defined **machine-verification** route: three local Faster-Whisper-small CPU/int8 passes agree, original source WAV SHA matches, and canonical dialogue/context cross-check passes. This is explicitly recorded as `MACHINE_VERIFIED`, not human English listening:

| Sound ID | Verified prompt text | Source WAV SHA256 |
|---|---|---|
| OH86185 | `You have done me a service, and I have promised you one in return.` | `4f16a5833d8fed8809d122c0ea1b387f78c3eb5873a1f8b9c9fbd14c02182c4d` |
| OH85857 | `Go about your business for now. Cabrina will contact you shortly.` | `59ea3f73c298ec288d11df43d53a41570c70d1665a9cdcdd16fe28d2c65664a9` |
| OH80870 | `The battle is lost, heretics. Lay down your arms and throw yourselves on the mercy of Shar.` | `2fc3426546a1e76e67adc36ae38de0eea1cc67abf30925a529fc01c1c49acd37` |

Therefore the previous plan's true Hi-Fi prompt-text prerequisite is satisfied by the project's strict multi-pass machine-verification policy. **Do not ask the user to listen to English or manually approve these transcripts.** Recheck the local SHA pins in the normal read-only preflight; do not repeat ASR when the pinned cache is valid.
