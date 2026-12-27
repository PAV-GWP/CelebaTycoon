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
