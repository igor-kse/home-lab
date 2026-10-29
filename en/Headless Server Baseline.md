# Headless Server Baseline

## 1. Context

The laptop is used as a quiet local headless server under Fedora for the infrastructure of local pet projects.

Expected scenario:

- 5-7 local pet projects;
- active development;
- local Git repositories;
- CI/CD via Jenkins;
- Deployment to the same laptop;
- Experiments with agents and pipelines;
- regular backups;
- Minimum external dependence on SaaS.

Workstation on database `i7-12700 + RTX 5060 Ti` It remains the primary machine for IDEs, browsers, experiments, and heavy interactive tasks.

Laptop:

- Model: HP EliteBook 860 G11;
- CPU: Intel Core Ultra 7 155H;
- RAM: 64 GB DDR5;
- OS: Fedora headless;
- SSD: NVMe M.2 1 TB;
- cooling: the frequencies are strangled, the laptop is on a metal stand.

## 2. Overall Decision

The laptop is suitable for the role of a local headless server.

The basic infrastructure should be easy, understandable and sustainable, and pet projects can vary in load, so this paper only calculates the base layer:

```text
Fedora
Docker / Docker Compose
Caddy
Forgejo
Jenkins
PostgreSQL
restic/BorgBackup
base health checks
```

The workload of the pet projects themselves is not included in the baseline calculations; it should be counted separately for each project.

The main risks:

- SSD Docker cache, Jenkins workspaces, artifacts, logs and backups;
- emergency shutdowns;
- Lack of verified restore;
- Jenkins plugins/configuration;
- Excessive complexity of infrastructure.

The CPU and RAM for the base layer are not a limiter.

## 3. Recommended Base Role

Recommended role of the laptop:

```text
Fedora headless
  ├─ Docker / Docker Compose
  ├─ Caddy
  ├─ Forgejo
  ├─ Jenkins
  ├─ PostgreSQL
  ├─ restic/BorgBackup
  └─ health checks
```

Add later only if necessary:

```text
Docker Registry
Uptime Kuma
Prometheus / Grafana / Loki
Plane
```

Don't pick up at the start:

```text
GitLab
Kubernetes
Jira
heavy monitoring
complexion
```

GitLab remains an option for the future if you need a single all-in-one combine: Git hosting, issues, merge requests, CI, registry, permissions and environments in one product.

## 4. Base Resource Estimate

The calculation below applies only to the basic infrastructure. Pet projects, their databases, workers, LLM/agent tasks, browser automation and application builds are not included here.

### 4.1. Base Stack

Services:

```text
Caddy
Forgejo
Jenkins controller
PostgreSQL
backup jobs
health checks
```

Expected load:

```text
RAM idle: 4-8 GB
RAM peak: 8-14 GB
CPU idle: nearly 0
CPU peak: short-term spikes during Jenkins jobs, backups and PostgreSQL maintenance
Disk: moderately, main-line Jenkins home, workspaces, Docker cache, logs and PostgreSQL
```

For 64 GB RAM, this is a normal mode with a large margin.

### 4.2. Jenkins Build Load

The Jenkins controller itself does not have to be the main consumer.

Practical start:

```text
Jenkins controller: 1
Executors: 1-2
Build isolation: Docker-based builds / agent
Build retention: limit
Artifacts retention: limit
Workspaces cleanup: plug in
```

The expected load from the assemblies depends on the specific project:

```text
small job: +1-3 GB RAM
medium job: +3-8 GB RAM
heavy job: +8-16+ GB RAM
CPU: Possible spikes before 100%
Disk: high-risk cache, artifacts and workspaces
```

This is not a basic constant load, but a variable load of projects.

### 4.3. Disk Is The Main Constraint

The main limiter is the SSD, not the CPU/RAM.

Monitor:

- Docker images/layers;
- Docker build cache;
- Jenkins workspaces;
- Jenkins build history;
- Jenkins artifacts;
- PostgreSQL WAL/dumps;
- logs;
- local backups;
- Temporary files of agent experiments.

You need to keep a minimum:

```text
150-200 GB free
```

If there is less than 150 GB of free space, first clean Docker/Jenkins/logs/backups, then roll out new projects.

## 5. SSD SMART Snapshot

Confirmed disc:

```text
Model Number: MTFDKBA1T0QGN-1BN1AABHA
Capacity: 1.02 TB
Firmware: HPSQ050
NVMe Version: 1.4
SMART overall-health: PASSED
Temperature: 32 C
Available Spare: 100%
Percentage Used: 3%
Data Units Read: 12.2 TB
Data Units Written: 13.7 TB
Power On Hours: 5,778
Power Cycles: 452
Unsafe Shutdowns: 97
Media and Data Integrity Errors: 0
Critical Warning: 0
Warning Temperature Time: 0
Critical Temperature Time: 0
```

Conclusion:

- SSD healthy;
- wear is low;
- temperature is good;
- There are no carrier errors;
- There are no critical warnings;
- `Unsafe Shutdowns: 97` - the main alarming indicator.

Prior to continuous server operation, it is necessary to ensure that `unsafe_shutdowns` He stopped growing.

## 6. SSD Resource Estimate

Accurate passport TBW for `MTFDKBA1T0QGN-1BN1AABHA` It's not fixed.

Setting by SMART:

```text
Data Units Written: 13.7 TB
Percentage Used: 3%
13.7 TB / 0.03 = ~456 TBW
```

For planning:

```text
Expected class: ~400-600 TBW
Conservative estimate: 400 TBW
SMART-based estimate: ~456 TBW
Already written: 13.7 TB
Remaining to 400 TBW: ~386 TB
```

Approximate period up to 400 TBW:

```text
20 GB/day  -> ~52 years
50 GB/day  -> ~21 years
100 GB/day -> ~10.5 years
200 GB/day -> ~5.3 years
350 GB/day -> ~3 years
```

For core infrastructure without heavy design workloads, the expected average recording volume should be closer to 20-80 GB/day if cleanup and retention are configured.

## 7. Disk Layout

Recommended structure:

```text
/srv
  /caddy
  /forgejo
  /jenkins
  /postgres
  /projects
  /backups-local
  /health
```

Rules:

- Do not store infinitely old Docker images;
- Do not store Jenkins artifacts indefinitely;
- clean the workspaces;
- limit logs;
- Registration should not be raised to the actual need;
- local backup and use only for fast rollback;
- The real backup must be outside of the SSD.

## 8. Backups

Recommended scheme:

```text
main work: laptop server
quick rollback: local backup folder or external disk
real backup: cloud object storage
```

Recommended instrument:

```text
restic + S3-compatible storage
```

What to back up:

```text
PostgreSQL dumps
Forgejo repositories
Forgejo data/config
Jenkins home critical config
Jenkins jobs
Jenkins credentials/secrets
project docker-compose.yml files
.env files
Caddy config
important scripts
health metrics
```

What not to backup in the first place:

```text
Docker images
Docker build cache
Jenkins workspaces
temporary files
node_modules
logs forever
local registry wholesomely, if the images can be reassembled
```

Retention:

```text
7 daily
4 weekly
6 monthly
```

The main rule:

```text
Backup is valid only after restore test.
```

Once a month, check the recovery to at least a separate directory or a PostgreSQL test database.

## 9. Fedora Headless Settings

### 9.1. Sleep And Lid

The server doesn't have to sleep.

Values required:

```text
HandleLidSwitch=ignore
HandleLidSwitchExternalPower=ignore
HandleLidSwitchDocked=ignore
```

You also need to turn off idle sleep/suspend/hibernate.

### 9.2. Power

Check in BIOS/UEFI:

- `Power on AC attach`;
- `Restore on AC power loss`;
- battery health mode;
- a charge limit of up to 80%, if available;
- thermal profile;
- Behavior when feeding from the net.

If the laptop is constantly on charge, it is desirable to turn on the battery saving mode or charge limit.

### 9.3. Network

Ethernet is recommended.

Minimum:

- static IP or DHCP reservation;
- SSH enabled;
- Local DNS names or hosts entries;
- SSH check after reboot.

### 9.4. Updates

Practical regime:

- Update Fedora manually every 1-2 weeks;
- Check backup before major updates;
- After updates, check Docker, PostgreSQL, Forgejo, Jenkins and Caddy.

### 9.5. Logs

Limit:

- Docker container logs;
- systemd journal;
- Jenkins logs;
- application logs;
- CI logs.

Otherwise, logs can quietly eat the drive.

For `systemd-journald` baseline limit:

```text
SystemMaxUse=3G
RuntimeMaxUse=256M
MaxRetentionSec=75days
```

## 10. Temperature And Cooling

The current regime is good:

- CPU frequencies are limited;
- the laptop is on a metal stand;
- SSD temperature: 32 C;
- There was no overheating on SMART.

Purpose:

```text
stability > peak performance
low noise > maximum boost
predictable temperature > aggressive clocks
```

Check:

- temperature under Jenkins build;
- Temperatures under Docker build;
- temperature under PostgreSQL maintenance;
- airflow with the cover closed;
- No regular SSD temperatures above 70C.

## 11. Health Checks Scope

Basic checks, for which a separate monitoring document is needed later:

```text
df -h
```

```text
docker system df
```

```text
smartctl -a /dev/nvme0
```

```text
nvme smart-log /dev/nvme0
```

```text
systemctl --failed
```

```text
journalctl -p warning..alert --since "7 days ago"
```

Key indicators:

```text
percentage_used
available_spare
media_errors
critical_warning
unsafe_shutdowns
temperature
free disk space
Docker cache size
Jenkins home size
Jenkins workspace size
PostgreSQL size
fresh backups
restore test status
```

Disturbing signs:

- `media_errors` greater than 0;
- `critical_warning` not 0;
- growing `unsafe_shutdowns`;
- rapidity `percentage_used`;
- SSD regularly above 70 C;
- free space less than 150 GB;
- Jenkins home/workspaces are growing rapidly;
- Docker cache is growing rapidly;
- backup jobs are falling;
- restore untested.

## 12. NVMe Metrics Collection

Recommended directory:

```text
/srv/health/nvme0
```

Recommended files:

```text
/srv/health/nvme0/smartctl-raw/YYYY-MM-DDTHH-MM-SS.txt
/srv/health/nvme0/nvme-smart-log-raw/YYYY-MM-DDTHH-MM-SS.txt
/srv/health/nvme0/metrics.csv
/srv/health/nvme0/metrics.jsonl
```

Frequency:

```text
raw snapshot: daily
manual review: define in monitoring document
extra snapshot: after major update, heavy build, import, power event
```

Minimum metrics:

```text
timestamp
temperature_c
available_spare_pct
percentage_used
tb_read_est
tb_written_est
power_cycles
power_on_hours
unsafe_shutdowns
media_errors
critical_warning
```

It is necessary to include in the backup:

```text
/srv/health/nvme0/metrics.csv
/srv/health/nvme0/metrics.jsonl
```

## 13. Practical Setup Order

### Step 1. BIOS/UEFI

Check power behavior, charge limit, thermal profile, Wake on LAN.

### Step 2. Fedora Headless

Turn off sleep, set up lid behavior, turn on SSH.

### Step 3. Network

Configure Ethernet, static IP/DHCP reservation, local DNS names.

### Step 4. Disk And Logs

Create `/srv`, Configure journal/Docker/Jenkins log limits.

### Step 5. Base Infrastructure

Raise the base stack:

```text
Caddy
Forgejo
Jenkins
PostgreSQL
restic/BorgBackup
```

### Step 6. Backups

Configure PostgreSQL dumps, Forgejo/Jenkins backups, restic repository, retention and restore test.

### Step 7. Load Check

Check:

- Jenkins build;
- Docker build;
- reboot;
- service autostart;
- Caddy routing;
- backup restore;
- disk growth after first builds.

## 14. Final Decision

Starter kit:

```text
Fedora + Docker Compose + Caddy + PostgreSQL + Forgejo + Jenkins + restic
```

Add later:

```text
Docker Registry
Uptime Kuma
Prometheus/Grafana/Loki
Plane
GitLab
```

The main conditions for reliable work:

- Unusual shutdowns must stop;
- The backup must go beyond the SSD;
- Recovery must be verified;
- Docker/Jenkins/logs must be cleaned;
- The SSD must have a free supply;
- Jenkins should remain minimal and controlled;
- The load of each pet project should be considered separately.
