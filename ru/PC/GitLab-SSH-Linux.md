# GitLab SSH: Linux / WSL

> Блоки PowerShell/Bash ниже также сохранены в папке `scripts-GitLab-SSH-Linux` рядом с документом; ссылка стоит перед каждым блоком. Это отдельные шаги инструкции, а не единый установщик: соблюдайте порядок, условия, пользователя и рабочий каталог, заменяйте указанные в тексте значения. Для сохранения переменных между шагами запускайте PowerShell-файлы через `. 'полный\путь\файл.ps1'`, Bash-файлы — через `source '/полный/путь/файл.sh'` в той же сессии соответствующей оболочки. Команды `exit`, подключения SSH и вход в WSL сохраняют исходное поведение; следующие шаги выполняйте в оболочке, указанной в тексте. Конфигурации, вывод команд и прочие блоки не являются скриптами. Архивные документы остаются архивными.

Цель: отдельный ключ для каждого GitLab, автоматически выбираемый по хосту. В homeLab выполнить **от engineer, без sudo**. Ключи и SSH-agent socket не передавать пользователю agent.

## 1. Создать ключи

Если ключи уже есть — использовать их пути и пропустить генерацию. Не перезаписывать существующие ключи. Для новой пары задать passphrase при запросе:

Файл скрипта: [GitLab-SSH-Linux.block-001.sh](scripts-GitLab-SSH-Linux/GitLab-SSH-Linux.block-001.sh).

```bash
mkdir -p ~/.ssh
chmod 700 ~/.ssh
ssh-keygen -t ed25519 -C "engineer-homeLab-home" -f ~/.ssh/id_ed25519_gitlab_home
```

Файл скрипта: [GitLab-SSH-Linux.block-002.sh](scripts-GitLab-SSH-Linux/GitLab-SSH-Linux.block-002.sh).

```bash
ssh-keygen -t ed25519 -C "engineer-homeLab-work" -f ~/.ssh/id_ed25519_gitlab_work
```

Вывести публичные ключи и добавить каждый **в соответствующий GitLab-аккаунт**: аватар → **Edit profile → Access → SSH keys → Add new key** (названия пунктов зависят от версии). Выбрать использование для Authentication или Authentication & Signing.

Файл скрипта: [GitLab-SSH-Linux.block-003.sh](scripts-GitLab-SSH-Linux/GitLab-SSH-Linux.block-003.sh).

```bash
cat ~/.ssh/id_ed25519_gitlab_home.pub
```

Файл скрипта: [GitLab-SSH-Linux.block-004.sh](scripts-GitLab-SSH-Linux/GitLab-SSH-Linux.block-004.sh).

```bash
cat ~/.ssh/id_ed25519_gitlab_work.pub
```

Файл без `.pub` — приватный, его не загружать в GitLab и не хранить в `/builds/workspace`.

## 2. Настроить выбор ключа

Добавить блоки в `~/.ssh/config`, сохранив существующие настройки. Рабочий хост `gitlab.company.example` заменить своим. Домашний адрес/SSH-порт сверить с Clone URL: здесь пример нашего GitLab `192.168.100.220:2424`, не HTTP-порт.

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

Файл скрипта: [GitLab-SSH-Linux.block-005.sh](scripts-GitLab-SSH-Linux/GitLab-SSH-Linux.block-005.sh).

```bash
chmod 600 ~/.ssh/config ~/.ssh/id_ed25519_gitlab_home ~/.ssh/id_ed25519_gitlab_work
```

`Host` сопоставляется с именем из Git URL; `HostName` — реальный адрес. `IdentityFile` указывает на приватный ключ. Не задавать общий `IdentityFile` в `Host *`: ключи могут суммироваться. Если два аккаунта на одном сервере, создать два разных alias, указать одинаковый HostName и использовать в Git только нужный alias.

## 3. Проверить и подключить репозиторий

При первом подключении сверить fingerprint сервера с администратором или доверенной страницей GitLab, затем подтвердить. Не отключать StrictHostKeyChecking.

Файл скрипта: [GitLab-SSH-Linux.block-006.sh](scripts-GitLab-SSH-Linux/GitLab-SSH-Linux.block-006.sh).

```bash
ssh -T gitlab-home
```

Файл скрипта: [GitLab-SSH-Linux.block-007.sh](scripts-GitLab-SSH-Linux/GitLab-SSH-Linux.block-007.sh).

```bash
ssh -T gitlab-work
```

Ожидается приветствие GitLab с правильным username; обычная SSH-shell не предоставляется. Права конкретного репозитория проверяются clone/fetch.

Файл скрипта: [GitLab-SSH-Linux.block-008.sh](scripts-GitLab-SSH-Linux/GitLab-SSH-Linux.block-008.sh).

```bash
git clone git@gitlab-home:group/project.git
```

В существующем репозитории сначала посмотреть имя remote (оно не обязательно origin), затем изменить нужный:

Файл скрипта: [GitLab-SSH-Linux.block-009.sh](scripts-GitLab-SSH-Linux/GitLab-SSH-Linux.block-009.sh).

```bash
git remote -v
git remote set-url origin git@gitlab-work:group/project.git
git fetch origin
```

`group/project.git` заменить путём из Clone with SSH. URL с alias использует Port из config. HTTPS URL этот SSH config не использует. Для диагностики: `ssh -G gitlab-home` (итоговые настройки), `ssh -vT gitlab-home` (какой ключ предлагается); не публиковать полный debug-лог без проверки.

При желании кешировать passphrase в текущей сессии:

Файл скрипта: [GitLab-SSH-Linux.block-010.sh](scripts-GitLab-SSH-Linux/GitLab-SSH-Linux.block-010.sh).

```bash
eval "$(ssh-agent -s)"
ssh-add ~/.ssh/id_ed25519_gitlab_home
ssh-add ~/.ssh/id_ed25519_gitlab_work
```

Без ssh-agent ключи тоже работают — passphrase будет запрашиваться при подключении. `git config user.name/user.email` задаёт автора коммитов, не SSH-аккаунт.

Источники: [GitLab SSH](https://docs.gitlab.com/user/ssh/), [разные ключи и alias](https://docs.gitlab.com/user/ssh_advanced/). Для Windows: [отдельная инструкция](GitLab-SSH-Windows.md).
