# Metrics Automation Plan

Цель: автоматически сохранять raw snapshots состояния сервера в отдельную папку, которую можно синхронизировать с репозиторием и позже использовать для графиков, нормализации и monthly reports.

## 1. Основная Идея

На сервере создается отдельная директория:

```text
/srv/metrics
```

Внутри нее каждая группа метрик лежит в своей папке:

```text
/srv/metrics
  /smart
  /disk
  /docker
  /jenkins
  /postgres
  /systemd
  /journal
  /system
  /backups
```

Каждый запуск команды пишет новый файл. Старые файлы не перезаписываются.

## 2. Формат Имен Файлов

Формат:

```text
<metric-slug>_<YYYY-MM-DDTHH-MM-SS>.<extension>
```

Примеры:

```text
smartctl-a_2026-08-03T09-15-00.txt
nvme-smart-log_2026-08-03T09-15-00.txt
df-h_2026-08-03T09-15-00.txt
df-B1_2026-08-03T09-15-00.txt
docker-system-df_2026-08-03T09-15-00.txt
docker-ps-a_2026-08-03T09-15-00.txt
docker-images-jsonl_2026-08-03T09-15-00.jsonl
free-h_2026-08-03T09-15-00.txt
```

Правила:

- в имени файла нет пробелов;
- `/`, `\`, `:`, `*`, `?`, quotes не используются;
- timestamp один на весь snapshot run;
- raw text сохраняется как `.txt`;
- line-delimited JSON сохраняется как `.jsonl`;
- машинно-читаемые сводки позже можно добавлять как `.csv`.

## 3. Daily Snapshot

Минимальный ежедневный набор.

### SMART

Папка:

```text
/srv/metrics/smart
```

Команды:

```bash
smartctl -a /dev/nvme0
```

```bash
nvme smart-log /dev/nvme0
```

Файлы:

```text
smartctl-a_<timestamp>.txt
nvme-smart-log_<timestamp>.txt
```

### Disk

Папка:

```text
/srv/metrics/disk
```

Команды:

```bash
df -h
```

```bash
df -B1
```

```bash
du -sh /srv/*
```

Файлы:

```text
df-h_<timestamp>.txt
df-B1_<timestamp>.txt
du-srv_<timestamp>.txt
```

### Docker

Папка:

```text
/srv/metrics/docker
```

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

```bash
docker images --format '{{json .}}'
```

```bash
docker ps -a --format '{{json .}}'
```

```bash
docker volume ls --format '{{json .}}'
```

Файлы:

```text
docker-system-df_<timestamp>.txt
docker-images_<timestamp>.txt
docker-ps-a_<timestamp>.txt
docker-volume-ls_<timestamp>.txt
docker-images-jsonl_<timestamp>.jsonl
docker-ps-a-jsonl_<timestamp>.jsonl
docker-volume-ls-jsonl_<timestamp>.jsonl
```

Если Docker еще не установлен, команда должна сохранять файл с текстом ошибки или статусом `docker not installed`.

### Systemd

Папка:

```text
/srv/metrics/systemd
```

Команда:

```bash
systemctl --failed
```

Файл:

```text
systemctl-failed_<timestamp>.txt
```

### Journal

Папка:

```text
/srv/metrics/journal
```

Команда:

```bash
journalctl --disk-usage
```

Файл:

```text
journal-disk-usage_<timestamp>.txt
```

### System

Папка:

```text
/srv/metrics/system
```

Команды:

```bash
uptime
```

```bash
free -h
```

```bash
hostnamectl
```

```bash
timedatectl
```

```bash
uname -r
```

Файлы:

```text
uptime_<timestamp>.txt
free-h_<timestamp>.txt
hostnamectl_<timestamp>.txt
timedatectl_<timestamp>.txt
uname-r_<timestamp>.txt
```

## 4. Monthly Snapshot

Раз в месяц полезно сохранять более шумные данные.

### Journal Warnings

Папка:

```text
/srv/metrics/journal
```

Команда:

```bash
journalctl -p warning..alert --since "30 days ago"
```

Файл:

```text
journal-warning-alert-30d_<timestamp>.txt
```

### Docker Verbose Disk Usage

Папка:

```text
/srv/metrics/docker
```

Команда:

```bash
docker system df -v
```

Файл:

```text
docker-system-df-v_<timestamp>.txt
```

### Updates Snapshot

Папка:

```text
/srv/metrics/system
```

Команда:

```bash
dnf check-update
```

Файл:

```text
dnf-check-update_<timestamp>.txt
```

Важно: `dnf check-update` может возвращать non-zero exit code, если обновления есть. Это не ошибка сбора метрик.

## 5. После Установки Jenkins

Папка:

```text
/srv/metrics/jenkins
```

Команды:

```bash
du -sh /srv/jenkins
```

```bash
du -sh /srv/jenkins/jobs 2>/dev/null
```

```bash
du -sh /srv/jenkins/workspace 2>/dev/null
```

Файлы:

```text
jenkins-du-root_<timestamp>.txt
jenkins-du-jobs_<timestamp>.txt
jenkins-du-workspace_<timestamp>.txt
```

Если Jenkins directory еще не создана, сохранять статус `jenkins not installed`.

## 6. После Установки PostgreSQL

Папка:

```text
/srv/metrics/postgres
```

Команды:

```bash
du -sh /srv/postgres-main
```

Позже, когда будет понятен способ запуска PostgreSQL:

```sql
select datname, pg_size_pretty(pg_database_size(datname)) from pg_database order by pg_database_size(datname) desc;
```

Файлы:

```text
postgres-du-main_<timestamp>.txt
postgres-db-sizes_<timestamp>.txt
```

## 7. После Настройки Backups

Папка:

```text
/srv/metrics/backups
```

Данные:

```text
last backup status
backup repository size
last restore test result
```

Файлы:

```text
backup-status_<timestamp>.txt
backup-repo-size_<timestamp>.txt
restore-test-status_<timestamp>.txt
```

## 8. Рекомендуемая Автоматизация

Два systemd timer:

```text
collect-server-metrics-daily.timer
collect-server-metrics-monthly.timer
```

Daily:

```text
OnCalendar=daily
Persistent=true
```

Monthly:

```text
OnCalendar=monthly
Persistent=true
```

Скрипты:

```text
/usr/local/sbin/collect-server-metrics-daily.sh
/usr/local/sbin/collect-server-metrics-monthly.sh
```

Локальное хранилище:

```text
/srv/metrics
```

Синхронизация в репозиторий должна быть отдельным шагом, не частью сбора метрик. Так сбор не зависит от Git/network состояния.

## 9. Правила Синхронизации

Рекомендуемая логика:

```text
collect metrics -> write to /srv/metrics -> sync/copy to repo -> commit manually or by separate automation
```

Не смешивать:

- сбор метрик;
- нормализацию;
- построение графиков;
- Git commit/push.

Так проще отлаживать и меньше риск потерять raw data.

## 10. Что Не Делать На Старте

Не удалять автоматически:

- Docker images;
- Docker volumes;
- Jenkins workspaces;
- logs;
- old raw metrics.

Сначала только сбор и регистрация. Cleanup должен быть отдельным ручным или явно подтвержденным процессом.
