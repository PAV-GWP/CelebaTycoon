## Courtyard 02 - artist records, collection pins and batch releases

База a9be0da. В Streaming, ConcertService, FanCodexConfig, EconomyService, init.server, TabletUI, UIController и PlotService добавлены именованные треки, обложки, вехи, рекорд по кассе, 4 памятных значка по редкости (+0,5% каждый), уведомления, переходы и DropAll. Вехи и комплекты вычисляются по данным профиля, без повторных выплат. Лучшая статистика доступна с первого нового концерта. В старых профилях её нет.
Lune courtyard прошёл для 25 названий, повторов и комплектов. Модель дала те же шесть рядов, что в 01. Rojo clean и late прошли. Selene 155 ошибок, 1951 предупреждение, StyLua и LSP не проходят. В scripts/courtyard.py добавлен --qa для испытаний через scripts/tests/courtyard_studio.luau. Только локально в Studio, проверка GameId и mock. Дальше интеграционный тест, сравнение дополнительных наград и итоговая сборка.

## Courtyard 01 - concert quotes, royalties and venue budgets

База a9be0da. Streaming, EconomyMath, EconomyService, LevelService, PlotService, ConcertService, Career, ShowTiming и Backstage, VenueView, TabletUI, UIController. Бонус аудитории до 12%, спрос от 90% с округлением вверх. Промо ($250 + $75 за тир выше первого) × шаг. Зал без инверсии, поздняя кривая с уровня 23 сохранена. Perfect 5→15 от ±130 до ±145 мс плюс 35 мс для трёх дорожек. Оценка окупаемости при текущем темпе, точное время зависит от бустов. Прогноз включает мерч, билеты, бонусы Perfect, XP и базовую кассу. 
Тест scripts/tests/courtyard.luau и полная сборка прошли. Selene 155 ошибок, 1941 предупреждение. LSP и форматирование остаются красными. Симуляции по порядку этапа 00:
    regular 90 295 780 1385 2365 7560 1545 11280
    active 90 260 570 815 1265 3380 900 5175
    show 90 270 765 860 2430 7955 1035 6390
    catalog 90 300 835 1490 2055 4555 1630 17565
    returns 90 280 4290 4660 12600 29670 8405 58800
    boost 90 200 405 430 800 2775 460 4500
Дальше карточки достижений и выпуск готовых треков.

## Courtyard 00 - verify place and model baseline

База a9be0da53f6aab07509e86b67aab009ee15a277b, ветка feature/courtyard-career. SHA-256 совпал с Telegram, все 95 Source совпали после нормализации. Модели берутся из оригинального плейса, assets устарели. Запуск python scripts/courtyard.py из корня с rojo в PATH пишет ../CourtyardClean.rbxlx, --late пишет ../CourtyardLate.rbxlx. В Studio используется mock. Не открывать исходный файл для теста с нуля.
Старый simulate_pacing падает на строке 254. Новый lune run scripts/career_sim.luau моделирует покупки с шагом 5 с, сбор без задержки, шоу с заданной периодичностью и долей бонуса, немедленный выпуск, без необязательных призов, рекламы и покупок платформы. Шоу упрощены до событий, возвраты после часа используют приближённую цель. Это не статистика игроков. Секунды до релиза, сцен 2 и 5, артиста 5, сцен 10 и 15, уровней 10 и 30:
    
    regular 90 295 780 1385 2380 7760 1545 11380
    active 90 260 540 815 1290 3535 900 5265
    show 90 265 720 885 2520 8010 990 6390
    catalog 90 300 840 1520 2110 4765 1660 17805
    returns 90 300 4290 4665 12600 33770 8405 59160
    boost 90 205 405 430 810 2940 455 4590

Rojo и обе сборки прошли. На базе StyLua и LSP не проходят, Selene 155 ошибок, 1937 предупреждений. Дальше серверные прогнозы и проверка баланса. Ниже архив предыдущих веток.

# CelebaTycoon — Спотикайф

Рабочая ветка `feature/spotikaif` от v6 `6f15879`. Контрольные точки 01–07b в конце файла. Схема профиля v2, ключ хранилища прежний. Тестировать на копиях профилей. Покупки отключены.

## Как продолжить
1. В чистой копии выполнить `git fetch origin` и `git switch feature/spotikaif`.
2. Запустить `rojo build default.project.json -o Spotikaif.rbxlx`. Открыть в Studio, пройти первое шоу, забрать кассу, открыть «Спотикайф» → «Студия», записать и вручную выпустить песню.
3. Для автотеста отдельно собрать `rojo build smoke.project.json -o SpotQA.rbxlx`. Только локально на пустом GameId. В Server & Clients выбрать 2 игроков, дождаться SpotQA PASS и persistence PASS для обоих. В обычную сборку проверочные скрипты не входят.
4. Для следующего этапа нужны исходники пяти R15 (см. 04), проверка внешнего вида после 07b и тест сохранений между серверами в отдельном тестовом окружении.

## Архив до ветки Спотикайф


> **⚠️ СТАТУС: ОЧЕНЬ СЫРОЙ ПРОТОТИП (EARLY WIP / GREYBOX)**
> Всё, что есть в репозитории сейчас — **черновая рабочая заготовка**, даже близко не готовая к релизу.
> Карта `340×400`, кирпичные фасады, фудтраки, монумент, плоты `72×56`, здание студии, сцены `Lv.1–5`, тачки и 5 артистов собраны **временно из простых блоков (greybox)** для проверки размеров и логики. Финальная 3D-карта, модели, анимации, живой плейтест, сохранения, мультиплеер и магазин ещё впереди.

> Единая контрольная точка проекта. Обновлять после каждого завершённого этапа.

## Текущая фаза: **WIP-сборка v6 (`FirstShow_v6`: динамический двор `StarterYard`, сбор оборудования, разблокировка планшета, луч-проводник) + локальные фиксы `FaceAccessory` и `/rich`**

### Последнее обновление (`Celeba_FirstShow_v6` + пакеты моделей `Casting_01` / `Lookbook-02`)
- [x] **Динамический двор по уровням (`src/server/Systems/StarterYard.luau` + `PlotService.luau`):** площадка и `AudioBounds` растут от компактного стартового двора `Lv.1` (`40×47`, временный забор `TemporaryFence`, паллетная сцена `FirstGig`, 4 прожектора, столик с `CashTin`, штатив `FieldRecorder`) до полных `96×72` на `Lv.5`; парковка со шлагбаумом открывается при `right == 48`.
- [x] **Сбор оборудования вместо «мусора» (`PlotService.luau`, `Localization.luau`, `EconomyService.luau`, `QuestService.luau`):** `Trash_1..3` (ID сохранены для сейвов) оформлены как флайт-кейсы: `Старый микрофон`, `Планшет` (открывает планшет!) и `Сценический кабель`. Подбор мгновенный (`HoldDuration = 0`). В `QuestService` добавлены шаги `assign_stage` и `collect_show` (касса после первого шоу).
- [x] **Луч-проводник и фидбек концерта (`OnboardingController.luau`, `ConcertService.luau`, `ConcertController.luau`, `CrowdController.luau`):** `GoalGuide` (`Beam`) ведёт игрока к `Trash_2`, `DJDesk`, `CashTin` и `BoothWindow`; добавлены события `NeedArtist` и `Cooldown`, флаг `FirstShowAtBooth`, тосты промахов/попаданий FX, вспышка `PointLight` на `ArtistAnchor` и компактная расстановка толпы для `StageLevel == 1`.
- [x] **Разблокировка планшета и тёплая тёмная тема (`UIController.luau`, `TabletUI.luau`):** планшет скрыт до находки `Trash_2` (или `OnboardingStep >= 2` / наличия артиста) и автоматически прячется во время шоу; обновлён виджет-превью планшета справа снизу с обучающей плашкой `«F — открыть»`; цветовая схема переведена на тёплую тёмную палитру (`#272320` / `#39332E` / `#322B28`, акцент `#D19656`).
- [x] **Локальные фиксы:** `CharacterFactory.luau` (`FrontAccessory` → `FaceAccessory` для очков `15736791518` / `121730727020320`) и `src/server/init.server.luau` (Studio-команды `/rich` и `/testrich` через `TextChatCommand` и `player.Chatted` под `RunService:IsStudio()`).
- [ ] **Готовые локальные пакеты моделей (не в Git — `.rbxm` / `.rbxlx` в `.gitignore`, ещё не встроены в `CustomAssets`):**
  - `Celeba_Casting_01.rbxm` (`Celeba-Casting`): 5 артистов (`12:12`, `GloomLord`, `CrazyK1d`, `IgorKryp`, `Bratan`), 4 фаната (`Fan_Stripes`, `Fan_Lilac`, `Fan_Skater`, `Fan_Green`), 4 объекта улицы (`WalnutBench`, `DuskLamp`, `Oak`, `OakSmall`) + каталог `Celeba_Casting_01.html`.
  - `Fitting02.rbxm` (`Celeba-Lookbook-02`): обновлённые детализированные R15-образы всех 5 артистов (причёски без `WrapLayer`, приваренные 3D-детали, микрофон у `IgorKryp`, кастомные лица).

### Предыдущее обновление (передача коллеге, v5)
- [x] **Звук и строгая изоляция (`AudioZoneController.luau`):** все треки живут только на клиенте в `SoundService/MusicGroup`, `Looped = false` на концертных треках; проверка `AudioBounds` каждые `0.15с` (запас `2 studs`). Сервер управляет только атрибутами плота (`IsConcertActive`, `ConcertEndTime`, `ActiveArtistId`, `StageLevel`). При выходе с плота или конце шоу музыка затухает (`0.4–0.5с`), останавливается (`:Stop()`) и сбрасывается (`TimePosition = 0`), играет тихий `Ambient_City`.
- [x] **R15-персонажи и анимации (`CharacterFactory.luau`):** нативный `Players:CreateHumanoidModelFromDescriptionAsync`, поддержка `AnimationConstraint.Transform` и `Motor6D.Transform` (фикс read-only `C0` в Roblox 2026!), 3-уровневый приоритет артистов (`CustomAssets/Artists/<Name>` → `AvatarUserId`/Catalog IDs → узнаваемый R15-силуэт: `1212`, `GloomLord`, `CrazyK1d`, `IgorKryp`, `Bratan`). Артист в режиме `Studio` стоит внутри стеклянной студии за пультом.
- [x] **Живая R15-толпа (`CrowdController.luau` + `CrowdConfig.luau`):** `CustomAssets/Fans/` → реальные игроки/друзья/`FanStyleUserIds` (кэш `1 запрос / 0.25с`) → 18 Y2K/streetwear палитр. `2` прохожих на `Lv.1`, до `20` на `Lv.5`, пауза анимации дальше `120 studs`, разброс позиций и угла `±12°`.
- [x] **Кодекс фанатов (`FanCodexConfig.luau` + `FanCodexService.luau`):** **22 уникальных фаната** по 4 редкостям (`Common 60% / Rare 25% / Epic 12% / Legendary 3%`), **реальные бесплатные `AssetId` из `catalog.roblox.com`**, сохранение `UnlockedFans`/`ClaimedCodexRewards` в `DataService`, Bento-тост при открытии и секция **`КОДЕКС ФАНАТОВ (X / 22)`** внизу вкладки `Карьера`.
- [x] **Расширенный плот `96×72` (`WorldService.luau` + `PlotService.luau`):** сплошная земля `760×760` + горизонт `1300×1300` без дыр, освещение `LightingStyle.Realistic` / `ClockTime = 17.8` / закатный `Sky` / `Atmosphere` / `Bloom` / `SunRays`, проработанные кирпичные дома, `AssetHelper.TryCloneCustomAsset` (`Tree`, `FoodTruck`, `LuxuryCar`, `Bench`, `MixerDesk` с автоочисткой сторонних скриптов), **3D-будка Кассы (`TicketBooth`)** с `ProximityPrompt` и частицами купюр (без зелёного квадрата!), **боковой въезд со шлагбаумом** (машины плавно въезжают с боковой дороги `Z = ±60`).
- [x] **Чистый HUD и единый `QuestService.luau`:** убраны старые кнопки `КЭШ/ХАЙП/ОПЫТ`, постоянная `КОНЦЕРТ` и дебаг-кнопки `$0/1/2/3`; верхняя капсула синхронизирована с `AudioZoneController`; `12:12` нанимается сразу за `$100` после уборки 3 ящиков (`$150`, `+60 XP`).
- [x] **Проверки:** `stylua --check` (`0`), `selene .` (`0/0`), `luau-lsp analyze` (`0 errors / 0 warnings`), `lune run scripts/simulate_pacing.luau` (`PASSED`), `rojo build` (`OK`).

### Что осталось доделать коллеге
1. **Арт и 3D-модели:** довести карту/дома/сцены и закинуть готовые чистые модели (без скриптов!) в `ReplicatedStorage/CustomAssets/` (`Tree`, `FoodTruck`, `LuxuryCar`, `Bench`, `MixerDesk`), а 5 артистов — в `CustomAssets/Artists/` (`1212`, `GloomLord`, `CrazyK1d`, `IgorKryp`, `Bratan`) и фанатов — в `CustomAssets/Fans/`.
2. **Скины фанатов:** при желании заполнить `FanStyleUserIds` в `src/shared/Config/CrowdConfig.luau` (15–20 реальных Y2K/streetwear UserId).
3. **Живой QA в Studio:** прослушать изоляцию звука `AudioBounds` и стоп трека на `0:00`, проверить анимации `Cars` через шлагбаум, `TicketBooth`, `Studio` через стекло, Кодекс фанатов, `Device Emulator` (iPhone 14 / 16:9 / 20:9) и `Server & Clients` (2+ игрока).
4. **Creator Hub и релиз:** создать GamePasses/DevProducts/Badges, вписать ID в `MonetizationConfig.luau` и переключить `EnableRealPurchases = true`; проверить права `Permissions → Experiences` на всех 5 аудио для `Universe ID: 10795697611`; включить `API Services` и бесплатные Private Servers.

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

### Выполнено в визуальном и аудио-апгрейде (после P1)
- [x] `src/client/Controllers/AudioController.luau` — подключены **7 спокойных, нерезких бесплатных SFX** (`UiClick`, `TrashClear`, `CashCollect`, `BuyUpgrade`, `CueHit`, `LevelUp`, `CrowdCheer`) и тихий луп ночного города `AmbientCity` (`ProSoundEffects`, громкость `0.03–0.09`, автозатухание на концерте) прямо из Roblox Creator Store. Подключены в `UIController.luau` и `ConcertController.luau`.
- [x] `src/server/Services/WorldService.luau` — собран стилизованный вечерний город вокруг площадки: бульвар, тротуар, фонари с `PointLight`, лавочки, деревья, многоэтажный силуэт с окнами, сбалансированное освещение (`ClockTime = 17.6`, мягкий `Atmosphere` / `BloomEffect` / `ColorCorrectionEffect`).
- [x] `src/server/Services/PlotService.luau` — пересобрана сцена с алюминиевой фермой, LED-задником, колонками, прожекторами `SpotLight`, хромированной стойкой микрофона, промо-билбордом, 3 спорткарами с колёсами/фарами/неон-подсветкой, аккуратным мусором, изумрудной кассой с неоновой рамкой и **5 оригинальными фигурками артистов** (`Artist_*`, без чужих имён).
- [x] `src/client/Controllers/ConcertController.luau` — улучшенные анимированные зрители на концерте (руки вверх, волна под бит, без `Humanoid`) + 4 фоновых посетителя по краям площади + живое покачивание активного артиста на сцене.
- [x] `src/client/Controllers/TabletUI.luau` — пересобран планшет **CelebaOS** в ярком стиле референса пользователя: небесно-голубые обои с мягкими дугами, тёмная рамка с выступающей красной кнопкой `X`, плавающий левый док с 7 глянцевыми иконками (`Главная / Артисты / Карьера / Площадка / Стиль / Магазин / Настройки`) и переключателем `RU/EN`, главный экран с белыми карточками баланса/цели/уровней площадки, сеткой `3×2` приложений и тёмной карточкой сцены с **живыми 3D-моделями артистов Roblox (`ViewportFrame` напрямую из `Plot_1.StageArtists`)** — как на Главной, так и в каждой карточке вкладки `Артисты`. Проверено живыми скриншотами в Studio (`Home` + `Artists`), 0 ошибок в консоли.
- [x] `src/client/Controllers/UIController.luau` + `src/client/Controllers/ConcertController.luau` — адаптивный **PC + Mobile HUD** (по принципам `roblox-ui`, `game-ui-ux`, `game-ui-design`, `game-design-core`): `CoreUISafeInsets`, перестроение по `AbsoluteSize < 920` / `PreferredInput == Touch`, `ReducedMotionEnabled`, `NowPlayingPill` с анимированным эквалайзером (`Поёт: ...`), сворачиваемая карточка `ТЕКУЩЕЕ ЗАДАНИЕ` + стек уведомлений, ПК-подсказки `[F]/[C]/[M]` и `[ПРОБЕЛ]`, кнопка `КОНЦЕРТ` с живым таймером (`ШОУ • Xs`), выглядывающий планшет с бейджем, круглая кнопка FX для мобайла. Проверено живым Play Solo в Studio (найден и исправлен баг с `while screenGui.Parent do` до установки `Parent`).

### Выполнено в P2 (6 плотов, 5 тиров сцены, VFX, монетизация и бейджи)
- [x] **`EconomyConfig.PlotCount = 6`** + **`WorldService.luau`** — полноценный бульвар «Селеба Сити» в 2 ряда × 3 плота (все смотрят друг на друга через центральный бульвар `z = 0`), фонари, лавочки, входные световые арки и расширенный силуэт города.
- [x] **`PlotService.luau`** — **5 контрастных тиров сцены (`Lv.1 → Lv.5`)**: уличная сцена → клубный LED-задник и колонки → алюминиевая ферма → боковые LED-крылья и золотые башни → парящее световое кольцо `Mega Dome`; плюс **тур-автобус фанатов** (при `Promo >= 1`) и **реальные `ParticleEmitter` VFX** (конфетти во время шоу, дым `SMOKE`, огонь `FIRE`, золотые искры `ENCORE`).
- [x] **`MonetizationConfig.luau` + `MonetizationService.luau`** — эталонная лестница цен (**GamePasses:** `GoldenStage 39 R$`, `AutoCollect 49 R$`, `VipManager 129 R$`, `AutoUpgrade 149 R$`, `DoubleIncome 199 R$`, `MegaStage 699 R$`; **DevProducts:** `OfflineDouble 25 R$`, `CashGrant 29 R$`, `ServerHype 59 R$`), единый идемпотентный `ProcessReceipt` (`ProcessedReceipts`, возврат `PurchaseGranted` только после сохранения), `AutoCollect` цикл, безопасный `BadgeService:AwardBadgeAsync` (`FirstConcert`, `Level5`, `Level10` и др.), ручная `RU/EN` локализация без автоперевода.
- [x] **`TabletUI.luau`** — переработана вкладка **`Магазин`** (разделы `ПОСТОЯННЫЕ ПАССЫ` с цветовыми полосами тиров и `РАЗОВЫЕ БУСТЫ`).
- [x] **Проверки:** `stylua --check` (`0`), `selene .` (`0/0`), `luau-lsp analyze` (`0 errors`, `AwardBadgeAsync`), `rojo build` (`OK`), `lune run scripts/simulate_pacing.luau` (`PASSED`).

### Выполнено в черновике Masterplan (ОЧЕНЬ СЫРОЙ GREYBOX, НЕ ФИНАЛ)
- [x] **`src/server/Services/WorldService.luau`** — временный блоковый набросок «Селеба Сити» (`340×400` studs): бульвар `84` studs, `Spawn Plaza (0,0)` с черновым монументом-звездой и `4 SpawnLocation`, 2 черновых фудтрака, деревья с гирляндами (`Beam`, до 1 `PointLight` на дерево), кольцевая дорога с переходами, кирпичный периметр и золотой вечер (`ClockTime = 17.5`).
- [x] **`src/server/Services/PlotService.luau`** — черновой `PlotTemplate` (`72×56` studs, `Pivot` в центре, `FloorBase` верх `Y=0`, `AudioZone` `75×30×59`): координаты `Plot_1..3` (`-70, 0, -96/0/+96`, `+90°`) и `Plot_4..6` (`+70, 0, -96/0/+96`, `-90°`), зазор `24` studs, `Stage` `28×14` (`Lv.1–5`), `MicSound` L/R (`±17`), `Studio` `14×18` (сарай → лофт), `Cars` `14×20` (1 растущий слот), `Promo` `11×5`, `CollectPad` и `Trash_1..3` у входа `16` studs. Незанятые плоты показывают черновую витрину (`Plot_1/4 = Lv.1`, `Plot_2/5 = Lv.3`, `Plot_3/6 = Lv.5`).
- [x] **`src/client/Controllers/ConcertController.luau`** — локальная толпа переведена в координаты новой `FanZone` внутри `72×56` (`Y=0`).
- [x] **Проверки:** `stylua --check` (`0`), `selene .` (`0/0`), `luau-lsp analyze` (`0 errors`), `rojo build` (`OK`).
- [ ] **НЕ готово (далеко до финала):** все 3D-модели и декор — временные блоки; нет полноценного арт-пасса/текстур, анимаций артистов и NPC, живого `DataStoreService`, мультиклиента (`2+` игрока), реальных ID GamePasses/DevProducts/Badges, проверки `Permissions → Experiences` на всех 5 аудио, 3D-лидерборда на монументе и мобильного QA в Device Simulator.

### Выполнено в редизайне UI (воздушный минимализм iPadOS)
- [x] **`src/client/Controllers/TabletUI.luau`** — переработан под светлые минималистичные макеты: пастельный градиент (`#EEF4FF → #F5F0FF`), чистый белый левый док с яркими плоскими иконками и тонким синим индикатором, тонкие 1px бордеры (`#E2E8F0`), круглая кнопка `X`, `UIListLayout` в шапке подстраниц (без перекрытия `2 / 5`) + пилюля уровня `Lv.X`, левая колонка Главной (`БАЛАНС МЕНЕДЖЕРА`, тёмная `#0F172A` карточка сцены с `ViewportFrame`, `СЛЕДУЮЩАЯ ЦЕЛЬ`), правая колонка (`ПРИЛОЖЕНИЯ` `3×2`, `АПГРЕЙДЫ ПЛОЩАДКИ` на 5 тайлов `Сцена/Звук/Свет/Промо/Тачки`), вкладка `Артисты` с цветными левыми полосками, бейджами `● LIVE` / `REC` / `TIER X`, процентом записи в студии (`% • 00:42`) и 3-сегментным переключателем.
- [x] **`src/client/Controllers/UIController.luau` + `src/client/Controllers/ConcertController.luau`** — все жирные чёрные обводки заменены на тонкие `1px` линии (`#E2E8F0` / `#334155`), уведомления стали белыми карточками с круглым бейджем (`✓` / `●`), экран выглядывающего планшета — светлым, бейдж `Lv.X` — мягким янтарным, кнопка FX `ОГОНЬ! [SPACE]` — чистым плоским оранжевым пиллом без грубой обводки.
- [x] **Проверки:** `stylua --check`, `selene .`, `luau-lsp analyze`, `rojo build CelebaTycoon_Preview.rbxlx`. (Открыто в Roblox Studio для живого просмотра пользователем; живой скриншот в Play Solo ещё не снимался после последнего редизайна.)
- [ ] **Осталось перед публичным релизом (в Creator Hub / Studio):**
  - Визуально просмотреть 6-плотовый бульвар, 5 тиров сцены, тур-автобус и VFX (в момент коммита Studio была закрыта).
  - Создать реальные **GamePasses / DevProducts / Badges** в Creator Hub, вписать их ID в `MonetizationConfig.luau` и переключить `EnableRealPurchases = true`.
  - Проверить права `Permissions → Experiences` на всех 5 аудио для `Universe ID: 10795697611`.
  - Включить `API Services` + бесплатные **Private Servers** в настройках плейса.
  - Провести тест `DataStoreService`, мультиклиент (`Server & Clients`, 2+ игрока) и мобильный Device Simulator.
  - По желанию: подключить **Voice Chat через колонки сцены** (`AudioDeviceInput → AudioEmitter`), `OrderedDataStore` лидерборд и обложку POV со сцены.

### Передача коллеге / ИИ-агенту (актуальное состояние)
- **Опубликованный плейс:** `Place ID: 83118844376250`, `Universe ID: 10795697611` (для `Permissions → Experiences` на всех загруженных ассетах).
- **Длительность концертов:** `ConcertDurationSec = 30`, `TutorialConcertDurationSec = 30` (синхронизировано с 30-сек треками; `ConcertCueCount = 6`, `TutorialConcertCueCount = 5`, `AudioController` сбрасывает `TimePosition = 0` на старте каждого шоу).
- **Аудио готово в коде:** все 5 `AudioAssetId` прописаны в `CelebConfig.luau`, спокойные бесплатные SFX + тихий луп ночного города подключены в `AudioController.luau`.

### НЕ проверялось (оставить на тест перед P2)
- Реальный `DataStoreService` и сохранение после перезахода (включить `Experience Settings → Security → Enable Studio Access to API Services`).
- Мультиклиент (`Server & Clients`, 2+ игрока).
- Телефонный пресет в Device Simulator.
- Проигрывание аудио с устройства без SSL-ошибки сети (`HttpError: SslConnectFail` на CDN Roblox).

### Следующий этап: **P2 — Контент, 6 плотов и релизная полировка**
- [ ] Поднять `PlotCount` до `6` и собрать полноценную улицу («Селеба Сити») с авторскими `PlotTemplate`.
- [ ] Докрутить визуал артистов/зданий/авто и добавить переименуемые вывески.
- [x] Загружены и прописаны все 5 концертных битов (`AudioAssetId`) в `src/shared/Config/CelebConfig.luau`: `12:12` (`94247625090140`), `Gloom Lord` (`98075734483315`), `CrazyK1d` (`85706517148702`), `IgorKryp` (`83877024745568`), `Bratan` (`108612269647419`).
- [ ] Выдать всем 5 трекам доступ в **Creator Hub → Permissions → Experiences** для `Universe ID: 10795697611`.
- [ ] Особые концерты после 10 ур. (репутация лейбла) + `OrderedDataStore` лидерборд (раз в 60–120 сек).
- [ ] Безопасная монетизация (`MarketplaceService:GetProductInfo`, `ProcessReceipt` с журналом чеков и `PromptGamePassPurchaseFinished`).
- [ ] Включить `API Services` в Studio → проверить сохранения, `Server & Clients` (2+ игрока) и мобильный экран.

## 01 Audit v6 / Spotikaif
Проверены AGENTS, PROGRESS, p2-mary (чистая), origin/main 6f15879. Работа в отдельном клоне feature/spotikaif, резерв backup-v6. v1 хранит счётчик и таймеры, Studio автоматически завершает и повторяет запись. CustomAssets отсутствует в Rojo и локальном rbxlx. Пакеты Fitting02 и Celeba_Casting_01 не найдены. StyLua, Selene, LSP (ASCII-копия), Rojo, Lune прошли. Старый симулятор Active 3:24 / 11:21 до второго и третьего, ошибочно допускает цикл 42 с. Далее моделирование роялти и миграция без смены ключа хранилища.

## 02 Spotikaif / royalties and manual drops
В DataService схема 2 в том же хранилище, v1→зрелые релизы, таймеры сохранены. Streaming, CelebService, EconomyService, QuestService, Remotes, UI и симуляторы обновлены. Лимит 5 оставлен, коэффициент 1/√n. Дальше можно открывать дополнительные слоты через карьеру после повторной симуляции. Тесты StyLua, Selene, LSP, Rojo, Lune прошли. Расчёт с мгновенными ручными дропами и сбором кассы: первая песня 86 с, 2/3/5 артист 3:18/12:37/57:44, одно шоу 8:21/40:48/нет за 120 мин. Зрелые 25 без прочих бонусов $1737→2823/с. Проверены пустой каталог, миграция, дубли, лимиты, офлайн-кап, изоляция данных в Lune. Далее посещаемость, затем Studio.

## 03 Concert attendance and ticket yield
ConcertService, Streaming, ConcertController и CrowdController. Вместимость 40/100/240/500/1000, спрос по артисту, убывающий прирост, усталость одинаковой афиши до 90 с, сохранённый КД, FX-буст каталога до 120 с. NPC ограничены конфигом. StyLua/Selene/LSP/Rojo/Lune прошли, включая спрос, вместимость, усталость и FX. Модельный Active 3:46/14:02/59:55, Normal 4:01/17:52/79:41. Далее CustomAssets и движения.

## 04 Rojo CustomAssets and R15 validation
Пакеты Fitting02.rbxm и Celeba_Casting_01.rbxm не найдены на доступных дисках. Нет импорта 1212, GloomLord, CrazyK1d, IgorKryp, Bratan и проверки конкретных моделей. В assets/CustomAssets/Artists ожидаются очищенные одноимённые .rbxmx, для встроенного микрофона HasMicrophone=true. Настроены Rojo и Git, CharacterFactory проверяет R15 и суставы, Viewport восстанавливает прозрачность. StyLua, Selene, LSP, Rojo, Lune прошли. Далее движения.

## 05 R15 show choreography
ConcertController и CrowdController используют три восьмидольные фразы с фазой и амплитудой по артисту, пять движений толпы, общий BPM (при nil — условный темп по тиру), FX и спокойные режимы. До 30/10 Гц и пауза за 120 studs для толпы. Аудио не менялось. StyLua, Selene, LSP, Rojo, Lune прошли. Визуальный QA впереди. Далее пилот Plot_1.

## 06 Side A yard, street kit and Studio smoke place
В Play Solo пилот Plot_1 прошёл подбор, контракт, шоу 40/40, 4 FX, кассу, запись, выпуск, повтор, апгрейд и промо (SpotQA PASS, XP 245, аудитория 60). После осмотра подняты источники света и гирлянда, добавлены постеры, подключены все 6 через SessionKit, клубная стена и киоск. В CustomAssets три собственных .rbxmx из scripts/build_street.luau, 48 объектов вместе, проверены классы. Авто, микрофоны и студийная техника используют заготовки v6. Устранено отставание leaderstats после покупок. StyLua, Selene, LSP, Rojo, Lune прошли. smoke.project.json только для отдельного теста. Далее мобильный экран и Server & Clients.

## 07a Mobile layout and mock rejoin QA
Device Simulator S22 Ultra 772×360, проверены навигация и запись через планшет, HUD и FX. SpotQA PASS, persistence PASS через DataService mock, 300 секунд искусственного отсутствия, $720, повторное начисление и получение отклонены. После прогона добавлены GroundPivot моделям (лампы лежали), скрытие сенсорного управления в планшете, компактная шапка. StyLua, Selene, LSP, Rojo и Lune прошли. scripts/StudioSave.server.luau только в smoke.project.json. Далее повтор на телефоне и два клиента.

## 07b Verify two-player progression and refine plaza and HUD
На 0ef31be Server & Clients, S22 Ultra. Оба клиента прошли запись, релиз, защиту от повтора, промо и апгрейд. Plot_1 и Plot_2, разные таблицы Music, рекомендации 1 и 0 до второго апгрейда. У каждого 245 XP и 60 слушателей, после имитации 300 с отсутствия начислено по $720 один раз. Сохранение и загрузка в mock прошли для обоих. Перезапуск с реальным DataStore не проверен. Были ошибки CoreGui CreatorType и SSL в Studio. Проверены скрытие джойстика, экран трека, сцена 1→2 за $500 и вертикальные фонари.
После прогона ограничена частота уведомлений у кассы, добавлены виниловая награда вместо пересвеченной звезды, детали микшера, микрофона и авто. Финальные StyLua, Selene, Luau-LSP, Rojo, Lune прошли. Последние визуальные правки в Studio повторно не осмотрены. Следом проверить их, FPS на телефоне и R15 по получении пакетов.
