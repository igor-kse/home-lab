# SonarQube Community Build: установка и подготовка к Jenkins

> Блоки PowerShell/Bash ниже также сохранены в папке `scripts-SonarQube` рядом с документом; ссылка стоит перед каждым блоком. Это отдельные шаги инструкции, а не единый установщик: соблюдайте порядок, условия, пользователя и рабочий каталог, заменяйте указанные в тексте значения. Для сохранения переменных между шагами запускайте PowerShell-файлы через `. 'полный\путь\файл.ps1'`, Bash-файлы — через `source '/полный/путь/файл.sh'` в той же сессии соответствующей оболочки. Команды `exit`, подключения SSH и вход в WSL сохраняют исходное поведение; следующие шаги выполняйте в оболочке, указанной в тексте. Конфигурации, вывод команд и прочие блоки не являются скриптами. Архивные документы остаются архивными.

> Материалы `sonar-report.sh` и `NotifyMe-Sonar-Skill.md`, упомянутые в разделе 11, отсутствуют в этом репозитории. Команда их запуска ниже — исторический пример, а не готовый скрипт из этой папки.

## 1. Цель и итоговая схема

Эта инструкция поднимает бесплатный **SonarQube Community Build** на Fedora-ноутбуке `elitebook-server` и готовит его к запуску анализа из Jenkins.

Итоговая схема:

```text
Рабочий компьютер
  |
  `-- HTTP: http://192.168.100.220:9000
                         |
                         v
                SonarQube Community Build
                /srv/sonarqube/{data,extensions,logs}
                         |
                         | Docker network: infrastructure
                         v
                postgres-main:5432
                database: sonarqube

Jenkins agent
  |
  | запускает тесты и SonarScanner
  | отправляет исходники, метрики и coverage report
  v
SonarQube
  |
  | webhook с результатом Quality Gate
  v
Jenkins controller
```

Используется точный Docker-тег:

```text
sonarqube:26.7.0.124771-community
```

PostgreSQL 17 в существующем `postgres-main` поддерживается этой версией SonarQube. Встроенная H2 не используется: она предназначена только для пробного запуска, а не для постоянной установки.

Данные сервиса будут находиться здесь:

```text
/srv/sonarqube/data
/srv/sonarqube/extensions
/srv/sonarqube/logs
/srv/sonarqube/backups
/srv/sonarqube/compose.yaml
/srv/sonarqube/.env
```

Инструкция проверена по официальной документации, актуальной на **6 августа 2026 года**.

> Все команды выполняются на Fedora-сервере через SSH. Docker используется через `sudo`.

Сводная таблица портов: [реестр инфраструктурных портов](../../Ports.md).

---

## 2. Что именно даст бесплатная версия

Community Build выполняет статический анализ поддерживаемых языков, показывает bugs, vulnerabilities, security hotspots, code smells, duplication и принимает отчёты о покрытии тестами. После фоновой обработки он вычисляет Quality Gate, а Jenkins может дождаться результата и остановить pipeline.

Важно различать два источника данных:

- SonarQube сам анализирует код и находит поддерживаемые им проблемы;
- coverage сначала считает тестовый инструмент проекта, например JaCoCo, Coverlet или `pytest-cov`, а SonarScanner импортирует готовый отчёт;
- SonarQube не заменяет отдельный dependency/SCA-сканер CVE для библиотек и контейнерных образов.

### 2.1. Ограничение веток и выбранная схема

Community Build анализирует только **main branch одного SonarQube-проекта**. Параметр `sonar.branch.name=dev` не превращает бесплатную редакцию в полноценный branch analysis.

Для текущей модели `main + dev` используем два независимых проекта:

```text
репозиторий: my-app

ветка main -> project key: my-app-main -> свой Quality Gate
ветка dev  -> project key: my-app-dev  -> свой Quality Gate
```

Для каждого SonarQube-проекта анализируемая ветка считается его основной. Jenkins выбирает project key по имени собираемой ветки и **не передаёт** `sonar.branch.name`.

Это даёт два полноценных результата сборки и два Quality Gate. Цена компромисса — раздельная история, настройки и показатели проектов `main` и `dev`; сравнения веток и native PR decoration нет.

Конкретные project keys, scanner и Jenkinsfile настроим после контрольного запуска сервера.

---

## 3. Принятые решения и границы безопасности

### 3.1. Ресурсы

Для небольших pet-проектов контейнеру задаётся стартовый предел:

```text
CPU: 4
RAM: 6 GB
```

Официальный ориентир для маленькой установки — 4 GB RAM, 2 CPU и около 30 GB диска. Лимит 6 GB оставляет запас встроенному Elasticsearch и Compute Engine, но не резервирует память заранее: Docker разрешает контейнеру использовать её по мере необходимости.

Не менее 10% диска следует держать свободными. Если начнутся параллельные большие анализы, сначала смотреть фактические метрики и логи, а уже затем менять JVM-настройки или лимиты.

### 3.2. Сети

SonarQube подключается к двум Docker-сетям:

- обычной сети Compose `sonarqube` — для корректной публикации web-порта и исходящих соединений;
- общей внутренней сети `infrastructure` — для PostgreSQL и связи с Jenkins.

База доступна контейнеру как `postgres-main:5432`; host-порт `15432` для этой связи не используется.

Порт `9000` привязывается только к LAN IP `192.168.100.220`, а не к `0.0.0.0`. Port forwarding на домашнем роутере не настраивается. Позднее прямой порт можно закрыть и поставить SonarQube за Caddy/HTTPS.

### 3.3. Secrets

Пароль БД и JWT-secret находятся в `/srv/sonarqube/.env` с правами `600`. Их увидят root и администраторы Docker, что соответствует текущей модели одного доверенного администратора.

Jenkins получает отдельный токен технического пользователя через Jenkins Credentials. Пароль администратора и токены не помещаются в Jenkinsfile и репозиторий.

---

## 4. Контрольная точка перед установкой

### 4.1. Проверить сервер и ресурсы

Файл скрипта: [SonarQube.block-001.sh](scripts-SonarQube/SonarQube.block-001.sh).

```bash
hostnamectl
```

Файл скрипта: [SonarQube.block-002.sh](scripts-SonarQube/SonarQube.block-002.sh).

```bash
timedatectl
```

Файл скрипта: [SonarQube.block-003.sh](scripts-SonarQube/SonarQube.block-003.sh).

```bash
free -h
```

Файл скрипта: [SonarQube.block-004.sh](scripts-SonarQube/SonarQube.block-004.sh).

```bash
df -h / /srv /var/lib/docker
```

Ожидается Fedora headless, часовой пояс `Asia/Tbilisi`, достаточно RAM и свободного места.

### 4.2. Проверить Docker и Compose

Файл скрипта: [SonarQube.block-005.sh](scripts-SonarQube/SonarQube.block-005.sh).

```bash
sudo docker version
```

Файл скрипта: [SonarQube.block-006.sh](scripts-SonarQube/SonarQube.block-006.sh).

```bash
sudo docker compose version
```

Файл скрипта: [SonarQube.block-007.sh](scripts-SonarQube/SonarQube.block-007.sh).

```bash
sudo systemctl is-active docker
```

### 4.3. Проверить порт 9000

Файл скрипта: [SonarQube.block-008.sh](scripts-SonarQube/SonarQube.block-008.sh).

```bash
sudo ss -lntp | grep -E ':9000\b' || true
```

Файл скрипта: [SonarQube.block-009.sh](scripts-SonarQube/SonarQube.block-009.sh).

```bash
sudo docker ps --format 'table {{.Names}}\t{{.Ports}}'
```

Вывода о занятом `9000/tcp` быть не должно.

### 4.4. Проверить общую сеть и PostgreSQL

Файл скрипта: [SonarQube.block-010.sh](scripts-SonarQube/SonarQube.block-010.sh).

```bash
sudo docker network inspect infrastructure >/dev/null
```

Файл скрипта: [SonarQube.block-011.sh](scripts-SonarQube/SonarQube.block-011.sh).

```bash
sudo docker inspect -f '{{json .NetworkSettings.Networks}}' postgres-main
```

Файл скрипта: [SonarQube.block-012.sh](scripts-SonarQube/SonarQube.block-012.sh).

```bash
sudo docker exec postgres-main pg_isready -U postgres
```

Контейнер `postgres-main` должен состоять в сети `infrastructure`, а `pg_isready` — вернуть `accepting connections`.

Если сети нет, не создавать новую вслепую: сначала вернуться к инструкции [postgres-main](../0-server-initial/Postgres-main.md) и проверить существующую инфраструктуру.

---

## 5. Подготовить Linux для встроенного Elasticsearch

SonarQube использует Elasticsearch. На Linux ему нужны увеличенные лимиты виртуальных отображений памяти, файлов и потоков.

Создать отдельный sysctl-файл:

Файл скрипта: [SonarQube.block-013.sh](scripts-SonarQube/SonarQube.block-013.sh).

```bash
sudoedit /etc/sysctl.d/99-sonarqube.conf
```

Содержимое:

```text
vm.max_map_count=524288
fs.file-max=131072
```

Применить:

Файл скрипта: [SonarQube.block-014.sh](scripts-SonarQube/SonarQube.block-014.sh).

```bash
sudo sysctl --system
```

Проверить:

Файл скрипта: [SonarQube.block-015.sh](scripts-SonarQube/SonarQube.block-015.sh).

```bash
sysctl vm.max_map_count
```

Файл скрипта: [SonarQube.block-016.sh](scripts-SonarQube/SonarQube.block-016.sh).

```bash
sysctl fs.file-max
```

Ожидается не меньше:

```text
vm.max_map_count = 524288
fs.file-max = 131072
```

Лимиты `nofile=131072` и `nproc=8192` будут заданы непосредственно контейнеру в Compose.

> Не добавлять `SONAR_ES_BOOTSTRAP_CHECKS_DISABLE=true`. Отключение проверок маскирует неправильную настройку хоста и годится только для одноразового демо.

---

## 6. Создать каталог сервиса

Файл скрипта: [SonarQube.block-017.sh](scripts-SonarQube/SonarQube.block-017.sh).

```bash
sudo mkdir -p \
  /srv/sonarqube/data \
  /srv/sonarqube/extensions \
  /srv/sonarqube/logs \
  /srv/sonarqube/backups
```

Официальный контейнер работает непривилегированным пользователем с UID/GID `1000:1000`. Выдать ему права на рабочие каталоги:

Файл скрипта: [SonarQube.block-018.sh](scripts-SonarQube/SonarQube.block-018.sh).

```bash
sudo chown -R 1000:1000 \
  /srv/sonarqube/data \
  /srv/sonarqube/extensions \
  /srv/sonarqube/logs
```

Каталог с конфигурацией и backups оставить под root:

Файл скрипта: [SonarQube.block-019.sh](scripts-SonarQube/SonarQube.block-019.sh).

```bash
sudo chown root:root /srv/sonarqube /srv/sonarqube/backups
```

Файл скрипта: [SonarQube.block-020.sh](scripts-SonarQube/SonarQube.block-020.sh).

```bash
sudo chmod 755 /srv/sonarqube
```

Файл скрипта: [SonarQube.block-021.sh](scripts-SonarQube/SonarQube.block-021.sh).

```bash
sudo chmod 750 /srv/sonarqube/backups
```

Проверить:

Файл скрипта: [SonarQube.block-022.sh](scripts-SonarQube/SonarQube.block-022.sh).

```bash
sudo ls -ld /srv/sonarqube /srv/sonarqube/{data,extensions,logs,backups}
```

---

## 7. Создать роль и базу PostgreSQL

Сначала придумать и сохранить в password manager отдельный длинный пароль. Подходящий вариант можно сгенерировать так:

Файл скрипта: [SonarQube.block-023.sh](scripts-SonarQube/SonarQube.block-023.sh).

```bash
openssl rand -base64 36
```

Base64 из этой команды не содержит `$`, поэтому его безопасно использовать в Compose `.env`. Не публиковать полученное значение в терминальных логах, документации и Git.

Открыть `psql`:

Файл скрипта: [SonarQube.block-024.sh](scripts-SonarQube/SonarQube.block-024.sh).

```bash
sudo docker exec -it postgres-main psql -U postgres
```

Создать роль без административных прав:

```sql
CREATE ROLE sonarqube
  WITH LOGIN
  NOSUPERUSER
  NOCREATEDB
  NOCREATEROLE
  NOREPLICATION;
```

Задать пароль интерактивно:

```sql
\password sonarqube
```

Вставить пароль дважды. Он не появится в SQL history.

Создать отдельную базу:

```sql
CREATE DATABASE sonarqube
  WITH OWNER sonarqube
  TEMPLATE template0
  ENCODING 'UTF8';
```

Ограничить `PUBLIC` и выдать владельцу нужные права:

```sql
REVOKE ALL ON DATABASE sonarqube FROM PUBLIC;
```

```sql
GRANT CONNECT, TEMPORARY ON DATABASE sonarqube TO sonarqube;
```

```sql
\connect sonarqube
```

```sql
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
```

```sql
GRANT USAGE, CREATE ON SCHEMA public TO sonarqube;
```

Проверить:

```sql
\du sonarqube
```

```sql
\l+ sonarqube
```

```sql
\dn+
```

```sql
\q
```

Проверить вход с паролем без вывода секрета в командную строку:

Файл скрипта: [SonarQube.block-025.sh](scripts-SonarQube/SonarQube.block-025.sh).

```bash
sudo docker exec -it postgres-main psql \
  -h 127.0.0.1 -U sonarqube -d sonarqube \
  -c 'select current_user, current_database();'
```

`psql` покажет приглашение `Password for user sonarqube:`. Ввести тот же пароль, который был сохранён в password manager и задан выше через `\password sonarqube`. Во время ввода терминал не показывает ни символы, ни `*` — это нормально.

Этот же пароль далее нужно записать в `/srv/sonarqube/.env` как `SONARQUBE_DB_PASSWORD`.

Если пароль не был сохранён, узнать его из PostgreSQL нельзя. Нужно задать новый:

Файл скрипта: [SonarQube.block-026.sh](scripts-SonarQube/SonarQube.block-026.sh).

```bash
sudo docker exec -it postgres-main psql -U postgres
```

```sql
\password sonarqube
```

```sql
\q
```

Новый пароль сразу сохранить в password manager, использовать для этой проверки и позднее записать в `.env`.

Ожидается `sonarqube | sonarqube`.

---

## 8. Создать `.env`

Сгенерировать отдельный JWT-secret для сохранения пользовательских сессий после перезапуска:

Файл скрипта: [SonarQube.block-027.sh](scripts-SonarQube/SonarQube.block-027.sh).

```bash
openssl rand -base64 32
```

Сохранить его отдельно от пароля БД. Затем открыть файл:

Файл скрипта: [SonarQube.block-028.sh](scripts-SonarQube/SonarQube.block-028.sh).

```bash
sudoedit /srv/sonarqube/.env
```

Содержимое, где два значения заменить реальными секретами:

```dotenv
SONARQUBE_HOST=192.168.100.220
SONARQUBE_PORT=9000
SONARQUBE_DB_PASSWORD=REPLACE_WITH_DATABASE_PASSWORD
SONARQUBE_JWT_SECRET=REPLACE_WITH_BASE64_JWT_SECRET
TZ=Asia/Tbilisi
```

Выставить права:

Файл скрипта: [SonarQube.block-029.sh](scripts-SonarQube/SonarQube.block-029.sh).

```bash
sudo chown root:root /srv/sonarqube/.env
```

Файл скрипта: [SonarQube.block-030.sh](scripts-SonarQube/SonarQube.block-030.sh).

```bash
sudo chmod 600 /srv/sonarqube/.env
```

Проверить только имена переменных, не печатая значения:

Файл скрипта: [SonarQube.block-031.sh](scripts-SonarQube/SonarQube.block-031.sh).

```bash
sudo sed -E 's/=.*/=<hidden>/' /srv/sonarqube/.env
```

Файл скрипта: [SonarQube.block-032.sh](scripts-SonarQube/SonarQube.block-032.sh).

```bash
sudo stat -c '%U:%G %a %n' /srv/sonarqube/.env
```

Ожидаемые права: `root:root 600`.

---

## 9. Создать Compose-конфигурацию

Файл скрипта: [SonarQube.block-033.sh](scripts-SonarQube/SonarQube.block-033.sh).

```bash
sudoedit /srv/sonarqube/compose.yaml
```

Содержимое:

```yaml
name: sonarqube

services:
  sonarqube:
    image: sonarqube:26.7.0.124771-community
    container_name: sonarqube
    restart: unless-stopped
    stop_grace_period: 2m

    environment:
      TZ: ${TZ:-Asia/Tbilisi}
      SONAR_JDBC_URL: jdbc:postgresql://postgres-main:5432/sonarqube
      SONAR_JDBC_USERNAME: sonarqube
      SONAR_JDBC_PASSWORD: ${SONARQUBE_DB_PASSWORD:?SONARQUBE_DB_PASSWORD is required}
      SONAR_AUTH_JWTBASE64HS256SECRET: ${SONARQUBE_JWT_SECRET:?SONARQUBE_JWT_SECRET is required}
      SONAR_TELEMETRY_ENABLE: "false"

    ports:
      - "${SONARQUBE_HOST:?SONARQUBE_HOST is required}:${SONARQUBE_PORT:-9000}:9000"

    volumes:
      - /srv/sonarqube/data:/opt/sonarqube/data:Z
      - /srv/sonarqube/extensions:/opt/sonarqube/extensions:Z
      - /srv/sonarqube/logs:/opt/sonarqube/logs:Z
      - /etc/localtime:/etc/localtime:ro

    tmpfs:
      - /tmp:size=256m,mode=1777

    ulimits:
      nofile:
        soft: 131072
        hard: 131072
      nproc: 8192

    mem_limit: 6g
    cpus: 4.0

    healthcheck:
      test:
        - CMD-SHELL
        - >-
          curl --fail --silent --show-error
          http://127.0.0.1:9000/api/system/status
          | grep -q '"status":"UP"'
      interval: 30s
      timeout: 10s
      retries: 10
      start_period: 3m

    logging:
      driver: local
      options:
        max-size: 20m
        max-file: "5"

    networks:
      - sonarqube
      - infrastructure

networks:
  sonarqube:
    name: sonarqube
  infrastructure:
    external: true
```

Почему `/tmp` вынесен в `tmpfs`: SonarQube 26.1+ нужен доступ на чтение и запись в `/tmp` для Java attach socket. Эти временные данные не должны переживать перезапуск.

Права на Compose-файл:

Файл скрипта: [SonarQube.block-034.sh](scripts-SonarQube/SonarQube.block-034.sh).

```bash
sudo chown root:root /srv/sonarqube/compose.yaml
```

Файл скрипта: [SonarQube.block-035.sh](scripts-SonarQube/SonarQube.block-035.sh).

```bash
sudo chmod 600 /srv/sonarqube/compose.yaml
```

Проверить синтаксис и итоговую конфигурацию. Вторая команда покажет раскрытые secrets, поэтому её вывод никуда не отправлять:

Файл скрипта: [SonarQube.block-036.sh](scripts-SonarQube/SonarQube.block-036.sh).

```bash
cd /srv/sonarqube
```

Файл скрипта: [SonarQube.block-037.sh](scripts-SonarQube/SonarQube.block-037.sh).

```bash
sudo docker compose config -q
```

Файл скрипта: [SonarQube.block-038.sh](scripts-SonarQube/SonarQube.block-038.sh).

```bash
sudo docker compose config >/dev/null
```

Проверить закреплённый образ:

Файл скрипта: [SonarQube.block-039.sh](scripts-SonarQube/SonarQube.block-039.sh).

```bash
sudo grep -E '^    image:' /srv/sonarqube/compose.yaml
```

---

## 10. Запустить SonarQube

Скачать образ:

Файл скрипта: [SonarQube.block-040.sh](scripts-SonarQube/SonarQube.block-040.sh).

```bash
cd /srv/sonarqube
```

Файл скрипта: [SonarQube.block-041.sh](scripts-SonarQube/SonarQube.block-041.sh).

```bash
sudo docker compose pull
```

Запустить:

Файл скрипта: [SonarQube.block-042.sh](scripts-SonarQube/SonarQube.block-042.sh).

```bash
sudo docker compose up -d
```

Первый запуск обычно занимает несколько минут: создаётся схема БД и поднимается Elasticsearch.

Следить за состоянием:

Файл скрипта: [SonarQube.block-043.sh](scripts-SonarQube/SonarQube.block-043.sh).

```bash
sudo docker compose ps
```

Файл скрипта: [SonarQube.block-044.sh](scripts-SonarQube/SonarQube.block-044.sh).

```bash
sudo docker compose logs -f --tail=200 sonarqube
```

Остановить просмотр логов: `Ctrl+C`. Это не останавливает контейнер.

Когда сервис готов, в логах появляется сообщение о штатном запуске, а статус контейнера становится `healthy`.

Проверить API с сервера:

Файл скрипта: [SonarQube.block-045.sh](scripts-SonarQube/SonarQube.block-045.sh).

```bash
curl -fsS http://192.168.100.220:9000/api/system/status
```

Файл скрипта: [SonarQube.block-046.sh](scripts-SonarQube/SonarQube.block-046.sh).

```bash
curl -fsS http://192.168.100.220:9000/api/server/version
```

Ожидается статус `UP` и версия `26.7.0.124771`.

Проверить публикацию порта:

Файл скрипта: [SonarQube.block-047.sh](scripts-SonarQube/SonarQube.block-047.sh).

```bash
sudo ss -lntp | grep -E '192\.168\.100\.220:9000\b'
```

Файл скрипта: [SonarQube.block-048.sh](scripts-SonarQube/SonarQube.block-048.sh).

```bash
sudo docker port sonarqube
```

Проверить обе Docker-сети:

Файл скрипта: [SonarQube.block-049.sh](scripts-SonarQube/SonarQube.block-049.sh).

```bash
sudo docker inspect -f '{{json .NetworkSettings.Networks}}' sonarqube
```

---

## 11. Первоначальная настройка в браузере

Открыть:

```text
http://192.168.100.220:9000
```

Первый вход:

```text
login:    admin
password: admin
```

SonarQube потребует сразу заменить пароль. Использовать уникальный длинный пароль и сохранить его в password manager.

После входа:

1. Открыть **Administration → Configuration → General Settings → General**.
2. Установить **Server base URL** в `http://192.168.100.220:9000`.
3. В разделе безопасности включить обязательную аутентификацию, чтобы anonymous user не видел проекты.
4. Не устанавливать сторонние плагины без конкретной необходимости и проверки совместимости с закреплённой версией.

После появления Caddy/HTTPS значение Server base URL нужно заменить на внешний HTTPS URL. Внутреннее обращение Jenkins по `http://sonarqube:9000` при этом останется прежним.

### 11.1. Создать технического пользователя Jenkins

Не использовать `admin` для анализа.

1. Открыть вкладку **Administration** и в самой левой вертикальной панели нажать значок **щита** — это отдельный административный раздел **Security**. Затем открыть **Users**. Не выбирать пункт **Security** внутри списка **General settings**: там находятся настройки безопасности, а не пользователи. Если подписи разделов скрыты, нажать кнопку раскрытия боковой панели в левом верхнем углу.
2. Создать локального пользователя `jenkins-sonar` с уникальным случайным паролем.
3. Выдать ему глобальное право **Execute Analysis**.
4. Если проекты будут создаваться первым scan, временно или постоянно выдать **Create Projects**. Более строгий вариант — заранее создать проекты администратором и это право не выдавать.
5. Войти как `jenkins-sonar`, открыть **My Account → Security**.
6. Создать user token с понятным именем, например `jenkins-elitebook`.
7. Скопировать токен сразу в password manager: повторно SonarQube его не покажет.

User token технической непривилегированной учётной записи удобен для нескольких проектов `main/dev`. Когда проектов станет много или появятся другие пользователи, можно перейти на отдельные project analysis tokens и разные Jenkins credentials.

### 11.2. Технический пользователь для агента (read-only)

Отдельная учётная запись, только для чтения отчётов через REST API (Quality Gate, метрики, issues). Не путать с `jenkins-sonar` из 11.1 — тому нужен **Execute Analysis** для запуска сканов, этому нельзя давать ничего, кроме просмотра.

1. **Administration → Security → Users** (тот же путь, что в 11.1, шаг 1).
2. Создать локального пользователя `agent` с уникальным случайным паролем.
3. Явных прав на проект скорее всего выдавать не нужно. `Browse` и `See Source Code` показываются на странице проекта (**Project Settings → Permissions**) только для **Private** проектов — если проект **Public**, эти права там не отображаются вообще, потому что любой залогиненный пользователь инстанса и так может просматривать публичный проект и его метрики. Проверить видимость: **Administration → Projects → Management**, бейдж `Public`/`Private` у проекта. Если `Public` — этот шаг пропускается, доступа на чтение через API достаточно от одного факта существования учётки `agent`. Если `Private` — на странице проекта появятся чекбоксы `Browse`/`See Source Code`, отметить только `Browse`. В любом случае не отмечать **Execute Analysis**, **Administer**, **Administer Issues**, **Administer Security Hotspots**, **Administer Architecture** — эти права `agent` не нужны ни при какой видимости проекта.
4. Войти как `agent`, открыть **My Account → Security**.
5. Создать user token, например `agent-readonly`.
6. Токен не хранится в этом репозитории и не коммитится. Его кладут на машине, где работает Claude Code, в `~/.claude/secrets/sonar-readonly.token` (`chmod 600`), либо передают через переменную окружения `SONAR_TOKEN` перед запуском скрипта.

Использование — скрипт `sonar-report.sh` в этой же папке:

Файл скрипта: [SonarQube.block-050.sh](scripts-SonarQube/SonarQube.block-050.sh).

```bash
preparation/3-sonarqube/sonar-report.sh notifyme-backend-dev
```

Печатает статус Quality Gate, ключевые метрики и открытые issues без захода в веб-интерфейс. Подробный разбор для агента — `NotifyMe-Sonar-Skill.md`.

---

## 12. Подключить сервер к Jenkins

Этот раздел только соединяет Jenkins и SonarQube. Конкретный scanner, coverage format, project keys и stages Jenkinsfile настраиваются отдельно для каждого стека.

### 12.1. Установить Jenkins plugin

В Jenkins открыть:

```text
Manage Jenkins → Plugins → Available plugins
```

Найти и установить:

```text
SonarQube Scanner
```

`Docker Pipeline` для самой интеграции SonarQube не обязателен. Scanner можно запускать build tool проекта или отдельным Docker-контейнером на Jenkins agent.

### 12.2. Сохранить токен в Jenkins Credentials

Открыть:

```text
Manage Jenkins → Credentials → System → Global credentials → Add Credentials
```

Создать:

```text
Kind:        Secret text
Secret:      токен jenkins-sonar
ID:          sonarqube-jenkins-token
Description: SonarQube analysis token
```

### 12.3. Добавить SonarQube server

Открыть:

```text
Manage Jenkins → System → SonarQube servers
```

Добавить сервер:

```text
Name:                        SonarQube
Server URL:                  http://sonarqube:9000
Server authentication token: sonarqube-jenkins-token
```

Имя `SonarQube` регистрозависимо для Jenkinsfile. URL намеренно использует имя контейнера во внутренней сети, а не LAN IP.

### 12.4. Проверить связь из Jenkins agent

На Fedora-сервере:

Файл скрипта: [SonarQube.block-051.sh](scripts-SonarQube/SonarQube.block-051.sh).

```bash
cd /srv/jenkins
```

Файл скрипта: [SonarQube.block-052.sh](scripts-SonarQube/SonarQube.block-052.sh).

```bash
sudo docker compose --profile agent exec jenkins-agent \
  curl -fsS http://sonarqube:9000/api/system/status
```

Ожидается JSON со статусом `UP`.

Если в образе agent нет `curl`, выполнить независимую сетевую проверку:

Файл скрипта: [SonarQube.block-053.sh](scripts-SonarQube/SonarQube.block-053.sh).

```bash
sudo docker run --rm --network infrastructure curlimages/curl:8.16.0 \
  -fsS http://sonarqube:9000/api/system/status
```

### 12.5. Настроить webhook для Quality Gate

Метод Jenkins `waitForQualityGate` не должен постоянно опрашивать SonarQube. После обработки SonarQube отправляет результат на Jenkins webhook.

Сначала сгенерировать и сохранить отдельный secret длиной больше 16 символов:

Файл скрипта: [SonarQube.block-054.sh](scripts-SonarQube/SonarQube.block-054.sh).

```bash
openssl rand -base64 32
```

Добавить его в Jenkins Credentials как `Secret text`, например с ID:

```text
sonarqube-webhook-secret
```

В настройках SonarQube server в Jenkins открыть **Advanced** и выбрать этот credential в поле **Webhook Secret**.

Затем в SonarQube открыть:

```text
Administration → Configuration → Webhooks → Create
```

Заполнить:

```text
Name:   Jenkins
URL:    http://jenkins:8080/sonarqube-webhook/
Secret: тот же webhook secret
```

`jenkins` здесь не является пользовательским alias Fedora или именем для клиентов в LAN. Это штатное DNS-имя контейнера `jenkins` внутри общей Docker-сети `infrastructure`, аналогично уже используемому адресу `postgres-main:5432`. Никаких записей в `/etc/hosts`, локальном DNS или дополнительных Docker network aliases для него не создаётся.

Снаружи Docker, с рабочего компьютера, Jenkins по-прежнему открывается только по утверждённому LAN-адресу `http://192.168.100.220:8080`. Для container-to-container связи внутреннее имя предпочтительнее: трафик не выходит на host-порт и не зависит от LAN IP ноутбука.

Завершающий `/` в webhook URL обязателен. Jenkins controller и SonarQube уже состоят в `infrastructure`, поэтому публикация дополнительного порта не нужна.

После первого анализа открыть webhook и проверить последнюю delivery: HTTP status должен быть `200`.

---

## 13. Что будет в следующем Jenkinsfile

Для каждого приложения pipeline должен:

1. сделать полный Git checkout, а не shallow clone;
2. собрать приложение;
3. запустить тесты и сформировать coverage report;
4. выбрать project key по `BRANCH_NAME` или `GIT_BRANCH`;
5. запустить подходящий scanner без `sonar.branch.name`;
6. вызвать `waitForQualityGate abortPipeline: true`;
7. выполнять package/deploy только после успешного Quality Gate.

Минимальное отображение:

```text
main -> <application>-main
dev  -> <application>-dev
остальные ветки -> анализ пропускается
```

Точный вызов зависит от проекта:

- Maven: `sonar:sonar`;
- Gradle: plugin `org.sonarqube`;
- .NET: `dotnet sonarscanner begin/build/test/end`;
- JavaScript/TypeScript и другие стеки: SonarScanner CLI либо соответствующий scanner.

Не добавлять токен непосредственно в shell-команду или Jenkinsfile: его должен подставлять Jenkins Credentials/`withSonarQubeEnv`.

---

## 14. Повседневное управление

Файл скрипта: [SonarQube.block-055.sh](scripts-SonarQube/SonarQube.block-055.sh).

```bash
cd /srv/sonarqube
```

Состояние:

Файл скрипта: [SonarQube.block-056.sh](scripts-SonarQube/SonarQube.block-056.sh).

```bash
sudo docker compose ps
```

Файл скрипта: [SonarQube.block-057.sh](scripts-SonarQube/SonarQube.block-057.sh).

```bash
curl -fsS http://192.168.100.220:9000/api/system/status
```

Логи:

Файл скрипта: [SonarQube.block-058.sh](scripts-SonarQube/SonarQube.block-058.sh).

```bash
sudo docker compose logs --tail=200 sonarqube
```

Файл скрипта: [SonarQube.block-059.sh](scripts-SonarQube/SonarQube.block-059.sh).

```bash
sudo tail -n 200 /srv/sonarqube/logs/sonar.log
```

Файл скрипта: [SonarQube.block-060.sh](scripts-SonarQube/SonarQube.block-060.sh).

```bash
sudo tail -n 200 /srv/sonarqube/logs/web.log
```

Файл скрипта: [SonarQube.block-061.sh](scripts-SonarQube/SonarQube.block-061.sh).

```bash
sudo tail -n 200 /srv/sonarqube/logs/ce.log
```

Файл скрипта: [SonarQube.block-062.sh](scripts-SonarQube/SonarQube.block-062.sh).

```bash
sudo tail -n 200 /srv/sonarqube/logs/es.log
```

Перезапуск:

Файл скрипта: [SonarQube.block-063.sh](scripts-SonarQube/SonarQube.block-063.sh).

```bash
sudo docker compose restart sonarqube
```

Остановка и запуск:

Файл скрипта: [SonarQube.block-064.sh](scripts-SonarQube/SonarQube.block-064.sh).

```bash
sudo docker compose stop
```

Файл скрипта: [SonarQube.block-065.sh](scripts-SonarQube/SonarQube.block-065.sh).

```bash
sudo docker compose start
```

Остановить и удалить только контейнер и обычную Compose-сеть, сохранив bind-mounted данные:

Файл скрипта: [SonarQube.block-066.sh](scripts-SonarQube/SonarQube.block-066.sh).

```bash
sudo docker compose down
```

> Не использовать `docker compose down -v`, `docker volume prune` и бездумный `docker system prune`. База находится в отдельном PostgreSQL, но удаление Docker-данных может повредить другие сервисы инфраструктуры.

Нагрузка:

Файл скрипта: [SonarQube.block-067.sh](scripts-SonarQube/SonarQube.block-067.sh).

```bash
sudo docker stats sonarqube --no-stream
```

Файл скрипта: [SonarQube.block-068.sh](scripts-SonarQube/SonarQube.block-068.sh).

```bash
sudo du -sh /srv/sonarqube/{data,extensions,logs}
```

---

## 15. Backup и восстановление

### 15.1. Что является источником истины

Главный backup SonarQube — PostgreSQL database `sonarqube`. Индекс Elasticsearch в `/srv/sonarqube/data` является производным и может быть перестроен из БД.

Также сохраняются:

- `/srv/sonarqube/compose.yaml`;
- `/srv/sonarqube/.env`;
- `/srv/sonarqube/extensions`, если позже появятся совместимые сторонние plugins.

Логи и Elasticsearch index не являются обязательной частью backup.

### 15.2. Сделать database dump

Создать dump в существующем каталоге backups PostgreSQL:

Файл скрипта: [SonarQube.block-069.sh](scripts-SonarQube/SonarQube.block-069.sh).

```bash
sudo sh -c 'docker exec postgres-main pg_dump \
  -U postgres \
  --format=custom \
  --create \
  sonarqube \
  > /srv/postgres-main/backups/sonarqube-$(date +%F-%H%M%S).dump'
```

Проверить файл:

Файл скрипта: [SonarQube.block-070.sh](scripts-SonarQube/SonarQube.block-070.sh).

```bash
sudo ls -lh /srv/postgres-main/backups/sonarqube-*.dump
```

Сделать dump ролей, если он ещё не входит в общий backup PostgreSQL:

Файл скрипта: [SonarQube.block-071.sh](scripts-SonarQube/SonarQube.block-071.sh).

```bash
sudo sh -c 'docker exec postgres-main pg_dumpall \
  -U postgres \
  --globals-only \
  > /srv/postgres-main/backups/globals-$(date +%F-%H%M%S).sql'
```

### 15.3. Сохранить конфигурацию

Файл скрипта: [SonarQube.block-072.sh](scripts-SonarQube/SonarQube.block-072.sh).

```bash
cd /srv/sonarqube
```

Файл скрипта: [SonarQube.block-073.sh](scripts-SonarQube/SonarQube.block-073.sh).

```bash
sudo tar -czf "/srv/sonarqube/backups/sonarqube-config-$(date +%F-%H%M%S).tar.gz" \
  compose.yaml .env extensions
```

Backup с `.env` содержит secrets. Он должен оставаться зашифрованным или находиться только на доверенном носителе с ограниченным доступом.

Проверить архив без распаковки:

Файл скрипта: [SonarQube.block-074.sh](scripts-SonarQube/SonarQube.block-074.sh).

```bash
sudo tar -tzf "$(sudo find /srv/sonarqube/backups -maxdepth 1 -name 'sonarqube-config-*.tar.gz' -printf '%T@ %p\n' | sort -nr | head -n1 | cut -d' ' -f2-)"
```

Полное восстановление выполнять отдельной процедурой: остановить SonarQube, восстановить роль и БД, вернуть конфигурацию/extensions, очистить только восстановимый Elasticsearch index `data/es8`, затем запустить SonarQube и дождаться переиндексации. Перед этой операцией отдельно проверить абсолютный путь и наличие свежего dump.

---

## 16. Обновление SonarQube

Нельзя заменять точный тег на `latest` и нельзя обновляться без backup БД.

Перед обновлением:

1. прочитать release notes и update path;
2. убедиться, что новая версия поддерживает PostgreSQL 17 и установленную Java внутри образа;
3. проверить совместимость дополнительных plugins;
4. сделать и проверить dump БД;
5. сохранить текущий `compose.yaml` и exact tag.

Затем:

Файл скрипта: [SonarQube.block-075.sh](scripts-SonarQube/SonarQube.block-075.sh).

```bash
cd /srv/sonarqube
```

Файл скрипта: [SonarQube.block-076.sh](scripts-SonarQube/SonarQube.block-076.sh).

```bash
sudo docker compose stop sonarqube
```

Файл скрипта: [SonarQube.block-077.sh](scripts-SonarQube/SonarQube.block-077.sh).

```bash
sudoedit /srv/sonarqube/compose.yaml
```

Файл скрипта: [SonarQube.block-078.sh](scripts-SonarQube/SonarQube.block-078.sh).

```bash
sudo docker compose pull
```

Файл скрипта: [SonarQube.block-079.sh](scripts-SonarQube/SonarQube.block-079.sh).

```bash
sudo docker compose up -d
```

Файл скрипта: [SonarQube.block-080.sh](scripts-SonarQube/SonarQube.block-080.sh).

```bash
sudo docker compose logs -f --tail=200 sonarqube
```

Если новая версия требует migration, открыть:

```text
http://192.168.100.220:9000/setup
```

После запуска проверить:

Файл скрипта: [SonarQube.block-081.sh](scripts-SonarQube/SonarQube.block-081.sh).

```bash
curl -fsS http://192.168.100.220:9000/api/system/status
```

Файл скрипта: [SonarQube.block-082.sh](scripts-SonarQube/SonarQube.block-082.sh).

```bash
curl -fsS http://192.168.100.220:9000/api/server/version
```

При переходе между календарными годами Community Build может требовать промежуточную декабрьскую версию. Update path всегда перепроверять по документации перед изменением тега.

---

## 17. Диагностика

### 17.1. Контейнер сразу перезапускается

Файл скрипта: [SonarQube.block-083.sh](scripts-SonarQube/SonarQube.block-083.sh).

```bash
cd /srv/sonarqube
```

Файл скрипта: [SonarQube.block-084.sh](scripts-SonarQube/SonarQube.block-084.sh).

```bash
sudo docker compose ps -a
```

Файл скрипта: [SonarQube.block-085.sh](scripts-SonarQube/SonarQube.block-085.sh).

```bash
sudo docker compose logs --tail=300 sonarqube
```

Частые причины:

- `vm.max_map_count` ниже `524288`;
- недостаточно памяти;
- каталоги bind mount недоступны UID `1000`;
- неправильный пароль или недоступна БД;
- контейнер не подключён к `infrastructure`;
- порт `9000` уже занят.

### 17.2. Ошибка прав на каталогах

Файл скрипта: [SonarQube.block-086.sh](scripts-SonarQube/SonarQube.block-086.sh).

```bash
sudo ls -ldZ /srv/sonarqube/{data,extensions,logs}
```

Файл скрипта: [SonarQube.block-087.sh](scripts-SonarQube/SonarQube.block-087.sh).

```bash
sudo chown -R 1000:1000 /srv/sonarqube/{data,extensions,logs}
```

В Compose у bind mounts должен оставаться SELinux suffix `:Z`.

### 17.3. Ошибка подключения к PostgreSQL

Проверить DNS и TCP из той же сети:

Файл скрипта: [SonarQube.block-088.sh](scripts-SonarQube/SonarQube.block-088.sh).

```bash
sudo docker run --rm --network infrastructure postgres:17-alpine \
  pg_isready -h postgres-main -p 5432 -U sonarqube -d sonarqube
```

Проверить, что значение пароля в `.env` совпадает с паролем роли. Сам пароль в чат и логи не выводить.

### 17.4. Web UI работает, но health status `unhealthy`

Посмотреть вывод встроенной проверки:

Файл скрипта: [SonarQube.block-089.sh](scripts-SonarQube/SonarQube.block-089.sh).

```bash
sudo docker inspect --format '{{json .State.Health}}' sonarqube
```

Файл скрипта: [SonarQube.block-090.sh](scripts-SonarQube/SonarQube.block-090.sh).

```bash
sudo docker exec sonarqube sh -c \
  'curl -fsS http://127.0.0.1:9000/api/system/status'
```

Во время запуска API закономерно возвращает `STARTING`. После миграции и старта Elasticsearch ожидается `UP`.

### 17.5. Jenkins не видит SonarQube

Файл скрипта: [SonarQube.block-091.sh](scripts-SonarQube/SonarQube.block-091.sh).

```bash
sudo docker network inspect infrastructure
```

Файл скрипта: [SonarQube.block-092.sh](scripts-SonarQube/SonarQube.block-092.sh).

```bash
sudo docker exec jenkins getent hosts sonarqube
```

Файл скрипта: [SonarQube.block-093.sh](scripts-SonarQube/SonarQube.block-093.sh).

```bash
sudo docker exec sonarqube getent hosts jenkins
```

Оба контейнера должны присутствовать в сети. URL в Jenkins: `http://sonarqube:9000`, webhook в SonarQube: `http://jenkins:8080/sonarqube-webhook/`.

### 17.6. Анализ загрузился, но coverage равен нулю

SonarQube не запускает тесты вместо Jenkins. Проверить:

- тесты действительно выполняются до scanner;
- coverage report создан в workspace Jenkins agent;
- scanner получает правильный путь к отчёту;
- формат отчёта поддерживается языковым analyzer;
- путь существует внутри того же контейнера/рабочего каталога, где запускается scanner.

### 17.7. Quality Gate в Jenkins завис

Проверить:

- установлен plugin `SonarQube Scanner`;
- Jenkins URL в webhook заканчивается на `/sonarqube-webhook/`;
- webhook delivery вернул HTTP `200`;
- secret одинаков в SonarQube и Jenkins;
- `waitForQualityGate` выполняется после анализа и не удерживает build executor;
- Jenkins controller доступен SonarQube по имени `jenkins` в сети `infrastructure`.

Если Jenkins пишет:

```text
The incoming webhook didn't match the configured webhook secret
Pipeline aborted due to failed webhook verification
```

Сетевое соединение уже работает, но secret в SonarQube не совпадает со значением Jenkins credential. Синхронизировать их безопаснее ротацией:

1. На Fedora выполнить `openssl rand -base64 32` и скопировать показанное значение.
2. Обновить **Secret** существующего Jenkins credential `sonarqube-webhook-secret`, сохранив прежний ID.
3. Проверить его выбор в **Manage Jenkins → System → SonarQube installations → SonarQube → Advanced → Webhook Secret**.
4. В **SonarQube → Administration → Configuration → Webhooks** обновить secret webhook `Jenkins` тем же значением либо пересоздать только этот webhook.
5. Проверить, что нет второго global или project webhook на тот же URL со старым secret.
6. Запустить новую Jenkins build и проверить HTTP `200` у новой webhook delivery.

`sonarqube-jenkins-token` сюда не вставлять: он предназначен для аутентификации scanner, а не для проверки webhook.

---

## 18. Контрольная точка завершения

Установка считается завершённой, когда одновременно выполнено следующее:

- `vm.max_map_count >= 524288` и `fs.file-max >= 131072`;
- контейнер `sonarqube` имеет статус `healthy`;
- `/api/system/status` возвращает `UP`;
- версия API соответствует закреплённому Docker-тегу;
- web UI открывается по `http://192.168.100.220:9000`;
- пароль `admin` заменён;
- обязательная аутентификация включена;
- Server base URL заполнен;
- технический пользователь `jenkins-sonar` создан без admin-прав;
- токен хранится в Jenkins Credentials;
- Jenkins обращается к `http://sonarqube:9000`;
- webhook создан с secret и URL с завершающим `/`;
- сделан первый проверенный dump базы `sonarqube`;
- после перезагрузки Fedora контейнер вернулся в `healthy`.

Проверка после reboot:

Файл скрипта: [SonarQube.block-094.sh](scripts-SonarQube/SonarQube.block-094.sh).

```bash
sudo reboot
```

После повторного подключения:

Файл скрипта: [SonarQube.block-095.sh](scripts-SonarQube/SonarQube.block-095.sh).

```bash
sudo docker ps --filter name=sonarqube
```

Файл скрипта: [SonarQube.block-096.sh](scripts-SonarQube/SonarQube.block-096.sh).

```bash
curl -fsS http://192.168.100.220:9000/api/system/status
```

Файл скрипта: [SonarQube.block-097.sh](scripts-SonarQube/SonarQube.block-097.sh).

```bash
sudo docker compose -f /srv/sonarqube/compose.yaml logs --tail=100 sonarqube
```

Старая интеграция Forgejo + Jenkins сохранена как [deprecated-инструкция CI/CD](../4-ci-cd-integration/%5BDeprecated%5D%20Jenkins%20-%20CI-CD-integration.md). Для целевой схемы GitLab CI/CD потребуется отдельная инструкция с собственными project keys, coverage и проверкой Quality Gate.

---

## 19. Официальные источники

- [SonarQube Community Build: server host requirements](https://docs.sonarsource.com/sonarqube-community-build/server-installation/server-host-requirements)
- [Linux pre-installation requirements](https://docs.sonarsource.com/sonarqube-community-build/server-installation/pre-installation/linux)
- [Set up and start the Docker container](https://docs.sonarsource.com/sonarqube-community-build/server-installation/from-docker-image/set-up-and-start-container)
- [Installing the database](https://docs.sonarsource.com/sonarqube-community-build/server-installation/installing-the-database)
- [Docker Hub: official SonarQube tags](https://hub.docker.com/_/sonarqube/tags)
- [Analysis overview](https://docs.sonarsource.com/sonarqube-community-build/analyzing-source-code/analysis-overview)
- [Feature comparison](https://docs.sonarsource.com/sonarqube-community-build/feature-comparison-table)
- [Managing tokens](https://docs.sonarsource.com/sonarqube-community-build/user-guide/managing-tokens)
- [Configuring the server base URL](https://docs.sonarsource.com/sonarqube-community-build/instance-administration/server-base-url)
- [Backup and restore](https://docs.sonarsource.com/sonarqube-community-build/server-update-and-maintenance/maintenance/backup-and-restore)
- [Determine the update path](https://docs.sonarsource.com/sonarqube-community-build/server-update-and-maintenance/update/determine-path)
