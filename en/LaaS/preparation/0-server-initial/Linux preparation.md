# Prerequisites: Headless Laptop Server

> PowerShell/Bash blocks below are also saved in the `scripts-Linux preparation` folder beside this document, linked before each block. These are individual instruction steps, not a single installer: follow the order, conditions, user account and working directory, and replace values as directed. To preserve variables between steps, run PowerShell files with `. 'full\path\file.ps1'` and Bash files with `source '/full/path/file.sh'` in the same session of the appropriate shell. Commands such as `exit`, SSH connections and entering WSL retain their original behavior; run subsequent steps in the shell specified in the text. Configuration, command output and other blocks are not scripts. Archived documents remain archived.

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

Script file: [Linux preparation.block-001.sh](scripts-Linux%20preparation/Linux%20preparation.block-001.sh).

```bash
sudo dnf upgrade --refresh
```

Script file: [Linux preparation.block-002.sh](scripts-Linux%20preparation/Linux%20preparation.block-002.sh).

```bash
sudo reboot
```

**Output expected:** The system is updated and successfully booted after restarting.

## 3. Host name

**Description:** Give a clear name to the server.

**command:**

Script file: [Linux preparation.block-003.sh](scripts-Linux%20preparation/Linux%20preparation.block-003.sh).

```bash
sudo hostnamectl set-hostname laptop-server
```

Script file: [Linux preparation.block-004.sh](scripts-Linux%20preparation/Linux%20preparation.block-004.sh).

```bash
hostnamectl
```

**Output expected:** `Static hostname` pointer `laptop-server`.

## 4. Time zone

**Description:** set the correct timezone for logs, backups and CI.

**command:**

Script file: [Linux preparation.block-005.sh](scripts-Linux%20preparation/Linux%20preparation.block-005.sh).

```bash
timedatectl
```

Script file: [Linux preparation.block-006.sh](scripts-Linux%20preparation/Linux%20preparation.block-006.sh).

```bash
sudo timedatectl set-timezone Asia/Tbilisi
```

Script file: [Linux preparation.block-007.sh](scripts-Linux%20preparation/Linux%20preparation.block-007.sh).

```bash
timedatectl
```

**Output expected:** `Time zone` corresponds to the desired time zone, `System clock synchronized: yes`.

## 5. SSH access

**Description:** Enable remote access before the laptop becomes headless.

**command:**

Script file: [Linux preparation.block-008.sh](scripts-Linux%20preparation/Linux%20preparation.block-008.sh).

```bash
sudo systemctl enable --now sshd
```

Script file: [Linux preparation.block-009.sh](scripts-Linux%20preparation/Linux%20preparation.block-009.sh).

```bash
systemctl status sshd --no-pager
```

Script file: [Linux preparation.block-010.sh](scripts-Linux%20preparation/Linux%20preparation.block-010.sh).

```bash
ip addr
```

**Output expected:** `sshd` condition `active (running)`, The IP address is known, the SSH connection works from the working machine.

## 6. Network

**Description:** Provide a stable address for the server.

**command:**

Script file: [Linux preparation.block-011.sh](scripts-Linux%20preparation/Linux%20preparation.block-011.sh).

```bash
ip addr
```

Script file: [Linux preparation.block-012.sh](scripts-Linux%20preparation/Linux%20preparation.block-012.sh).

```bash
ip route
```

Script file: [Linux preparation.block-013.sh](scripts-Linux%20preparation/Linux%20preparation.block-013.sh).

```bash
nmcli device status
```

**Output expected:** Ethernet is used if available; IP is fixed via DHCP reservation on the router or static setting; after a reboot, the address does not change.

## 7. DNS/local name

**Description:** Prepare a local name to access the server.

**command:**

Script file: [Linux preparation.block-014.sh](scripts-Linux%20preparation/Linux%20preparation.block-014.sh).

```bash
getent hosts laptop-server
```

Script file: [Linux preparation.block-015.sh](scripts-Linux%20preparation/Linux%20preparation.block-015.sh).

```bash
ping -c 3 laptop-server
```

**Output expected:** name `laptop-server` If you don't have a local DNS, add an entry to the hosts on the client machine.

## 8. Turn off sleep

**Description:** The server should not fall asleep on idle timeout.

**command:**

Script file: [Linux preparation.block-016.sh](scripts-Linux%20preparation/Linux%20preparation.block-016.sh).

```bash
sudo systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target
```

Script file: [Linux preparation.block-017.sh](scripts-Linux%20preparation/Linux%20preparation.block-017.sh).

```bash
systemctl status sleep.target suspend.target hibernate.target hybrid-sleep.target --no-pager
```

**Output expected:** Sleep/suspend/hibernate targets `masked`.

## 9. Conduct of the lid

**Description:** A closed lid should not send a laptop to sleep.

**command:**

Script file: [Linux preparation.block-018.sh](scripts-Linux%20preparation/Linux%20preparation.block-018.sh).

```bash
sudoedit /etc/systemd/logind.conf
```

Script file: [Linux preparation.block-019.sh](scripts-Linux%20preparation/Linux%20preparation.block-019.sh).

```bash
sudo systemctl restart systemd-logind
```

Script file: [Linux preparation.block-020.sh](scripts-Linux%20preparation/Linux%20preparation.block-020.sh).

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

Script file: [Linux preparation.block-021.sh](scripts-Linux%20preparation/Linux%20preparation.block-021.sh).

```bash
sudo systemctl enable --now firewalld
```

Script file: [Linux preparation.block-022.sh](scripts-Linux%20preparation/Linux%20preparation.block-022.sh).

```bash
sudo firewall-cmd --permanent --add-service=ssh
```

Script file: [Linux preparation.block-023.sh](scripts-Linux%20preparation/Linux%20preparation.block-023.sh).

```bash
sudo firewall-cmd --reload
```

Script file: [Linux preparation.block-024.sh](scripts-Linux%20preparation/Linux%20preparation.block-024.sh).

```bash
sudo firewall-cmd --list-all
```

**Output expected:** SSH is open; unnecessary ports are not open. HTTP/HTTPS add later when installing Caddy.

## 11. Check the disc

**Description:** Make sure that the SSD is healthy before the server role.

**command:**

Script file: [Linux preparation.block-025.sh](scripts-Linux%20preparation/Linux%20preparation.block-025.sh).

```bash
sudo dnf install -y smartmontools nvme-cli
```

Script file: [Linux preparation.block-026.sh](scripts-Linux%20preparation/Linux%20preparation.block-026.sh).

```bash
sudo smartctl -a /dev/nvme0
```

Script file: [Linux preparation.block-027.sh](scripts-Linux%20preparation/Linux%20preparation.block-027.sh).

```bash
sudo nvme smart-log /dev/nvme0
```

**Output expected:** `SMART overall-health: PASSED`, `critical_warning: 0`, `media_errors: 0`, The temperature is normal, `unsafe_shutdowns` It does not grow after setting up the food.

## 12. Free seat

**Description:** Check the reserve of space to Docker, CI and backups.

**command:**

Script file: [Linux preparation.block-028.sh](scripts-Linux%20preparation/Linux%20preparation.block-028.sh).

```bash
df -h
```

Script file: [Linux preparation.block-029.sh](scripts-Linux%20preparation/Linux%20preparation.block-029.sh).

```bash
lsblk
```

**Output expected:** On the main section there is a minimum of 150-200 GB of free space.

## 13. Structure `/srv`

**Description:** Develop clear directories for services and data.

**command:**

Script file: [Linux preparation.block-030.sh](scripts-Linux%20preparation/Linux%20preparation.block-030.sh).

```bash
sudo mkdir -p /srv/{app,postgres,forgejo,woodpecker,caddy,backups-local,health}
```

Script file: [Linux preparation.block-031.sh](scripts-Linux%20preparation/Linux%20preparation.block-031.sh).

```bash
sudo ls -la /srv
```

**Output expected:** Basic directories are created, service data is not smeared in random places.

## 14. Limit systemd journal

**Description:** limit the growth of system logs.

**command:**

Script file: [Linux preparation.block-032.sh](scripts-Linux%20preparation/Linux%20preparation.block-032.sh).

```bash
sudoedit /etc/systemd/journald.conf
```

Script file: [Linux preparation.block-033.sh](scripts-Linux%20preparation/Linux%20preparation.block-033.sh).

```bash
sudo systemctl restart systemd-journald
```

Script file: [Linux preparation.block-034.sh](scripts-Linux%20preparation/Linux%20preparation.block-034.sh).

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

Script file: [Linux preparation.block-035.sh](scripts-Linux%20preparation/Linux%20preparation.block-035.sh).

```bash
sudo reboot
```

After restarting from the working machine:

Script file: [Linux preparation.block-036.sh](scripts-Linux%20preparation/Linux%20preparation.block-036.sh).

```bash
ssh user@laptop-server
```

Script file: [Linux preparation.block-037.sh](scripts-Linux%20preparation/Linux%20preparation.block-037.sh).

```bash
uptime
```

Script file: [Linux preparation.block-038.sh](scripts-Linux%20preparation/Linux%20preparation.block-038.sh).

```bash
systemctl --failed
```

Script file: [Linux preparation.block-039.sh](scripts-Linux%20preparation/Linux%20preparation.block-039.sh).

```bash
df -h
```

**Output expected:** SSH is available, failed units are missing or understandable, the disk is normal, the server is awake.

## 16. Final minimum before deplot

**Description:** Short checkpoint before installing Docker, Caddy, Forgejo and CI.

**command:**

Script file: [Linux preparation.block-040.sh](scripts-Linux%20preparation/Linux%20preparation.block-040.sh).

```bash
hostnamectl
```

Script file: [Linux preparation.block-041.sh](scripts-Linux%20preparation/Linux%20preparation.block-041.sh).

```bash
timedatectl
```

Script file: [Linux preparation.block-042.sh](scripts-Linux%20preparation/Linux%20preparation.block-042.sh).

```bash
systemctl --failed
```

Script file: [Linux preparation.block-043.sh](scripts-Linux%20preparation/Linux%20preparation.block-043.sh).

```bash
df -h
```

Script file: [Linux preparation.block-044.sh](scripts-Linux%20preparation/Linux%20preparation.block-044.sh).

```bash
sudo firewall-cmd --list-all
```

Script file: [Linux preparation.block-045.sh](scripts-Linux%20preparation/Linux%20preparation.block-045.sh).

```bash
sudo nvme smart-log /dev/nvme0
```

**Output expected:** name, time, network, SSH, firewall, disk, sleep and cover are configured; the server can be left without a monitor and keyboard.
