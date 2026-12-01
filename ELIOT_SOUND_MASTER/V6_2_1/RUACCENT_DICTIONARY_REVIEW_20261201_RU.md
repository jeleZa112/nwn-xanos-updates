# ELIOT SOUND 6.2.1 — RUAccent словарная QA, 2026-12-01

## Вход
- `RUACCENT_TARGETED_DRAFT.json` (SHA256 `2d337de82a0940efc7f885c0c81793cc9fe223b07f98524ed0ba2e9cc639f237`)
- `ELIOT_RUACCENT_TARGETED_DRAFT_V1`, RUAccent 1.5.8.3 CPU ONNX.
- 3 исходные реплики и 8 текстов вариантов: **SHA256 3/3 + 8/8 PASS**.
- Файл имеет `audio_pronunciation_verified=false`, `tts_generation=false`, `audio_modified=false`.

## Словарные решения
- **OH86185**: рекомендуем `ко̀е-что́` — побочное ударение на первом `о`, основное на `что`. Тексты B и C несут оба указания (одинаковые строки, разные режимы озвучки); A содержит только основное и не обязательно ошибочен. Нельзя считать слуховой результат подтверждённым.
- **OH85857**: `дела́ми` и обычные словарные ударения правильные. Идентичность персонажа **Cabrina / Кабрина** подтверждена сюжетным контекстом Хексат BG2:EE. **Ударение имени не подтверждено**: RUAccent предлагает `Кабри́на`, но оба готовых варианта оставляют его без разметки. Не ставить `verified=true` по машинному предсказанию.
- **OH80870**: `прои́грана`, `еретики́`, `сложи́те` — словарно правильно. В сыром RUAccent `Сл+ожите` ошибочно указывает `сло́жите`; в подготовленных A/B используется `Сложи́те`, в C `Слож+ите`: **ошибка уже устранена в текстах кандидатов**. `Шар` — односложное имя.

## Проверенные источники
- Еретики́: https://gramota.ru/poisk?mode=all&query=%D0%B5%D1%80%D0%B5%D1%82%D0%B8%D0%BA
- Прои́грана: https://ru.wiktionary.org/wiki/%D0%BF%D1%80%D0%BE%D0%B8%D0%B3%D1%80%D0%B0%D0%BD%D0%BD%D1%8B%D0%B9
- Ко̀е-что́: https://ru.wiktionary.org/wiki/%D0%BA%D0%BE%D0%B5-%D1%87%D1%82%D0%BE
- Cabrina, персонаж: https://baldursgate.fandom.com/wiki/Cabrina

## STATUS
- **TEXT/DICTIONARY QA: PASS WITH PROPER-NAME CAVEAT.**
- **AUDIO PHONETICS: NOT VERIFIED.**
- **WINDOWS GUARDED RETAKE PREFLIGHT: NOT RUN THIS TURN.**
- **GPU/TTS: NOT RUN.**
- **CODE / DEPLOY / LIVE (новые голоса): unchanged.**
- Защищённые одобренные `OH80325`, `OH86187`, 18 предшествующих WAV и рейтинги пользователя не трогать.
- Дальше: зафиксировать аудио-ориентир/согласованное ударение имени Кабрина без догадки, затем guarded preflight 8 точечных дублей. Не повторять исходные EN проверки, NumPy/CP1251 и техническую интеграцию обновлятора; она уже `MASTER_SELFTEST_PASS FILES 303`.
