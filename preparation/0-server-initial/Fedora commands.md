### Установлено системное имя
```bash
sudo hostnamectl set-hostname elitebook
```

### Таймзона
```bash
sudo timedatectl set-timezone Asia/Tbilisi
```

### SSH
```bash
sudo systemctl enable --now sshd
```

### IP
```bash
ip addr
```

### Network
```bash
ip route
```
```bash
nmcli device status
```

### No sleep whatever
```bash
sudo systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target
```
```bash
systemctl status sleep.target suspend.target hibernate.target hybrid-sleep.target --no-pager
```
```bash
sudoedit /etc/systemd/logind.conf
```
HandleLidSwitch=ignore  
HandleLidSwitchExternalPower=ignore  
HandleLidSwitchDocked=ignore  
---
```bash
sudo systemctl restart systemd-logind
```

### Firewall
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

### Disk check
```bash
df -h
```
```bash
lsblk
```
### System upgrade
```bash
sudo dnf upgrade --refresh
```
```bash
sudo reboot
```
Expected: Fedora boots normally, SSH is still available.

### Verify SSH after reboot
```bash
systemctl status sshd --no-pager
```
```bash
systemctl --failed
```
Expected: `sshd` is `active (running)`, no unexpected failed units.

### SMART / NVMe tools
```bash
sudo dnf install -y smartmontools nvme-cli
```
```bash
sudo smartctl -a /dev/nvme0
```
```bash
sudo nvme smart-log /dev/nvme0
```
Expected: health passed, `critical_warning: 0`, `media_errors: 0`, `unsafe_shutdowns` does not grow after power/sleep fixes.

### Local server directories
```bash
sudo mkdir -p /srv/{caddy,forgejo,jenkins,postgres-main,projects,backups-local,health}
```

```bash
sudo ls -la /srv
```
Expected: base directories exist for stack data and future backups.

### systemd journal limit
```bash
sudoedit /etc/systemd/journald.conf
```
Set:
```ini
SystemMaxUse=3G
RuntimeMaxUse=256M
MaxRetentionSec=75days
```
```bash
sudo systemctl restart systemd-journald
```
```bash
journalctl --disk-usage
```
Expected: journal keeps up to ~2.5 months of logs, but no more than ~3 GB on disk.

### Final pre-stack check
```bash
hostnamectl
```
```bash
timedatectl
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
```bash
systemctl --failed
```
Expected: hostname/timezone/network/firewall/disk/sleep basics are ready. Safe to proceed with Docker, Caddy, Forgejo, Jenkins and PostgreSQL stack setup.
