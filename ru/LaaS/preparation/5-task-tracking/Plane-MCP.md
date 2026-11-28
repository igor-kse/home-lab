# Plane MCP: Codex и Claude в homeLab

Обновлено: 28 ноября 2026 года. Инструкция соответствует интерактивному `startAgent.ps1` из этого репозитория.

## 0. С какого пункта начать

Если `/mcp` показывает `plane: failed`, а `/home/agent/.config/agent-mcp/plane/run` отсутствует, **начните с раздела 3 и выполните разделы 3–9 по порядку**. В разделе 2 предварительно найдите реальный slug и подготовьте токен. Переустанавливать Plane, WSL или launcher для этого не нужно.

Сначала завершите текущую агентскую сессию штатно. Установка и проверки выполняются человеком в отдельном терминале: launcher допускает только одну сессию и при завершении останавливает все процессы пользователя `agent`. Перед следующим запуском launcher выйдите из установочной shell через `exit`.

PowerShell-блоки выполняются в Windows, Bash-блоки — в одной shell WSL от `agent`, если явно не указано иначе. Сохранённые рядом скрипты — отдельные шаги, не общий установщик; Bash-шаги с переменными выполняйте через `source` в той же shell. Блоки `text`/JSON — содержимое файлов или примеры, не команды. Не запускайте скрипты подряд автоматически.

## 1. Как устроено подключение

`Windows startAgent.ps1 → WSL homeLab / agent → локальный stdio runner → Plane REST API`.

Код проектов находится в `/builds/workspace`; launcher выдаёт временные ACL на выбранные каталоги. MCP не монтирует проекты и не создаёт checkout.

- `engineer` остаётся пользователем человека с собственными ключами.
- `agent` имеет свои `uv`, cache, runner и файл credentials в `/home/agent`.
- `/etc/homelab-launcher/registry.json` задаёт путь runner и список workspace, но не устанавливает зависимости и не создаёт runner.
- Codex получает MCP через аргументы `-c`; Claude — через `--strict-mcp-config` и `--mcp-config`. Для этого launcher не нужно добавлять Plane в пользовательский `config.toml` или создавать `claude.json`/`empty.json`.
- Launcher очищает окружение и не читает shell profile. Runner ниже использует абсолютные пути.

Не копируйте home или секреты `engineer` и не выдавайте `agent` доступ к ним. Установщик launcher устанавливает только helper/registry, а не Plane MCP. Основная схема описана в [WSL-setup.md](../../../PC/WSL-setup.md).

## 2. Подготовить URL, slug и токен

Откройте свой Plane. В адресе `http://192.168.100.220:3001/acme/projects/` slug — `acme`. Через переключатель пространств найдите нужные workspace. `personal` в старых примерах — шаблон, не обнаруженное пространство.

В настройках профиля Plane создайте отдельный Personal Access Token для этого подключения или используйте уже подготовленный подходящий токен. Сохраните его для ввода в разделе 5; не вставляйте в чат, Git, registry или командную строку. Доступ определяют права токена; выбранный slug сам по себе их не ограничивает.

Ниже URL `http://192.168.100.220:3001` соответствует текущему примеру HomeLab. Если адрес вашего Plane другой, замените его. Используется локальный stdio, а не публичный hosted MCP endpoint.

## 3. Войти как agent и проверить сеть

В Windows PowerShell:

Скрипт шага: [Plane-MCP.block-001.ps1](scripts-Plane-MCP/Plane-MCP.block-001.ps1).

```powershell
wsl -d homeLab -u agent --cd /home/agent
```

В WSL:

Скрипт шага: [Plane-MCP.block-002.sh](scripts-Plane-MCP/Plane-MCP.block-002.sh).

```bash
id -un
printf '%s\n' "$HOME"
command -v curl
command -v python3
```

Ожидаются `agent`, `/home/agent`, доступные `curl` и `python3`. Если пользователь или HOME другой, остановитесь и исправьте способ входа. Python 3 нужен и самому launcher. Не выполняйте следующие шаги от root.

Скрипт шага: [Plane-MCP.block-003.sh](scripts-Plane-MCP/Plane-MCP.block-003.sh).

```bash
curl --noproxy '*' --silent --show-error --output /dev/null --write-out 'HTTP %{http_code}\n' --connect-timeout 5 --max-time 15 http://192.168.100.220:3001
```

HTTP 200 или redirect подтверждает только доступ к веб-сервису, не токен, slug или MCP. При сетевой ошибке сначала проверьте адрес и доступ из WSL.

## 4. Установить uv и подготовить package

Все команды этого раздела выполняйте в терминале **WSL homeLab под пользователем agent**, открытом в разделе 3, а не в Windows PowerShell. `uv` — инструмент Astral для работы с Python; входящий в установку `uvx` будет запускать Plane MCP и подготавливать его зависимости. Здесь устанавливаются именно эти утилиты, а не сам сервис Plane.

Сначала проверьте, установлены ли оба исполняемых файла:

Скрипт шага: [Plane-MCP.block-004.sh](scripts-Plane-MCP/Plane-MCP.block-004.sh).

```bash
test -x /home/agent/.local/bin/uv && /home/agent/.local/bin/uv --version
test -x /home/agent/.local/bin/uvx && /home/agent/.local/bin/uvx --version
```

Если **обе команды вывели версии** `uv` и `uvx` без ошибок, пропустите блоки 005 и 006 и переходите к блоку 007 — загрузке пакета Plane MCP ниже. Если хотя бы одна команда ничего не вывела или завершилась ошибкой, выполните установку.

Следующий блок скачивает **Linux-установщик uv с официального сайта Astral**: [astral.sh/uv/install.sh](https://astral.sh/uv/install.sh). Ничего отдельно искать или скачивать через браузер не нужно. Вставьте весь блок в текущий терминал WSL: `mktemp -d` создаст приватную временную папку, `curl` сохранит в неё файл `install.sh`, а `less` откроет его для просмотра. На этом шаге установщик ещё не запускается.

Скрипт шага: [Plane-MCP.block-005.sh](scripts-Plane-MCP/Plane-MCP.block-005.sh).

```bash
uv_install_dir="$(mktemp -d)"
curl --fail --location --silent --show-error https://astral.sh/uv/install.sh -o "$uv_install_dir/install.sh"
less "$uv_install_dir/install.sh"
```

Чтобы закрыть просмотр `less`, нажмите **q**. Если скачивание завершилось ошибкой, сначала устраните её и повторите блок 005; к установке не переходите.

Затем **в том же терминале WSL** выполните следующий блок: переменная `uv_install_dir` должна сохраниться от предыдущего шага. Первая команда запускает скачанный установщик от `agent` и устанавливает `uv`/`uvx` в `/home/agent/.local/bin`, не изменяя shell profile. Остальные команды удаляют временный установщик и проверяют результат. В конце обе проверки должны вывести версии; при ошибке установки не переходите к загрузке Plane MCP.

Скрипт шага: [Plane-MCP.block-006.sh](scripts-Plane-MCP/Plane-MCP.block-006.sh).

```bash
UV_INSTALL_DIR=/home/agent/.local/bin UV_NO_MODIFY_PATH=1 sh "$uv_install_dir/install.sh"
rm -- "$uv_install_dir/install.sh"
rmdir -- "$uv_install_dir"
unset uv_install_dir
/home/agent/.local/bin/uv --version
/home/agent/.local/bin/uvx --version
```

Когда `uv` и `uvx` доступны, выполните следующий блок **в той же WSL под agent**. Теперь `uvx` загрузит пакет `plane-mcp-server` версии `0.3.3` и его зависимости, затем выведет установленную версию через метаданные Python. Ожидается `plane-mcp-server 0.3.3`. У этой версии нет поддерживаемого режима `--help`: передавать его серверу не нужно. Это подготовка локального MCP-инструмента, а не переустановка сервера Plane. Предварительная загрузка позволяет не тратить время первого MCP-подключения на установку:

Скрипт шага: [Plane-MCP.block-007.sh](scripts-Plane-MCP/Plane-MCP.block-007.sh).

```bash
/home/agent/.local/bin/uvx --python 3.12 --from plane-mcp-server==0.3.3 python -c 'from importlib.metadata import version; print("plane-mcp-server", version("plane-mcp-server"))'
```

Нужен доступ в Internet. `uv` при необходимости скачает managed Python. Сохранена версия `0.3.3`; это фиксация версии, а не обещание её совместимости со всеми версиями Plane. Ошибки установки нужно устранить до следующего шага.

## 5. Создать приватный файл credentials

Скрипт шага: [Plane-MCP.block-008.sh](scripts-Plane-MCP/Plane-MCP.block-008.sh).

```bash
umask 077
mkdir -p /home/agent/.config/agent-mcp/plane
chmod 700 /home/agent/.config/agent-mcp /home/agent/.config/agent-mcp/plane
touch /home/agent/.config/agent-mcp/plane/env
chmod 600 /home/agent/.config/agent-mcp/plane/env
nano /home/agent/.config/agent-mcp/plane/env
```

В редакторе запишите реальные значения; существующий рабочий токен не заменяйте шаблоном. Это содержимое файла, не команды для shell:

```text
PLANE_API_KEY='REPLACE_WITH_YOUR_TOKEN'
PLANE_BASE_URL='http://192.168.100.220:3001'
```

Slug в этом файле не задавайте. Файл имеет синтаксис Bash и будет загружаться runner. Агент может читать собственный токен; режим 600 защищает от других обычных пользователей, но не от самого `agent`.

## 6. Создать runner

Команда сохраняет резервную копию существующего runner, если он уже есть. Вставьте блок целиком:

Скрипт шага: [Plane-MCP.block-009.sh](scripts-Plane-MCP/Plane-MCP.block-009.sh).

```bash
if [ -e /home/agent/.config/agent-mcp/plane/run ]; then
  cp -p /home/agent/.config/agent-mcp/plane/run "/home/agent/.config/agent-mcp/plane/run.backup.$(date +%s)"
fi
cat > /home/agent/.config/agent-mcp/plane/run <<'PLANE_RUNNER'
#!/bin/bash
set -euo pipefail
session_slug="${PLANE_WORKSPACE_SLUG:?PLANE_WORKSPACE_SLUG is required}"
credentials=/home/agent/.config/agent-mcp/plane/env
uvx=/home/agent/.local/bin/uvx
[[ -r "$credentials" ]] || { echo 'Plane MCP: credentials file is missing or unreadable' >&2; exit 1; }
[[ -x "$uvx" ]] || { echo 'Plane MCP: /home/agent/.local/bin/uvx is missing or not executable' >&2; exit 1; }
set -a
. "$credentials"
set +a
: "${PLANE_API_KEY:?PLANE_API_KEY is missing}"
: "${PLANE_BASE_URL:?PLANE_BASE_URL is missing}"
export PLANE_WORKSPACE_SLUG="$session_slug"
exec "$uvx" --python 3.12 plane-mcp-server==0.3.3 stdio
PLANE_RUNNER
chmod 700 /home/agent/.config/agent-mcp/plane/run
/bin/bash -n /home/agent/.config/agent-mcp/plane/run
stat -c '%a %U:%G %n' /home/agent/.config/agent-mcp/plane/env /home/agent/.config/agent-mcp/plane/run
```

Ожидается владелец `agent`, режимы env `600`, run `700`. Runner пишет диагностику в stderr, не загрязняя MCP stdout. Slug из launcher сохраняется даже при случайном наличии другого slug в env-файле.

## 7. Проверить API и запуск без shell profile

Введите настоящий slug, не display name:

Скрипт шага: [Plane-MCP.block-010.sh](scripts-Plane-MCP/Plane-MCP.block-010.sh).

```bash
read -rp 'Plane workspace slug: ' PLANE_WORKSPACE_SLUG
export PLANE_WORKSPACE_SLUG
```

Проверка списка проектов не изменяет данные и не выводит токен. Credentials загружаются только в subshell:

Скрипт шага: [Plane-MCP.block-011.sh](scripts-Plane-MCP/Plane-MCP.block-011.sh).

```bash
(
  set -a
  . /home/agent/.config/agent-mcp/plane/env
  set +a
  /usr/bin/python3 - <<'PLANE_CHECK'
import json, os, urllib.request, urllib.error
from urllib.parse import quote
base = os.environ['PLANE_BASE_URL'].rstrip('/')
slug = os.environ['PLANE_WORKSPACE_SLUG']
url = base + '/api/v1/workspaces/' + quote(slug, safe='') + '/projects/'
request = urllib.request.Request(url, headers={'x-api-key': os.environ['PLANE_API_KEY']})
try:
    opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))
    with opener.open(request, timeout=15) as response:
        data = json.load(response)
        print('Workspace projects API: HTTP', response.status)
        projects = data if isinstance(data, list) else data.get('results', [])
        print('Projects returned on this page:', len(projects))
except urllib.error.HTTPError as error:
    print('Workspace projects API: HTTP', error.code)
    raise SystemExit(1)
except (urllib.error.URLError, TimeoutError):
    print('Network error: check Plane URL and WSL connectivity')
    raise SystemExit(1)
PLANE_CHECK
)
```

HTTP 200 подтверждает чтение списка проектов выбранного workspace, но не handshake MCP. 401/403 — проверить credentials и права; 404 — slug, доступ к workspace и URL API. Не выводите env-файл для диагностики.

Запустите runner с минимальным окружением без токена в аргументах:

Скрипт шага: [Plane-MCP.block-012.sh](scripts-Plane-MCP/Plane-MCP.block-012.sh).

```bash
env -i HOME=/home/agent USER=agent LOGNAME=agent PATH=/usr/local/bin:/usr/bin:/bin LANG=C.UTF-8 PLANE_WORKSPACE_SLUG="$PLANE_WORKSPACE_SLUG" /home/agent/.config/agent-mcp/plane/run
```

Если процесс остаётся запущенным и ждёт ввода, остановите его через Ctrl+C. Это проверяет запуск, но не MCP handshake; handshake проверяется в разделе 9. Если есть ошибка, исправьте её до запуска launcher. При нестандартном `path` registry повторите проверку и с ним. Отсутствующий `uvx` в PATH не мешает этому runner: его путь абсолютный.

Выйдите из установочной shell:

Скрипт шага: [Plane-MCP.block-013.sh](scripts-Plane-MCP/Plane-MCP.block-013.sh).

```bash
exit
```

## 8. Проверить registry launcher

В Windows PowerShell откройте административный registry:

Скрипт шага: [Plane-MCP.block-014.ps1](scripts-Plane-MCP/Plane-MCP.block-014.ps1).

```powershell
wsl -d homeLab -u root --cd / -- nano /etc/homelab-launcher/registry.json
```

Слейте следующие поля с существующим JSON, сохранив `agents`, `path`, `defaultAgent`, `isolationReviewed` и другие MCP. Не заменяйте файл целиком и не меняйте флаг изоляции ради MCP. Здесь `acme` — пример, замените на проверенный slug:

```json
{
  "mcps": {
    "plane": {
      "label": "Plane",
      "command": "/home/agent/.config/agent-mcp/plane/run",
      "args": []
    }
  },
  "planeWorkspaces": [
    {"label": "Мои проекты", "slug": "acme"}
  ]
}
```

Токен в registry не хранится. Workspace берутся из этого локального списка, не сканируются в Plane. Если путь runner уже правильный, менять его не нужно. Установщик launcher сохраняет существующий registry.

## 9. Запустить и проверить реальные инструменты

В Windows PowerShell:

Скрипт шага: [Plane-MCP.block-015.ps1](scripts-Plane-MCP/Plane-MCP.block-015.ps1).

```powershell
startAgent.ps1 -Check
startAgent.ps1
```

`-Check` проверяет каталог/config, но не запускает MCP. В меню выберите проект, MCP `Plane`, нужный workspace и подтвердите запуск. Старые параметры `-Agent`, `-Mcp`, `-PlaneSlug` текущий launcher не поддерживает. CLI определяется `defaultAgent` или меню при `null`.

Внутри Codex выполните `/mcp`, при необходимости `/mcp verbose`. Нужны подключённый `plane` и доступные tools. Затем попросите:

```text
Используй только Plane MCP для проверки доступа. Покажи проекты выбранного workspace и ничего не меняй. Если инструменты недоступны, сообщи об этом; проверку HTTP не выдавай за проверку MCP.
```

Сверьте проекты с Plane UI. Проверку записи делайте отдельно на тестовой задаче, только если она нужна. Для другого workspace завершите сессию и выберите его при новом запуске. В Claude проверьте MCP через его интерфейс и тот же read-only запрос.

## 10. Диагностика именно этой схемы

| Симптом | Что проверять |
| --- | --- |
| `plane: failed (0 tools)` | Фактические command/args текущего процесса, наличие runner, его запуск от `agent` по разделам 6–7, сообщение startup/handshake в логах этой сессии. |
| `No such file or directory` для runner | Разделы 3–6. Запись в registry не устанавливает runner. Проверять `/home/agent`, не пути engineer из старого гайда. |
| Отдельный `codex mcp list` говорит `No MCP servers configured yet` | Эта команда не наследует аргументы `-c` интерактивного процесса. Она не доказывает отсутствие Plane в текущей сессии. Использовать `/mcp` внутри неё. |
| `Auth: Unsupported` | Само по себе не доказывает неправильный Plane token. Для stdio credentials читает runner. Нужна фактическая ошибка запуска/API. |
| HTTP 200 главной страницы | Это не проверка token, workspace или MCP. Выполнить разделы 7 и 9. |
| Ошибка только при первом запуске/timeout | Сначала завершить загрузку package по разделу 4; затем проверить минимальное окружение. Не увеличивать timeout вслепую. |
| Видны чужие/неожиданные проекты | Сверить slug меню с registry и URL Plane; проверить права токена. Перезапустить с правильным выбором. |

Если нужен лог, ищите ошибку запуска Plane/handshake именно текущей сессии. Не публикуйте полный environment, credentials, сырую командную строку с возможными секретами или полный лог без проверки. Если лог недоступен, так и зафиксируйте; не подменяйте доказательство догадкой.

Готовность: runner и зависимости установлены у `agent`; API выбранного workspace отвечает; `/mcp` показывает инструменты; read-only запрос через MCP возвращает ожидаемые проекты. Эти документы не подтверждают прохождение проверок на конкретной машине.

Для обновления измените зафиксированную версию в runner, предварительно просмотрев release notes, прогрейте package и повторите разделы 7–9. Для отзыва доступа отзовите токен в Plane и завершите текущую MCP-сессию; удаление локального файла само по себе токен не отзывает.

## Источники

- [Plane MCP: stdio, переменные окружения, API](https://developers.plane.so/dev-tools/mcp-server)
- [Установка uv](https://docs.astral.sh/uv/getting-started/installation/)
- [Параметры установщика uv](https://docs.astral.sh/uv/reference/installer/)
- [Codex MCP](https://learn.chatgpt.com/docs/extend/mcp)
- [Launcher HomeLab](../../../PC/launcher/README.md)
