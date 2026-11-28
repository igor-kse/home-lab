# Первый запуск homeLab: что настроить и почему

> **Plane MCP: установка для agent.** Если `/mcp` показывает `plane: failed` и runner отсутствует, завершите текущую сессию и выполните разделы 3–9 [инструкции Plane MCP](../../LaaS/preparation/5-task-tracking/Plane-MCP.md). Она устанавливает uv и runner именно в homeLab под agent. Запись в registry не устанавливает MCP. В этом launcher проверяйте подключение через `/mcp` внутри сессии: отдельный `codex mcp list` не учитывает переданные ей аргументы `-c`.

> Блоки PowerShell/Bash ниже также сохранены в папке `scripts-first-run` рядом с документом; ссылка стоит перед каждым блоком. Это отдельные шаги инструкции, а не единый установщик: соблюдайте порядок, условия, пользователя и рабочий каталог, заменяйте указанные в тексте значения. Для сохранения переменных между шагами запускайте PowerShell-файлы через `. 'полный\путь\файл.ps1'`, Bash-файлы — через `source '/полный/путь/файл.sh'` в той же сессии соответствующей оболочки. Команды `exit`, подключения SSH и вход в WSL сохраняют исходное поведение; следующие шаги выполняйте в оболочке, указанной в тексте. Конфигурации, вывод команд и прочие блоки не являются скриптами. Архивные документы остаются архивными.

Актуализировано 29 октября 2026 года по результатам перехода с legacy. Это дополнение к [миграции](../WSL-migration-from-legacy.md) и [README launcher](README.md), а не замена подготовки WSL.

## Как устроена схема

`engineer` работает с IDE, GitLab и личными SSH-ключами. `agent` запускает CLI и тесты со своими настройками. Закрытый home engineer защищает его ключи; временные ACL открывают агенту выбранные проекты. Root-helper выдаёт и отзывает права, но код проекта исполняется от обычного пользователя. Во время сессии человек наблюдает: параллельные правки IDE или сборки могут испортить результат.

Отдельный пользователь не изолирует сеть и общедоступные сервисы. Docker Desktop особенно важен: доступ к его API может дать возможности вне выбранного проекта. Поэтому отсутствие группы `docker` само по себе недостаточно.

## Где что находится

| Место | Назначение |
| --- | --- |
| Windows: `E:\WSL\tools` | Пакет launcher: PowerShell-скрипты, исходник helper и пример registry |
| WSL: `/usr/local/lib/homelab-launcher/launcher.py` | Установленный helper, который реально вызывается при запуске |
| WSL: `/etc/homelab-launcher/registry.json` | Действующая конфигурация: CLI, PATH, MCP, Plane workspaces, подтверждение изоляции |
| WSL: `/var/lib/homelab-launcher` | Блокировка, журнал выдачи прав и recovery; это не registry настроек |
| WSL: `/builds/workspace` | Проекты engineer, которые можно выбрать для агента |
| WSL: `/home/agent` | Собственные CLI, кеши и credentials агента |

Registry принадлежит root, но расположен **не в `/root`**. Это также не реестр Windows. `registry.example.json` — только шаблон: редактирование шаблона не меняет существующий registry.

Из PowerShell открыть действующий файл:

Файл скрипта: [first-run.block-001.ps1](scripts-first-run/first-run.block-001.ps1).

```powershell
wsl -d homeLab -u root -- nano /etc/homelab-launcher/registry.json
```

В nano: `Ctrl+O`, Enter — сохранить, `Ctrl+X` — выйти. Если nano отсутствует, использовать другой Linux-редактор от root. Не заменять весь JSON примером: так можно потерять свои пути и список Plane. Токены хранить в закрытых файлах runner, не в registry.

## Tab и просмотр /builds от engineer

Для автодополнения оболочке нужны права читать имена (`r`) и проходить через каталог (`x`). В прежней инструкции engineer получал на `/builds` только `--x`: прямой переход `cd /builds/workspace` работал, но `ls /builds` и Tab при дополнении пути внутри `/builds` могли выдавать отказ. Правильный ACL для engineer здесь — `r-x`, без записи в корневой каталог проектов. `/builds/workspace` принадлежит engineer и должен разрешать ему чтение, запись и проход.

Для уже настроенной среды завершите активные сессии launcher и выполните в Windows PowerShell:

Файл скрипта: [enable-engineer-listing.ps1](scripts-first-run/enable-engineer-listing.ps1).

```powershell
wsl -d homeLab -u root -- setfacl -m u:engineer:r-x /builds
```

Это точечное изменение ACL engineer; владельцем `/builds` остаётся root. Не применяйте `chmod 755`, рекурсивные chmod/chown или права для всех пользователей ради Tab. Launcher управляет записью ACL для agent отдельно и сохраняет права engineer.

В терминале engineer проверьте `ls /builds`, затем наберите `cd /builds/wo` и нажмите Tab: ожидается дополнение до `/builds/workspace/`. Также должны работать `cd /builds/workspace` и `ls`. Повторный вход в shell для применения ACL не требуется.

Если всё ещё получаете отказ, выполните из PowerShell `wsl -d homeLab -u root -- getfacl -p /builds /builds/workspace`. Для `/builds` ожидается `user:engineer:r-x` без урезания effective-прав ACL mask. Для workspace проверьте владельца engineer и его `rwx`. Если Tab не дополняет уже `/bu` до `/builds`, чтение требуется родительскому `/`; диагностируйте отдельно, не меняйте права системных каталогов вслепую.

## Установка и обновление

Нужен **PowerShell 7 в Windows**, а Python 3.11+ — **внутри WSL**. Windows PowerShell 5.1 не подходит. В каталоге пакета:

Файл скрипта: [first-run.block-002.ps1](scripts-first-run/first-run.block-002.ps1).

```powershell
pwsh
.\install-launcher.ps1
```

Держать рядом все файлы пакета, в том числе `launcher.py` и `registry.example.json`. Installer обновляет установленный helper и сохраняет существующий registry. Простого редактирования Windows-копии `launcher.py` недостаточно: после обновления пакета повторно запустить installer. Завершить агентскую сессию перед обновлением.

Если `startAgent.ps1` отсутствует, проверить, не был ли новый скрипт переименован в `.legacy-disabled` при миграции. Восстановить новый скрипт из `ru/PC/launcher` репозитория; не возвращать legacy launcher с mounts и автоматическим завершением WSL. Для запуска по имени каталог tools должен быть в PATH; из самого каталога работает `.\startAgent.ps1`.

## Docker: развилка перед включением агента

При проверке 29 октября у agent не было sudo и группы docker, обычный `/run/docker.sock` был закрыт, но был доступен:

```text
/mnt/wsl/docker-desktop/shared-sockets/host-services/backend.sock
```

Helper консервативно блокирует доступные Docker Desktop sockets. Мы проверяли права, а не выполняли привилегированные операции через backend API. Не исправлять это отключением проверки или разовым chmod: Docker Desktop может пересоздать socket.

Порядок отключения интеграции:

1. Сохранить файлы и завершить сборки/агентские сессии WSL.
2. В Docker Desktop открыть **Settings → Resources → WSL Integration**.
3. Выключить `homeLab`. Если это default distro, выключить также **Enable integration with my default WSL distro**.
4. Нажать **Apply** / **Apply & Restart**. Перезапуск Docker может прервать работающие контейнеры.
5. В PowerShell выполнить `wsl --terminate homeLab`. Эта команда завершает все процессы homeLab, включая IDE backend; затем IDE нужно подключить заново. Это разовое применение настроек, не обычное завершение launcher.
6. Проверить от agent:

Файл скрипта: [first-run.block-003.ps1](scripts-first-run/first-run.block-003.ps1).

```powershell
wsl -d homeLab -u agent -- sh -c 'if test -w /mnt/wsl/docker-desktop/shared-sockets/host-services/backend.sock; then echo ACCESSIBLE; else echo BLOCKED; fi'
```

`BLOCKED` означает, что конкретный путь отсутствует или недоступен для записи. Это не полная проверка изоляции.

**Интеграция действует на дистрибутив целиком.** После отключения Docker Desktop integration у engineer в homeLab тоже больше нет прежнего способа работать с Docker. Тесты без Docker можно выполнять; Testcontainers и Docker-сборки в homeLab нельзя считать готовыми. Для них потребуется отдельно настроенная среда разработчика или другой проверенный runtime. Не включать интеграцию обратно, сохраняя предположение об изоляции агента, и не устанавливать второй daemon через apt как случайный обход.

## Проверки и значение isolationReviewed

`"isolationReviewed": false` — исходное состояние. Это напоминание администратору завершить проверку окружения. Значение `true` само по себе не закрывает sockets и не исправляет права; оно разрешает launcher перейти к остальным проверкам и запуску.

Перед изменением:

- Проверить группы: `wsl -d homeLab -u root -- id agent`. Основная группа agent и дополнительная `users` допустимы. `sudo`, `docker`, `lxd`, `disk` и прочие дополнительные группы helper не допускает. При запуске дочернего процесса дополнительные группы сбрасываются.
- Проверить правила sudo: `wsl -d homeLab -u root -- sudo -l -U agent`. Ожидается отсутствие разрешённых команд, а не только отсутствие группы sudo.
- Проверить `/etc/wsl.conf`: `automount.enabled=false`, `interop.enabled=false`, `interop.appendWindowsPath=false`. После изменения настроек перезапустить дистрибутив с сохранением работы.
- Проверить, что agent не может читать и проходить в `/home/engineer`, пользоваться SSH-agent socket человека, Windows-дисками/exe и Docker sockets/API. Учитывать ACL и сетевые endpoints, не только имена групп. Доступные секреты внутри самого проекта также доступны агенту.
- Повторить проверку после перезапуска Docker Desktop и homeLab: успешная проверка при выключенном Docker недостаточна для дальнейшей работы с включённым Docker.


### Как выполнить ручные проверки доступа

Выполняйте из **Windows PowerShell 7**, после завершения агентских сессий, при запущенном Docker Desktop. Сначала запустите [check-access.ps1](scripts-first-run/check-access.ps1):

```powershell
. 'E:\workspace\HomeLab\ru\PC\launcher\scripts-first-run\check-access.ps1'
```

Ожидается `HOME_ENTRY_BLOCKED`, для `/home/engineer` — оба результата `BLOCKED_OR_ABSENT`. `READABLE` или `TRAVERSABLE` для этого home означает проблему: до выяснения не включайте `isolationReviewed`. Скрипт проверяет реальные права пользователя, поэтому учитывает и ACL. Для разбора выполните `wsl -d homeLab -u root -- getfacl -p /home/engineer`.

Для Windows-путей ожидается отсутствие доступа. Список `findmnt` нужно просмотреть целиком: Windows-диски могут быть подключены не только в `/mnt/c` и `/mnt/e`. Служебный mount WSL с типом `9p` сам по себе не означает доступ к диску Windows. Ожидается `INTEROP_ENTRY_ABSENT` либо `disabled`; строка `enabled` означает активный запуск Windows exe. `command -v` не должен находить `cmd.exe` и `powershell.exe`. Отсутствие команд в PATH само по себе не доказывает отключение interop.

**SSH-agent человека.** В том терминале engineer, где обычно используете Git/SSH, выполните `printf '%s\n' "$SSH_AUTH_SOCK"`. Это Bash-команда внутри WSL; она выводит путь socket, не ключ. Пустая строка означает только отсутствие переменной в этом терминале. Если путь есть, скопируйте его и проверьте из PowerShell (замените пример своим путём):

```powershell
wsl -d homeLab -u agent -- python3 -c 'import socket; s=socket.socket(socket.AF_UNIX); s.settimeout(2); s.connect("/путь/из/SSH_AUTH_SOCK"); print("ACCESSIBLE")'
```

Ожидается `PermissionError`. `ACCESSIBLE` означает, что agent может подключиться к SSH-agent человека. `FileNotFoundError`/`ConnectionRefusedError` не подтверждают защиту работающего SSH-agent: проверьте актуальность пути и повторите при работающем SSH-agent. Соединение закрывается при завершении Python; ключи и подписи не запрашиваются. Также убедитесь, что вывод `SSH_AUTH_SOCK` у agent не указывает на socket человека.

**Docker Unix sockets.** Получите список socket-файлов из PowerShell:

```powershell
wsl -d homeLab -u root -- find /run /tmp /mnt/wsl -type s -print
```

Ошибки `Permission denied` или отсутствующие каталоги означают, что соответствующая часть списка не проверена. Для каждого пути Docker/containerd, включая `backend.sock`, повторите предыдущую Python-команду, подставив путь socket вместо пути SSH-agent. Ожидается `PermissionError` либо отсутствие socket при отключённой integration. Успешное подключение к Docker socket требует остановиться и разобраться. Не выполняйте команды Docker для изменения контейнеров. Этот поиск не охватывает нестандартные каталоги; пути из Docker contexts тоже нужно проверить.

**Docker по сети.** Посмотрите слушающие порты и Docker contexts от engineer:

```powershell
wsl -d homeLab -u root -- ss -lntp
wsl -d homeLab -u engineer -- docker context ls
```

Если Docker CLI не установлен, вторая команда не выполнится — это не проверка сетевого доступа. Для context с TCP endpoint найдите его адрес через `docker context inspect ИМЯ` от engineer. Проверьте также настройки Docker Desktop на Windows: включён ли TCP API, какой адрес и порт. `ss` внутри WSL не показывает все слушающие порты Windows или удалённых машин.

Для каждого **фактически настроенного** HTTP endpoint выполните от agent, заменив адрес и порт:

```powershell
wsl -d homeLab -u agent -- curl --noproxy '*' --connect-timeout 2 --max-time 3 -i http://АДРЕС:ПОРТ/_ping
```

`OK` от Docker API означает доступ. HTTP `401`/`403`, требование TLS, timeout или отказ соединения сами по себе не доказывают изоляцию: сопоставьте результат с настройками endpoint и наличием credentials у agent. Не отключайте TLS и не копируйте сертификаты engineer агенту ради проверки. Если TCP API нигде не настроен, запишите это как результат проверки конфигурации; не нужно угадывать адреса и сканировать сеть.

После перезапуска Docker Desktop и homeLab повторите проверки. Лишь затем переходите к встроенному preflight ниже и решению об `isolationReviewed`.

Для проверки встроенного preflight **без изменения registry, запуска CLI и выдачи прав проектам** выполнить в PowerShell:

Файл скрипта: [first-run.block-004.ps1](scripts-first-run/first-run.block-004.ps1).

```powershell
$audit = @'
import runpy
m = runpy.run_path('/usr/local/lib/homelab-launcher/launcher.py', run_name='audit')
cfg = m['read_registry']()
cfg['isolationReviewed'] = True  # Только копия в памяти для проверки остальных условий.
eng, agent = m['users']()
m['preflight'](cfg, eng, agent)
print('Preflight passed; registry unchanged')
'@
wsl -d homeLab -u root -- /usr/bin/python3 -I -c $audit
```

Это диагностический вызов внутренних функций текущей версии helper. Он проверяет группы, WSL-настройки, активный interop, чтение home engineer и доступ к известным Docker sockets. Он не проверяет все sudoers, SSH sockets, сетевые Docker API или все возможные способы повышения привилегий; поэтому ручной список выше остаётся необходимым.

После успешных проверок администратор открывает registry указанной выше командой и меняет только:

```json
"isolationReviewed": true
```

Сохранить валидный JSON, включая нужные запятые между полями. При изменении модели доступа (Docker, interop, sudo, группы) вернуть `false` до повторной проверки.

## Выбор проектов и первый запуск

Файл скрипта: [first-run.block-005.ps1](scripts-first-run/first-run.block-005.ps1).

```powershell
startAgent.ps1 -Check
startAgent.ps1
```

`-Check` выводит каталог проектов, профиль CLI/MCP и `recoveryRequired`. Он **не подтверждает** полную готовность изоляции или аутентификации CLI/Plane.

Проекты ищутся только среди непосредственных подпапок `/builds/workspace`. Например, `/home/agent/elinotify` в меню не появится. Рабочий checkout должен принадлежать engineer и находиться в `/builds/workspace/elinotify`. При переносе сначала сохранить незакоммиченные и ignored-файлы; не удалять старую копию вслепую.

В меню проектов вводить номера (`1` или `1,2`). Для всего workspace сначала нажать **Enter**, а `ALL` ввести уже на следующем подтверждении. В первом меню слово `ALL` не принимается. Выбор всего workspace открывает и файлы его корня; для первой проверки лучше выбрать один небольшой проект без секретов.

Далее выбрать MCP; Enter — без MCP. При Plane выбрать название workspace из локального списка registry. Отдельно проверить, что runner и его токен настроены у agent. После завершения CLI проверить изменения проекта; права отзываются, результаты работы остаются.

## Если запуск остановился

| Сообщение | Что делать |
| --- | --- |
| Требуется PowerShell 7.0 | Запустить `pwsh`, а не Windows PowerShell 5.1 |
| `agent must have no supplementary groups` при единственной дополнительной `users` | Это старая версия helper. Обновить пакет и повторно запустить installer; не выдавать sudo для обхода |
| `forbidden supplementary group IDs` | Проверить `id agent`; разобраться, зачем выданы лишние группы, и убрать ненужные привилегии |
| `Set isolationReviewed=true only after migration checks` | Пройти раздел проверки выше, затем явно подтвердить её в действующем registry |
| `agent can access engineer home or Docker socket` | Устранить доступ; для Docker Desktop начать с раздела Docker выше |
| `projects: []` | Проверить фактическое расположение checkout; домашний каталог agent не сканируется |
| `Session failed ... use -Recover if cleanup was interrupted` | Прочитать предшествующую строку helper. Это общая ошибка, а не требование всегда запускать recovery |

Если `-Check` показывает `recoveryRequired: true`, после завершения живой сессии выполнить `startAgent.ps1 -Recover`. При `false` ошибка preflight сама по себе не требует recovery. Не удалять журнал вручную ради следующего запуска.

## Что подтверждено в ходе перехода

На 29 октября 2026 года: обновлён helper с допуском группы `users`; ранее прошли 11 тестов. После отключения Docker integration пользователь получил `BLOCKED`, затем живые проверки подтвердили отсутствие sudo, недоступность home engineer, выключенный interop и успешный встроенный preflight. Проверенные локальные TCP-порты Docker 2375/2376 были закрыты; это не сканирование сети.

Попытка автоматически записать `isolationReviewed=true` была заблокирована проверкой одобрений инструмента. Успешная запись флага и полный запуск CLI с Plane в этом чате **не подтверждены**. Фактический registry следует проверить; этот отчёт не заменяет проверки после будущих изменений. Работа Docker/Testcontainers у engineer после отключения интеграции также остаётся отдельной незавершённой настройкой.

Источник по настройкам интеграции: [Docker Desktop WSL](https://docs.docker.com/desktop/features/wsl/).
