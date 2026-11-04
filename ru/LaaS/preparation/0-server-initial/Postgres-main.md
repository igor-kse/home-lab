# postgres-main: главный PostgreSQL-сервер инфраструктуры

> Блоки PowerShell/Bash ниже также сохранены в папке `scripts-Postgres-main` рядом с документом; ссылка стоит перед каждым блоком. Это отдельные шаги инструкции, а не единый установщик: соблюдайте порядок, условия, пользователя и рабочий каталог, заменяйте указанные в тексте значения. Для сохранения переменных между шагами запускайте PowerShell-файлы через `. 'полный\путь\файл.ps1'`, Bash-файлы — через `source '/полный/путь/файл.sh'` в той же сессии соответствующей оболочки. Команды `exit`, подключения SSH и вход в WSL сохраняют исходное поведение; следующие шаги выполняйте в оболочке, указанной в тексте. Конфигурации, вывод команд и прочие блоки не являются скриптами. Архивные документы остаются архивными.

## 1. Назначение и итоговая схема

Эта инструкция поднимает один PostgreSQL-сервер для инфраструктурных приложений на Fedora:

```text
Docker network: infrastructure
  |
  +-- postgres-main:5432
  |     +-- database: forgejo / role: forgejo
  |     +-- database: <future-service> / role: <future-service>
  |     `-- database: ...
  |
  +-- Forgejo
  +-- CI / служебные приложения
  `-- другие инфраструктурные контейнеры

Локальная сеть:
  pgAdmin --> LAN_IP_ноутбука:15432 --> postgres-main-lan --> postgres-main:5432
```

Принципы:

- один физический PostgreSQL-кластер обслуживает инфраструктурный контур;
- у каждого приложения отдельные база, роль и пароль;
- прикладные роли не являются superuser и не имеют права подключаться к чужим базам;
- внутри Docker PostgreSQL доступен как `postgres-main:5432`;
- в локальную сеть контейнерный порт `5432` публикуется как `15432` только на LAN IP ноутбука;
- приложения подключаются по имени `postgres-main` через закрытую Docker-сеть;
- отдельная bridge-сеть `postgres-main-lan` используется как gateway для публикации LAN-порта;
- установка и размещение pgAdmin, Adminer и других графических клиентов в эту инструкцию не входят;
- команды в этой инструкции выполняются через `psql` внутри контейнера, но администрирование также доступно через pgAdmin по адресу `LAN_IP:15432`;
- данные хранятся в `/srv/postgres-main/data`, а не в слое контейнера.

Используется PostgreSQL `17`. Ветка 17 поддерживается PostgreSQL Global Development Group до **8 ноября 2029 года**. Тег образа `postgres:17` получает patch-релизы ветки 17, но не переводит кластер автоматически на PostgreSQL 18 или 19.

> Все команды выполняются на Fedora-сервере через SSH. Docker используется через `sudo`.

Сводная таблица host- и container-портов: [реестр инфраструктурных портов](../../Ports.md).

---

## 2. Проверить prerequisites

До начала должна быть выполнена инструкция [Docker Engine: установка и проверка](Docker.md).

Проверить:

Файл скрипта: [Postgres-main.block-001.sh](scripts-Postgres-main/Postgres-main.block-001.sh).

```bash
sudo docker version
```

Файл скрипта: [Postgres-main.block-002.sh](scripts-Postgres-main/Postgres-main.block-002.sh).

```bash
sudo docker compose version
```

Файл скрипта: [Postgres-main.block-003.sh](scripts-Postgres-main/Postgres-main.block-003.sh).

```bash
sudo systemctl is-enabled docker
```

Файл скрипта: [Postgres-main.block-004.sh](scripts-Postgres-main/Postgres-main.block-004.sh).

```bash
sudo systemctl is-active docker
```

Файл скрипта: [Postgres-main.block-005.sh](scripts-Postgres-main/Postgres-main.block-005.sh).

```bash
df -h /srv
```

Проверить, что внешний порт PostgreSQL не занят:

Файл скрипта: [Postgres-main.block-006.sh](scripts-Postgres-main/Postgres-main.block-006.sh).

```bash
sudo ss -lntp | grep ':15432\b' || true
```

Ожидается пустой вывод. Если порт занят, остановиться и выяснить, какой процесс его использует; не выбирать другой порт случайным образом.

Узнать локальный IPv4-адрес ноутбука:

Файл скрипта: [Postgres-main.block-007.sh](scripts-Postgres-main/Postgres-main.block-007.sh).

```bash
ip -br -4 addr
```

Нужен адрес интерфейса домашней сети. Для текущего сервера это `192.168.100.220`. Не использовать `127.0.0.1`, адрес Docker-сети или временный VPN-адрес. Желательно закрепить адрес за ноутбуком через DHCP reservation на роутере.

Ожидается:

- Docker показывает Client и Server;
- Compose plugin доступен;
- Docker — `enabled` и `active`;
- на `/srv` есть достаточный запас места.

Проверить, не существует ли уже контейнер или каталог с таким назначением:

Файл скрипта: [Postgres-main.block-008.sh](scripts-Postgres-main/Postgres-main.block-008.sh).

```bash
sudo docker ps -a --filter name=postgres-main
```

Файл скрипта: [Postgres-main.block-009.sh](scripts-Postgres-main/Postgres-main.block-009.sh).

```bash
sudo ls -la /srv/postgres-main 2>/dev/null || true
```

Если обнаружена существующая установка или данные, не перезаписывать их и сначала выяснить происхождение.

---

## 3. Создать каталоги, локальные параметры и административный secret

### 3.1. Создать структуру

Файл скрипта: [Postgres-main.block-010.sh](scripts-Postgres-main/Postgres-main.block-010.sh).

```bash
sudo mkdir -p /srv/postgres-main/data /srv/postgres-main/backups /srv/postgres-main/secrets
```

Официальный Debian-based образ `postgres:17` использует UID/GID `999:999`:

Файл скрипта: [Postgres-main.block-011.sh](scripts-Postgres-main/Postgres-main.block-011.sh).

```bash
sudo chown -R 999:999 /srv/postgres-main/data
```

Файл скрипта: [Postgres-main.block-012.sh](scripts-Postgres-main/Postgres-main.block-012.sh).

```bash
sudo chown root:root /srv/postgres-main /srv/postgres-main/backups /srv/postgres-main/secrets
```

Файл скрипта: [Postgres-main.block-013.sh](scripts-Postgres-main/Postgres-main.block-013.sh).

```bash
sudo chmod 755 /srv/postgres-main
```

Файл скрипта: [Postgres-main.block-014.sh](scripts-Postgres-main/Postgres-main.block-014.sh).

```bash
sudo chmod 750 /srv/postgres-main/data /srv/postgres-main/backups /srv/postgres-main/secrets
```

Режим `755` на `/srv/postgres-main` позволяет обычному администратору перейти в каталог и запускать оттуда команды через `sudo`. Содержимое `.env`, `compose.yaml`, `secrets`, `data` и `backups` защищается отдельными более строгими правами ниже. Для каталога нельзя использовать `600`: без бита `x` в него невозможно войти даже при наличии права чтения.

Проверить:

Файл скрипта: [Postgres-main.block-015.sh](scripts-Postgres-main/Postgres-main.block-015.sh).

```bash
sudo stat -c '%a %u:%g %n' /srv/postgres-main /srv/postgres-main/data /srv/postgres-main/backups /srv/postgres-main/secrets
```

Ожидается:

```text
755 root:root /srv/postgres-main
750 999:999 /srv/postgres-main/data
750 root:root /srv/postgres-main/backups
750 root:root /srv/postgres-main/secrets
```

### 3.2. Сгенерировать пароль PostgreSQL superuser

Создать secret сразу в защищённом файле:

Файл скрипта: [Postgres-main.block-016.sh](scripts-Postgres-main/Postgres-main.block-016.sh).

```bash
openssl rand -base64 48 | sudo tee /srv/postgres-main/secrets/postgres_admin_password >/dev/null
```

Файл скрипта: [Postgres-main.block-017.sh](scripts-Postgres-main/Postgres-main.block-017.sh).

```bash
sudo chmod 600 /srv/postgres-main/secrets/postgres_admin_password
```

Проверить права, не выводя пароль:

Файл скрипта: [Postgres-main.block-018.sh](scripts-Postgres-main/Postgres-main.block-018.sh).

```bash
sudo stat -c '%a %U:%G %n' /srv/postgres-main/secrets/postgres_admin_password
```

Ожидается:

```text
600 root:root /srv/postgres-main/secrets/postgres_admin_password
```

Этот пароль принадлежит PostgreSQL superuser `postgres`. Он не должен использоваться приложениями. Обычное локальное администрирование через `docker compose exec` не требует выводить его в терминал. Для подключения pgAdmin пароль потребуется получить из secret-файла локально и сохранить в менеджере паролей; не пересылать его и не записывать в эту инструкцию.

> Переменные и secrets официального образа применяются только при первой инициализации пустого каталога данных. Изменение файла после создания кластера само по себе не меняет пароль в PostgreSQL.

### 3.3. Создать локальные параметры

Файл скрипта: [Postgres-main.block-019.sh](scripts-Postgres-main/Postgres-main.block-019.sh).

```bash
sudoedit /srv/postgres-main/.env
```

Вставить, заменив IP на фактический LAN IP ноутбука:

```dotenv
POSTGRES_HOST=192.168.100.220
POSTGRES_PORT=15432
```

`POSTGRES_HOST` ограничивает публикацию портом конкретного интерфейса локальной сети. Не указывать `0.0.0.0`, `127.0.0.1`, адрес Docker-сети или VPN-интерфейса. `POSTGRES_PORT` — внешний порт на Fedora-хосте; внутри Docker PostgreSQL продолжает использовать `5432`.

Ограничить чтение файла:

Файл скрипта: [Postgres-main.block-020.sh](scripts-Postgres-main/Postgres-main.block-020.sh).

```bash
sudo chmod 600 /srv/postgres-main/.env
```

Файл скрипта: [Postgres-main.block-021.sh](scripts-Postgres-main/Postgres-main.block-021.sh).

```bash
sudo stat -c '%a %U:%G %n' /srv/postgres-main/.env
```

Ожидается `600 root:root /srv/postgres-main/.env`.

---

## 4. Создать закрытую инфраструктурную Docker-сеть

Проверить наличие сети:

Файл скрипта: [Postgres-main.block-022.sh](scripts-Postgres-main/Postgres-main.block-022.sh).

```bash
sudo docker network inspect infrastructure >/dev/null 2>&1 && echo exists || echo missing
```

Если показано `missing`, создать:

Файл скрипта: [Postgres-main.block-023.sh](scripts-Postgres-main/Postgres-main.block-023.sh).

```bash
sudo docker network create --driver bridge --internal infrastructure
```

Проверить:

Файл скрипта: [Postgres-main.block-024.sh](scripts-Postgres-main/Postgres-main.block-024.sh).

```bash
sudo docker network inspect infrastructure
```

Проверить признак изоляции:

Файл скрипта: [Postgres-main.block-025.sh](scripts-Postgres-main/Postgres-main.block-025.sh).

```bash
sudo docker network inspect infrastructure --format '{{.Internal}}'
```

Ожидается `true`.

Сеть создаётся как external относительно Compose-проектов. Поэтому её одновременно смогут использовать `postgres-main`, Forgejo и другие явно подключённые инфраструктурные контейнеры.

Параметр `--internal` запрещает контейнерам использовать эту сеть как маршрут во внешнюю сеть. Если сервису нужен интернет или опубликованный host port, он дополнительно подключается к собственной обычной bridge-сети. Для PostgreSQL такая сеть `postgres-main-lan` будет создана Compose в следующем разделе; приложения по-прежнему обращаются к базе только через `infrastructure`.

Наличие контейнера в этой сети не отменяет аутентификацию PostgreSQL: каждому приложению всё равно нужна собственная роль с паролем.

---

## 5. Создать Docker Compose-конфигурацию

Файл скрипта: [Postgres-main.block-026.sh](scripts-Postgres-main/Postgres-main.block-026.sh).

```bash
sudoedit /srv/postgres-main/compose.yaml
```

Вставить целиком:

```yaml
name: postgres-main

services:
  postgres-main:
    image: postgres:17
    container_name: postgres-main
    restart: unless-stopped
    stop_grace_period: 1m
    shm_size: 256mb
    environment:
      POSTGRES_USER: postgres
      POSTGRES_DB: postgres
      POSTGRES_PASSWORD_FILE: /run/secrets/postgres_admin_password
      POSTGRES_INITDB_ARGS: --auth-host=scram-sha-256 --data-checksums
      TZ: Asia/Tbilisi
      PGTZ: Asia/Tbilisi
    volumes:
      - /srv/postgres-main/data:/var/lib/postgresql/data:Z
      - /srv/postgres-main/secrets/postgres_admin_password:/run/secrets/postgres_admin_password:ro,Z
      - /etc/localtime:/etc/localtime:ro
    ports:
      - "${POSTGRES_HOST:?set POSTGRES_HOST in .env}:${POSTGRES_PORT:?set POSTGRES_PORT in .env}:5432"
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U postgres -d postgres"]
      interval: 10s
      timeout: 5s
      retries: 10
      start_period: 30s
    command:
      - postgres
      - -c
      - password_encryption=scram-sha-256
      - -c
      - log_min_duration_statement=1000
      - -c
      - log_checkpoints=on
    logging:
      driver: local
      options:
        max-size: 20m
        max-file: "5"
    networks:
      postgres-lan:
      infrastructure:
        aliases:
          - postgres-main

networks:
  postgres-lan:
    name: postgres-main-lan
    driver: bridge
  infrastructure:
    external: true
    name: infrastructure
```

Пароль подключается в контейнер как отдельный read-only bind mount:

```text
Fedora-хост:       /srv/postgres-main/secrets/postgres_admin_password
                           |
                           | bind mount: ro,Z
                           v
внутри контейнера: /run/secrets/postgres_admin_password
```

Опция `ro` запрещает контейнеру изменять файл. Опция `Z` назначает исходному файлу приватную SELinux-метку, с которой контейнер может его прочитать на Fedora. Без `Z` файл под `/srv` может сохранить тип `var_t`, и SELinux вернёт `Permission denied`, даже если обычные Unix-права настроены правильно.

`POSTGRES_PASSWORD_FILE` содержит контейнерный путь `/run/secrets/postgres_admin_password`, а не путь `/srv/...`, которого внутри контейнера нет. Отдельная копия пароля в каталоге данных не создаётся.

Записи `${POSTGRES_HOST:?...}` и `${POSTGRES_PORT:?...}` требуют, чтобы обе переменные были заданы и не были пустыми в `.env`. Если одна из них отсутствует, `docker compose` завершится с понятной ошибкой вместо запуска с неожиданным адресом или портом.

Публикация `${POSTGRES_HOST}:15432:5432` означает:

- контейнеры в сети `infrastructure` подключаются к `postgres-main:5432`;
- pgAdmin и другие клиенты локальной сети подключаются к `POSTGRES_HOST:15432`;
- обычная bridge-сеть `postgres-main-lan` предоставляет Docker gateway, необходимый для NAT/port mapping;
- PostgreSQL не слушает `0.0.0.0` и не публикуется на остальных интерфейсах ноутбука;
- внешний порт `15432` не конфликтует с другим PostgreSQL, если тот уже публикует `5432` на Fedora-хосте.

Нельзя оставлять `postgres-main` только в сети `infrastructure`, созданной с `--internal`: Docker сохранит запросанный binding в конфигурации контейнера, но не создаст фактическую публикацию порта. Симптом такого состояния — `HostConfig.PortBindings` заполнен, однако `docker port postgres-main` ничего не выводит.

Смена номера порта не является защитой сама по себе. Доступ ограничивается привязкой к LAN IP, правилами firewall и SCRAM-аутентификацией. Не настраивать port forwarding для `15432` на домашнем роутере. Установка и размещение самого pgAdmin находятся вне рамок этой инструкции.

Ограничить чтение Compose-файла:

Файл скрипта: [Postgres-main.block-027.sh](scripts-Postgres-main/Postgres-main.block-027.sh).

```bash
sudo chmod 600 /srv/postgres-main/compose.yaml
```

Проверить конфигурацию:

Файл скрипта: [Postgres-main.block-028.sh](scripts-Postgres-main/Postgres-main.block-028.sh).

```bash
cd /srv/postgres-main
```

Файл скрипта: [Postgres-main.block-029.sh](scripts-Postgres-main/Postgres-main.block-029.sh).

```bash
sudo docker compose config --quiet
```

Успех — команда завершается без вывода и ошибок.

---

## 6. Запустить PostgreSQL

### 6.1. Скачать образ

Файл скрипта: [Postgres-main.block-030.sh](scripts-Postgres-main/Postgres-main.block-030.sh).

```bash
cd /srv/postgres-main
```

Файл скрипта: [Postgres-main.block-031.sh](scripts-Postgres-main/Postgres-main.block-031.sh).

```bash
sudo docker compose pull
```

### 6.2. Запустить контейнер

Файл скрипта: [Postgres-main.block-032.sh](scripts-Postgres-main/Postgres-main.block-032.sh).

```bash
sudo docker compose up -d
```

Первая инициализация обычно занимает несколько секунд.

### 6.3. Проверить состояние

Файл скрипта: [Postgres-main.block-033.sh](scripts-Postgres-main/Postgres-main.block-033.sh).

```bash
sudo docker compose ps
```

Ожидается:

```text
postgres-main   Up ... (healthy)
```

Посмотреть последние сообщения без режима постоянного ожидания:

Файл скрипта: [Postgres-main.block-034.sh](scripts-Postgres-main/Postgres-main.block-034.sh).

```bash
sudo docker compose logs --tail=100 postgres-main
```

В журнале должна появиться строка о готовности принимать подключения. Не должно быть циклических перезапусков, `permission denied`, `invalid checkpoint`, `database files are incompatible` или ошибок инициализации.

### 6.4. Проверить версию и готовность

Файл скрипта: [Postgres-main.block-035.sh](scripts-Postgres-main/Postgres-main.block-035.sh).

```bash
sudo docker compose exec postgres-main postgres --version
```

Файл скрипта: [Postgres-main.block-036.sh](scripts-Postgres-main/Postgres-main.block-036.sh).

```bash
sudo docker compose exec postgres-main pg_isready -U postgres -d postgres
```

Ожидается PostgreSQL `17.x` и `accepting connections`.

Эти команды не проверяют административный пароль:

- `postgres --version` только выводит версию исполняемого файла и не подключается к базе;
- `pg_isready` проверяет состояние сервера; для результата `accepting connections` ему не нужны правильные имя пользователя, база или пароль;
- команды `psql` через `docker compose exec` по умолчанию используют локальный Unix socket внутри контейнера, для которого официальный образ оставляет локальную доверенную аутентификацию.

Пароль из `/run/secrets/postgres_admin_password` считывается при первой инициализации пустого кластера и задаётся роли PostgreSQL `postgres`. После этого он требуется для TCP-подключений с парольной аутентификацией, в частности для pgAdmin через `POSTGRES_HOST:15432`. Наличие локального доступа без пароля не расширяет доступ обычного пользователя Fedora: выполнить `docker compose exec` в этой инструкции можно только через `sudo`.

---

## 7. Проверить базовые настройки безопасности и целостности

### 7.1. Проверить checksums и SCRAM

Проверить, что Docker применил к смонтированному secret SELinux-метку контейнера:

Файл скрипта: [Postgres-main.block-037.sh](scripts-Postgres-main/Postgres-main.block-037.sh).

```bash
sudo ls -lZ /srv/postgres-main/secrets/postgres_admin_password
```

В контексте файла ожидается тип `container_file_t`, а не `var_t`. Содержимое файла при этой проверке не выводится.

Файл скрипта: [Postgres-main.block-038.sh](scripts-Postgres-main/Postgres-main.block-038.sh).

```bash
sudo docker compose exec postgres-main psql -U postgres -d postgres -c "SHOW data_checksums;"
```

Ожидается `on`.

Файл скрипта: [Postgres-main.block-039.sh](scripts-Postgres-main/Postgres-main.block-039.sh).

```bash
sudo docker compose exec postgres-main psql -U postgres -d postgres -c "SHOW password_encryption;"
```

Ожидается `scram-sha-256`.

Файл скрипта: [Postgres-main.block-040.sh](scripts-Postgres-main/Postgres-main.block-040.sh).

```bash
sudo docker compose exec postgres-main psql -U postgres -d postgres -c "SHOW listen_addresses;"
```

В контейнерном образе ожидается `*`, чтобы клиенты из Docker-сети и через опубликованный LAN-порт могли подключаться. Доступ ограничивается привязкой host port к конкретному LAN IP, правилами firewall и парольной аутентификацией SCRAM.

### 7.2. Проверить режим публикации порта

Проверить подключённые сети:

Файл скрипта: [Postgres-main.block-041.sh](scripts-Postgres-main/Postgres-main.block-041.sh).

```bash
sudo docker inspect postgres-main --format '{{range $name, $_ := .NetworkSettings.Networks}}{{println $name}}{{end}}'
```

Ожидаются обе сети:

```text
infrastructure
postgres-main-lan
```

Файл скрипта: [Postgres-main.block-042.sh](scripts-Postgres-main/Postgres-main.block-042.sh).

```bash
sudo docker port postgres-main
```

Ожидается строка вида:

```text
5432/tcp -> 192.168.100.220:15432
```

IP должен совпадать с `POSTGRES_HOST`. Публикации на `0.0.0.0` быть не должно.

Файл скрипта: [Postgres-main.block-043.sh](scripts-Postgres-main/Postgres-main.block-043.sh).

```bash
sudo ss -lntp | grep ':15432\b'
```

Ожидается прослушивание `15432` только на значении `POSTGRES_HOST`. Внешний `5432` эта конфигурация не занимает.

### 7.3. Проверить подключение из Docker-сети

Файл скрипта: [Postgres-main.block-044.sh](scripts-Postgres-main/Postgres-main.block-044.sh).

```bash
sudo docker run --rm --network infrastructure postgres:17 pg_isready -h postgres-main -p 5432
```

Ожидается `accepting connections`.

### 7.4. Проверить доступ из локальной сети

На рабочем компьютере с Windows выполнить, заменив IP на значение `POSTGRES_HOST`:

Файл скрипта: [Postgres-main.block-045.ps1](scripts-Postgres-main/Postgres-main.block-045.ps1).

```powershell
Test-NetConnection 192.168.100.220 -Port 15432
```

Ожидается `TcpTestSucceeded : True`.

Если подключение блокируется, на Fedora проверить активную зону:

Файл скрипта: [Postgres-main.block-046.sh](scripts-Postgres-main/Postgres-main.block-046.sh).

```bash
sudo firewall-cmd --get-active-zones
```

Файл скрипта: [Postgres-main.block-047.sh](scripts-Postgres-main/Postgres-main.block-047.sh).

```bash
sudo firewall-cmd --list-all
```

При необходимости разрешить `15432/tcp` только в активной зоне домашнего интерфейса. В примере зона называется `FedoraWorkstation`; использовать фактическое имя:

Файл скрипта: [Postgres-main.block-048.sh](scripts-Postgres-main/Postgres-main.block-048.sh).

```bash
sudo firewall-cmd --permanent --zone=FedoraWorkstation --add-port=15432/tcp
```

Файл скрипта: [Postgres-main.block-049.sh](scripts-Postgres-main/Postgres-main.block-049.sh).

```bash
sudo firewall-cmd --reload
```

Файл скрипта: [Postgres-main.block-050.sh](scripts-Postgres-main/Postgres-main.block-050.sh).

```bash
sudo firewall-cmd --zone=FedoraWorkstation --list-ports
```

> Docker управляет собственными сетевыми правилами. Привязка к конкретному `POSTGRES_HOST`, а не к `0.0.0.0`, остаётся обязательным ограничением независимо от настроек firewalld.

В pgAdmin использовать:

```text
Host:             значение POSTGRES_HOST: 192.168.100.220
Port:             15432
Maintenance DB:   postgres
Username:         postgres
Password:         пароль из postgres_admin_password
```

Не присылать и не сохранять административный пароль в документации. Установка pgAdmin и выбор устройства для него находятся вне рамок этой инструкции.

### 7.5. Закрыть служебные базы от прикладных ролей

По умолчанию на уровне прав базы PostgreSQL выдаёт псевдороли `PUBLIC` привилегию `CONNECT` к `postgres` и `template1`. `PUBLIC` означает все существующие и будущие роли. Это не отменяет проверку пароля и правил `pg_hba.conf`, но после успешной аутентификации любая роль с `LOGIN` по умолчанию проходит проверку права на подключение к этим базам.

Для инфраструктурного сервера прикладным ролям это не требуется:

Файл скрипта: [Postgres-main.block-051.sh](scripts-Postgres-main/Postgres-main.block-051.sh).

```bash
sudo docker compose exec postgres-main psql -U postgres -d postgres -v ON_ERROR_STOP=1 -c "REVOKE CONNECT ON DATABASE postgres FROM PUBLIC;"
```

Файл скрипта: [Postgres-main.block-052.sh](scripts-Postgres-main/Postgres-main.block-052.sh).

```bash
sudo docker compose exec postgres-main psql -U postgres -d postgres -v ON_ERROR_STOP=1 -c "REVOKE CONNECT ON DATABASE template1 FROM PUBLIC;"
```

Команды отзывают только право создавать новые подключения. Они не удаляют базы, роли или данные и не завершают уже открытые сеансы. Superuser `postgres` обходит проверки привилегий и сохраняет административный доступ.

`postgres` — стандартная административная база, а `template1` — шаблон, который PostgreSQL по умолчанию копирует при `CREATE DATABASE`. Прикладным сервисам не следует использовать ни одну из них как рабочую базу. Каждой прикладной роли далее явно выдаётся `CONNECT` только к её собственной базе.

---

## 8. Создать отдельную роль и базу Forgejo

Forgejo не должен подключаться как `postgres`.

Сначала сгенерировать отдельный пароль роли `forgejo` и сохранить его в менеджере паролей:

Файл скрипта: [Postgres-main.block-053.sh](scripts-Postgres-main/Postgres-main.block-053.sh).

```bash
openssl rand -base64 32
```

Не вставлять пароль прямо в SQL-команду или shell history.

Открыть интерактивный `psql`:

Файл скрипта: [Postgres-main.block-054.sh](scripts-Postgres-main/Postgres-main.block-054.sh).

```bash
cd /srv/postgres-main
```

Файл скрипта: [Postgres-main.block-055.sh](scripts-Postgres-main/Postgres-main.block-055.sh).

```bash
sudo docker compose exec postgres-main psql -U postgres -d postgres -v ON_ERROR_STOP=1
```

Последовательно выполнить:

```sql
CREATE ROLE forgejo WITH LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION;
```

Безопасно задать ранее сгенерированный пароль через интерактивный prompt:

```text
\password forgejo
```

`psql` дважды запросит пароль и не покажет его на экране.

Создать отдельную базу:

```sql
CREATE DATABASE forgejo
    WITH OWNER forgejo
    TEMPLATE template0
    ENCODING 'UTF8';
```

Запретить другим обычным ролям подключаться к ней по умолчанию:

```sql
REVOKE ALL ON DATABASE forgejo FROM PUBLIC;
```

```sql
GRANT CONNECT, TEMPORARY ON DATABASE forgejo TO forgejo;
```

Подключиться к созданной базе:

```text
\connect forgejo
```

Закрыть создание объектов в `public` для посторонних ролей и разрешить владельцу:

```sql
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
```

```sql
GRANT USAGE, CREATE ON SCHEMA public TO forgejo;
```

Выйти:

```text
\quit
```

### 8.1. Проверить роль и владельца базы

Файл скрипта: [Postgres-main.block-056.sh](scripts-Postgres-main/Postgres-main.block-056.sh).

```bash
sudo docker compose exec postgres-main psql -U postgres -d postgres -c '\du forgejo'
```

Роль не должна иметь `Superuser`, `Create role`, `Create DB` или `Replication`.

Файл скрипта: [Postgres-main.block-057.sh](scripts-Postgres-main/Postgres-main.block-057.sh).

```bash
sudo docker compose exec postgres-main psql -U postgres -d postgres -c '\l+ forgejo'
```

Владельцем базы должен быть `forgejo`.

### 8.2. Проверить реальное подключение Forgejo-роли

Запустить временный `psql`-клиент в той же закрытой сети:

Файл скрипта: [Postgres-main.block-058.sh](scripts-Postgres-main/Postgres-main.block-058.sh).

```bash
sudo docker run --rm -it --network infrastructure postgres:17 psql -h postgres-main -U forgejo -d forgejo -c 'SELECT current_user, current_database();'
```

Ввести пароль роли `forgejo`, когда клиент его запросит.

Ожидается:

```text
current_user | current_database
forgejo      | forgejo
```

Этот пароль понадобится в `/srv/forgejo/.env` при выполнении инструкции [Forgejo](../1-git-repository/%5BDeprecated%5D%20Forgejo.md).

---

## 9. Шаблон добавления следующего приложения

Для каждого нового инфраструктурного сервиса повторять модель:

```text
application: service_name
role:        service_name
database:    service_name
password:    отдельный уникальный secret
```

В `psql` от имени `postgres`:

```sql
CREATE ROLE service_name WITH LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION;
```

```sql
\password service_name
```

```sql
CREATE DATABASE service_name WITH OWNER service_name TEMPLATE template0 ENCODING 'UTF8';
```

```sql
REVOKE ALL ON DATABASE service_name FROM PUBLIC;
```

```sql
GRANT CONNECT, TEMPORARY ON DATABASE service_name TO service_name;
```

```sql
\connect service_name
```

```sql
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
```

```sql
GRANT USAGE, CREATE ON SCHEMA public TO service_name;
```

Заменить `service_name` на безопасное SQL-имя из строчных латинских букв, цифр и `_`. Не выдавать приложению superuser и не использовать роль `postgres` в прикладной конфигурации.

Контейнер приложения должен быть явно подключён к external-сети:

```yaml
services:
  application:
    networks:
      - infrastructure

networks:
  infrastructure:
    external: true
    name: infrastructure
```

Строка подключения внутри сети:

```text
postgresql://service_name:PASSWORD@postgres-main:5432/service_name
```

Не публиковать `5432` ради подключения контейнера на том же сервере.

---

## 10. Выполнить первый ручной backup

Этот раздел создаёт начальную контрольную копию. Полноценные расписание, внешнее хранилище, retention и регулярный restore test следует оформить отдельной задачей резервного копирования.

### 10.1. Сохранить глобальные объекты и роли

Файл скрипта: [Postgres-main.block-059.sh](scripts-Postgres-main/Postgres-main.block-059.sh).

```bash
sudo sh -c 'docker compose -f /srv/postgres-main/compose.yaml exec -T postgres-main pg_dumpall -U postgres --roles-only > /srv/postgres-main/backups/roles-$(date +%F-%H%M%S).sql'
```

### 10.2. Сохранить базу Forgejo в custom format

Файл скрипта: [Postgres-main.block-060.sh](scripts-Postgres-main/Postgres-main.block-060.sh).

```bash
sudo sh -c 'docker compose -f /srv/postgres-main/compose.yaml exec -T postgres-main pg_dump -U postgres --format=custom --create forgejo > /srv/postgres-main/backups/forgejo-$(date +%F-%H%M%S).dump'
```

Закрыть чтение backup-файлов:

Файл скрипта: [Postgres-main.block-061.sh](scripts-Postgres-main/Postgres-main.block-061.sh).

```bash
sudo chmod 600 /srv/postgres-main/backups/*
```

Проверить файлы:

Файл скрипта: [Postgres-main.block-062.sh](scripts-Postgres-main/Postgres-main.block-062.sh).

```bash
sudo ls -lh /srv/postgres-main/backups
```

Проверить структуру последнего dump без восстановления:

Файл скрипта: [Postgres-main.block-063.sh](scripts-Postgres-main/Postgres-main.block-063.sh).

```bash
sudo sh -c 'latest=$(ls -1t /srv/postgres-main/backups/forgejo-*.dump | head -n1); docker compose -f /srv/postgres-main/compose.yaml exec -T postgres-main pg_restore --list < "$latest" | head -n 20'
```

Важно:

- локальный backup на том же SSD не защищает от отказа или потери ноутбука;
- backup базы Forgejo нужно согласовывать с backup `/srv/forgejo/data`;
- надёжная финальная копия Forgejo делается при остановленном Forgejo либо через согласованный snapshot;
- backup считается проверенным только после тестового восстановления.

---

## 11. Проверить автозапуск после перезагрузки

Отдельный systemd unit для Compose в этой конфигурации не создаётся. Автозапуск обеспечивают два уровня:

1. `docker.service` включён в systemd и запускает Docker daemon после загрузки Fedora;
2. `restart: unless-stopped` в `compose.yaml` заставляет Docker снова запустить уже созданный контейнер `postgres-main` после перезапуска daemon или ноутбука.

Это отличается от unit-файла с `ExecStart=docker compose up -d`: такой unit заново применяет Compose-проект при каждой загрузке. Для одного уже созданного контейнера это не требуется и дублирует restart policy. В частности, `ExecStop=docker compose down` удалял бы контейнер при остановке unit, хотя данные в `/srv/postgres-main/data` при этом сохранились бы.

Проверить, что оба условия автозапуска выполнены:

Файл скрипта: [Postgres-main.block-064.sh](scripts-Postgres-main/Postgres-main.block-064.sh).

```bash
sudo systemctl is-enabled docker
```

Ожидается `enabled`.

Файл скрипта: [Postgres-main.block-065.sh](scripts-Postgres-main/Postgres-main.block-065.sh).

```bash
sudo docker inspect postgres-main --format '{{.HostConfig.RestartPolicy.Name}}'
```

Ожидается `unless-stopped`.

Если контейнер был вручную остановлен командой `docker stop`, политика `unless-stopped` намеренно не поднимет его автоматически. Перед перезагрузкой контейнер должен находиться в состоянии `Up ... (healthy)`.

Перед перезагрузкой:

Файл скрипта: [Postgres-main.block-066.sh](scripts-Postgres-main/Postgres-main.block-066.sh).

```bash
systemctl --failed
```

Файл скрипта: [Postgres-main.block-067.sh](scripts-Postgres-main/Postgres-main.block-067.sh).

```bash
cd /srv/postgres-main && sudo docker compose ps
```

Перезагрузить сервер:

Файл скрипта: [Postgres-main.block-068.sh](scripts-Postgres-main/Postgres-main.block-068.sh).

```bash
sudo reboot
```

После восстановления SSH-соединения:

Файл скрипта: [Postgres-main.block-069.sh](scripts-Postgres-main/Postgres-main.block-069.sh).

```bash
sudo systemctl is-active docker
```

Файл скрипта: [Postgres-main.block-070.sh](scripts-Postgres-main/Postgres-main.block-070.sh).

```bash
cd /srv/postgres-main && sudo docker compose ps
```

Файл скрипта: [Postgres-main.block-071.sh](scripts-Postgres-main/Postgres-main.block-071.sh).

```bash
sudo docker compose exec postgres-main pg_isready -U postgres -d postgres
```

Файл скрипта: [Postgres-main.block-072.sh](scripts-Postgres-main/Postgres-main.block-072.sh).

```bash
sudo docker run --rm --network infrastructure postgres:17 pg_isready -h postgres-main -p 5432
```

Файл скрипта: [Postgres-main.block-073.sh](scripts-Postgres-main/Postgres-main.block-073.sh).

```bash
sudo docker port postgres-main
```

Ожидается: Docker активен, `postgres-main` автоматически поднялся и healthy, подключения внутри сети работают, а `5432/tcp` снова опубликован только как `POSTGRES_HOST:15432`.

---

## 12. Повседневные диагностические команды

Файл скрипта: [Postgres-main.block-074.sh](scripts-Postgres-main/Postgres-main.block-074.sh).

```bash
cd /srv/postgres-main
```

Состояние:

Файл скрипта: [Postgres-main.block-075.sh](scripts-Postgres-main/Postgres-main.block-075.sh).

```bash
sudo docker compose ps
```

Последние журналы:

Файл скрипта: [Postgres-main.block-076.sh](scripts-Postgres-main/Postgres-main.block-076.sh).

```bash
sudo docker compose logs --tail=100 postgres-main
```

Следить за журналом; выход — `Ctrl+C`:

Файл скрипта: [Postgres-main.block-077.sh](scripts-Postgres-main/Postgres-main.block-077.sh).

```bash
sudo docker compose logs -f postgres-main
```

Проверить готовность:

Файл скрипта: [Postgres-main.block-078.sh](scripts-Postgres-main/Postgres-main.block-078.sh).

```bash
sudo docker compose exec postgres-main pg_isready -U postgres -d postgres
```

Открыть административный `psql`:

Файл скрипта: [Postgres-main.block-079.sh](scripts-Postgres-main/Postgres-main.block-079.sh).

```bash
sudo docker compose exec postgres-main psql -U postgres -d postgres
```

Список баз:

Файл скрипта: [Postgres-main.block-080.sh](scripts-Postgres-main/Postgres-main.block-080.sh).

```bash
sudo docker compose exec postgres-main psql -U postgres -d postgres -c '\l+'
```

Список ролей:

Файл скрипта: [Postgres-main.block-081.sh](scripts-Postgres-main/Postgres-main.block-081.sh).

```bash
sudo docker compose exec postgres-main psql -U postgres -d postgres -c '\du'
```

Активные подключения:

Файл скрипта: [Postgres-main.block-082.sh](scripts-Postgres-main/Postgres-main.block-082.sh).

```bash
sudo docker compose exec postgres-main psql -U postgres -d postgres -c "SELECT datname, usename, application_name, client_addr, state FROM pg_stat_activity ORDER BY datname, usename;"
```

Размеры баз:

Файл скрипта: [Postgres-main.block-083.sh](scripts-Postgres-main/Postgres-main.block-083.sh).

```bash
sudo docker compose exec postgres-main psql -U postgres -d postgres -c "SELECT datname, pg_size_pretty(pg_database_size(datname)) AS size FROM pg_database ORDER BY pg_database_size(datname) DESC;"
```

Использование диска:

Файл скрипта: [Postgres-main.block-084.sh](scripts-Postgres-main/Postgres-main.block-084.sh).

```bash
sudo du -sh /srv/postgres-main/data /srv/postgres-main/backups
```

Мягкий перезапуск:

Файл скрипта: [Postgres-main.block-085.sh](scripts-Postgres-main/Postgres-main.block-085.sh).

```bash
sudo docker compose restart postgres-main
```

Не удалять `/srv/postgres-main/data`, не выполнять `docker compose down -v` и не запускать `initdb` поверх существующего кластера.

---

## 13. Patch-обновление PostgreSQL 17

Перед обновлением создать свежий backup и проверить свободное место.

Файл скрипта: [Postgres-main.block-086.sh](scripts-Postgres-main/Postgres-main.block-086.sh).

```bash
cd /srv/postgres-main
```

Файл скрипта: [Postgres-main.block-087.sh](scripts-Postgres-main/Postgres-main.block-087.sh).

```bash
sudo docker compose pull postgres-main
```

Файл скрипта: [Postgres-main.block-088.sh](scripts-Postgres-main/Postgres-main.block-088.sh).

```bash
sudo docker compose up -d
```

Файл скрипта: [Postgres-main.block-089.sh](scripts-Postgres-main/Postgres-main.block-089.sh).

```bash
sudo docker compose ps
```

Файл скрипта: [Postgres-main.block-090.sh](scripts-Postgres-main/Postgres-main.block-090.sh).

```bash
sudo docker compose logs --tail=100 postgres-main
```

Файл скрипта: [Postgres-main.block-091.sh](scripts-Postgres-main/Postgres-main.block-091.sh).

```bash
sudo docker compose exec postgres-main postgres --version
```

Тег `postgres:17` обновляет только patch-релизы 17.x. Для смены major-версии нельзя просто заменить `17` на `18`: нужен отдельный план с `pg_dump`/`pg_restore` или `pg_upgrade`, проверкой совместимости приложений и планом отката.

---

## 14. Что прислать после выполнения

Не присылать пароли, содержимое secret-файла или прикладные connection strings.

```text
1. Вывод: cd /srv/postgres-main && sudo docker compose ps
2. Вывод: sudo docker compose exec postgres-main postgres --version
3. Вывод: SHOW data_checksums;
4. Вывод: SHOW password_encryption;
5. Вывод: sudo docker port postgres-main
6. Test-NetConnection LAN_IP -Port 15432: успешно / ошибка
7. Проверка роли forgejo через \du: успешно / ошибка
8. Подключение forgejo из сети infrastructure: успешно / ошибка
9. Первый pg_dump и pg_restore --list: успешно / ошибка
10. Проверка после reboot: успешно / ошибка
11. При ошибке: sudo docker compose logs --tail=100 postgres-main
```

Перед отправкой журналов просмотреть их и скрыть чувствительные данные.

---

## 15. Официальные источники

- [PostgreSQL: Versioning Policy](https://www.postgresql.org/support/versioning/)
- [PostgreSQL 17 Documentation](https://www.postgresql.org/docs/17/)
- [PostgreSQL: Password Authentication](https://www.postgresql.org/docs/17/auth-password.html)
- [PostgreSQL: Data Checksums](https://www.postgresql.org/docs/17/checksums.html)
- [PostgreSQL: pg_dump](https://www.postgresql.org/docs/17/app-pgdump.html)
- [Docker Official Image: postgres](https://hub.docker.com/_/postgres)
- [Docker Docs: Start containers automatically](https://docs.docker.com/engine/containers/start-containers-automatically/)
- [Docker Docs: Bind mounts and SELinux labels](https://docs.docker.com/engine/storage/bind-mounts/)
- [Docker Docs: Networking overview](https://docs.docker.com/engine/network/)
- [Docker Docs: Port publishing and mapping](https://docs.docker.com/engine/network/port-publishing/)

Инструкция проверена по официальной документации, актуальной на **3 августа 2026 года**.
