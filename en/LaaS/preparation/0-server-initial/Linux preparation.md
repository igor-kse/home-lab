# Prerequisites: Headless Laptop Server

A short checklist before deploying services.

## 1. BIOS / UEFI

**Description:** Check the basic power settings and server behavior.

**What to check out:**

```text
Battery health / charge limit: enabled, if available
Power on AC attach / Restore on AC power loss: enabled, if available
Wake on LAN: enabled, if necessary
Thermal profile: stable / balanced / quiet
Boot after power loss: predictable
```

**Output expected:** The laptop predictably behaves after power loss, does not kill the battery by constantly charging up to 100%, does not go into aggressive thermal mode.

## 2. Update the system

**Description:** Keep Fedora up-to-date before installing services.

**command:**

```bash
sudo dnf upgrade --refresh
```

```bash
sudo reboot
```

**Output expected:** The system is updated and successfully booted after restarting.

## 3. Host name

**Description:** Give a clear name to the server.

**command:**

```bash
sudo hostnamectl set-hostname laptop-server
```

```bash
hostnamectl
```

**Output expected:** `Static hostname` pointer `laptop-server`.

## 4. Time zone

**Description:** set the correct timezone for logs, backups and CI.

**command:**

```bash
timedatectl
```

```bash
sudo timedatectl set-timezone Asia/Tbilisi
```

```bash
timedatectl
```

**Output expected:** `Time zone` corresponds to the desired time zone, `System clock synchronized: yes`.

## 5. SSH access

**Description:** Enable remote access before the laptop becomes headless.

**command:**

```bash
sudo systemctl enable --now sshd
```

```bash
systemctl status sshd --no-pager
```

```bash
ip addr
```

**Output expected:** `sshd` condition `active (running)`, The IP address is known, the SSH connection works from the working machine.

## 6. Network

**Description:** Provide a stable address for the server.

**command:**

```bash
ip addr
```

```bash
ip route
```

```bash
nmcli device status
```

**Output expected:** Ethernet is used if available; IP is fixed via DHCP reservation on the router or static setting; after a reboot, the address does not change.

## 7. DNS/local name

**Description:** Prepare a local name to access the server.

**command:**

```bash
getent hosts laptop-server
```

```bash
ping -c 3 laptop-server
```

**Output expected:** name `laptop-server` If you don't have a local DNS, add an entry to the hosts on the client machine.

## 8. Turn off sleep

**Description:** The server should not fall asleep on idle timeout.

**command:**

```bash
sudo systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target
```

```bash
systemctl status sleep.target suspend.target hibernate.target hybrid-sleep.target --no-pager
```

**Output expected:** Sleep/suspend/hibernate targets `masked`.

## 9. Conduct of the lid

**Description:** A closed lid should not send a laptop to sleep.

**command:**

```bash
sudoedit /etc/systemd/logind.conf
```

```bash
sudo systemctl restart systemd-logind
```

```bash
grep -E 'HandleLidSwitch|HandleLidSwitchExternalPower|HandleLidSwitchDocked' /etc/systemd/logind.conf
```

**Values required:**

```ini
HandleLidSwitch=ignore
HandleLidSwitchExternalPower=ignore
HandleLidSwitchDocked=ignore
```

**Output expected:** When the lid is closed, the SSH session does not break, the server remains available.

## 10. Firewall

**Description:** Open only basic inputs before installing services.

**command:**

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

**Output expected:** SSH is open; unnecessary ports are not open. HTTP/HTTPS add later when installing Caddy.

## 11. Check the disc

**Description:** Make sure that the SSD is healthy before the server role.

**command:**

```bash
sudo dnf install -y smartmontools nvme-cli
```

```bash
sudo smartctl -a /dev/nvme0
```

```bash
sudo nvme smart-log /dev/nvme0
```

**Output expected:** `SMART overall-health: PASSED`, `critical_warning: 0`, `media_errors: 0`, The temperature is normal, `unsafe_shutdowns` It does not grow after setting up the food.

## 12. Free seat

**Description:** Check the reserve of space to Docker, CI and backups.

**command:**

```bash
df -h
```

```bash
lsblk
```

**Output expected:** On the main section there is a minimum of 150-200 GB of free space.

## 13. Structure `/srv`

**Description:** Develop clear directories for services and data.

**command:**

```bash
sudo mkdir -p /srv/{app,postgres,forgejo,woodpecker,caddy,backups-local,health}
```

```bash
sudo ls -la /srv
```

**Output expected:** Basic directories are created, service data is not smeared in random places.

## 14. Limit systemd journal

**Description:** limit the growth of system logs.

**command:**

```bash
sudoedit /etc/systemd/journald.conf
```

```bash
sudo systemctl restart systemd-journald
```

```bash
journalctl --disk-usage
```

**Recommended values:**

```ini
SystemMaxUse=3G
RuntimeMaxUse=256M
MaxRetentionSec=75days
```

**Output expected:** The journal stores up to ~2.5 months of logs, but no more than ~3 GB on disk.

## 15. Basic verification after reset

**Description:** Make sure the headless mode survives the reboot.

**command:**

```bash
sudo reboot
```

After restarting from the working machine:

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

**Output expected:** SSH is available, failed units are missing or understandable, the disk is normal, the server is awake.

## 16. Final minimum before deplot

**Description:** Short checkpoint before installing Docker, Caddy, Forgejo and CI.

**command:**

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

**Output expected:** name, time, network, SSH, firewall, disk, sleep and cover are configured; the server can be left without a monitor and keyboard.
