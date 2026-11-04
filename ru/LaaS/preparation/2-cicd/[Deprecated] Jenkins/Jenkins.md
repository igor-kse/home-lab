# Jenkins: установка controller и локального Docker-agent

> Блоки PowerShell/Bash ниже также сохранены в папке `scripts-Jenkins` рядом с документом; ссылка стоит перед каждым блоком. Это отдельные шаги инструкции, а не единый установщик: соблюдайте порядок, условия, пользователя и рабочий каталог, заменяйте указанные в тексте значения. Для сохранения переменных между шагами запускайте PowerShell-файлы через `. 'полный\путь\файл.ps1'`, Bash-файлы — через `source '/полный/путь/файл.sh'` в той же сессии соответствующей оболочки. Команды `exit`, подключения SSH и вход в WSL сохраняют исходное поведение; следующие шаги выполняйте в оболочке, указанной в тексте. Конфигурации, вывод команд и прочие блоки не являются скриптами. Архивные документы остаются архивными.

## 1. Цель и итоговая схема

Эта инструкция поднимает Jenkins на Fedora-ноутбуке `elitebook-server` для локальных pet-проектов.

Итоговая схема:

```text
Рабочий компьютер
  |
  `-- HTTP: http://192.168.100.220:8080
                      |
                      v
              Jenkins controller
              executors: 0
              JENKINS_HOME:
              /srv/jenkins/home
                      |
                      | WebSocket внутри Docker-сети
                      v
              Jenkins Docker agent
              executors: 1
              workspace:
              /srv/jenkins/agent
                      |
                      | /var/run/docker.sock
                      v
              Docker daemon Fedora-хоста
                      |
                      +-- build containers
                      +-- Docker images
                      `-- локальный deploy

Docker network: infrastructure
  +-- Forgejo
  +-- Jenkins controller
  +-- Jenkins agent
  `-- SonarQube, позднее
```

Jenkins controller хранит конфигурацию, credentials, плагины и историю сборок, но сам pipeline-задачи не выполняет. Сборки выполняет отдельный inbound agent, который подключается к controller по WebSocket.

Такое разделение не превращает любую сборку в процесс с прямым доступом к `/var/jenkins_home`. Docker socket получает только agent. Порт Jenkins для inbound agents `50000/tcp` не публикуется и не включается: WebSocket работает через обычный HTTP-порт Jenkins.

Данные сохраняются на Fedora-хосте вне контейнеров:

```text
/srv/jenkins/home             JENKINS_HOME: конфигурация, plugins, jobs, credentials
/srv/jenkins/agent            workspace локального build-agent
/srv/jenkins/backups          локальные контрольные backup-копии
/srv/jenkins/compose.yaml
/srv/jenkins/Dockerfile.agent
/srv/jenkins/.env             LAN IP, порт, Docker GID и secret агента
```

Используется Jenkins `2.568.1 LTS` на Java 21. Версия controller закреплена точным Docker-тегом `jenkins/jenkins:2.568.1-jdk21`. Локальный agent основан на закреплённой версии официального inbound-agent `jenkins/inbound-agent:3384.v60d89463d9e0-1-jdk21`.

Инструкция проверена по официальной документации, актуальной на **4 августа 2026 года**.

> Все команды выполняются на Fedora-сервере через SSH. Docker используется через `sudo`.

Сводная таблица host- и container-портов: [реестр инфраструктурных портов](../../../Ports.md).

---

## 2. Принятые решения и границы безопасности

### 2.1. Почему Docker Compose, а не RPM

Jenkins можно установить пакетом Fedora/RPM, но в текущей инфраструктуре выбран Docker Compose:

- тот же способ эксплуатации уже используется для `postgres-main` и Forgejo;
- версия Jenkins и Java явно закреплена;
- `JENKINS_HOME` отделён от образа;
- controller и agent обновляются независимо;
- восстановление не зависит от состояния системного RPM-пакета;
- Docker CLI устанавливается только в образ agent, а не в controller.

### 2.2. Почему controller и agent разделены

Официальная документация Jenkins не рекомендует выполнять builds на built-in node. Pipeline-код способен запускать произвольные процессы, читать доступные файлы и исчерпывать CPU/RAM. Поэтому:

```text
controller: 0 executors
agent:      1 executor
```

Один executor — безопасный старт для ноутбука. Второй executor добавлять только после наблюдения за CPU, RAM, температурой и дисковым I/O реальных проектов.

### 2.3. Что означает доступ к Docker socket

Файл `/var/run/docker.sock` даёт Jenkins agent фактически административный доступ к Fedora-хосту. Pipeline с доступом к Docker может:

- запустить privileged-контейнер;
- примонтировать файловую систему хоста;
- читать или изменять данные других контейнеров;
- остановить инфраструктурные сервисы;
- получить root-эквивалентный доступ к серверу.

Поэтому для этой установки действуют правила:

- Jenkins доступен только из доверенной LAN, позднее — LAN/VPN;
- самостоятельная регистрация пользователей выключена;
- anonymous access выключен;
- право изменять jobs и Jenkinsfile получает только владелец сервера;
- недоверенные pull requests автоматически не собираются;
- secrets хранятся в Jenkins Credentials, а не в Jenkinsfile;
- controller не получает Docker socket;
- pipeline deploy должен обращаться только к явно названному Compose-проекту;
- команды массового удаления Docker-контейнеров и volumes в pipeline запрещены.

Разделение на controller и agent защищает `JENKINS_HOME` от обычной ошибки сборки, но не делает Docker socket безопасным. Для личного локального CI это осознанный компромисс ради Docker-based builds и deploy на тот же сервер.

### 2.4. Что пока не входит в установку

Эта инструкция не настраивает:

- Forgejo webhook и конкретные jobs;
- Jenkinsfile pet-проектов;
- SonarQube и Quality Gate;
- Caddy и HTTPS;
- внешний доступ через VPN/VPS;
- автоматический backup по расписанию;
- Configuration as Code;
- container registry.

Эти слои добавляются после успешной контрольной точки Jenkins.

---

## 3. Контрольная точка перед установкой

### 3.1. Проверить время, диск и память

Файл скрипта: [Jenkins.block-001.sh](scripts-Jenkins/Jenkins.block-001.sh).

```bash
hostnamectl
```

Файл скрипта: [Jenkins.block-002.sh](scripts-Jenkins/Jenkins.block-002.sh).

```bash
timedatectl
```

Файл скрипта: [Jenkins.block-003.sh](scripts-Jenkins/Jenkins.block-003.sh).

```bash
free -h
```

Файл скрипта: [Jenkins.block-004.sh](scripts-Jenkins/Jenkins.block-004.sh).

```bash
df -h / /srv /var/lib/docker
```

Ожидается:

- сервер — Fedora headless;
- часовой пояс — `Asia/Tbilisi`;
- RAM соответствует конфигурации ноутбука;
- свободно не менее `150–200 GB`, как принято в [Headless Server Baseline](../../../../Headless%20Server%20Baseline.md);
- файловая система не заполнена более чем на 85–90%.

Jenkins controller сам по себе не является тяжёлым сервисом. Основной рост диска создают workspaces, build history, artifacts, Docker images и build cache.

### 3.2. Проверить LAN IP и порт

Файл скрипта: [Jenkins.block-005.sh](scripts-Jenkins/Jenkins.block-005.sh).

```bash
ip -br -4 addr
```

Для текущего сервера используется:

```text
192.168.100.220
```

Проверить, что порт `8080/tcp` свободен:

Файл скрипта: [Jenkins.block-006.sh](scripts-Jenkins/Jenkins.block-006.sh).

```bash
sudo ss -lntp | grep -E ':8080\b' || true
```

Проверить публикации Docker:

Файл скрипта: [Jenkins.block-007.sh](scripts-Jenkins/Jenkins.block-007.sh).

```bash
sudo docker ps --format 'table {{.Names}}\t{{.Ports}}'
```

Если порт занят, остановиться и определить владельца. Не менять Jenkins на случайный порт без одновременного обновления [Ports.md](../../../Ports.md).

Желательно закрепить `192.168.100.220` за ноутбуком в DHCP-настройках роутера.

### 3.3. Проверить Docker prerequisites

До установки Jenkins должна быть полностью выполнена инструкция [Docker Engine: установка и проверка](../../0-server-initial/Docker.md).

Файл скрипта: [Jenkins.block-008.sh](scripts-Jenkins/Jenkins.block-008.sh).

```bash
sudo docker version
```

Файл скрипта: [Jenkins.block-009.sh](scripts-Jenkins/Jenkins.block-009.sh).

```bash
sudo docker compose version
```

Файл скрипта: [Jenkins.block-010.sh](scripts-Jenkins/Jenkins.block-010.sh).

```bash
sudo docker buildx version
```

Файл скрипта: [Jenkins.block-011.sh](scripts-Jenkins/Jenkins.block-011.sh).

```bash
sudo systemctl is-enabled docker
```

Файл скрипта: [Jenkins.block-012.sh](scripts-Jenkins/Jenkins.block-012.sh).

```bash
sudo systemctl is-active docker
```

Ожидается:

- Docker показывает секции Client и Server;
- доступны Compose и Buildx;
- `docker.service` — `enabled` и `active`.

### 3.4. Проверить инфраструктурную Docker-сеть

Сеть `infrastructure` уже создаётся при установке `postgres-main` и используется Forgejo.

Файл скрипта: [Jenkins.block-013.sh](scripts-Jenkins/Jenkins.block-013.sh).

```bash
sudo docker network inspect infrastructure >/dev/null && echo infrastructure-network-ok
```

Файл скрипта: [Jenkins.block-014.sh](scripts-Jenkins/Jenkins.block-014.sh).

```bash
sudo docker network inspect infrastructure --format '{{.Internal}}'
```

Ожидается:

```text
infrastructure-network-ok
true
```

Не создавать вторую сеть с похожим именем. Jenkins Compose подключается к существующей сети как к `external`.

### 3.5. Проверить Forgejo

Forgejo не является техническим prerequisite для запуска UI Jenkins, но должен быть доступен до настройки первого pipeline.

Файл скрипта: [Jenkins.block-015.sh](scripts-Jenkins/Jenkins.block-015.sh).

```bash
cd /srv/forgejo && sudo docker compose ps
```

Файл скрипта: [Jenkins.block-016.sh](scripts-Jenkins/Jenkins.block-016.sh).

```bash
curl -sS -o /dev/null -w 'HTTP %{http_code}\n' http://192.168.100.220:3000/
```

Допустимый HTTP-код — `200`, `302` или `303`.

---

## 4. Создать каталоги Jenkins

Файл скрипта: [Jenkins.block-017.sh](scripts-Jenkins/Jenkins.block-017.sh).

```bash
sudo mkdir -p /srv/jenkins/home /srv/jenkins/agent /srv/jenkins/backups
```

Официальные образы Jenkins используют UID/GID `1000:1000`:

Файл скрипта: [Jenkins.block-018.sh](scripts-Jenkins/Jenkins.block-018.sh).

```bash
sudo chown -R 1000:1000 /srv/jenkins/home /srv/jenkins/agent
```

Файл скрипта: [Jenkins.block-019.sh](scripts-Jenkins/Jenkins.block-019.sh).

```bash
sudo chmod 750 /srv/jenkins/home /srv/jenkins/agent
```

Backup-каталог оставить под управлением root:

Файл скрипта: [Jenkins.block-020.sh](scripts-Jenkins/Jenkins.block-020.sh).

```bash
sudo chown root:root /srv/jenkins/backups
```

Файл скрипта: [Jenkins.block-021.sh](scripts-Jenkins/Jenkins.block-021.sh).

```bash
sudo chmod 700 /srv/jenkins/backups
```

Проверить:

Файл скрипта: [Jenkins.block-022.sh](scripts-Jenkins/Jenkins.block-022.sh).

```bash
sudo ls -ld /srv/jenkins /srv/jenkins/home /srv/jenkins/agent /srv/jenkins/backups
```

Не использовать один и тот же каталог для `JENKINS_HOME` и workspace agent.

---

## 5. Создать локальные параметры

### 5.1. Узнать GID Docker socket

Файл скрипта: [Jenkins.block-023.sh](scripts-Jenkins/Jenkins.block-023.sh).

```bash
sudo stat -c '%g %G %n' /var/run/docker.sock
```

Запомнить первое число. Пример:

```text
994 docker /var/run/docker.sock
```

Число на конкретном сервере может отличаться. Оно добавляется agent как supplemental group, чтобы пользователь `jenkins` мог обращаться к Docker daemon без запуска agent от root.

Если Docker переустановлен или группа изменилась, значение нужно проверить повторно и пересоздать контейнер agent.

### 5.2. Создать `/srv/jenkins/.env`

Файл скрипта: [Jenkins.block-024.sh](scripts-Jenkins/Jenkins.block-024.sh).

```bash
sudoedit /srv/jenkins/.env
```

Вставить, заменив `DOCKER_GID` на фактическое число:

```dotenv
JENKINS_HOST=192.168.100.220
JENKINS_PORT=8080
DOCKER_GID=994
JENKINS_AGENT_SECRET=CHANGE_AFTER_NODE_CREATION
TZ=Asia/Tbilisi
```

На этом этапе `JENKINS_AGENT_SECRET` намеренно содержит заглушку. Настоящий secret появится после создания node через UI Jenkins в разделе 11.

Правила:

- `JENKINS_HOST` — фактический LAN IP ноутбука, не `0.0.0.0`;
- `JENKINS_PORT` — host port Fedora;
- внутри контейнера Jenkins продолжает слушать `8080`;
- не добавлять пробелы вокруг `=`;
- не добавлять `.env` в Git;
- не выводить полный файл после появления agent secret.

Закрыть файл:

Файл скрипта: [Jenkins.block-025.sh](scripts-Jenkins/Jenkins.block-025.sh).

```bash
sudo chmod 600 /srv/jenkins/.env
```

Файл скрипта: [Jenkins.block-026.sh](scripts-Jenkins/Jenkins.block-026.sh).

```bash
sudo stat -c '%a %U:%G %n' /srv/jenkins/.env
```

Ожидается:

```text
600 root:root /srv/jenkins/.env
```

---

## 6. Создать образ локального Docker-agent

Controller использует официальный образ без Docker CLI. Для agent создаётся небольшой производный образ с Git, Docker CLI, Buildx, Compose, `curl` и `jq`.

Файл скрипта: [Jenkins.block-027.sh](scripts-Jenkins/Jenkins.block-027.sh).

```bash
sudoedit /srv/jenkins/Dockerfile.agent
```

Вставить целиком:

```dockerfile
FROM jenkins/inbound-agent:3384.v60d89463d9e0-1-jdk21

USER root

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        git \
        gnupg \
        jq \
        lsb-release \
    && install -m 0755 -d /etc/apt/keyrings \
    && curl -fsSL https://download.docker.com/linux/debian/gpg \
        -o /etc/apt/keyrings/docker.asc \
    && chmod a+r /etc/apt/keyrings/docker.asc \
    && echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian $(. /etc/os-release && echo "$VERSION_CODENAME") stable" \
        > /etc/apt/sources.list.d/docker.list \
    && apt-get update \
    && apt-get install -y --no-install-recommends \
        docker-buildx-plugin \
        docker-ce-cli \
        docker-compose-plugin \
    && rm -rf /var/lib/apt/lists/*

USER jenkins
```

Этот Dockerfile:

- не запускает Docker daemon внутри agent;
- устанавливает только клиент;
- выполняет agent от непривилегированного пользователя `jenkins`;
- обращается к Docker daemon Fedora через socket, подключённый в Compose;
- не содержит credentials и может быть сохранён в backup.

Проверить права:

Файл скрипта: [Jenkins.block-028.sh](scripts-Jenkins/Jenkins.block-028.sh).

```bash
sudo chown root:root /srv/jenkins/Dockerfile.agent
```

Файл скрипта: [Jenkins.block-029.sh](scripts-Jenkins/Jenkins.block-029.sh).

```bash
sudo chmod 644 /srv/jenkins/Dockerfile.agent
```

---

## 7. Создать Docker Compose-конфигурацию

Файл скрипта: [Jenkins.block-030.sh](scripts-Jenkins/Jenkins.block-030.sh).

```bash
sudoedit /srv/jenkins/compose.yaml
```

Вставить целиком:

```yaml
name: jenkins

services:
  jenkins:
    image: jenkins/jenkins:2.568.1-jdk21
    container_name: jenkins
    restart: unless-stopped
    stop_grace_period: 2m
    user: "1000:1000"
    environment:
      TZ: ${TZ:-Asia/Tbilisi}
      JENKINS_JAVA_OPTS: >-
        -Xms512m
        -Xmx2g
        -XX:+UseG1GC
        -Duser.timezone=${TZ:-Asia/Tbilisi}
    volumes:
      - /srv/jenkins/home:/var/jenkins_home:Z
      - /etc/localtime:/etc/localtime:ro
    ports:
      - "${JENKINS_HOST:?set JENKINS_HOST in .env}:${JENKINS_PORT:?set JENKINS_PORT in .env}:8080"
    healthcheck:
      test: ["CMD-SHELL", "curl -fsS http://127.0.0.1:8080/login >/dev/null || exit 1"]
      interval: 15s
      timeout: 5s
      retries: 30
      start_period: 90s
    mem_limit: 3g
    cpus: 2.0
    logging:
      driver: local
      options:
        max-size: 20m
        max-file: "5"
    networks:
      - jenkins
      - infrastructure

  jenkins-agent:
    profiles:
      - agent
    build:
      context: /srv/jenkins
      dockerfile: Dockerfile.agent
      network: host
    image: local/jenkins-agent:3384-jdk21-docker
    container_name: jenkins-agent
    restart: unless-stopped
    init: true
    user: "1000:1000"
    depends_on:
      jenkins:
        condition: service_healthy
    environment:
      TZ: ${TZ:-Asia/Tbilisi}
      JENKINS_URL: http://jenkins:8080/
      JENKINS_AGENT_NAME: docker-agent
      JENKINS_AGENT_WORKDIR: /srv/jenkins/agent
      JENKINS_SECRET: ${JENKINS_AGENT_SECRET}
      JENKINS_WEB_SOCKET: "true"
      JENKINS_JAVA_OPTS: -Duser.timezone=${TZ:-Asia/Tbilisi}
    group_add:
      - "${DOCKER_GID:?set DOCKER_GID in .env}"
    volumes:
      - /srv/jenkins/agent:/srv/jenkins/agent
      - /var/run/docker.sock:/var/run/docker.sock
      - /etc/localtime:/etc/localtime:ro
    security_opt:
      - label=disable
    mem_limit: 2g
    cpus: 2.0
    logging:
      driver: local
      options:
        max-size: 20m
        max-file: "5"
    networks:
      - jenkins
      - infrastructure

networks:
  jenkins:
    name: jenkins
    driver: bridge
  infrastructure:
    external: true
    name: infrastructure
```

Почему agent использует одинаковый путь `/srv/jenkins/agent` внутри контейнера и на Fedora-хосте: Docker Pipeline запускает build-контейнеры через daemon хоста и должен примонтировать workspace по пути, который существует одновременно в agent и на хосте. Разные пути привели бы к пустому или недоступному workspace внутри build-контейнера.

Параметр `build.network: host` применяется только к `RUN`-командам во время сборки доверенного локального образа agent. На этом Fedora-сервере он позволяет BuildKit использовать рабочий DNS хоста при загрузке пакетов Debian и Docker CLI. Запущенный agent не использует host network и остаётся в сетях `jenkins` и `infrastructure`.

Почему у agent указано `label=disable`: SELinux на Fedora обычно запрещает контейнеру обращаться к системному Docker socket. Не следует перемаркировывать `/var/run/docker.sock` через `:Z`. Для agent SELinux label отключается явно; этот контейнер уже обладает root-эквивалентным доступом через Docker API. Controller остаётся под обычной SELinux-изоляцией.

Ограничения `mem_limit` и `cpus` относятся к процессам controller и agent. Они не ограничивают build-контейнеры, которые agent запускает через Docker socket. Ресурсы build-контейнеров нужно ограничивать в Jenkinsfile.

Закрыть Compose-файл от случайного изменения:

Файл скрипта: [Jenkins.block-031.sh](scripts-Jenkins/Jenkins.block-031.sh).

```bash
sudo chown root:root /srv/jenkins/compose.yaml
```

Файл скрипта: [Jenkins.block-032.sh](scripts-Jenkins/Jenkins.block-032.sh).

```bash
sudo chmod 600 /srv/jenkins/compose.yaml
```

Проверить конфигурацию без вывода подставленных значений:

Файл скрипта: [Jenkins.block-033.sh](scripts-Jenkins/Jenkins.block-033.sh).

```bash
cd /srv/jenkins
```

Файл скрипта: [Jenkins.block-034.sh](scripts-Jenkins/Jenkins.block-034.sh).

```bash
sudo docker compose config --quiet
```

Файл скрипта: [Jenkins.block-035.sh](scripts-Jenkins/Jenkins.block-035.sh).

```bash
sudo docker compose --profile agent config --quiet
```

Обе команды должны завершиться без вывода и ошибок.

> Не выполнять `sudo docker compose --profile agent config` без `--quiet` после добавления настоящего `JENKINS_AGENT_SECRET`: полный вывод содержит secret агента.

Проверить, что LAN IP из `.env` существует на сервере:

Файл скрипта: [Jenkins.block-036.sh](scripts-Jenkins/Jenkins.block-036.sh).

```bash
sudo awk -F= '$1 == "JENKINS_HOST" {print $2}' /srv/jenkins/.env | xargs -I{} ip -4 addr show to {}/32
```

Пустой результат означает неправильный IP.

---

## 8. Запустить Jenkins controller

### 8.1. Скачать образ

Файл скрипта: [Jenkins.block-037.sh](scripts-Jenkins/Jenkins.block-037.sh).

```bash
cd /srv/jenkins
```

Файл скрипта: [Jenkins.block-038.sh](scripts-Jenkins/Jenkins.block-038.sh).

```bash
sudo docker compose pull jenkins
```

### 8.2. Запустить только controller

Пока secret agent не создан, профиль `agent` не включать:

Файл скрипта: [Jenkins.block-039.sh](scripts-Jenkins/Jenkins.block-039.sh).

```bash
sudo docker compose up -d jenkins
```

### 8.3. Проверить состояние

Файл скрипта: [Jenkins.block-040.sh](scripts-Jenkins/Jenkins.block-040.sh).

```bash
sudo docker compose ps
```

Первый запуск и инициализация плагинов могут занимать несколько минут. Дождаться состояния `healthy`:

Файл скрипта: [Jenkins.block-041.sh](scripts-Jenkins/Jenkins.block-041.sh).

```bash
sudo docker inspect --format '{{.State.Health.Status}}' jenkins
```

Посмотреть последние журналы:

Файл скрипта: [Jenkins.block-042.sh](scripts-Jenkins/Jenkins.block-042.sh).

```bash
sudo docker compose logs --tail=150 jenkins
```

Не должно быть циклических restart, `Permission denied`, `No space left on device` или Java OutOfMemoryError.

Проверить версию:

Файл скрипта: [Jenkins.block-043.sh](scripts-Jenkins/Jenkins.block-043.sh).

```bash
sudo docker compose exec jenkins java -jar /usr/share/jenkins/jenkins.war --version
```

Ожидается:

```text
2.568.1
```

### 8.4. Проверить HTTP на сервере

Файл скрипта: [Jenkins.block-044.sh](scripts-Jenkins/Jenkins.block-044.sh).

```bash
JENKINS_HOST=$(sudo sed -n 's/^JENKINS_HOST=//p' /srv/jenkins/.env)
```

Файл скрипта: [Jenkins.block-045.sh](scripts-Jenkins/Jenkins.block-045.sh).

```bash
JENKINS_PORT=$(sudo sed -n 's/^JENKINS_PORT=//p' /srv/jenkins/.env)
```

Файл скрипта: [Jenkins.block-046.sh](scripts-Jenkins/Jenkins.block-046.sh).

```bash
curl -sS -o /dev/null -w 'HTTP %{http_code}\n' "http://${JENKINS_HOST}:${JENKINS_PORT}/login"
```

Допустимый результат — HTTP `200` или redirect `302/303`.

---

## 9. Проверить доступ из локальной сети

На рабочем компьютере выполнить в PowerShell:

Файл скрипта: [Jenkins.block-047.ps1](scripts-Jenkins/Jenkins.block-047.ps1).

```powershell
Test-NetConnection 192.168.100.220 -Port 8080
```

Ожидается:

```text
TcpTestSucceeded : True
```

Затем открыть:

```text
http://192.168.100.220:8080
```

Если HTTP-проверка на сервере успешна, но рабочий компьютер не подключается, проверить firewalld:

Файл скрипта: [Jenkins.block-048.sh](scripts-Jenkins/Jenkins.block-048.sh).

```bash
sudo firewall-cmd --get-active-zones
```

Файл скрипта: [Jenkins.block-049.sh](scripts-Jenkins/Jenkins.block-049.sh).

```bash
sudo firewall-cmd --list-all
```

Если `8080/tcp` блокируется, добавить его только в активную зону домашнего LAN-интерфейса. В примере зона называется `FedoraWorkstation`; использовать фактическую зону:

Файл скрипта: [Jenkins.block-050.sh](scripts-Jenkins/Jenkins.block-050.sh).

```bash
sudo firewall-cmd --permanent --zone=FedoraWorkstation --add-port=8080/tcp
```

Файл скрипта: [Jenkins.block-051.sh](scripts-Jenkins/Jenkins.block-051.sh).

```bash
sudo firewall-cmd --reload
```

Файл скрипта: [Jenkins.block-052.sh](scripts-Jenkins/Jenkins.block-052.sh).

```bash
sudo firewall-cmd --zone=FedoraWorkstation --list-ports
```

Не настраивать port forwarding для `8080` на домашнем роутере. Не открывать Jenkins в интернет по HTTP.

---

## 10. Выполнить первоначальную настройку в браузере

### 10.1. Получить initial admin password

На Fedora-сервере:

Файл скрипта: [Jenkins.block-053.sh](scripts-Jenkins/Jenkins.block-053.sh).

```bash
sudo docker compose -f /srv/jenkins/compose.yaml exec jenkins cat /var/jenkins_home/secrets/initialAdminPassword
```

Скопировать значение, вставить его на странице **Unlock Jenkins** и не сохранять в Git или заметках проекта.

### 10.2. Установить минимальный набор plugins

На странице **Customize Jenkins** выбрать **Select plugins to install**.

В initial setup обязательно выбрать доступные базовые plugins:

```text
Pipeline
Git
Credentials Binding
```

Остальные plugins можно выбрать в мастере, если они отображаются, либо установить сразу после создания администратора через **Manage Jenkins → Plugins → Available plugins**:

```text
Docker Pipeline
Workspace Cleanup
Timestamper
Build Timeout
```

Jenkins автоматически установит обязательные зависимости выбранных plugins.

Мастер первоначальной настройки может показывать не весь каталог update center. Отсутствие **Docker Pipeline** не должно блокировать установку Jenkins: закончить setup с `Pipeline`, `Git` и `Credentials Binding`, войти в UI и искать plugin по имени или ID:

```text
Name: Docker Pipeline
ID:   docker-workflow
```

Не путать его с plugin **Docker** с ID `docker-plugin`. `docker-workflow` добавляет Pipeline-конструкции `agent { docker { ... } }`, `docker.image(...)` и связанные steps. `docker-plugin` предназначен для динамического создания Jenkins agents через Docker Cloud и для выбранной архитектуры с постоянным `docker-agent` не требуется.

Для запуска controller, подключения постоянного agent и smoke test из раздела 12 `Docker Pipeline` не обязателен: smoke test вызывает Docker CLI обычными `sh`-командами. Plugin можно установить перед разработкой первого настоящего Jenkinsfile.

Пока не устанавливать без необходимости:

```text
Blue Ocean
Kubernetes
GitHub Branch Source
GitLab
SonarQube Scanner
email integrations
cloud agents
large UI/theme bundles
```

SonarQube Scanner, Generic Webhook Trigger и возможная Forgejo/Gitea-интеграция добавляются вместе с соответствующей задачей, когда будет понятен точный pipeline flow.

Если нужный plugin не отображается и после setup:

1. открыть **Manage Jenkins → Plugins → Advanced settings**;
2. обновить данные update center через **Check now**, если кнопка доступна;
3. перезагрузить страницу **Available plugins**;
4. искать по точному ID, например `docker-workflow`.

Пустой список Available plugins вместе с сообщением `This Jenkins instance appears to be offline` означает проблему DNS или исходящего HTTPS из контейнера Jenkins. В этом случае проверить журналы controller и доступ к `https://updates.jenkins.io`, а не загружать `.hpi/.jpi` с неофициальных сайтов.

### 10.3. Создать первого администратора

Создать отдельного локального пользователя Jenkins:

```text
Username: личное административное имя
Password: уникальный длинный пароль
Full name: понятное имя владельца
Email: реальный адрес либо локальный технический адрес
```

Не использовать пароль Fedora, Forgejo, PostgreSQL или корпоративного Jenkins.

Сохранить пароль в password manager.

### 10.4. Указать Jenkins URL

На первом этапе:

```text
Jenkins URL: http://192.168.100.220:8080/
```

После внедрения Caddy URL будет заменён на локальный HTTPS/HTTP-адрес, например `https://ci.local/` или другой утверждённый домен.

### 10.5. Проверить базовую безопасность

Открыть **Manage Jenkins → Security** и проверить:

```text
Security Realm: Jenkins' own user database
Allow users to sign up: выключено
Authorization: Logged-in users can do anything
Allow anonymous read access: выключено
CSRF Protection: включено
TCP port for inbound agents: Disabled
Agent → Controller Access Control: включён и не ослаблен
```

Для одного владельца вариант `Logged-in users can do anything` приемлем на старте. При появлении других пользователей перейти на Matrix Authorization Strategy и выдавать минимальные права.

Не включать anonymous read: в build logs могут встречаться внутренние URL, имена репозиториев и диагностические данные.

### 10.6. Проверить plugin warnings

Открыть:

```text
Manage Jenkins → System Information
Manage Jenkins → Plugins → Installed plugins
Manage Jenkins → Manage Old Data
```

На главной странице не должно быть непрочитанных security warnings о Jenkins core или plugins.

---

## 11. Создать локальный Docker-agent

### 11.1. Создать node в Jenkins

В браузере открыть:

```text
Manage Jenkins → Nodes → New Node
```

Указать:

```text
Node name:             docker-agent
Type:                  Permanent Agent
Number of executors:   1
Remote root directory: /srv/jenkins/agent
Labels:                linux docker local
Usage:                 Only build jobs with label expressions matching this node
Launch method:         Launch agent by connecting it to the controller
```

Сохранить. Node ожидаемо будет `offline`.

Открыть страницу `docker-agent`. Jenkins покажет secret и пример команды подключения. Скопировать только значение после `-secret` или значение, явно обозначенное как secret.

### 11.2. Записать agent secret

Файл скрипта: [Jenkins.block-054.sh](scripts-Jenkins/Jenkins.block-054.sh).

```bash
sudoedit /srv/jenkins/.env
```

Заменить:

```dotenv
JENKINS_AGENT_SECRET=CHANGE_AFTER_NODE_CREATION
```

на:

```dotenv
JENKINS_AGENT_SECRET=ЗНАЧЕНИЕ_ИЗ_JENKINS
```

Повторно проверить права, не выводя содержимое:

Файл скрипта: [Jenkins.block-055.sh](scripts-Jenkins/Jenkins.block-055.sh).

```bash
sudo chmod 600 /srv/jenkins/.env
```

Файл скрипта: [Jenkins.block-056.sh](scripts-Jenkins/Jenkins.block-056.sh).

```bash
sudo stat -c '%a %U:%G %n' /srv/jenkins/.env
```

### 11.3. Собрать образ agent

Файл скрипта: [Jenkins.block-057.sh](scripts-Jenkins/Jenkins.block-057.sh).

```bash
cd /srv/jenkins
```

Файл скрипта: [Jenkins.block-058.sh](scripts-Jenkins/Jenkins.block-058.sh).

```bash
sudo docker compose --profile agent build --pull jenkins-agent
```

Если сборка завершается сообщением:

```text
Temporary failure resolving 'deb.debian.org'
```

сначала проверить DNS Fedora-хоста:

Файл скрипта: [Jenkins.block-059.sh](scripts-Jenkins/Jenkins.block-059.sh).

```bash
getent ahosts deb.debian.org
```

Затем проверить обычный контейнер в сети Jenkins:

Файл скрипта: [Jenkins.block-060.sh](scripts-Jenkins/Jenkins.block-060.sh).

```bash
sudo docker run --rm --network jenkins jenkins/inbound-agent:3384.v60d89463d9e0-1-jdk21 getent ahosts deb.debian.org
```

Если обе команды возвращают IP-адреса, повторить Compose build. В `compose.yaml` у `jenkins-agent.build` должен присутствовать параметр:

```yaml
network: host
```

Если DNS не работает уже на Fedora-хосте, не маскировать проблему публичным DNS внутри одного контейнера: сначала исправить системный DNS/NetworkManager. Если хост разрешает имя, но контейнер в сети `jenkins` — нет, собрать перед изменением Docker daemon:

Файл скрипта: [Jenkins.block-061.sh](scripts-Jenkins/Jenkins.block-061.sh).

```bash
cat /etc/resolv.conf
```

Файл скрипта: [Jenkins.block-062.sh](scripts-Jenkins/Jenkins.block-062.sh).

```bash
sudo docker network inspect jenkins
```

Файл скрипта: [Jenkins.block-063.sh](scripts-Jenkins/Jenkins.block-063.sh).

```bash
sudo docker run --rm jenkins/inbound-agent:3384.v60d89463d9e0-1-jdk21 cat /etc/resolv.conf
```

Не публиковать содержимое `/srv/jenkins/.env` при диагностике DNS.

Проверить установленные инструменты без запуска постоянного agent:

Файл скрипта: [Jenkins.block-064.sh](scripts-Jenkins/Jenkins.block-064.sh).

```bash
sudo docker run --rm local/jenkins-agent:3384-jdk21-docker docker --version
```

Файл скрипта: [Jenkins.block-065.sh](scripts-Jenkins/Jenkins.block-065.sh).

```bash
sudo docker run --rm local/jenkins-agent:3384-jdk21-docker git --version
```

### 11.4. Запустить agent

Файл скрипта: [Jenkins.block-066.sh](scripts-Jenkins/Jenkins.block-066.sh).

```bash
sudo docker compose --profile agent up -d jenkins-agent
```

Файл скрипта: [Jenkins.block-067.sh](scripts-Jenkins/Jenkins.block-067.sh).

```bash
sudo docker compose --profile agent ps
```

Файл скрипта: [Jenkins.block-068.sh](scripts-Jenkins/Jenkins.block-068.sh).

```bash
sudo docker compose --profile agent logs --tail=100 jenkins-agent
```

В журналах ожидаются сообщения об успешном WebSocket-подключении и готовности agent. Не должно быть:

```text
403
Unknown client name
provided port is not reachable
Permission denied
```

В UI node `docker-agent` должен стать `online`.

### 11.5. Проверить Docker из agent

Файл скрипта: [Jenkins.block-069.sh](scripts-Jenkins/Jenkins.block-069.sh).

```bash
sudo docker compose --profile agent exec jenkins-agent docker version
```

Вывод должен содержать Client и Server.

Файл скрипта: [Jenkins.block-070.sh](scripts-Jenkins/Jenkins.block-070.sh).

```bash
sudo docker compose --profile agent exec jenkins-agent docker compose version
```

Файл скрипта: [Jenkins.block-071.sh](scripts-Jenkins/Jenkins.block-071.sh).

```bash
sudo docker compose --profile agent exec jenkins-agent docker buildx version
```

Файл скрипта: [Jenkins.block-072.sh](scripts-Jenkins/Jenkins.block-072.sh).

```bash
sudo docker compose --profile agent exec jenkins-agent id
```

Если Docker возвращает `permission denied` на socket:

1. повторно получить GID через `sudo stat -c '%g' /var/run/docker.sock`;
2. исправить `DOCKER_GID` в `/srv/jenkins/.env`;
3. пересоздать только agent:

Файл скрипта: [Jenkins.block-073.sh](scripts-Jenkins/Jenkins.block-073.sh).

```bash
cd /srv/jenkins && sudo docker compose --profile agent up -d --force-recreate jenkins-agent
```

Не запускать agent от root как обход проблемы.

### 11.6. Отключить executors built-in node

После того как `docker-agent` стал online:

```text
Manage Jenkins
  → Nodes
  → Built-In Node
  → Configure
  → Number of executors: 0
```

Сохранить.

Проверить на dashboard:

```text
Built-In Node: 0 executors
docker-agent:  1 executor, online
```

Не оставлять built-in node с executor «на всякий случай». Если agent сломан, нужно исправить agent, а не переносить builds к credentials и данным controller.

---

## 12. Выполнить минимальный smoke test agent

До создания настоящего pipeline полезно проверить node отдельной временной Pipeline job.

В Jenkins создать:

```text
New Item
Name: jenkins-agent-smoke-test
Type: Pipeline
```

Временно вставить Pipeline script:

```groovy
pipeline {
    agent { label 'docker' }

    options {
        timeout(time: 5, unit: 'MINUTES')
        timestamps()
    }

    stages {
        stage('Agent') {
            steps {
                sh 'id'
                sh 'java -version'
                sh 'git --version'
            }
        }

        stage('Docker') {
            steps {
                sh 'docker version'
                sh 'docker compose version'
                sh 'docker buildx version'
            }
        }

        stage('Ephemeral container') {
            steps {
                sh 'docker run --rm hello-world'
            }
        }
    }
}
```

Запустить **Build Now**.

Критерий успеха:

- job выполняется на `docker-agent`;
- `id`, Java и Git работают;
- Docker показывает Client и Server;
- `hello-world` завершается успешно;
- job не выполняется на built-in node;
- после job не остаётся контейнер `hello-world`.

После проверки удалить временную job либо оставить выключенной как диагностическую. Не добавлять в неё credentials.

---

## 13. Проверить сетевые связи внутри infrastructure

### 13.1. Проверить Forgejo из agent

Файл скрипта: [Jenkins.block-074.sh](scripts-Jenkins/Jenkins.block-074.sh).

```bash
sudo docker compose -f /srv/jenkins/compose.yaml --profile agent exec jenkins-agent curl -sS -o /dev/null -w 'HTTP %{http_code}\n' http://forgejo:3000/
```

Допустимый результат — `200`, `302` или `303`.

### 13.2. Проверить controller из agent

Файл скрипта: [Jenkins.block-075.sh](scripts-Jenkins/Jenkins.block-075.sh).

```bash
sudo docker compose -f /srv/jenkins/compose.yaml --profile agent exec jenkins-agent curl -sS -o /dev/null -w 'HTTP %{http_code}\n' http://jenkins:8080/login
```

Ожидается `200` или redirect.

### 13.3. Проверить разрешение имён

Файл скрипта: [Jenkins.block-076.sh](scripts-Jenkins/Jenkins.block-076.sh).

```bash
sudo docker compose -f /srv/jenkins/compose.yaml --profile agent exec jenkins-agent getent hosts jenkins forgejo postgres-main
```

Наличие адреса `postgres-main` подтверждает общую сеть, но Jenkins не должен использовать роль `postgres`, административный пароль или базу Forgejo.

Позднее SonarQube подключится к этой же сети со своим именем и отдельной базой. Scanner сможет обращаться к `http://sonarqube:9000`, а SonarQube — отправлять Quality Gate webhook на `http://jenkins:8080/sonarqube-webhook/`.

---

## 14. Настроить базовую эксплуатацию Jenkins

### 14.1. Ограничить build history

Для каждой будущей job включать **Discard old builds**:

```text
Days to keep builds:       30
Max # of builds to keep:   20
Max # of builds with artifacts to keep: 10
```

Конкретные значения можно уменьшить для часто запускаемых jobs.

В Declarative Jenkinsfile дополнительно использовать:

```groovy
options {
    buildDiscarder(logRotator(
        numToKeepStr: '20',
        artifactNumToKeepStr: '10'
    ))
    disableConcurrentBuilds()
    timeout(time: 30, unit: 'MINUTES')
    timestamps()
}
```

### 14.2. Ограничить workspace

В конце pipeline использовать `deleteDir()` или Workspace Cleanup plugin. Не удалять shared caches одновременно с каждым build без отдельного решения.

Проверять:

Файл скрипта: [Jenkins.block-077.sh](scripts-Jenkins/Jenkins.block-077.sh).

```bash
sudo du -sh /srv/jenkins/home /srv/jenkins/agent
```

Файл скрипта: [Jenkins.block-078.sh](scripts-Jenkins/Jenkins.block-078.sh).

```bash
sudo docker system df
```

Не выполнять автоматически:

```text
docker system prune -a
```

```text
docker volume prune
```

```text
docker builder prune -a
```

Эти команды могут удалить образы, cache и volumes других проектов.

### 14.3. Credentials

Все секреты добавлять через:

```text
Manage Jenkins → Credentials → System → Global credentials
```

Правила:

- SSH private key — `SSH Username with private key`;
- API token — `Secret text`;
- логин/пароль — `Username with password`;
- идентификатор credential не должен содержать сам secret;
- не выводить `params`, `env` и URL с credentials целиком;
- не хранить токены в Jenkinsfile;
- Forgejo token, Sonar token и deploy credentials должны быть разными;
- административные credentials Jenkins не использовать в pipeline.

### 14.4. Проверить нагрузку

На Fedora:

Файл скрипта: [Jenkins.block-079.sh](scripts-Jenkins/Jenkins.block-079.sh).

```bash
sudo docker stats --no-stream jenkins jenkins-agent
```

Файл скрипта: [Jenkins.block-080.sh](scripts-Jenkins/Jenkins.block-080.sh).

```bash
free -h
```

Файл скрипта: [Jenkins.block-081.sh](scripts-Jenkins/Jenkins.block-081.sh).

```bash
df -h /srv /var/lib/docker
```

Файл скрипта: [Jenkins.block-082.sh](scripts-Jenkins/Jenkins.block-082.sh).

```bash
sudo journalctl -u docker --since '1 hour ago' --no-pager
```

Первые проекты запускать последовательно с одним executor.

---

## 15. Выполнить первый ручной backup

Jenkins backup должен включать `JENKINS_HOME`. Workspace agent и Docker build cache считаются восстанавливаемыми и в обязательный backup не входят.

Для согласованной первой копии остановить agent и controller:

Файл скрипта: [Jenkins.block-083.sh](scripts-Jenkins/Jenkins.block-083.sh).

```bash
cd /srv/jenkins
```

Файл скрипта: [Jenkins.block-084.sh](scripts-Jenkins/Jenkins.block-084.sh).

```bash
sudo docker compose --profile agent stop jenkins-agent
```

Файл скрипта: [Jenkins.block-085.sh](scripts-Jenkins/Jenkins.block-085.sh).

```bash
sudo docker compose stop jenkins
```

Убедиться, что контейнеры остановлены:

Файл скрипта: [Jenkins.block-086.sh](scripts-Jenkins/Jenkins.block-086.sh).

```bash
sudo docker compose --profile agent ps -a
```

Создать архив:

Файл скрипта: [Jenkins.block-087.sh](scripts-Jenkins/Jenkins.block-087.sh).

```bash
sudo tar --xattrs --selinux -C /srv/jenkins -czf "/srv/jenkins/backups/jenkins-$(date +%F-%H%M%S).tar.gz" home compose.yaml Dockerfile.agent .env
```

Закрыть чтение:

Файл скрипта: [Jenkins.block-088.sh](scripts-Jenkins/Jenkins.block-088.sh).

```bash
sudo chmod 600 /srv/jenkins/backups/jenkins-*.tar.gz
```

Проверить последний архив без распаковки:

Файл скрипта: [Jenkins.block-089.sh](scripts-Jenkins/Jenkins.block-089.sh).

```bash
sudo sh -c 'latest=$(ls -1t /srv/jenkins/backups/jenkins-*.tar.gz | head -n1); tar -tzf "$latest" | head -n 30'
```

Снова запустить controller и agent:

Файл скрипта: [Jenkins.block-090.sh](scripts-Jenkins/Jenkins.block-090.sh).

```bash
sudo docker compose up -d jenkins
```

Файл скрипта: [Jenkins.block-091.sh](scripts-Jenkins/Jenkins.block-091.sh).

```bash
sudo docker compose --profile agent up -d jenkins-agent
```

Файл скрипта: [Jenkins.block-092.sh](scripts-Jenkins/Jenkins.block-092.sh).

```bash
sudo docker compose --profile agent ps
```

Важно:

- archive содержит Jenkins credentials и agent secret;
- хранить его только с режимом `600` и переносить в зашифрованный backup;
- локальная копия на том же SSD не защищает от отказа ноутбука;
- backup считается проверенным только после тестового восстановления;
- при работающем Jenkins файлы могут изменяться во время копирования, поэтому для первой контрольной копии controller останавливается.

---

## 16. Проверить автозапуск после перезагрузки

Перед перезагрузкой:

Файл скрипта: [Jenkins.block-093.sh](scripts-Jenkins/Jenkins.block-093.sh).

```bash
systemctl --failed
```

Файл скрипта: [Jenkins.block-094.sh](scripts-Jenkins/Jenkins.block-094.sh).

```bash
cd /srv/jenkins && sudo docker compose --profile agent ps
```

Перезагрузить:

Файл скрипта: [Jenkins.block-095.sh](scripts-Jenkins/Jenkins.block-095.sh).

```bash
sudo reboot
```

После восстановления SSH:

Файл скрипта: [Jenkins.block-096.sh](scripts-Jenkins/Jenkins.block-096.sh).

```bash
sudo systemctl status docker --no-pager
```

Файл скрипта: [Jenkins.block-097.sh](scripts-Jenkins/Jenkins.block-097.sh).

```bash
cd /srv/jenkins && sudo docker compose --profile agent ps
```

Файл скрипта: [Jenkins.block-098.sh](scripts-Jenkins/Jenkins.block-098.sh).

```bash
sudo docker inspect --format '{{.State.Health.Status}}' jenkins
```

Файл скрипта: [Jenkins.block-099.sh](scripts-Jenkins/Jenkins.block-099.sh).

```bash
curl -sS -o /dev/null -w 'HTTP %{http_code}\n' http://192.168.100.220:8080/login
```

Файл скрипта: [Jenkins.block-100.sh](scripts-Jenkins/Jenkins.block-100.sh).

```bash
sudo docker compose --profile agent logs --tail=50 jenkins-agent
```

С рабочего компьютера открыть Jenkins и проверить, что `docker-agent` online.

Ожидаемый результат:

- Docker поднялся автоматически;
- controller — `Up ... (healthy)`;
- agent — `Up` и подключён по WebSocket;
- UI доступен из LAN;
- built-in node имеет 0 executors;
- agent имеет 1 executor.

---

## 17. Повседневные диагностические команды

Выполнять из `/srv/jenkins`:

Файл скрипта: [Jenkins.block-101.sh](scripts-Jenkins/Jenkins.block-101.sh).

```bash
cd /srv/jenkins
```

Состояние всех сервисов, включая profile agent:

Файл скрипта: [Jenkins.block-102.sh](scripts-Jenkins/Jenkins.block-102.sh).

```bash
sudo docker compose --profile agent ps
```

Журналы controller:

Файл скрипта: [Jenkins.block-103.sh](scripts-Jenkins/Jenkins.block-103.sh).

```bash
sudo docker compose logs --tail=150 jenkins
```

Журналы agent:

Файл скрипта: [Jenkins.block-104.sh](scripts-Jenkins/Jenkins.block-104.sh).

```bash
sudo docker compose --profile agent logs --tail=150 jenkins-agent
```

Следить за журналами в реальном времени; выход — `Ctrl+C`:

Файл скрипта: [Jenkins.block-105.sh](scripts-Jenkins/Jenkins.block-105.sh).

```bash
sudo docker compose --profile agent logs -f
```

Перезапустить controller:

Файл скрипта: [Jenkins.block-106.sh](scripts-Jenkins/Jenkins.block-106.sh).

```bash
sudo docker compose restart jenkins
```

Перезапустить agent:

Файл скрипта: [Jenkins.block-107.sh](scripts-Jenkins/Jenkins.block-107.sh).

```bash
sudo docker compose --profile agent restart jenkins-agent
```

Проверить Docker из agent:

Файл скрипта: [Jenkins.block-108.sh](scripts-Jenkins/Jenkins.block-108.sh).

```bash
sudo docker compose --profile agent exec jenkins-agent docker info
```

Проверить ресурсы:

Файл скрипта: [Jenkins.block-109.sh](scripts-Jenkins/Jenkins.block-109.sh).

```bash
sudo docker stats --no-stream jenkins jenkins-agent
```

Проверить размер данных:

Файл скрипта: [Jenkins.block-110.sh](scripts-Jenkins/Jenkins.block-110.sh).

```bash
sudo du -sh /srv/jenkins/home /srv/jenkins/agent /srv/jenkins/backups
```

Проверить Docker disk usage:

Файл скрипта: [Jenkins.block-111.sh](scripts-Jenkins/Jenkins.block-111.sh).

```bash
sudo docker system df
```

Остановить без удаления данных:

Файл скрипта: [Jenkins.block-112.sh](scripts-Jenkins/Jenkins.block-112.sh).

```bash
sudo docker compose --profile agent stop
```

Запустить снова:

Файл скрипта: [Jenkins.block-113.sh](scripts-Jenkins/Jenkins.block-113.sh).

```bash
sudo docker compose up -d jenkins
```

Файл скрипта: [Jenkins.block-114.sh](scripts-Jenkins/Jenkins.block-114.sh).

```bash
sudo docker compose --profile agent up -d jenkins-agent
```

Не выполнять `docker compose down -v` и не удалять `/srv/jenkins/home`, если нет проверенного backup и явного намерения уничтожить Jenkins.

---

## 18. Обновление Jenkins LTS и agent

Jenkins обычно можно обновлять вперёд, но downgrade может быть несовместим с изменёнными данными и plugins. Обновлять только после backup и чтения LTS upgrade guide.

### 18.1. Обновить Jenkins controller

1. Проверить актуальную LTS patch-версию и security advisories.
2. Создать и проверить backup раздела 15.
3. Заменить точный тег в `/srv/jenkins/compose.yaml`:

```yaml
image: jenkins/jenkins:НОВАЯ_LTS_PATCH-jdk21
```

4. Скачать и пересоздать только controller:

Файл скрипта: [Jenkins.block-115.sh](scripts-Jenkins/Jenkins.block-115.sh).

```bash
cd /srv/jenkins
```

Файл скрипта: [Jenkins.block-116.sh](scripts-Jenkins/Jenkins.block-116.sh).

```bash
sudo docker compose pull jenkins
```

Файл скрипта: [Jenkins.block-117.sh](scripts-Jenkins/Jenkins.block-117.sh).

```bash
sudo docker compose up -d jenkins
```

Файл скрипта: [Jenkins.block-118.sh](scripts-Jenkins/Jenkins.block-118.sh).

```bash
sudo docker compose logs --tail=150 jenkins
```

Файл скрипта: [Jenkins.block-119.sh](scripts-Jenkins/Jenkins.block-119.sh).

```bash
sudo docker compose exec jenkins java -jar /usr/share/jenkins/jenkins.war --version
```

После обновления проверить UI, plugins, node и одну smoke-test job.

Не использовать плавающий `jenkins/jenkins:latest`. Плавающий `lts-jdk21` допустим для ручной проверки доступной версии, но не как источник воспроизводимого production Compose.

### 18.2. Обновить inbound agent

Версия agent обновляется отдельно:

1. выбрать актуальный точный тег `jenkins/inbound-agent:*‑jdk21`;
2. заменить `FROM` в `/srv/jenkins/Dockerfile.agent`;
3. при необходимости изменить локальный image tag в Compose;
4. пересобрать:

Файл скрипта: [Jenkins.block-120.sh](scripts-Jenkins/Jenkins.block-120.sh).

```bash
cd /srv/jenkins
```

Файл скрипта: [Jenkins.block-121.sh](scripts-Jenkins/Jenkins.block-121.sh).

```bash
sudo docker compose --profile agent build --pull --no-cache jenkins-agent
```

Файл скрипта: [Jenkins.block-122.sh](scripts-Jenkins/Jenkins.block-122.sh).

```bash
sudo docker compose --profile agent up -d --force-recreate jenkins-agent
```

Файл скрипта: [Jenkins.block-123.sh](scripts-Jenkins/Jenkins.block-123.sh).

```bash
sudo docker compose --profile agent logs --tail=100 jenkins-agent
```

Agent secret при обычном пересоздании не меняется.

### 18.3. Обновить plugins

Перед массовым обновлением plugins:

- создать backup;
- прочитать warnings и release notes ключевых plugins;
- не обновлять core и все plugins одновременно без контрольной точки;
- после обновления перезапустить Jenkins через UI либо Compose;
- проверить Pipeline, Git, Docker Pipeline и credentials bindings.

Не включать автоматическую бесконтрольную установку plugin updates.

---

## 19. Когда появится Caddy

На первом этапе Jenkins опубликован как:

```text
192.168.100.220:8080 -> jenkins:8080
```

После внедрения локального Caddy целевой вариант:

```text
Browser -> Caddy :80/:443 -> jenkins:8080
Forgejo -> Caddy или infrastructure network -> Jenkins webhook
```

После проверки Caddy:

- изменить Jenkins URL в **Manage Jenkins → System → Jenkins Location**;
- обновить Forgejo webhooks;
- обновить SonarQube webhook, когда он появится;
- закрыть прямой LAN-доступ к `8080`;
- удалить `8080/tcp` из firewalld;
- обновить [Ports.md](../../../Ports.md).

Jenkins, Forgejo и SonarQube не публиковать в интернет напрямую. Внешний административный доступ разрешать только через доверенный VPN.

---

## 20. Что прислать после выполнения

Перед отправкой журналов скрыть agent secret, cookies, tokens, credentials IDs с чувствительными именами, внутренние URL и пользовательские данные.

```text
1. Fedora version:
2. LAN IP сервера:
3. Вывод: sudo docker compose --profile agent ps
4. Версия Jenkins controller:
5. Результат HTTP-проверки с сервера:
6. Результат Test-NetConnection с рабочего компьютера:
7. Jenkins UI доступен: да / нет
8. Built-In Node executors: 0 / другое
9. docker-agent: online / offline
10. Docker Client+Server из agent: успешно / ошибка
11. Smoke-test pipeline: успешно / ошибка
12. Проверка после reboot: успешно / ошибка
13. Размер /srv/jenkins/home и /srv/jenkins/agent:
14. Если есть ошибки controller: последние 100–150 строк logs
15. Если есть ошибки agent: последние 100–150 строк logs
```

Не присылать `/srv/jenkins/.env`, `initialAdminPassword`, agent secret или содержимое Jenkins Credentials.

После успешной контрольной точки следующими отдельными задачами будут:

1. создание Forgejo service account/credentials;
2. Forgejo webhook и первая Pipeline job;
3. минимальный безопасный Jenkinsfile для `main` и `dev`;
4. SonarQube Community Build и Quality Gate;
5. backup schedule и тест восстановления;
6. Caddy и локальное имя Jenkins.

После завершения установки Jenkins и SonarQube старая цепочка описана в [deprecated-инструкции CI/CD](../../4-ci-cd-integration/%5BDeprecated%5D%20Jenkins%20-%20CI-CD-integration.md). Конкретные repositories, ветки, Jenkinsfiles и runtime-параметры затем задаются в отдельной инструкции каждого проекта.

---

## 21. Официальные источники

- [Jenkins: Installing with Docker](https://www.jenkins.io/doc/book/installing/docker/)
- [Jenkins official Docker image](https://github.com/jenkinsci/docker)
- [Jenkins: LTS release line](https://www.jenkins.io/download/lts/)
- [Jenkins: Managing Nodes](https://www.jenkins.io/doc/book/managing/nodes/)
- [Jenkins: Controller Isolation](https://www.jenkins.io/doc/book/security/controller-isolation/)
- [Jenkins: Securing Jenkins](https://www.jenkins.io/doc/book/security/)
- [Jenkins: Using Docker with Pipeline](https://www.jenkins.io/doc/book/pipeline/docker/)
- [Jenkins inbound-agent image](https://github.com/jenkinsci/docker-agents/blob/master/README_inbound-agent.md)
- [Docker: Linux post-installation and Docker daemon access](https://docs.docker.com/engine/install/linux-postinstall/)

---

## 22. Полное удаление Jenkins

Jenkins больше не используется: для новых проектов выбран GitLab CI с отдельным GitLab Runner. Runner можно установить вместе с первым проектом. Сохранять текущие данные Jenkins не требуется, поэтому этот раздел выполняется без backup.

Все команды ниже выполнять на Fedora-сервере через SSH. Будут удалены controller, agent и весь каталог `/srv/jenkins`, включая jobs, credentials, плагины, workspace, `.env` и локальные backups.

### 22.1. Удалить контейнеры Jenkins

Проверить состав Compose-проекта:

Файл скрипта: [Jenkins.block-124.sh](scripts-Jenkins/Jenkins.block-124.sh).

```bash
sudo docker compose -f /srv/jenkins/compose.yaml --profile agent ps -a
```

Остановить и удалить его контейнеры и собственную сеть `jenkins`:

Файл скрипта: [Jenkins.block-125.sh](scripts-Jenkins/Jenkins.block-125.sh).

```bash
sudo docker compose -f /srv/jenkins/compose.yaml --profile agent down
```

Профиль `agent` включает в удаление `jenkins-agent`. Внешняя сеть `infrastructure` сохраняется. Данные в bind mounts пока остаются на диске.

Если команда завершилась ошибкой, сначала устранить её; каталог с Compose-файлом удалять только после успешного удаления контейнеров.

### 22.2. Удалить данные и конфигурацию

Перейти из каталога Jenkins и проверить путь:

Файл скрипта: [Jenkins.block-126.sh](scripts-Jenkins/Jenkins.block-126.sh).

```bash
cd /srv
```

Файл скрипта: [Jenkins.block-127.sh](scripts-Jenkins/Jenkins.block-127.sh).

```bash
sudo realpath /srv/jenkins
```

Файл скрипта: [Jenkins.block-128.sh](scripts-Jenkins/Jenkins.block-128.sh).

```bash
sudo du -sh /srv/jenkins
```

Ожидаемый путь — ровно `/srv/jenkins`. Если показан другой путь, остановиться и выяснить причину. Затем удалить каталог целиком:

Файл скрипта: [Jenkins.block-129.sh](scripts-Jenkins/Jenkins.block-129.sh).

```bash
sudo rm -rf --one-file-system -- /srv/jenkins
```

Это окончательное удаление данных Jenkins. Общую сеть `infrastructure`, Docker Engine и каталоги других сервисов, включая `/srv/gitlab` и `/srv/postgres-main`, удалять не нужно.

### 22.3. Удалить ненужные образы Jenkins

Для версий из этой инструкции:

Файл скрипта: [Jenkins.block-130.sh](scripts-Jenkins/Jenkins.block-130.sh).

```bash
sudo docker image rm local/jenkins-agent:3384-jdk21-docker jenkins/jenkins:2.568.1-jdk21
```

Если отдельно сохранился базовый образ agent, его также можно удалить:

Файл скрипта: [Jenkins.block-131.sh](scripts-Jenkins/Jenkins.block-131.sh).

```bash
sudo docker image rm jenkins/inbound-agent:3384.v60d89463d9e0-1-jdk21
```

`No such image` означает, что указанного образа уже нет. Если версии менялись, посмотреть `sudo docker image ls` и удалить только конкретные образы Jenkins. Если образ используется другим контейнером, сначала проверить этот контейнер; флаг `--force` не применять. Общий build cache и образы сборок могут остаться: массовый `docker system prune -a --volumes` для удаления Jenkins не нужен.

### 22.4. Убрать правило firewall и старые интеграции

Если в разделе 9 открывался `8080/tcp` и этот порт больше не нужен другому сервису, удалить правило из той же зоны. Ниже пример для `FedoraWorkstation`; при установке могла использоваться другая зона:

Файл скрипта: [Jenkins.block-132.sh](scripts-Jenkins/Jenkins.block-132.sh).

```bash
sudo firewall-cmd --zone=FedoraWorkstation --remove-port=8080/tcp
```

Файл скрипта: [Jenkins.block-133.sh](scripts-Jenkins/Jenkins.block-133.sh).

```bash
sudo firewall-cmd --permanent --zone=FedoraWorkstation --remove-port=8080/tcp
```

Если отдельно настраивались Jenkins webhooks, reverse proxy, задания backup или внешние токены специально для Jenkins, удалить эти настройки и отозвать такие токены в соответствующих сервисах. В [Ports.md](../../../Ports.md) отметить `8080/tcp` как освобождённый после выполнения удаления.

### 22.5. Проверить результат

Файл скрипта: [Jenkins.block-134.sh](scripts-Jenkins/Jenkins.block-134.sh).

```bash
sudo docker ps -a --filter name=jenkins --format 'table {{.Names}}\t{{.Status}}'
```

Файл скрипта: [Jenkins.block-135.sh](scripts-Jenkins/Jenkins.block-135.sh).

```bash
sudo test ! -e /srv/jenkins && echo jenkins-data-removed
```

Файл скрипта: [Jenkins.block-136.sh](scripts-Jenkins/Jenkins.block-136.sh).

```bash
sudo docker network inspect infrastructure --format '{{.Name}}'
```

Файл скрипта: [Jenkins.block-137.sh](scripts-Jenkins/Jenkins.block-137.sh).

```bash
sudo docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'
```

Ожидается: контейнеров `jenkins` и `jenkins-agent` нет, выведено `jenkins-data-removed`, сеть `infrastructure` существует, остальные сервисы продолжают работать.
