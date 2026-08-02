# Laptop Setting Up

## 1. Context

Ноутбук планируется использовать как тихий локальный сервер для инфраструктуры проекта `Business Metrics Workspace`.

Роль ноутбука:

- держать локальные Git-репозитории;
- держать трекинг задач;
- запускать CI/CD;
- держать PostgreSQL;
- запускать приложение и вспомогательные сервисы;
- выполнять регулярные бэкапы;
- работать headless под Fedora.

Рабочая станция на базе `i7-12700 + RTX 5060 Ti` остается основной машиной для повседневной работы, IDE, браузеров, экспериментов и тяжелых задач.

Ноутбук:

- модель: HP EliteBook 860 G11;
- CPU: Intel Core Ultra 7 155H;
- RAM: 64 GB DDR5;
- OS: Fedora headless;
- SSD: NVMe M.2 1 TB;
- охлаждение: частоты придушены, ноут стоит на металлической подставке.

## 2. Общий вывод

Использовать этот ноутбук как локальный сервер - хорошая идея.

Для выбранной инфраструктуры железа более чем достаточно. CPU будет нужен в основном всплесками: сборка, тесты, импорт данных, аналитические запросы. В простое большую часть времени сервер будет почти не нагружен.

64 GB RAM дают большой запас для:

- PostgreSQL;
- Forgejo;
- Woodpecker CI;
- Docker Compose;
- Caddy;
- приложения;
- Plane, если он позже понадобится;
- временных CI-задач и импорта данных.

Главные риски не в CPU или RAM, а в:

- надежности SSD;
- заполнении диска Docker-образами, CI-cache и бэкапами;
- нештатных выключениях;
- отсутствии проверенных бэкапов;
- лишнем усложнении инфраструктуры.

## 3. Рекомендуемая роль ноутбука

Ноутбук стоит использовать как постоянный локальный сервер:

```text
Fedora headless
  ├─ PostgreSQL
  ├─ Docker / Docker Compose
  ├─ Caddy
  ├─ Forgejo
  ├─ Woodpecker CI
  ├─ Business Metrics Workspace
  └─ restic/BorgBackup
```

Опционально позже:

```text
  ├─ Plane
  ├─ Docker Registry
  ├─ Uptime Kuma
  └─ Prometheus/Grafana/Loki, если реально понадобится наблюдаемость
```

На старте не рекомендуется поднимать:

```text
GitLab
Jenkins
Kubernetes
Jira
тяжелый мониторинг с первого дня
```

Причина: ноутбук потянет, но эксплуатационная сложность вырастет быстрее, чем практическая польза.

## 4. Оценка ресурсов

### 4.1. Базовый стек

Если поднять:

```text
Caddy
Forgejo
Woodpecker CI
PostgreSQL
Business Metrics Workspace
backup jobs
```

Ожидаемая нагрузка:

```text
RAM idle: 3-7 GB
RAM peak: 8-18 GB
CPU idle: почти 0
CPU peak: кратковременные всплески на сборках, тестах и импортах
Disk: умеренно, основной рост от Docker, базы и артефактов
```

Для 64 GB RAM это легкий режим.

### 4.2. Расширенный стек

Если дополнительно поднять:

```text
Plane
Docker Registry
Uptime Kuma
Redis
Prometheus
Grafana
Loki
```

Ожидаемая нагрузка:

```text
RAM idle: 10-18 GB
RAM peak: 20-35 GB
CPU idle: 2-8%
CPU peak: до 100% во время сборок, импортов или тяжелых запросов
Disk: 100-300+ GB со временем
```

Ноутбук это потянет, но для MVP такой стек избыточен.

### 4.3. Главный ограничитель

Главный ограничитель - не процессор и не память, а диск:

- Docker images/layers;
- CI workspaces/cache;
- локальный registry;
- PostgreSQL WAL и dumps;
- логи;
- локальные бэкапы.

Нужно следить за свободным местом и не хранить бесконечные артефакты.

## 5. SSD: данные SMART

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

### 5.1. Идентификация модели

По строке модели `MTFDKBA1T0QGN-1BN1AABHA` диск выглядит как Micron OEM NVMe SSD для HP, а не как розничная модель с отдельной публичной страницей продукта.

Признаки:

- `MTF...` - типичный префикс Micron;
- `1T0` - емкость 1 TB;
- `HPSQ050` - HP-oriented firmware;
- NVMe 1.4 и power states до 6.3 W соответствуют client/OEM NVMe-накопителю для ноутбуков.

Публичный datasheet именно по этому полному OEM part number может быть недоступен. Поэтому для практической оценки ресурса лучше опираться не на похожие consumer-модели, а на собственные SMART-данные диска.

### 5.2. Расчетный TBW по SMART

Точное паспортное TBW для `MTFDKBA1T0QGN-1BN1AABHA` не зафиксировано в этом документе как подтвержденное значение.

Но текущий SMART дает полезную оценку:

```text
Data Units Written: 13.7 TB
Percentage Used: 3%
```

Если 13.7 TB соответствуют примерно 3% расчетного ресурса, то полный расчетный ресурс получается:

```text
13.7 TB / 0.03 = ~456 TBW
```

Так как `Percentage Used` округляется и является оценкой контроллера, для планирования стоит использовать диапазон:

```text
Ожидаемый класс ресурса: ~400-600 TBW
Консервативная оценка: 400 TBW
Оценка по текущему SMART: ~456 TBW
```

Для планирования сервера лучше считать от консервативной оценки:

```text
Уже записано: 13.7 TB
Консервативный ресурс: 400 TBW
Остаток до 400 TBW: ~386 TB
```

Примерная долговечность при разных объемах записи:

```text
20 GB/day  -> ~52 года до 400 TBW
50 GB/day  -> ~21 год до 400 TBW
100 GB/day -> ~10.5 лет до 400 TBW
200 GB/day -> ~5.3 года до 400 TBW
350 GB/day -> ~3 года до 400 TBW
```

Для текущей инфраструктуры ожидаемый средний объем записи должен быть намного ближе к 20-80 GB/day, если не хранить бесконечные Docker layers, registry, CI cache и логи.

## 6. SSD: вывод

Состояние SSD хорошее.

Положительные признаки:

- health check пройден;
- износ всего 3%;
- резерв 100%;
- температура 32 C;
- ошибок носителя нет;
- критических предупреждений нет;
- перегревов по SMART не было.

Записано 13.7 TB - это немного для 1 TB NVMe. Для локального сервера с умеренной нагрузкой диск должен спокойно прожить 2-3 года, если нет скрытого брака или внезапной поломки.

Оценка:

```text
2 года: почти наверняка нормально
3 года: очень вероятно нормально
5 лет: возможно, но уже зависит от нагрузки, температуры, питания и удачи
```

Что настораживает:

```text
Unsafe Shutdowns: 97
```

Это не катастрофа, но показатель, что раньше ноут часто выключался нештатно. Для серверной роли это нужно исправить: питание, sleep, крышка, корректное завершение работы.

## 7. Рекомендации по диску

Держать минимум 150-200 GB свободными.

Желательно не поднимать Docker Registry до момента, когда он реально понадобится. Если registry появится, сразу настроить retention/cleanup.

Не хранить бесконечно:

- старые Docker images;
- build cache;
- CI workspaces;
- старые logs;
- временные uploads;
- локальные бэкапы за все время.

Пример логического размещения:

```text
/srv
  /app
  /postgres
  /forgejo
  /woodpecker
  /registry
  /backups-local
```

Локальные бэкапы на том же SSD полезны только для быстрого rollback. Настоящий бэкап должен быть вне этого диска.

## 8. Бэкапы

Рекомендуемая схема:

```text
Основная работа: ноут-сервер
Быстрый локальный rollback: локальная папка или внешний диск
Настоящий бэкап: облако
```

Рекомендуемый инструмент:

```text
restic + S3-compatible storage
```

Подходящие облачные хранилища:

- Backblaze B2;
- Cloudflare R2;
- Wasabi;
- AWS S3;
- Yandex Object Storage;
- Selectel S3;
- Timeweb Cloud S3.

Что бэкапить:

```text
PostgreSQL dumps
Forgejo repositories
Forgejo data/config
app uploads
docker-compose.yml
.env files
Caddy config
Woodpecker config/secrets
важные scripts
```

Что не бэкапить в первую очередь:

```text
Docker images
CI cache
node_modules
temporary files
logs за все время
локальный registry целиком, если образы можно пересобрать
```

Рекомендуемая retention policy:

```text
7 daily
4 weekly
6 monthly
```

Обязательное правило:

```text
Бэкап считается рабочим только после тестового восстановления.
```

Раз в месяц нужно проверять restore хотя бы в отдельную директорию или тестовую PostgreSQL-базу.

## 9. Fedora: настройки для headless-сервера

### 9.1. Sleep и крышка

Проверить, что ноут не уходит в sleep при закрытой крышке.

Нужно настроить поведение:

```text
HandleLidSwitch=ignore
HandleLidSwitchExternalPower=ignore
HandleLidSwitchDocked=ignore
```

Также проверить, что сервер не засыпает сам по idle timeout.

### 9.2. Питание

Проверить в BIOS/UEFI:

- есть ли `Power on AC attach`;
- есть ли `Restore on AC power loss`;
- есть ли battery health mode;
- можно ли ограничить заряд батареи до 80%;
- включен ли корректный thermal profile.

Если ноут постоянно стоит на зарядке, желательно включить режим сохранения батареи или лимит заряда.

### 9.3. Сеть

Если возможно, подключить ноут по Ethernet.

Причины:

- стабильнее для Git/CI;
- лучше для SSH;
- меньше случайных обрывов;
- предсказуемее для деплоя и бэкапов.

Рекомендуется:

- закрепить статический IP на роутере;
- настроить локальные DNS-имена или entries в hosts;
- держать SSH-доступ включенным;
- проверить доступ после перезагрузки.

### 9.4. Обновления

Обновления делать регулярно, но не превращать сервер в экспериментальную систему.

Практичный режим:

- обновлять систему вручную раз в 1-2 недели;
- перед крупными обновлениями проверять бэкап;
- после обновлений проверять Docker, PostgreSQL, Forgejo, Woodpecker, Caddy.

### 9.5. Логи

Настроить разумные лимиты логов.

Особенно важно ограничить:

- Docker container logs;
- systemd journal;
- application logs;
- CI logs.

Иначе логи могут тихо съесть диск.

## 10. Температура и охлаждение

Текущий режим хороший:

- частоты CPU придушены;
- ноут стоит на металлической подставке;
- SMART показывает SSD temperature 32 C;
- перегрева по SMART не было.

Для серверной роли это лучше, чем максимальная производительность.

Цель:

```text
стабильность > пик производительности
низкий шум > максимальный boost
предсказуемая температура > агрессивные частоты
```

Рекомендации:

- не перекрывать вентиляцию;
- не держать ноут на мягкой поверхности;
- проверить температуры под CI-сборкой;
- проверить температуры под импортом данных;
- если корпус закрыт, убедиться, что airflow не страдает.

## 11. Наблюдение за состоянием

Минимально раз в месяц проверять:

```text
df -h
docker system df
smartctl -a /dev/nvme0
nvme smart-log /dev/nvme0
systemctl --failed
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
свободное место
размер Docker cache
размер PostgreSQL
наличие свежих бэкапов
успешность restore test
```

Тревожные признаки:

- `media_errors` больше 0;
- `critical_warning` не 0;
- быстрый рост `percentage_used`;
- SSD регулярно выше 70 C;
- свободного места меньше 150 GB;
- растет число `unsafe_shutdowns`;
- не проходят backup jobs;
- не получается восстановиться из бэкапа.

### 11.1. Автоматический сбор сырых метрик M.2

Лучше не ограничиваться ручной проверкой раз в месяц. Стоит автоматически сохранять сырые снимки состояния диска, чтобы потом построить график и увидеть динамику.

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

Сырые `.txt` нужны, чтобы сохранить оригинальный вывод команд без потери деталей. `metrics.csv` и `metrics.jsonl` нужны для графиков и анализа.

Минимальные поля для `metrics.csv`:

```text
timestamp,
temperature_c,
available_spare_pct,
percentage_used,
data_units_read,
data_units_written,
tb_read_est,
tb_written_est,
host_read_commands,
host_write_commands,
controller_busy_time,
power_cycles,
power_on_hours,
unsafe_shutdowns,
media_errors,
num_err_log_entries,
warning_temp_time,
critical_temp_time,
critical_warning
```

Такой CSV потом легко открыть в spreadsheet, Python, DuckDB, Grafana, Metabase или обычном SQL.

### 11.2. Как часто собирать

Практичный режим:

```text
raw snapshot: 1 раз в день
monthly manual review: 1 раз в месяц
extra snapshot: после крупного обновления, CI-нагрузки, импорта или сбоя питания
```

Раз в день достаточно, потому что SSD-износ меняется медленно. Если захочется график температуры под нагрузкой, можно временно собирать каждые 5 минут во время теста, но постоянно так делать не обязательно.

### 11.3. Что анализировать по динамике

Основные графики:

```text
tb_written_est over time
percentage_used over time
temperature_c over time
unsafe_shutdowns over time
media_errors over time
available_spare_pct over time
```

Полезные производные метрики:

```text
GB written per day
GB written per week
estimated TBW per year
estimated years to 400 TBW
estimated years to 456 TBW
```

Простая формула:

```text
GB/day = (tb_written_today - tb_written_previous) * 1024 / days_between
```

Оценка срока:

```text
years_to_400_tbw = (400 - current_tb_written) / annual_tb_written
years_to_456_tbw = (456 - current_tb_written) / annual_tb_written
```

### 11.4. Пример shell-скрипта для сбора

Пример можно положить на сервер как:

```text
/usr/local/sbin/collect-nvme-health.sh
```

Скрипт:

```bash
#!/usr/bin/env bash
set -euo pipefail

DEVICE="/dev/nvme0"
BASE_DIR="/srv/health/nvme0"
TS="$(date -Iseconds)"
FILE_TS="$(date '+%Y-%m-%dT%H-%M-%S')"

RAW_SMARTCTL_DIR="$BASE_DIR/smartctl-raw"
RAW_NVME_DIR="$BASE_DIR/nvme-smart-log-raw"
CSV="$BASE_DIR/metrics.csv"
JSONL="$BASE_DIR/metrics.jsonl"

mkdir -p "$RAW_SMARTCTL_DIR" "$RAW_NVME_DIR"

smartctl -a "$DEVICE" > "$RAW_SMARTCTL_DIR/$FILE_TS.txt"
nvme smart-log "$DEVICE" > "$RAW_NVME_DIR/$FILE_TS.txt"

NVME_RAW="$(nvme smart-log "$DEVICE")"

get_value() {
  local label="$1"
  echo "$NVME_RAW" | awk -F: -v label="$label" '$1 ~ label {gsub(/^[ \t]+|[ \t]+$/, "", $2); print $2; exit}'
}

critical_warning="$(get_value '^critical_warning')"
temperature_raw="$(get_value '^temperature')"
available_spare_raw="$(get_value '^available_spare ')"
percentage_used_raw="$(get_value '^percentage_used')"
data_units_read_raw="$(get_value '^Data Units Read')"
data_units_written_raw="$(get_value '^Data Units Written')"
host_read_commands_raw="$(get_value '^host_read_commands')"
host_write_commands_raw="$(get_value '^host_write_commands')"
controller_busy_time="$(get_value '^controller_busy_time')"
power_cycles="$(get_value '^power_cycles')"
power_on_hours="$(get_value '^power_on_hours')"
unsafe_shutdowns="$(get_value '^unsafe_shutdowns')"
media_errors="$(get_value '^media_errors')"
num_err_log_entries="$(get_value '^num_err_log_entries')"
warning_temp_time="$(get_value '^Warning Temperature Time')"
critical_temp_time="$(get_value '^Critical Temperature Time')"

temperature_c="$(echo "$temperature_raw" | grep -oE '[0-9]+' | head -n1)"
available_spare_pct="$(echo "$available_spare_raw" | grep -oE '[0-9]+' | head -n1)"
percentage_used="$(echo "$percentage_used_raw" | grep -oE '[0-9]+' | head -n1)"
data_units_read="$(echo "$data_units_read_raw" | awk '{print $1}' | tr -d ',')"
data_units_written="$(echo "$data_units_written_raw" | awk '{print $1}' | tr -d ',')"
host_read_commands="$(echo "$host_read_commands_raw" | tr -d ',')"
host_write_commands="$(echo "$host_write_commands_raw" | tr -d ',')"

# NVMe Data Unit is 512,000 bytes.
tb_read_est="$(awk -v du="$data_units_read" 'BEGIN {printf "%.3f", du * 512000 / 1000000000000}')"
tb_written_est="$(awk -v du="$data_units_written" 'BEGIN {printf "%.3f", du * 512000 / 1000000000000}')"

if [ ! -f "$CSV" ]; then
  echo "timestamp,temperature_c,available_spare_pct,percentage_used,data_units_read,data_units_written,tb_read_est,tb_written_est,host_read_commands,host_write_commands,controller_busy_time,power_cycles,power_on_hours,unsafe_shutdowns,media_errors,num_err_log_entries,warning_temp_time,critical_temp_time,critical_warning" > "$CSV"
fi

echo "$TS,$temperature_c,$available_spare_pct,$percentage_used,$data_units_read,$data_units_written,$tb_read_est,$tb_written_est,$host_read_commands,$host_write_commands,$controller_busy_time,$power_cycles,$power_on_hours,$unsafe_shutdowns,$media_errors,$num_err_log_entries,$warning_temp_time,$critical_temp_time,$critical_warning" >> "$CSV"

printf '{"timestamp":"%s","temperature_c":%s,"available_spare_pct":%s,"percentage_used":%s,"data_units_read":%s,"data_units_written":%s,"tb_read_est":%s,"tb_written_est":%s,"host_read_commands":%s,"host_write_commands":%s,"controller_busy_time":%s,"power_cycles":%s,"power_on_hours":%s,"unsafe_shutdowns":%s,"media_errors":%s,"num_err_log_entries":%s,"warning_temp_time":%s,"critical_temp_time":%s,"critical_warning":%s}\n' \
  "$TS" "$temperature_c" "$available_spare_pct" "$percentage_used" "$data_units_read" "$data_units_written" "$tb_read_est" "$tb_written_est" "$host_read_commands" "$host_write_commands" "$controller_busy_time" "$power_cycles" "$power_on_hours" "$unsafe_shutdowns" "$media_errors" "$num_err_log_entries" "$warning_temp_time" "$critical_temp_time" "$critical_warning" >> "$JSONL"
```

Права:

```bash
sudo install -m 0755 collect-nvme-health.sh /usr/local/sbin/collect-nvme-health.sh
```

### 11.5. Автоматизация через systemd timer

Service:

```ini
# /etc/systemd/system/collect-nvme-health.service
[Unit]
Description=Collect NVMe health metrics

[Service]
Type=oneshot
ExecStart=/usr/local/sbin/collect-nvme-health.sh
```

Timer:

```ini
# /etc/systemd/system/collect-nvme-health.timer
[Unit]
Description=Daily NVMe health metrics collection

[Timer]
OnCalendar=daily
Persistent=true

[Install]
WantedBy=timers.target
```

Включение:

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now collect-nvme-health.timer
sudo systemctl list-timers collect-nvme-health.timer
```

Ручной запуск:

```bash
sudo systemctl start collect-nvme-health.service
```

### 11.6. Что включить в бэкап

Директорию с метриками стоит бэкапить вместе с остальными важными данными:

```text
/srv/health/nvme0/metrics.csv
/srv/health/nvme0/metrics.jsonl
```

Сырые `.txt` можно хранить локально 6-12 месяцев, а в облако отправлять только CSV/JSONL. Если места достаточно, можно бэкапить и raw snapshots.

Минимальная ценность для будущего анализа - `metrics.csv` и `metrics.jsonl`.

## 12. Практический порядок настройки

### Шаг 1. BIOS/UEFI

Проверить:

- battery health / charge limit;
- power on after AC restore;
- wake on LAN, если нужен;
- thermal profile;
- поведение при питании от сети.

### Шаг 2. Fedora power settings

Отключить sleep для серверного режима.

Проверить поведение при закрытии крышки.

### Шаг 3. Сеть

Настроить:

- Ethernet, если возможно;
- статический IP или DHCP reservation;
- SSH;
- локальные имена для сервисов.

### Шаг 4. Диск и директории

Создать понятную структуру в `/srv`.

Настроить лимиты логов и политику очистки Docker.

### Шаг 5. Инфраструктура

Поднимать сначала базовый стек:

```text
Caddy
Forgejo
Woodpecker CI
PostgreSQL
Business Metrics Workspace
restic/BorgBackup
```

Plane и registry добавить позже, если появится реальная необходимость.

### Шаг 6. Бэкапы

Настроить:

- PostgreSQL dumps;
- restic backup в облако;
- retention policy;
- restore test.

### Шаг 7. Проверка под нагрузкой

Проверить:

- CI-сборку;
- импорт данных;
- перезагрузку ноутбука;
- автозапуск сервисов;
- доступность сервисов через Caddy;
- восстановление из бэкапа.

## 13. Итоговое решение

Ноутбук подходит для роли локального headless-сервера.

Рекомендуется использовать его для инфраструктуры проекта, но не перегружать стек лишними системами на старте.

Стартовый набор:

```text
Fedora + Docker Compose + Caddy + PostgreSQL + Forgejo + Woodpecker CI + app + restic
```

Добавлять позже:

```text
Plane
Docker Registry
Uptime Kuma
Prometheus/Grafana/Loki
```

Главные условия надежной работы:

- нештатные выключения должны прекратиться;
- бэкапы должны уходить в облако;
- restore должен быть проверен;
- Docker и логи должны чиститься;
- на SSD должен оставаться свободный запас;
- ноут должен оставаться холодным и скучным.
