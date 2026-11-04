# Metrics Automation Plan

> Блоки PowerShell/Bash ниже также сохранены в папке `scripts-Automation Plan` рядом с документом; ссылка стоит перед каждым блоком. Это отдельные шаги инструкции, а не единый установщик: соблюдайте порядок, условия, пользователя и рабочий каталог, заменяйте указанные в тексте значения. Для сохранения переменных между шагами запускайте PowerShell-файлы через `. 'полный\путь\файл.ps1'`, Bash-файлы — через `source '/полный/путь/файл.sh'` в той же сессии соответствующей оболочки. Команды `exit`, подключения SSH и вход в WSL сохраняют исходное поведение; следующие шаги выполняйте в оболочке, указанной в тексте. Конфигурации, вывод команд и прочие блоки не являются скриптами. Архивные документы остаются архивными.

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

Файл скрипта: [Automation Plan.block-001.sh](scripts-Automation%20Plan/Automation%20Plan.block-001.sh).

```bash
smartctl -a /dev/nvme0
```

Файл скрипта: [Automation Plan.block-002.sh](scripts-Automation%20Plan/Automation%20Plan.block-002.sh).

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

Файл скрипта: [Automation Plan.block-003.sh](scripts-Automation%20Plan/Automation%20Plan.block-003.sh).

```bash
df -h
```

Файл скрипта: [Automation Plan.block-004.sh](scripts-Automation%20Plan/Automation%20Plan.block-004.sh).

```bash
df -B1
```

Файл скрипта: [Automation Plan.block-005.sh](scripts-Automation%20Plan/Automation%20Plan.block-005.sh).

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

Файл скрипта: [Automation Plan.block-006.sh](scripts-Automation%20Plan/Automation%20Plan.block-006.sh).

```bash
docker system df
```

Файл скрипта: [Automation Plan.block-007.sh](scripts-Automation%20Plan/Automation%20Plan.block-007.sh).

```bash
docker images
```

Файл скрипта: [Automation Plan.block-008.sh](scripts-Automation%20Plan/Automation%20Plan.block-008.sh).

```bash
docker ps -a
```

Файл скрипта: [Automation Plan.block-009.sh](scripts-Automation%20Plan/Automation%20Plan.block-009.sh).

```bash
docker volume ls
```

Файл скрипта: [Automation Plan.block-010.sh](scripts-Automation%20Plan/Automation%20Plan.block-010.sh).

```bash
docker images --format '{{json .}}'
```

Файл скрипта: [Automation Plan.block-011.sh](scripts-Automation%20Plan/Automation%20Plan.block-011.sh).

```bash
docker ps -a --format '{{json .}}'
```

Файл скрипта: [Automation Plan.block-012.sh](scripts-Automation%20Plan/Automation%20Plan.block-012.sh).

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

Файл скрипта: [Automation Plan.block-013.sh](scripts-Automation%20Plan/Automation%20Plan.block-013.sh).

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

Файл скрипта: [Automation Plan.block-014.sh](scripts-Automation%20Plan/Automation%20Plan.block-014.sh).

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

Файл скрипта: [Automation Plan.block-015.sh](scripts-Automation%20Plan/Automation%20Plan.block-015.sh).

```bash
uptime
```

Файл скрипта: [Automation Plan.block-016.sh](scripts-Automation%20Plan/Automation%20Plan.block-016.sh).

```bash
free -h
```

Файл скрипта: [Automation Plan.block-017.sh](scripts-Automation%20Plan/Automation%20Plan.block-017.sh).

```bash
hostnamectl
```

Файл скрипта: [Automation Plan.block-018.sh](scripts-Automation%20Plan/Automation%20Plan.block-018.sh).

```bash
timedatectl
```

Файл скрипта: [Automation Plan.block-019.sh](scripts-Automation%20Plan/Automation%20Plan.block-019.sh).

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

Файл скрипта: [Automation Plan.block-020.sh](scripts-Automation%20Plan/Automation%20Plan.block-020.sh).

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

Файл скрипта: [Automation Plan.block-021.sh](scripts-Automation%20Plan/Automation%20Plan.block-021.sh).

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

Файл скрипта: [Automation Plan.block-022.sh](scripts-Automation%20Plan/Automation%20Plan.block-022.sh).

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

Файл скрипта: [Automation Plan.block-023.sh](scripts-Automation%20Plan/Automation%20Plan.block-023.sh).

```bash
du -sh /srv/jenkins
```

Файл скрипта: [Automation Plan.block-024.sh](scripts-Automation%20Plan/Automation%20Plan.block-024.sh).

```bash
du -sh /srv/jenkins/jobs 2>/dev/null
```

Файл скрипта: [Automation Plan.block-025.sh](scripts-Automation%20Plan/Automation%20Plan.block-025.sh).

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

Файл скрипта: [Automation Plan.block-026.sh](scripts-Automation%20Plan/Automation%20Plan.block-026.sh).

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
