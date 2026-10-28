# Переход с legacy AgentLab на WSL для разработки и агентов

Дата: 28 октября 2026 года. Инструкция для уже настроенной среды по [legacy-документу](WSL-agent-only-legacy.md). Целевое устройство и требования к launcher описаны в [WSL-setup.md](WSL-setup.md).

Команды ниже — план выполнения человеком, а не отчёт о проведённой миграции. Дистрибутив не пересоздаём: сохраняем AgentLab и engineer, добавляем agent. Если фактическое имя отличается, заменить AgentLab во всех командах.

**Граница готовности:** новый startDevAgent.ps1 пока не реализован. Можно подготовить пользователей, перенести проекты и подключить IDE, но переход агентских сессий считается завершённым только после реализации launcher и проверки его изоляции. Старый launcher не является временной заменой нового.

## Что меняется

| Было | Станет |
|---|---|
| Проекты на E:\workspace, временные mounts в /workspace | Основные проекты в /home/engineer/projects |
| CLI работают от engineer | IDE и GitLab от engineer, агенты от agent |
| Общие home, ключи и кеши | Раздельные home, credentials и кеши |
| startAgent.ps1 монтирует Windows-каталог | Новый launcher создаёт самостоятельный клон и выдаёт ACL |
| Последний выход агента завершает WSL | Завершаются процессы agent, закрывается доступ к клону; IDE продолжает работать |
| Агент использует общий Docker Desktop | Docker только у engineer; отсутствие доступа agent обязательно проверяется |
| localhostForwarding=false | Для NAT и Windows-браузера localhostForwarding=true |

Сохраняем: WSL 2, ext4.vhdx на E:, engineer без sudo, закрытый home, отключённые Windows automount/interop и передачу Windows PATH. WSLg включать для Windows IDEA не требуется. Системные JDK/Git можно использовать обоим пользователям, пользовательские установки из home engineer агенту не открываем.

## 1. Зафиксировать исходное состояние

В Windows PowerShell:

```powershell
wsl --list --verbose
wsl --version
Get-Command startAgent.ps1 -All
Get-Content "$env:USERPROFILE\.wslconfig"
```

Если .wslconfig отсутствует, зафиксировать это; не создавать его только ради чтения. Записать имя WSL, путь launcher, путь VHDX и включённые Docker Desktop integrations. Проверить ярлыки/терминальные профили, которые запускают старый launcher.

От engineer в WSL:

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

После завершения его процессов переименовать фактический launcher. Пример для стандартного пути:

```powershell
Rename-Item -LiteralPath 'E:\WSL\tools\startAgent.ps1' -NewName 'startAgent.ps1.legacy-disabled' -ErrorAction Stop
```

Если имя назначения занято, не перезаписывать его: выбрать уникальное архивное имя. Обновить или отключить ярлыки и профили, удалить функции/aliases, вызывающие старую команду. Сам каталог tools из PATH можно оставить для будущего launcher.

Не удалять /workspace рекурсивно: там могли остаться mounts на Windows-проекты. После остановки и повторного запуска дистрибутива проверить mounts; остаточный каталог без mount не требует очистки для миграции.

## 4. Сохранить ограничения, включить доступ к dev-приложению

Проверить /etc/wsl.conf через административную сессию из Windows:

```powershell
wsl -d AgentLab -u root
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

```bash
apt update
apt install acl
getent passwd agent
```

Если agent уже существует, проверить его назначение, home и группы; не переиспользовать неизвестную учётную запись. Если пользователя нет:

```bash
adduser --disabled-password --gecos "" agent
chmod 700 /home/agent
chmod 700 /home/engineer
install -d -o root -g root -m 0700 /srv/agent-sessions
setfacl -m u:engineer:--x,u:agent:--x /srv/agent-sessions
id engineer
id agent
```

Оба без sudo; agent также без docker/lxd/disk и других привилегированных групп. Если у engineer остались дополнительные ACL, проверить getfacl: один chmod не является полноценным аудитом всех прав. Не делать chown -R /home/engineer agent и не давать агенту traversal к home engineer.

Установить CLI и необходимые пользовательские runtime заново от agent по актуальным инструкциям поставщика. Существующий nvm/Node engineer остаётся у engineer. Общий системный JDK не нужно переустанавливать, если подходит проекту. Не совмещать миграцию с обязательным переходом на mise.

Для настройки открыть отдельную shell:

```powershell
wsl -d AgentLab -u agent --cd /home/agent
```

Не копировать целиком .ssh, .config, .local, .docker, shell profiles или home engineer. Выполнить новую аутентификацию CLI в профиле agent. Не передавать SSH_AUTH_SOCK и GitLab credentials. Старые CLI credentials у engineer можно удалить штатным способом после проверки новой сессии и backup; это не требуется для первого запуска IDE.

## 6. Перенести проекты и подключить IDEA

От engineer создать ~/projects и клонировать проекты из GitLab по разделу 5 основной инструкции. SSH-ключи для GitLab принадлежат engineer. При внутреннем CA установить доверие в Linux, не отключать проверку TLS.

Для каждого проекта:

1. Сверить ветку и commit со старым checkout.
2. Отдельно перенести нужные незакоммиченные файлы и локальные настройки, не перенося node_modules/target/build и кеши с Windows.
3. Открыть в Windows IDEA путь `\\wsl.localhost\AgentLab\home\engineer\projects\project`.
4. Выбрать Linux JDK, Git и wrapper согласно разделу 6 основной инструкции.
5. Проверить импорт, сборку, тесты, Debug и доступ Windows-браузера к localhost.

Исходные Windows checkout оставить до подтверждения результата. История Git сама по себе не сохраняет .env и другие ignored-файлы.

## 7. Проверить Docker: обязательная развилка

От engineer Docker и Testcontainers должны продолжить работать. От agent выполнить:

```bash
id
printenv DOCKER_HOST DOCKER_CONTEXT SSH_AUTH_SOCK
docker version
```

Ожидается отсутствие доступа к серверу Docker. Наличие только Client не означает доступ к daemon; отсутствие команды docker тоже не доказывает закрытый socket. Администратору проверить фактические Unix sockets, ACL, группы, возможные TCP endpoints и mounts Docker Desktop. Повторить после перезапуска Docker/WSL: интеграция может пересоздавать права.

- Если agent действительно не может подключиться к daemon, продолжить.
- Если может, **агентскую часть миграции не считать готовой**. Не исправлять это обещанием «не запускать опасные команды» и не включать агенту Docker ради тестов. Отделить агентскую среду от Docker-enabled WSL разработчика либо спроектировать и проверить другой runtime.

Контейнерные тесты пока выполняет engineer после review. Новая модель намеренно не сохраняет прежний неограниченный Docker-доступ агента.

## 8. Перенести MCP и внедрить новый launcher

До реализации launcher можно работать в IDEA от engineer; не запускать агент по старой схеме на личном checkout как будто миграция закончена.

Реализовать контракт раздела 8 основной инструкции. Требуются: проверка Linux ProjectPath, фиксированные UID/CLI, доверенный helper, одна сессия agent, самостоятельный клон без hardlinks/alternates, ACL и root-owned каталог, через который закрывается доступ к сессии, контролируемое окружение, отслеживание фоновых процессов и recovery после аварийного закрытия.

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
- [ ] Agent может менять только выданный клон и свой home; это не обещание запрета записи во все общедоступные /tmp-каталоги.
- [ ] Работают локальный commit, нужные тесты без Docker и чтение результата человеком.
- [ ] Launcher отклоняет выход из allowlist, symlink-подмену и вторую одновременную сессию.
- [ ] При выходе/Ctrl+C завершаются фоновые процессы agent и закрывается доступ к сессии.
- [ ] После принудительного закрытия launcher recovery не оставляет старую сессию открытой при новом запуске.
- [ ] IDEA и приложение engineer остаются работающими после выхода агента.
- [ ] Проверен перенос выбранного результата в основной checkout после review.
- [ ] Backup и восстановление проверены; важные Windows-файлы перенесены.

Только после этих проверок назначать новый launcher ежедневным способом запуска. Закрытый клон хранить до принятия изменений. Не считать отзыв ACL удалением ранее скопированных данных из home agent; для изоляции последовательных задач нужны отдельные временные пользователи/среды.

## 10. Откат без потери новой работы

Сначала сохранить результаты новой среды: коммиты, незакоммиченное и клоны /srv/agent-sessions. Остановить новые агентские процессы; не удалять новую WSL ради отката.

Предпочтительный способ — импортировать AgentLab-before.tar под отдельным свободным именем, например AgentLab-Legacy-Restore, в новый каталог. Проверить данные, не перезаписывая действующий AgentLab. Если используется старый launcher, сделать отдельную копию и явно поменять в ней имя дистрибутива на восстановленное. Он должен работать только со старыми Windows checkout и не останавливать WSL с новой IDE.

.wslconfig не входит в export и действует глобально: восстанавливать отдельные значения из backup только после оценки влияния на новую и другие WSL. Не заменять файл целиком вслепую. Docker Desktop данные и Windows checkout также восстанавливаются из своих копий.

Возврат к legacy возвращает прежние ограничения и прежний широкий доступ агента к Docker. Старый launcher нельзя просто включить на новой WSL, сохранив ожидания новой модели изоляции.

## Источники и связанные документы

- [Актуальная подготовка WSL](WSL-setup.md)
- [Архив legacy](WSL-agent-only-legacy.md)
- [Microsoft: export/import и управление дистрибутивами](https://learn.microsoft.com/en-us/windows/wsl/basic-commands)
- [Microsoft: область действия настроек WSL](https://learn.microsoft.com/en-us/windows/wsl/wsl-config)
- [Linux ACL](https://man7.org/linux/man-pages/man5/acl.5.html)
