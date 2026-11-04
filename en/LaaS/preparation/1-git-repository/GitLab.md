# GitLab CE: Installation and initial setup

> PowerShell/Bash blocks below are also saved in the `scripts-GitLab` folder beside this document, linked before each block. These are individual instruction steps, not a single installer: follow the order, conditions, user account and working directory, and replace values as directed. To preserve variables between steps, run PowerShell files with `. 'full\path\file.ps1'` and Bash files with `source '/full/path/file.sh'` in the same session of the appropriate shell. Commands such as `exit`, SSH connections and entering WSL retain their original behavior; run subsequent steps in the shell specified in the text. Configuration, command output and other blocks are not scripts. Archived documents remain archived.

## 1. Objective and outcome chart

Deploy self-managed GitLab Community Edition on a Fedora server in Docker Compose and use it as the primary Git hosting for home projects.

After execution of the instructions shall work:

```text
Working computer
  |-- Web: http://192.168.100.220:8929
  `-- Git over SSH: ssh://git@192.168.100.220:2424/OWNER/REPOSITORY.git

Fedora server: 192.168.100.220
  `-- Docker container: gitlab
      |-- GitLab Rails, Workhorse, NGINX and Gitaly
      |-- embedded PostgreSQL
      `-- embedded Redis
```

GitLab Runner is intentionally not included in this manual. It will be installed and registered separately at the stage `preparation/2-cicd`.

Also not yet configured:

- Container Registry;
- Pages;
- SMTP and mailing;
- Caddy, DNS name and HTTPS;
- public access from the Internet;
- Migration and removal of Forgejo;
- Jenkins Pipeline migration.

Until the GitLab check is completed, existing Forgejo and Jenkins cannot be removed.

## 2. Decisions taken

### 2.1. GitLab CE, not EE

The official image of the Community Edition is used:

```text
gitlab/gitlab-ce:19.4.1-ce.0
```

Tag is fixed on a specific version. Do not use `latest`: with him the usual `docker compose pull` It can skip through several versions, while GitLab requires you to comply with the upgrade path and mandatory intermediate versions.

`19.4.1-ce.0` — current patch release as of the date of preparation of the document, `2026-09-27`. Before the actual installation, check if a newer patch for the branch has come out `19.4`. If you're out, replace only the patch number after viewing the release notes. Do not switch to another minor/major branch without checking upgrade notes.

### 2.2. Built-in PostgreSQL and Redis

The first stage uses PostgreSQL and Redis, which are part of the omnibus image of GitLab `postgres-main`.

It's conscious:

- Configuration closer to the documented single-node version of GitLab;
- Component versions are updated in conjunction with GitLab;
- Backup/restore and upgrade is easier;
- There are fewer manual links between home infrastructure services.

The downside is that PostgreSQL GitLab cannot be used independently by other applications, which is normal isolation for this server.

### 2.3. Docker Compose and Permanent Directories

Bind mounts are used:

```text
/srv/gitlab/compose.yaml
/srv/gitlab/.env
/srv/gitlab/config  -> /etc/gitlab
/srv/gitlab/logs    -> /var/log/gitlab
/srv/gitlab/data    -> /var/opt/gitlab
```

V `/srv/gitlab/data` There are repositories, embedded databases, uploads, artifacts, and backup archives created by GitLab `/srv/gitlab/config` Configuration, SSH host keys and critical `gitlab-secrets.json`.

### 2.4. Ports of the first phase

Free ports are used from the official example of GitLab for non-standard ports:

| Appointment | Host | Container | Area of access |
|---|---:|---:|---|
| GitLab Web | `192.168.100.220:8929/tcp` | `8929/tcp` | LAN |
| GitLab SSH | `192.168.100.220:2424/tcp` | `22/tcp` | LAN |

Before deployment, add these assignments to the [port](../../Ports.md). After switching to Caddy, the web port can be closed in the LAN firewall, but the SSH port will remain separate.

### 2.5. Resources

GitLab is noticeably heavier than Forgejo— `8 vCPU`; For memory-constrained environments, GitLab specifies a minimum `8 GB RAM`.

In the first stage, do not ask hard `mem_limit`: too low a limit can lead to OOM during an initial configuration, backup, or upgrade, first measuring the actual consumption on that server:

Script file: [GitLab.block-001.sh](scripts-GitLab/GitLab.block-001.sh).

```bash
sudo docker stats gitlab
```

Script file: [GitLab.block-002.sh](scripts-GitLab/GitLab.block-002.sh).

```bash
free -h
```

Runner will later have its own resource constraints; the resources of its build containers should not be confused with the GitLab server limits.

## 3. Pre-installation checkpoint

### 3.1. Check the server

Script file: [GitLab.block-003.sh](scripts-GitLab/GitLab.block-003.sh).

```bash
date --iso-8601=seconds
```

Script file: [GitLab.block-004.sh](scripts-GitLab/GitLab.block-004.sh).

```bash
timedatectl status
```

Script file: [GitLab.block-005.sh](scripts-GitLab/GitLab.block-005.sh).

```bash
free -h
```

Script file: [GitLab.block-006.sh](scripts-GitLab/GitLab.block-006.sh).

```bash
df -h / /srv
```

Script file: [GitLab.block-007.sh](scripts-GitLab/GitLab.block-007.sh).

```bash
nproc
```

Expected:

- the correct time and time zone;
- plenty of free space `/srv`;
- minimum `8 GB RAM`, more is practically desirable;
- The LAN of the IP server is fixed as `192.168.100.220`.

Git repositories, artifacts, and backups grow over time. Don't start migrating working repositories if there's no margin on the disk for at least current data, full backup, and temporary update files.

### 3.2. Check IP and Free Ports

Script file: [GitLab.block-008.sh](scripts-GitLab/GitLab.block-008.sh).

```bash
ip -brief -4 address
```

Script file: [GitLab.block-009.sh](scripts-GitLab/GitLab.block-009.sh).

```bash
sudo ss -lntp | grep -E ':(8929|2424)[[:space:]]' || true
```

The first command should show `192.168.100.220` The second one doesn't have to output listening processes.

Don't use `127.0.0.1`, Docker IP or a temporary VPN address to `external_url`: The URL is saved in clone links, redirects, and GitLab settings.

### 3.3. Check out Docker

Instructions must be followed [Docker](../0-server-initial/Docker.md).

Script file: [GitLab.block-010.sh](scripts-GitLab/GitLab.block-010.sh).

```bash
sudo systemctl is-active docker
```

Script file: [GitLab.block-011.sh](scripts-GitLab/GitLab.block-011.sh).

```bash
sudo docker version
```

Script file: [GitLab.block-012.sh](scripts-GitLab/GitLab.block-012.sh).

```bash
sudo docker compose version
```

Script file: [GitLab.block-013.sh](scripts-GitLab/GitLab.block-013.sh).

```bash
sudo docker info --format '{{.DockerRootDir}}'
```

Expected active Docker daemon and available command `docker compose` No hyphen.

### 3.4. Check the infrastructure network

Script file: [GitLab.block-014.sh](scripts-GitLab/GitLab.block-014.sh).

```bash
sudo docker network inspect infrastructure >/dev/null && echo infrastructure-network-ok
```

Script file: [GitLab.block-015.sh](scripts-GitLab/GitLab.block-015.sh).

```bash
sudo docker network inspect infrastructure --format '{{.Internal}}'
```

Expected:

```text
infrastructure-network-ok
true
```

GitLab connects to the network `infrastructure`, So that the future Runner and other trusted infrastructure containers can address it by name `gitlab`. Built-in PostgreSQL and Redis remain processes within the GitLab container and are not published separately to this network.

`Internal: true` conformation `Postgres-main.md`: via this network, containers communicate with each other, but it does not provide a normal route to external networks. For outbound connections and publication Web/SSH GitLab additionally connects to its own conventional bridge network `gitlab-lan`, defined in Compose below `infrastructure` You don't have to.

Not to be confused with `external: true` Compose: this parameter means that the network already exists and its life cycle is managed separately from this Compose project. It says nothing about Internet access: [compose](https://docs.docker.com/reference/compose-file/networks/).

If the network isn't there yet:

Script file: [GitLab.block-016.sh](scripts-GitLab/GitLab.block-016.sh).

```bash
sudo docker network create --driver bridge --internal infrastructure
```

## 4. Create catalogues

Script file: [GitLab.block-017.sh](scripts-GitLab/GitLab.block-017.sh).

```bash
sudo install -d -m 0750 -o root -g root /srv/gitlab
```

Script file: [GitLab.block-018.sh](scripts-GitLab/GitLab.block-018.sh).

```bash
sudo install -d -m 0750 -o root -g root /srv/gitlab/config
```

Script file: [GitLab.block-019.sh](scripts-GitLab/GitLab.block-019.sh).

```bash
sudo install -d -m 0750 -o root -g root /srv/gitlab/logs
```

Script file: [GitLab.block-020.sh](scripts-GitLab/GitLab.block-020.sh).

```bash
sudo install -d -m 0750 -o root -g root /srv/gitlab/data
```

Script file: [GitLab.block-021.sh](scripts-GitLab/GitLab.block-021.sh).

```bash
sudo install -d -m 0700 -o root -g root /srv/gitlab/config-backups
```

Don't assign these directories arbitrary UIDs manually. The GitLab container itself will create the desired structure and owners inside the bind mounts `:Z` Compose will install correct SELinux labels on Fedora.

## 5. Create local parameters

Open the file:

Script file: [GitLab.block-022.sh](scripts-GitLab/GitLab.block-022.sh).

```bash
sudoedit /srv/gitlab/.env
```

Contents:

```dotenv
GITLAB_IMAGE=gitlab/gitlab-ce:19.4.1-ce.0
GITLAB_HOST=192.168.100.220
GITLAB_HTTP_PORT=8929
GITLAB_SSH_PORT=2424
TZ=Asia/Tbilisi
```

Protect the file:

Script file: [GitLab.block-023.sh](scripts-GitLab/GitLab.block-023.sh).

```bash
sudo chown root:root /srv/gitlab/.env
```

Script file: [GitLab.block-024.sh](scripts-GitLab/GitLab.block-024.sh).

```bash
sudo chmod 600 /srv/gitlab/.env
```

Passwords in `.env` The Initial Root Password is intentionally not explicitly stated: GitLab will generate it itself.

## 6. Create a Docker Compose configuration

Open the file:

Script file: [GitLab.block-025.sh](scripts-GitLab/GitLab.block-025.sh).

```bash
sudoedit /srv/gitlab/compose.yaml
```

Contents:

```yaml
services:
  gitlab:
    image: ${GITLAB_IMAGE}
    container_name: gitlab
    hostname: gitlab
    restart: unless-stopped
    environment:
      TZ: ${TZ}
      GITLAB_OMNIBUS_CONFIG: |
        external_url 'http://${GITLAB_HOST}:${GITLAB_HTTP_PORT}'
        gitlab_rails['gitlab_shell_ssh_port'] = ${GITLAB_SSH_PORT}
        gitlab_rails['gitlab_signup_enabled'] = false
        letsencrypt['enable'] = false
    ports:
      - "${GITLAB_HOST}:${GITLAB_HTTP_PORT}:${GITLAB_HTTP_PORT}"
      - "${GITLAB_HOST}:${GITLAB_SSH_PORT}:22"
    volumes:
      - ./config:/etc/gitlab:Z
      - ./logs:/var/log/gitlab:Z
      - ./data:/var/opt/gitlab:Z
    shm_size: 256m
    networks:
      gitlab-lan:
      infrastructure:
        aliases:
          - gitlab

networks:
  gitlab-lan:
    driver: bridge
  infrastructure:
    external: true
    name: infrastructure
```

It's intentionally not:

- Runner and Docker socket;
- external PostgreSQL;
- PostgreSQL or Redis publications;
- port `443`, until HTTPS is configured;
- Container Registry;
- root password or access tokens.

Protect the configuration:

Script file: [GitLab.block-026.sh](scripts-GitLab/GitLab.block-026.sh).

```bash
sudo chown root:root /srv/gitlab/compose.yaml
```

Script file: [GitLab.block-027.sh](scripts-GitLab/GitLab.block-027.sh).

```bash
sudo chmod 600 /srv/gitlab/compose.yaml
```

### 6.1. Check out Compose

Script file: [GitLab.block-028.sh](scripts-GitLab/GitLab.block-028.sh).

```bash
cd /srv/gitlab
```

Script file: [GitLab.block-029.sh](scripts-GitLab/GitLab.block-029.sh).

```bash
sudo docker compose config --quiet
```

Script file: [GitLab.block-030.sh](scripts-GitLab/GitLab.block-030.sh).

```bash
sudo docker compose config --images
```

Expected image:

```text
gitlab/gitlab-ce:19.4.1-ce.0
```

Check the final port bindings without displaying the entire configuration:

Script file: [GitLab.block-031.sh](scripts-GitLab/GitLab.block-031.sh).

```bash
sudo docker compose config --format json | grep -o '192.168.100.220:[0-9]*:[0-9]*' || true
```

If the Docker Compose version outputs JSON differently, it is quite successful `config --quiet` hand-checking `compose.yaml`.

## 7. Launch GitLab

### 7.1. Download the image

The image is large; loading can take a noticeable time.

Script file: [GitLab.block-032.sh](scripts-GitLab/GitLab.block-032.sh).

```bash
cd /srv/gitlab
```

Script file: [GitLab.block-033.sh](scripts-GitLab/GitLab.block-033.sh).

```bash
sudo docker compose pull gitlab
```

### 7.2. Launch the container

Script file: [GitLab.block-034.sh](scripts-GitLab/GitLab.block-034.sh).

```bash
sudo docker compose up -d gitlab
```

Script file: [GitLab.block-035.sh](scripts-GitLab/GitLab.block-035.sh).

```bash
sudo docker compose ps
```

The first run is significantly longer than usual: GitLab creates configuration, keys, databases and performs migrations.

Observe the launch:

Script file: [GitLab.block-036.sh](scripts-GitLab/GitLab.block-036.sh).

```bash
sudo docker compose logs -f gitlab
```

Exit the log viewing: `Ctrl+C`. It doesn't stop the container.

Do not restart the container cyclically while the original `gitlab-ctl reconfigure`.

### 7.3. Check internal services

When the start is complete:

Script file: [GitLab.block-037.sh](scripts-GitLab/GitLab.block-037.sh).

```bash
sudo docker compose exec gitlab gitlab-ctl status
```

Script file: [GitLab.block-038.sh](scripts-GitLab/GitLab.block-038.sh).

```bash
sudo docker compose exec gitlab gitlab-rake gitlab:env:info
```

Script file: [GitLab.block-039.sh](scripts-GitLab/GitLab.block-039.sh).

```bash
sudo docker compose exec gitlab gitlab-rake gitlab:check SANITIZE=true
```

`gitlab:check` can display informational warnings, but must not report a broken database, Redis, Gitaly, or unavailable repositories.

### 7.4. Check HTTP on the server

Script file: [GitLab.block-040.sh](scripts-GitLab/GitLab.block-040.sh).

```bash
curl --fail --show-error --location --output /dev/null \
  --write-out 'HTTP %{http_code}\n' \
  http://192.168.100.220:8929/users/sign_in
```

Script file: [GitLab.block-041.sh](scripts-GitLab/GitLab.block-041.sh).

```bash

curl --fail --show-error http://192.168.100.220:8929/health_check
```

Expected `HTTP 200` response `GitLab OK`.

If GitLab is still running, wait and see:

Script file: [GitLab.block-042.sh](scripts-GitLab/GitLab.block-042.sh).

```bash
sudo docker compose logs --tail=200 gitlab
```

Script file: [GitLab.block-043.sh](scripts-GitLab/GitLab.block-043.sh).

```bash
sudo docker compose exec gitlab gitlab-ctl status
```

## 8. Open access only from the LAN

Identify the active firewalld zone:

Script file: [GitLab.block-044.sh](scripts-GitLab/GitLab.block-044.sh).

```bash
sudo firewall-cmd --get-active-zones
```

The current server configuration is expected `FedoraWorkstation`. Check it before use, and then open the ports:

Script file: [GitLab.block-045.sh](scripts-GitLab/GitLab.block-045.sh).

```bash
sudo firewall-cmd --permanent --zone=FedoraWorkstation --add-port=8929/tcp
```

Script file: [GitLab.block-046.sh](scripts-GitLab/GitLab.block-046.sh).

```bash
sudo firewall-cmd --permanent --zone=FedoraWorkstation --add-port=2424/tcp
```

Script file: [GitLab.block-047.sh](scripts-GitLab/GitLab.block-047.sh).

```bash
sudo firewall-cmd --reload
```

Script file: [GitLab.block-048.sh](scripts-GitLab/GitLab.block-048.sh).

```bash
sudo firewall-cmd --zone=FedoraWorkstation --list-ports
```

If the LAN interface belongs to another zone, replace `FedoraWorkstation` Do not open these ports on the router or configure port forwarding from the Internet.

From a working Windows computer:

Script file: [GitLab.block-049.ps1](scripts-GitLab/GitLab.block-049.ps1).

```powershell
Test-NetConnection 192.168.100.220 -Port 8929
```

Script file: [GitLab.block-050.ps1](scripts-GitLab/GitLab.block-050.ps1).

```powershell
Test-NetConnection 192.168.100.220 -Port 2424
```

Both checks must return:

```text
TcpTestSucceeded : True
```

## 9. Perform the initial setup

### 9.1. Get an initial root password

On the server:

Script file: [GitLab.block-051.sh](scripts-GitLab/GitLab.block-051.sh).

```bash
sudo docker compose -f /srv/gitlab/compose.yaml exec gitlab \
  grep '^Password:' /etc/gitlab/initial_root_password
```

Open:

```text
http://192.168.100.220:8929
```

Enter:

```text
Username: root
Password: superiority
```

The file with the initial password is automatically deleted after about 24 hours `root` And save the password to the password manager. Don't add it to this repository, `.env`, shell history or notes next to Compose.

### 9.2. Closure of independent registration

Registration has already been disabled by Compose, additionally check in the UI:

```text
Admin -> Settings -> General -> Sign-up restrictions
```

`Sign-up enabled` It has to be off.

### 9.3. Set up secure defaults

Check:

```text
Admin -> Settings -> General -> Visibility and access controls
```

For a home server, it is recommended to:

- `Default project visibility`: Private;
- `Default group visibility`: Private;
- `Restricted visibility levels`: if desired by Public;
- Do not allow anonymous access.

Create a separate everyday user with administrator rights, check the login under it, and then do not use it `root` Enable 2FA at least for administrative accounts.

As long as SMTP is not configured, password recovery and email notifications will not work, so recovery codes 2FA should be saved outside the laptop server.

## 10. Add the SSH key of the working computer

### 10.1. Create a separate key

In PowerShell on your work computer:

Script file: [GitLab.block-052.ps1](scripts-GitLab/GitLab.block-052.ps1).

```powershell
ssh-keygen -t ed25519 -C "gitlab-home" -f "$HOME\.ssh\id_ed25519_gitlab_home"
```

Enter passphrase and save it to the password manager.

Show the public part:

Script file: [GitLab.block-053.ps1](scripts-GitLab/GitLab.block-053.ps1).

```powershell
Get-Content "$HOME\.ssh\id_ed25519_gitlab_home.pub"
```

In GitLab, open:

```text
Avatar -> Edit profile -> Access -> SSH keys -> Add new key
```

Insert only the contents of the file `.pub`.

### 10.2. Set up key selection

Add in `%USERPROFILE%\.ssh\config`:

```sshconfig
Match host 192.168.100.220 user git
    IdentityFile ~/.ssh/id_ed25519_gitlab_home
    IdentitiesOnly yes

Match all
```

User Conditions Important: Administrative Connection `engineer@192.168.100.220:22` You should not use the GitLab key.

### 10.3. Check SSH

Script file: [GitLab.block-054.ps1](scripts-GitLab/GitLab.block-054.ps1).

```powershell
ssh -T -p 2424 git@192.168.100.220
```

When you first connect, check the fingerprint, then confirm the addition of the host key. Successful response says hello GitLab; shell is not provided.

## 11. Perform a smoke test repository

Create an empty private project in GitLab, for example `gitlab-smoke-test`, without README and templates.

At PowerShell:

Script file: [GitLab.block-055.ps1](scripts-GitLab/GitLab.block-055.ps1).

```powershell
$smokePath = Join-Path $env:TEMP 'gitlab-smoke-test'
```

Script file: [GitLab.block-056.ps1](scripts-GitLab/GitLab.block-056.ps1).

```powershell
New-Item -ItemType Directory -Path $smokePath
```

Script file: [GitLab.block-057.ps1](scripts-GitLab/GitLab.block-057.ps1).

```powershell
Set-Location $smokePath
```

Script file: [GitLab.block-058.ps1](scripts-GitLab/GitLab.block-058.ps1).

```powershell
git init -b main
```

Script file: [GitLab.block-059.ps1](scripts-GitLab/GitLab.block-059.ps1).

```powershell
Set-Content -Path README.md -Value '# GitLab smoke test'
```

Script file: [GitLab.block-060.ps1](scripts-GitLab/GitLab.block-060.ps1).

```powershell
git add README.md
```

Script file: [GitLab.block-061.ps1](scripts-GitLab/GitLab.block-061.ps1).

```powershell
git commit -m "Initial smoke test"
```

Script file: [GitLab.block-062.ps1](scripts-GitLab/GitLab.block-062.ps1).

```powershell
git remote add origin ssh://git@192.168.100.220:2424/OWNER/gitlab-smoke-test.git
```

Script file: [GitLab.block-063.ps1](scripts-GitLab/GitLab.block-063.ps1).

```powershell
git push -u origin main
```

Replace `OWNER` Remove the local directory and check the reverse cloning to the new directory:

Script file: [GitLab.block-064.ps1](scripts-GitLab/GitLab.block-064.ps1).

```powershell
Set-Location $env:TEMP
```

Script file: [GitLab.block-065.ps1](scripts-GitLab/GitLab.block-065.ps1).

```powershell
Remove-Item -Recurse -Force $smokePath
```

Script file: [GitLab.block-066.ps1](scripts-GitLab/GitLab.block-066.ps1).

```powershell
git clone ssh://git@192.168.100.220:2424/OWNER/gitlab-smoke-test.git gitlab-smoke-test-clone
```

Script file: [GitLab.block-067.ps1](scripts-GitLab/GitLab.block-067.ps1).

```powershell
Get-Content (Join-Path $env:TEMP 'gitlab-smoke-test-clone\README.md')
```

It is not necessary to remove the test project: later it can be used for the first pipeline after installing Runner.

## 12. Perform the first backup

GitLab application backup and backup configurations are different parts. You need both.

### 12.1. Create an application backup

Script file: [GitLab.block-068.sh](scripts-GitLab/GitLab.block-068.sh).

```bash
sudo docker exec -t gitlab gitlab-backup create
```

Script file: [GitLab.block-069.sh](scripts-GitLab/GitLab.block-069.sh).

```bash
sudo find /srv/gitlab/data/backups -maxdepth 1 -type f -printf '%TY-%Tm-%Td %TH:%TM %s %p\n'
```

The archive contains databases, repositories and uploaded GitLab data, but does not replace backup configurations and secrets.

### 12.2. Create backup configurations and secrets

Script file: [GitLab.block-070.sh](scripts-GitLab/GitLab.block-070.sh).

```bash
sudo tar --xattrs --selinux \
  -C /srv/gitlab \
  -czf "/srv/gitlab/config-backups/gitlab-config-$(date +%F-%H%M%S).tar.gz" \
  config compose.yaml .env
```

Script file: [GitLab.block-071.sh](scripts-GitLab/GitLab.block-071.sh).

```bash

sudo find /srv/gitlab/config-backups -maxdepth 1 -type f -printf '%TY-%Tm-%Td %TH:%TM %s %p\n'
```

In the archives is `gitlab-secrets.json`. Keep it as a secret: without it, 2FA, CI/CD variables and other encrypted data may not be readable after recovery.

### 12.3. Copy the backup beyond the laptop

Backup on the same drive protects against an unsuccessful update, but not from a laptop breakage or theft. Copy both archives to a different physical medium or to an encrypted external storage:

```text
/srv/gitlab/data/backups/*_gitlab_backup.tar
/srv/gitlab/config-backups/gitlab-config-*.tar.gz
```

Write next to the exact Docker tag with which the backup was created. Restore GitLab requires the same version and the same edition`CE`).

Do not consider the backup verified until at least once the test restore is performed on a separate temporary installation.

## 13. Check auto-start

After the agreed reboot of the server:

Script file: [GitLab.block-072.sh](scripts-GitLab/GitLab.block-072.sh).

```bash
sudo reboot
```

Reconnect and check:

Script file: [GitLab.block-073.sh](scripts-GitLab/GitLab.block-073.sh).

```bash
sudo systemctl is-active docker
```

Script file: [GitLab.block-074.sh](scripts-GitLab/GitLab.block-074.sh).

```bash
cd /srv/gitlab && sudo docker compose ps
```

Script file: [GitLab.block-075.sh](scripts-GitLab/GitLab.block-075.sh).

```bash
sudo docker compose exec gitlab gitlab-ctl status
```

Script file: [GitLab.block-076.sh](scripts-GitLab/GitLab.block-076.sh).

```bash
curl --fail --show-error http://192.168.100.220:8929/health_check
```

Then check the web entry and `git fetch` from a working computer.

## 14. Everyday diagnostics

Condition of the container:

Script file: [GitLab.block-077.sh](scripts-GitLab/GitLab.block-077.sh).

```bash
cd /srv/gitlab
```

Script file: [GitLab.block-078.sh](scripts-GitLab/GitLab.block-078.sh).

```bash
sudo docker compose ps
```

Script file: [GitLab.block-079.sh](scripts-GitLab/GitLab.block-079.sh).

```bash
sudo docker compose logs --tail=200 gitlab
```

Status of GitLab processes:

Script file: [GitLab.block-080.sh](scripts-GitLab/GitLab.block-080.sh).

```bash
sudo docker compose exec gitlab gitlab-ctl status
```

Version:

Script file: [GitLab.block-081.sh](scripts-GitLab/GitLab.block-081.sh).

```bash
sudo docker compose exec gitlab gitlab-rake gitlab:env:info
```

Check of the application:

Script file: [GitLab.block-082.sh](scripts-GitLab/GitLab.block-082.sh).

```bash
sudo docker compose exec gitlab gitlab-rake gitlab:check SANITIZE=true
```

Load and seat:

Script file: [GitLab.block-083.sh](scripts-GitLab/GitLab.block-083.sh).

```bash
sudo docker stats --no-stream gitlab
```

Script file: [GitLab.block-084.sh](scripts-GitLab/GitLab.block-084.sh).

```bash
sudo du -sh /srv/gitlab/config /srv/gitlab/logs /srv/gitlab/data
```

Script file: [GitLab.block-085.sh](scripts-GitLab/GitLab.block-085.sh).

```bash
df -h /srv
```

Restart only GitLab:

Script file: [GitLab.block-086.sh](scripts-GitLab/GitLab.block-086.sh).

```bash
cd /srv/gitlab
```

Script file: [GitLab.block-087.sh](scripts-GitLab/GitLab.block-087.sh).

```bash
sudo docker compose restart gitlab
```

Do not `docker compose down -v` leave out `/srv/gitlab/config` or `/srv/gitlab/data`, unless there is a verified backup and a clear intention to destroy the installation.

## 15. GitLab Update

GitLab releases versions often, but the update should not be reduced to replacing the tag with a new one `latest`.

Before the update:

1. Identify the current and target version.
2. Check the official Upgrade Path tool and required upgrade stops.
3. Read upgrade notes for each intermediate version.
4. Select the latest patch release of the required minor branch.
5. Create application backup and config backup.
6. Make sure that the previous backup is copied from the laptop.

Current version:

Script file: [GitLab.block-088.sh](scripts-GitLab/GitLab.block-088.sh).

```bash
sudo docker compose -f /srv/gitlab/compose.yaml exec gitlab \
  gitlab-rake gitlab:env:info
```

After selecting the acceptable next version, change `GITLAB_IMAGE` into `/srv/gitlab/.env`, then:

Script file: [GitLab.block-089.sh](scripts-GitLab/GitLab.block-089.sh).

```bash
cd /srv/gitlab
```

Script file: [GitLab.block-090.sh](scripts-GitLab/GitLab.block-090.sh).

```bash
sudo docker compose config --quiet
```

Script file: [GitLab.block-091.sh](scripts-GitLab/GitLab.block-091.sh).

```bash
sudo docker compose pull gitlab
```

Script file: [GitLab.block-092.sh](scripts-GitLab/GitLab.block-092.sh).

```bash
sudo docker compose up -d gitlab
```

Script file: [GitLab.block-093.sh](scripts-GitLab/GitLab.block-093.sh).

```bash
sudo docker compose logs -f gitlab
```

After launch:

Script file: [GitLab.block-094.sh](scripts-GitLab/GitLab.block-094.sh).

```bash
sudo docker compose exec gitlab gitlab-rake gitlab:check SANITIZE=true
```

Script file: [GitLab.block-095.sh](scripts-GitLab/GitLab.block-095.sh).

```bash
sudo docker compose exec gitlab gitlab-rake gitlab:background_migrations:status
```

Script file: [GitLab.block-096.sh](scripts-GitLab/GitLab.block-096.sh).

```bash
curl --fail --show-error http://192.168.100.220:8929/health_check
```

Before the next required stop wait for the completion of background migrations. If the update did not pass, do not try to randomly change the versions: save logs and follow the documented rollback/restore procedure for the exact version.

## 16. Further steps

After the stable operation of GitLab:

1. Update `preparation/2-cicd`: Deploy a separate GitLab Runner and register it at the instance/group/project level.
2. Create a minimum `.gitlab-ci.yml` and check the pipeline at the smoke-test project.
3. Plan the migration of the desired repositories from Forgejo, saving history, branches and tags.
4. Transfer Jenkins pipelines one by one; Jenkins leave as reference and rollback options until an equivalent GitLab pipeline is tested.
5. Configure Caddy, local DNS name and HTTPS with separate instructions.
6. Only after the migration and backup will Forgejo/Jenkins be decommissioned and their ports vacated.

Runner should not be added to `/srv/gitlab/compose.yaml`: A separate Compose project simplifies updates, resource limitations, and CI execution layer diagnostics.

## 17. What to send after completion

Secrets and complete Compose output are not sent:

```text
1. Conclusion: sudo docker compose -f /srv/gitlab/compose.yaml ps
2. Conclusion: sudo docker compose -f /srv/gitlab/compose.yaml exec gitlab gitlab-ctl status
3. Conclusion: sudo docker compose -f /srv/gitlab/compose.yaml exec gitlab gitlab-rake gitlab:env:info
4. Result: curl http://192.168.100.220:8929/health_check
5. Result: Test-NetConnection for 8929 and 2424
6. Result: ssh -T -p 2424 git@192.168.100.220
7. The result push reversed clone smoke-test project
8. Sizes application backup and config backup, contentless
9. Conclusion: sudo docker stats --no-stream gitlab
10. In case of error: sudo docker compose -f /srv/gitlab/compose.yaml logs --tail=200 gitlab
```

Don't send:

- initial root password;
- `gitlab-secrets.json`;
- content `.env` after the appearance of secrets;
- private SSH keys;
- access, personal, project or runner tokens.

## 18. Official sources

- [Install GitLab in a Docker container](https://docs.gitlab.com/install/docker/installation/)
- [Configure GitLab running in a Docker container](https://docs.gitlab.com/install/docker/configuration/)
- [GitLab installation requirements](https://docs.gitlab.com/install/requirements/)
- [Back up GitLab running in a Docker container](https://docs.gitlab.com/install/docker/backup/)
- [Back up GitLab](https://docs.gitlab.com/administration/backup_restore/backup_gitlab/)
- [Restore GitLab](https://docs.gitlab.com/administration/backup_restore/restore_gitlab/)
- [Plan your upgrade path](https://docs.gitlab.com/update/upgrade_paths/)
- [Before you upgrade](https://docs.gitlab.com/update/plan_your_upgrade/)
- [GitLab health checks](https://docs.gitlab.com/administration/monitoring/health_check/)
- [GitLab release archive](https://about.gitlab.com/blog/archive/)
