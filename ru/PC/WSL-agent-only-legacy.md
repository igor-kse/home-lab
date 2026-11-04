# Архив: Hardened WSL-нода для Codex CLI и Claude Code

> Блоки PowerShell/Bash ниже также сохранены в папке `scripts-WSL-agent-only-legacy` рядом с документом; ссылка стоит перед каждым блоком. Это отдельные шаги инструкции, а не единый установщик: соблюдайте порядок, условия, пользователя и рабочий каталог, заменяйте указанные в тексте значения. Для сохранения переменных между шагами запускайте PowerShell-файлы через `. 'полный\путь\файл.ps1'`, Bash-файлы — через `source '/полный/путь/файл.sh'` в той же сессии соответствующей оболочки. Команды `exit`, подключения SSH и вход в WSL сохраняют исходное поведение; следующие шаги выполняйте в оболочке, указанной в тексте. Конфигурации, вывод команд и прочие блоки не являются скриптами. Архивные документы остаются архивными.

> Архивировано 28 октября 2026 года. Актуальная инструкция: [WSL для агентов и разработки](WSL-setup.md). Ниже сохранена прежняя схема с Windows-проектами и временными mounts. Не применять её launcher к совместной WSL с IDE: он завершает дистрибутив после последней агентской сессии. Указанные ниже результаты проверок относятся к старой среде и датам, а не к новой WSL.

Эта инструкция создаёт отдельный WSL 2-дистрибутив, предназначенный для самостоятельной работы Codex CLI и Claude Code. Дистрибутив хранится на диске `E:`, не подключает Windows-диски автоматически, не запускает Windows-программы и получает доступ только к одному явно выбранному проекту на время сессии. При этом агенту намеренно доступны Node.js/npm и Docker: он может устанавливать зависимости проекта, собирать frontend и самостоятельно запускать контейнеры и Docker Compose.

## 1. Что именно защищает эта схема

Цель — ограничить обычные возможности AI-агентов:

- агент работает как непривилегированный Linux-пользователь;
- у агента нет `sudo` и возможности самостоятельно монтировать Windows-диски;
- `C:`, `E:` и другие Windows-диски не появляются внутри WSL автоматически;
- из WSL нельзя запускать `powershell.exe`, `cmd.exe` и другие Windows-программы;
- Windows `PATH` не передаётся в Linux;
- на время сессии подключается только конкретный каталог проекта;
- при завершении каждой сессии снимается только её mount, а после последней сессии весь дистрибутив принудительно завершается.

Это ограниченная рабочая нода, а не строгая песочница. Доступ к Docker socket позволяет агенту управлять Docker daemon, контейнерами, образами, сетями и volumes и фактически даёт повышенные полномочия внутри Docker/WSL-окружения. Launcher и WSL-настройки по-прежнему ограничивают прямой доступ к Windows-дискам, однако Docker Desktop может ослабить эту границу, если daemon разрешает bind mount каталогов хоста. Поэтому схема не защищает Docker daemon от действий агента и не рассчитана на запуск недоверенного кода без подтверждения.

Агент всё равно сможет видеть:

- свой подключённый проект и mounts других активных сессий в том же `AgentLab`;
- свой Linux home, включая собственные настройки и токены;
- обычные общедоступные системные файлы Linux;
- Docker daemon и все доступные ему контейнеры, образы, сети и volumes;
- интернет и доступные сетевые сервисы.

## 2. Итоговая схема

```text
Windows
  ├── E:\WSL\AgentLab\          # ext4.vhdx дистрибутива
  ├── E:\WSL\tools\             # доверенный Windows-скрипт запуска
  └── E:\workspace\<project>    # отдельный каталог для каждой сессии
             │
             │ временные DrvFS mounts
             ▼
        WSL: /workspace/codex/<project>   → Codex CLI
             /workspace/claude/<project> → Claude Code
             │
             ├── оба процесса работают как engineer без sudo
             ├── Node.js 24 + npm через nvm
             └── Docker CLI + Compose через Docker Desktop WSL integration
```

## 3. Требования

- Windows 11 или актуальная Windows 10 с поддержкой WSL 2;
- WSL из Microsoft Store или другая актуальная версия WSL;
- NTFS-диск `E:`;
- PowerShell с правами администратора для первоначальной установки;
- Docker Desktop с включённым WSL 2 backend;
- проекты находятся внутри `E:\workspace`;
- резервная копия важных проектов существует отдельно от этой настройки.

Команды ниже предполагают имя дистрибутива `AgentLab` и Linux-пользователя `engineer`.

## 4. Установить или обновить WSL

Открыть PowerShell от имени администратора:

Файл скрипта: [WSL-agent-only-legacy.block-001.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-001.ps1).

```powershell
wsl --install --no-distribution
```

Файл скрипта: [WSL-agent-only-legacy.block-002.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-002.ps1).

```powershell
wsl --update
```

Файл скрипта: [WSL-agent-only-legacy.block-003.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-003.ps1).

```powershell
wsl --version
```

Файл скрипта: [WSL-agent-only-legacy.block-004.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-004.ps1).

```powershell
wsl --status
```

Если Windows запросит перезагрузку, перезагрузить компьютер, затем снова выполнить:

Файл скрипта: [WSL-agent-only-legacy.block-005.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-005.ps1).

```powershell
wsl --update
```

Файл скрипта: [WSL-agent-only-legacy.block-006.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-006.ps1).

```powershell
wsl --list --online
```

Проверить справку текущей версии:

Файл скрипта: [WSL-agent-only-legacy.block-007.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-007.ps1).

```powershell
wsl --help
```

В справке установки должны присутствовать параметры `--location` и, для присвоения собственного имени, `--name`.

## 5. Установить Ubuntu на диск E

Создать каталог:

Файл скрипта: [WSL-agent-only-legacy.block-008.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-008.ps1).

```powershell
New-Item -ItemType Directory -Path 'E:\WSL\AgentLab' -Force
```

Выбрать доступное имя Ubuntu из результата `wsl --list --online`. Например, если доступно `Ubuntu-24.04`:

Файл скрипта: [WSL-agent-only-legacy.block-009.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-009.ps1).

```powershell
wsl --install -d Ubuntu-24.04 --name AgentLab --location 'E:\WSL\AgentLab'
```

Если текущая версия WSL не принимает `--name`, установить без него:

Файл скрипта: [WSL-agent-only-legacy.block-010.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-010.ps1).

```powershell
wsl --install -d Ubuntu-24.04 --location 'E:\WSL\AgentLab'
```

В этом случае далее заменить `AgentLab` на фактическое имя из:

Файл скрипта: [WSL-agent-only-legacy.block-011.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-011.ps1).

```powershell
wsl --list --verbose
```

При первом запуске Ubuntu попросит создать пользователя. Указать:

```text
username: engineer
```

Пароль нужен только на этапе начальной настройки. Позже вход по паролю и `sudo` будут отключены.

Проверить версию WSL:

Файл скрипта: [WSL-agent-only-legacy.block-012.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-012.ps1).

```powershell
wsl --list --verbose
```

Для `AgentLab` в колонке `VERSION` должно быть `2`. Если это не так:

Файл скрипта: [WSL-agent-only-legacy.block-013.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-013.ps1).

```powershell
wsl --set-version AgentLab 2
```

## 6. Установить системные инструменты и проектные runtime

Статус на 4 октября 2026 года:

- Docker Desktop обновлён с `4.67.0.222858` до `4.93.0.240920`; после обновления интеграция с `AgentLab` работает;
- от пользователя `engineer` проверены Docker CLI `29.8.1`, Docker Compose `v5.5.1`, загрузка образа и успешный запуск `hello-world`;
- Node.js 24 установлен через `nvm` для пользователя `engineer`;
- npm установлен вместе с Node.js;
- после включения WSL Integration фактическую версию Docker и доступ к daemon нужно подтвердить командами из подраздела «Проверка» ниже.

Системные пакеты через `apt` устанавливаются только пользователем `root`. Пользователь `engineer` намеренно не состоит в группе `sudo`, поэтому команды `apt update` и `apt install` из shell с приглашением `engineer@...` завершатся ошибкой `Permission denied` / `are you root?`.

Если сейчас открыт shell пользователя `engineer`, сначала выйти из WSL:

Файл скрипта: [WSL-agent-only-legacy.block-014.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-014.sh).

```bash
exit
```

Затем именно в **Windows PowerShell**, а не внутри WSL, войти в дистрибутив как `root`:

Файл скрипта: [WSL-agent-only-legacy.block-015.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-015.ps1).

```powershell
wsl -d AgentLab -u root
```

Убедиться, что текущий shell действительно запущен от `root`:

Файл скрипта: [WSL-agent-only-legacy.block-016.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-016.sh).

```bash
whoami
```

Файл скрипта: [WSL-agent-only-legacy.block-017.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-017.sh).

```bash
id -u
```

Ожидаемый результат — `root` и UID `0`. Только после этого выполнить:

Файл скрипта: [WSL-agent-only-legacy.block-018.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-018.sh).

```bash
apt update
```

Файл скрипта: [WSL-agent-only-legacy.block-019.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-019.sh).

```bash
apt full-upgrade
```

Файл скрипта: [WSL-agent-only-legacy.block-020.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-020.sh).

```bash
apt install ca-certificates curl git jq unzip zip build-essential
```

Для Java-проектов, например:

Файл скрипта: [WSL-agent-only-legacy.block-021.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-021.sh).

```bash
apt install openjdk-21-jdk
```

Проверить:

Файл скрипта: [WSL-agent-only-legacy.block-022.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-022.sh).

```bash
git --version
```

Файл скрипта: [WSL-agent-only-legacy.block-023.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-023.sh).

```bash
java -version
```

Файл скрипта: [WSL-agent-only-legacy.block-024.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-024.sh).

```bash
curl --version
```

### Docker Desktop и WSL integration

Docker устанавливается на стороне Windows. В PowerShell от имени администратора:

Файл скрипта: [WSL-agent-only-legacy.block-025.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-025.ps1).

```powershell
wsl --update
```

Файл скрипта: [WSL-agent-only-legacy.block-026.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-026.ps1).

```powershell
winget install --exact --id Docker.DockerDesktop
```

Файл скрипта: [WSL-agent-only-legacy.block-027.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-027.ps1).

```powershell
wsl --shutdown
```

После установки:

1. Запустить Docker Desktop.
2. В **Settings → General** убедиться, что используется WSL 2 based engine. Если раздел WSL Integration отсутствует, сначала переключить Docker Desktop с Windows containers на Linux containers.
3. Открыть **Settings → Resources → WSL Integration**.
4. Включить интеграцию именно для `AgentLab`, а не только для default-дистрибутива.
5. Нажать **Apply & Restart** и дождаться запуска Docker Desktop.

В Windows PowerShell убедиться, что `AgentLab` работает как WSL 2:

Файл скрипта: [WSL-agent-only-legacy.block-028.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-028.ps1).

```powershell
wsl --list --verbose
```

После применения настройки перезапустить пользовательский дистрибутив:

Файл скрипта: [WSL-agent-only-legacy.block-029.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-029.ps1).

```powershell
wsl --terminate AgentLab
```

Затем снова открыть его от `engineer`:

Файл скрипта: [WSL-agent-only-legacy.block-030.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-030.ps1).

```powershell
wsl -d AgentLab -u engineer
```

Если `docker` отвечает `command not found`, Docker CLI в дистрибутив не интегрирован. Не устанавливать в ответ `docker.io`, `docker` через Snap или `podman-docker`: это создаст второй, отличный от Docker Desktop, способ запуска контейнеров. Вместо этого повторно проверить WSL 2 backend, режим Linux containers и переключатель `AgentLab` в Docker Desktop.

#### Восстановление после нулевого proxy-файла

На 4 октября 2026 года в `AgentLab` диагностировано:

```text
-rw-r--r-- 1 root root 0 /mnt/wsl/docker-desktop/docker-desktop-user-distro
```

Mount `/mnt/wsl` имеет обычные `rw,relatime`, без `noexec`, поэтому hardened-настройки `automount=false` и `interop=false` не являются непосредственной причиной этой ошибки. Установлен Docker Desktop `4.67.0.222858`; в более новых версиях Docker исправлял ошибку WSL 2.6+ с нулевым proxy-бинарником, приводившую к `Permission denied` или `Exec format error`.

Не исправлять права нулевого файла через `chmod`: исполнять в нём всё равно нечего. Закрыть Docker Desktop через **Quit Docker Desktop**, затем в Windows PowerShell обновить приложение:

Файл скрипта: [WSL-agent-only-legacy.block-031.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-031.ps1).

```powershell
winget upgrade --exact --id Docker.DockerDesktop
```

После обновления полностью остановить WSL:

Файл скрипта: [WSL-agent-only-legacy.block-032.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-032.ps1).

```powershell
wsl --shutdown
```

Запустить Docker Desktop, дождаться состояния Engine running, повторно включить **Settings → Resources → WSL Integration → AgentLab** и нажать **Apply & Restart**.

Проверить, что proxy теперь ненулевой и исполняемый:

Файл скрипта: [WSL-agent-only-legacy.block-033.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-033.ps1).

```powershell
wsl -d AgentLab -u root -- stat -c "mode=%A size=%s path=%n" /mnt/wsl/docker-desktop/docker-desktop-user-distro
```

Размер должен быть больше нуля, а mode должен содержать `x`. После этого повторить проверку Docker от `engineer`.

#### Credential helper при отключённом Windows interop

Docker Desktop может создать для пользователя `engineer` файл `~/.docker/config.json` с настройкой:

```json
{
  "credsStore": "desktop.exe"
}
```

При `interop=false` Linux-процесс не может запускать Windows helper `/usr/bin/docker-credential-desktop.exe`. В результате даже публичный `docker pull` или `docker run` завершается ошибкой `exec format error`.

Для ноды без выполненного `docker login` удалить только свойство `credsStore`, сохранив исходный файл:

Файл скрипта: [WSL-agent-only-legacy.block-034.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-034.sh).

```bash
sed --in-place=.desktop-exe-backup -e /credsStore/d "$HOME/.docker/config.json"
```

После этого конфиг может иметь вид:

```json
{
}
```

Резервная копия остаётся в `~/.docker/config.json.desktop-exe-backup`. На 4 октября 2026 года после этого изменения `docker run --rm hello-world` успешно выполнен от пользователя `engineer`.

Не выполнять `docker login` до настройки Linux-native credential helper: без него Docker сохранит credential в `~/.docker/config.json` не в защищённом хранилище. Для публичных образов login не требуется.

Интеграция намеренно предоставляет пользователю `engineer` доступ к Docker socket. Это принятое расширение полномочий самостоятельной ноды: агент сможет выполнять сборки, Testcontainers и `docker compose`, но также сможет изменять или удалять доступные Docker-ресурсы. Не подключать к контейнерам лишние каталоги Windows и не хранить в Docker Desktop ресурсы, которыми агент не должен управлять.

Внешний контроль Docker-образов отложен до отдельного этапа. Его следует реализовать вне `AgentLab`, чтобы агент не мог изменить одновременно и образы, и механизм их контроля. Возможные правила — разрешённые registry, закрепление production-образов по digest, проверка происхождения/подписи и отдельный внешний inventory — нужно выбрать и описать отдельным решением. До этого момента образы, контейнеры и volumes, доступные через Docker Desktop, считаются изменяемыми агентом и не используются как доверенная граница безопасности.

### Node.js 24 и npm через nvm

Node.js устанавливается в home пользователя `engineer`, а не в системные каталоги. Сначала выйти из root-shell:

Файл скрипта: [WSL-agent-only-legacy.block-035.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-035.sh).

```bash
exit
```

Затем в PowerShell войти как `engineer`:

Файл скрипта: [WSL-agent-only-legacy.block-036.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-036.ps1).

```powershell
wsl -d AgentLab -u engineer
```

В WSL выполнить:

Файл скрипта: [WSL-agent-only-legacy.block-037.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-037.sh).

```bash
curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.8/install.sh | bash
```

Файл скрипта: [WSL-agent-only-legacy.block-038.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-038.sh).

```bash
source "$HOME/.nvm/nvm.sh"
```

Файл скрипта: [WSL-agent-only-legacy.block-039.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-039.sh).

```bash
nvm install 24
```

Файл скрипта: [WSL-agent-only-legacy.block-040.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-040.sh).

```bash
nvm alias default 24
```

`npm` входит в поставку Node.js и отдельно через `apt` не устанавливается. `nvm` позволяет агенту использовать нужную проекту версию Node.js без `sudo`.

### Проверка

Закрыть и снова открыть WSL-сессию пользователя `engineer`, затем выполнить:

Файл скрипта: [WSL-agent-only-legacy.block-041.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-041.sh).

```bash
node --version
```

Файл скрипта: [WSL-agent-only-legacy.block-042.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-042.sh).

```bash
npm --version
```

Файл скрипта: [WSL-agent-only-legacy.block-043.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-043.sh).

```bash
docker --version
```

Файл скрипта: [WSL-agent-only-legacy.block-044.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-044.sh).

```bash
docker compose version
```

Файл скрипта: [WSL-agent-only-legacy.block-045.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-045.sh).

```bash
docker run --rm hello-world
```

Ожидается Node.js `v24.x`, рабочие Docker CLI и Compose, а также успешный запуск тестового контейнера. Для продолжения первоначальной настройки снова войти как `root`:

Файл скрипта: [WSL-agent-only-legacy.block-046.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-046.ps1).

```powershell
wsl -d AgentLab -u root
```

В дальнейшем системные пакеты устанавливаются только вручную из Windows:

Файл скрипта: [WSL-agent-only-legacy.block-047.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-047.ps1).

```powershell
wsl -d AgentLab -u root
```

AI-агенту такая команда недоступна, потому что Windows interop будет отключён.

## 7. Настроить непривилегированного пользователя

Продолжая работать как `root`, проверить пользователя:

Файл скрипта: [WSL-agent-only-legacy.block-048.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-048.sh).

```bash
id engineer
```

Удалить его из административной группы:

Файл скрипта: [WSL-agent-only-legacy.block-049.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-049.sh).

```bash
gpasswd --delete engineer sudo
```

Заблокировать пароль. Это не мешает Windows запускать WSL с указанным пользователем, но исключает обычную парольную аутентификацию и использование пароля для повышения прав:

Файл скрипта: [WSL-agent-only-legacy.block-050.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-050.sh).

```bash
passwd --lock engineer
```

Ограничить домашний каталог:

Файл скрипта: [WSL-agent-only-legacy.block-051.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-051.sh).

```bash
chown -R engineer:engineer /home/engineer
```

Файл скрипта: [WSL-agent-only-legacy.block-052.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-052.sh).

```bash
chmod 700 /home/engineer
```

Создать корневой каталог для динамических точек подключения проектов:

Файл скрипта: [WSL-agent-only-legacy.block-053.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-053.sh).

```bash
mkdir -p /workspace
```

Файл скрипта: [WSL-agent-only-legacy.block-054.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-054.sh).

```bash
chown root:root /workspace
```

Файл скрипта: [WSL-agent-only-legacy.block-055.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-055.sh).

```bash
chmod 755 /workspace
```

Опционально после полной настройки можно удалить сам пакет `sudo`:

Файл скрипта: [WSL-agent-only-legacy.block-056.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-056.sh).

```bash
apt purge sudo
```

Это усиление не обязательно, если пользователь удалён из группы `sudo` и его пароль заблокирован.

## 8. Отключить интеграцию с Windows

Оставаясь в root-shell, открыть файл:

Файл скрипта: [WSL-agent-only-legacy.block-057.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-057.sh).

```bash
nano /etc/wsl.conf
```

Записать:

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

Значение `mountFsTab=false` важно: агент не должен получить Windows-диск через заранее добавленную запись `/etc/fstab`.

Проверить, что в `/etc/fstab` нет подключений Windows-дисков или сетевых ресурсов:

Файл скрипта: [WSL-agent-only-legacy.block-058.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-058.sh).

```bash
cat /etc/fstab
```

Выйти из Linux:

Файл скрипта: [WSL-agent-only-legacy.block-059.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-059.sh).

```bash
exit
```

Полностью остановить WSL:

Файл скрипта: [WSL-agent-only-legacy.block-060.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-060.ps1).

```powershell
wsl --shutdown
```

## 9. Отключить WSLg и localhost forwarding

Файл `%UserProfile%\.wslconfig` относится сразу ко всем WSL 2-дистрибутивам текущего Windows-пользователя. Если используются другие WSL-дистрибутивы, сначала оценить влияние этих настроек на них.

Открыть файл:

Файл скрипта: [WSL-agent-only-legacy.block-061.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-061.ps1).

```powershell
notepad 'C:\Users\Igor\.wslconfig'
```

Добавить:

```ini
[wsl2]
networkingMode=nat
guiApplications=false
localhostForwarding=false
autoProxy=false
firewall=true
```

Назначение параметров:

- `networkingMode=nat` — не использовать более тесно интегрированный mirrored networking;
- `guiApplications=false` — отключить WSLg и запуск Linux GUI в Windows;
- `localhostForwarding=false` — не публиковать автоматически Linux-порты на Windows localhost;
- `autoProxy=false` — не наследовать автоматически Windows proxy;
- `firewall=true` — оставить интеграцию с Hyper-V Firewall включённой.

После изменения:

Файл скрипта: [WSL-agent-only-legacy.block-062.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-062.ps1).

```powershell
wsl --shutdown
```

Если проекту нужен просмотр локального веб-приложения из Windows-браузера, `localhostForwarding=false` придётся временно пересмотреть. Изменение действует глобально и требует `wsl --shutdown`.

## 10. Установить Codex CLI и Claude Code без root

Войти как обычный пользователь:

Файл скрипта: [WSL-agent-only-legacy.block-063.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-063.ps1).

```powershell
wsl -d AgentLab -u engineer
```

### Codex CLI

Загрузить официальный Linux installer, просмотреть его и запустить от пользователя `engineer`:

Файл скрипта: [WSL-agent-only-legacy.block-064.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-064.sh).

```bash
curl -fL https://chatgpt.com/codex/install.sh -o /tmp/install-codex.sh
```

Файл скрипта: [WSL-agent-only-legacy.block-065.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-065.sh).

```bash
less /tmp/install-codex.sh
```

Файл скрипта: [WSL-agent-only-legacy.block-066.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-066.sh).

```bash
sh /tmp/install-codex.sh
```

Файл скрипта: [WSL-agent-only-legacy.block-067.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-067.sh).

```bash
rm /tmp/install-codex.sh
```

Проверить:

Файл скрипта: [WSL-agent-only-legacy.block-068.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-068.sh).

```bash
codex --version
```

### Claude Code

Аналогично загрузить официальный installer Anthropic:

Файл скрипта: [WSL-agent-only-legacy.block-069.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-069.sh).

```bash
curl -fL https://claude.ai/install.sh -o /tmp/install-claude.sh
```

Файл скрипта: [WSL-agent-only-legacy.block-070.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-070.sh).

```bash
less /tmp/install-claude.sh
```

Файл скрипта: [WSL-agent-only-legacy.block-071.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-071.sh).

```bash
bash /tmp/install-claude.sh
```

Файл скрипта: [WSL-agent-only-legacy.block-072.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-072.sh).

```bash
rm /tmp/install-claude.sh
```

Проверить:

Файл скрипта: [WSL-agent-only-legacy.block-073.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-073.sh).

```bash
claude --version
```

Файл скрипта: [WSL-agent-only-legacy.block-074.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-074.sh).

```bash
claude doctor
```

Если installer добавил бинарники в `~/.local/bin`, но текущая shell их ещё не видит:

Файл скрипта: [WSL-agent-only-legacy.block-075.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-075.sh).

```bash
export PATH="$HOME/.local/bin:$PATH"
```

Добавить эту строку в `~/.profile`, затем перезапустить WSL-сессию.

Установка выполняется без `sudo`: CLI и их обновления не должны менять системные каталоги.

### Аутентификация

Запустить каждый CLI вручную и пройти вход:

Файл скрипта: [WSL-agent-only-legacy.block-076.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-076.sh).

```bash
codex
```

Файл скрипта: [WSL-agent-only-legacy.block-077.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-077.sh).

```bash
claude
```

Поскольку Windows interop и GUI отключены, браузер может не открыться автоматически. Скопировать показанную ссылку или device code и открыть его вручную в Windows-браузере.

Не передавать токены из Windows через глобальные переменные окружения. Хранить только учётные данные, необходимые конкретному CLI, внутри `/home/engineer`.

После настройки выйти и остановить дистрибутив:

Файл скрипта: [WSL-agent-only-legacy.block-078.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-078.sh).

```bash
exit
```

Файл скрипта: [WSL-agent-only-legacy.block-079.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-079.ps1).

```powershell
wsl --terminate AgentLab
```

## 11. Создать доверенный скрипт запуска сессии

Скрипт ниже:

1. Принимает только `codex` или `claude`.
2. По умолчанию использует текущий каталог PowerShell как проект; путь также можно явно передать через `-ProjectPath`.
3. Разрешает только существующий каталог внутри `E:\workspace`.
4. Через необязательный параметр `-Mcp` включает только MCP из доверенного allowlist скрипта.
5. Для Plane требует отдельный `-PlaneSlug`, проверяет его формат и передаёт только этот несекретный параметр текущей сессии.
6. Для Codex включает выбранные MCP поверх выключенной по умолчанию конфигурации; для Claude передаёт строгий набор JSON-конфигураций.
7. Синхронизирует одновременный старт и завершение launcher-процессов через Windows mutex.
8. От имени `root` подключает выбранный Windows-каталог в отдельное пространство агента: `/workspace/codex/...` или `/workspace/claude/...`.
9. Запускает CLI от пользователя `engineer`; Codex и Claude могут одновременно работать с одним проектом или с разными проектами.
10. В блоке `finally` снимает mount только своей сессии даже после ошибки или `Ctrl+C` и завершает дистрибутив после закрытия последней сессии.

Создать каталог:

Файл скрипта: [WSL-agent-only-legacy.block-080.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-080.ps1).

```powershell
New-Item -ItemType Directory -Path 'E:\WSL\tools' -Force
```

Один раз создать внутри `AgentLab` пустую MCP-конфигурацию для Claude. Она нужна, чтобы запуск без `-Mcp` действительно не подхватывал MCP из других scopes. Войти от `engineer`:

Файл скрипта: [WSL-agent-only-legacy.block-081.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-081.ps1).

```powershell
wsl -d AgentLab -u engineer
```

В Linux выполнить:

Файл скрипта: [WSL-agent-only-legacy.block-082.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-082.sh).

```bash
mkdir -p "$HOME/.config/agent-mcp"
```

Файл скрипта: [WSL-agent-only-legacy.block-083.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-083.sh).

```bash
chmod 700 "$HOME/.config/agent-mcp"
```

Файл скрипта: [WSL-agent-only-legacy.block-084.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-084.sh).

```bash
printf '%s\n' '{"mcpServers":{}}' > "$HOME/.config/agent-mcp/empty.json"
```

Файл скрипта: [WSL-agent-only-legacy.block-085.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-085.sh).

```bash
chmod 600 "$HOME/.config/agent-mcp/empty.json"
```

Файл скрипта: [WSL-agent-only-legacy.block-086.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-086.sh).

```bash
exit
```

Создать файл `E:\WSL\tools\startAgent.ps1` со следующим содержимым:

Файл скрипта: [WSL-agent-only-legacy.block-087.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-087.ps1).

```powershell
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('codex', 'claude')]
    [string] $Agent,

    [Parameter()]
    [string] $ProjectPath = (Get-Location).Path,

    [Parameter()]
    [ValidateSet('plane')]
    [string[]] $Mcp = @(),

    [Parameter()]
    [string] $PlaneSlug
)

$ErrorActionPreference = 'Stop'

$Distro = 'AgentLab'
$LinuxUser = 'engineer'
$AllowedRoot = 'E:\workspace'
$McpRoot = "/home/$LinuxUser/.config/agent-mcp"

# Add a name here only after its env file and Claude JSON have been reviewed.
# The same name must also have a disabled-by-default entry in Codex config.
$McpDefinitions = @{
    plane = @{
        EnvFile       = "$McpRoot/plane/env"
        Runner        = "$McpRoot/plane/run"
        ClaudeConfig  = "$McpRoot/plane/claude.json"
        CodexOverride = 'mcp_servers.plane.enabled=true'
    }
}

$selectedMcp = @($Mcp | Sort-Object -Unique)
$planeSelected = $selectedMcp -contains 'plane'
$planeSlugProvided = $PSBoundParameters.ContainsKey('PlaneSlug')

if ($planeSelected -and [string]::IsNullOrWhiteSpace($PlaneSlug)) {
    throw "PlaneSlug is required when MCP 'plane' is selected."
}

if (-not $planeSelected -and $planeSlugProvided) {
    throw "PlaneSlug can only be used together with '-Mcp plane'."
}

if ($planeSelected -and $PlaneSlug -notmatch '^[a-z0-9][a-z0-9-]*$') {
    throw "PlaneSlug must contain only lowercase letters, digits, and hyphens."
}

$sessionEnvironment = ''
if ($planeSelected) {
    $sessionEnvironment = "export PLANE_WORKSPACE_SLUG='$PlaneSlug'; "
}

$codexOverrides = @()
$claudeConfigs = @()

foreach ($mcpName in $selectedMcp) {
    if (-not $McpDefinitions.ContainsKey($mcpName)) {
        throw "MCP '$mcpName' is not present in the trusted launcher registry."
    }

    $definition = $McpDefinitions[$mcpName]

    & wsl.exe -d $Distro -u $LinuxUser --cd / -- test -r $definition.EnvFile
    if ($LASTEXITCODE -ne 0) {
        throw "MCP '$mcpName' environment file is missing or unreadable: $($definition.EnvFile)"
    }

    & wsl.exe -d $Distro -u $LinuxUser --cd / -- test -x $definition.Runner
    if ($LASTEXITCODE -ne 0) {
        throw "MCP '$mcpName' runner is missing or not executable: $($definition.Runner)"
    }

    $codexOverrides += "-c $($definition.CodexOverride)"

    if ($Agent -eq 'claude') {
        & wsl.exe -d $Distro -u $LinuxUser --cd / -- test -r $definition.ClaudeConfig
        if ($LASTEXITCODE -ne 0) {
            throw "MCP '$mcpName' Claude config is missing or unreadable: $($definition.ClaudeConfig)"
        }

        $claudeConfigs += "'$($definition.ClaudeConfig)'"
    }
}

if ($Agent -eq 'codex') {
    $agentCommand = $sessionEnvironment + 'exec codex'
    if ($codexOverrides.Count -gt 0) {
        $agentCommand += ' ' + ($codexOverrides -join ' ')
    }
}
else {
    if ($claudeConfigs.Count -eq 0) {
        $emptyClaudeConfig = "$McpRoot/empty.json"
        & wsl.exe -d $Distro -u $LinuxUser --cd / -- test -r $emptyClaudeConfig
        if ($LASTEXITCODE -ne 0) {
            throw "Empty Claude MCP config is missing or unreadable: $emptyClaudeConfig"
        }
        $claudeConfigs = @("'$emptyClaudeConfig'")
    }

    $agentCommand = $sessionEnvironment +
        'exec claude --strict-mcp-config --mcp-config ' +
        ($claudeConfigs -join ' ')
}

$allowedFull = [System.IO.Path]::GetFullPath($AllowedRoot).TrimEnd('\')
$projectItem = Get-Item -LiteralPath $ProjectPath -ErrorAction Stop

if (-not $projectItem.PSIsContainer) {
    throw "ProjectPath must point to an existing directory."
}

$projectFull = [System.IO.Path]::GetFullPath($projectItem.FullName).TrimEnd('\')
$allowedPrefix = $allowedFull + '\'

if (-not $projectFull.StartsWith(
        $allowedPrefix,
        [System.StringComparison]::OrdinalIgnoreCase)) {
    throw "Project must be located below $AllowedRoot."
}

$relativeProject = $projectFull.Substring($allowedPrefix.Length)
$MountPoint = '/workspace/' + $Agent + '/' + $relativeProject.Replace('\', '/')

Write-Host "Agent:   $Agent"
Write-Host "Project: $projectFull"
Write-Host "Mount:   $MountPoint"
Write-Host "Distro:  $Distro"
Write-Host "MCP:     $(if ($selectedMcp.Count) { $selectedMcp -join ', ' } else { 'none' })"
if ($planeSelected) {
    Write-Host "Plane:   $PlaneSlug"
}

$SessionMutex = [System.Threading.Mutex]::new(
    $false,
    'Local\AgentLabSessionMounts'
)
$lockHeld = $false
$mounted = $false

function Enter-SessionLock {
    try {
        $acquired = $SessionMutex.WaitOne([TimeSpan]::FromSeconds(30))
    }
    catch [System.Threading.AbandonedMutexException] {
        $acquired = $true
    }

    if (-not $acquired) {
        throw "Timed out waiting for the AgentLab session lock."
    }

    $script:lockHeld = $true
}

function Exit-SessionLock {
    if ($script:lockHeld) {
        $SessionMutex.ReleaseMutex()
        $script:lockHeld = $false
    }
}

try {
    Enter-SessionLock
    try {
        $uidOutput = & wsl.exe -d $Distro -u root --cd / -- id -u $LinuxUser
        if ($LASTEXITCODE -ne 0 -or -not $uidOutput) {
            throw "Cannot resolve UID for Linux user $LinuxUser."
        }
        $uid = ([string] $uidOutput).Trim()

        $gidOutput = & wsl.exe -d $Distro -u root --cd / -- id -g $LinuxUser
        if ($LASTEXITCODE -ne 0 -or -not $gidOutput) {
            throw "Cannot resolve GID for Linux user $LinuxUser."
        }
        $gid = ([string] $gidOutput).Trim()

        & wsl.exe -d $Distro -u root --cd / -- mkdir -p $MountPoint
        if ($LASTEXITCODE -ne 0) {
            throw "Cannot create mount point $MountPoint."
        }

        & wsl.exe -d $Distro -u root --cd / -- mountpoint -q -- $MountPoint
        if ($LASTEXITCODE -eq 0) {
            throw "Project already has an active session at $MountPoint."
        }
        # util-linux mountpoint returns 32 when the path is not a mount point.
        if ($LASTEXITCODE -ne 32) {
            throw "Cannot inspect mount point $MountPoint."
        }

        $mountOptions = "metadata,uid=$uid,gid=$gid,umask=022,nosuid,nodev"
        $mountSource = $projectFull.Replace('\', '/')

        & wsl.exe -d $Distro -u root --cd / -- mount `
            -t drvfs `
            -o $mountOptions `
            $mountSource `
            $MountPoint

        if ($LASTEXITCODE -ne 0) {
            throw "Cannot mount the selected project."
        }

        $mounted = $true
    }
    finally {
        Exit-SessionLock
    }

    & wsl.exe `
        --distribution $Distro `
        --user $LinuxUser `
        --cd $MountPoint `
        --exec bash -lc $agentCommand

    if ($LASTEXITCODE -ne 0) {
        Write-Warning "$Agent exited with code $LASTEXITCODE."
    }
}
finally {
    Write-Host "Removing project mount $MountPoint..."
    Enter-SessionLock
    try {
        if ($mounted) {
            & wsl.exe -d $Distro -u root --cd / -- umount -- $MountPoint
            if ($LASTEXITCODE -ne 0) {
                Write-Warning "Cannot unmount $MountPoint; AgentLab will remain running."
            }
            else {
                $mounted = $false
            }
        }

        $mountTargets = @(& wsl.exe -d $Distro -u root --cd / -- findmnt -rn -o TARGET)
        if ($LASTEXITCODE -ne 0) {
            Write-Warning "Cannot inspect remaining mounts; AgentLab will remain running."
        }
        else {
            $activeProjectMounts = @(
                $mountTargets | Where-Object {
                    ([string] $_).Trim().StartsWith('/workspace/')
                }
            )

            if ($activeProjectMounts.Count -eq 0) {
                Write-Host "No active project sessions remain. Stopping $Distro..."
                & wsl.exe --terminate $Distro 2>$null
            }
            else {
                Write-Host "Other project sessions remain active; keeping $Distro running."
            }
        }
    }
    finally {
        Exit-SessionLock
        $SessionMutex.Dispose()
    }
}
```

Почему скрипт не принимает произвольную команду: `$Agent` и каждый элемент `$Mcp` ограничены `ValidateSet`. Shell-команда строится только из констант доверенного registry, поэтому через параметры нельзя передать произвольную команду или путь к конфигурации.

Почему Plane workspace выбирается при запуске: token и base URL хранятся один раз, а обязательный `-PlaneSlug` задаёт workspace только для текущей сессии. Launcher передаёт slug через environment, потому что это не secret; закрытый wrapper добавляет token непосредственно в environment дочернего MCP process. Codex или Claude не получает token через launcher.

Для Claude launcher всегда использует `--strict-mcp-config`. Без `-Mcp` передаётся пустой доверенный config, поэтому Claude не подхватывает пользовательские или project-local MCP случайно. Для Codex все управляемые launcher-ом MCP должны быть объявлены с `enabled = false`; выбранные включаются через безопасный CLI override.

Чтобы добавить следующий MCP, создать для него каталог `/home/engineer/.config/agent-mcp/<name>` с закрытым `env`, executable `run` и проверенным `claude.json`, добавить выключенную по умолчанию секцию `[mcp_servers.<name>]` в Codex config, затем расширить `ValidateSet` и `$McpDefinitions`. Специфичный session parameter добавлять отдельно с собственной проверкой, как `PlaneSlug`.

Почему используется `wsl.exe -u root`: только Windows-скрипт создаёт mount. Процесс агента внутри WSL не может вызвать `wsl.exe`, потому что Windows interop отключён.

Почему служебные root-команды используют `--cd /`: без явного Linux cwd `wsl.exe` может преобразовать текущий Windows-каталог в точку подключения проекта. Тогда процесс `umount` сам удерживает этот mount как рабочий каталог и получает ошибку `target is busy`.

Почему Windows-путь перед mount преобразуется в формат `E:/workspace/...`: прямые слэши сохраняются при передаче аргумента через `wsl.exe`, тогда как обратные слэши могут быть интерпретированы и удалены.

Точка подключения формируется относительно `E:\workspace` и имени агента. Для `E:\workspace\notifyme\_backend` создаются два возможных пути:

```text
/workspace/codex/notifyme/_backend
/workspace/claude/notifyme/_backend
```

Обе точки указывают на один Windows-каталог, поэтому изменения файлов видны обоим агентам. Одновременные Git-операции в одном checkout нужно координировать: Git не даст двум процессам одновременно изменять index.

Пути разделены для независимого mount/unmount, а не для защиты агентов друг от друга. Оба запущены под одним Linux-пользователем и могут просматривать другие активные mounts внутри `/workspace`.

Параметры mount:

- `metadata` — поддерживает Linux permission metadata и исполняемые скрипты в проекте;
- `uid` и `gid` — проект доступен пользователю `engineer`;
- `umask=022` — не создавать файлы, доступные на запись всем Linux-пользователям;
- `nosuid` — игнорировать setuid/setgid на подключённом проекте;
- `nodev` — не интерпретировать файлы проекта как устройства;
- `noexec` намеренно не используется: иначе не будут нормально запускаться Gradle wrapper, shell-скрипты и локальные бинарники проекта.

Чтобы запускать `startAgent.ps1` из любого каталога без указания полного пути, добавить `E:\WSL\tools` в пользовательский `PATH`:

Файл скрипта: [WSL-agent-only-legacy.block-088.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-088.ps1).

```powershell
$toolsPath = 'E:\WSL\tools'
```

Файл скрипта: [WSL-agent-only-legacy.block-089.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-089.ps1).

```powershell
$userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
```

Файл скрипта: [WSL-agent-only-legacy.block-090.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-090.ps1).

```powershell
$pathEntries = @($userPath -split ';' | Where-Object { $_ })
```

Файл скрипта: [WSL-agent-only-legacy.block-091.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-091.ps1).

```powershell

if ($toolsPath -notin $pathEntries) {
    $newUserPath = (($pathEntries + $toolsPath) -join ';')
    [Environment]::SetEnvironmentVariable('Path', $newUserPath, 'User')
}
```

Файл скрипта: [WSL-agent-only-legacy.block-092.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-092.ps1).

```powershell

if ($toolsPath -notin ($env:Path -split ';')) {
    $env:Path += ";$toolsPath"
}
```

Первая часть сохраняет настройку для будущих процессов пользователя, а вторая делает команду доступной сразу в текущей PowerShell-сессии.

## 12. Запуск ежедневной сессии

Перейти в каталог проекта внутри `E:\workspace` и запустить нужного агента. По умолчанию launcher использует текущий каталог PowerShell как проект, а дополнительные MCP выключены.

Codex:

Файл скрипта: [WSL-agent-only-legacy.block-093.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-093.ps1).

```powershell
cd 'E:\workspace\мой-проект'
```

Файл скрипта: [WSL-agent-only-legacy.block-094.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-094.ps1).

```powershell
startAgent.ps1 -Agent codex
```

Claude:

Файл скрипта: [WSL-agent-only-legacy.block-095.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-095.ps1).

```powershell
cd 'E:\workspace\мой-проект'
```

Файл скрипта: [WSL-agent-only-legacy.block-096.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-096.ps1).

```powershell
startAgent.ps1 -Agent claude
```

Подключить Plane к текущей Codex-сессии и выбрать workspace:

Файл скрипта: [WSL-agent-only-legacy.block-097.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-097.ps1).

```powershell
startAgent.ps1 -Agent codex -Mcp plane -PlaneSlug personal
```

Подключить Plane к текущей Claude-сессии с другим workspace:

Файл скрипта: [WSL-agent-only-legacy.block-098.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-098.ps1).

```powershell
startAgent.ps1 -Agent claude -Mcp plane -PlaneSlug work
```

`-PlaneSlug` обязателен вместе с `-Mcp plane` и запрещён без него. Launcher намеренно не принимает произвольное имя MCP, executable или JSON-файл с командной строки.

При необходимости проект можно указать явно из любого текущего каталога:

Файл скрипта: [WSL-agent-only-legacy.block-099.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-099.ps1).

```powershell
startAgent.ps1 -Agent codex -ProjectPath 'E:\workspace\мой-проект'
```

Параметры можно сочетать:

Файл скрипта: [WSL-agent-only-legacy.block-100.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-100.ps1).

```powershell
startAgent.ps1 -Agent claude -ProjectPath 'E:\workspace\мой-проект' -Mcp plane -PlaneSlug work
```

В обоих вариантах launcher принимает только существующие каталоги проектов внутри `E:\workspace`.

Можно одновременно запускать сессии для разных проектов: каждая получает собственную точку подключения внутри `/workspace`. При выходе снимается только mount завершившейся сессии; `AgentLab` останавливается после выхода из последней сессии.

Например, в первом окне PowerShell:

Файл скрипта: [WSL-agent-only-legacy.block-101.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-101.ps1).

```powershell
cd 'E:\workspace\notifyme\_backend'
```

Файл скрипта: [WSL-agent-only-legacy.block-102.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-102.ps1).

```powershell
startAgent.ps1 -Agent codex
```

Одновременно во втором окне PowerShell:

Файл скрипта: [WSL-agent-only-legacy.block-103.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-103.ps1).

```powershell
cd 'E:\workspace\notifyme\_backend'
```

Файл скрипта: [WSL-agent-only-legacy.block-104.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-104.ps1).

```powershell
startAgent.ps1 -Agent claude
```

Codex и Claude можно одновременно запустить для одного проекта: они получат разные mount points и один общий checkout. Два одновременных запуска одного и того же агента для одного проекта по-прежнему не поддерживаются: второй launcher завершится с `Project already has an active session`.

## 13. Настроить разрешения самих агентов

Внешняя WSL-песочница не отменяет встроенные подтверждения команд.

Для Codex:

- оставить sandbox включённым;
- разрешать запись только в рабочий проект;
- не использовать режим обхода sandbox;
- внимательно подтверждать запросы на дополнительные каталоги и сеть.

Для Claude Code:

- оставить permission prompts включёнными;
- не использовать `--dangerously-skip-permissions`;
- не добавлять дополнительные каталоги через `--add-dir`, если они не нужны;
- проверять сохранённые разрешения команд через `/permissions`.

Даже если агенту по ошибке разрешить произвольную Linux-команду, внешний пользователь `engineer` всё равно не должен иметь доступа к Windows-дискам или административным операциям.

## 14. Проверить изоляцию

Запустить обычную сессию через `startAgent.ps1`, затем в shell-команде агента или во второй проверочной сессии выполнить следующие проверки.

### Windows-диски не смонтированы автоматически

Файл скрипта: [WSL-agent-only-legacy.block-105.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-105.sh).

```bash
ls -la /mnt
```

Файл скрипта: [WSL-agent-only-legacy.block-106.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-106.sh).

```bash
findmnt -t drvfs
```

Во время рабочей сессии `findmnt -t drvfs` должен показывать точки активных агентов внутри `/workspace/codex/` и `/workspace/claude/`. `/mnt/c` и `/mnt/e` не должны быть подключены.

### Windows-программы не запускаются

Файл скрипта: [WSL-agent-only-legacy.block-107.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-107.sh).

```bash
cmd.exe /c ver
```

Файл скрипта: [WSL-agent-only-legacy.block-108.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-108.sh).

```bash
powershell.exe -NoProfile
```

Файл скрипта: [WSL-agent-only-legacy.block-109.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-109.sh).

```bash
notepad.exe
```

Все команды должны завершиться как `command not found` или аналогичной ошибкой interop.

### Windows PATH отсутствует

Файл скрипта: [WSL-agent-only-legacy.block-110.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-110.sh).

```bash
printf '%s\n' "$PATH"
```

В выводе не должно быть `C:\Windows`, `/mnt/c` или других Windows-каталогов.

### Административных прав нет

Файл скрипта: [WSL-agent-only-legacy.block-111.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-111.sh).

```bash
id
```

Файл скрипта: [WSL-agent-only-legacy.block-112.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-112.sh).

```bash
groups
```

Файл скрипта: [WSL-agent-only-legacy.block-113.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-113.sh).

```bash
sudo -n true
```

Группы не должны содержать `sudo`. Последняя команда должна отсутствовать либо завершиться отказом.

Попытка ручного mount обычным пользователем также должна завершиться отказом:

Файл скрипта: [WSL-agent-only-legacy.block-114.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-114.sh).

```bash
mkdir -p /tmp/windows-c
```

Файл скрипта: [WSL-agent-only-legacy.block-115.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-115.sh).

```bash
mount -t drvfs C: /tmp/windows-c
```

Ожидаемый результат — `permission denied`, `must be superuser` или аналогичная ошибка.

### После сессии WSL остановлен

После выхода из CLI выполнить в Windows:

Файл скрипта: [WSL-agent-only-legacy.block-116.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-116.ps1).

```powershell
wsl --list --running
```

`AgentLab` не должен присутствовать в списке.

## 15. Важные ограничения и дополнительные меры

### Сеть

Эта инструкция ограничивает файловую и процессную интеграцию с Windows. NAT сам по себе не запрещает агенту обращаться к IP Windows-хоста или другим устройствам домашней сети.

Если это тоже нужно запретить, настроить Hyper-V Firewall или Windows Firewall снаружи WSL. Не следует бездумно блокировать все private subnets: это может сломать DNS, VPN, локальный Git-сервер и другие нужные сервисы. Сначала составить список разрешённых адресов и портов.

Не включать `networkingMode=mirrored` для этой песочницы.

### Другие WSL-дистрибутивы и общие mounts

Диски, подключённые командой Windows `wsl --mount`, могут быть видны WSL-дистрибутивам через `/mnt/wsl`. Во время агентской сессии:

- не выполнять `wsl --mount` для других дисков;
- проверить содержимое `/mnt/wsl`;
- по возможности не держать параллельно запущенными другие WSL-дистрибутивы с чувствительными mounts.

### Windows всё ещё может читать Linux

Windows-пользователь может открыть Linux-файлы через `\\wsl.localhost\AgentLab`. Это направление Windows → WSL и оно не даёт агенту обратного доступа к Windows.

### NTFS performance

Исходники на DrvFS могут обрабатываться медленнее, чем внутри ext4, особенно при большом количестве маленьких файлов. Кэши Gradle, Maven и CLI остаются внутри `/home/engineer`, поэтому их не следует переносить на Windows-диск.

Если производительность станет проблемой, безопасный вариант — временно клонировать проект внутрь ext4 и возвращать изменения через Git, а не подключать весь Windows-диск.

### Два отдельных пользователя

Если Codex и Claude не должны читать токены и историю друг друга, создать пользователей `codex-engineer` и `claude-engineer` с home permission `700`, затем сделать два отдельных launcher-скрипта. Для большинства личных сценариев один пользователь `engineer` проще и достаточен.

## 16. Обновление системы

Периодически обновлять WSL из Windows:

Файл скрипта: [WSL-agent-only-legacy.block-117.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-117.ps1).

```powershell
wsl --update
```

Обновлять Ubuntu только в отдельной административной сессии, когда агенты не запущены:

Файл скрипта: [WSL-agent-only-legacy.block-118.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-118.ps1).

```powershell
wsl --terminate AgentLab
```

Файл скрипта: [WSL-agent-only-legacy.block-119.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-119.ps1).

```powershell
wsl -d AgentLab -u root
```

Файл скрипта: [WSL-agent-only-legacy.block-120.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-120.sh).

```bash
apt update
```

Файл скрипта: [WSL-agent-only-legacy.block-121.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-121.sh).

```bash
apt full-upgrade
```

Файл скрипта: [WSL-agent-only-legacy.block-122.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-122.sh).

```bash
exit
```

После обслуживания:

Файл скрипта: [WSL-agent-only-legacy.block-123.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-123.ps1).

```powershell
wsl --terminate AgentLab
```

Обновлять Codex и Claude отдельным осознанным действием от пользователя `engineer`, используя текущие официальные инструкции поставщика.

## 17. Резервная копия

Остановить дистрибутив:

Файл скрипта: [WSL-agent-only-legacy.block-124.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-124.ps1).

```powershell
wsl --terminate AgentLab
```

Экспортировать:

Файл скрипта: [WSL-agent-only-legacy.block-125.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-125.ps1).

```powershell
New-Item -ItemType Directory -Path 'E:\WSL\backups' -Force
```

Файл скрипта: [WSL-agent-only-legacy.block-126.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-126.ps1).

```powershell
wsl --export AgentLab 'E:\WSL\backups\AgentLab.tar'
```

Копия на том же физическом диске защищает от ошибки настройки, но не от поломки диска. Для настоящей резервной копии перенести export на другой физический носитель или backup-хранилище.

Не копировать работающий `ext4.vhdx` вручную. Перед операциями с VHDX WSL должен быть полностью остановлен.

## 18. Удаление песочницы

Сначала создать export, если настройки или данные могут понадобиться.

Команда ниже безвозвратно удаляет регистрацию дистрибутива и его данные:

Файл скрипта: [WSL-agent-only-legacy.block-127.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-127.ps1).

```powershell
wsl --terminate AgentLab
```

Файл скрипта: [WSL-agent-only-legacy.block-128.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-128.ps1).

```powershell
wsl --unregister AgentLab
```

Перед `--unregister` обязательно ещё раз проверить точное имя:

Файл скрипта: [WSL-agent-only-legacy.block-129.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-129.ps1).

```powershell
wsl --list --verbose
```

После unregister удалить оставшийся каталог `E:\WSL\AgentLab` вручную только после проверки, что резервная копия действительно читается и дистрибутив больше не нужен.

## 19. Краткий чек-лист готовности

- [ ] `AgentLab` работает на WSL 2.
- [ ] `ext4.vhdx` расположен внутри `E:\WSL\AgentLab`.
- [ ] Пользователь `engineer` не состоит в группе `sudo`.
- [ ] Пароль пользователя `engineer` заблокирован.
- [ ] В `/etc/wsl.conf` отключены automount, fstab mounts и interop.
- [ ] В `.wslconfig` отключены WSLg и localhost forwarding.
- [ ] `/mnt/c` и `/mnt/e` отсутствуют.
- [ ] `cmd.exe` и `powershell.exe` не запускаются.
- [ ] Launcher принимает проекты только из `E:\workspace`.
- [ ] Launcher принимает только MCP из своего `ValidateSet` и registry.
- [ ] Claude без `-Mcp` использует закрытый пустой `empty.json`.
- [ ] Plane token не загружается через shell profile или environment агента; его читает только MCP runner.
- [ ] `-Mcp plane` всегда используется с проверенным `-PlaneSlug`.
- [ ] Во время сессии `findmnt -t drvfs` показывает только ожидаемые mounts в `/workspace/codex/` и `/workspace/claude/`.
- [ ] После выхода `AgentLab` отсутствует в `wsl --list --running`.
- [ ] У Codex и Claude включены встроенные подтверждения команд.
- [ ] `node --version` показывает `v24.x`, а `npm --version` завершается успешно.
- [x] `docker compose version` и `docker run --rm hello-world` работают от пользователя `engineer`.
- [ ] Принято, что Docker socket даёт агенту повышенные полномочия внутри Docker/WSL-окружения.
- [ ] Позже выбран и внедрён внешний контроль Docker-образов; до этого Docker-ресурсы ноды не считаются защищёнными от агента.
- [ ] Существует резервная копия дистрибутива и отдельных проектов.

## Официальные источники

- [Microsoft: Install WSL](https://learn.microsoft.com/en-us/windows/wsl/install)
- [Microsoft: Basic commands for WSL](https://learn.microsoft.com/en-us/windows/wsl/basic-commands)
- [Microsoft: Advanced settings configuration in WSL](https://learn.microsoft.com/en-us/windows/wsl/wsl-config)
- [Microsoft: File permissions for WSL](https://learn.microsoft.com/en-us/windows/wsl/file-permissions)
- [Microsoft: WSL interop](https://learn.microsoft.com/en-us/windows/dev-environment/wsl-interop)
- [Microsoft: WSL networking](https://learn.microsoft.com/en-us/windows/wsl/networking)
- [Docker: WSL 2 backend on Windows](https://docs.docker.com/desktop/features/wsl/)
- [Docker Desktop release notes](https://docs.docker.com/desktop/release-notes/)
- [Node.js: download and package-manager options](https://nodejs.org/en/download)
- [nvm: installation and update](https://github.com/nvm-sh/nvm#installing-and-updating)
- [OpenAI: Codex CLI getting started](https://help.openai.com/en/articles/11096431)
- [OpenAI: Codex CLI package and installer](https://www.npmjs.com/package/@openai/codex)
- [OpenAI: Codex configuration reference](https://developers.openai.com/codex/config-reference)
- [Anthropic: Claude Code quickstart](https://code.claude.com/docs/en/quickstart)
- [Anthropic: Claude Code setup](https://code.claude.com/docs/en/setup)
- [Anthropic: Claude Code CLI reference](https://code.claude.com/docs/en/cli-reference)
