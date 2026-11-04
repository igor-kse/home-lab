# Monthly Report Metrics

> PowerShell/Bash blocks below are also saved in the `scripts-README` folder beside this document, linked before each block. These are individual instruction steps, not a single installer: follow the order, conditions, user account and working directory, and replace values as directed. To preserve variables between steps, run PowerShell files with `. 'full\path\file.ps1'` and Bash files with `source '/full/path/file.sh'` in the same session of the appropriate shell. Commands such as `exit`, SSH connections and entering WSL retain their original behavior; run subsequent steps in the shell specified in the text. Configuration, command output and other blocks are not scripts. Archived documents remain archived.

The goal is to capture a minimal data set from which graphs, reports, and automatic checks of local infrastructure can be built later.

## Automatically every day

### 1. NVMe SMART raw

commands:

Script file: [README.block-001.sh](scripts-README/README.block-001.sh).

```bash
smartctl -a /dev/nvme0
```

Script file: [README.block-002.sh](scripts-README/README.block-002.sh).

```bash
nvme smart-log /dev/nvme0
```

For graphs:

- temperature;
- wear and tear;
- TB written/read;
- unsafe shutdowns;
- media errors.

### 2. Disk usage

commands:

Script file: [README.block-003.sh](scripts-README/README.block-003.sh).

```bash
df -h
```

Script file: [README.block-004.sh](scripts-README/README.block-004.sh).

```bash
df -B1
```

For graphs:

- free space in sections;
- It's a section-by-section seat.

### 3. Docker disk usage

commands:

Script file: [README.block-005.sh](scripts-README/README.block-005.sh).

```bash
docker system df
```

Script file: [README.block-006.sh](scripts-README/README.block-006.sh).

```bash
docker images
```

Script file: [README.block-007.sh](scripts-README/README.block-007.sh).

```bash
docker ps -a
```

Script file: [README.block-008.sh](scripts-README/README.block-008.sh).

```bash
docker volume ls
```

For graphs:

- images;
- containers;
- volumes;
- build cache.

For subsequent machine analysis, it is also useful to save JSONL-friendly raw output:

Script file: [README.block-009.sh](scripts-README/README.block-009.sh).

```bash
docker images --format '{{json .}}'
```

Script file: [README.block-010.sh](scripts-README/README.block-010.sh).

```bash
docker ps -a --format '{{json .}}'
```

Script file: [README.block-011.sh](scripts-README/README.block-011.sh).

```bash
docker volume ls --format '{{json .}}'
```

Purpose:

- See the accumulation of images;
- see the stopped containers;
- See the volumes that survived the containers;
- Report on the age, size and number of Docker objects.

### 4. Jenkins storage usage

Data:

```text
size /srv/jenkins
```

Separately useful after installing Jenkins:

- jobs;
- workspaces;
- build history;
- artifacts.

### 5. PostgreSQL storage usage

Data:

```text
size /srv/postgres-main
```

Later, you can add base sizes via SQL when PostgreSQL is raised.

### 6. Systemd failed units

command:

Script file: [README.block-012.sh](scripts-README/README.block-012.sh).

```bash
systemctl --failed
```

For registration:

- there are failed services;
- No failed services.

### 7. Journal disk usage

command:

Script file: [README.block-013.sh](scripts-README/README.block-013.sh).

```bash
journalctl --disk-usage
```

The goal is to see how the limit behaves:

```text
SystemMaxUse=3G
MaxRetentionSec=75days
```

### 8. Basic system load snapshot

commands:

Script file: [README.block-014.sh](scripts-README/README.block-014.sh).

```bash
uptime
```

Script file: [README.block-015.sh](scripts-README/README.block-015.sh).

```bash
free -h
```

For the big picture:

- load average;
- RAM usage;
- uptime.

## Once in a month

### 1. Warning/error journal slice

command:

Script file: [README.block-016.sh](scripts-README/README.block-016.sh).

```bash
journalctl -p warning..alert --since "30 days ago"
```

Purpose: Save raw output for later analysis.

### 2. Top disk consumers

Data:

```text
size /srv/*
```

Purpose: See what's growing:

- Jenkins;
- Docker;
- PostgreSQL;
- projects;
- backups.

### 3. Backup status

Data:

- The latest successful backup;
- backup repo size;
- The result of the restore-test.

Formalize after setting up the backup stack.

### 4. Docker cleanup candidate report

Data:

- old images;
- list `docker images`;
- list `docker ps -a`;
- old volumes;
- list `docker volume ls`;
- build cache.

Important: first report, then manual decision to clean or not.

### 5. Jenkins cleanup candidate report

Data:

- old builds;
- workspaces;
- artifacts.

Important: first report, then manual decision to clean or not.

### 6. Security/update snapshot

command:

Script file: [README.block-017.sh](scripts-README/README.block-017.sh).

```bash
dnf check-update
```

Purpose: see what updates have accumulated. Auto-update is not meant.

## Proposed Data Structure

```text
monthly_report/
  README.md
  commands.md
  metrics/
    smart/
    disk/
    docker/
    jenkins/
    postgres/
    systemd/
    journal/
    system/
    backups/
```

Daily snapshot format:

```text
metrics/<category>/YYYY-MM-DDTHH-MM-SS.<txt|csv|jsonl>
```

## First Minimum

For the first automation, it is enough to start with:

- SMART;
- disk;
- Docker;
- systemd failed;
- journal size;
- system load.

Jenkins, PostgreSQL and backup metrics should be added after installing the respective services.
