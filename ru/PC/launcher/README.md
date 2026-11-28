# Интерактивный launcher homeLab

> **Plane MCP: установка для agent.** Если `/mcp` показывает `plane: failed` и runner отсутствует, завершите текущую сессию и выполните разделы 3–9 [инструкции Plane MCP](../../LaaS/preparation/5-task-tracking/Plane-MCP.md). Она устанавливает uv и runner именно в homeLab под agent. Запись в registry не устанавливает MCP. В этом launcher проверяйте подключение через `/mcp` внутри сессии: отдельный `codex mcp list` не учитывает переданные ей аргументы `-c`.

> Блоки PowerShell/Bash ниже также сохранены в папке `scripts-README` рядом с документом; ссылка стоит перед каждым блоком. Это отдельные шаги инструкции, а не единый установщик: соблюдайте порядок, условия, пользователя и рабочий каталог, заменяйте указанные в тексте значения. Для сохранения переменных между шагами запускайте PowerShell-файлы через `. 'полный\путь\файл.ps1'`, Bash-файлы — через `source '/полный/путь/файл.sh'` в той же сессии соответствующей оболочки. Команды `exit`, подключения SSH и вход в WSL сохраняют исходное поведение; следующие шаги выполняйте в оболочке, указанной в тексте. Конфигурации, вывод команд и прочие блоки не являются скриптами. Архивные документы остаются архивными.

`startAgent.ps1` заменяет legacy launcher. PowerShell 7; Linux Python 3.11+; ext4 с POSIX ACL. Linux-helper устанавливается отдельно. Скрипт не мигрирует WSL и не создаёт пользователей автоматически.

## Обычный запуск

Для первого запуска прочитать [пошаговый разбор настройки и ошибок](first-run.md): где находится registry, почему требуется `isolationReviewed`, как проверить Docker и что означает `-Check`. Там же зафиксирован результат перехода на 29 октября 2026 года, отдельно от целевой схемы.

У `agent` допускается дополнительная группа `users` (её GID определяется по имени); остальные дополнительные группы блокируют запуск. При запуске CLI helper сбрасывает все дополнительные группы. Не выдавать группе `users` доступ к личным ключам и привилегированным ресурсам.

Файл скрипта: [README.block-001.ps1](scripts-README/README.block-001.ps1).

```powershell
startAgent.ps1
```

1. Список непосредственных подпапок `/builds/workspace`, включая скрытые; выбор номерами через запятую.
2. Enter без проектов предлагает весь workspace, затем требует ввести `ALL`. `q` отменяет запуск.
3. Выбор MCP; Enter означает «без MCP».
4. При выборе Plane — меню названий workspace из registry. Slug руками не вводится.
5. Итоговое подтверждение. Агент работает прямо в выбранных проектах, человек наблюдает в IDEA.

CLI берётся из `defaultAgent`; если там `null`, появится выбор Codex/Claude. Для нескольких проектов cwd — первый выбранный проект, остальные передаются через `--add-dir`. Так CLI не получает весь workspace только ради общего cwd.

## Установка после миграции

Сначала выполнить [миграцию homeLab](../WSL-migration-from-legacy.md): переименование, `engineer` и `agent`, `/builds/workspace`, закрытые home, interop/automount off. Не запускать новый helper в legacy AgentLab только ради обхода отсутствующего homeLab.

В Windows PowerShell 7, из этого каталога или установленного `E:\WSL\tools`:

Файл скрипта: [README.block-002.ps1](scripts-README/README.block-002.ps1).

```powershell
.\install-launcher.ps1
```

Installer помещает helper в `/usr/local/lib/homelab-launcher/launcher.py`, создаёт `/etc/homelab-launcher/registry.json` и root-only `/var/lib/homelab-launcher`. Существующий registry не перезаписывает. Обновление helper запрещено при активной/незавершённой сессии; прежняя версия сохраняется рядом. Installer не изменяет `.wslconfig`, пользователей, Docker и проекты.

Проверьте исполняемые файлы и PATH от agent. Если Node установлен через nvm, укажите в registry фактический каталог его `bin`: login shell и profile пользователя намеренно не запускаются.

Через административную сессию отредактировать registry:

Файл скрипта: [README.block-003.ps1](scripts-README/README.block-003.ps1).

```powershell
wsl -d homeLab -u root --cd / -- nano /etc/homelab-launcher/registry.json
```

Если nano не установлен, использовать доступный редактор из root-shell. Не редактировать конфигурацию через agent.

`registry.example.json` содержит Plane как настроечный шаблон. Если Plane не нужен, удалить запись из `mcps`. Перед использованием Plane подготовить runner и его credentials именно у agent. Runner должен читать свой env-файл и учитывать переданный `PLANE_WORKSPACE_SLUG`, а не всегда заменять его одним фиксированным slug. Токен не хранить в registry или аргументах. Существующий runner engineer не копируется автоматически.

В `planeWorkspaces` один раз внести реальные названия и slug. Например, только если такие workspace действительно существуют:

```json
"planeWorkspaces": [
  {"label": "Личные проекты", "slug": "personal"},
  {"label": "Работа", "slug": "work"}
]
```

Список сейчас локальный: недокументированные API Plane и браузерные cookies не используются. MCP registry поддерживает stdio (`command`, `args`), включая wrappers для HTTP-сервисов; прямой HTTP transport в этой версии не реализован.

`isolationReviewed` по умолчанию `false`. Установить `true` только после проверок основной инструкции: у agent нет sudo/привилегированных групп, доступа к личному home, Windows executable, Docker socket/API. Это подтверждение администратора, не автоматическое доказательство изоляции. Helper дополнительно проверяет группы, настройки WSL, активный binfmt interop и доступ к известным Docker sockets. Он не сканирует всю сеть на незащищённые Docker API. Если Docker Desktop даёт доступ agent, сначала отделить среду; не обходить проверку.

Проверка каталога и конфигурации без выдачи прав:

Файл скрипта: [README.block-004.ps1](scripts-README/README.block-004.ps1).

```powershell
startAgent.ps1 -Check
```

`-Check` показывает меню/registry и наличие незавершённой сессии; полные preflight-проверки выполняются при запуске. Первый рабочий запуск провести на тестовом проекте без секретов.

## Права, восстановление и ограничения

- Root-helper не запускает Git/CLI от root. Git status запускается от engineer, CLI — от agent с очищенным окружением.
- Журнал ACL/modes/владельцев записывается до изменения workspace. На старте проверяется весь workspace, чтобы исключить доступ к невыбранным публичным файлам и остаточные права.
- Один agent UID — одна сессия; внутри можно выбрать несколько проектов. Не использовать этот UID для постоянных служб, cron или других интерактивных процессов.
- При выходе закрывается `/builds`, завершаются все процессы agent, восстанавливаются права. Новые/заменённые/переименованные файлы остаются, получают владельца engineer и приватные права (600 либо 700 для директорий/исполняемых файлов). Права существующих объектов восстанавливаются по журналу.
- Отдельный guard восстанавливает права после смерти root-supervisor. SIGKILL всей WSL или выключение питания требуют recovery при следующем запуске; новый запуск не пропустит сохранённый журнал.

Файл скрипта: [README.block-005.ps1](scripts-README/README.block-005.ps1).

```powershell
startAgent.ps1 -Recover
```

Recovery не работает поверх живой сессии и никогда не останавливает WSL. При ошибке обхода gate остаётся закрытым, журнал сохраняется. После ручного исправления причины повторить recovery. Лог guard: `/var/lib/homelab-launcher/guard.log`.

**Консервативные ограничения первой версии:** старт отклоняет symlinks в workspace (включая внутренние), hardlinks файлов, вложенные mounts, special files, setuid/setgid, внешнюю `.git` и Git alternates. Это может затронуть node_modules/.venv и linked worktrees. Не удалять их автоматически ради запуска; перенести зависимости в отдельные кеши либо доработать и проверить поддержку ссылок. Symlink, созданный агентом во время сессии, сохраняется при cleanup без перехода по нему; перед следующим стартом требуется его review. Человек не перемещает каталоги и не меняет mounts/права параллельно.

Корень `/builds` должен оставаться root-owned и не writable для engineer/agent; workspace принадлежит engineer. Helper использует закреплённые file descriptors и `O_NOFOLLOW` для изменений прав. Отдельный UID/ACL не являются изоляцией сети и не отзывают уже скопированные данные из home agent.

Codex: launcher сначала читает фактический MCP-list, поимённо выключает невыбранные серверы, задаёт выбранные и повторно проверяет набор/transport. Пустая таблица MCP не очищает merged config. При несовместимом CLI запуск прерывается с cleanup. Claude: `--strict-mcp-config` с явно сформированным списком. Встроенные подтверждения команд не отключаются.

## Проверки разработки

Файл скрипта: [README.block-006.ps1](scripts-README/README.block-006.ps1).

```powershell
.\test-menu.ps1
```

Linux-тесты запускать от root в тестовой среде:

Файл скрипта: [README.block-007.sh](scripts-README/README.block-007.sh).

```bash
python3 test_launcher.py
```

Они используют временные каталоги и числовые UID 60101/60102; эти UID должны быть свободны. Тесты не создают реальные учётные записи. Проверяют выбор/ACL, cleanup, SIGKILL supervisor, защиту от ссылок, несколько каталогов и новую сессию после старой. Это не проверка реальной аутентификации CLI, Plane или всех механизмов Docker Desktop.

Источники: [Codex CLI](https://learn.chatgpt.com/docs/cli/reference), [Codex configuration](https://learn.chatgpt.com/docs/config-file/config-reference), [Claude CLI](https://code.claude.com/docs/en/cli-reference), [POSIX ACL](https://man7.org/linux/man-pages/man5/acl.5.html).
