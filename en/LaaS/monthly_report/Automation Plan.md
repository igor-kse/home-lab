# Metrics Automation Plan

> PowerShell/Bash blocks below are also saved in the `scripts-Automation Plan` folder beside this document, linked before each block. These are individual instruction steps, not a single installer: follow the order, conditions, user account and working directory, and replace values as directed. To preserve variables between steps, run PowerShell files with `. 'full\path\file.ps1'` and Bash files with `source '/full/path/file.sh'` in the same session of the appropriate shell. Commands such as `exit`, SSH connections and entering WSL retain their original behavior; run subsequent steps in the shell specified in the text. Configuration, command output and other blocks are not scripts. Archived documents remain archived.

Purpose: Automatically save raw snapshots of the server state to a separate folder that can be synchronized with the repository and later used for graphs, normalization, and monthly reports.

## 1. The basic idea

A separate directory is created on the server:

```text
/srv/metrics
```

Inside it, each group of metrics lies in its folder:

```text
/srv/metrics
  /smart
  /disk
  /docker
  /jenkins
  /postgres
  /systemd
  /journal
  /system
  /backups
```

Each run of the command writes a new file. The old files are not overwritten.

## 2. Format Names of Files

Format:

```text
<metric-slug>_<YYYY-MM-DDTHH-MM-SS>.<extension>
```

Examples:

```text
smartctl-a_2026-08-03T09-15-00.txt
nvme-smart-log_2026-08-03T09-15-00.txt
df-h_2026-08-03T09-15-00.txt
df-B1_2026-08-03T09-15-00.txt
docker-system-df_2026-08-03T09-15-00.txt
docker-ps-a_2026-08-03T09-15-00.txt
docker-images-jsonl_2026-08-03T09-15-00.jsonl
free-h_2026-08-03T09-15-00.txt
```

Rules:

- There are no spaces in the file name;
- `/`, `\`, `:`, `*`, `?`, quotes are not used;
- timestamp one for the entire snapshot run;
- The raw text is retained as `.txt`;
- line-delimited JSON is saved as `.jsonl`;
- Machine-readable summaries can later be added as `.csv`.

## 3. Daily Snapshot

Minimum daily set.

### SMART

Folder:

```text
/srv/metrics/smart
```

commands:

Script file: [Automation Plan.block-001.sh](scripts-Automation%20Plan/Automation%20Plan.block-001.sh).

```bash
smartctl -a /dev/nvme0
```

Script file: [Automation Plan.block-002.sh](scripts-Automation%20Plan/Automation%20Plan.block-002.sh).

```bash
nvme smart-log /dev/nvme0
```

Files:

```text
smartctl-a_<timestamp>.txt
nvme-smart-log_<timestamp>.txt
```

### Disk

Folder:

```text
/srv/metrics/disk
```

commands:

Script file: [Automation Plan.block-003.sh](scripts-Automation%20Plan/Automation%20Plan.block-003.sh).

```bash
df -h
```

Script file: [Automation Plan.block-004.sh](scripts-Automation%20Plan/Automation%20Plan.block-004.sh).

```bash
df -B1
```

Script file: [Automation Plan.block-005.sh](scripts-Automation%20Plan/Automation%20Plan.block-005.sh).

```bash
du -sh /srv/*
```

Files:

```text
df-h_<timestamp>.txt
df-B1_<timestamp>.txt
du-srv_<timestamp>.txt
```

### Docker

Folder:

```text
/srv/metrics/docker
```

commands:

Script file: [Automation Plan.block-006.sh](scripts-Automation%20Plan/Automation%20Plan.block-006.sh).

```bash
docker system df
```

Script file: [Automation Plan.block-007.sh](scripts-Automation%20Plan/Automation%20Plan.block-007.sh).

```bash
docker images
```

Script file: [Automation Plan.block-008.sh](scripts-Automation%20Plan/Automation%20Plan.block-008.sh).

```bash
docker ps -a
```

Script file: [Automation Plan.block-009.sh](scripts-Automation%20Plan/Automation%20Plan.block-009.sh).

```bash
docker volume ls
```

Script file: [Automation Plan.block-010.sh](scripts-Automation%20Plan/Automation%20Plan.block-010.sh).

```bash
docker images --format '{{json .}}'
```

Script file: [Automation Plan.block-011.sh](scripts-Automation%20Plan/Automation%20Plan.block-011.sh).

```bash
docker ps -a --format '{{json .}}'
```

Script file: [Automation Plan.block-012.sh](scripts-Automation%20Plan/Automation%20Plan.block-012.sh).

```bash
docker volume ls --format '{{json .}}'
```

Files:

```text
docker-system-df_<timestamp>.txt
docker-images_<timestamp>.txt
docker-ps-a_<timestamp>.txt
docker-volume-ls_<timestamp>.txt
docker-images-jsonl_<timestamp>.jsonl
docker-ps-a-jsonl_<timestamp>.jsonl
docker-volume-ls-jsonl_<timestamp>.jsonl
```

If Docker is not already installed, the command must save the file with the error text or status `docker not installed`.

### Systemd

Folder:

```text
/srv/metrics/systemd
```

command:

Script file: [Automation Plan.block-013.sh](scripts-Automation%20Plan/Automation%20Plan.block-013.sh).

```bash
systemctl --failed
```

File:

```text
systemctl-failed_<timestamp>.txt
```

### Journal

Folder:

```text
/srv/metrics/journal
```

command:

Script file: [Automation Plan.block-014.sh](scripts-Automation%20Plan/Automation%20Plan.block-014.sh).

```bash
journalctl --disk-usage
```

File:

```text
journal-disk-usage_<timestamp>.txt
```

### System

Folder:

```text
/srv/metrics/system
```

commands:

Script file: [Automation Plan.block-015.sh](scripts-Automation%20Plan/Automation%20Plan.block-015.sh).

```bash
uptime
```

Script file: [Automation Plan.block-016.sh](scripts-Automation%20Plan/Automation%20Plan.block-016.sh).

```bash
free -h
```

Script file: [Automation Plan.block-017.sh](scripts-Automation%20Plan/Automation%20Plan.block-017.sh).

```bash
hostnamectl
```

Script file: [Automation Plan.block-018.sh](scripts-Automation%20Plan/Automation%20Plan.block-018.sh).

```bash
timedatectl
```

Script file: [Automation Plan.block-019.sh](scripts-Automation%20Plan/Automation%20Plan.block-019.sh).

```bash
uname -r
```

Files:

```text
uptime_<timestamp>.txt
free-h_<timestamp>.txt
hostnamectl_<timestamp>.txt
timedatectl_<timestamp>.txt
uname-r_<timestamp>.txt
```

## 4. Monthly Snapshot

Once a month, it is useful to keep more noisy data.

### Journal Warnings

Folder:

```text
/srv/metrics/journal
```

command:

Script file: [Automation Plan.block-020.sh](scripts-Automation%20Plan/Automation%20Plan.block-020.sh).

```bash
journalctl -p warning..alert --since "30 days ago"
```

File:

```text
journal-warning-alert-30d_<timestamp>.txt
```

### Docker Verbose Disk Usage

Folder:

```text
/srv/metrics/docker
```

command:

Script file: [Automation Plan.block-021.sh](scripts-Automation%20Plan/Automation%20Plan.block-021.sh).

```bash
docker system df -v
```

File:

```text
docker-system-df-v_<timestamp>.txt
```

### Updates Snapshot

Folder:

```text
/srv/metrics/system
```

command:

Script file: [Automation Plan.block-022.sh](scripts-Automation%20Plan/Automation%20Plan.block-022.sh).

```bash
dnf check-update
```

File:

```text
dnf-check-update_<timestamp>.txt
```

Important: `dnf check-update` It can return the non-zero exit code if there are updates. It's not a metric collection error.

## 5. After the Jenkins Installation

Folder:

```text
/srv/metrics/jenkins
```

commands:

Script file: [Automation Plan.block-023.sh](scripts-Automation%20Plan/Automation%20Plan.block-023.sh).

```bash
du -sh /srv/jenkins
```

Script file: [Automation Plan.block-024.sh](scripts-Automation%20Plan/Automation%20Plan.block-024.sh).

```bash
du -sh /srv/jenkins/jobs 2>/dev/null
```

Script file: [Automation Plan.block-025.sh](scripts-Automation%20Plan/Automation%20Plan.block-025.sh).

```bash
du -sh /srv/jenkins/workspace 2>/dev/null
```

Files:

```text
jenkins-du-root_<timestamp>.txt
jenkins-du-jobs_<timestamp>.txt
jenkins-du-workspace_<timestamp>.txt
```

If Jenkins directory has not yet been created, keep the status `jenkins not installed`.

## 6. After Installing PostgreSQL

Folder:

```text
/srv/metrics/postgres
```

commands:

Script file: [Automation Plan.block-026.sh](scripts-Automation%20Plan/Automation%20Plan.block-026.sh).

```bash
du -sh /srv/postgres-main
```

Later, when you will understand how to start PostgreSQL:

```sql
select datname, pg_size_pretty(pg_database_size(datname)) from pg_database order by pg_database_size(datname) desc;
```

Files:

```text
postgres-du-main_<timestamp>.txt
postgres-db-sizes_<timestamp>.txt
```

## 7. After setting up the Backups

Folder:

```text
/srv/metrics/backups
```

Data:

```text
last backup status
backup repository size
last restore test result
```

Files:

```text
backup-status_<timestamp>.txt
backup-repo-size_<timestamp>.txt
restore-test-status_<timestamp>.txt
```

## 8. Recommended Automation

Two systemd timer:

```text
collect-server-metrics-daily.timer
collect-server-metrics-monthly.timer
```

Daily:

```text
OnCalendar=daily
Persistent=true
```

Monthly:

```text
OnCalendar=monthly
Persistent=true
```

Scripts:

```text
/usr/local/sbin/collect-server-metrics-daily.sh
/usr/local/sbin/collect-server-metrics-monthly.sh
```

Local storage:

```text
/srv/metrics
```

Synchronization to a repository should be a separate step, not a part of collecting metrics, so collection is independent of the Git/network state.

## 9. Rules of Synchronization

Recommended logic:

```text
collect metrics -> write to /srv/metrics -> sync/copy to repo -> commit manually or by separate automation
```

Don't mix:

- collecting metrics;
- normalization;
- charting;
- Git commit/push.

This makes it easier to debug and less likely to lose raw data.

## 10. What not to do at the start

Do not automatically delete:

- Docker images;
- Docker volumes;
- Jenkins workspaces;
- logs;
- old raw metrics.

First, only collection and registration.Cleanup should be a separate manual or explicitly confirmed process.
