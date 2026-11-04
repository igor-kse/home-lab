# Prerequisites: Headless Laptop Server

> Блоки PowerShell/Bash ниже также сохранены в папке `scripts-Linux preparation` рядом с документом; ссылка стоит перед каждым блоком. Это отдельные шаги инструкции, а не единый установщик: соблюдайте порядок, условия, пользователя и рабочий каталог, заменяйте указанные в тексте значения. Для сохранения переменных между шагами запускайте PowerShell-файлы через `. 'полный\путь\файл.ps1'`, Bash-файлы — через `source '/полный/путь/файл.sh'` в той же сессии соответствующей оболочки. Команды `exit`, подключения SSH и вход в WSL сохраняют исходное поведение; следующие шаги выполняйте в оболочке, указанной в тексте. Конфигурации, вывод команд и прочие блоки не являются скриптами. Архивные документы остаются архивными.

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

Файл скрипта: [Linux preparation.block-001.sh](scripts-Linux%20preparation/Linux%20preparation.block-001.sh).

```bash
sudo dnf upgrade --refresh
```

Файл скрипта: [Linux preparation.block-002.sh](scripts-Linux%20preparation/Linux%20preparation.block-002.sh).

```bash
sudo reboot
```

**Ожидаемый результат:** система обновлена и успешно загрузилась после перезагрузки.

## 3. Имя хоста

**Описание:** задать понятное имя серверу.

**Команда:**

Файл скрипта: [Linux preparation.block-003.sh](scripts-Linux%20preparation/Linux%20preparation.block-003.sh).

```bash
sudo hostnamectl set-hostname laptop-server
```

Файл скрипта: [Linux preparation.block-004.sh](scripts-Linux%20preparation/Linux%20preparation.block-004.sh).

```bash
hostnamectl
```

**Ожидаемый результат:** `Static hostname` показывает `laptop-server`.

## 4. Часовой пояс

**Описание:** выставить корректный timezone для логов, бэкапов и CI.

**Команда:**

Файл скрипта: [Linux preparation.block-005.sh](scripts-Linux%20preparation/Linux%20preparation.block-005.sh).

```bash
timedatectl
```

Файл скрипта: [Linux preparation.block-006.sh](scripts-Linux%20preparation/Linux%20preparation.block-006.sh).

```bash
sudo timedatectl set-timezone Asia/Tbilisi
```

Файл скрипта: [Linux preparation.block-007.sh](scripts-Linux%20preparation/Linux%20preparation.block-007.sh).

```bash
timedatectl
```

**Ожидаемый результат:** `Time zone` соответствует нужному часовому поясу, `System clock synchronized: yes`.

## 5. SSH-доступ

**Описание:** включить удаленный доступ до того, как ноутбук станет headless.

**Команда:**

Файл скрипта: [Linux preparation.block-008.sh](scripts-Linux%20preparation/Linux%20preparation.block-008.sh).

```bash
sudo systemctl enable --now sshd
```

Файл скрипта: [Linux preparation.block-009.sh](scripts-Linux%20preparation/Linux%20preparation.block-009.sh).

```bash
systemctl status sshd --no-pager
```

Файл скрипта: [Linux preparation.block-010.sh](scripts-Linux%20preparation/Linux%20preparation.block-010.sh).

```bash
ip addr
```

**Ожидаемый результат:** `sshd` в состоянии `active (running)`, IP-адрес известен, подключение по SSH работает с рабочей машины.

## 6. Сеть

**Описание:** закрепить стабильный адрес для сервера.

**Команда:**

Файл скрипта: [Linux preparation.block-011.sh](scripts-Linux%20preparation/Linux%20preparation.block-011.sh).

```bash
ip addr
```

Файл скрипта: [Linux preparation.block-012.sh](scripts-Linux%20preparation/Linux%20preparation.block-012.sh).

```bash
ip route
```

Файл скрипта: [Linux preparation.block-013.sh](scripts-Linux%20preparation/Linux%20preparation.block-013.sh).

```bash
nmcli device status
```

**Ожидаемый результат:** Ethernet используется, если доступен; IP закреплен через DHCP reservation на роутере или статическую настройку; после перезагрузки адрес не меняется.

## 7. DNS / локальное имя

**Описание:** подготовить локальное имя для доступа к серверу.

**Команда:**

Файл скрипта: [Linux preparation.block-014.sh](scripts-Linux%20preparation/Linux%20preparation.block-014.sh).

```bash
getent hosts laptop-server
```

Файл скрипта: [Linux preparation.block-015.sh](scripts-Linux%20preparation/Linux%20preparation.block-015.sh).

```bash
ping -c 3 laptop-server
```

**Ожидаемый результат:** имя `laptop-server` резолвится с рабочей машины. Если нет локального DNS, добавить запись в hosts на клиентской машине.

## 8. Отключить sleep

**Описание:** сервер не должен засыпать по idle timeout.

**Команда:**

Файл скрипта: [Linux preparation.block-016.sh](scripts-Linux%20preparation/Linux%20preparation.block-016.sh).

```bash
sudo systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target
```

Файл скрипта: [Linux preparation.block-017.sh](scripts-Linux%20preparation/Linux%20preparation.block-017.sh).

```bash
systemctl status sleep.target suspend.target hibernate.target hybrid-sleep.target --no-pager
```

**Ожидаемый результат:** sleep/suspend/hibernate targets находятся в состоянии `masked`.

## 9. Поведение крышки

**Описание:** закрытая крышка не должна отправлять ноутбук в сон.

**Команда:**

Файл скрипта: [Linux preparation.block-018.sh](scripts-Linux%20preparation/Linux%20preparation.block-018.sh).

```bash
sudoedit /etc/systemd/logind.conf
```

Файл скрипта: [Linux preparation.block-019.sh](scripts-Linux%20preparation/Linux%20preparation.block-019.sh).

```bash
sudo systemctl restart systemd-logind
```

Файл скрипта: [Linux preparation.block-020.sh](scripts-Linux%20preparation/Linux%20preparation.block-020.sh).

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

Файл скрипта: [Linux preparation.block-021.sh](scripts-Linux%20preparation/Linux%20preparation.block-021.sh).

```bash
sudo systemctl enable --now firewalld
```

Файл скрипта: [Linux preparation.block-022.sh](scripts-Linux%20preparation/Linux%20preparation.block-022.sh).

```bash
sudo firewall-cmd --permanent --add-service=ssh
```

Файл скрипта: [Linux preparation.block-023.sh](scripts-Linux%20preparation/Linux%20preparation.block-023.sh).

```bash
sudo firewall-cmd --reload
```

Файл скрипта: [Linux preparation.block-024.sh](scripts-Linux%20preparation/Linux%20preparation.block-024.sh).

```bash
sudo firewall-cmd --list-all
```

**Ожидаемый результат:** открыт SSH; лишние порты не открыты. HTTP/HTTPS добавить позже при установке Caddy.

## 11. Проверить диск

**Описание:** убедиться, что SSD здоров перед серверной ролью.

**Команда:**

Файл скрипта: [Linux preparation.block-025.sh](scripts-Linux%20preparation/Linux%20preparation.block-025.sh).

```bash
sudo dnf install -y smartmontools nvme-cli
```

Файл скрипта: [Linux preparation.block-026.sh](scripts-Linux%20preparation/Linux%20preparation.block-026.sh).

```bash
sudo smartctl -a /dev/nvme0
```

Файл скрипта: [Linux preparation.block-027.sh](scripts-Linux%20preparation/Linux%20preparation.block-027.sh).

```bash
sudo nvme smart-log /dev/nvme0
```

**Ожидаемый результат:** `SMART overall-health: PASSED`, `critical_warning: 0`, `media_errors: 0`, температура нормальная, `unsafe_shutdowns` не растет после настройки питания.

## 12. Свободное место

**Описание:** проверить запас места до Docker, CI и бэкапов.

**Команда:**

Файл скрипта: [Linux preparation.block-028.sh](scripts-Linux%20preparation/Linux%20preparation.block-028.sh).

```bash
df -h
```

Файл скрипта: [Linux preparation.block-029.sh](scripts-Linux%20preparation/Linux%20preparation.block-029.sh).

```bash
lsblk
```

**Ожидаемый результат:** на основном разделе остается минимум 150-200 GB свободного места.

## 13. Структура `/srv`

**Описание:** подготовить понятные директории для сервисов и данных.

**Команда:**

Файл скрипта: [Linux preparation.block-030.sh](scripts-Linux%20preparation/Linux%20preparation.block-030.sh).

```bash
sudo mkdir -p /srv/{app,postgres,forgejo,woodpecker,caddy,backups-local,health}
```

Файл скрипта: [Linux preparation.block-031.sh](scripts-Linux%20preparation/Linux%20preparation.block-031.sh).

```bash
sudo ls -la /srv
```

**Ожидаемый результат:** базовые директории созданы, данные сервисов не размазаны по случайным местам.

## 14. Лимит systemd journal

**Описание:** ограничить рост системных логов.

**Команда:**

Файл скрипта: [Linux preparation.block-032.sh](scripts-Linux%20preparation/Linux%20preparation.block-032.sh).

```bash
sudoedit /etc/systemd/journald.conf
```

Файл скрипта: [Linux preparation.block-033.sh](scripts-Linux%20preparation/Linux%20preparation.block-033.sh).

```bash
sudo systemctl restart systemd-journald
```

Файл скрипта: [Linux preparation.block-034.sh](scripts-Linux%20preparation/Linux%20preparation.block-034.sh).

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

Файл скрипта: [Linux preparation.block-035.sh](scripts-Linux%20preparation/Linux%20preparation.block-035.sh).

```bash
sudo reboot
```

После перезагрузки с рабочей машины:

Файл скрипта: [Linux preparation.block-036.sh](scripts-Linux%20preparation/Linux%20preparation.block-036.sh).

```bash
ssh user@laptop-server
```

Файл скрипта: [Linux preparation.block-037.sh](scripts-Linux%20preparation/Linux%20preparation.block-037.sh).

```bash
uptime
```

Файл скрипта: [Linux preparation.block-038.sh](scripts-Linux%20preparation/Linux%20preparation.block-038.sh).

```bash
systemctl --failed
```

Файл скрипта: [Linux preparation.block-039.sh](scripts-Linux%20preparation/Linux%20preparation.block-039.sh).

```bash
df -h
```

**Ожидаемый результат:** SSH доступен, failed units отсутствуют или понятны, диск в норме, сервер не уснул.

## 16. Финальный минимум перед деплоем

**Описание:** короткая контрольная точка перед установкой Docker, Caddy, Forgejo и CI.

**Команда:**

Файл скрипта: [Linux preparation.block-040.sh](scripts-Linux%20preparation/Linux%20preparation.block-040.sh).

```bash
hostnamectl
```

Файл скрипта: [Linux preparation.block-041.sh](scripts-Linux%20preparation/Linux%20preparation.block-041.sh).

```bash
timedatectl
```

Файл скрипта: [Linux preparation.block-042.sh](scripts-Linux%20preparation/Linux%20preparation.block-042.sh).

```bash
systemctl --failed
```

Файл скрипта: [Linux preparation.block-043.sh](scripts-Linux%20preparation/Linux%20preparation.block-043.sh).

```bash
df -h
```

Файл скрипта: [Linux preparation.block-044.sh](scripts-Linux%20preparation/Linux%20preparation.block-044.sh).

```bash
sudo firewall-cmd --list-all
```

Файл скрипта: [Linux preparation.block-045.sh](scripts-Linux%20preparation/Linux%20preparation.block-045.sh).

```bash
sudo nvme smart-log /dev/nvme0
```

**Ожидаемый результат:** имя, время, сеть, SSH, firewall, диск, sleep и крышка настроены; сервер можно оставлять без монитора и клавиатуры.
