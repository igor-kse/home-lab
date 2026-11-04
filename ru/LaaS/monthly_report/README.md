# Monthly Report Metrics

> Блоки PowerShell/Bash ниже также сохранены в папке `scripts-README` рядом с документом; ссылка стоит перед каждым блоком. Это отдельные шаги инструкции, а не единый установщик: соблюдайте порядок, условия, пользователя и рабочий каталог, заменяйте указанные в тексте значения. Для сохранения переменных между шагами запускайте PowerShell-файлы через `. 'полный\путь\файл.ps1'`, Bash-файлы — через `source '/полный/путь/файл.sh'` в той же сессии соответствующей оболочки. Команды `exit`, подключения SSH и вход в WSL сохраняют исходное поведение; следующие шаги выполняйте в оболочке, указанной в тексте. Конфигурации, вывод команд и прочие блоки не являются скриптами. Архивные документы остаются архивными.

Цель: фиксировать минимальный набор данных, из которого позже можно строить графики, отчеты и автоматические проверки состояния локальной инфраструктуры.

## Ежедневно Автоматически

### 1. NVMe SMART raw

Команды:

Файл скрипта: [README.block-001.sh](scripts-README/README.block-001.sh).

```bash
smartctl -a /dev/nvme0
```

Файл скрипта: [README.block-002.sh](scripts-README/README.block-002.sh).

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

Файл скрипта: [README.block-003.sh](scripts-README/README.block-003.sh).

```bash
df -h
```

Файл скрипта: [README.block-004.sh](scripts-README/README.block-004.sh).

```bash
df -B1
```

Для графиков:

- свободное место по разделам;
- занятое место по разделам.

### 3. Docker disk usage

Команды:

Файл скрипта: [README.block-005.sh](scripts-README/README.block-005.sh).

```bash
docker system df
```

Файл скрипта: [README.block-006.sh](scripts-README/README.block-006.sh).

```bash
docker images
```

Файл скрипта: [README.block-007.sh](scripts-README/README.block-007.sh).

```bash
docker ps -a
```

Файл скрипта: [README.block-008.sh](scripts-README/README.block-008.sh).

```bash
docker volume ls
```

Для графиков:

- images;
- containers;
- volumes;
- build cache.

Для последующего машинного анализа полезно также сохранять JSONL-friendly raw output:

Файл скрипта: [README.block-009.sh](scripts-README/README.block-009.sh).

```bash
docker images --format '{{json .}}'
```

Файл скрипта: [README.block-010.sh](scripts-README/README.block-010.sh).

```bash
docker ps -a --format '{{json .}}'
```

Файл скрипта: [README.block-011.sh](scripts-README/README.block-011.sh).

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

Файл скрипта: [README.block-012.sh](scripts-README/README.block-012.sh).

```bash
systemctl --failed
```

Для регистрации:

- есть failed services;
- нет failed services.

### 7. Journal disk usage

Команда:

Файл скрипта: [README.block-013.sh](scripts-README/README.block-013.sh).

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

Файл скрипта: [README.block-014.sh](scripts-README/README.block-014.sh).

```bash
uptime
```

Файл скрипта: [README.block-015.sh](scripts-README/README.block-015.sh).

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

Файл скрипта: [README.block-016.sh](scripts-README/README.block-016.sh).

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

Файл скрипта: [README.block-017.sh](scripts-README/README.block-017.sh).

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
