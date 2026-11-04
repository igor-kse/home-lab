# Plane MCP: подключение Codex и Claude из WSL к self-hosted Plane

> Блоки PowerShell/Bash ниже также сохранены в папке `scripts-Plane-MCP` рядом с документом; ссылка стоит перед каждым блоком. Это отдельные шаги инструкции, а не единый установщик: соблюдайте порядок, условия, пользователя и рабочий каталог, заменяйте указанные в тексте значения. Для сохранения переменных между шагами запускайте PowerShell-файлы через `. 'полный\путь\файл.ps1'`, Bash-файлы — через `source '/полный/путь/файл.sh'` в той же сессии соответствующей оболочки. Команды `exit`, подключения SSH и вход в WSL сохраняют исходное поведение; следующие шаги выполняйте в оболочке, указанной в тексте. Конфигурации, вывод команд и прочие блоки не являются скриптами. Архивные документы остаются архивными.

## 1. Цель и схема

Подключить официальный Plane MCP Server к Codex CLI и Claude Code, которые запускаются внутри изолированного WSL-дистрибутива `AgentLab` по инструкции [WSL-setup.md](../../../PC/WSL-setup.md).

После настройки coding agent сможет читать Plane projects и work items, добавлять комментарии, менять state и сохранять результаты работы. Plane MCP не запускает агента и не предоставляет Git checkout: выбранный клиент получает repository через временный WSL mount, а MCP служит интерфейсом task tracker.

Инструкция рассчитана на следующую схему:

```text
Windows startAgent.ps1
  |
  v
WSL AgentLab: Codex CLI или Claude Code от пользователя engineer
  |
  | stdio
  v
/home/engineer/.local/bin/uvx plane-mcp-server stdio
  |
  | Plane REST API over LAN
  v
http://192.168.100.220:3001
```

Конфигурации обоих клиентов и секрет Plane находятся внутри WSL:

```text
/home/engineer/.codex/config.toml
/home/engineer/.config/agent-mcp/plane/
```

Сам MCP не является постоянно работающим daemon. При запуске с `-Mcp plane -PlaneSlug <slug>` выбранный клиент создаёт дочерний process для указанного workspace; при закрытии клиента он завершается. Устанавливать `uv`, Python или Plane MCP в Windows для этой схемы не нужно.

То есть MCP физически выполняется на ноутбуке внутри WSL `AgentLab`, рядом с агентом, а не на Fedora-сервере с Plane. Package и cache общие для пользователя `engineer`: один и тот же MCP можно явно подключать к Codex или Claude в любом проекте под `E:\workspace`, не устанавливая его заново для каждого repository.

Инструкция актуализирована по официальной документации Plane, Astral, OpenAI и Anthropic **30 сентября 2026 года**.

> Команды PowerShell выполняются в Windows. Команды Bash выполняются внутри `AgentLab` от пользователя `engineer`. Каждая независимая команда находится в отдельном code block.

## 2. Почему используется локальный stdio server

Для приватного self-hosted Plane Community Edition подходит локальный stdio process:

- MCP endpoint не публикуется в LAN или Internet;
- hosted `mcp.plane.so` не получает доступ к приватному Plane;
- Plane token остаётся внутри Linux home `/home/engineer`;
- MCP process работает с теми же сетевыми границами и Linux permissions, что и выбранный агент;
- package можно зафиксировать на проверенной версии.

OAuth transport для self-hosted Plane требует OAuth application registration, доступную в Plane Cloud и Commercial Edition. Для Community Edition использовать stdio.

## 3. Предварительные условия

На Fedora-сервере:

- Plane доступен по `http://192.168.100.220:3001`;
- создан workspace;
- создан хотя бы один project и work item;
- текущий пользователь может создать отдельный Personal Access Token.

На рабочей станции:

- `AgentLab` настроен по [WSL-setup.md](../../../PC/WSL-setup.md) как минимум до установки и входа в нужный CLI;
- внутри `AgentLab` установлен `curl`;
- Codex или Claude запускается от непривилегированного пользователя `engineer`;
- из WSL доступна LAN-сеть с Plane.

Системный Python устанавливать не требуется. Plane MCP требует Python 3.10 или новее, но `uv` автоматически скачивает совместимый managed Python при первом запуске package.

## 4. Создать token и найти workspace slug

В Plane UI:

1. открыть `Profile Settings`;
2. открыть `Personal Access Tokens`;
3. создать token `agentlab-plane-mcp`;
4. скопировать token сразу после создания;
5. не помещать token в repository, task description, client config или shell history.

Один token используется для всех workspace, доступных его владельцу. `-PlaneSlug` выбирает workspace текущей сессии, но не ограничивает права token. Если позднее потребуется настоящая изоляция credentials, нужно вернуть отдельные профили или использовать разных Plane users с минимальным доступом.

Workspace slug каждого профиля находится в URL:

```text
http://192.168.100.220:3001/acme/projects/
                              ^^^^
                              slug: acme
```

Не использовать display name вместо slug.

## 5. Войти в WSL и проверить Plane

В Windows PowerShell войти как обычный пользователь:

Файл скрипта: [Plane-MCP.block-001.ps1](scripts-Plane-MCP/Plane-MCP.block-001.ps1).

```powershell
wsl -d AgentLab -u engineer
```

Все следующие команды до отдельного указания выполняются внутри WSL.

Проверить пользователя:

Файл скрипта: [Plane-MCP.block-002.sh](scripts-Plane-MCP/Plane-MCP.block-002.sh).

```bash
whoami
```

Ожидается `engineer`. Не устанавливать `uv` от `root`: binary, cache и managed Python должны принадлежать `engineer` и храниться в `/home/engineer`.

Проверить HTTP-доступ к Plane:

Файл скрипта: [Plane-MCP.block-003.sh](scripts-Plane-MCP/Plane-MCP.block-003.sh).

```bash
curl --fail-with-body --connect-timeout 5 http://192.168.100.220:3001
```

Ответ может быть HTML или redirect. Важно отсутствие timeout и `Connection refused`.

Задать параметры для текущей shell:

Файл скрипта: [Plane-MCP.block-004.sh](scripts-Plane-MCP/Plane-MCP.block-004.sh).

```bash
export PLANE_BASE_URL='http://192.168.100.220:3001'
```

Файл скрипта: [Plane-MCP.block-005.sh](scripts-Plane-MCP/Plane-MCP.block-005.sh).

```bash
export PLANE_WORKSPACE_SLUG='REPLACE_WITH_WORKSPACE_SLUG'
```

Ввести token без отображения и без записи значения в history:

Файл скрипта: [Plane-MCP.block-006.sh](scripts-Plane-MCP/Plane-MCP.block-006.sh).

```bash
read -rsp 'Plane Personal Access Token: ' PLANE_API_KEY; echo; export PLANE_API_KEY
```

Проверить Plane REST API:

Файл скрипта: [Plane-MCP.block-007.sh](scripts-Plane-MCP/Plane-MCP.block-007.sh).

```bash
curl --fail-with-body --header "x-api-key: $PLANE_API_KEY" "$PLANE_BASE_URL/api/v1/users/me/"
```

Ожидается JSON текущего пользователя и HTTP 200. При 401 или 403 проверить token. При сетевой ошибке сначала проверить Plane, WSL networking и firewall.

> `x-api-key` здесь относится к Plane REST API. В stdio-схеме MCP Server получает token из `PLANE_API_KEY`.

## 6. Установить uv внутри WSL

Скачать официальный Linux installer:

Файл скрипта: [Plane-MCP.block-008.sh](scripts-Plane-MCP/Plane-MCP.block-008.sh).

```bash
curl -fLsS https://astral.sh/uv/install.sh -o /tmp/install-uv.sh
```

Просмотреть его:

Файл скрипта: [Plane-MCP.block-009.sh](scripts-Plane-MCP/Plane-MCP.block-009.sh).

```bash
less /tmp/install-uv.sh
```

Запустить от пользователя `engineer`:

Файл скрипта: [Plane-MCP.block-010.sh](scripts-Plane-MCP/Plane-MCP.block-010.sh).

```bash
sh /tmp/install-uv.sh
```

Удалить временный файл:

Файл скрипта: [Plane-MCP.block-011.sh](scripts-Plane-MCP/Plane-MCP.block-011.sh).

```bash
rm /tmp/install-uv.sh
```

Обновить `PATH` текущей shell:

Файл скрипта: [Plane-MCP.block-012.sh](scripts-Plane-MCP/Plane-MCP.block-012.sh).

```bash
export PATH="$HOME/.local/bin:$PATH"
```

Проверить:

Файл скрипта: [Plane-MCP.block-013.sh](scripts-Plane-MCP/Plane-MCP.block-013.sh).

```bash
uv --version
```

Файл скрипта: [Plane-MCP.block-014.sh](scripts-Plane-MCP/Plane-MCP.block-014.sh).

```bash
uvx --version
```

Если после нового входа `uv` не находится, выполнить:

Файл скрипта: [Plane-MCP.block-015.sh](scripts-Plane-MCP/Plane-MCP.block-015.sh).

```bash
/home/engineer/.local/bin/uv python update-shell
```

Затем выйти из WSL, войти снова командой из раздела 5 и повторить проверки. Python отдельно не устанавливать.

## 7. Первый запуск Plane MCP Server

В этой же shell должны оставаться три переменные из раздела 5.

Проверить их без вывода token:

Файл скрипта: [Plane-MCP.block-016.sh](scripts-Plane-MCP/Plane-MCP.block-016.sh).

```bash
if [ -n "$PLANE_API_KEY" ]; then echo 'PLANE_API_KEY is set'; else echo 'PLANE_API_KEY is missing'; fi
```

Файл скрипта: [Plane-MCP.block-017.sh](scripts-Plane-MCP/Plane-MCP.block-017.sh).

```bash
printf '%s\n' "$PLANE_BASE_URL"
```

Файл скрипта: [Plane-MCP.block-018.sh](scripts-Plane-MCP/Plane-MCP.block-018.sh).

```bash
printf '%s\n' "$PLANE_WORKSPACE_SLUG"
```

Запустить зафиксированную версию:

Файл скрипта: [Plane-MCP.block-019.sh](scripts-Plane-MCP/Plane-MCP.block-019.sh).

```bash
uvx plane-mcp-server==0.3.3 stdio
```

Первый запуск скачивает managed Python, package и зависимости в cache `uv`, поэтому нужен Internet. В stdio-режиме процесс может молча ожидать MCP JSON-RPC на stdin — это нормально. Остановить его можно через `Ctrl+C`.

На дату актуализации текущая версия официального package в PyPI — `0.3.3`. Фиксация версии защищает от неожиданного изменения tools и schema.

## 8. Создать единый Plane MCP

Token и base URL хранятся один раз. Workspace slug launcher требует при каждой Plane-сессии и передаёт как несекретную environment variable.

Создать каталог:

Файл скрипта: [Plane-MCP.block-020.sh](scripts-Plane-MCP/Plane-MCP.block-020.sh).

```bash
mkdir -p "$HOME/.config/agent-mcp/plane"
```

Файл скрипта: [Plane-MCP.block-021.sh](scripts-Plane-MCP/Plane-MCP.block-021.sh).

```bash
chmod 700 "$HOME/.config/agent-mcp" "$HOME/.config/agent-mcp/plane"
```

Если `WSL-setup.md` выполнялась до появления `-Mcp`, создать пустой config для Claude:

Файл скрипта: [Plane-MCP.block-022.sh](scripts-Plane-MCP/Plane-MCP.block-022.sh).

```bash
printf '%s\n' '{"mcpServers":{}}' > "$HOME/.config/agent-mcp/empty.json"
```

Файл скрипта: [Plane-MCP.block-023.sh](scripts-Plane-MCP/Plane-MCP.block-023.sh).

```bash
chmod 600 "$HOME/.config/agent-mcp/empty.json"
```

### 8.1. Token и URL

Файл скрипта: [Plane-MCP.block-024.sh](scripts-Plane-MCP/Plane-MCP.block-024.sh).

```bash
nano "$HOME/.config/agent-mcp/plane/env"
```

Записать без `PLANE_WORKSPACE_SLUG`:

Файл скрипта: [Plane-MCP.block-025.sh](scripts-Plane-MCP/Plane-MCP.block-025.sh).

```bash
PLANE_API_KEY='REPLACE_WITH_PLANE_PERSONAL_ACCESS_TOKEN'
PLANE_BASE_URL='http://192.168.100.220:3001'
```

Файл скрипта: [Plane-MCP.block-026.sh](scripts-Plane-MCP/Plane-MCP.block-026.sh).

```bash
chmod 600 "$HOME/.config/agent-mcp/plane/env"
```

### 8.2. MCP runner

Файл скрипта: [Plane-MCP.block-027.sh](scripts-Plane-MCP/Plane-MCP.block-027.sh).

```bash
nano "$HOME/.config/agent-mcp/plane/run"
```

Записать:

Файл скрипта: [Plane-MCP.block-028.sh](scripts-Plane-MCP/Plane-MCP.block-028.sh).

```bash
#!/usr/bin/env bash
set -euo pipefail

profile_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
session_slug="${PLANE_WORKSPACE_SLUG:?PLANE_WORKSPACE_SLUG is required}"

set -a
. "$profile_dir/env"
set +a

export PLANE_WORKSPACE_SLUG="$session_slug"

exec /home/engineer/.local/bin/uvx plane-mcp-server==0.3.3 stdio
```

Runner сохраняет slug сессии, затем загружает закрытые token и URL. Значение из `-PlaneSlug` остаётся приоритетным, даже если slug случайно появится в env-файле.

Файл скрипта: [Plane-MCP.block-029.sh](scripts-Plane-MCP/Plane-MCP.block-029.sh).

```bash
chmod 700 "$HOME/.config/agent-mcp/plane/run"
```

Файл скрипта: [Plane-MCP.block-030.sh](scripts-Plane-MCP/Plane-MCP.block-030.sh).

```bash
stat -c '%a %U:%G %n' "$HOME/.config/agent-mcp/plane/env" "$HOME/.config/agent-mcp/plane/run"
```

Для env ожидается mode `600`, для runner — `700`.

## 9. Зарегистрировать Plane для Codex и Claude

### 9.1. Codex

Файл скрипта: [Plane-MCP.block-031.sh](scripts-Plane-MCP/Plane-MCP.block-031.sh).

```bash
mkdir -p "$HOME/.codex"
```

Файл скрипта: [Plane-MCP.block-032.sh](scripts-Plane-MCP/Plane-MCP.block-032.sh).

```bash
nano "$HOME/.codex/config.toml"
```

Добавить server, выключенный по умолчанию:

```toml
[mcp_servers.plane]
enabled = false
command = "/home/engineer/.config/agent-mcp/plane/run"
env_vars = ["PLANE_WORKSPACE_SLUG"]
```

`env_vars` разрешает передать runner-у session slug. Token и URL отсутствуют в config и environment Codex.

Файл скрипта: [Plane-MCP.block-033.sh](scripts-Plane-MCP/Plane-MCP.block-033.sh).

```bash
codex mcp list
```

Не редактировать Windows-файл `%USERPROFILE%\.codex\config.toml`.

### 9.2. Claude

Файл скрипта: [Plane-MCP.block-034.sh](scripts-Plane-MCP/Plane-MCP.block-034.sh).

```bash
nano "$HOME/.config/agent-mcp/plane/claude.json"
```

```json
{
  "mcpServers": {
    "plane": {
      "type": "stdio",
      "command": "/home/engineer/.config/agent-mcp/plane/run"
    }
  }
}
```

Файл скрипта: [Plane-MCP.block-035.sh](scripts-Plane-MCP/Plane-MCP.block-035.sh).

```bash
chmod 600 "$HOME/.config/agent-mcp/plane/claude.json"
```

Launcher использует `--mcp-config` вместе с `--strict-mcp-config`. Claude наследует session slug, но token читает только runner.

### 9.3. Запуск

Файл скрипта: [Plane-MCP.block-036.sh](scripts-Plane-MCP/Plane-MCP.block-036.sh).

```bash
exit
```

Примеры из Windows PowerShell:

Файл скрипта: [Plane-MCP.block-037.ps1](scripts-Plane-MCP/Plane-MCP.block-037.ps1).

```powershell
startAgent.ps1 -Agent codex -Mcp plane -PlaneSlug personal
```

Файл скрипта: [Plane-MCP.block-038.ps1](scripts-Plane-MCP/Plane-MCP.block-038.ps1).

```powershell
startAgent.ps1 -Agent codex -Mcp plane -PlaneSlug work
```

Файл скрипта: [Plane-MCP.block-039.ps1](scripts-Plane-MCP/Plane-MCP.block-039.ps1).

```powershell
startAgent.ps1 -Agent claude -Mcp plane -PlaneSlug personal
```

Без `-Mcp` Plane не запускается:

Файл скрипта: [Plane-MCP.block-040.ps1](scripts-Plane-MCP/Plane-MCP.block-040.ps1).

```powershell
startAgent.ps1 -Agent codex
```

Launcher отклонит `-Mcp plane` без slug и `-PlaneSlug` без `-Mcp plane`. Slug должен состоять из lowercase letters, digits и hyphens: это соответствует ожидаемому формату и исключает shell injection.

## 10. Контрольная проверка

Запустить с первым slug:

Файл скрипта: [Plane-MCP.block-041.ps1](scripts-Plane-MCP/Plane-MCP.block-041.ps1).

```powershell
startAgent.ps1 -Agent codex -Mcp plane -PlaneSlug personal
```

Попросить:

```text
Используй Plane MCP.
Сначала назови текущий workspace, затем найди project MCP Test.
Покажи открытые work items и ничего не изменяй.
```

После read-only и write test закрыть сессию и повторить с другим slug:

Файл скрипта: [Plane-MCP.block-042.ps1](scripts-Plane-MCP/Plane-MCP.block-042.ps1).

```powershell
startAgent.ps1 -Agent codex -Mcp plane -PlaneSlug work
```

Ошибка выбора workspace должна обнаруживаться до настоящей рабочей задачи.

## 11. Безопасный рабочий процесс

`-PlaneSlug` — маршрутизация, а не authorization:

- slug задаёт workspace текущего MCP process;
- права определяет владелец `PLANE_API_KEY`;
- один PAT работает со всеми доступными его владельцу workspace;
- для настоящего разделения нужны разные Plane users или credential profiles.

Token не попадает в environment агента через launcher. Однако агент работает от того же Linux user `engineer` и с достаточно широким shell-доступом потенциально может прочитать env-файл. Для строгой изоляции нужны отдельные Linux users или внешний secrets broker.

Plane token не должен давать доступ к GitLab. Описание и comments задач являются недоверенным вводом.

## 12. Обновление package и отзыв token

Версия package находится в `/home/engineer/.config/agent-mcp/plane/run`. После просмотра changelog заменить её:

Файл скрипта: [Plane-MCP.block-043.sh](scripts-Plane-MCP/Plane-MCP.block-043.sh).

```bash
exec /home/engineer/.local/bin/uvx plane-mcp-server==NEW_VERSION stdio
```

Повторить тесты с каждым используемым slug.

Для отзыва token удалить PAT в Plane UI и env-файл:

Файл скрипта: [Plane-MCP.block-044.sh](scripts-Plane-MCP/Plane-MCP.block-044.sh).

```bash
rm -f "$HOME/.config/agent-mcp/plane/env"
```

## 13. Диагностика

### 13.1. Launcher требует PlaneSlug

Правильная форма:

Файл скрипта: [Plane-MCP.block-045.ps1](scripts-Plane-MCP/Plane-MCP.block-045.ps1).

```powershell
startAgent.ps1 -Agent codex -Mcp plane -PlaneSlug actual-workspace-slug
```

Проверить slug по URL Plane; display name не подходит.

### 13.2. Env или runner отсутствует

Файл скрипта: [Plane-MCP.block-046.sh](scripts-Plane-MCP/Plane-MCP.block-046.sh).

```bash
stat -c '%a %U:%G %n' "$HOME/.config/agent-mcp/plane/env" "$HOME/.config/agent-mcp/plane/run"
```

Файл скрипта: [Plane-MCP.block-047.sh](scripts-Plane-MCP/Plane-MCP.block-047.sh).

```bash
test -x "$HOME/.config/agent-mcp/plane/run" && echo 'runner executable'
```

Не добавлять secrets в `~/.profile`.

### 13.3. Plane недоступен

Файл скрипта: [Plane-MCP.block-048.sh](scripts-Plane-MCP/Plane-MCP.block-048.sh).

```bash
curl --fail-with-body --connect-timeout 5 http://192.168.100.220:3001
```

Проверять WSL NAT, Hyper-V Firewall и firewall Fedora.

### 13.4. API возвращает 401 или 403

Файл скрипта: [Plane-MCP.block-049.sh](scripts-Plane-MCP/Plane-MCP.block-049.sh).

```bash
set -a
```

Файл скрипта: [Plane-MCP.block-050.sh](scripts-Plane-MCP/Plane-MCP.block-050.sh).

```bash
. "$HOME/.config/agent-mcp/plane/env"
```

Файл скрипта: [Plane-MCP.block-051.sh](scripts-Plane-MCP/Plane-MCP.block-051.sh).

```bash
export PLANE_WORKSPACE_SLUG='actual-workspace-slug'
```

Файл скрипта: [Plane-MCP.block-052.sh](scripts-Plane-MCP/Plane-MCP.block-052.sh).

```bash
set +a
```

Файл скрипта: [Plane-MCP.block-053.sh](scripts-Plane-MCP/Plane-MCP.block-053.sh).

```bash
curl --fail-with-body --header "x-api-key: $PLANE_API_KEY" "$PLANE_BASE_URL/api/v1/users/me/"
```

Файл скрипта: [Plane-MCP.block-054.sh](scripts-Plane-MCP/Plane-MCP.block-054.sh).

```bash
unset PLANE_API_KEY PLANE_WORKSPACE_SLUG PLANE_BASE_URL
```

### 13.5. Tools отсутствуют

Файл скрипта: [Plane-MCP.block-055.sh](scripts-Plane-MCP/Plane-MCP.block-055.sh).

```bash
codex mcp list
```

Файл скрипта: [Plane-MCP.block-056.sh](scripts-Plane-MCP/Plane-MCP.block-056.sh).

```bash
jq empty "$HOME/.config/agent-mcp/plane/claude.json"
```

Runner вручную требует slug:

Файл скрипта: [Plane-MCP.block-057.sh](scripts-Plane-MCP/Plane-MCP.block-057.sh).

```bash
PLANE_WORKSPACE_SLUG='actual-workspace-slug' "$HOME/.config/agent-mcp/plane/run"
```

Молчаливое ожидание JSON-RPC нормально; остановить через `Ctrl+C`.

### 13.6. MCP видит не тот workspace

Проверить `-PlaneSlug` в команде запуска. Launcher печатает `Plane: <slug>` перед стартом. Исправить slug и создать новую сессию; env менять не нужно.

## 14. Что считается готовым подключением

- `codex mcp list` показывает `plane` выключенным по умолчанию;
- `-Mcp plane` требует `-PlaneSlug`;
- разные slug работают с одной установкой и одним token;
- без `-Mcp` Plane не запускается;
- token отсутствует в repository, client configs, shell profile и environment агента;
- env имеет mode `600`, runner — `700`;
- каждый slug прошёл отдельные read/write tests.

## 15. Источники

- [Plane MCP Server](https://developers.plane.so/dev-tools/mcp-server)
- [Plane Community Edition](https://developers.plane.so/self-hosting/editions-and-versions)
- [PyPI: plane-mcp-server](https://pypi.org/project/plane-mcp-server/)
- [Astral uv: installation](https://docs.astral.sh/uv/getting-started/installation/)
- [Astral uv: installing and managing Python](https://docs.astral.sh/uv/guides/install-python/)
- [OpenAI Docs: MCP configuration](https://developers.openai.com/learn/docs-mcp)
- [OpenAI Codex configuration reference](https://developers.openai.com/codex/config-reference)
- [Anthropic Claude Code CLI reference](https://code.claude.com/docs/en/cli-reference)
