# Plane Community Edition: Installation and deployment

## 1. Objective and outcome chart

This Instruction Deploys Plane Community Edition to Fedora Server `elitebook-server` The official Docker Compose installer.

Outline of the first phase:

```text
Working computer
  `-- http://192.168.100.220:3001
                       |
                       v
              Plane proxy container
                       |
       +---------------+----------------+
       |               |                |
       v               v                v
  Plane web/API   background workers   live service
       |
       +-- PostgreSQL
       +-- Valkey
       +-- RabbitMQ
       `-- MinIO
```

All Plane components of the first stage live in a separate Compose stack and do not use it `postgres-main`, bundled PostgreSQL GitLab or shared network `infrastructure`.

Installation catalog:

```text
/srv/plane/
  setup.sh
  plane-app/
    docker-compose.yaml
    plane.env
    backup/
```

Web port of the first stage:

```text
http://192.168.100.220:3001
```

Instructions prepared according to the official documentation relevant to the **September 29, 2026**.

> All commands are executed on the Fedora server via SSH. Each command is placed in a separate block so that it can be copied separately.

## 2. Decisions taken

### 2.1. Community Edition

Plane Community Edition is used:

- The source code is open under AGPL v3.0;
- Functionality corresponds to Free tier;
- updates are controlled by the owner of the instance;
- A paid Commercial Edition is not required for a home stand.

Official documentation is more actively offered by Commercial Edition with a free tariff, but Community Edition remains a separate supported option and is installed via the Commercial Edition `setup.sh` from GitHub Releases.

### 2.2. Self-contained stack staff

In the first stage, components created by the Plane installer are used:

- PostgreSQL;
- Valkey;
- RabbitMQ;
- MinIO;
- Plane web, API, workers, live and proxy.

It's heavier than a common database, but it makes it easier to install, upgrade and restore first `postgres-main` Do not perform without a separate reason and a separate migration plan.

### 2.3. Docker volumes

The official Community Compose uses named volumes for PostgreSQL, Valkey, RabbitMQ, uploads and proxy data `docker compose down -v` or `docker volume rm`.

backup `setup.sh` saves the data in a subdirectory `plane-app/backup/<timestamp>`; A copy only on the same SSD does not protect against disk failure.

### 2.4. Ports

Used are:

| Appointment | Host port | Container port | Application |
|---|---:|---:|---|
| Plane HTTP | `3001/tcp` | `80/tcp` | primary LAN access |
| Plane HTTPS | `3443/tcp` | `443/tcp` | reserve for built-in proxy; in the first stage is not used |

The official Community Compose publishes proxy in host mode and does not assign the publication to a specific LAN IP. Therefore, access is limited to the Fedora firewalld home LAN zone. Port forwarding on the router is not configured.

Later, Plane can be put behind a common Caddy and remove direct LAN access to the system `3001`.

### 2.5. Versions and updates

The official CE installer defines the latest stable release and creates the `plane.env` concretely `APP_RELEASE`. As of the date of update, the instructions are in use `v1.4.2`; do not replace it with a pseudonym `stable`. Do not run Upgrade automatically and do not perform arbitrary `docker compose pull`.

In the current installer there is an open error: if the request to the GitHub Releases API does not return the tag, the script continues to work with the blank `APP_RELEASE` lead out `invalid reference format`. For the reproducible first installation, the verified release is clearly recorded below `v1.4.2`.

Before the update:

1. read the changelog;
2. create a backup through `setup.sh`;
3. backup and `plane.env` from the laptop;
4. Perform Upgrade manually;
5. compare `variables-upgrade.env` current `plane.env`;
6. Check Entry, Projects, Work Items and MCP.

### 2.6. Resources

Plane consists of several containers. Don't set arbitrary rigid ones at the start `mem_limit`: Measure real consumption next to GitLab and SonarQube.

First practical regime:

- one user;
- several projects;
- without SMTP;
- without public access;
- without OpenSearch;
- without automatic AI agents plane;
- without external integrations.

## 3. Pre-installation checkpoint

### 3.1. Check the server

```bash
hostnamectl
```

```bash
timedatectl
```

```bash
free -h
```

```bash
df -h / /srv /var/lib/docker
```

```bash
nproc
```

### 3.2. Check out Docker

```bash
sudo systemctl is-active docker
```

```bash
sudo docker version
```

```bash
sudo docker compose version
```

```bash
sudo docker info --format '{{.DockerRootDir}}'
```

### 3.3. Check LAN IP and ports

```bash
ip -brief -4 address
```

```bash
sudo ss -lntp | grep -E ':(3001|3443)[[:space:]]'
```

The last command does not have to find listening processes. If it returns a string, first identify the owner of the port and choose another destination with a simultaneous update `Ports.md`.

### 3.4. Check out the firewalld

```bash
sudo systemctl is-active firewalld
```

```bash
sudo firewall-cmd --get-active-zones
```

```bash
sudo firewall-cmd --get-zone-of-interface=$(ip route show default | awk '/default/ {print $5; exit}')
```

Remember the active LAN zone. The examples below use the zone `home`; If the server shows another trusted LAN zone, substitute its name.

### 3.5. Check existing containers

```bash
sudo docker ps --format 'table {{.Names}}\t{{.Image}}\t{{.Ports}}'
```

```bash
sudo docker compose ls
```

Plane must not use the names, volumes, or project name of existing GitLab, Forgejo, Jenkins, SonarQube, and PostgreSQL stacks.

## 4. Prepare a catalogue

Create a separate catalogue:

```bash
sudo install -d -m 0750 -o root -g root /srv/plane
```

Go to root shell:

```bash
sudo -i
```

Go to the Plane catalog:

```bash
cd /srv/plane
```

All subsequent server commands up to `exit` They are made from this root shell.

## 5. Download the Official Community Installer

Download `setup.sh` From the latest stable GitHub release:

```bash
curl -fsSL -o setup.sh https://github.com/makeplane/plane/releases/latest/download/setup.sh
```

Check that the file is a shell script and is not empty:

```bash
file setup.sh
```

```bash
wc -l setup.sh
```

View the beginning of the downloaded script before launching:

```bash
sed -n '1,120p' setup.sh
```

Save checksum installed installer:

```bash
sha256sum setup.sh
```

Make the script executable:

```bash
chmod 0750 setup.sh
```

Current `setup.sh` Trying to re-learn the latest release `api.github.com`. Because of [Open error installer](https://github.com/makeplane/plane/issues/9745) A blank API response doesn't stop the parent script:

```bash
grep -nF 'APP_RELEASE=$(checkLatestRelease)' setup.sh
```

Save the original installer and fix the verified release `v1.4.2`:

```bash
sed -i.bak 's|APP_RELEASE=$(checkLatestRelease)|APP_RELEASE=v1.4.2|' setup.sh
```

Check the replacement:

```bash
grep -nF 'APP_RELEASE=v1.4.2' setup.sh
```

If the first check did not find a line, do not perform a blind replacement: the installer could be fixed in the new release `APP_RELEASE` and `checkLatestRelease`, Then re-check the script with the official release:

```bash
grep -nE 'APP_RELEASE|checkLatestRelease' setup.sh
```

## 6. Create a Compose configuration

Start the menu-driven installer:

```bash
./setup.sh
```

On the menu:

1. choose `1) Install (x86_64)`;
2. Make sure that the installer shows `selected release (v1.4.2)`, not empty brackets `()`;
3. wait `plane-app`;
4. If the installer offers to collect images locally, respond `N`: for `v1.4.2` AMD64 images are used;
5. After reappearing the menu, select `8) Exit`;
6. We don't have to run the services yet.

If the conclusion contains `Failed to check for the latest release`, `selected release ()`, `invalid reference format` or `Invalid arguments supplied`, Installation is not complete `Start`: to return to correction `setup.sh` above and re-select `Install`. Partially created `plane-app` manually do not delete - with repeated Install script synchronizes the configuration and saves its backup copies.

Check the created files:

```bash
find /srv/plane/plane-app -maxdepth 1 -type f -printf '%f\n'
```

Expected at least `docker-compose.yaml` and `plane.env`. The exact additional files depend on the release.

Check the final Compose before launch:

```bash
cd /srv/plane/plane-app
```

```bash
docker compose --env-file plane.env -f docker-compose.yaml config --quiet
```

## 7. Set up Plane

Open the environment file:

```bash
sudoedit /srv/plane/plane-app/plane.env
```

Find the existing keys and bring them to the following view:

```dotenv
APP_DOMAIN=192.168.100.220
APP_RELEASE=v1.4.2
LISTEN_HTTP_PORT=3001
LISTEN_HTTPS_PORT=3443
WEB_URL=http://192.168.100.220:3001
CORS_ALLOWED_ORIGINS=http://192.168.100.220:3001
DEBUG=0
```

This is a configuration snippet, not a shell command.

Do not replace the generated values of the following secrets with simple examples:

```text
SECRET_KEY
LIVE_SERVER_SECRET_KEY
POSTGRES_PASSWORD
RABBITMQ_PASSWORD
AWS_ACCESS_KEY_ID
AWS_SECRET_ACCESS_KEY
```

Restrict access to the configuration:

```bash
chmod 0600 /srv/plane/plane-app/plane.env
```

Check the absence of unfilled critical secrets without deriving their values:

```bash
grep -E '^(SECRET_KEY|LIVE_SERVER_SECRET_KEY|POSTGRES_PASSWORD|RABBITMQ_PASSWORD|AWS_ACCESS_KEY_ID|AWS_SECRET_ACCESS_KEY)=$' /srv/plane/plane-app/plane.env
```

The command doesn't have to pull anything.

Check the final Compose again:

```bash
docker compose --env-file plane.env -f docker-compose.yaml config --quiet
```

View the image list without displaying the environment:

```bash
docker compose --env-file plane.env -f docker-compose.yaml config --images
```

## 8. Limit network access

Open an HTTP port only in a trusted LAN area `home`:

```bash
firewall-cmd --permanent --zone=home --add-port=3001/tcp
```

Apply the rules:

```bash
firewall-cmd --reload
```

Check the rule:

```bash
firewall-cmd --zone=home --query-port=3001/tcp
```

port `3443` If the active LAN zone is called otherwise, do not create a new zone blindly `home` The actual name from the checkpoint.

## 9. Launch Plane

Back to the installer directory:

```bash
cd /srv/plane
```

Run the menu:

```bash
./setup.sh
```

Choose `2) Start`. The first run uploads multiple images and performs migrations, so it can take a few minutes.

Check the stack:

```bash
cd /srv/plane/plane-app
```

```bash
docker compose --env-file plane.env -f docker-compose.yaml ps -a
```

Check the migrator logs:

```bash
docker compose --env-file plane.env -f docker-compose.yaml logs --tail=200 migrator
```

Check the API logs:

```bash
docker compose --env-file plane.env -f docker-compose.yaml logs --tail=200 api
```

Check the publication of the port:

```bash
ss -lntp | grep -E ':3001[[:space:]]'
```

Check HTTP locally on the server:

```bash
curl -I http://127.0.0.1:3001
```

Verify HTTP via LAN IP:

```bash
curl -I http://192.168.100.220:3001
```

Get out of the root shell:

```bash
exit
```

## 10. Check from the workstation

On Windows, open PowerShell and check for TCP:

```powershell
Test-NetConnection 192.168.100.220 -Port 3001
```

Open in the browser:

```text
http://192.168.100.220:3001
```

Create your first account and workspace via web UI. Do not include public registration if you do not need it.

Minimum workspace structure:

```text
Workspace: Personal Development

Projects:
  NotifyMe
  Infrastructure
  Experiments

States:
  Backlog
  Ready for agent
  In progress
  In review
  Done
```

## 11. The next step is to connect Plane MCP

Installation and initial setup of Plane is completed. Creating a separate token, defining workspace slug, validating the API, and connecting MCP to Codex are described in [Plane-MCP.md](Plane-MCP.md). These actions are not mandatory for the start-up and normal operation of Plane.

## 12. Daily operations

### 12.1. See the condition

```bash
sudo -i
```

```bash
cd /srv/plane/plane-app
```

```bash
docker compose --env-file plane.env -f docker-compose.yaml ps
```

### 12.2. View logs through installer

```bash
cd /srv/plane
```

```bash
./setup.sh
```

Choose `6) View Logs` You can log out of the follow mode through `Ctrl+C`.

### 12.3. Restart the entire stack

```bash
cd /srv/plane
```

```bash
./setup.sh
```

Choose `4) Restart`.

### 12.4. Stop the whole stack

```bash
cd /srv/plane
```

```bash
./setup.sh
```

Choose `3) Stop`.

## 13. Backup

### 13.1. Create an application backup

Go to installer directory:

```bash
sudo -i
```

```bash
cd /srv/plane
```

Run the menu:

```bash
./setup.sh
```

Choose `7) Backup Data`. Backup includes PostgreSQL, Valkey/RabbitMQ data depending on the current release and uploads.

Find the latest backup:

```bash
find /srv/plane/plane-app/backup -mindepth 1 -maxdepth 2 -type f -printf '%TY-%Tm-%Td %TH:%TM %p\n' | sort
```

Check the dimensions:

```bash
du -sh /srv/plane/plane-app/backup/*
```

Copy separately `plane.env` It's a secure backup. Don't add it to Git.

### 13.2. Minimum policy

For a personal stand, it is enough:

- backup before each update;
- periodic backup when accumulating important tasks;
- a copy of the last backup outside the SSD laptop;
- photocopy `plane.env`;
- One recovery test after stabilization of the installation.

## 14. Update

Do not update Plane just because a new version is available, manually update after viewing the Community Changelog or if you have the right fix.

Before updating, create a backup for the previous section.

Download the new installer:

```bash
sudo -i
```

```bash
cd /srv/plane
```

```bash
curl -fsSL -o setup.sh.new https://github.com/makeplane/plane/releases/latest/download/setup.sh
```

Check the start of the new installer:

```bash
sed -n '1,120p' setup.sh.new
```

Replace installer after checking:

```bash
mv setup.sh.new setup.sh
```

Restore executable bit:

```bash
chmod 0750 setup.sh
```

Run the menu:

```bash
./setup.sh
```

Choose `5) Upgrade`. After completion, compare `variables-upgrade.env` on `plane.env`, Move the new mandatory variables and then start the stack.

## 15. Diagnostics

### 15.1. Containers don't start

```bash
sudo -i
```

```bash
cd /srv/plane/plane-app
```

```bash
docker compose --env-file plane.env -f docker-compose.yaml ps -a
```

```bash
docker compose --env-file plane.env -f docker-compose.yaml logs --tail=300
```

Look for the first migrator, PostgreSQL, RabbitMQ, or MinIO error, not just the subsequent dependent services error.

### 15.2. Web UI opens with incorrect redirects

Check the values without inferring secrets:

```bash
grep -E '^(APP_DOMAIN|LISTEN_HTTP_PORT|LISTEN_HTTPS_PORT|WEB_URL|CORS_ALLOWED_ORIGINS|DEBUG)=' plane.env
```

After the change `plane.env` Perform Restart through `setup.sh`.

### 15.3. Installer gets an empty release

Typical conclusion:

```text
Failed to check for the latest release. Exiting...
selected release ()
invalid reference format
Invalid arguments supplied
```

This does not mean a lack of support `x86_64`: the installer did not receive the tag release, but because of its error continued to run with an empty `APP_RELEASE`. Do not run a partially created stack `/srv/plane`, apply fixation `v1.4.2` from section 5 and re-select `Install`.

### 15.4. Port is busy

```bash
sudo ss -lntp | grep -E ':(3001|3443)[[:space:]]'
```

```bash
sudo docker ps --format 'table {{.Names}}\t{{.Ports}}'
```

Do not change the port in one place at the same time `LISTEN_HTTP_PORT`, `WEB_URL`, `CORS_ALLOWED_ORIGINS`, firewall and `Ports.md`.

### 15.5. MCP is not connected

First, check your regular web/API access to Plane, then go to [Plane-MCP.md](Plane-MCP.md). MCP runs on a workstation and is not the main Plane stack container.

## 16. What is considered a completed installation

- `http://192.168.100.220:3001` Opens from the workstation;
- created a workspace and test project;
- You can create a work item and change its state;
- After reboot, the containers return to working condition;
- Firewalld opens `3001` Only in a trusted LAN area;
- The first backup was created;
- `plane.env` Saved outside Git.

## 17. Sources

- [Plane Community Edition: Docker Compose](https://developers.plane.so/self-hosting/methods/docker-compose)
- [Plane editions](https://developers.plane.so/self-hosting/editions-and-versions)
- [Plane self-hosted architecture](https://developers.plane.so/self-hosting/plane-architecture)
- [Environment variables](https://developers.plane.so/self-hosting/govern/environment-variables)
- [Community CLI](https://developers.plane.so/self-hosting/manage/prime-cli)
- [Backup and restore](https://developers.plane.so/self-hosting/manage/backup-restore)
- [Upgrade Plane](https://developers.plane.so/self-hosting/manage/upgrade-plane)
- [Plane release v1.4.2](https://github.com/makeplane/plane/releases/tag/v1.4.2)
- [Installer bug: empty release and `invalid reference format`](https://github.com/makeplane/plane/issues/9745)
