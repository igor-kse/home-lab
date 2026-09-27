# GitLab CE: установка и первоначальная настройка

## 1. Цель и итоговая схема

Развернуть self-managed GitLab Community Edition на Fedora-сервере в Docker Compose и использовать его как основной Git hosting для домашних проектов.

После выполнения инструкции должны работать:

```text
Рабочий компьютер
  |-- Web: http://192.168.100.220:8929
  `-- Git over SSH: ssh://git@192.168.100.220:2424/OWNER/REPOSITORY.git

Fedora server: 192.168.100.220
  `-- Docker container: gitlab
      |-- GitLab Rails, Workhorse, NGINX и Gitaly
      |-- встроенный PostgreSQL
      `-- встроенный Redis
```

GitLab Runner в эту инструкцию намеренно не входит. Он будет установлен и зарегистрирован отдельно на этапе `preparation/2-cicd`.

Также пока не настраиваются:

- Container Registry;
- Pages;
- SMTP и отправка почты;
- Caddy, DNS-имя и HTTPS;
- публичный доступ из интернета;
- миграция и удаление Forgejo;
- миграция Jenkins pipeline.

До завершения проверки GitLab существующие Forgejo и Jenkins не удалять. Они могут временно работать параллельно на своих портах.

## 2. Принятые решения

### 2.1. GitLab CE, а не EE

Используется официальный образ Community Edition:

```text
gitlab/gitlab-ce:19.4.1-ce.0
```

Тег зафиксирован на конкретной версии. Не использовать `latest`: с ним обычный `docker compose pull` может незаметно перескочить через несколько версий, тогда как GitLab требует соблюдать upgrade path и обязательные промежуточные версии.

`19.4.1-ce.0` — актуальный patch-релиз на дату подготовки документа, `2026-09-27`. Перед фактической установкой проверить, не вышел ли более новый patch для ветки `19.4`. Если вышел, заменить только patch-номер после просмотра release notes. Не переходить на другую minor/major-ветку без проверки upgrade notes.

### 2.2. Встроенные PostgreSQL и Redis

На первом этапе используются PostgreSQL и Redis, входящие в omnibus-образ GitLab. GitLab не подключается к `postgres-main`.

Это осознанно:

- конфигурация ближе к документированному single-node варианту GitLab;
- версии компонентов обновляются совместно с GitLab;
- backup/restore и обновление проще;
- меньше ручных связей между сервисами домашней инфраструктуры.

Минус — PostgreSQL GitLab нельзя независимо использовать другими приложениями. Для данного сервера это нормальная изоляция.

### 2.3. Docker Compose и постоянные каталоги

Используются bind mounts:

```text
/srv/gitlab/compose.yaml
/srv/gitlab/.env
/srv/gitlab/config  -> /etc/gitlab
/srv/gitlab/logs    -> /var/log/gitlab
/srv/gitlab/data    -> /var/opt/gitlab
```

В `/srv/gitlab/data` находятся репозитории, встроенные базы данных, uploads, artifacts и создаваемые GitLab backup-архивы. В `/srv/gitlab/config` находятся конфигурация, SSH host keys и критически важный `gitlab-secrets.json`.

### 2.4. Порты первого этапа

Используются свободные порты из официального примера GitLab для нестандартных портов:

| Назначение | Host | Container | Область доступа |
|---|---:|---:|---|
| GitLab Web | `192.168.100.220:8929/tcp` | `8929/tcp` | LAN |
| GitLab SSH | `192.168.100.220:2424/tcp` | `22/tcp` | LAN |

Перед развёртыванием добавить эти назначения в [реестр портов](../../Ports.md). После перехода на Caddy web-порт можно будет закрыть в LAN firewall, но SSH-порт останется отдельным.

### 2.5. Ресурсы

GitLab заметно тяжелее Forgejo. Официальный baseline для single-node установки — `8 vCPU`; для memory-constrained окружения GitLab указывает минимум `8 GB RAM`.

На первом этапе не задавать жёсткий `mem_limit`: слишком низкий лимит способен привести к OOM во время первоначальной конфигурации, backup или обновления. Сначала измерить реальное потребление на этом сервере:

```bash
sudo docker stats gitlab
```

```bash
free -h
```

Runner позднее получит собственные ограничения ресурсов; ресурсы его build-контейнеров не следует смешивать с лимитами сервера GitLab.

## 3. Контрольная точка перед установкой

### 3.1. Проверить сервер

```bash
date --iso-8601=seconds
```

```bash
timedatectl status
```

```bash
free -h
```

```bash
df -h / /srv
```

```bash
nproc
```

Ожидается:

- корректное время и часовой пояс;
- достаточно свободного места в `/srv`;
- минимум `8 GB RAM`, практически желательно больше;
- LAN IP сервера закреплён как `192.168.100.220`.

Git-репозитории, artifacts и backups растут со временем. Не начинать перенос рабочих репозиториев, если на диске нет запаса хотя бы на текущие данные, полный backup и временные файлы обновления.

### 3.2. Проверить IP и свободные порты

```bash
ip -brief -4 address
```

```bash
sudo ss -lntp | grep -E ':(8929|2424)[[:space:]]' || true
```

Первая команда должна показывать `192.168.100.220` на LAN-интерфейсе. Вторая не должна выводить слушающие процессы.

Не использовать `127.0.0.1`, Docker IP или временный VPN-адрес в `external_url`: URL сохраняется в clone links, redirects и настройках GitLab.

### 3.3. Проверить Docker

Должна быть выполнена инструкция [Docker](../0-server-initial/Docker.md).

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

Ожидается активный Docker daemon и доступная команда `docker compose` без дефиса.

### 3.4. Проверить инфраструктурную сеть

```bash
sudo docker network inspect infrastructure >/dev/null && echo infrastructure-network-ok
```

```bash
sudo docker network inspect infrastructure --format '{{.Internal}}'
```

Ожидается:

```text
infrastructure-network-ok
true
```

GitLab подключается к сети `infrastructure`, чтобы будущий Runner и другие доверенные инфраструктурные контейнеры могли обращаться к нему по имени `gitlab`. Встроенные PostgreSQL и Redis остаются процессами внутри контейнера GitLab и отдельно в эту сеть не публикуются.

`Internal: true` соответствует инструкции `Postgres-main.md`: через эту сеть контейнеры общаются между собой, но она не предоставляет обычный маршрут во внешние сети. Для исходящих соединений и публикации Web/SSH GitLab дополнительно подключается к собственной обычной bridge-сети `gitlab-lan`, определённой в Compose ниже. Пересоздавать общую `infrastructure` не нужно.

Не путать с `external: true` в Compose: этот параметр означает, что сеть уже существует и её жизненным циклом управляют отдельно от данного Compose-проекта. Он ничего не говорит о доступе в интернет. Подробнее: [сети Compose](https://docs.docker.com/reference/compose-file/networks/).

Если сети ещё нет:

```bash
sudo docker network create --driver bridge --internal infrastructure
```

## 4. Создать каталоги

```bash
sudo install -d -m 0750 -o root -g root /srv/gitlab
```

```bash
sudo install -d -m 0750 -o root -g root /srv/gitlab/config
```

```bash
sudo install -d -m 0750 -o root -g root /srv/gitlab/logs
```

```bash
sudo install -d -m 0750 -o root -g root /srv/gitlab/data
```

```bash
sudo install -d -m 0700 -o root -g root /srv/gitlab/config-backups
```

Не назначать этим каталогам произвольный UID вручную. Контейнер GitLab сам создаст нужную структуру и владельцев внутри bind mounts. Суффикс `:Z` в Compose установит корректные SELinux labels на Fedora.

## 5. Создать локальные параметры

Открыть файл:

```bash
sudoedit /srv/gitlab/.env
```

Содержимое:

```dotenv
GITLAB_IMAGE=gitlab/gitlab-ce:19.4.1-ce.0
GITLAB_HOST=192.168.100.220
GITLAB_HTTP_PORT=8929
GITLAB_SSH_PORT=2424
TZ=Asia/Tbilisi
```

Защитить файл:

```bash
sudo chown root:root /srv/gitlab/.env
```

```bash
sudo chmod 600 /srv/gitlab/.env
```

Паролей в `.env` нет. Initial root password намеренно не задаётся открытым текстом: GitLab сгенерирует его сам.

## 6. Создать Docker Compose-конфигурацию

Открыть файл:

```bash
sudoedit /srv/gitlab/compose.yaml
```

Содержимое:

```yaml
services:
  gitlab:
    image: ${GITLAB_IMAGE}
    container_name: gitlab
    hostname: gitlab
    restart: unless-stopped
    environment:
      TZ: ${TZ}
      GITLAB_OMNIBUS_CONFIG: |
        external_url 'http://${GITLAB_HOST}:${GITLAB_HTTP_PORT}'
        gitlab_rails['gitlab_shell_ssh_port'] = ${GITLAB_SSH_PORT}
        gitlab_rails['gitlab_signup_enabled'] = false
        letsencrypt['enable'] = false
    ports:
      - "${GITLAB_HOST}:${GITLAB_HTTP_PORT}:${GITLAB_HTTP_PORT}"
      - "${GITLAB_HOST}:${GITLAB_SSH_PORT}:22"
    volumes:
      - ./config:/etc/gitlab:Z
      - ./logs:/var/log/gitlab:Z
      - ./data:/var/opt/gitlab:Z
    shm_size: 256m
    networks:
      gitlab-lan:
      infrastructure:
        aliases:
          - gitlab

networks:
  gitlab-lan:
    driver: bridge
  infrastructure:
    external: true
    name: infrastructure
```

Здесь намеренно нет:

- Runner и Docker socket;
- внешнего PostgreSQL;
- публикации PostgreSQL или Redis;
- порта `443`, пока HTTPS не настроен;
- Container Registry;
- root password или access tokens.

Защитить конфигурацию:

```bash
sudo chown root:root /srv/gitlab/compose.yaml
```

```bash
sudo chmod 600 /srv/gitlab/compose.yaml
```

### 6.1. Проверить Compose

```bash
cd /srv/gitlab
```

```bash
sudo docker compose config --quiet
```

```bash
sudo docker compose config --images
```

Ожидаемый image:

```text
gitlab/gitlab-ce:19.4.1-ce.0
```

Проверить итоговые port bindings без вывода всей конфигурации:

```bash
sudo docker compose config --format json | grep -o '192.168.100.220:[0-9]*:[0-9]*' || true
```

Если версия Docker Compose выводит JSON иначе, достаточно успешного `config --quiet` и ручной сверки `compose.yaml`.

## 7. Запустить GitLab

### 7.1. Скачать образ

Образ большой; загрузка может занять заметное время.

```bash
cd /srv/gitlab
```

```bash
sudo docker compose pull gitlab
```

### 7.2. Запустить контейнер

```bash
sudo docker compose up -d gitlab
```

```bash
sudo docker compose ps
```

Первый запуск существенно дольше обычного: GitLab создаёт конфигурацию, ключи, базы данных и выполняет migrations.

Наблюдать за запуском:

```bash
sudo docker compose logs -f gitlab
```

Выйти из просмотра логов: `Ctrl+C`. Это не останавливает контейнер.

Не перезапускать контейнер циклически, пока идёт первоначальный `gitlab-ctl reconfigure`.

### 7.3. Проверить внутренние сервисы

Когда старт завершён:

```bash
sudo docker compose exec gitlab gitlab-ctl status
```

```bash
sudo docker compose exec gitlab gitlab-rake gitlab:env:info
```

```bash
sudo docker compose exec gitlab gitlab-rake gitlab:check SANITIZE=true
```

`gitlab:check` может вывести информационные предупреждения, но не должен сообщать о неработающей базе, Redis, Gitaly или недоступных репозиториях.

### 7.4. Проверить HTTP на сервере

```bash
curl --fail --show-error --location --output /dev/null \
  --write-out 'HTTP %{http_code}\n' \
  http://192.168.100.220:8929/users/sign_in
```

```bash

curl --fail --show-error http://192.168.100.220:8929/health_check
```

Ожидаются `HTTP 200` и ответ `GitLab OK`.

Если GitLab ещё запускается, подождать и посмотреть:

```bash
sudo docker compose logs --tail=200 gitlab
```

```bash
sudo docker compose exec gitlab gitlab-ctl status
```

## 8. Открыть доступ только из LAN

Сначала определить активную firewalld zone:

```bash
sudo firewall-cmd --get-active-zones
```

В текущей конфигурации сервера ожидается `FedoraWorkstation`. Проверить её перед применением, а затем открыть порты:

```bash
sudo firewall-cmd --permanent --zone=FedoraWorkstation --add-port=8929/tcp
```

```bash
sudo firewall-cmd --permanent --zone=FedoraWorkstation --add-port=2424/tcp
```

```bash
sudo firewall-cmd --reload
```

```bash
sudo firewall-cmd --zone=FedoraWorkstation --list-ports
```

Если LAN-интерфейс относится к другой zone, заменить `FedoraWorkstation` на фактическое имя. Не открывать эти порты на роутере и не настраивать port forwarding из интернета.

С рабочего Windows-компьютера:

```powershell
Test-NetConnection 192.168.100.220 -Port 8929
```

```powershell
Test-NetConnection 192.168.100.220 -Port 2424
```

Обе проверки должны вернуть:

```text
TcpTestSucceeded : True
```

## 9. Выполнить первоначальную настройку

### 9.1. Получить initial root password

На сервере:

```bash
sudo docker compose -f /srv/gitlab/compose.yaml exec gitlab \
  grep '^Password:' /etc/gitlab/initial_root_password
```

Открыть:

```text
http://192.168.100.220:8929
```

Войти:

```text
Username: root
Password: значение из команды выше
```

Файл с initial password автоматически удаляется примерно через 24 часа. Сразу сменить password и email пользователя `root` и сохранить пароль в password manager. Не добавлять его в этот репозиторий, `.env`, shell history или заметки рядом с Compose.

### 9.2. Закрыть самостоятельную регистрацию

Регистрация уже отключена параметром Compose. Дополнительно проверить в UI:

```text
Admin -> Settings -> General -> Sign-up restrictions
```

`Sign-up enabled` должен быть выключен.

### 9.3. Настроить безопасные defaults

Проверить:

```text
Admin -> Settings -> General -> Visibility and access controls
```

Для домашнего сервера рекомендуется:

- `Default project visibility`: Private;
- `Default group visibility`: Private;
- `Restricted visibility levels`: при желании Public;
- не разрешать anonymous access.

Создать отдельного повседневного пользователя с правами администратора, проверить вход под ним, после чего не использовать `root` для обычной работы. Включить 2FA минимум для администраторских учётных записей.

Пока SMTP не настроен, восстановление пароля и почтовые уведомления работать не будут. Поэтому recovery codes 2FA следует сохранить вне ноутбука-сервера.

## 10. Добавить SSH-ключ рабочего компьютера

### 10.1. Создать отдельный ключ

В PowerShell на рабочем компьютере:

```powershell
ssh-keygen -t ed25519 -C "gitlab-home" -f "$HOME\.ssh\id_ed25519_gitlab_home"
```

Задать passphrase и сохранить её в password manager.

Показать публичную часть:

```powershell
Get-Content "$HOME\.ssh\id_ed25519_gitlab_home.pub"
```

В GitLab открыть:

```text
Avatar -> Edit profile -> Access -> SSH keys -> Add new key
```

Вставить только содержимое файла `.pub`.

### 10.2. Настроить выбор ключа

Добавить в `%USERPROFILE%\.ssh\config`:

```sshconfig
Match host 192.168.100.220 user git
    IdentityFile ~/.ssh/id_ed25519_gitlab_home
    IdentitiesOnly yes

Match all
```

Условие по пользователю важно: административное подключение `engineer@192.168.100.220:22` не должно использовать GitLab-ключ.

### 10.3. Проверить SSH

```powershell
ssh -T -p 2424 git@192.168.100.220
```

При первом подключении сверить fingerprint, затем подтвердить добавление host key. Успешный ответ сообщает приветствие GitLab; shell при этом не предоставляется.

## 11. Выполнить smoke test репозитория

В GitLab создать пустой private project, например `gitlab-smoke-test`, без README и шаблонов.

В PowerShell:

```powershell
$smokePath = Join-Path $env:TEMP 'gitlab-smoke-test'
```

```powershell
New-Item -ItemType Directory -Path $smokePath
```

```powershell
Set-Location $smokePath
```

```powershell
git init -b main
```

```powershell
Set-Content -Path README.md -Value '# GitLab smoke test'
```

```powershell
git add README.md
```

```powershell
git commit -m "Initial smoke test"
```

```powershell
git remote add origin ssh://git@192.168.100.220:2424/OWNER/gitlab-smoke-test.git
```

```powershell
git push -u origin main
```

Заменить `OWNER` на username или group path. Затем удалить локальный каталог и проверить обратное клонирование в новый каталог:

```powershell
Set-Location $env:TEMP
```

```powershell
Remove-Item -Recurse -Force $smokePath
```

```powershell
git clone ssh://git@192.168.100.220:2424/OWNER/gitlab-smoke-test.git gitlab-smoke-test-clone
```

```powershell
Get-Content (Join-Path $env:TEMP 'gitlab-smoke-test-clone\README.md')
```

Удалять тестовый project не обязательно: позднее его можно использовать для первого pipeline после установки Runner.

## 12. Выполнить первый backup

GitLab application backup и backup конфигурации — разные части. Нужны обе.

### 12.1. Создать application backup

```bash
sudo docker exec -t gitlab gitlab-backup create
```

```bash
sudo find /srv/gitlab/data/backups -maxdepth 1 -type f -printf '%TY-%Tm-%Td %TH:%TM %s %p\n'
```

Архив содержит базу данных, репозитории и загруженные GitLab данные, но не заменяет backup конфигурации и secrets.

### 12.2. Создать backup конфигурации и secrets

```bash
sudo tar --xattrs --selinux \
  -C /srv/gitlab \
  -czf "/srv/gitlab/config-backups/gitlab-config-$(date +%F-%H%M%S).tar.gz" \
  config compose.yaml .env
```

```bash

sudo find /srv/gitlab/config-backups -maxdepth 1 -type f -printf '%TY-%Tm-%Td %TH:%TM %s %p\n'
```

В архиве находится `gitlab-secrets.json`. Хранить его как secret: без него после восстановления могут оказаться нечитаемыми 2FA, CI/CD variables и другие зашифрованные данные.

### 12.3. Скопировать backup за пределы ноутбука

Backup на том же диске защищает от неудачного обновления, но не от поломки или кражи ноутбука. Скопировать оба архива на другой физический носитель или в зашифрованное внешнее хранилище:

```text
/srv/gitlab/data/backups/*_gitlab_backup.tar
/srv/gitlab/config-backups/gitlab-config-*.tar.gz
```

Записать рядом точный Docker tag, с которым создан backup. Восстановление GitLab требует ту же версию и тот же edition (`CE`).

Не считать backup проверенным, пока хотя бы один раз не выполнен тестовый restore на отдельной временной инсталляции.

## 13. Проверить автозапуск

После согласованной перезагрузки сервера:

```bash
sudo reboot
```

Подключиться повторно и проверить:

```bash
sudo systemctl is-active docker
```

```bash
cd /srv/gitlab && sudo docker compose ps
```

```bash
sudo docker compose exec gitlab gitlab-ctl status
```

```bash
curl --fail --show-error http://192.168.100.220:8929/health_check
```

Затем проверить web-вход и `git fetch` с рабочего компьютера.

## 14. Повседневная диагностика

Состояние контейнера:

```bash
cd /srv/gitlab
```

```bash
sudo docker compose ps
```

```bash
sudo docker compose logs --tail=200 gitlab
```

Состояние процессов GitLab:

```bash
sudo docker compose exec gitlab gitlab-ctl status
```

Версия:

```bash
sudo docker compose exec gitlab gitlab-rake gitlab:env:info
```

Проверка приложения:

```bash
sudo docker compose exec gitlab gitlab-rake gitlab:check SANITIZE=true
```

Нагрузка и место:

```bash
sudo docker stats --no-stream gitlab
```

```bash
sudo du -sh /srv/gitlab/config /srv/gitlab/logs /srv/gitlab/data
```

```bash
df -h /srv
```

Перезапуск только GitLab:

```bash
cd /srv/gitlab
```

```bash
sudo docker compose restart gitlab
```

Не выполнять `docker compose down -v` и не удалять `/srv/gitlab/config` или `/srv/gitlab/data`, если нет проверенного backup и явного намерения уничтожить инсталляцию.

## 15. Обновление GitLab

GitLab выпускает версии часто, но обновление не должно сводиться к замене тега на `latest`.

Перед обновлением:

1. Определить текущую и целевую версии.
2. Проверить официальный Upgrade Path tool и required upgrade stops.
3. Прочитать upgrade notes для каждой промежуточной версии.
4. Выбрать последний patch-релиз требуемой minor-ветки.
5. Создать application backup и config backup.
6. Убедиться, что предыдущий backup скопирован с ноутбука.

Текущая версия:

```bash
sudo docker compose -f /srv/gitlab/compose.yaml exec gitlab \
  gitlab-rake gitlab:env:info
```

После выбора допустимой следующей версии изменить `GITLAB_IMAGE` в `/srv/gitlab/.env`, затем:

```bash
cd /srv/gitlab
```

```bash
sudo docker compose config --quiet
```

```bash
sudo docker compose pull gitlab
```

```bash
sudo docker compose up -d gitlab
```

```bash
sudo docker compose logs -f gitlab
```

После запуска:

```bash
sudo docker compose exec gitlab gitlab-rake gitlab:check SANITIZE=true
```

```bash
sudo docker compose exec gitlab gitlab-rake gitlab:background_migrations:status
```

```bash
curl --fail --show-error http://192.168.100.220:8929/health_check
```

Перед следующим required stop дождаться завершения background migrations. Если обновление не прошло, не пытаться хаотично менять версии: сохранить логи и следовать документированной процедуре rollback/restore для точной версии.

## 16. Дальнейшие этапы

После стабильной работы GitLab:

1. Обновить `preparation/2-cicd`: развернуть отдельный GitLab Runner и зарегистрировать его на instance/group/project уровне.
2. Создать минимальный `.gitlab-ci.yml` и проверить pipeline на smoke-test project.
3. Спланировать миграцию нужных репозиториев из Forgejo, сохраняя историю, branches и tags.
4. Переносить Jenkins pipelines по одному; Jenkins оставить как справочный и rollback-вариант до проверки эквивалентного GitLab pipeline.
5. Настроить Caddy, локальное DNS-имя и HTTPS отдельной инструкцией.
6. Только после миграции и backup вывести Forgejo/Jenkins из эксплуатации и освободить их порты.

Runner не следует добавлять в `/srv/gitlab/compose.yaml`: отдельный Compose project упростит обновления, ограничения ресурсов и диагностику CI execution layer.

## 17. Что прислать после выполнения

Секреты и полный Compose output не присылать. Для проверки достаточно:

```text
1. Вывод: sudo docker compose -f /srv/gitlab/compose.yaml ps
2. Вывод: sudo docker compose -f /srv/gitlab/compose.yaml exec gitlab gitlab-ctl status
3. Вывод: sudo docker compose -f /srv/gitlab/compose.yaml exec gitlab gitlab-rake gitlab:env:info
4. Результат: curl http://192.168.100.220:8929/health_check
5. Результат: Test-NetConnection для 8929 и 2424
6. Результат: ssh -T -p 2424 git@192.168.100.220
7. Результат push и обратного clone smoke-test project
8. Размеры application backup и config backup, без содержимого
9. Вывод: sudo docker stats --no-stream gitlab
10. При ошибке: sudo docker compose -f /srv/gitlab/compose.yaml logs --tail=200 gitlab
```

Не присылать:

- initial root password;
- `gitlab-secrets.json`;
- содержимое `.env` после появления секретов;
- private SSH keys;
- access, personal, project или Runner tokens.

## 18. Официальные источники

- [Install GitLab in a Docker container](https://docs.gitlab.com/install/docker/installation/)
- [Configure GitLab running in a Docker container](https://docs.gitlab.com/install/docker/configuration/)
- [GitLab installation requirements](https://docs.gitlab.com/install/requirements/)
- [Back up GitLab running in a Docker container](https://docs.gitlab.com/install/docker/backup/)
- [Back up GitLab](https://docs.gitlab.com/administration/backup_restore/backup_gitlab/)
- [Restore GitLab](https://docs.gitlab.com/administration/backup_restore/restore_gitlab/)
- [Plan your upgrade path](https://docs.gitlab.com/update/upgrade_paths/)
- [Before you upgrade](https://docs.gitlab.com/update/plan_your_upgrade/)
- [GitLab health checks](https://docs.gitlab.com/administration/monitoring/health_check/)
- [GitLab release archive](https://about.gitlab.com/blog/archive/)
