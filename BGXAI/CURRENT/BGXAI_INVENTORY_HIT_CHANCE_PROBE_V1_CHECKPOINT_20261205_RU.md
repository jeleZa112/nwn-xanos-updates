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
