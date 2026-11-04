# Plane Community Edition: установка и развёртывание

> Блоки PowerShell/Bash ниже также сохранены в папке `scripts-Plane` рядом с документом; ссылка стоит перед каждым блоком. Это отдельные шаги инструкции, а не единый установщик: соблюдайте порядок, условия, пользователя и рабочий каталог, заменяйте указанные в тексте значения. Для сохранения переменных между шагами запускайте PowerShell-файлы через `. 'полный\путь\файл.ps1'`, Bash-файлы — через `source '/полный/путь/файл.sh'` в той же сессии соответствующей оболочки. Команды `exit`, подключения SSH и вход в WSL сохраняют исходное поведение; следующие шаги выполняйте в оболочке, указанной в тексте. Конфигурации, вывод команд и прочие блоки не являются скриптами. Архивные документы остаются архивными.

## 1. Цель и итоговая схема

Эта инструкция разворачивает Plane Community Edition на Fedora-сервере `elitebook-server` через официальный Docker Compose installer.

Итоговая схема первого этапа:

```text
Рабочий компьютер
  `-- http://192.168.100.220:3001
                       |
                       v
              Plane proxy container
                       |
       +---------------+----------------+
       |               |                |
       v               v                v
  Plane web/API   background workers   live service
       |
       +-- PostgreSQL
       +-- Valkey
       +-- RabbitMQ
       `-- MinIO
```

Все компоненты Plane первого этапа живут в отдельном Compose stack и не используют `postgres-main`, bundled PostgreSQL GitLab или общую сеть `infrastructure`.

Каталог установки:

```text
/srv/plane/
  setup.sh
  plane-app/
    docker-compose.yaml
    plane.env
    backup/
```

Web-порт первого этапа:

```text
http://192.168.100.220:3001
```

Инструкция подготовлена по официальной документации, актуальной на **29 сентября 2026 года**.

> Все команды выполняются на Fedora-сервере через SSH. Каждая команда вынесена в отдельный блок, чтобы её можно было копировать отдельно.

## 2. Принятые решения

### 2.1. Community Edition

Используется Plane Community Edition:

- исходный код открыт под AGPL v3.0;
- функциональность соответствует Free tier;
- обновления контролирует владелец инстанса;
- платная Commercial Edition для домашнего стенда не требуется.

Официальная документация активнее предлагает Commercial Edition с бесплатным тарифом, однако Community Edition остаётся отдельным поддерживаемым вариантом и устанавливается через `setup.sh` из GitHub Releases.

### 2.2. Штатный self-contained stack

На первом этапе используются компоненты, созданные установщиком Plane:

- PostgreSQL;
- Valkey;
- RabbitMQ;
- MinIO;
- Plane web, API, workers, live и proxy.

Это тяжелее общей базы, но упрощает первую установку, обновление и восстановление. Интеграцию с `postgres-main` не выполнять без отдельной причины и отдельного плана миграции.

### 2.3. Docker volumes

Официальный Community Compose использует named volumes для PostgreSQL, Valkey, RabbitMQ, uploads и proxy data. Не удалять volumes командами `docker compose down -v` или `docker volume rm`.

Backup из `setup.sh` сохраняет данные в подкаталог `plane-app/backup/<timestamp>`; копия только на том же SSD не защищает от поломки диска.

### 2.4. Порты

Используются:

| Назначение | Host port | Container port | Применение |
|---|---:|---:|---|
| Plane HTTP | `3001/tcp` | `80/tcp` | основной LAN-доступ |
| Plane HTTPS | `3443/tcp` | `443/tcp` | резерв под встроенный proxy; на первом этапе не используется |

Официальный Community Compose публикует proxy в host mode и не закрепляет публикацию за конкретным LAN IP. Поэтому доступ ограничивается Fedora firewalld домашней LAN-зоной. Port forwarding на роутере не настраивается.

Позже Plane можно поставить за общим Caddy и убрать прямой LAN-доступ к `3001`.

### 2.5. Версии и обновления

Официальный CE installer определяет последний stable release и создаёт `plane.env` с конкретным значением `APP_RELEASE`. На дату актуализации инструкции используется `v1.4.2`; не заменять его псевдонимом `stable`. Не запускать Upgrade автоматически и не выполнять произвольный `docker compose pull`.

В текущем installer есть открытая ошибка: если запрос к GitHub Releases API не возвращает tag, script продолжает работу с пустым `APP_RELEASE` и выводит `invalid reference format`. Для воспроизводимой первой установки ниже явно фиксируется проверенный release `v1.4.2`.

Перед обновлением:

1. прочитать changelog;
2. создать backup через `setup.sh`;
3. скопировать backup и `plane.env` с ноутбука;
4. выполнить Upgrade вручную;
5. сравнить `variables-upgrade.env` с текущим `plane.env`;
6. проверить вход, projects, work items и MCP.

### 2.6. Ресурсы

Plane состоит из нескольких контейнеров. На старте не задавать произвольные жёсткие `mem_limit`: сначала измерить реальное потребление рядом с GitLab и SonarQube.

Первый практический режим:

- один пользователь;
- несколько проектов;
- без SMTP;
- без публичного доступа;
- без OpenSearch;
- без автоматических AI agents Plane;
- без внешних integrations.

## 3. Контрольная точка перед установкой

### 3.1. Проверить сервер

Файл скрипта: [Plane.block-001.sh](scripts-Plane/Plane.block-001.sh).

```bash
hostnamectl
```

Файл скрипта: [Plane.block-002.sh](scripts-Plane/Plane.block-002.sh).

```bash
timedatectl
```

Файл скрипта: [Plane.block-003.sh](scripts-Plane/Plane.block-003.sh).

```bash
free -h
```

Файл скрипта: [Plane.block-004.sh](scripts-Plane/Plane.block-004.sh).

```bash
df -h / /srv /var/lib/docker
```

Файл скрипта: [Plane.block-005.sh](scripts-Plane/Plane.block-005.sh).

```bash
nproc
```

### 3.2. Проверить Docker

Файл скрипта: [Plane.block-006.sh](scripts-Plane/Plane.block-006.sh).

```bash
sudo systemctl is-active docker
```

Файл скрипта: [Plane.block-007.sh](scripts-Plane/Plane.block-007.sh).

```bash
sudo docker version
```

Файл скрипта: [Plane.block-008.sh](scripts-Plane/Plane.block-008.sh).

```bash
sudo docker compose version
```

Файл скрипта: [Plane.block-009.sh](scripts-Plane/Plane.block-009.sh).

```bash
sudo docker info --format '{{.DockerRootDir}}'
```

### 3.3. Проверить LAN IP и порты

Файл скрипта: [Plane.block-010.sh](scripts-Plane/Plane.block-010.sh).

```bash
ip -brief -4 address
```

Файл скрипта: [Plane.block-011.sh](scripts-Plane/Plane.block-011.sh).

```bash
sudo ss -lntp | grep -E ':(3001|3443)[[:space:]]'
```

Последняя команда не должна находить слушающие процессы. Если она возвращает строку, сначала определить владельца порта и выбрать другое назначение с одновременным обновлением `Ports.md`.

### 3.4. Проверить firewalld

Файл скрипта: [Plane.block-012.sh](scripts-Plane/Plane.block-012.sh).

```bash
sudo systemctl is-active firewalld
```

Файл скрипта: [Plane.block-013.sh](scripts-Plane/Plane.block-013.sh).

```bash
sudo firewall-cmd --get-active-zones
```

Файл скрипта: [Plane.block-014.sh](scripts-Plane/Plane.block-014.sh).

```bash
sudo firewall-cmd --get-zone-of-interface=$(ip route show default | awk '/default/ {print $5; exit}')
```

Запомнить активную LAN-зону. В примерах ниже используется зона `home`; если сервер показывает другую доверенную LAN-зону, подставить её имя.

### 3.5. Проверить существующие контейнеры

Файл скрипта: [Plane.block-015.sh](scripts-Plane/Plane.block-015.sh).

```bash
sudo docker ps --format 'table {{.Names}}\t{{.Image}}\t{{.Ports}}'
```

Файл скрипта: [Plane.block-016.sh](scripts-Plane/Plane.block-016.sh).

```bash
sudo docker compose ls
```

Plane не должен использовать имена, volumes или project name существующих GitLab, Forgejo, Jenkins, SonarQube и PostgreSQL stack.

## 4. Подготовить каталог

Создать отдельный каталог:

Файл скрипта: [Plane.block-017.sh](scripts-Plane/Plane.block-017.sh).

```bash
sudo install -d -m 0750 -o root -g root /srv/plane
```

Перейти в root shell:

Файл скрипта: [Plane.block-018.sh](scripts-Plane/Plane.block-018.sh).

```bash
sudo -i
```

Перейти в каталог Plane:

Файл скрипта: [Plane.block-019.sh](scripts-Plane/Plane.block-019.sh).

```bash
cd /srv/plane
```

Все последующие серверные команды до `exit` выполняются из этого root shell.

## 5. Скачать официальный Community installer

Скачать `setup.sh` из последнего stable GitHub Release:

Файл скрипта: [Plane.block-020.sh](scripts-Plane/Plane.block-020.sh).

```bash
curl -fsSL -o setup.sh https://github.com/makeplane/plane/releases/latest/download/setup.sh
```

Проверить, что файл является shell script и не пуст:

Файл скрипта: [Plane.block-021.sh](scripts-Plane/Plane.block-021.sh).

```bash
file setup.sh
```

Файл скрипта: [Plane.block-022.sh](scripts-Plane/Plane.block-022.sh).

```bash
wc -l setup.sh
```

Просмотреть начало скачанного script перед запуском:

Файл скрипта: [Plane.block-023.sh](scripts-Plane/Plane.block-023.sh).

```bash
sed -n '1,120p' setup.sh
```

Сохранить checksum установленного installer:

Файл скрипта: [Plane.block-024.sh](scripts-Plane/Plane.block-024.sh).

```bash
sha256sum setup.sh
```

Сделать script исполняемым:

Файл скрипта: [Plane.block-025.sh](scripts-Plane/Plane.block-025.sh).

```bash
chmod 0750 setup.sh
```

Текущий `setup.sh` пытается повторно узнать latest release через `api.github.com`. Из-за [открытой ошибки installer](https://github.com/makeplane/plane/issues/9745) пустой ответ API не останавливает parent script. Проверить наличие проблемной строки:

Файл скрипта: [Plane.block-026.sh](scripts-Plane/Plane.block-026.sh).

```bash
grep -nF 'APP_RELEASE=$(checkLatestRelease)' setup.sh
```

Сохранить исходный installer и зафиксировать проверенный release `v1.4.2`:

Файл скрипта: [Plane.block-027.sh](scripts-Plane/Plane.block-027.sh).

```bash
sed -i.bak 's|APP_RELEASE=$(checkLatestRelease)|APP_RELEASE=v1.4.2|' setup.sh
```

Проверить замену:

Файл скрипта: [Plane.block-028.sh](scripts-Plane/Plane.block-028.sh).

```bash
grep -nF 'APP_RELEASE=v1.4.2' setup.sh
```

Если первая проверка не нашла строку, не выполнять замену вслепую: installer мог быть исправлен в новом release. Просмотреть определения `APP_RELEASE` и `checkLatestRelease`, затем заново сверить script с официальным release:

Файл скрипта: [Plane.block-029.sh](scripts-Plane/Plane.block-029.sh).

```bash
grep -nE 'APP_RELEASE|checkLatestRelease' setup.sh
```

## 6. Сгенерировать Compose-конфигурацию

Запустить menu-driven installer:

Файл скрипта: [Plane.block-030.sh](scripts-Plane/Plane.block-030.sh).

```bash
./setup.sh
```

В меню:

1. выбрать `1) Install (x86_64)`;
2. убедиться, что installer показывает `selected release (v1.4.2)`, а не пустые скобки `()`;
3. дождаться создания `plane-app`;
4. если installer предлагает собрать images локально, ответить `N`: для `v1.4.2` используются готовые AMD64 images;
5. после повторного появления меню выбрать `8) Exit`;
6. пока не запускать сервисы.

Если вывод содержит `Failed to check for the latest release`, `selected release ()`, `invalid reference format` или `Invalid arguments supplied`, установка не завершена. Не выбирать `Start`: вернуться к исправлению `setup.sh` выше и повторно выбрать `Install`. Частично созданный `plane-app` вручную не удалять — при повторном Install script синхронизирует конфигурацию и сохраняет свои backup-копии.

Проверить созданные файлы:

Файл скрипта: [Plane.block-031.sh](scripts-Plane/Plane.block-031.sh).

```bash
find /srv/plane/plane-app -maxdepth 1 -type f -printf '%f\n'
```

Ожидаются как минимум `docker-compose.yaml` и `plane.env`. Точные дополнительные файлы зависят от release.

Проверить итоговый Compose до запуска:

Файл скрипта: [Plane.block-032.sh](scripts-Plane/Plane.block-032.sh).

```bash
cd /srv/plane/plane-app
```

Файл скрипта: [Plane.block-033.sh](scripts-Plane/Plane.block-033.sh).

```bash
docker compose --env-file plane.env -f docker-compose.yaml config --quiet
```

## 7. Настроить Plane

Открыть environment file:

Файл скрипта: [Plane.block-034.sh](scripts-Plane/Plane.block-034.sh).

```bash
sudoedit /srv/plane/plane-app/plane.env
```

Найти существующие ключи и привести их к следующему виду:

```dotenv
APP_DOMAIN=192.168.100.220
APP_RELEASE=v1.4.2
LISTEN_HTTP_PORT=3001
LISTEN_HTTPS_PORT=3443
WEB_URL=http://192.168.100.220:3001
CORS_ALLOWED_ORIGINS=http://192.168.100.220:3001
DEBUG=0
```

Это configuration snippet, а не команда shell.

Не заменять сгенерированные значения следующих secrets простыми примерами:

```text
SECRET_KEY
LIVE_SERVER_SECRET_KEY
POSTGRES_PASSWORD
RABBITMQ_PASSWORD
AWS_ACCESS_KEY_ID
AWS_SECRET_ACCESS_KEY
```

Ограничить доступ к конфигурации:

Файл скрипта: [Plane.block-035.sh](scripts-Plane/Plane.block-035.sh).

```bash
chmod 0600 /srv/plane/plane-app/plane.env
```

Проверить отсутствие незаполненных критичных secrets без вывода их значений:

Файл скрипта: [Plane.block-036.sh](scripts-Plane/Plane.block-036.sh).

```bash
grep -E '^(SECRET_KEY|LIVE_SERVER_SECRET_KEY|POSTGRES_PASSWORD|RABBITMQ_PASSWORD|AWS_ACCESS_KEY_ID|AWS_SECRET_ACCESS_KEY)=$' /srv/plane/plane-app/plane.env
```

Команда не должна ничего вывести.

Проверить итоговый Compose повторно:

Файл скрипта: [Plane.block-037.sh](scripts-Plane/Plane.block-037.sh).

```bash
docker compose --env-file plane.env -f docker-compose.yaml config --quiet
```

Посмотреть список image без вывода environment:

Файл скрипта: [Plane.block-038.sh](scripts-Plane/Plane.block-038.sh).

```bash
docker compose --env-file plane.env -f docker-compose.yaml config --images
```

## 8. Ограничить сетевой доступ

Открыть HTTP-порт только в доверенной LAN-зоне `home`:

Файл скрипта: [Plane.block-039.sh](scripts-Plane/Plane.block-039.sh).

```bash
firewall-cmd --permanent --zone=home --add-port=3001/tcp
```

Применить правила:

Файл скрипта: [Plane.block-040.sh](scripts-Plane/Plane.block-040.sh).

```bash
firewall-cmd --reload
```

Проверить правило:

Файл скрипта: [Plane.block-041.sh](scripts-Plane/Plane.block-041.sh).

```bash
firewall-cmd --zone=home --query-port=3001/tcp
```

Порт `3443` на первом этапе не открывать. Если активная LAN-зона называется иначе, не создавать новую зону вслепую: заменить `home` на фактическое имя из контрольной точки.

## 9. Запустить Plane

Вернуться в каталог installer:

Файл скрипта: [Plane.block-042.sh](scripts-Plane/Plane.block-042.sh).

```bash
cd /srv/plane
```

Запустить menu:

Файл скрипта: [Plane.block-043.sh](scripts-Plane/Plane.block-043.sh).

```bash
./setup.sh
```

Выбрать `2) Start`. Первый запуск загружает несколько images и выполняет migrations, поэтому может занять несколько минут.

Проверить stack:

Файл скрипта: [Plane.block-044.sh](scripts-Plane/Plane.block-044.sh).

```bash
cd /srv/plane/plane-app
```

Файл скрипта: [Plane.block-045.sh](scripts-Plane/Plane.block-045.sh).

```bash
docker compose --env-file plane.env -f docker-compose.yaml ps -a
```

Проверить migrator logs:

Файл скрипта: [Plane.block-046.sh](scripts-Plane/Plane.block-046.sh).

```bash
docker compose --env-file plane.env -f docker-compose.yaml logs --tail=200 migrator
```

Проверить API logs:

Файл скрипта: [Plane.block-047.sh](scripts-Plane/Plane.block-047.sh).

```bash
docker compose --env-file plane.env -f docker-compose.yaml logs --tail=200 api
```

Проверить публикацию порта:

Файл скрипта: [Plane.block-048.sh](scripts-Plane/Plane.block-048.sh).

```bash
ss -lntp | grep -E ':3001[[:space:]]'
```

Проверить HTTP локально на сервере:

Файл скрипта: [Plane.block-049.sh](scripts-Plane/Plane.block-049.sh).

```bash
curl -I http://127.0.0.1:3001
```

Проверить HTTP через LAN IP:

Файл скрипта: [Plane.block-050.sh](scripts-Plane/Plane.block-050.sh).

```bash
curl -I http://192.168.100.220:3001
```

Выйти из root shell:

Файл скрипта: [Plane.block-051.sh](scripts-Plane/Plane.block-051.sh).

```bash
exit
```

## 10. Проверить с рабочей станции

На Windows открыть PowerShell и проверить TCP:

Файл скрипта: [Plane.block-052.ps1](scripts-Plane/Plane.block-052.ps1).

```powershell
Test-NetConnection 192.168.100.220 -Port 3001
```

Открыть в браузере:

```text
http://192.168.100.220:3001
```

Создать первый account и workspace через web UI. Не включать публичную регистрацию, если она не нужна.

Минимальная структура workspace:

```text
Workspace: Personal Development

Projects:
  NotifyMe
  Infrastructure
  Experiments

States:
  Backlog
  Ready for agent
  In progress
  In review
  Done
```

## 11. Следующий этап: подключить Plane MCP

Установка и первичная настройка Plane на этом завершены. Создание отдельного token, определение workspace slug, проверка API и подключение MCP к Codex описаны в [Plane-MCP.md](Plane-MCP.md). Эти действия не являются обязательными для запуска и обычной работы Plane.

## 12. Повседневные операции

### 12.1. Посмотреть состояние

Файл скрипта: [Plane.block-053.sh](scripts-Plane/Plane.block-053.sh).

```bash
sudo -i
```

Файл скрипта: [Plane.block-054.sh](scripts-Plane/Plane.block-054.sh).

```bash
cd /srv/plane/plane-app
```

Файл скрипта: [Plane.block-055.sh](scripts-Plane/Plane.block-055.sh).

```bash
docker compose --env-file plane.env -f docker-compose.yaml ps
```

### 12.2. Посмотреть logs через installer

Файл скрипта: [Plane.block-056.sh](scripts-Plane/Plane.block-056.sh).

```bash
cd /srv/plane
```

Файл скрипта: [Plane.block-057.sh](scripts-Plane/Plane.block-057.sh).

```bash
./setup.sh
```

Выбрать `6) View Logs` и нужный service. Выйти из follow-режима можно через `Ctrl+C`.

### 12.3. Перезапустить весь stack

Файл скрипта: [Plane.block-058.sh](scripts-Plane/Plane.block-058.sh).

```bash
cd /srv/plane
```

Файл скрипта: [Plane.block-059.sh](scripts-Plane/Plane.block-059.sh).

```bash
./setup.sh
```

Выбрать `4) Restart`.

### 12.4. Остановить весь stack

Файл скрипта: [Plane.block-060.sh](scripts-Plane/Plane.block-060.sh).

```bash
cd /srv/plane
```

Файл скрипта: [Plane.block-061.sh](scripts-Plane/Plane.block-061.sh).

```bash
./setup.sh
```

Выбрать `3) Stop`.

## 13. Backup

### 13.1. Создать application backup

Перейти в installer directory:

Файл скрипта: [Plane.block-062.sh](scripts-Plane/Plane.block-062.sh).

```bash
sudo -i
```

Файл скрипта: [Plane.block-063.sh](scripts-Plane/Plane.block-063.sh).

```bash
cd /srv/plane
```

Запустить menu:

Файл скрипта: [Plane.block-064.sh](scripts-Plane/Plane.block-064.sh).

```bash
./setup.sh
```

Выбрать `7) Backup Data`. Backup включает PostgreSQL, Valkey/RabbitMQ data в зависимости от текущего release и uploads. Фактический список файлов проверить в созданном timestamp-каталоге.

Найти последний backup:

Файл скрипта: [Plane.block-065.sh](scripts-Plane/Plane.block-065.sh).

```bash
find /srv/plane/plane-app/backup -mindepth 1 -maxdepth 2 -type f -printf '%TY-%Tm-%Td %TH:%TM %p\n' | sort
```

Проверить размеры:

Файл скрипта: [Plane.block-066.sh](scripts-Plane/Plane.block-066.sh).

```bash
du -sh /srv/plane/plane-app/backup/*
```

Скопировать отдельно `plane.env` в защищённое backup-хранилище. Не добавлять его в Git.

### 13.2. Минимальная политика

Для личного стенда достаточно:

- backup перед каждым update;
- периодический backup при накоплении важных задач;
- копия последнего backup вне SSD ноутбука;
- отдельная копия `plane.env`;
- один тест восстановления после стабилизации установки.

## 14. Обновление

Не обновлять Plane только потому, что доступна новая версия. Обновляться вручную после просмотра Community changelog или при наличии нужного исправления.

Перед update создать backup по предыдущему разделу.

Скачать свежий installer:

Файл скрипта: [Plane.block-067.sh](scripts-Plane/Plane.block-067.sh).

```bash
sudo -i
```

Файл скрипта: [Plane.block-068.sh](scripts-Plane/Plane.block-068.sh).

```bash
cd /srv/plane
```

Файл скрипта: [Plane.block-069.sh](scripts-Plane/Plane.block-069.sh).

```bash
curl -fsSL -o setup.sh.new https://github.com/makeplane/plane/releases/latest/download/setup.sh
```

Проверить начало нового installer:

Файл скрипта: [Plane.block-070.sh](scripts-Plane/Plane.block-070.sh).

```bash
sed -n '1,120p' setup.sh.new
```

Заменить installer после проверки:

Файл скрипта: [Plane.block-071.sh](scripts-Plane/Plane.block-071.sh).

```bash
mv setup.sh.new setup.sh
```

Восстановить executable bit:

Файл скрипта: [Plane.block-072.sh](scripts-Plane/Plane.block-072.sh).

```bash
chmod 0750 setup.sh
```

Запустить menu:

Файл скрипта: [Plane.block-073.sh](scripts-Plane/Plane.block-073.sh).

```bash
./setup.sh
```

Выбрать `5) Upgrade`. После завершения сравнить `variables-upgrade.env` с `plane.env`, перенести новые обязательные variables и только затем запустить stack.

## 15. Диагностика

### 15.1. Контейнеры не стартуют

Файл скрипта: [Plane.block-074.sh](scripts-Plane/Plane.block-074.sh).

```bash
sudo -i
```

Файл скрипта: [Plane.block-075.sh](scripts-Plane/Plane.block-075.sh).

```bash
cd /srv/plane/plane-app
```

Файл скрипта: [Plane.block-076.sh](scripts-Plane/Plane.block-076.sh).

```bash
docker compose --env-file plane.env -f docker-compose.yaml ps -a
```

Файл скрипта: [Plane.block-077.sh](scripts-Plane/Plane.block-077.sh).

```bash
docker compose --env-file plane.env -f docker-compose.yaml logs --tail=300
```

Искать первую ошибку migrator, PostgreSQL, RabbitMQ или MinIO, а не только последующие ошибки зависимых services.

### 15.2. Web UI открывается с неправильными redirects

Проверить значения без вывода secrets:

Файл скрипта: [Plane.block-078.sh](scripts-Plane/Plane.block-078.sh).

```bash
grep -E '^(APP_DOMAIN|LISTEN_HTTP_PORT|LISTEN_HTTPS_PORT|WEB_URL|CORS_ALLOWED_ORIGINS|DEBUG)=' plane.env
```

После изменения `plane.env` выполнить Restart через `setup.sh`.

### 15.3. Installer получил пустой release

Характерный вывод:

```text
Failed to check for the latest release. Exiting...
selected release ()
invalid reference format
Invalid arguments supplied
```

Это не означает отсутствие поддержки `x86_64`: installer не получил tag release, но из-за своей ошибки продолжил выполнение с пустым `APP_RELEASE`. Не запускать частично созданный stack. Вернуться в `/srv/plane`, применить фиксацию `v1.4.2` из раздела 5 и повторно выбрать `Install`.

### 15.4. Порт занят

Файл скрипта: [Plane.block-079.sh](scripts-Plane/Plane.block-079.sh).

```bash
sudo ss -lntp | grep -E ':(3001|3443)[[:space:]]'
```

Файл скрипта: [Plane.block-080.sh](scripts-Plane/Plane.block-080.sh).

```bash
sudo docker ps --format 'table {{.Names}}\t{{.Ports}}'
```

Не менять порт только в одном месте: одновременно обновить `LISTEN_HTTP_PORT`, `WEB_URL`, `CORS_ALLOWED_ORIGINS`, firewall и `Ports.md`.

### 15.5. MCP не подключается

Сначала проверить обычный web/API-доступ к Plane, затем перейти к [Plane-MCP.md](Plane-MCP.md). MCP запускается на рабочей станции и не является контейнером основного Plane stack.

## 16. Что считается завершённой установкой

- `http://192.168.100.220:3001` открывается с рабочей станции;
- создан workspace и тестовый project;
- можно создать work item и изменить его state;
- после reboot контейнеры возвращаются в рабочее состояние;
- firewalld открывает `3001` только в доверенной LAN-зоне;
- создан первый backup;
- `plane.env` сохранён вне Git.

## 17. Источники

- [Plane Community Edition: Docker Compose](https://developers.plane.so/self-hosting/methods/docker-compose)
- [Plane editions](https://developers.plane.so/self-hosting/editions-and-versions)
- [Plane self-hosted architecture](https://developers.plane.so/self-hosting/plane-architecture)
- [Environment variables](https://developers.plane.so/self-hosting/govern/environment-variables)
- [Community CLI](https://developers.plane.so/self-hosting/manage/prime-cli)
- [Backup and restore](https://developers.plane.so/self-hosting/manage/backup-restore)
- [Upgrade Plane](https://developers.plane.so/self-hosting/manage/upgrade-plane)
- [Plane release v1.4.2](https://github.com/makeplane/plane/releases/tag/v1.4.2)
- [Installer bug: empty release and `invalid reference format`](https://github.com/makeplane/plane/issues/9745)
