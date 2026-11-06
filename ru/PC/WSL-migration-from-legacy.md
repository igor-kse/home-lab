# Переход с legacy AgentLab на homeLab для разработки и агентов

> Блоки PowerShell/Bash ниже также сохранены в папке `scripts-WSL-migration-from-legacy` рядом с документом; ссылка стоит перед каждым блоком. Это отдельные шаги инструкции, а не единый установщик: соблюдайте порядок, условия, пользователя и рабочий каталог, заменяйте указанные в тексте значения. Для сохранения переменных между шагами запускайте PowerShell-файлы через `. 'полный\путь\файл.ps1'`, Bash-файлы — через `source '/полный/путь/файл.sh'` в той же сессии соответствующей оболочки. Команды `exit`, подключения SSH и вход в WSL сохраняют исходное поведение; следующие шаги выполняйте в оболочке, указанной в тексте. Конфигурации, вывод команд и прочие блоки не являются скриптами. Архивные документы остаются архивными.

Дата: 28 октября 2026 года. Инструкция для уже настроенной среды по [legacy-документу](WSL-agent-only-legacy.md). Целевое устройство и требования к launcher описаны в [WSL-setup.md](WSL-setup.md).

Команды ниже — план выполнения человеком, а не отчёт о проведённой миграции. Дистрибутив не пересоздаём: переименовываем регистрацию AgentLab в homeLab, сохраняем engineer и добавляем agent. До шага 3а команды используют старое имя AgentLab, после — homeLab. Если исходное имя другое, заменить только исходное имя в проверках и backup-командах.

**Граница готовности:** новый [launcher и installer](launcher/README.md) реализованы. После миграции установить Linux-helper, настроить registry и пройти проверки изоляции на этой машине. Старый launcher не является заменой нового.

## Что меняется

| Было | Станет |
|---|---|
| Проекты на E:\workspace, временные mounts в /workspace | Основные проекты в /builds/workspace |
| CLI работают от engineer | IDE и GitLab от engineer, агенты от agent |
| Общие home, ключи и кеши | Раздельные home, credentials и кеши |
| startAgent.ps1 монтирует Windows-каталог | Интерактивный launcher выдаёт ACL на выбранные рабочие проекты |
| Последний выход агента завершает WSL | Завершаются процессы agent, закрывается доступ к выбранным проектам; IDE продолжает работать |
| Агент использует общий Docker Desktop | У agent нет доступа к Docker; среда Docker для engineer настраивается отдельно после отключения integration homeLab |
| localhostForwarding=false | Для NAT и Windows-браузера localhostForwarding=true |

Сохраняем: WSL 2, ext4.vhdx на E:, engineer без sudo, закрытый home, отключённые Windows automount/interop и передачу Windows PATH. WSLg включать для Windows IDEA не требуется. Системные JDK/Git можно использовать обоим пользователям, пользовательские установки из home engineer агенту не открываем.

## 1. Зафиксировать исходное состояние

В Windows PowerShell:

Файл скрипта: [WSL-migration-from-legacy.block-001.ps1](scripts-WSL-migration-from-legacy/WSL-migration-from-legacy.block-001.ps1).

```powershell
wsl --list --verbose
wsl --version
Get-Command startAgent.ps1 -All
Get-Content "$env:USERPROFILE\.wslconfig"
```

Если .wslconfig отсутствует, зафиксировать это; не создавать его только ради чтения. Записать имя WSL, путь launcher, путь VHDX и включённые Docker Desktop integrations. Проверить ярлыки/терминальные профили, которые запускают старый launcher.

От engineer в WSL:

Файл скрипта: [WSL-migration-from-legacy.block-002.sh](scripts-WSL-migration-from-legacy/WSL-migration-from-legacy.block-002.sh).

```bash
id
cat /etc/wsl.conf
findmnt -t drvfs
command -v git java node npm
```

Не публиковать содержимое credential-файлов. Составить локальный список CLI, MCP и их конфигурационных путей. В legacy Plane runner и env могли находиться в /home/engineer/.config/agent-mcp; наличие и права проверить без вывода токенов.

Для каждого старого Windows checkout проверить git status, локальные ветки и незапушенные коммиты. Убедиться, что нужные коммиты отправлены в GitLab либо отдельно сохранены. Git clone не переносит незакоммиченное, .env, ignored-файлы и локальные базы. Не удалять E:\workspace после клонирования, пока сравнение и перенос не завершены.

## 2. Завершить сессии и сделать резервную копию

Сначала дождаться окончания работы агентов, сохранить изменения и завершить ВСЕ старые launcher-процессы. Их finally может завершить WSL даже после начала новой работы. Не выполнять shutdown при активных задачах.

В PowerShell создать новую уникальную папку backup:

Файл скрипта: [WSL-migration-from-legacy.block-003.ps1](scripts-WSL-migration-from-legacy/WSL-migration-from-legacy.block-003.ps1).

```powershell
$migrationBackup = 'E:\WSL\backups\migration-' + (Get-Date -Format 'yyyyMMdd-HHmmss')
New-Item -ItemType Directory -Path $migrationBackup -ErrorAction Stop
if (Test-Path -LiteralPath "$env:USERPROFILE\.wslconfig") {
    Copy-Item -LiteralPath "$env:USERPROFILE\.wslconfig" -Destination (Join-Path $migrationBackup 'wslconfig.before')
}
Copy-Item -LiteralPath 'E:\WSL\tools\startAgent.ps1' -Destination (Join-Path $migrationBackup 'startAgent.ps1.before') -ErrorAction Stop
wsl --terminate AgentLab
wsl --export AgentLab (Join-Path $migrationBackup 'AgentLab-before.tar')
if ($LASTEXITCODE -ne 0) { throw 'WSL export failed' }
```

Путь launcher заменить на найденный в шаге 1. Отдельно сохранить Windows-проекты и Docker Desktop volumes/дампы: export AgentLab их не включает. Перенести backup на независимый носитель. Экспорт содержит секреты — ограничить доступ.

Пробно импортировать export под новым свободным именем и в новый каталог по разделу Backup основной инструкции. Проверить нужные файлы; не запускать восстановленные агенты/сервисы автоматически. Не использовать unregister для проверки backup.

## 3. Отключить старый способ запуска

После завершения его процессов переименовать фактический **legacy** launcher. Если уже установлен новый интерактивный launcher, этот шаг пропустить. Пример для стандартного пути с проверкой нового helper:

Файл скрипта: [WSL-migration-from-legacy.block-004.ps1](scripts-WSL-migration-from-legacy/WSL-migration-from-legacy.block-004.ps1).

```powershell
$launcher = 'E:\WSL\tools\startAgent.ps1'
if (Test-Path -LiteralPath $launcher) {
    if (Select-String -LiteralPath $launcher -SimpleMatch '/usr/local/lib/homelab-launcher/launcher.py' -Quiet) {
        Write-Host 'Новый launcher уже установлен; переименование пропущено.'
    } else {
        Rename-Item -LiteralPath $launcher -NewName 'startAgent.ps1.legacy-disabled' -ErrorAction Stop
    }
}
```

Если имя назначения занято, не перезаписывать его: выбрать уникальное архивное имя. Обновить или отключить ярлыки и профили, удалить функции/aliases, вызывающие старую команду. Сам каталог tools из PATH можно оставить для будущего launcher.

Не удалять /workspace рекурсивно: там могли остаться mounts на Windows-проекты. После остановки и повторного запуска дистрибутива проверить mounts; остаточный каталог без mount не требует очистки для миграции.

## 3а. Переименовать AgentLab в homeLab

Этот шаг меняет только имя регистрации WSL. Linux-пользователи и файлы сохраняются. Каталог `E:\WSL\AgentLab` и VHDX остаются на прежнем месте; не переименовывать их вручную. Для новой установки основная инструкция использует `E:\WSL\homeLab`, но переезд существующего VHDX для смены имени не нужен. Linux hostname также не меняется автоматически.

Ubuntu документирует переименование через `DistributionName` в реестре Windows. Выполнить после backup и отключения старого launcher, в окно простоя всех WSL и Docker Desktop. В PowerShell своего обычного Windows-пользователя:

Файл скрипта: [WSL-migration-from-legacy.block-005.ps1](scripts-WSL-migration-from-legacy/WSL-migration-from-legacy.block-005.ps1).

```powershell
wsl --shutdown
if ($LASTEXITCODE -ne 0) { throw 'WSL shutdown failed' }
$wslRegistryRoot = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Lxss'
$wslEntries = @(Get-ChildItem -LiteralPath $wslRegistryRoot | Get-ItemProperty)
$renameSource = @($wslEntries | Where-Object { $_.DistributionName -ceq 'AgentLab' })
$renameTarget = @($wslEntries | Where-Object { $_.DistributionName -ieq 'homeLab' })
if ($renameSource.Count -ne 1 -or $renameTarget.Count -ne 0) {
    throw 'Expected exactly one AgentLab and no existing homeLab; inspect registrations'
}
reg.exe export 'HKCU\Software\Microsoft\Windows\CurrentVersion\Lxss' (Join-Path $migrationBackup 'Lxss-before.reg') /y
if ($LASTEXITCODE -ne 0) { throw 'Registry backup failed' }
Set-ItemProperty -LiteralPath $renameSource[0].PSPath -Name DistributionName -Value 'homeLab' -ErrorAction Stop
wsl --list --verbose
wsl -d homeLab -u engineer -- id
```

`$migrationBackup` — созданный в шаге 2 каталог. В новой PowerShell-сессии присвоить переменной его фактический путь, не создавать другой backup вместо уже выполненного.

Проверить: в списке есть homeLab и больше нет AgentLab; UID engineer прежний. Если проверка не проходит, не выполнять unregister/import поверх существующей регистрации. Для отката остановить WSL и вернуть только этому же ключу DistributionName=AgentLab, убедившись, что имя свободно. Не импортировать целиком backup реестра поверх других изменившихся регистраций.

После переименования:

- В Docker Desktop проверить **Resources → WSL Integration**. Не включать homeLab автоматически: сначала пройти развилку Docker в разделе 7. Интеграция действует на engineer и agent одновременно, а не на одного пользователя.
- Обновить имя WSL в Windows Terminal, IDEA, будущих launcher-настройках, ярлыках и backup-задачах.
- Использовать новый UNC-путь `\\wsl.localhost\homeLab\...`; старые пути AgentLab больше не подходят.
- Если нужна WSL по умолчанию, осознанно выполнить `wsl --set-default homeLab`; для команд с `-d homeLab` это не требуется.

## 4. Сохранить ограничения, включить доступ к dev-приложению

Проверить /etc/wsl.conf через административную сессию из Windows:

Файл скрипта: [WSL-migration-from-legacy.block-006.ps1](scripts-WSL-migration-from-legacy/WSL-migration-from-legacy.block-006.ps1).

```powershell
wsl -d homeLab -u root
```

Сохранить existing настройки, убедиться в наличии:

```ini
[automount]
enabled=false
mountFsTab=false

[interop]
enabled=false
appendWindowsPath=false

[user]
default=engineer
```

Не включать interop ради удобства агента: возможность вызвать Windows executable может обойти разделение Linux-пользователей. Не менять systemd/DNS/fstab без отдельной причины.

В %UserProfile%\.wslconfig для существующего NAT-режима изменить только localhostForwarding=false на true в секции [wsl2]. Это глобальная настройка всех WSL 2. Сохранить остальные параметры; не добавлять вторую секцию. В mirrored-режиме этот параметр не применяется — не менять сетевой режим автоматически.

Применить глобальную настройку в согласованное окно простоя: выйти из Linux, закрыть IDE/агентов и учитывать остановку Docker Desktop, затем выполнить из Windows `wsl --shutdown`. После этого снова запустить Docker Desktop и нужную WSL. Это административный шаг миграции, не действие ежедневного launcher.

## 5. Добавить agent, сохранив engineer

В root-shell установить ACL и создать пользователя по разделу 3 основной инструкции:

Файл скрипта: [WSL-migration-from-legacy.block-007.sh](scripts-WSL-migration-from-legacy/WSL-migration-from-legacy.block-007.sh).

```bash
apt update
apt install acl
getent passwd agent
```

Если agent уже существует, проверить его назначение, home и группы; не переиспользовать неизвестную учётную запись. Если пользователя нет:

Файл скрипта: [WSL-migration-from-legacy.block-008.sh](scripts-WSL-migration-from-legacy/WSL-migration-from-legacy.block-008.sh).

```bash
adduser --disabled-password --gecos "" agent
chmod 700 /home/agent
chmod 700 /home/engineer
install -d -o root -g root -m 0700 /builds
setfacl -m u:engineer:r-x /builds
install -d -o engineer -g engineer -m 0700 /builds/workspace
install -d -o root -g root -m 0700 /var/lib/homelab-launcher
id engineer
id agent
```

Engineer получает на `/builds` чтение списка и проход (`r-x`): это нужно для `ls` и автодополнения Tab при переходе в `/builds/workspace`. Если среда уже настроена со старым ACL `--x`, не повторяйте создание пользователей и каталогов: примените [точечное исправление для существующей среды](launcher/first-run.md#tab-и-просмотр-builds-от-engineer). Ограничения доступа agent настраиваются отдельно.

Оба без sudo; agent также без docker/lxd/disk и других привилегированных групп. Если у engineer остались дополнительные ACL, проверить getfacl: один chmod не является полноценным аудитом всех прав. Не делать chown -R /home/engineer agent и не давать агенту traversal к home engineer.

Установить CLI и необходимые пользовательские runtime заново от agent по актуальным инструкциям поставщика. Существующий nvm/Node engineer остаётся у engineer. Общий системный JDK не нужно переустанавливать, если подходит проекту. Не совмещать миграцию с обязательным переходом на mise.

Для настройки открыть отдельную shell:

Файл скрипта: [WSL-migration-from-legacy.block-009.ps1](scripts-WSL-migration-from-legacy/WSL-migration-from-legacy.block-009.ps1).

```powershell
wsl -d homeLab -u agent --cd /home/agent
```

Не копировать целиком .ssh, .config, .local, .docker, shell profiles или home engineer. Выполнить новую аутентификацию CLI в профиле agent. Не передавать SSH_AUTH_SOCK и GitLab credentials. Старые CLI credentials у engineer можно удалить штатным способом после проверки новой сессии и backup; это не требуется для первого запуска IDE.

## 6. Перенести проекты и подключить IDEA

От engineer клонировать проекты в подготовленный /builds/workspace из GitLab по разделу 5 основной инструкции. SSH-ключи для GitLab принадлежат engineer. При внутреннем CA установить доверие в Linux, не отключать проверку TLS.

Для каждого проекта:

1. Сверить ветку и commit со старым checkout.
2. Отдельно перенести нужные незакоммиченные файлы и локальные настройки, не перенося node_modules/target/build и кеши с Windows.
3. Открыть в Windows IDEA путь `\\wsl.localhost\homeLab\builds\workspace\project`.
4. Выбрать Linux JDK, Git и wrapper согласно разделу 6 основной инструкции.
5. Проверить импорт, сборку, тесты, Debug и доступ Windows-браузера к localhost.

Исходные Windows checkout оставить до подтверждения результата. История Git сама по себе не сохраняет .env и другие ignored-файлы.

## 7. Проверить Docker: обязательная развилка

Сначала прочитать [разбор Docker и первого запуска](launcher/first-run.md). Интеграция Docker Desktop не разделяет engineer и agent: отключение для homeLab затрагивает обоих. В ходе перехода обнаружился доступный agent `backend.sock`; после отключения integration preflight прошёл. Поэтому сохранение Docker/Testcontainers внутри homeLab не является автоматически выполненной частью миграции. Для контейнерных тестов потребуется отдельно подготовленная среда.

От agent выполнить:

Файл скрипта: [WSL-migration-from-legacy.block-010.sh](scripts-WSL-migration-from-legacy/WSL-migration-from-legacy.block-010.sh).

```bash
id
printenv DOCKER_HOST DOCKER_CONTEXT SSH_AUTH_SOCK
docker version
```

Ожидается отсутствие доступа к серверу Docker. Наличие только Client не означает доступ к daemon; отсутствие команды docker тоже не доказывает закрытый socket. Администратору проверить фактические Unix sockets, ACL, группы, возможные TCP endpoints и mounts Docker Desktop. Повторить после перезапуска Docker/WSL: интеграция может пересоздавать права.

- Если agent действительно не может подключиться к daemon, продолжить.
- Если может, **агентскую часть миграции не считать готовой**. Не исправлять это обещанием «не запускать опасные команды» и не включать агенту Docker ради тестов. Отделить агентскую среду от Docker-enabled WSL разработчика либо спроектировать и проверить другой runtime.

Контейнерные тесты выполняет engineer после review в среде, где Docker отдельно настроен и проверен. После отключения integration не ожидать прежней работы Testcontainers в homeLab. Новая модель намеренно не сохраняет прежний неограниченный Docker-доступ агента.

## 8. Перенести MCP и внедрить новый launcher

До установки helper и проверки изоляции можно работать в IDEA от engineer; старый launcher не использовать. Выполнить установку и настройку по [README launcher](launcher/README.md).

Обязательный следующий этап — [первый запуск и подтверждение изоляции](launcher/first-run.md). Действующий registry находится внутри homeLab: `/etc/homelab-launcher/registry.json`, принадлежит root, но не лежит в `/root`. Installer сохраняет существующий файл. `isolationReviewed=true` выставляется администратором после проверок; `startAgent.ps1 -Check` сам эти проверки не заменяет. Установка helper и успешное меню ещё не означают готовность запуска.

Установить реализацию контракта раздела 8 основной инструкции по README launcher. Запуск без параметров: сканирование непосредственных подпапок /builds/workspace → выбор одного/нескольких проектов или всего workspace → выбор MCP → при Plane выбор workspace → итоговое подтверждение. Пустой выбор предлагает весь workspace с явным подтверждением; отмена завершает launcher. Список Plane — проверенный API или доверенная локальная конфигурация с label/slug, без ручного ввода slug при обычном запуске.

Агент получает доступ прямо к выбранным рабочим проектам: никаких отдельных клонов или worktrees на сессию. Человек наблюдает в IDE, не редактирует и не запускает конкурирующие Git/генерацию файлов. Сохранить IDE-буферы до старта, просмотреть исходный git status. Результаты остаются на месте.

Требуются фиксированные UID/CLI, доверенный helper и registry, проверка путей/ссылок, одна сессия agent, снимок исходных ACL и владельцев, временный доступ через root-owned /builds, корректное восстановление прав существующих и новых файлов, контроль фоновых процессов и recovery. После cleanup новая выборочная сессия не должна открывать ранее выбранный проект. Права владельца agent на созданные файлы тоже нужно устранить, а не только удалить named ACL.

Процесс Git/checkout не запускается от root. Новому launcher нельзя передавать произвольный shell-код в качестве команды. Старый блок mount/unmount/terminate не переносить.

MCP переносить выборочно:

- выписать реально нужные серверы и права;
- создать отдельные конфигурации для agent с проверенными путями;
- по возможности выдать отдельные токены с минимально необходимым доступом;
- сохранить явный выбор серверов и Plane workspace; прямой запуск CLI не повторяет allowlist старого launcher автоматически;
- проверить, что без выбора сервера он не подключается неожиданно из пользовательской/project-конфигурации;
- учитывать: токены MCP, доступные процессам agent, доступны и самому agent.

Личные GitLab/SSH credentials engineer остаются недоступны. Не переносить весь старый registry/env автоматически.

## 9. Приёмка и переключение

Проверки сначала выполнить на небольшом тестовом репозитории без секретов:

- [ ] Agent не читает тестовый закрытый файл в home engineer и другой проект.
- [ ] Нет доступа к sudo, Windows exe, Docker daemon и SSH-agent socket engineer.
- [ ] Agent может менять выбранные рабочие проекты и свой home; это не обещание запрета записи во все общедоступные /tmp-каталоги.
- [ ] Работают локальный commit, нужные тесты без Docker и чтение результата человеком.
- [ ] Проверены выбор одного/нескольких проектов, всего workspace, пустой выбор с подтверждением и отмена; невыбранные проекты недоступны.
- [ ] После сессии нового доступа к прошлым проектам нет; восстановлены права engineer, в том числе на файлы, созданные agent.
- [ ] Launcher отклоняет выход из allowlist, symlink-подмену и вторую одновременную сессию.
- [ ] При выходе/Ctrl+C завершаются фоновые процессы agent и закрывается доступ к сессии.
- [ ] После принудительного закрытия launcher recovery не оставляет старую сессию открытой при новом запуске.
- [ ] IDEA и приложение engineer остаются работающими после выхода агента.
- [ ] Изменения сразу видны в IDE, выполнен review в том же checkout; новые файлы доступны engineer после cleanup.
- [ ] Backup и восстановление проверены; важные Windows-файлы перенесены.

Только после этих проверок назначать новый launcher ежедневным способом запуска. Результаты остаются в рабочих проектах и не удаляются cleanup. Не считать отзыв ACL удалением ранее скопированных данных из home agent; для изоляции последовательных задач нужны отдельные временные пользователи/среды.

## 10. Откат без потери новой работы

Сначала сохранить результаты новой среды: коммиты и незакоммиченное в /builds/workspace, а также журнал прав /var/lib/homelab-launcher. Остановить новые агентские процессы; не удалять новую WSL ради отката.

Предпочтительный способ — импортировать AgentLab-before.tar под отдельным свободным именем, например AgentLab-Legacy-Restore, в новый каталог. Проверить данные, не перезаписывая действующий homeLab. Если используется старый launcher, сделать отдельную копию и явно поменять в ней имя дистрибутива на восстановленное. Он должен работать только со старыми Windows checkout и не останавливать WSL с новой IDE.

.wslconfig не входит в export и действует глобально: восстанавливать отдельные значения из backup только после оценки влияния на новую и другие WSL. Не заменять файл целиком вслепую. Docker Desktop данные и Windows checkout также восстанавливаются из своих копий.

Возврат к legacy возвращает прежние ограничения и прежний широкий доступ агента к Docker. Старый launcher нельзя просто включить на новой WSL, сохранив ожидания новой модели изоляции.

## Источники и связанные документы

- [Актуальная подготовка WSL](WSL-setup.md)
- [Архив legacy](WSL-agent-only-legacy.md)
- [Microsoft: export/import и управление дистрибутивами](https://learn.microsoft.com/en-us/windows/wsl/basic-commands)
- [Microsoft: область действия настроек WSL](https://learn.microsoft.com/en-us/windows/wsl/wsl-config)
- [Linux ACL](https://man7.org/linux/man-pages/man5/acl.5.html)

- [Ubuntu: переименование существующей WSL через DistributionName](https://ubuntu.com/wsl/docs/stable/howto/manage-and-configure/)
