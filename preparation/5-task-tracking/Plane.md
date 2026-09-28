# Plane Community Edition: установка и развёртывание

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

```bash
hostnamectl
```

```bash
timedatectl
```

```bash
free -h
```

```bash
df -h / /srv /var/lib/docker
```

```bash
nproc
```

### 3.2. Проверить Docker

```bash
sudo systemctl is-active docker
```

```bash
sudo docker version
```

```bash
sudo docker compose version
```

```bash
sudo docker info --format '{{.DockerRootDir}}'
```

### 3.3. Проверить LAN IP и порты

```bash
ip -brief -4 address
```

```bash
sudo ss -lntp | grep -E ':(3001|3443)[[:space:]]'
```

Последняя команда не должна находить слушающие процессы. Если она возвращает строку, сначала определить владельца порта и выбрать другое назначение с одновременным обновлением `Ports.md`.

### 3.4. Проверить firewalld

```bash
sudo systemctl is-active firewalld
```

```bash
sudo firewall-cmd --get-active-zones
```

```bash
sudo firewall-cmd --get-zone-of-interface=$(ip route show default | awk '/default/ {print $5; exit}')
```

Запомнить активную LAN-зону. В примерах ниже используется зона `home`; если сервер показывает другую доверенную LAN-зону, подставить её имя.

### 3.5. Проверить существующие контейнеры

```bash
sudo docker ps --format 'table {{.Names}}\t{{.Image}}\t{{.Ports}}'
```

```bash
sudo docker compose ls
```

Plane не должен использовать имена, volumes или project name существующих GitLab, Forgejo, Jenkins, SonarQube и PostgreSQL stack.

## 4. Подготовить каталог

Создать отдельный каталог:

```bash
sudo install -d -m 0750 -o root -g root /srv/plane
```

Перейти в root shell:

```bash
sudo -i
```

Перейти в каталог Plane:

```bash
cd /srv/plane
```

Все последующие серверные команды до `exit` выполняются из этого root shell.

## 5. Скачать официальный Community installer

Скачать `setup.sh` из последнего stable GitHub Release:

```bash
curl -fsSL -o setup.sh https://github.com/makeplane/plane/releases/latest/download/setup.sh
```

Проверить, что файл является shell script и не пуст:

```bash
file setup.sh
```

```bash
wc -l setup.sh
```

Просмотреть начало скачанного script перед запуском:

```bash
sed -n '1,120p' setup.sh
```

Сохранить checksum установленного installer:

```bash
sha256sum setup.sh
```

Сделать script исполняемым:

```bash
chmod 0750 setup.sh
```

Текущий `setup.sh` пытается повторно узнать latest release через `api.github.com`. Из-за [открытой ошибки installer](https://github.com/makeplane/plane/issues/9745) пустой ответ API не останавливает parent script. Проверить наличие проблемной строки:

```bash
grep -nF 'APP_RELEASE=$(checkLatestRelease)' setup.sh
```

Сохранить исходный installer и зафиксировать проверенный release `v1.4.2`:

```bash
sed -i.bak 's|APP_RELEASE=$(checkLatestRelease)|APP_RELEASE=v1.4.2|' setup.sh
```

Проверить замену:

```bash
grep -nF 'APP_RELEASE=v1.4.2' setup.sh
```

Если первая проверка не нашла строку, не выполнять замену вслепую: installer мог быть исправлен в новом release. Просмотреть определения `APP_RELEASE` и `checkLatestRelease`, затем заново сверить script с официальным release:

```bash
grep -nE 'APP_RELEASE|checkLatestRelease' setup.sh
```

## 6. Сгенерировать Compose-конфигурацию

Запустить menu-driven installer:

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

```bash
find /srv/plane/plane-app -maxdepth 1 -type f -printf '%f\n'
```

Ожидаются как минимум `docker-compose.yaml` и `plane.env`. Точные дополнительные файлы зависят от release.

Проверить итоговый Compose до запуска:

```bash
cd /srv/plane/plane-app
```

```bash
docker compose --env-file plane.env -f docker-compose.yaml config --quiet
```

## 7. Настроить Plane

Открыть environment file:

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

```bash
chmod 0600 /srv/plane/plane-app/plane.env
```

Проверить отсутствие незаполненных критичных secrets без вывода их значений:

```bash
grep -E '^(SECRET_KEY|LIVE_SERVER_SECRET_KEY|POSTGRES_PASSWORD|RABBITMQ_PASSWORD|AWS_ACCESS_KEY_ID|AWS_SECRET_ACCESS_KEY)=$' /srv/plane/plane-app/plane.env
```

Команда не должна ничего вывести.

Проверить итоговый Compose повторно:

```bash
docker compose --env-file plane.env -f docker-compose.yaml config --quiet
```

Посмотреть список image без вывода environment:

```bash
docker compose --env-file plane.env -f docker-compose.yaml config --images
```

## 8. Ограничить сетевой доступ

Открыть HTTP-порт только в доверенной LAN-зоне `home`:

```bash
firewall-cmd --permanent --zone=home --add-port=3001/tcp
```

Применить правила:

```bash
firewall-cmd --reload
```

Проверить правило:

```bash
firewall-cmd --zone=home --query-port=3001/tcp
```

Порт `3443` на первом этапе не открывать. Если активная LAN-зона называется иначе, не создавать новую зону вслепую: заменить `home` на фактическое имя из контрольной точки.

## 9. Запустить Plane

Вернуться в каталог installer:

```bash
cd /srv/plane
```

Запустить menu:

```bash
./setup.sh
```

Выбрать `2) Start`. Первый запуск загружает несколько images и выполняет migrations, поэтому может занять несколько минут.

Проверить stack:

```bash
cd /srv/plane/plane-app
```

```bash
docker compose --env-file plane.env -f docker-compose.yaml ps -a
```

Проверить migrator logs:

```bash
docker compose --env-file plane.env -f docker-compose.yaml logs --tail=200 migrator
```

Проверить API logs:

```bash
docker compose --env-file plane.env -f docker-compose.yaml logs --tail=200 api
```

Проверить публикацию порта:

```bash
ss -lntp | grep -E ':3001[[:space:]]'
```

Проверить HTTP локально на сервере:

```bash
curl -I http://127.0.0.1:3001
```

Проверить HTTP через LAN IP:

```bash
curl -I http://192.168.100.220:3001
```

Выйти из root shell:

```bash
exit
```

## 10. Проверить с рабочей станции

На Windows открыть PowerShell и проверить TCP:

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

```bash
sudo -i
```

```bash
cd /srv/plane/plane-app
```

```bash
docker compose --env-file plane.env -f docker-compose.yaml ps
```

### 12.2. Посмотреть logs через installer

```bash
cd /srv/plane
```

```bash
./setup.sh
```

Выбрать `6) View Logs` и нужный service. Выйти из follow-режима можно через `Ctrl+C`.

### 12.3. Перезапустить весь stack

```bash
cd /srv/plane
```

```bash
./setup.sh
```

Выбрать `4) Restart`.

### 12.4. Остановить весь stack

```bash
cd /srv/plane
```

```bash
./setup.sh
```

Выбрать `3) Stop`.

## 13. Backup

### 13.1. Создать application backup

Перейти в installer directory:

```bash
sudo -i
```

```bash
cd /srv/plane
```

Запустить menu:

```bash
./setup.sh
```

Выбрать `7) Backup Data`. Backup включает PostgreSQL, Valkey/RabbitMQ data в зависимости от текущего release и uploads. Фактический список файлов проверить в созданном timestamp-каталоге.

Найти последний backup:

```bash
find /srv/plane/plane-app/backup -mindepth 1 -maxdepth 2 -type f -printf '%TY-%Tm-%Td %TH:%TM %p\n' | sort
```

Проверить размеры:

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

```bash
sudo -i
```

```bash
cd /srv/plane
```

```bash
curl -fsSL -o setup.sh.new https://github.com/makeplane/plane/releases/latest/download/setup.sh
```

Проверить начало нового installer:

```bash
sed -n '1,120p' setup.sh.new
```

Заменить installer после проверки:

```bash
mv setup.sh.new setup.sh
```

Восстановить executable bit:

```bash
chmod 0750 setup.sh
```

Запустить menu:

```bash
./setup.sh
```

Выбрать `5) Upgrade`. После завершения сравнить `variables-upgrade.env` с `plane.env`, перенести новые обязательные variables и только затем запустить stack.

## 15. Диагностика

### 15.1. Контейнеры не стартуют

```bash
sudo -i
```

```bash
cd /srv/plane/plane-app
```

```bash
docker compose --env-file plane.env -f docker-compose.yaml ps -a
```

```bash
docker compose --env-file plane.env -f docker-compose.yaml logs --tail=300
```

Искать первую ошибку migrator, PostgreSQL, RabbitMQ или MinIO, а не только последующие ошибки зависимых services.

### 15.2. Web UI открывается с неправильными redirects

Проверить значения без вывода secrets:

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

```bash
sudo ss -lntp | grep -E ':(3001|3443)[[:space:]]'
```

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
