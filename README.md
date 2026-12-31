# CourtyardCareer — музыкальная карьера и жители Music City

[CourtyardCareer.rbxlx](./CourtyardCareer.rbxlx) — актуальная игра для Roblox Studio (Download raw file). В ней 106 скриптов, карта и гардероб NpcWardrobe. На улицах появились гости кафе, очереди, прохожие и уличные выступления. Лимит активных уличных NPC: 42 на ПК и 27 на сенсорных устройствах.

Волны 1–3: сохранён локальный срез перед доработкой города и сцен. Тестовые ресурсы при входе отключены. Для интро Night Arrival нужен локальный файл SoundMasters/Night_Arrival.ogg (в Git его нет). В Studio до старта Play можно вызвать require(game.ServerStorage.LoadSoundMasters)() в Command Bar и выбрать файл. Постоянный ID не задан.

Для пересборки используйте именно CourtyardCareer.rbxlx с выключенной выдачей тестовых ресурсов. CelebaCourtyard.rbxlx — архивная версия без нового гардероба. В Studio используется тестовое хранилище.

Для пересборки из корня проекта нужны Python 3 и Rojo в PATH. Команда `python scripts/courtyard.py` пишет `../CourtyardClean.rbxlx`. При изменении исходников скопируйте результат в CourtyardCareer.rbxlx перед коммитом. Режимы `--late` и `--qa` создают отдельные файлы для поздней игры и автоматической проверки. Запускайте их только в локальной Studio. Обычный rojo build собирает только скрипты.

Проверки и расчёты описаны в [PROGRESS.md](./PROGRESS.md). Формулы проверяются командой `lune run scripts/tests/courtyard.luau`, темп прохождения — `lune run scripts/career_sim.luau`.

---

## Архив исходной сборки

# Music Concert Tycoon

**Открывайте [CelebaCourtyard.rbxlx](./CelebaCourtyard.rbxlx) в Roblox Studio.** Это полная сборка с картой, моделями и 95 скриптами. Для загрузки с GitHub выберите Download raw file.

- В этой версии: 15 уровней сцены, VIP-флот, две трассы паркура, обновлённая аллея Music City, Спотикайф, магазин, колесо фортуны и ежедневные награды.
- Для работы с кодом откройте копию этого места, запустите `rojo serve default.project.json` в корне и подключитесь через плагин Rojo. Синхронизируются исходники из `src/`. Карта и модели хранятся в самом месте, папка `assets/` относится к предыдущей версии StageKit. Команда `rojo build` проверяет код и структуру, но не собирает полную карту.
- В Studio включены тестовые ресурсы для mock-профиля. Реальные покупки отключены. Межсерверные рейтинги не проверялись в опубликованной игре.
- SHA-256 исходного файла места: `449d6f861ae102c28e3ac925f6afd24f143171599d265967405ded74383e8fd2`.

---

## Архив: описание раннего прототипа

# CelebaTycoon (Roblox + Rojo)

> **⚠️ РАННИЙ ПРОТОТИП (ОЧЕНЬ СЫРОЙ WIP / GREYBOX)**
> Проект **далеко не готов** и даже близко не является финальной версией.
> Карта (`340×400`), здания, плоты (`72×56`), фигурки артистов, машины и сцена сейчас собраны **кодом из примитивов как временный черновик (greybox)** — чтобы проверять масштаб, логику и общую раскладку.
> Все 3D-модели, архитектура, полировка UI, реальные сохранения, мультиплеер-тесты, монетизация и публикация в Creator Hub ещё **предстоят**.

Стартовый прототип тайкона менеджера концертов и фан-встреч, готовый для работы в **Antigravity + Roblox Studio + Git**.

## Структура проекта
- `src/shared/` → `ReplicatedStorage.Shared` (общие конфиги, математика, константы — без секретов!)
- `src/server/` → `ServerScriptService.Server` (авторитетная экономика, сохранения, покупки)
- `src/client/` → `StarterPlayer.StarterPlayerScripts.Client` (UI, анимации, запросы на сервер)
- `rokit.toml` — закреплённые версии CLI-инструментов (`rojo`, `selene`, `stylua`, `wally`, `luau-lsp`, `lune`)
- `default.project.json` — маппинг Rojo в дерево Roblox Studio
- `AGENTS.md` — правила проекта для ИИ-агентов

## Быстрый старт
```powershell
# 1. Синхронизация в Roblox Studio (после установки плагина Rojo)
rojo serve

# 2. Проверка кода и типов
selene .
stylua --check src
luau-lsp analyze --definitions=globalTypes.d.luau --sourcemap=sourcemap.json src

# 3. Тест сборки плейса
rojo build default.project.json -o check.rbxlx

# 4. Генерация sourcemap для автодополнения luau-lsp
rojo sourcemap default.project.json --output sourcemap.json
```

## Подключение Roblox Studio MCP (для ИИ напрямую в Studio)
1. Установите и откройте **Roblox Studio**, войдите в аккаунт и откройте плейс.
2. В Studio откройте **Assistant → `…` → Settings → MCP Servers** (или *Manage MCP Servers*).
3. Включите **Enable Studio as MCP server**.
4. В блоке **Quick Connect** включите **Antigravity** (а товарищу — **ChatGPT (codex)**).
5. Перезапустите чат, чтобы инструменты Studio подгрузились.

## Совместная работа
- **Код (`src/`):** через Git/GitHub + Rojo.
- **Карта, 3D, UI, освещение:** в Roblox Studio **Team Create** (в рамках общей Group).
