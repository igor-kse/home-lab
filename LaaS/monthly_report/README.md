# Monthly Report Metrics

Цель: фиксировать минимальный набор данных, из которого позже можно строить графики, отчеты и автоматические проверки состояния локальной инфраструктуры.

## Ежедневно Автоматически

### 1. NVMe SMART raw

Команды:

```bash
smartctl -a /dev/nvme0
```

```bash
nvme smart-log /dev/nvme0
```

Для графиков:

- температура;
- износ;
- TB written/read;
- unsafe shutdowns;
- media errors.

### 2. Disk usage

Команды:

```bash
df -h
```

```bash
df -B1
```

Для графиков:

- свободное место по разделам;
- занятое место по разделам.

### 3. Docker disk usage

Команды:

```bash
docker system df
```

```bash
docker images
```

```bash
docker ps -a
```

```bash
docker volume ls
```

Для графиков:

- images;
- containers;
- volumes;
- build cache.

Для последующего машинного анализа полезно также сохранять JSONL-friendly raw output:

```bash
docker images --format '{{json .}}'
```

```bash
docker ps -a --format '{{json .}}'
```

```bash
docker volume ls --format '{{json .}}'
```

Цель:

- видеть накопление образов;
- видеть остановленные контейнеры;
- видеть volumes, которые пережили контейнеры;
- позже строить отчет по возрасту, размеру и количеству Docker-объектов.

### 4. Jenkins storage usage

Данные:

```text
размер /srv/jenkins
```

Отдельно полезно после установки Jenkins:

- jobs;
- workspaces;
- build history;
- artifacts.

### 5. PostgreSQL storage usage

Данные:

```text
размер /srv/postgres-main
```

Позже можно добавить размеры баз через SQL, когда PostgreSQL будет поднят.

### 6. Systemd failed units

Команда:

```bash
systemctl --failed
```

Для регистрации:

- есть failed services;
- нет failed services.

### 7. Journal disk usage

Команда:

```bash
journalctl --disk-usage
```

Цель: видеть, как ведет себя лимит:

```text
SystemMaxUse=3G
MaxRetentionSec=75days
```

### 8. Basic system load snapshot

Команды:

```bash
uptime
```

```bash
free -h
```

Для общей картины:

- load average;
- RAM usage;
- uptime.

## Раз В Месяц

### 1. Warning/error journal slice

Команда:

```bash
journalctl -p warning..alert --since "30 days ago"
```

Цель: сохранить raw output для последующего анализа.

### 2. Top disk consumers

Данные:

```text
размеры /srv/*
```

Цель: видеть, что растет:

- Jenkins;
- Docker;
- PostgreSQL;
- projects;
- backups.

### 3. Backup status

Данные:

- последний успешный backup;
- размер backup repo;
- результат restore-test.

Формализовать после настройки backup-стека.

### 4. Docker cleanup candidate report

Данные:

- старые images;
- список `docker images`;
- список `docker ps -a`;
- старые volumes;
- список `docker volume ls`;
- build cache.

Важно: сначала отчет, потом ручное решение чистить или нет.

### 5. Jenkins cleanup candidate report

Данные:

- старые builds;
- workspaces;
- artifacts.

Важно: сначала отчет, потом ручное решение чистить или нет.

### 6. Security/update snapshot

Команда:

```bash
dnf check-update
```

Цель: видеть, какие обновления накопились. Автообновление не подразумевается.

## Предлагаемая Структура Данных

```text
monthly_report/
  README.md
  commands.md
  metrics/
    smart/
    disk/
    docker/
    jenkins/
    postgres/
    systemd/
    journal/
    system/
    backups/
```

Формат daily snapshot:

```text
metrics/<category>/YYYY-MM-DDTHH-MM-SS.<txt|csv|jsonl>
```

## Первый Минимум

Для первой автоматизации достаточно начать с:

- SMART;
- disk;
- Docker;
- systemd failed;
- journal size;
- system load.

Jenkins, PostgreSQL и backup-метрики добавить после установки соответствующих сервисов.
