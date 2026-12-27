# CelebaTycoon — PROGRESS

> Единая контрольная точка проекта. Обновлять после каждого завершённого этапа.

## Текущая фаза: **P1 завершён → готовы к живому плейтесту и P2**

### Выполнено в P0
- [x] Окружение настроено: `rokit.toml`, Rojo `7.8.1`, `selene`, `stylua`, `luau-lsp`, `lune`, Studio MCP.
- [x] Конфиги `src/shared/Config/*`, чистая математика `EconomyMath.luau`, симулятор `scripts/simulate_pacing.luau`.
- [x] Серверное ядро: `DataService`, `PlotService`, `LevelService`, `EconomyService`, `CelebService`, `RateLimiter`, `Validation`, `Remotes`.

### Выполнено в P1
- [x] `src/server/Services/ConcertService.luau` — обучающий 12-сек концерт (3 гарантированных триггера) и обычные 22-сек концерты (5 триггеров), 3 программы (`Cash / Hype / XP`), серверная генерация `concertId` + `cueId`, окно `2.5s + 0.4s`, флаг `used` против двойных тапов, КД `20с` **строго после окончания**.
- [x] Защита в `CelebService.luau` — запрет смены выступающего артиста на сцене во время активного концерта.
- [x] `src/server/Services/Analytics.luau` — безопасная обёртка над `AnalyticsService` (воронка онбординга + экономические события; тихо пропускается в неопубликованном Studio).
- [x] Клиентские контроллеры:
  - `src/client/Controllers/ConcertController.luau` — крупная FX-кнопка (`СВЕТ / ДЫМ / ОГОНЬ / БИС`), лёгкая локальная толпа без `Humanoid`.
  - `src/client/Controllers/OnboardingController.luau` — подсветка мира (`Trash_1..3` → `Stage` → `CollectPad`) + живая цель сверху.
  - `src/client/Controllers/AudioController.luau` — зональный звук `AudioZone` с `TweenService`, Mute и громкость (безопасно молчит при пустом `AudioAssetId`).
  - `src/client/Controllers/UIController.luau` — мобильный HUD + 5-вкладочный Смартфон (`Артисты / Карьера / Площадка / Стиль / Магазин`) + модалка оффлайн-дохода + Настройки (`RU/EN`, Музыка, SFX).

### Проверено
- **Статика:** `stylua --check src scripts` (0), `selene .` (0 errors / 0 warnings), `luau-lsp analyze` (0 errors), `rojo build` (успешно).
- **Живой Play Solo в Studio:**
  - Полный онбординг `Trash_1..3 → MicSound ($0) → 12:12 → обучающий концерт (12с)`.
  - Все 3 триггера сработали (`cuesReceived: 3`, `cuesHit: 3`), **дубликат тапа заблокирован**, **смена на `Studio` посреди шоу заблокирована**.
  - Выплата совпала с симуляцией Lune до доллара: `Payout = $276`, `XpGain = 45` (`155 XP`, `Lv.2`), `ListenersGain = 20`.
  - Награда Lv.2 получена (`$200 (+5/s)`), переключение `RU ↔ EN` проверено.
  - Скриншотом пойманы и исправлены 2 визуальных бага: ключи `PROGRAM_CASH / PROGRAM_HYPE` (регистр) и пересечение `StatsBar` с `GoalBanner`.
  - Консоль чистая (0 ошибок и предупреждений).

### НЕ проверялось (оставить на тест перед P2)
- Реальный `DataStoreService` и сохранение после перезахода (плейс ещё не опубликован в облако).
- Мультиклиент (`Server & Clients`, 2+ игрока).
- Телефонный пресет в Device Simulator и реальные аудио из FL Studio.

### Следующий этап: **P2 — Контент, 6 плотов и релизная полировка**
- [ ] Поднять `PlotCount` до `6` и собрать полноценную улицу («Селеба Сити») с авторскими `PlotTemplate`.
- [ ] Переработать и переименовать тестовых NPC (**убрать `MADK1D - NPC`!**) на оригинальные образы.
- [ ] Загрузить оригинальные биты из FL Studio + ambient + SFX под Universe ID и вписать в `CelebConfig.AudioAssetId`.
- [ ] Особые концерты после 10 ур. (репутация лейбла) + `OrderedDataStore` лидерборд (раз в 60–120 сек).
- [ ] Безопасная монетизация (`MarketplaceService:GetProductInfo`, `ProcessReceipt` с журналом чеков и `PromptGamePassPurchaseFinished`).
- [ ] Опубликовать тестовый плейс → включить API Services → проверить сохранения и `Server & Clients`.
