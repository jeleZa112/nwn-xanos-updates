# BGXAI — read-only hit-chance probe for unequipped inventory CItems

Дата: 05.12.2026. Статус: SOURCE ONLY; в EET, EEex, EPS, WeiDU и едином обновляторе не установлено.

## Prior Work Gate

Уже существуют:
- R11: выбранное оружие → EEex.GetWeaponHitChance / EEex.IsImmuneToWeapon, source-only.
- R12: target-bound cross-check выбранного оружия.
- R37: один существующий action callback, стабильный top-level inventory 0..38 и native ability-0 capture.
- R3: текущий игровой ITM/BIFF каталог с ability/effects/proficiency.
- V4: validateNativeAbility0AgainstR3 и пакетный 16-slot planner.
- V5G: существующий единый owner для экипировки/боевого пути; новый listener не нужен.

Новая дельта: проверить, принимает ли native EEex.GetWeaponHitChance CItem из рюкзака (слоты 18..33), не надевая и не выбирая предмет. Дополнительно получить сырой IsImmuneToWeapon с аргументом свободного main-hand quickslot; семантика этого slot-параметра остаётся UNVERIFIED.

## Реализация

BGXAI_WEAPON_INVENTORY_HIT_CHANCE_RO_V1.lua — явный on-demand модуль, не auto-load и не listener. Caller передаёт тот же actor, action, target, R37 snapshot, R3 catalog и существующий V4 validator.

Одна bounded серия:
1. Проверяет R27 same-callback/queue contract, actor, target, action 105/134 и выбранный слот.
2. Сверяет 39 top-level слотов R37 с R3 inventoryRawMap.
3. Повторно использует V4.validateNativeAbility0AgainstR3: число способностей, тип атаки и proficiency.
4. Перебирает все 16 слотов рюкзака; пропускает multi-ability, nonphysical, charged/stacked, нестандартные flags и дубли ResRef.
5. Снимает baseline текущего оружия против той же цели.
6. Вызывает GetWeaponHitChance(source,target,backpackCItem,0,false) для каждого подходящего кандидата. IsImmuneToWeapon вызывается с первым свободным quickslot как гипотетическим main-hand местом, но его slot semantics явно не считается доказанной.
7. После каждого вызова перепроверяет actor/target/action, выбранный слот, очередь, stable-derived-stats gate и raw identity выбранного/кандидатного CItem.

Нет XEquipItem, SelectWeaponAbility, Attack, Stop, ClearActions, перемещения предметов, записи LOCALS/файлов, регистрации callbacks/listeners или второго updater.

## Интерпретация

- CANDIDATE_HIT_CHANCE_RAW_BATCH_COMPLETE: все подходящие кандидаты вернули допустимое значение API. Это ещё не live-authenticated proof и не полный weapon ranking.
- CANDIDATE_HIT_CHANCE_RAW_BATCH_PARTIAL: часть API-вызовов не вернула допустимый результат.
- HOLD: дрейф actor/target/action/selection/inventory или нарушение исходных контрактов.

Не доказываются APR/THAC0 альтернатив, эффекты предмета, полный активный эффект-лист, launcher/ammo, корректная семантика IsImmuneToWeapon для гипотетического quickslot, ручные/EPS origins, конец раунда и итоговая полезность оружия.

## Источник R3 и test

Модуль принимает два безопасных варианта R3 metadata: текущий R3/R37 joined catalog либо inert static catalog модуля180. Для module180 проверяет совпадение текущего SHA chitin.key, использует только static ITM resource bytes, а live 39-slot map строит заново из R37 callback. Сохранённую инвентарную карту GAM он не использует как доказательство текущего runtime-инвентаря. Если live слот содержит предмет, которого нет в полном static catalog, V4 validator переводит весь batch в HOLD.

test_inventory_hit_chance_ro_v1.lua — synthetic mocks only; запускать на Lua 5.3, Lua 5.4 и LuaJIT. Моки проверяют контракты и защиту, но не исполняют native EEex и не заменяют LIVE проверку.


## V5H — интеграция в существующего боевого владельца (SOURCE ONLY)

Дополнительно создан производный вариант текущего V5G: M_BGXAW_V5H_HIT_CHANCE_PROBE_SOURCE_ONLY.lua. Это не новая система управления и не новый listener: диагностический batch вызывается только из уже существующего combatCandidate в фазе TRIGGER, когда текущий actor находится в idle action/empty queue и видит конкретную цель.

V5H использует существующий V5G native ITM reader и actor-specific usability checks. Он проверяет все уникальные подходящие single-ability physical CItems в backpack, сравнивает их hit chance с выбранным оружием против той же цели, а результаты пишет в существующий diagnostic log. Кандидатная иммунность остаётся raw/unverified. Результаты не влияют на выбор оружия и не меняют поведение V5G.

Это подготовленный source candidate. Он НЕ установлен, не подключён к BGXAI_UPDATE.cmd и не меняет игру. Перед LIVE требуется отдельный typed guarded read-only deployment через тот же единственный updater.


## Guarded runtime candidate

V5H source is available as a diagnostic-only replacement for the already working V5G owner. It does not add an event listener and does not use the hit chance values to select/equip weapons. It runs one batch from the existing idle TRIGGER phase and logs target-specific raw results.

The same onefile updater index now exposes guarded module205. It requires exact V5G #174 parent proof and V5G M_BGXAW SHA, installs as WeiDU #175, creates an external backup, and has last-only rollback. The module is not installed automatically. Run module205 option 2 for read-only preflight first; only install after PASS and explicit typed token.
