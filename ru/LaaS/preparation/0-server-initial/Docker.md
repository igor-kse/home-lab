# Docker Engine: установка и проверка на Fedora Server

> Блоки PowerShell/Bash ниже также сохранены в папке `scripts-Docker` рядом с документом; ссылка стоит перед каждым блоком. Это отдельные шаги инструкции, а не единый установщик: соблюдайте порядок, условия, пользователя и рабочий каталог, заменяйте указанные в тексте значения. Для сохранения переменных между шагами запускайте PowerShell-файлы через `. 'полный\путь\файл.ps1'`, Bash-файлы — через `source '/полный/путь/файл.sh'` в той же сессии соответствующей оболочки. Команды `exit`, подключения SSH и вход в WSL сохраняют исходное поведение; следующие шаги выполняйте в оболочке, указанной в тексте. Конфигурации, вывод команд и прочие блоки не являются скриптами. Архивные документы остаются архивными.

## 1. Цель

Эта инструкция устанавливает на Fedora:

- Docker Engine;
- Docker CLI;
- containerd;
- Docker Buildx;
- Docker Compose plugin.

После выполнения Docker запускается автоматически вместе с сервером, команда `docker compose` доступна, а тестовый контейнер успешно работает.

> Все команды выполняются на Fedora-сервере через SSH. В инструкции Docker запускается через `sudo`.

---

## 2. Проверить Fedora и архитектуру

Файл скрипта: [Docker.block-001.sh](scripts-Docker/Docker.block-001.sh).

```bash
cat /etc/fedora-release
```

Файл скрипта: [Docker.block-002.sh](scripts-Docker/Docker.block-002.sh).

```bash
uname -m
```

Файл скрипта: [Docker.block-003.sh](scripts-Docker/Docker.block-003.sh).

```bash
uname -r
```

На **3 августа 2026 года** официальная документация Docker перечисляет Fedora 43 и Fedora 44 как поддерживаемые версии.

Ожидаемый результат:

- Fedora поддерживается Docker;
- архитектура — `x86_64` или другая архитектура, для которой Docker публикует пакеты;
- система обновлена и нормально загружается.

Если Fedora старее поддерживаемых версий, сначала обновить операционную систему и только затем устанавливать Docker.

---

## 3. Проверить, не установлен ли Docker ранее

Файл скрипта: [Docker.block-004.sh](scripts-Docker/Docker.block-004.sh).

```bash
command -v docker || true
```

Файл скрипта: [Docker.block-005.sh](scripts-Docker/Docker.block-005.sh).

```bash
sudo docker version 2>/dev/null || true
```

Файл скрипта: [Docker.block-006.sh](scripts-Docker/Docker.block-006.sh).

```bash
sudo docker compose version 2>/dev/null || true
```

Файл скрипта: [Docker.block-007.sh](scripts-Docker/Docker.block-007.sh).

```bash
sudo systemctl status docker --no-pager 2>/dev/null || true
```

Если `docker version` и `docker compose version` успешны, не переустанавливать Docker вслепую. Перейти к разделу 7 и выполнить все проверки.

Если команда `docker` существует, но установка неполная или имеет неизвестное происхождение, собрать информацию:

Файл скрипта: [Docker.block-008.sh](scripts-Docker/Docker.block-008.sh).

```bash
rpm -qa | grep -Ei 'docker|containerd|moby|podman' | sort
```

Podman может быть установлен одновременно с Docker. Не удалять Podman без отдельной причины. Пакеты старой или неофициальной установки Docker могут конфликтовать с Docker CE.

---

## 4. Удалить только конфликтующие старые пакеты

Этот раздел выполнять при первой установке Docker CE. Команда не удаляет каталог данных `/var/lib/docker`, но может удалить перечисленные старые пакеты, если они установлены.

Сначала посмотреть план операции без подтверждения:

Файл скрипта: [Docker.block-009.sh](scripts-Docker/Docker.block-009.sh).

```bash
sudo dnf remove --assumeno docker docker-client docker-client-latest docker-common docker-latest docker-latest-logrotate docker-logrotate docker-selinux docker-engine-selinux docker-engine
```

Нормально, если DNF сообщает, что некоторые или все пакеты не установлены.

Если в плане удаления нет нужных посторонних приложений и старые конфликтующие пакеты действительно найдены, выполнить:

Файл скрипта: [Docker.block-010.sh](scripts-Docker/Docker.block-010.sh).

```bash
sudo dnf remove docker docker-client docker-client-latest docker-common docker-latest docker-latest-logrotate docker-logrotate docker-selinux docker-engine-selinux docker-engine
```

> Не удалять `/var/lib/docker` или `/var/lib/containerd`. Если на машине уже существовали контейнеры или образы, сначала выяснить их назначение и сделать резервную копию.

---

## 5. Установить Docker из официального RPM-репозитория

### 5.1. Добавить репозиторий Docker

Файл скрипта: [Docker.block-011.sh](scripts-Docker/Docker.block-011.sh).

```bash
sudo dnf config-manager addrepo --from-repofile https://download.docker.com/linux/fedora/docker-ce.repo
```

Проверить, что репозиторий появился:

Файл скрипта: [Docker.block-012.sh](scripts-Docker/Docker.block-012.sh).

```bash
sudo dnf repolist | grep -i docker
```

### 5.2. Установить пакеты

Файл скрипта: [Docker.block-013.sh](scripts-Docker/Docker.block-013.sh).

```bash
sudo dnf install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
```

При запросе подтверждения GPG-ключа сверить fingerprint:

```text
060A 61C5 1B55 8A7F 742B 77AA C52F EB6B 621E 9F35
```

Если fingerprint отличается, не подтверждать установку и проверить настройки репозитория.

### 5.3. Проверить установленные пакеты

Файл скрипта: [Docker.block-014.sh](scripts-Docker/Docker.block-014.sh).

```bash
rpm -q docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
```

Все пять пакетов должны иметь установленную версию.

---

## 6. Запустить Docker и включить автозапуск

Файл скрипта: [Docker.block-015.sh](scripts-Docker/Docker.block-015.sh).

```bash
sudo systemctl enable --now docker
```

Проверить службу:

Файл скрипта: [Docker.block-016.sh](scripts-Docker/Docker.block-016.sh).

```bash
sudo systemctl status docker --no-pager
```

Файл скрипта: [Docker.block-017.sh](scripts-Docker/Docker.block-017.sh).

```bash
sudo systemctl is-enabled docker
```

Файл скрипта: [Docker.block-018.sh](scripts-Docker/Docker.block-018.sh).

```bash
sudo systemctl is-active docker
```

Ожидается:

```text
enabled
active
```

Если Docker не запускается, посмотреть журнал:

Файл скрипта: [Docker.block-019.sh](scripts-Docker/Docker.block-019.sh).

```bash
sudo journalctl -u docker -n 100 --no-pager
```

Если в журнале есть `failed to find iptables`:

Файл скрипта: [Docker.block-020.sh](scripts-Docker/Docker.block-020.sh).

```bash
sudo alternatives --set iptables /usr/bin/iptables-nft
```

Файл скрипта: [Docker.block-021.sh](scripts-Docker/Docker.block-021.sh).

```bash
sudo systemctl restart docker
```

После исправления снова проверить статус службы.

---

## 7. Проверить Docker Engine, Compose и Buildx

### 7.1. Проверить клиент и сервер Docker

Файл скрипта: [Docker.block-022.sh](scripts-Docker/Docker.block-022.sh).

```bash
sudo docker version
```

Вывод должен содержать обе секции:

```text
Client
Server
```

### 7.2. Запустить официальный тестовый контейнер

Файл скрипта: [Docker.block-023.sh](scripts-Docker/Docker.block-023.sh).

```bash
sudo docker run --rm hello-world
```

Ожидается сообщение:

```text
Hello from Docker!
```

Параметр `--rm` удаляет остановленный тестовый контейнер после выполнения. Загруженный маленький образ может остаться в локальном кэше — это нормально.

### 7.3. Проверить Docker Compose plugin

Файл скрипта: [Docker.block-024.sh](scripts-Docker/Docker.block-024.sh).

```bash
sudo docker compose version
```

Используется современная команда `docker compose` с пробелом. Старая отдельная команда `docker-compose` для этой архитектуры не нужна.

### 7.4. Проверить Buildx

Файл скрипта: [Docker.block-025.sh](scripts-Docker/Docker.block-025.sh).

```bash
sudo docker buildx version
```

### 7.5. Проверить базовую информацию о Docker

Файл скрипта: [Docker.block-026.sh](scripts-Docker/Docker.block-026.sh).

```bash
sudo docker info
```

В выводе не должно быть ошибок соединения с daemon.

---

## 8. Проверить права доступа

Файл скрипта: [Docker.block-027.sh](scripts-Docker/Docker.block-027.sh).

```bash
getent group docker
```

Docker создаёт системную группу `docker`, но добавлять в неё обычного пользователя не требуется. Член группы `docker` может получить фактически полный административный доступ к хосту через Docker daemon.

Для этого локального сервера использовать:

Файл скрипта: [Docker.block-028.sh](scripts-Docker/Docker.block-028.sh).

```bash
sudo docker ...
```

и:

Файл скрипта: [Docker.block-029.sh](scripts-Docker/Docker.block-029.sh).

```bash
sudo docker compose ...
```

Если пользователь уже состоит в группе `docker`, это не является ошибкой, но должно быть осознанным административным решением.

---

## 9. Проверить сеть Docker

Файл скрипта: [Docker.block-030.sh](scripts-Docker/Docker.block-030.sh).

```bash
sudo docker network ls
```

Должны существовать как минимум стандартные сети:

```text
bridge
host
none
```

Проверить стандартную bridge-сеть:

Файл скрипта: [Docker.block-031.sh](scripts-Docker/Docker.block-031.sh).

```bash
sudo docker network inspect bridge
```

Не публиковать тестовые порты в интернет и не настраивать port forwarding на домашнем роутере.

> Docker управляет собственными iptables/nftables-правилами. Публикация контейнерного порта через `ports:` требует отдельного контроля адреса привязки и не должна считаться безопасной только из-за общих настроек firewalld.

---

## 10. Проверить использование диска

Файл скрипта: [Docker.block-032.sh](scripts-Docker/Docker.block-032.sh).

```bash
sudo docker system df
```

Файл скрипта: [Docker.block-033.sh](scripts-Docker/Docker.block-033.sh).

```bash
sudo du -sh /var/lib/docker 2>/dev/null || true
```

На чистой установке использование диска должно быть небольшим. В дальнейшем Docker images, build cache и журналы необходимо контролировать.

Не запускать автоматические команды очистки вроде `docker system prune -a` без проверки списка контейнеров, образов и необходимости их восстановления.

---

## 11. Проверить автозапуск после перезагрузки

Перед перезагрузкой:

Файл скрипта: [Docker.block-034.sh](scripts-Docker/Docker.block-034.sh).

```bash
systemctl --failed
```

Если нет неожиданных ошибок, перезагрузить сервер:

Файл скрипта: [Docker.block-035.sh](scripts-Docker/Docker.block-035.sh).

```bash
sudo reboot
```

После восстановления SSH-соединения:

Файл скрипта: [Docker.block-036.sh](scripts-Docker/Docker.block-036.sh).

```bash
sudo systemctl is-enabled docker
```

Файл скрипта: [Docker.block-037.sh](scripts-Docker/Docker.block-037.sh).

```bash
sudo systemctl is-active docker
```

Файл скрипта: [Docker.block-038.sh](scripts-Docker/Docker.block-038.sh).

```bash
sudo docker version
```

Файл скрипта: [Docker.block-039.sh](scripts-Docker/Docker.block-039.sh).

```bash
sudo docker run --rm hello-world
```

Ожидается: Docker автоматически запущен, daemon доступен, тестовый контейнер работает.

---

## 12. Итоговая контрольная точка

Выполнить:

Файл скрипта: [Docker.block-040.sh](scripts-Docker/Docker.block-040.sh).

```bash
cat /etc/fedora-release
```

Файл скрипта: [Docker.block-041.sh](scripts-Docker/Docker.block-041.sh).

```bash
sudo systemctl is-enabled docker
```

Файл скрипта: [Docker.block-042.sh](scripts-Docker/Docker.block-042.sh).

```bash
sudo systemctl is-active docker
```

Файл скрипта: [Docker.block-043.sh](scripts-Docker/Docker.block-043.sh).

```bash
sudo docker version
```

Файл скрипта: [Docker.block-044.sh](scripts-Docker/Docker.block-044.sh).

```bash
sudo docker compose version
```

Файл скрипта: [Docker.block-045.sh](scripts-Docker/Docker.block-045.sh).

```bash
sudo docker buildx version
```

Файл скрипта: [Docker.block-046.sh](scripts-Docker/Docker.block-046.sh).

```bash
sudo docker system df
```

Docker готов к установке серверных сервисов, если:

- Fedora поддерживается;
- Docker — `enabled` и `active`;
- `docker version` показывает Client и Server;
- `hello-world` успешно выполняется;
- доступны Compose и Buildx;
- после перезагрузки всё продолжает работать.

---

## 14. Официальные источники

- [Docker Engine: Install on Fedora](https://docs.docker.com/engine/install/fedora/)
- [Docker Engine: Linux post-installation steps](https://docs.docker.com/engine/install/linux-postinstall/)
- [Docker Engine security](https://docs.docker.com/engine/security/)
- [Docker packet filtering and firewalls](https://docs.docker.com/engine/network/packet-filtering-firewalls/)

Инструкция проверена по официальной документации, актуальной на **3 августа 2026 года**.
