# Monthly Report Metrics

The goal is to capture a minimal data set from which graphs, reports, and automatic checks of local infrastructure can be built later.

## Automatically every day

### 1. NVMe SMART raw

commands:

```bash
smartctl -a /dev/nvme0
```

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

```bash
df -h
```

```bash
df -B1
```

For graphs:

- free space in sections;
- It's a section-by-section seat.

### 3. Docker disk usage

commands:

```bash
docker system df
```

```bash
docker images
```

```bash
docker ps -a
```

```bash
docker volume ls
```

For graphs:

- images;
- containers;
- volumes;
- build cache.

For subsequent machine analysis, it is also useful to save JSONL-friendly raw output:

```bash
docker images --format '{{json .}}'
```

```bash
docker ps -a --format '{{json .}}'
```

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

```bash
systemctl --failed
```

For registration:

- there are failed services;
- No failed services.

### 7. Journal disk usage

command:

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

```bash
uptime
```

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
