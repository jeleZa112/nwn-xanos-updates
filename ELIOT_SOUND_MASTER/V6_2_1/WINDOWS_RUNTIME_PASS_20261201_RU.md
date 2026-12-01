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
