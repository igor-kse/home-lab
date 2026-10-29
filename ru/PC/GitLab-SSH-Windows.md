# GitLab SSH: Windows

Команды выполнять в PowerShell своего Windows-пользователя. Используем **Windows OpenSSH Client**. Windows и WSL имеют разные home, SSH config и агенты; желательно создавать отдельные ключи для каждой среды.

## 1. Проверить клиент и создать ключи

```powershell
$gitSsh = "$env:WINDIR\System32\OpenSSH\ssh.exe"
& $gitSsh -V
New-Item -ItemType Directory -Path "$env:USERPROFILE\.ssh" -Force | Out-Null
```

Если клиента нет, установить **OpenSSH Client** через Windows Optional features. SSH Server для доступа к GitLab не нужен.

Если ключи уже есть — использовать их пути и пропустить генерацию. Не подтверждать перезапись существующего ключа. Для новых ключей задать passphrase:

```powershell
& "$env:WINDIR\System32\OpenSSH\ssh-keygen.exe" -t ed25519 -C "windows-home" -f "$env:USERPROFILE\.ssh\id_ed25519_gitlab_home"
```

```powershell
& "$env:WINDIR\System32\OpenSSH\ssh-keygen.exe" -t ed25519 -C "windows-work" -f "$env:USERPROFILE\.ssh\id_ed25519_gitlab_work"
```

Скопировать каждый публичный ключ и добавить в **соответствующий GitLab-аккаунт**: аватар → **Edit profile → Access → SSH keys → Add new key** (путь зависит от версии). Использование: Authentication или Authentication & Signing.

```powershell
Get-Content "$env:USERPROFILE\.ssh\id_ed25519_gitlab_home.pub" | Set-Clipboard
```

```powershell
Get-Content "$env:USERPROFILE\.ssh\id_ed25519_gitlab_work.pub" | Set-Clipboard
```

Выполнять по очереди: скопировать → добавить → следующий ключ. Приватные файлы без `.pub` не загружать и не помещать в репозитории. При переносе существующего ключа проверить NTFS-права: файл не должен быть доступен другим обычным пользователям.

## 2. Настроить выбор ключа

Открыть `%USERPROFILE%\.ssh\config` — файл **без расширения `.txt`**:

```powershell
notepad "$env:USERPROFILE\.ssh\config"
```

Добавить, не стирая существующие настройки. Рабочий хост заменить своим; домашний SSH-порт сверить с Clone URL:

```sshconfig
Host gitlab-home 192.168.100.220
    HostName 192.168.100.220
    Port 2424
    User git
    IdentityFile ~/.ssh/id_ed25519_gitlab_home
    IdentitiesOnly yes
    ForwardAgent no

Host gitlab-work gitlab.company.example
    HostName gitlab.company.example
    Port 22
    User git
    IdentityFile ~/.ssh/id_ed25519_gitlab_work
    IdentitiesOnly yes
    ForwardAgent no
```

`~` здесь — Windows home. `IdentityFile` — приватный ключ. Не добавлять общий IdentityFile в Host *: это может подмешать другой ключ. Для двух аккаунтов одного GitLab использовать разные alias с одинаковым HostName и разными IdentityFile.

## 3. Проверить и настроить Git

При первом подключении сверить fingerprint сервера с администратором или доверенной страницей GitLab. Ожидается приветствие с правильным username:

```powershell
& $gitSsh -T gitlab-home
```

```powershell
& $gitSsh -T gitlab-work
```

Git for Windows может использовать другой SSH-клиент. Явно выбрать тот, которым только что проверили подключение, **для конкретного репозитория**:

```powershell
$gitSshCommand = '"' + $gitSsh.Replace('\', '/') + '"'
git -c "core.sshCommand=$gitSshCommand" clone git@gitlab-home:group/project.git
cd project
git config --local core.sshCommand $gitSshCommand
```

В уже существующем репозитории:

```powershell
git config --local core.sshCommand $gitSshCommand
git remote -v
git remote set-url origin git@gitlab-work:group/project.git
git fetch origin
```

Подставить путь репозитория из Clone with SSH и фактическое имя remote вместо origin. URL с alias использует Port из config; HTTPS URL SSH-ключи не использует. Если `ssh -T` успешен, а Git нет, проверить `git config --show-origin --get core.sshCommand` и переменные `GIT_SSH_COMMAND`/`GIT_SSH`: они могут переопределять клиент.

Диагностика: `& $gitSsh -G gitlab-home` и `& $gitSsh -vT gitlab-home`. Без ssh-agent passphrase вводится при подключении. Для необязательного кеширования можно настроить службу Windows ssh-agent по документации Microsoft; Git Bash ssh-agent — отдельная среда.

Источники: [GitLab SSH](https://docs.gitlab.com/user/ssh/), [разные ключи](https://docs.gitlab.com/user/ssh_advanced/), [Windows OpenSSH keys](https://learn.microsoft.com/en-us/windows-server/administration/openssh/openssh_keymanagement). Для WSL: [Linux-инструкция](GitLab-SSH-Linux.md).
