# Prerequisites: Headless Laptop Server

Короткий чеклист перед разворачиванием сервисов.

## 1. BIOS / UEFI

**Описание:** проверить базовые настройки питания и серверного поведения.

**Что проверить:**

```text
Battery health / charge limit: enabled, если доступно
Power on AC attach / Restore on AC power loss: enabled, если доступно
Wake on LAN: enabled, если нужен
Thermal profile: стабильный / balanced / quiet
Boot after power loss: predictable
```

**Ожидаемый результат:** ноутбук предсказуемо ведет себя после потери питания, не убивает батарею постоянной зарядкой до 100%, не уходит в агрессивный thermal mode.

## 2. Обновить систему

**Описание:** привести Fedora в актуальное состояние до установки сервисов.

**Команда:**

```bash
sudo dnf upgrade --refresh
```

```bash
sudo reboot
```

**Ожидаемый результат:** система обновлена и успешно загрузилась после перезагрузки.

## 3. Имя хоста

**Описание:** задать понятное имя серверу.

**Команда:**

```bash
sudo hostnamectl set-hostname laptop-server
```

```bash
hostnamectl
```

**Ожидаемый результат:** `Static hostname` показывает `laptop-server`.

## 4. Часовой пояс

**Описание:** выставить корректный timezone для логов, бэкапов и CI.

**Команда:**

```bash
timedatectl
```

```bash
sudo timedatectl set-timezone Asia/Tbilisi
```

```bash
timedatectl
```

**Ожидаемый результат:** `Time zone` соответствует нужному часовому поясу, `System clock synchronized: yes`.

## 5. SSH-доступ

**Описание:** включить удаленный доступ до того, как ноутбук станет headless.

**Команда:**

```bash
sudo systemctl enable --now sshd
```

```bash
systemctl status sshd --no-pager
```

```bash
ip addr
```

**Ожидаемый результат:** `sshd` в состоянии `active (running)`, IP-адрес известен, подключение по SSH работает с рабочей машины.

## 6. Сеть

**Описание:** закрепить стабильный адрес для сервера.

**Команда:**

```bash
ip addr
```

```bash
ip route
```

```bash
nmcli device status
```

**Ожидаемый результат:** Ethernet используется, если доступен; IP закреплен через DHCP reservation на роутере или статическую настройку; после перезагрузки адрес не меняется.

## 7. DNS / локальное имя

**Описание:** подготовить локальное имя для доступа к серверу.

**Команда:**

```bash
getent hosts laptop-server
```

```bash
ping -c 3 laptop-server
```

**Ожидаемый результат:** имя `laptop-server` резолвится с рабочей машины. Если нет локального DNS, добавить запись в hosts на клиентской машине.

## 8. Отключить sleep

**Описание:** сервер не должен засыпать по idle timeout.

**Команда:**

```bash
sudo systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target
```

```bash
systemctl status sleep.target suspend.target hibernate.target hybrid-sleep.target --no-pager
```

**Ожидаемый результат:** sleep/suspend/hibernate targets находятся в состоянии `masked`.

## 9. Поведение крышки

**Описание:** закрытая крышка не должна отправлять ноутбук в сон.

**Команда:**

```bash
sudoedit /etc/systemd/logind.conf
```

```bash
sudo systemctl restart systemd-logind
```

```bash
grep -E 'HandleLidSwitch|HandleLidSwitchExternalPower|HandleLidSwitchDocked' /etc/systemd/logind.conf
```

**Нужные значения:**

```ini
HandleLidSwitch=ignore
HandleLidSwitchExternalPower=ignore
HandleLidSwitchDocked=ignore
```

**Ожидаемый результат:** при закрытии крышки SSH-сессия не обрывается, сервер остается доступен.

## 10. Firewall

**Описание:** открыть только базовые входы до установки сервисов.

**Команда:**

```bash
sudo systemctl enable --now firewalld
```

```bash
sudo firewall-cmd --permanent --add-service=ssh
```

```bash
sudo firewall-cmd --reload
```

```bash
sudo firewall-cmd --list-all
```

**Ожидаемый результат:** открыт SSH; лишние порты не открыты. HTTP/HTTPS добавить позже при установке Caddy.

## 11. Проверить диск

**Описание:** убедиться, что SSD здоров перед серверной ролью.

**Команда:**

```bash
sudo dnf install -y smartmontools nvme-cli
```

```bash
sudo smartctl -a /dev/nvme0
```

```bash
sudo nvme smart-log /dev/nvme0
```

**Ожидаемый результат:** `SMART overall-health: PASSED`, `critical_warning: 0`, `media_errors: 0`, температура нормальная, `unsafe_shutdowns` не растет после настройки питания.

## 12. Свободное место

**Описание:** проверить запас места до Docker, CI и бэкапов.

**Команда:**

```bash
df -h
```

```bash
lsblk
```

**Ожидаемый результат:** на основном разделе остается минимум 150-200 GB свободного места.

## 13. Структура `/srv`

**Описание:** подготовить понятные директории для сервисов и данных.

**Команда:**

```bash
sudo mkdir -p /srv/{app,postgres,forgejo,woodpecker,caddy,backups-local,health}
```

```bash
sudo ls -la /srv
```

**Ожидаемый результат:** базовые директории созданы, данные сервисов не размазаны по случайным местам.

## 14. Лимит systemd journal

**Описание:** ограничить рост системных логов.

**Команда:**

```bash
sudoedit /etc/systemd/journald.conf
```

```bash
sudo systemctl restart systemd-journald
```

```bash
journalctl --disk-usage
```

**Рекомендуемые значения:**

```ini
SystemMaxUse=3G
RuntimeMaxUse=256M
MaxRetentionSec=75days
```

**Ожидаемый результат:** journal хранит до ~2.5 месяцев логов, но не больше ~3 GB на диске.

## 15. Базовая проверка после перезагрузки

**Описание:** убедиться, что headless-режим переживает reboot.

**Команда:**

```bash
sudo reboot
```

После перезагрузки с рабочей машины:

```bash
ssh user@laptop-server
```

```bash
uptime
```

```bash
systemctl --failed
```

```bash
df -h
```

**Ожидаемый результат:** SSH доступен, failed units отсутствуют или понятны, диск в норме, сервер не уснул.

## 16. Финальный минимум перед деплоем

**Описание:** короткая контрольная точка перед установкой Docker, Caddy, Forgejo и CI.

**Команда:**

```bash
hostnamectl
```

```bash
timedatectl
```

```bash
systemctl --failed
```

```bash
df -h
```

```bash
sudo firewall-cmd --list-all
```

```bash
sudo nvme smart-log /dev/nvme0
```

**Ожидаемый результат:** имя, время, сеть, SSH, firewall, диск, sleep и крышка настроены; сервер можно оставлять без монитора и клавиатуры.
