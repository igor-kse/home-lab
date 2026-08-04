# Docker Engine: установка и проверка на Fedora Server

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

```bash
cat /etc/fedora-release
```

```bash
uname -m
```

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

```bash
command -v docker || true
```

```bash
sudo docker version 2>/dev/null || true
```

```bash
sudo docker compose version 2>/dev/null || true
```

```bash
sudo systemctl status docker --no-pager 2>/dev/null || true
```

Если `docker version` и `docker compose version` успешны, не переустанавливать Docker вслепую. Перейти к разделу 7 и выполнить все проверки.

Если команда `docker` существует, но установка неполная или имеет неизвестное происхождение, собрать информацию:

```bash
rpm -qa | grep -Ei 'docker|containerd|moby|podman' | sort
```

Podman может быть установлен одновременно с Docker. Не удалять Podman без отдельной причины. Пакеты старой или неофициальной установки Docker могут конфликтовать с Docker CE.

---

## 4. Удалить только конфликтующие старые пакеты

Этот раздел выполнять при первой установке Docker CE. Команда не удаляет каталог данных `/var/lib/docker`, но может удалить перечисленные старые пакеты, если они установлены.

Сначала посмотреть план операции без подтверждения:

```bash
sudo dnf remove --assumeno docker docker-client docker-client-latest docker-common docker-latest docker-latest-logrotate docker-logrotate docker-selinux docker-engine-selinux docker-engine
```

Нормально, если DNF сообщает, что некоторые или все пакеты не установлены.

Если в плане удаления нет нужных посторонних приложений и старые конфликтующие пакеты действительно найдены, выполнить:

```bash
sudo dnf remove docker docker-client docker-client-latest docker-common docker-latest docker-latest-logrotate docker-logrotate docker-selinux docker-engine-selinux docker-engine
```

> Не удалять `/var/lib/docker` или `/var/lib/containerd`. Если на машине уже существовали контейнеры или образы, сначала выяснить их назначение и сделать резервную копию.

---

## 5. Установить Docker из официального RPM-репозитория

### 5.1. Добавить репозиторий Docker

```bash
sudo dnf config-manager addrepo --from-repofile https://download.docker.com/linux/fedora/docker-ce.repo
```

Проверить, что репозиторий появился:

```bash
sudo dnf repolist | grep -i docker
```

### 5.2. Установить пакеты

```bash
sudo dnf install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
```

При запросе подтверждения GPG-ключа сверить fingerprint:

```text
060A 61C5 1B55 8A7F 742B 77AA C52F EB6B 621E 9F35
```

Если fingerprint отличается, не подтверждать установку и проверить настройки репозитория.

### 5.3. Проверить установленные пакеты

```bash
rpm -q docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
```

Все пять пакетов должны иметь установленную версию.

---

## 6. Запустить Docker и включить автозапуск

```bash
sudo systemctl enable --now docker
```

Проверить службу:

```bash
sudo systemctl status docker --no-pager
```

```bash
sudo systemctl is-enabled docker
```

```bash
sudo systemctl is-active docker
```

Ожидается:

```text
enabled
active
```

Если Docker не запускается, посмотреть журнал:

```bash
sudo journalctl -u docker -n 100 --no-pager
```

Если в журнале есть `failed to find iptables`:

```bash
sudo alternatives --set iptables /usr/bin/iptables-nft
```

```bash
sudo systemctl restart docker
```

После исправления снова проверить статус службы.

---

## 7. Проверить Docker Engine, Compose и Buildx

### 7.1. Проверить клиент и сервер Docker

```bash
sudo docker version
```

Вывод должен содержать обе секции:

```text
Client
Server
```

### 7.2. Запустить официальный тестовый контейнер

```bash
sudo docker run --rm hello-world
```

Ожидается сообщение:

```text
Hello from Docker!
```

Параметр `--rm` удаляет остановленный тестовый контейнер после выполнения. Загруженный маленький образ может остаться в локальном кэше — это нормально.

### 7.3. Проверить Docker Compose plugin

```bash
sudo docker compose version
```

Используется современная команда `docker compose` с пробелом. Старая отдельная команда `docker-compose` для этой архитектуры не нужна.

### 7.4. Проверить Buildx

```bash
sudo docker buildx version
```

### 7.5. Проверить базовую информацию о Docker

```bash
sudo docker info
```

В выводе не должно быть ошибок соединения с daemon.

---

## 8. Проверить права доступа

```bash
getent group docker
```

Docker создаёт системную группу `docker`, но добавлять в неё обычного пользователя не требуется. Член группы `docker` может получить фактически полный административный доступ к хосту через Docker daemon.

Для этого локального сервера использовать:

```bash
sudo docker ...
```

и:

```bash
sudo docker compose ...
```

Если пользователь уже состоит в группе `docker`, это не является ошибкой, но должно быть осознанным административным решением.

---

## 9. Проверить сеть Docker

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

```bash
sudo docker network inspect bridge
```

Не публиковать тестовые порты в интернет и не настраивать port forwarding на домашнем роутере.

> Docker управляет собственными iptables/nftables-правилами. Публикация контейнерного порта через `ports:` требует отдельного контроля адреса привязки и не должна считаться безопасной только из-за общих настроек firewalld.

---

## 10. Проверить использование диска

```bash
sudo docker system df
```

```bash
sudo du -sh /var/lib/docker 2>/dev/null || true
```

На чистой установке использование диска должно быть небольшим. В дальнейшем Docker images, build cache и журналы необходимо контролировать.

Не запускать автоматические команды очистки вроде `docker system prune -a` без проверки списка контейнеров, образов и необходимости их восстановления.

---

## 11. Проверить автозапуск после перезагрузки

Перед перезагрузкой:

```bash
systemctl --failed
```

Если нет неожиданных ошибок, перезагрузить сервер:

```bash
sudo reboot
```

После восстановления SSH-соединения:

```bash
sudo systemctl is-enabled docker
```

```bash
sudo systemctl is-active docker
```

```bash
sudo docker version
```

```bash
sudo docker run --rm hello-world
```

Ожидается: Docker автоматически запущен, daemon доступен, тестовый контейнер работает.

---

## 12. Итоговая контрольная точка

Выполнить:

```bash
cat /etc/fedora-release
```

```bash
sudo systemctl is-enabled docker
```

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
sudo docker buildx version
```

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
