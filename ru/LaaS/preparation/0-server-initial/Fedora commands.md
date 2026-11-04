### Установлено системное имя

> Блоки PowerShell/Bash ниже также сохранены в папке `scripts-Fedora commands` рядом с документом; ссылка стоит перед каждым блоком. Это отдельные шаги инструкции, а не единый установщик: соблюдайте порядок, условия, пользователя и рабочий каталог, заменяйте указанные в тексте значения. Для сохранения переменных между шагами запускайте PowerShell-файлы через `. 'полный\путь\файл.ps1'`, Bash-файлы — через `source '/полный/путь/файл.sh'` в той же сессии соответствующей оболочки. Команды `exit`, подключения SSH и вход в WSL сохраняют исходное поведение; следующие шаги выполняйте в оболочке, указанной в тексте. Конфигурации, вывод команд и прочие блоки не являются скриптами. Архивные документы остаются архивными.
Файл скрипта: [Fedora commands.block-001.sh](scripts-Fedora%20commands/Fedora%20commands.block-001.sh).

```bash
sudo hostnamectl set-hostname elitebook
```

### Таймзона
Файл скрипта: [Fedora commands.block-002.sh](scripts-Fedora%20commands/Fedora%20commands.block-002.sh).

```bash
sudo timedatectl set-timezone Asia/Tbilisi
```

### SSH
Файл скрипта: [Fedora commands.block-003.sh](scripts-Fedora%20commands/Fedora%20commands.block-003.sh).

```bash
sudo systemctl enable --now sshd
```

### IP
Файл скрипта: [Fedora commands.block-004.sh](scripts-Fedora%20commands/Fedora%20commands.block-004.sh).

```bash
ip addr
```

### Network
Файл скрипта: [Fedora commands.block-005.sh](scripts-Fedora%20commands/Fedora%20commands.block-005.sh).

```bash
ip route
```
Файл скрипта: [Fedora commands.block-006.sh](scripts-Fedora%20commands/Fedora%20commands.block-006.sh).

```bash
nmcli device status
```

### No sleep whatever
Файл скрипта: [Fedora commands.block-007.sh](scripts-Fedora%20commands/Fedora%20commands.block-007.sh).

```bash
sudo systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target
```
Файл скрипта: [Fedora commands.block-008.sh](scripts-Fedora%20commands/Fedora%20commands.block-008.sh).

```bash
systemctl status sleep.target suspend.target hibernate.target hybrid-sleep.target --no-pager
```
Файл скрипта: [Fedora commands.block-009.sh](scripts-Fedora%20commands/Fedora%20commands.block-009.sh).

```bash
sudoedit /etc/systemd/logind.conf
```
HandleLidSwitch=ignore  
HandleLidSwitchExternalPower=ignore  
HandleLidSwitchDocked=ignore  
---
Файл скрипта: [Fedora commands.block-010.sh](scripts-Fedora%20commands/Fedora%20commands.block-010.sh).

```bash
sudo systemctl restart systemd-logind
```

### Firewall
Файл скрипта: [Fedora commands.block-011.sh](scripts-Fedora%20commands/Fedora%20commands.block-011.sh).

```bash
sudo systemctl enable --now firewalld
```
Файл скрипта: [Fedora commands.block-012.sh](scripts-Fedora%20commands/Fedora%20commands.block-012.sh).

```bash
sudo firewall-cmd --permanent --add-service=ssh
```
Файл скрипта: [Fedora commands.block-013.sh](scripts-Fedora%20commands/Fedora%20commands.block-013.sh).

```bash
sudo firewall-cmd --reload
```
Файл скрипта: [Fedora commands.block-014.sh](scripts-Fedora%20commands/Fedora%20commands.block-014.sh).

```bash
sudo firewall-cmd --list-all
```

### Disk check
Файл скрипта: [Fedora commands.block-015.sh](scripts-Fedora%20commands/Fedora%20commands.block-015.sh).

```bash
df -h
```
Файл скрипта: [Fedora commands.block-016.sh](scripts-Fedora%20commands/Fedora%20commands.block-016.sh).

```bash
lsblk
```
### System upgrade
Файл скрипта: [Fedora commands.block-017.sh](scripts-Fedora%20commands/Fedora%20commands.block-017.sh).

```bash
sudo dnf upgrade --refresh
```
Файл скрипта: [Fedora commands.block-018.sh](scripts-Fedora%20commands/Fedora%20commands.block-018.sh).

```bash
sudo reboot
```
Expected: Fedora boots normally, SSH is still available.

### Verify SSH after reboot
Файл скрипта: [Fedora commands.block-019.sh](scripts-Fedora%20commands/Fedora%20commands.block-019.sh).

```bash
systemctl status sshd --no-pager
```
Файл скрипта: [Fedora commands.block-020.sh](scripts-Fedora%20commands/Fedora%20commands.block-020.sh).

```bash
systemctl --failed
```
Expected: `sshd` is `active (running)`, no unexpected failed units.

### SMART / NVMe tools
Файл скрипта: [Fedora commands.block-021.sh](scripts-Fedora%20commands/Fedora%20commands.block-021.sh).

```bash
sudo dnf install -y smartmontools nvme-cli
```
Файл скрипта: [Fedora commands.block-022.sh](scripts-Fedora%20commands/Fedora%20commands.block-022.sh).

```bash
sudo smartctl -a /dev/nvme0
```
Файл скрипта: [Fedora commands.block-023.sh](scripts-Fedora%20commands/Fedora%20commands.block-023.sh).

```bash
sudo nvme smart-log /dev/nvme0
```
Expected: health passed, `critical_warning: 0`, `media_errors: 0`, `unsafe_shutdowns` does not grow after power/sleep fixes.

### Local server directories
Файл скрипта: [Fedora commands.block-024.sh](scripts-Fedora%20commands/Fedora%20commands.block-024.sh).

```bash
sudo mkdir -p /srv/{caddy,forgejo,jenkins,postgres-main,projects,backups-local,health}
```

Файл скрипта: [Fedora commands.block-025.sh](scripts-Fedora%20commands/Fedora%20commands.block-025.sh).

```bash
sudo ls -la /srv
```
Expected: base directories exist for stack data and future backups.

### systemd journal limit
Файл скрипта: [Fedora commands.block-026.sh](scripts-Fedora%20commands/Fedora%20commands.block-026.sh).

```bash
sudoedit /etc/systemd/journald.conf
```
Set:
```ini
SystemMaxUse=3G
RuntimeMaxUse=256M
MaxRetentionSec=75days
```
Файл скрипта: [Fedora commands.block-027.sh](scripts-Fedora%20commands/Fedora%20commands.block-027.sh).

```bash
sudo systemctl restart systemd-journald
```
Файл скрипта: [Fedora commands.block-028.sh](scripts-Fedora%20commands/Fedora%20commands.block-028.sh).

```bash
journalctl --disk-usage
```
Expected: journal keeps up to ~2.5 months of logs, but no more than ~3 GB on disk.

### Final pre-stack check
Файл скрипта: [Fedora commands.block-029.sh](scripts-Fedora%20commands/Fedora%20commands.block-029.sh).

```bash
hostnamectl
```
Файл скрипта: [Fedora commands.block-030.sh](scripts-Fedora%20commands/Fedora%20commands.block-030.sh).

```bash
timedatectl
```
Файл скрипта: [Fedora commands.block-031.sh](scripts-Fedora%20commands/Fedora%20commands.block-031.sh).

```bash
df -h
```
Файл скрипта: [Fedora commands.block-032.sh](scripts-Fedora%20commands/Fedora%20commands.block-032.sh).

```bash
sudo firewall-cmd --list-all
```
Файл скрипта: [Fedora commands.block-033.sh](scripts-Fedora%20commands/Fedora%20commands.block-033.sh).

```bash
sudo nvme smart-log /dev/nvme0
```
Файл скрипта: [Fedora commands.block-034.sh](scripts-Fedora%20commands/Fedora%20commands.block-034.sh).

```bash
systemctl --failed
```
Expected: hostname/timezone/network/firewall/disk/sleep basics are ready. Safe to proceed with Docker, Caddy, Forgejo, Jenkins and PostgreSQL stack setup.
