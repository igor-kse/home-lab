# Hardened WSL-песочница для Codex CLI и Claude Code

Эта инструкция создаёт отдельный WSL 2-дистрибутив, предназначенный только для запуска Codex CLI и Claude Code. Дистрибутив хранится на диске `E:`, не подключает Windows-диски автоматически, не запускает Windows-программы и получает доступ только к одному явно выбранному проекту на время сессии.

## 1. Что именно защищает эта схема

Цель — ограничить обычные возможности AI-агентов:

- агент работает как непривилегированный Linux-пользователь;
- у агента нет `sudo` и возможности самостоятельно монтировать Windows-диски;
- `C:`, `E:` и другие Windows-диски не появляются внутри WSL автоматически;
- из WSL нельзя запускать `powershell.exe`, `cmd.exe` и другие Windows-программы;
- Windows `PATH` не передаётся в Linux;
- на время сессии подключается только конкретный каталог проекта;
- при завершении каждой сессии снимается только её mount, а после последней сессии весь дистрибутив принудительно завершается.

Это песочница от случайных или нежелательных действий Codex/Claude, а не защита от уязвимости ядра WSL или полного захвата системы с получением `root`.

Агент всё равно сможет видеть:

- свой подключённый проект и mounts других активных сессий в том же `AgentLab`;
- свой Linux home, включая собственные настройки и токены;
- обычные общедоступные системные файлы Linux;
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
             └── оба процесса работают как engineer без sudo
```

## 3. Требования

- Windows 11 или актуальная Windows 10 с поддержкой WSL 2;
- WSL из Microsoft Store или другая актуальная версия WSL;
- NTFS-диск `E:`;
- PowerShell с правами администратора для первоначальной установки;
- проекты находятся внутри `E:\workspace`;
- резервная копия важных проектов существует отдельно от этой настройки.

Команды ниже предполагают имя дистрибутива `AgentLab` и Linux-пользователя `engineer`.

## 4. Установить или обновить WSL

Открыть PowerShell от имени администратора:

```powershell
wsl --install --no-distribution
```

```powershell
wsl --update
```

```powershell
wsl --version
```

```powershell
wsl --status
```

Если Windows запросит перезагрузку, перезагрузить компьютер, затем снова выполнить:

```powershell
wsl --update
```

```powershell
wsl --list --online
```

Проверить справку текущей версии:

```powershell
wsl --help
```

В справке установки должны присутствовать параметры `--location` и, для присвоения собственного имени, `--name`.

## 5. Установить Ubuntu на диск E

Создать каталог:

```powershell
New-Item -ItemType Directory -Path 'E:\WSL\AgentLab' -Force
```

Выбрать доступное имя Ubuntu из результата `wsl --list --online`. Например, если доступно `Ubuntu-24.04`:

```powershell
wsl --install -d Ubuntu-24.04 --name AgentLab --location 'E:\WSL\AgentLab'
```

Если текущая версия WSL не принимает `--name`, установить без него:

```powershell
wsl --install -d Ubuntu-24.04 --location 'E:\WSL\AgentLab'
```

В этом случае далее заменить `AgentLab` на фактическое имя из:

```powershell
wsl --list --verbose
```

При первом запуске Ubuntu попросит создать пользователя. Указать:

```text
username: engineer
```

Пароль нужен только на этапе начальной настройки. Позже вход по паролю и `sudo` будут отключены.

Проверить версию WSL:

```powershell
wsl --list --verbose
```

Для `AgentLab` в колонке `VERSION` должно быть `2`. Если это не так:

```powershell
wsl --set-version AgentLab 2
```

## 6. Сначала установить системные инструменты

До удаления административных прав установить всё, что потребуется проектам. Войти как `root` из Windows:

```powershell
wsl -d AgentLab -u root
```

В Linux выполнить:

```bash
apt update
```

```bash
apt full-upgrade
```

```bash
apt install ca-certificates curl git jq unzip zip build-essential
```

Для Java-проектов, например:

```bash
apt install openjdk-21-jdk
```

Проверить:

```bash
git --version
```

```bash
java -version
```

```bash
curl --version
```

Не устанавливать Docker Desktop integration и не предоставлять пользователю `engineer` доступ к Docker socket. Обычный Docker socket фактически позволяет управлять системой с повышенными привилегиями.

В дальнейшем системные пакеты устанавливаются только вручную из Windows:

```powershell
wsl -d AgentLab -u root
```

AI-агенту такая команда недоступна, потому что Windows interop будет отключён.

## 7. Настроить непривилегированного пользователя

Продолжая работать как `root`, проверить пользователя:

```bash
id engineer
```

Удалить его из административной группы:

```bash
gpasswd --delete engineer sudo
```

Заблокировать пароль. Это не мешает Windows запускать WSL с указанным пользователем, но исключает обычную парольную аутентификацию и использование пароля для повышения прав:

```bash
passwd --lock engineer
```

Ограничить домашний каталог:

```bash
chown -R engineer:engineer /home/engineer
```

```bash
chmod 700 /home/engineer
```

Создать корневой каталог для динамических точек подключения проектов:

```bash
mkdir -p /workspace
```

```bash
chown root:root /workspace
```

```bash
chmod 755 /workspace
```

Опционально после полной настройки можно удалить сам пакет `sudo`:

```bash
apt purge sudo
```

Это усиление не обязательно, если пользователь удалён из группы `sudo` и его пароль заблокирован.

## 8. Отключить интеграцию с Windows

Оставаясь в root-shell, открыть файл:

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

```bash
cat /etc/fstab
```

Выйти из Linux:

```bash
exit
```

Полностью остановить WSL:

```powershell
wsl --shutdown
```

## 9. Отключить WSLg и localhost forwarding

Файл `%UserProfile%\.wslconfig` относится сразу ко всем WSL 2-дистрибутивам текущего Windows-пользователя. Если используются другие WSL-дистрибутивы, сначала оценить влияние этих настроек на них.

Открыть файл:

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

```powershell
wsl --shutdown
```

Если проекту нужен просмотр локального веб-приложения из Windows-браузера, `localhostForwarding=false` придётся временно пересмотреть. Изменение действует глобально и требует `wsl --shutdown`.

## 10. Установить Codex CLI и Claude Code без root

Войти как обычный пользователь:

```powershell
wsl -d AgentLab -u engineer
```

### Codex CLI

Загрузить официальный Linux installer, просмотреть его и запустить от пользователя `engineer`:

```bash
curl -fL https://chatgpt.com/codex/install.sh -o /tmp/install-codex.sh
```

```bash
less /tmp/install-codex.sh
```

```bash
sh /tmp/install-codex.sh
```

```bash
rm /tmp/install-codex.sh
```

Проверить:

```bash
codex --version
```

### Claude Code

Аналогично загрузить официальный installer Anthropic:

```bash
curl -fL https://claude.ai/install.sh -o /tmp/install-claude.sh
```

```bash
less /tmp/install-claude.sh
```

```bash
bash /tmp/install-claude.sh
```

```bash
rm /tmp/install-claude.sh
```

Проверить:

```bash
claude --version
```

```bash
claude doctor
```

Если installer добавил бинарники в `~/.local/bin`, но текущая shell их ещё не видит:

```bash
export PATH="$HOME/.local/bin:$PATH"
```

Добавить эту строку в `~/.profile`, затем перезапустить WSL-сессию.

Установка выполняется без `sudo`: CLI и их обновления не должны менять системные каталоги.

### Аутентификация

Запустить каждый CLI вручную и пройти вход:

```bash
codex
```

```bash
claude
```

Поскольку Windows interop и GUI отключены, браузер может не открыться автоматически. Скопировать показанную ссылку или device code и открыть его вручную в Windows-браузере.

Не передавать токены из Windows через глобальные переменные окружения. Хранить только учётные данные, необходимые конкретному CLI, внутри `/home/engineer`.

После настройки выйти и остановить дистрибутив:

```bash
exit
```

```powershell
wsl --terminate AgentLab
```

## 11. Создать доверенный скрипт запуска сессии

Скрипт ниже:

1. Принимает только `codex` или `claude`.
2. По умолчанию использует текущий каталог PowerShell как проект; путь также можно явно передать через `-ProjectPath`.
3. Разрешает только существующий каталог внутри `E:\workspace`.
4. Синхронизирует одновременный старт и завершение launcher-процессов через Windows mutex.
5. От имени `root` подключает выбранный Windows-каталог в отдельное пространство агента: `/workspace/codex/...` или `/workspace/claude/...`.
6. Запускает CLI от пользователя `engineer`; Codex и Claude могут одновременно работать с одним проектом или с разными проектами.
7. В блоке `finally` снимает mount только своей сессии даже после ошибки или `Ctrl+C`.
8. Завершает весь дистрибутив только после закрытия последней активной проектной сессии.

Создать каталог:

```powershell
New-Item -ItemType Directory -Path 'E:\WSL\tools' -Force
```

Создать файл `E:\WSL\tools\startAgent.ps1` со следующим содержимым:

```powershell
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('codex', 'claude')]
    [string] $Agent,

    [Parameter()]
    [string] $ProjectPath = (Get-Location).Path
)

$ErrorActionPreference = 'Stop'

$Distro = 'AgentLab'
$LinuxUser = 'engineer'
$AllowedRoot = 'E:\workspace'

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
        --exec bash -lc "exec $Agent"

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

Почему скрипт не принимает произвольную команду: строка `$Agent` ограничена `ValidateSet`, поэтому через параметр нельзя передать дополнительную shell-команду.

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

```powershell
$toolsPath = 'E:\WSL\tools'
```

```powershell
$userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
```

```powershell
$pathEntries = @($userPath -split ';' | Where-Object { $_ })
```

```powershell

if ($toolsPath -notin $pathEntries) {
    $newUserPath = (($pathEntries + $toolsPath) -join ';')
    [Environment]::SetEnvironmentVariable('Path', $newUserPath, 'User')
}
```

```powershell

if ($toolsPath -notin ($env:Path -split ';')) {
    $env:Path += ";$toolsPath"
}
```

Первая часть сохраняет настройку для будущих процессов пользователя, а вторая делает команду доступной сразу в текущей PowerShell-сессии.

## 12. Запуск ежедневной сессии

Перейти в каталог проекта внутри `E:\workspace` и запустить нужного агента. По умолчанию launcher использует текущий каталог PowerShell как проект.

Codex:

```powershell
cd 'E:\workspace\мой-проект'
```

```powershell
startAgent.ps1 -Agent codex
```

Claude:

```powershell
cd 'E:\workspace\мой-проект'
```

```powershell
startAgent.ps1 -Agent claude
```

При необходимости проект можно указать явно из любого текущего каталога:

```powershell
startAgent.ps1 -Agent codex -ProjectPath 'E:\workspace\мой-проект'
```

В обоих вариантах launcher принимает только существующие каталоги проектов внутри `E:\workspace`.

Можно одновременно запускать сессии для разных проектов: каждая получает собственную точку подключения внутри `/workspace`. При выходе снимается только mount завершившейся сессии; `AgentLab` останавливается после выхода из последней сессии.

Например, в первом окне PowerShell:

```powershell
cd 'E:\workspace\notifyme\_backend'
```

```powershell
startAgent.ps1 -Agent codex
```

Одновременно во втором окне PowerShell:

```powershell
cd 'E:\workspace\notifyme\_backend'
```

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

```bash
ls -la /mnt
```

```bash
findmnt -t drvfs
```

Во время рабочей сессии `findmnt -t drvfs` должен показывать точки активных агентов внутри `/workspace/codex/` и `/workspace/claude/`. `/mnt/c` и `/mnt/e` не должны быть подключены.

### Windows-программы не запускаются

```bash
cmd.exe /c ver
```

```bash
powershell.exe -NoProfile
```

```bash
notepad.exe
```

Все команды должны завершиться как `command not found` или аналогичной ошибкой interop.

### Windows PATH отсутствует

```bash
printf '%s\n' "$PATH"
```

В выводе не должно быть `C:\Windows`, `/mnt/c` или других Windows-каталогов.

### Административных прав нет

```bash
id
```

```bash
groups
```

```bash
sudo -n true
```

Группы не должны содержать `sudo`. Последняя команда должна отсутствовать либо завершиться отказом.

Попытка ручного mount обычным пользователем также должна завершиться отказом:

```bash
mkdir -p /tmp/windows-c
```

```bash
mount -t drvfs C: /tmp/windows-c
```

Ожидаемый результат — `permission denied`, `must be superuser` или аналогичная ошибка.

### После сессии WSL остановлен

После выхода из CLI выполнить в Windows:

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

```powershell
wsl --update
```

Обновлять Ubuntu только в отдельной административной сессии, когда агенты не запущены:

```powershell
wsl --terminate AgentLab
```

```powershell
wsl -d AgentLab -u root
```

```bash
apt update
```

```bash
apt full-upgrade
```

```bash
exit
```

После обслуживания:

```powershell
wsl --terminate AgentLab
```

Обновлять Codex и Claude отдельным осознанным действием от пользователя `engineer`, используя текущие официальные инструкции поставщика.

## 17. Резервная копия

Остановить дистрибутив:

```powershell
wsl --terminate AgentLab
```

Экспортировать:

```powershell
New-Item -ItemType Directory -Path 'E:\WSL\backups' -Force
```

```powershell
wsl --export AgentLab 'E:\WSL\backups\AgentLab.tar'
```

Копия на том же физическом диске защищает от ошибки настройки, но не от поломки диска. Для настоящей резервной копии перенести export на другой физический носитель или backup-хранилище.

Не копировать работающий `ext4.vhdx` вручную. Перед операциями с VHDX WSL должен быть полностью остановлен.

## 18. Удаление песочницы

Сначала создать export, если настройки или данные могут понадобиться.

Команда ниже безвозвратно удаляет регистрацию дистрибутива и его данные:

```powershell
wsl --terminate AgentLab
```

```powershell
wsl --unregister AgentLab
```

Перед `--unregister` обязательно ещё раз проверить точное имя:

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
- [ ] Во время сессии `findmnt -t drvfs` показывает только ожидаемые mounts в `/workspace/codex/` и `/workspace/claude/`.
- [ ] После выхода `AgentLab` отсутствует в `wsl --list --running`.
- [ ] У Codex и Claude включены встроенные подтверждения команд.
- [ ] Docker socket агенту не доступен.
- [ ] Существует резервная копия дистрибутива и отдельных проектов.

## Официальные источники

- [Microsoft: Install WSL](https://learn.microsoft.com/en-us/windows/wsl/install)
- [Microsoft: Basic commands for WSL](https://learn.microsoft.com/en-us/windows/wsl/basic-commands)
- [Microsoft: Advanced settings configuration in WSL](https://learn.microsoft.com/en-us/windows/wsl/wsl-config)
- [Microsoft: File permissions for WSL](https://learn.microsoft.com/en-us/windows/wsl/file-permissions)
- [Microsoft: WSL interop](https://learn.microsoft.com/en-us/windows/dev-environment/wsl-interop)
- [Microsoft: WSL networking](https://learn.microsoft.com/en-us/windows/wsl/networking)
- [OpenAI: Codex CLI getting started](https://help.openai.com/en/articles/11096431)
- [OpenAI: Codex CLI package and installer](https://www.npmjs.com/package/@openai/codex)
- [Anthropic: Claude Code quickstart](https://code.claude.com/docs/en/quickstart)
- [Anthropic: Claude Code setup](https://code.claude.com/docs/en/setup)
