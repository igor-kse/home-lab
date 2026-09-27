# Forgejo: установка и первоначальная настройка

## 1. Цель и итоговая схема

Эта инструкция поднимает локальный Git-сервер на Fedora и подключает его к уже работающему инфраструктурному PostgreSQL:

```text
Рабочий компьютер
  |-- HTTP: http://192.168.100.220:3000
  `-- SSH:  ssh://git@192.168.100.220:2222
             |
             v
          Forgejo 15 LTS
             |
             v
          postgres-main:5432
          database: forgejo
          role: forgejo
```

Данные сохраняются на сервере вне контейнеров:

```text
/srv/forgejo/data       данные, конфигурация и Git-репозитории Forgejo
/srv/forgejo/compose.yaml
/srv/forgejo/.env       локальные параметры и пароль базы данных
```

PostgreSQL-кластер и база `forgejo` создаются заранее по отдельной инструкции [postgres-main: главный PostgreSQL-сервер инфраструктуры](../0-server-initial/Postgres-main.md). Данные базы находятся в `/srv/postgres-main/data` и обслуживаются независимо от контейнера Forgejo.

Сводная таблица host- и container-портов: [реестр инфраструктурных портов](../../Ports.md).

На первом этапе Forgejo доступен только в домашней локальной сети по IP-адресу. Публикация в интернет, Caddy, домен и HTTPS в эту инструкцию намеренно не входят.

> На этом этапе используется обычный HTTP: логин, пароль и TOTP-настройка не защищены TLS на сетевом участке. Выполнять настройку только в доверенной домашней сети, не в гостевой/общественной Wi-Fi-сети. Не публиковать порт `3000` в интернет. После первичной проверки следующим сетевым этапом должен стать Caddy с HTTPS либо доступ только через доверенный VPN.

Используется Forgejo `15` LTS. Эта ветка поддерживается до **15 июля 2027 года**. Тег образа `:15` получает новые patch-релизы ветки 15, но не переводит установку автоматически на следующую major-версию.

> Если прямо не указано обратное, команды в разделах 2–9 выполняются на Fedora-сервере через SSH. Команды в разделах 10–11 выполняются на рабочем компьютере.

---

## 2. Контрольная точка перед установкой

### 2.1. Проверить время, диск и уже занятые порты

```bash
hostnamectl
```

```bash
timedatectl
```

```bash
df -h / /srv
```

```bash
sudo ss -lntp | grep -E ':(3000|2222)\b' || true
```

Ожидаемый результат:

- часовой пояс — `Asia/Tbilisi`;
- на `/srv` достаточно свободного места;
- порты `3000` и `2222` не заняты.

Если проверка портов показала процесс на одном из них, остановиться и не продолжать до выяснения причины.

### 2.2. Узнать локальный IPv4-адрес сервера

```bash
ip -br -4 addr
```

Для текущего сервера используется LAN-адрес `192.168.100.220`. Не использовать `127.0.0.1`, адрес Docker-сети или временный VPN-адрес.

Желательно заранее закрепить этот адрес за ноутбуком в DHCP-настройках роутера. Иначе после смены IP ссылки Forgejo и SSH clone URL станут неправильными.

Далее в примерах:

```text
192.168.100.220 = фактический локальный IP сервера
```

---

## 3. Проверить обязательные Docker и postgres-main prerequisites

До установки Forgejo должна быть полностью выполнена отдельная инструкция [Docker Engine: установка и проверка](../0-server-initial/Docker.md).

На Fedora-сервере проверить результат:

```bash
sudo docker version
```

```bash
sudo docker compose version
```

```bash
sudo systemctl is-enabled docker
```

```bash
sudo systemctl is-active docker
```

Ожидается:

- `docker version` показывает секции Client и Server;
- доступна команда `docker compose` без дефиса;
- Docker — `enabled` и `active`;
- тест `hello-world` и проверка после reboot уже выполнены по отдельной инструкции.

Если хотя бы одна проверка неуспешна, сначала вернуться к `Docker.md`. Если всё успешно, перейти к разделу 4.

До установки Forgejo также должна быть полностью выполнена инструкция [postgres-main](../0-server-initial/Postgres-main.md), включая создание отдельной роли `forgejo`, базы `forgejo` и проверку подключения из сети `infrastructure`.

Проверить PostgreSQL:

```bash
cd /srv/postgres-main
```

```bash
sudo docker compose ps
```

```bash
sudo docker compose exec postgres-main pg_isready -U postgres -d postgres
```

```bash
sudo docker network inspect infrastructure >/dev/null && echo infrastructure-network-ok
```

```bash
sudo docker compose exec postgres-main psql -U postgres -d postgres -c '\du forgejo'
```

```bash
sudo docker compose exec postgres-main psql -U postgres -d postgres -c '\l+ forgejo'
```

Ожидается:

- `postgres-main` — `Up ... (healthy)`;
- PostgreSQL принимает подключения;
- Docker-сеть `infrastructure` существует;
- роль `forgejo` существует и не является superuser;
- база `forgejo` существует, её владелец — `forgejo`.

Если эта проверка неуспешна, вернуться к `Postgres-main.md` и не запускать Forgejo.

---

## 4. Создать каталоги Forgejo

```bash
sudo mkdir -p /srv/forgejo/data
```

Официальный образ Forgejo будет писать данные от UID/GID `1000:1000`:

```bash
sudo chown -R 1000:1000 /srv/forgejo/data
```

```bash
sudo chmod 750 /srv/forgejo/data
```

Проверить:

```bash
sudo ls -ld /srv/forgejo /srv/forgejo/data
```

---

## 5. Создать локальные параметры

### 5.1. Подготовить пароль роли PostgreSQL

Использовать пароль отдельной роли `forgejo`, который был создан в разделе 8 инструкции [Postgres-main.md](../0-server-initial/Postgres-main.md). Не использовать административный пароль роли `postgres`.

Если пароль роли `forgejo` утрачен, не угадывать и не создавать вторую роль. Через административный `psql` выполнить `\password forgejo`, задать новый пароль, сохранить его в менеджере паролей и использовать далее.

### 5.2. Создать `/srv/forgejo/.env`

```bash
sudoedit /srv/forgejo/.env
```

Вставить, заменив IP и пароль:

```dotenv
FORGEJO_HOST=192.168.100.220
FORGEJO_DB_PASSWORD=ВСТАВИТЬ_СГЕНЕРИРОВАННЫЙ_ПАРОЛЬ
TZ=Asia/Tbilisi
```

Правила:

- не добавлять пробелы вокруг `=`;
- не использовать здесь пароль будущего администратора Forgejo;
- не публиковать этот файл в Git;
- `FORGEJO_HOST` должен совпадать с текущим LAN IP сервера.

Закрыть доступ к файлу:

```bash
sudo chmod 600 /srv/forgejo/.env
```

Проверить права, не выводя пароль в терминал:

```bash
sudo stat -c '%a %U:%G %n' /srv/forgejo/.env
```

Ожидается режим `600`.

---

## 6. Создать Docker Compose-конфигурацию

```bash
sudoedit /srv/forgejo/compose.yaml
```

Вставить файл целиком:

```yaml
name: forgejo

services:
  forgejo:
    image: codeberg.org/forgejo/forgejo:15
    container_name: forgejo
    restart: unless-stopped
    environment:
      USER_UID: "1000"
      USER_GID: "1000"
      TZ: ${TZ:-Asia/Tbilisi}

      FORGEJO__database__DB_TYPE: postgres
      FORGEJO__database__HOST: postgres-main:5432
      FORGEJO__database__NAME: forgejo
      FORGEJO__database__USER: forgejo
      FORGEJO__database__PASSWD: ${FORGEJO_DB_PASSWORD:?set FORGEJO_DB_PASSWORD in .env}
      FORGEJO__database__SSL_MODE: disable

      FORGEJO__server__DOMAIN: ${FORGEJO_HOST}
      FORGEJO__server__ROOT_URL: http://${FORGEJO_HOST}:3000/
      FORGEJO__server__SSH_DOMAIN: ${FORGEJO_HOST}
      FORGEJO__server__SSH_PORT: "2222"

      FORGEJO__service__DISABLE_REGISTRATION: "true"
      FORGEJO__service__REQUIRE_SIGNIN_VIEW: "true"
      FORGEJO__service__DEFAULT_KEEP_EMAIL_PRIVATE: "true"
      FORGEJO__repository__DEFAULT_PRIVATE: private
    volumes:
      - /srv/forgejo/data:/data:Z
      - /etc/localtime:/etc/localtime:ro
    ports:
      - "${FORGEJO_HOST}:3000:3000"
      - "${FORGEJO_HOST}:2222:22"
    networks:
      - forgejo
      - infrastructure

networks:
  forgejo:
    name: forgejo
  infrastructure:
    external: true
    name: infrastructure
```

Почему здесь `SSL_MODE: disable`: независимо от отдельной LAN-публикации PostgreSQL как `LAN_IP:15432`, Forgejo подключается к `postgres-main:5432` на той же машине внутри закрытой Docker-сети `infrastructure`. Это соединение не проходит через LAN-порт. При переносе PostgreSQL на другой сервер нужно включить TLS и проверку сертификата.

Ограничить доступ к конфигурации:

```bash
sudo chmod 600 /srv/forgejo/compose.yaml
```

### 6.1. Проверить синтаксис и подстановку параметров

```bash
cd /srv/forgejo
```

```bash
sudo docker compose config --quiet
```

Успех — команда завершается без вывода и без ошибки.

> Не выполнять `sudo docker compose config` без `--quiet`: полный вывод содержит пароль базы данных после подстановки `.env`.

### 6.2. Проверить, что указанный IP действительно принадлежит серверу

```bash
sudo awk -F= '$1 == "FORGEJO_HOST" {print $2}' /srv/forgejo/.env | xargs -I{} ip -4 addr show to {}/32
```

Команда должна показать сетевой интерфейс. Пустой результат означает неправильный IP в `.env`.

---

## 7. Запустить Forgejo

### 7.1. Скачать образы

```bash
cd /srv/forgejo
```

```bash
sudo docker compose pull
```

### 7.2. Запустить контейнеры

```bash
sudo docker compose up -d
```

### 7.3. Проверить состояние

```bash
sudo docker compose ps
```

Через 20–60 секунд ожидается:

- `forgejo` — `Up`;
- опубликованы `${FORGEJO_HOST}:3000->3000` и `${FORGEJO_HOST}:2222->22`.

Посмотреть последние журналы без режима постоянного ожидания:

```bash
sudo docker compose logs --tail=100 forgejo
```

В журналах не должно быть повторяющихся `permission denied`, `connection refused`, `password authentication failed` или циклических перезапусков.

Проверить версию Forgejo:

```bash
sudo docker compose exec forgejo forgejo --version
```

Ожидается версия `15.x.x`.

### 7.4. Проверить HTTP на самом сервере

```bash
FORGEJO_HOST=$(sudo sed -n 's/^FORGEJO_HOST=//p' /srv/forgejo/.env)
```

```bash
curl -sS -o /dev/null -w 'HTTP %{http_code}\n' "http://${FORGEJO_HOST}:3000/"
```

Допустимый результат — HTTP `200`, `302` или `303`. Проверка выполняет обычный `GET`: Forgejo может отвечать `405 Method Not Allowed` на метод `HEAD`, который использует `curl -I`, даже когда сервис полностью доступен.

### 7.5. Проверить подключение к postgres-main

```bash
sudo docker run --rm --network infrastructure postgres:17 pg_isready -h postgres-main -p 5432
```

Ожидается `accepting connections`.

Проверить аутентификацию роли `forgejo` и созданные таблицы:

```bash
sudo docker run --rm -it --network infrastructure postgres:17 psql -h postgres-main -U forgejo -d forgejo -c '\dt'
```

Ввести пароль роли `forgejo` по запросу. До завершения веб-установки список может быть пустым. После раздела 9 команда должна показать таблицы Forgejo.

---

## 8. Проверить доступ из локальной сети

На рабочем компьютере открыть:

```text
http://192.168.100.220:3000
```

Заменить IP на значение `FORGEJO_HOST`.

Если страница открылась, перейти к разделу 9.

Если на сервере `curl` успешен, но с рабочего компьютера страница не открывается:

### 8.1. Проверить сетевую доступность с рабочего компьютера

Windows PowerShell:

```powershell
Test-NetConnection 192.168.100.220 -Port 3000
```

Ожидается `TcpTestSucceeded : True`.

### 8.2. Проверить firewalld на сервере

```bash
sudo firewall-cmd --get-active-zones
```

```bash
sudo firewall-cmd --list-all
```

Если порты блокируются, добавить их в активную зону домашнего сетевого интерфейса. В примере зона называется `FedoraWorkstation`; использовать фактическое имя из предыдущей команды:

```bash
sudo firewall-cmd --permanent --zone=FedoraWorkstation --add-port=3000/tcp
```

```bash
sudo firewall-cmd --permanent --zone=FedoraWorkstation --add-port=2222/tcp
```

```bash
sudo firewall-cmd --reload
```

```bash
sudo firewall-cmd --zone=FedoraWorkstation --list-ports
```

Не настраивать port forwarding на домашнем роутере. Эти порты не должны быть доступны из интернета.

> Docker управляет собственными сетевыми правилами. Основное ограничение в этой конфигурации — публикация портов только на конкретном LAN IP из `FORGEJO_HOST`, а не на всех интерфейсах `0.0.0.0`.

---

## 9. Завершить первоначальную настройку в браузере

При первом открытии Forgejo покажет страницу первоначальной установки.

### 9.1. Настройки базы данных

Поля должны быть уже заполнены из Docker Compose. Проверить:

```text
Database Type: PostgreSQL
Host:          postgres-main:5432
Username:      forgejo
Database Name: forgejo
SSL:           Disable
```

Пароль базы данных не менять в браузере. Если какое-либо поле не совпадает, остановиться и проверить `/srv/forgejo/compose.yaml` и `.env`.

### 9.2. Общие настройки

Проверить:

```text
Site Title:                Forgejo
Repository Root Path:      оставить значение по умолчанию
Git LFS Root Path:         оставить значение по умолчанию
Run As Username:           git
Server Domain:             192.168.100.220
SSH Server Port:           2222
Forgejo HTTP Listen Port:  3000
Forgejo Base URL:          http://192.168.100.220:3000/
Log Path:                  оставить значение по умолчанию
```

IP заменить на фактический.

### 9.3. Создать первого администратора

Раскрыть раздел **Administrator Account Settings** и заполнить:

```text
Administrator Username:  ikopyshev
Password:                отдельный длинный уникальный пароль
Confirm Password:        тот же пароль
Email Address:           реальный адрес владельца
```

Пароль администратора не должен совпадать с паролем PostgreSQL из `.env`.

Нажать **Install Forgejo** и дождаться открытия панели пользователя. Первый созданный пользователь становится администратором.

### 9.4. Убедиться, что регистрация закрыта

В Forgejo 15 открыть:

```text
Site Administration -> Configuration -> Summary
```

На странице Summary найти секцию `service` и проверить:

```text
DISABLE_REGISTRATION = true
REQUIRE_SIGNIN_VIEW = true
```

Страница `Configuration -> Settings` содержит другой, небольшой набор редактируемых UI-настроек; нужных параметров там нет.

Дополнительно выполнить надёжную проверку фактически записанного `app.ini` на сервере:

```bash
cd /srv/forgejo
```

```bash
sudo docker compose exec forgejo grep -E '^(DISABLE_REGISTRATION|REQUIRE_SIGNIN_VIEW)[[:space:]]*=' /data/gitea/conf/app.ini
```

Ожидается:

```text
DISABLE_REGISTRATION = true
REQUIRE_SIGNIN_VIEW = true
```

Эти значения задаются переменными окружения в `/srv/forgejo/compose.yaml`, поэтому изменять их через web-интерфейс не требуется.

Создавать будущих пользователей следует через:

```text
Site Administration -> User Accounts -> Create User Account
```

### 9.5. Опционально включить 2FA администратора

Для текущего этапа, когда Forgejo доступен только в доверенной домашней сети, 2FA не является обязательным. Достаточно уникального длинного пароля администратора, закрытой регистрации и отсутствия проброса портов на роутере.

2FA рекомендуется включить уже сейчас для дополнительной защиты учётной записи и **обязательно включить до появления внешнего доступа** — через публичный домен, VPS, туннель или недоверенную сеть.

Открыть:

```text
Settings -> Security -> Two-Factor Authentication
```

При включении добавить TOTP в приложение-аутентификатор и сохранить recovery codes в менеджере паролей. Не хранить единственную копию recovery codes на этом сервере.

Пока используется обычный HTTP, настройку TOTP выполнять только в доверенной LAN: 2FA не шифрует соединение и не заменяет будущий HTTPS/VPN.

### 9.6. Повторно проверить базу

На сервере:

```bash
sudo docker run --rm -it --network infrastructure postgres:17 psql -h postgres-main -U forgejo -d forgejo -c '\dt'
```

Ввести пароль роли `forgejo`. Теперь должен появиться длинный список таблиц.

---

## 10. Добавить SSH-ключ рабочего компьютера

Парольный вход через Git-over-SSH не используется. Forgejo принимает SSH-ключ, привязанный к пользователю.

### 10.1. Проверить существующие ключи

На рабочем компьютере.

Windows PowerShell:

```powershell
Get-ChildItem $env:USERPROFILE\.ssh\*.pub
```

Linux/macOS:

```bash
ls -la ~/.ssh/*.pub
```

Существующий ключ технически можно использовать и для Forgejo. Но если `id_ed25519` уже применяется для GitHub, серверов или других целей, рекомендуется не перезаписывать его и создать отдельный ключ с явным именем.

Windows PowerShell:

```powershell
ssh-keygen -t ed25519 -a 100 -C "forgejo-workstation" -f "$env:USERPROFILE\.ssh\id_ed25519_forgejo"
```

Linux/macOS:

```bash
ssh-keygen -t ed25519 -a 100 -C "forgejo-workstation" -f ~/.ssh/id_ed25519_forgejo
```

Если файл уже существует, не подтверждать его перезапись до выяснения назначения. Установить passphrase на новый приватный ключ.

### 10.2. Скопировать публичный ключ

Windows PowerShell:

```powershell
Get-Content "$env:USERPROFILE\.ssh\id_ed25519_forgejo.pub"
```

Linux/macOS:

```bash
cat ~/.ssh/id_ed25519_forgejo.pub
```

В Forgejo открыть:

```text
Settings -> SSH / GPG Keys -> Add Key
```

Указать понятное имя компьютера и вставить одну полную строку публичного ключа.

Копировать можно только файл с расширением `.pub`. Содержимое приватного файла `id_ed25519_forgejo` никому не отправлять и в Forgejo не вставлять.

### 10.3. Настроить выбор ключа для IP Forgejo

Forgejo показывает полный стандартный SSH URI, потому что Git-over-SSH работает на нестандартном порте `2222`:

```text
ssh://git@192.168.100.220:2222/OWNER/REPOSITORY.git
```

Чтобы URL из web-интерфейса можно было копировать без изменений, настроить выбор отдельного ключа по сочетанию IP `192.168.100.220` и SSH-пользователя `git`. Административное подключение `engineer@192.168.100.220:22` под это правило не попадёт.

На Windows сначала создать файл с точным именем `config` без расширения, если его ещё нет:

```powershell
$sshConfig = "$env:USERPROFILE\.ssh\config"
```

```powershell
if (-not (Test-Path $sshConfig)) { New-Item -ItemType File -Path $sshConfig | Out-Null }
```

Затем открыть уже созданный файл:

```powershell
notepad $sshConfig
```

> Если открыть в Notepad несуществующий путь и затем сохранить его как обычный текстовый документ, Windows может создать `config.txt`. OpenSSH такой файл не использует.

На Linux/macOS используется файл `~/.ssh/config`.

Добавить этот блок ближе к началу файла, до общих правил `Host *`, если они существуют:

```sshconfig
Match host 192.168.100.220 user git
    IdentityFile ~/.ssh/id_ed25519_forgejo
    IdentitiesOnly yes

Match all
```

`Match all` завершает условный блок. Не заменять эту конструкцию простым `Host 192.168.100.220` с `IdentitiesOnly yes`: такое правило также затронет административный SSH под пользователем `engineer`.

На Windows проверить точное имя файла:

```powershell
Get-ChildItem "$env:USERPROFILE\.ssh\config*" | Select-Object Name, FullName
```

Должен существовать `config`, не `config.txt`. Если ранее был создан `config.txt`, а `config` отсутствует:

```powershell
Rename-Item "$env:USERPROFILE\.ssh\config.txt" "config"
```

Проверить конфигурацию именно для Forgejo-подключения:

```powershell
ssh -G -p 2222 git@192.168.100.220 | Select-String '^(hostname|user|port|identityfile|identitiesonly) '
```

В выводе должны быть `hostname 192.168.100.220`, `user git`, `port 2222`, `identityfile ~/.ssh/id_ed25519_forgejo` и `identitiesonly yes`.

### 10.4. Проверить SSH

На рабочем компьютере:

```bash
ssh -T -p 2222 git@192.168.100.220
```

При первом подключении проверить предложенный fingerprint и подтвердить добавление хоста. Успешный ответ Forgejo сообщает, что аутентификация выполнена, но shell-доступ не предоставляется. Это ожидаемо. Пользователь для Git-over-SSH всегда `git`; имя владельца репозитория идёт в пути репозитория.

Административное подключение остаётся прежним и использует другой ключ/порт:

```bash
ssh engineer@192.168.100.220
```

### 10.5. Один раз настроить Git for Windows

Чтобы Git во всех текущих и будущих репозиториях использовал тот же Windows OpenSSH и файл `%USERPROFILE%\.ssh\config`, выполнить один раз в PowerShell:

```powershell
$sshPath = (Get-Command ssh).Source.Replace('\', '/')
```

```powershell
git config --global core.sshCommand $sshPath
```

Проверить постоянную глобальную настройку:

```powershell
git config --global --get core.sshCommand
```

После этого SSH URL из Forgejo вида `ssh://git@192.168.100.220:2222/OWNER/REPOSITORY.git` должен работать в любом локальном Git-репозитории без alias и без дополнительных `core.sshCommand` в `.git/config`.

---

## 11. Подключить и проверить репозиторий homelab-platform

### 11.1. Создать репозиторий в веб-интерфейсе

В Forgejo нажать **+ -> New Repository**:

```text
Owner:       ikopyshev
Name:        homelab-platform
Visibility:  Private
Initialize:  не добавлять README, .gitignore или License
```

Нажать **Create Repository**.

### 11.2. Подключить существующий локальный репозиторий

В Windows PowerShell перейти в существующий рабочий репозиторий:

```powershell
Set-Location "E:\workspace\Laptop as a server"
```

Проверить корень, текущую ветку и состояние:

```powershell
git rev-parse --show-toplevel
```

```powershell
git branch --show-current
```

```powershell
git status --short --branch
```

Для текущего репозитория ожидается ветка `master`. Перед первым push убедиться, что нужные изменения закоммичены; незакоммиченные файлы Git не отправит.

Проверить существующие remote:

```powershell
git remote -v
```

Если remote `forgejo` ещё отсутствует, добавить:

```powershell
git remote add forgejo ssh://git@192.168.100.220:2222/ikopyshev/homelab-platform.git
```

Если `forgejo` уже существует, привести URL к правильному значению:

```powershell
git remote set-url forgejo ssh://git@192.168.100.220:2222/ikopyshev/homelab-platform.git
```

Использовать URI из Forgejo целиком. В формате с префиксом `ssh://` после hostname обязательно указывается числовой порт `:2222`, а путь владельца начинается после `/`. Не смешивать его с scp-подобной формой `git@host:owner/repository.git`.

Проверить remote и доступ:

```powershell
git remote -v
```

```powershell
git remote show forgejo
```

Отправить текущую ветку `master` и назначить upstream:

```powershell
git push -u forgejo master
```

Обновить страницу `homelab-platform` в браузере. Должны появиться файлы, ветка `master` и существующая история коммитов.

### 11.3. Проверить обратное клонирование

Перейти в другую временную папку и скопировать SSH URL из Forgejo без изменений:

```bash
git clone ssh://git@192.168.100.220:2222/ikopyshev/homelab-platform.git homelab-platform-clone-check
```

```bash
git -C homelab-platform-clone-check log --oneline --decorate -n 3
```

Ожидаются последние коммиты ветки `master`.

Каталог `homelab-platform-clone-check` — только отдельная проверочная копия. Основным рабочим каталогом остаётся `E:\workspace\Laptop as a server`.

---

## 12. Проверить автозапуск после перезагрузки

Перед перезагрузкой убедиться, что нет незавершённых системных операций:

```bash
systemctl --failed
```

Перезагрузить сервер:

```bash
sudo reboot
```

После восстановления SSH-соединения:

```bash
sudo systemctl status docker --no-pager
```

```bash
cd /srv/forgejo && sudo docker compose ps
```

```bash
FORGEJO_HOST=$(sudo sed -n 's/^FORGEJO_HOST=//p' /srv/forgejo/.env)
```

```bash
curl -sS -o /dev/null -w 'HTTP %{http_code}\n' "http://${FORGEJO_HOST}:3000/"
```

С рабочего компьютера снова открыть Forgejo и выполнить:

```powershell
git -C "E:\workspace\Laptop as a server" fetch forgejo
```

Ожидаемый результат: Docker, `postgres-main` и Forgejo запустились автоматически, веб-интерфейс доступен, Git fetch проходит.

---

## 13. Повседневные диагностические команды

Выполнять из `/srv/forgejo`:

```bash
cd /srv/forgejo
```

Состояние:

```bash
sudo docker compose ps
```

Последние журналы:

```bash
sudo docker compose logs --tail=100 forgejo
```

Следить за журналом в реальном времени; выход — `Ctrl+C`:

```bash
sudo docker compose logs -f forgejo
```

Перезапустить только Forgejo:

```bash
sudo docker compose restart forgejo
```

Остановить весь стек без удаления данных:

```bash
sudo docker compose stop
```

Запустить снова:

```bash
sudo docker compose start
```

Проверить использование диска:

```bash
sudo du -sh /srv/forgejo/data
```

Не выполнять `docker compose down -v` и не удалять `/srv/forgejo/data`, если нет проверенного бэкапа и явного намерения уничтожить установку. Данные PostgreSQL обслуживаются отдельно в `/srv/postgres-main`; команды остановки Forgejo не должны останавливать или удалять `postgres-main`.

---

## 14. Обновление внутри Forgejo 15 LTS

Обновлять только после создания и проверки бэкапа. Переход на Forgejo 16 или другую major-версию — отдельная операция с изучением upgrade guide.

Для patch-обновления ветки 15:

```bash
cd /srv/forgejo
```

```bash
sudo docker compose pull forgejo
```

```bash
sudo docker compose up -d
```

```bash
sudo docker compose ps
```

```bash
sudo docker compose logs --tail=100 forgejo
```

```bash
sudo docker compose exec forgejo forgejo --version
```

Эти команды обновляют только Forgejo и не затрагивают `postgres-main`. PostgreSQL обновляется отдельно по разделу 13 инструкции [Postgres-main.md](../0-server-initial/Postgres-main.md). Смена major-версии PostgreSQL требует отдельного dump/restore или `pg_upgrade`.

---

## 15. Что прислать после выполнения

Секреты и содержимое `.env` не присылать. Достаточно вернуть:

```text
1. Fedora version:
2. LAN IP сервера:
3. Вывод: sudo docker compose ps
4. Вывод: sudo docker compose exec forgejo forgejo --version
5. Результат HTTP-проверки: код 200/302/303 или ошибка
6. Результат: ssh -T -p 2222 git@192.168.100.220
7. Push ветки master в ikopyshev/homelab-platform через remote forgejo: успешно / ошибка
8. Проверка после reboot: успешно / ошибка
9. Если были ошибки Forgejo: sudo docker compose logs --tail=100 forgejo
10. Если были ошибки БД: cd /srv/postgres-main && sudo docker compose logs --tail=100 postgres-main
```

Перед отправкой журнала просмотреть его и скрыть токены, адреса электронной почты и другие чувствительные данные, если они встретились.

После успешной контрольной точки следующими отдельными задачами будут:

1. резервное копирование и тест восстановления Forgejo + PostgreSQL;
2. Caddy и локальное имя вместо `IP:3000`;
3. правила обновления и регламент администрирования;
4. при необходимости — безопасный доступ через VPN/VPS, без прямого проброса Forgejo с домашнего роутера.

---

## 16. Официальные источники

- [Forgejo: Installation with Docker](https://forgejo.org/docs/latest/admin/installation/docker/)
- [Forgejo: Database Preparation](https://forgejo.org/docs/latest/admin/installation/database-preparation/)
- [Forgejo: Configuration Cheat Sheet](https://forgejo.org/docs/latest/admin/config-cheat-sheet/)
- [Forgejo: Upgrade Guide](https://forgejo.org/docs/latest/admin/upgrade/)
- [Forgejo: Release Schedule](https://forgejo.org/docs/latest/admin/release-schedule/)

Инструкция проверена по официальной документации, актуальной на **3 августа 2026 года**.

---

## 17. Удаление существующего окружения Forgejo

Этот раздел выполнять только после успешного запуска GitLab и проверки, что нужные репозитории доступны локально или уже перенесены. Операция необратимо удаляет серверные репозитории Forgejo, настройки, пользователей, issues и базу данных.

### 17.1. Проверить точные цели удаления

```bash
sudo test -f /srv/forgejo/compose.yaml && echo forgejo-compose-found
```

```bash
sudo docker compose -f /srv/forgejo/compose.yaml ps -a
```

```bash
sudo du -sh /srv/forgejo /srv/forgejo/data
```

```bash
sudo docker inspect forgejo --format '{{.Name}} {{range .Mounts}}{{.Source}} -> {{.Destination}} {{end}}'
```

Ожидается:

- Compose-файл находится именно в `/srv/forgejo`;
- контейнер называется `forgejo`;
- постоянные данные смонтированы из `/srv/forgejo/data` в `/data`.

Если пути отличаются, не продолжать: сначала найти фактические Compose-файл и каталог данных. Не подставлять в команды удаления переменные, glob-паттерны или вычисленные пути.

При необходимости перед удалением сделать последний backup. Если серверная копия кода и данных Forgejo точно не нужна, этот шаг можно пропустить.

### 17.2. Остановить и удалить контейнер Forgejo

```bash
cd /srv/forgejo
```

```bash
sudo docker compose down --remove-orphans
```

Проверить, что контейнера больше нет:

```bash
sudo docker ps -a --filter name='^/forgejo$'
```

Команда не должна выводить контейнер `forgejo`. Внешняя Docker-сеть `infrastructure` и контейнер `postgres-main` при этом сохраняются.

### 17.3. Удалить каталог Forgejo

Ещё раз проверить буквальный путь:

```bash
sudo readlink -f /srv/forgejo
```

```bash
sudo test "$(sudo readlink -f /srv/forgejo)" = /srv/forgejo && echo target-ok
```

Продолжать только при выводе:

```text
/srv/forgejo
target-ok
```

Удалить конфигурацию, `.env` и серверные репозитории:

```bash
sudo rm -rf --one-file-system /srv/forgejo
```

```bash
sudo test ! -e /srv/forgejo && echo forgejo-directory-removed
```

После этой команды файлы из `/srv/forgejo` штатно восстановить нельзя.

### 17.4. Удалить базу и роль Forgejo из postgres-main

Сначала убедиться, что удаляются именно база `forgejo` и роль `forgejo`:

```bash
sudo docker compose -f /srv/postgres-main/compose.yaml exec -T postgres-main \
  psql -U postgres -d postgres -c "SELECT datname FROM pg_database WHERE datname = 'forgejo';"
```

```bash

sudo docker compose -f /srv/postgres-main/compose.yaml exec -T postgres-main \
  psql -U postgres -d postgres -c "SELECT rolname FROM pg_roles WHERE rolname = 'forgejo';"
```

Завершить оставшиеся подключения Forgejo:

```bash
sudo docker compose -f /srv/postgres-main/compose.yaml exec -T postgres-main \
  psql -v ON_ERROR_STOP=1 -U postgres -d postgres \
  -c "SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE datname = 'forgejo' AND pid <> pg_backend_pid();"
```

Удалить базу, затем роль:

```bash
sudo docker compose -f /srv/postgres-main/compose.yaml exec -T postgres-main \
  psql -v ON_ERROR_STOP=1 -U postgres -d postgres -c 'DROP DATABASE IF EXISTS forgejo;'
```

```bash

sudo docker compose -f /srv/postgres-main/compose.yaml exec -T postgres-main \
  psql -v ON_ERROR_STOP=1 -U postgres -d postgres -c 'DROP ROLE IF EXISTS forgejo;'
```

Не удалять каталог `/srv/postgres-main`, volume PostgreSQL, контейнер `postgres-main` или сеть `infrastructure`: они используются другими сервисами.

Проверить результат:

```bash
sudo docker compose -f /srv/postgres-main/compose.yaml exec -T postgres-main \
  psql -U postgres -d postgres \
  -c "SELECT datname FROM pg_database WHERE datname = 'forgejo'; SELECT rolname FROM pg_roles WHERE rolname = 'forgejo';"
```

Оба запроса должны вернуть `0 rows`.

### 17.5. Закрыть старые LAN-порты

Проверить активную firewalld zone:

```bash
sudo firewall-cmd --get-active-zones
```

Если используется `FedoraWorkstation`:

```bash
sudo firewall-cmd --permanent --zone=FedoraWorkstation --remove-port=3000/tcp
```

```bash
sudo firewall-cmd --permanent --zone=FedoraWorkstation --remove-port=2222/tcp
```

```bash
sudo firewall-cmd --reload
```

```bash
sudo firewall-cmd --zone=FedoraWorkstation --list-ports
```

Если LAN-интерфейс относится к другой zone, заменить имя zone на фактическое.

Проверить, что старые порты больше не слушаются:

```bash
sudo ss -lntp | grep -E ':(3000|2222)[[:space:]]' || echo forgejo-ports-closed
```

### 17.6. Опционально удалить неиспользуемый образ

Посмотреть, остался ли образ Forgejo:

```bash
sudo docker image ls codeberg.org/forgejo/forgejo
```

Если он больше не используется ни одним контейнером:

```bash
sudo docker image rm codeberg.org/forgejo/forgejo:15
```

Это освобождает только место образа и не затрагивает GitLab.

### 17.7. Очистить рабочий компьютер и документацию

На Windows удалить устаревший SSH host key:

```powershell
ssh-keygen -R "[192.168.100.220]:2222"
```

Из `%USERPROFILE%\.ssh\config` удалить только правило для Forgejo и `id_ed25519_forgejo`. Сам private key удалять лишь после проверки, что он не применяется где-либо ещё.

В локальных репозиториях проверить remotes:

```powershell
git remote -v
```

Удалить или заменить только remote, ведущий на `192.168.100.220:2222`:

```powershell
git remote remove forgejo
```

В [реестре портов](../../Ports.md) удалить назначения Forgejo `3000` и `2222` либо пометить их освобождёнными. Ссылки на Forgejo в Jenkins и старой CI/CD-инструкции сохранять до завершения перехода на GitLab Runner только как историческую документацию, а не как действующую конфигурацию.

### 17.8. Финальная проверка

```bash
sudo test ! -e /srv/forgejo && echo directory-ok
```

```bash
sudo docker ps -a --filter name='^/forgejo$'
```

```bash
sudo docker network inspect infrastructure >/dev/null && echo infrastructure-network-ok
```

```bash
sudo docker compose -f /srv/postgres-main/compose.yaml ps
```

Ожидается:

- `/srv/forgejo` отсутствует;
- контейнер Forgejo отсутствует;
- база и роль `forgejo` отсутствуют;
- порты `3000` и `2222` закрыты;
- `postgres-main` продолжает работать;
- сеть `infrastructure` продолжает существовать;
- GitLab доступен независимо от удалённого окружения Forgejo.
