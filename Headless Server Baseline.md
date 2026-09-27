# Headless Server Baseline

## 1. Context

Ноутбук используется как тихий локальный headless-сервер под Fedora для инфраструктуры локальных пет-проектов.

Ожидаемый сценарий:

- 5-7 локальных пет-проектов;
- активная разработка;
- локальные Git-репозитории;
- CI/CD через Jenkins;
- деплой на тот же ноутбук;
- эксперименты с агентами и пайплайнами;
- регулярные бэкапы;
- минимальная внешняя зависимость от SaaS.

Рабочая станция на базе `i7-12700 + RTX 5060 Ti` остается основной машиной для IDE, браузеров, экспериментов и тяжелых интерактивных задач.

Ноутбук:

- модель: HP EliteBook 860 G11;
- CPU: Intel Core Ultra 7 155H;
- RAM: 64 GB DDR5;
- OS: Fedora headless;
- SSD: NVMe M.2 1 TB;
- охлаждение: частоты придушены, ноут стоит на металлической подставке.

## 2. Overall Decision

Ноутбук подходит для роли локального headless-сервера.

Базовая инфраструктура должна быть легкой, понятной и устойчивой. Пет-проекты могут быть разными по нагрузке, поэтому в этом документе расчеты сделаны только для базового слоя:

```text
Fedora
Docker / Docker Compose
Caddy
Forgejo
Jenkins
PostgreSQL
restic/BorgBackup
base health checks
```

Нагрузка самих пет-проектов не включена в базовые расчеты. Ее нужно считать отдельно для каждого проекта.

Главные риски:

- заполнение SSD Docker cache, Jenkins workspaces, artifacts, logs и backup-ами;
- нештатные выключения;
- отсутствие проверенного restore;
- разрастание Jenkins plugins/configuration;
- лишнее усложнение инфраструктуры.

CPU и RAM для базового слоя не являются ограничителем.

## 3. Recommended Base Role

Рекомендуемая роль ноутбука:

```text
Fedora headless
  ├─ Docker / Docker Compose
  ├─ Caddy
  ├─ Forgejo
  ├─ Jenkins
  ├─ PostgreSQL
  ├─ restic/BorgBackup
  └─ health checks
```

Добавлять позже только при реальной необходимости:

```text
Docker Registry
Uptime Kuma
Prometheus / Grafana / Loki
Plane
```

На старте не поднимать:

```text
GitLab
Kubernetes
Jira
heavy monitoring
сложную систему секретов
```

GitLab остается вариантом на будущее, если понадобится единый all-in-one-комбайн: Git hosting, issues, merge requests, CI, registry, permissions и environments в одном продукте.

## 4. Base Resource Estimate

Расчет ниже относится только к базовой инфраструктуре. Пет-проекты, их базы, workers, LLM/agent tasks, browser automation и сборки приложений сюда не включены.

### 4.1. Base Stack

Сервисы:

```text
Caddy
Forgejo
Jenkins controller
PostgreSQL
backup jobs
health checks
```

Ожидаемая нагрузка:

```text
RAM idle: 4-8 GB
RAM peak: 8-14 GB
CPU idle: почти 0
CPU peak: кратковременные всплески во время Jenkins jobs, backups и PostgreSQL maintenance
Disk: умеренно, основной рост от Jenkins home, workspaces, Docker cache, logs и PostgreSQL
```

Для 64 GB RAM это нормальный режим с большим запасом.

### 4.2. Jenkins Build Load

Jenkins controller сам по себе не должен быть главным потребителем. Основная нагрузка появляется во время jobs.

Практичный старт:

```text
Jenkins controller: 1
Executors: 1-2
Build isolation: Docker-based builds / agent
Build retention: ограничить сразу
Artifacts retention: ограничить сразу
Workspaces cleanup: включить сразу
```

Ожидаемая нагрузка от сборок зависит от конкретного проекта:

```text
small job: +1-3 GB RAM
medium job: +3-8 GB RAM
heavy job: +8-16+ GB RAM
CPU: возможны всплески до 100%
Disk: высокий риск роста cache, artifacts и workspaces
```

Это не базовая постоянная нагрузка, а переменная нагрузка проектов.

### 4.3. Disk Is The Main Constraint

Главный ограничитель - SSD, а не CPU/RAM.

Контролировать:

- Docker images/layers;
- Docker build cache;
- Jenkins workspaces;
- Jenkins build history;
- Jenkins artifacts;
- PostgreSQL WAL/dumps;
- logs;
- локальные backup-и;
- временные файлы агентных экспериментов.

Нужно держать минимум:

```text
150-200 GB free
```

Если свободного места меньше 150 GB, сначала чистить Docker/Jenkins/logs/backups, потом разворачивать новые проекты.

## 5. SSD SMART Snapshot

Проверенный диск:

```text
Model Number: MTFDKBA1T0QGN-1BN1AABHA
Capacity: 1.02 TB
Firmware: HPSQ050
NVMe Version: 1.4
SMART overall-health: PASSED
Temperature: 32 C
Available Spare: 100%
Percentage Used: 3%
Data Units Read: 12.2 TB
Data Units Written: 13.7 TB
Power On Hours: 5,778
Power Cycles: 452
Unsafe Shutdowns: 97
Media and Data Integrity Errors: 0
Critical Warning: 0
Warning Temperature Time: 0
Critical Temperature Time: 0
```

Вывод:

- SSD здоров;
- износ низкий;
- температура хорошая;
- ошибок носителя нет;
- критических предупреждений нет;
- `Unsafe Shutdowns: 97` - главный настораживающий показатель.

Перед постоянной серверной эксплуатацией нужно добиться, чтобы `unsafe_shutdowns` перестал расти.

## 6. SSD Resource Estimate

Точное паспортное TBW для `MTFDKBA1T0QGN-1BN1AABHA` не зафиксировано.

Расчет по SMART:

```text
Data Units Written: 13.7 TB
Percentage Used: 3%
13.7 TB / 0.03 = ~456 TBW
```

Для планирования:

```text
Expected class: ~400-600 TBW
Conservative estimate: 400 TBW
SMART-based estimate: ~456 TBW
Already written: 13.7 TB
Remaining to 400 TBW: ~386 TB
```

Примерный срок до 400 TBW:

```text
20 GB/day  -> ~52 years
50 GB/day  -> ~21 years
100 GB/day -> ~10.5 years
200 GB/day -> ~5.3 years
350 GB/day -> ~3 years
```

Для базовой инфраструктуры без тяжелых проектных нагрузок ожидаемый средний объем записи должен быть ближе к 20-80 GB/day, если настроены cleanup и retention.

## 7. Disk Layout

Рекомендуемая структура:

```text
/srv
  /caddy
  /forgejo
  /jenkins
  /postgres
  /projects
  /backups-local
  /health
```

Правила:

- не хранить бесконечно старые Docker images;
- не хранить бесконечно Jenkins artifacts;
- чистить workspaces;
- ограничить logs;
- registry не поднимать до реальной необходимости;
- локальные backup-и использовать только для быстрого rollback;
- настоящий backup должен быть вне этого SSD.

## 8. Backups

Рекомендуемая схема:

```text
main work: laptop server
quick rollback: local backup folder or external disk
real backup: cloud object storage
```

Рекомендуемый инструмент:

```text
restic + S3-compatible storage
```

Что бэкапить:

```text
PostgreSQL dumps
Forgejo repositories
Forgejo data/config
Jenkins home critical config
Jenkins jobs
Jenkins credentials/secrets
project docker-compose.yml files
.env files
Caddy config
important scripts
health metrics
```

Что не бэкапить в первую очередь:

```text
Docker images
Docker build cache
Jenkins workspaces
temporary files
node_modules
logs за все время
локальный registry целиком, если образы можно пересобрать
```

Retention:

```text
7 daily
4 weekly
6 monthly
```

Главное правило:

```text
Backup is valid only after restore test.
```

Раз в месяц проверять восстановление хотя бы в отдельную директорию или тестовую PostgreSQL-базу.

## 9. Fedora Headless Settings

### 9.1. Sleep And Lid

Сервер не должен засыпать.

Нужные значения:

```text
HandleLidSwitch=ignore
HandleLidSwitchExternalPower=ignore
HandleLidSwitchDocked=ignore
```

Также нужно отключить idle sleep/suspend/hibernate.

### 9.2. Power

Проверить в BIOS/UEFI:

- `Power on AC attach`;
- `Restore on AC power loss`;
- battery health mode;
- charge limit до 80%, если доступно;
- thermal profile;
- поведение при питании от сети.

Если ноут постоянно стоит на зарядке, желательно включить режим сохранения батареи или лимит заряда.

### 9.3. Network

Рекомендуется Ethernet.

Минимум:

- статический IP или DHCP reservation;
- SSH enabled;
- локальные DNS-имена или hosts entries;
- проверка SSH после reboot.

### 9.4. Updates

Практичный режим:

- обновлять Fedora вручную раз в 1-2 недели;
- перед крупными обновлениями проверять backup;
- после обновлений проверять Docker, PostgreSQL, Forgejo, Jenkins и Caddy.

### 9.5. Logs

Ограничить:

- Docker container logs;
- systemd journal;
- Jenkins logs;
- application logs;
- CI logs.

Иначе logs могут тихо съесть диск.

Для `systemd-journald` базовый лимит:

```text
SystemMaxUse=3G
RuntimeMaxUse=256M
MaxRetentionSec=75days
```

## 10. Temperature And Cooling

Текущий режим хороший:

- CPU frequencies ограничены;
- ноут стоит на металлической подставке;
- SSD temperature: 32 C;
- перегревов по SMART не было.

Цель:

```text
stability > peak performance
low noise > maximum boost
predictable temperature > aggressive clocks
```

Проверить:

- температуры под Jenkins build;
- температуры под Docker build;
- температуры под PostgreSQL maintenance;
- airflow при закрытой крышке;
- отсутствие регулярных SSD temperatures выше 70 C.

## 11. Health Checks Scope

Базовые проверки, для которых позже нужен отдельный monitoring-документ:

```text
df -h
```

```text
docker system df
```

```text
smartctl -a /dev/nvme0
```

```text
nvme smart-log /dev/nvme0
```

```text
systemctl --failed
```

```text
journalctl -p warning..alert --since "7 days ago"
```

Ключевые показатели:

```text
percentage_used
available_spare
media_errors
critical_warning
unsafe_shutdowns
temperature
free disk space
Docker cache size
Jenkins home size
Jenkins workspace size
PostgreSQL size
fresh backups
restore test status
```

Тревожные признаки:

- `media_errors` больше 0;
- `critical_warning` не 0;
- растет `unsafe_shutdowns`;
- быстрый рост `percentage_used`;
- SSD регулярно выше 70 C;
- свободного места меньше 150 GB;
- Jenkins home/workspaces быстро растут;
- Docker cache быстро растет;
- backup jobs падают;
- restore не проверен.

## 12. NVMe Metrics Collection

Рекомендуемая директория:

```text
/srv/health/nvme0
```

Рекомендуемые файлы:

```text
/srv/health/nvme0/smartctl-raw/YYYY-MM-DDTHH-MM-SS.txt
/srv/health/nvme0/nvme-smart-log-raw/YYYY-MM-DDTHH-MM-SS.txt
/srv/health/nvme0/metrics.csv
/srv/health/nvme0/metrics.jsonl
```

Частота:

```text
raw snapshot: daily
manual review: define in monitoring document
extra snapshot: after major update, heavy build, import, power event
```

Минимальные метрики:

```text
timestamp
temperature_c
available_spare_pct
percentage_used
tb_read_est
tb_written_est
power_cycles
power_on_hours
unsafe_shutdowns
media_errors
critical_warning
```

В backup обязательно включить:

```text
/srv/health/nvme0/metrics.csv
/srv/health/nvme0/metrics.jsonl
```

## 13. Practical Setup Order

### Step 1. BIOS/UEFI

Проверить power behavior, charge limit, thermal profile, Wake on LAN.

### Step 2. Fedora Headless

Отключить sleep, настроить lid behavior, включить SSH.

### Step 3. Network

Настроить Ethernet, static IP/DHCP reservation, локальные DNS names.

### Step 4. Disk And Logs

Создать `/srv`, настроить journal/Docker/Jenkins log limits.

### Step 5. Base Infrastructure

Поднимать базовый стек:

```text
Caddy
Forgejo
Jenkins
PostgreSQL
restic/BorgBackup
```

### Step 6. Backups

Настроить PostgreSQL dumps, Forgejo/Jenkins backups, restic repository, retention и restore test.

### Step 7. Load Check

Проверить:

- Jenkins build;
- Docker build;
- reboot;
- service autostart;
- Caddy routing;
- backup restore;
- disk growth after first builds.

## 14. Final Decision

Стартовый набор:

```text
Fedora + Docker Compose + Caddy + PostgreSQL + Forgejo + Jenkins + restic
```

Добавлять позже:

```text
Docker Registry
Uptime Kuma
Prometheus/Grafana/Loki
Plane
GitLab
```

Главные условия надежной работы:

- нештатные выключения должны прекратиться;
- backup должен уходить за пределы SSD;
- restore должен быть проверен;
- Docker/Jenkins/logs должны чиститься;
- на SSD должен оставаться свободный запас;
- Jenkins должен оставаться минимальным и контролируемым;
- нагрузку каждого пет-проекта нужно считать отдельно.
