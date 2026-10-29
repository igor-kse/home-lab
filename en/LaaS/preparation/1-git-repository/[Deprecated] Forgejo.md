# Forgejo: Installation and initial setup

## 1. Objective and outcome chart

This instruction picks up the local Git server on Fedora and connects it to the existing PostgreSQL infrastructure:

```text
Working computer
  |-- HTTP: http://192.168.100.220:3000
  `-- SSH:  ssh://git@192.168.100.220:2222
             |
             v
          Forgejo 15 LTS
             |
             v
          postgres-main:5432
          database: forgejo
          role: forgejo
```

The data is stored on the server outside the containers:

```text
/srv/forgejo/data       data, configuration and Git-repositories Forgejo
/srv/forgejo/compose.yaml
/srv/forgejo/.env       Local settings and database password
```

PostgreSQL cluster and database `forgejo` Created in advance according to separate instructions [postgres-main: the main PostgreSQL server infrastructure](../0-server-initial/Postgres-main.md). The databases are in `/srv/postgres-main/data` They are serviced regardless of the Forgejo container.

Summary table of host and container ports: [Register of Infrastructure Ports](../../Ports.md).

At the first stage, Forgejo is only available on the home LAN via IP address, and Publication to the Internet, Caddy, Domain, and HTTPS are intentionally not included in this instruction.

> At this stage, normal HTTP is used: login, password and TOTP settings are not protected by TLS on the network site. Configure only on a trusted home network, not on a guest/public Wi-Fi network. Do not publish the port `3000` After initial verification, the next network step should be Caddy with HTTPS or access only through a trusted VPN.

Used by Forgejo `15` LTS. This branch is maintained up to **July 15, 2027**. Image tag `:15` receives new patch releases of branch 15, but does not automatically transfer the installation to the next major version.

> Unless expressly stated to the contrary, commands in sections 2–9 are executed on a Fedora server via SSH. Commands in sections 10–11 are executed on a working computer.

---

## 2. Pre-installation checkpoint

### 2.1. Check time, disk and already occupied ports

```bash
hostnamectl
```

```bash
timedatectl
```

```bash
df -h / /srv
```

```bash
sudo ss -lntp | grep -E ':(3000|2222)\b' || true
```

Output expected:

- time zone— `Asia/Tbilisi`;
- on `/srv` sufficient free space;
- port `3000` and `2222` Not busy.

If the port check showed the process on one of them, stop and do not continue until the cause is clarified.

### 2.2. Find out the local IPv4 address of the server

```bash
ip -br -4 addr
```

LAN address is used for the current server `192.168.100.220`. Not to use `127.0.0.1`, Docker network address or temporary VPN address.

It is advisable to attach this address to the laptop in advance in the router’s DHCP settings, otherwise, after changing the IP, the Forgejo and SSH clone URLs will become incorrect.

Further in the examples:

```text
192.168.100.220 = factual IP server
```

---

## 3. Check the mandatory Docker and postgres-main prerequisites

Before installing Forgejo, a separate instruction must be fully executed [Docker Engine: Installation and Inspection](../0-server-initial/Docker.md).

On the Fedora server, check the result:

```bash
sudo docker version
```

```bash
sudo docker compose version
```

```bash
sudo systemctl is-enabled docker
```

```bash
sudo systemctl is-active docker
```

Expected:

- `docker version` Shows Client and Server sections;
- available `docker compose` without a hyphen;
- Docker — `enabled` and `active`;
- test `hello-world` And the check after reboot is already performed according to a separate instruction.

If at least one test fails, first return to `Docker.md`. If it's a success, move to section 4.

Before installing Forgejo, the instructions must also be fully executed [postgres-main](../0-server-initial/Postgres-main.md), including the creation of a separate role `forgejo`, databases `forgejo` and check the connection from the network `infrastructure`.

Check out PostgreSQL:

```bash
cd /srv/postgres-main
```

```bash
sudo docker compose ps
```

```bash
sudo docker compose exec postgres-main pg_isready -U postgres -d postgres
```

```bash
sudo docker network inspect infrastructure >/dev/null && echo infrastructure-network-ok
```

```bash
sudo docker compose exec postgres-main psql -U postgres -d postgres -c '\du forgejo'
```

```bash
sudo docker compose exec postgres-main psql -U postgres -d postgres -c '\l+ forgejo'
```

Expected:

- `postgres-main` — `Up ... (healthy)`;
- PostgreSQL accepts connections;
- Docker network `infrastructure` exists;
- role `forgejo` It exists and is not a superuser;
- database `forgejo` It exists, its owner— `forgejo`.

If this test fails, return to `Postgres-main.md` and don't launch Forgejo.

---

## 4. Create Forgejo catalogs

```bash
sudo mkdir -p /srv/forgejo/data
```

Forgejo's official image will write data from UID/GID `1000:1000`:

```bash
sudo chown -R 1000:1000 /srv/forgejo/data
```

```bash
sudo chmod 750 /srv/forgejo/data
```

Check:

```bash
sudo ls -ld /srv/forgejo /srv/forgejo/data
```

---

## 5. Create local parameters

### 5.1. Prepare a password for the role of PostgreSQL

Use the password of a separate role `forgejo`, which was established in Section 8 of the Instructions [Postgres-main.md](../0-server-initial/Postgres-main.md). Do not use the administrative password role `postgres`.

If the role's password `forgejo` Lost, not guessing, not creating a second role `psql` fulfill `\password forgejo`, set a new password, save it in the password manager and use it further.

### 5.2. Create `/srv/forgejo/.env`

```bash
sudoedit /srv/forgejo/.env
```

Insert, replacing the IP and password:

```dotenv
FORGEJO_HOST=192.168.100.220
FORGEJO_DB_PASSWORD=Insert_GENERATED_Password
TZ=Asia/Tbilisi
```

Rules:

- don't add gaps around `=`;
- Do not use the password of the future Forgejo administrator here;
- Do not publish this file in Git;
- `FORGEJO_HOST` must match the current LAN of the IP server.

Close access to the file:

```bash
sudo chmod 600 /srv/forgejo/.env
```

Check the rights without displaying the password to the terminal:

```bash
sudo stat -c '%a %U:%G %n' /srv/forgejo/.env
```

Expected regime `600`.

---

## 6. Create a Docker Compose configuration

```bash
sudoedit /srv/forgejo/compose.yaml
```

Insert the entire file:

```yaml
name: forgejo

services:
  forgejo:
    image: codeberg.org/forgejo/forgejo:15
    container_name: forgejo
    restart: unless-stopped
    environment:
      USER_UID: "1000"
      USER_GID: "1000"
      TZ: ${TZ:-Asia/Tbilisi}

      FORGEJO__database__DB_TYPE: postgres
      FORGEJO__database__HOST: postgres-main:5432
      FORGEJO__database__NAME: forgejo
      FORGEJO__database__USER: forgejo
      FORGEJO__database__PASSWD: ${FORGEJO_DB_PASSWORD:?set FORGEJO_DB_PASSWORD in .env}
      FORGEJO__database__SSL_MODE: disable

      FORGEJO__server__DOMAIN: ${FORGEJO_HOST}
      FORGEJO__server__ROOT_URL: http://${FORGEJO_HOST}:3000/
      FORGEJO__server__SSH_DOMAIN: ${FORGEJO_HOST}
      FORGEJO__server__SSH_PORT: "2222"

      FORGEJO__service__DISABLE_REGISTRATION: "true"
      FORGEJO__service__REQUIRE_SIGNIN_VIEW: "true"
      FORGEJO__service__DEFAULT_KEEP_EMAIL_PRIVATE: "true"
      FORGEJO__repository__DEFAULT_PRIVATE: private
    volumes:
      - /srv/forgejo/data:/data:Z
      - /etc/localtime:/etc/localtime:ro
    ports:
      - "${FORGEJO_HOST}:3000:3000"
      - "${FORGEJO_HOST}:2222:22"
    networks:
      - forgejo
      - infrastructure

networks:
  forgejo:
    name: forgejo
  infrastructure:
    external: true
    name: infrastructure
```

Why is it here `SSL_MODE: disable`: regardless of the individual LAN publication PostgreSQL as `LAN_IP:15432`, Forgejo is connected to `postgres-main:5432` on the same machine inside a closed Docker network `infrastructure`. This connection does not go through the LAN port. When you transfer PostgreSQL to another server, you need to turn on TLS and verify the certificate.

Restrict access to the configuration:

```bash
sudo chmod 600 /srv/forgejo/compose.yaml
```

### 6.1. Check syntax and parameter substitution

```bash
cd /srv/forgejo
```

```bash
sudo docker compose config --quiet
```

Success – the command is completed without withdrawal and without error.

> Do not `sudo docker compose config` without `--quiet`: Full output contains database password after substitution `.env`.

### 6.2. Verify that the specified IP belongs to the server

```bash
sudo awk -F= '$1 == "FORGEJO_HOST" {print $2}' /srv/forgejo/.env | xargs -I{} ip -4 addr show to {}/32
```

The command has to show the network interface. The empty result means the wrong IP in the network interface `.env`.

---

## 7. Launch Forgejo

### 7.1. Download images

```bash
cd /srv/forgejo
```

```bash
sudo docker compose pull
```

### 7.2. Launch the containers

```bash
sudo docker compose up -d
```

### 7.3. Check status

```bash
sudo docker compose ps
```

After 20 to 60 seconds, it is expected:

- `forgejo` — `Up`;
- published `${FORGEJO_HOST}:3000->3000` and `${FORGEJO_HOST}:2222->22`.

View the latest journals without constant waiting:

```bash
sudo docker compose logs --tail=100 forgejo
```

Journals should not be repetitive `permission denied`, `connection refused`, `password authentication failed` Or cyclical restarts.

Check out the Forgejo version:

```bash
sudo docker compose exec forgejo forgejo --version
```

Expected version `15.x.x`.

### 7.4. Check HTTP on the server itself

```bash
FORGEJO_HOST=$(sudo sed -n 's/^FORGEJO_HOST=//p' /srv/forgejo/.env)
```

```bash
curl -sS -o /dev/null -w 'HTTP %{http_code}\n' "http://${FORGEJO_HOST}:3000/"
```

Permissible result – HTTP `200`, `302` or `303`. It's a routine check `GET`: Forgejo may respond `405 Method Not Allowed` methodically `HEAD`, which uses `curl -I`, Even when the service is fully available.

### 7.5. Check the connection to postgres-main

```bash
sudo docker run --rm --network infrastructure postgres:17 pg_isready -h postgres-main -p 5432
```

Expected `accepting connections`.

Verify Role Authentication `forgejo` and tables created:

```bash
sudo docker run --rm -it --network infrastructure postgres:17 psql -h postgres-main -U forgejo -d forgejo -c '\dt'
```

Enter the role password `forgejo` Before the web installation is complete, the list may be empty. After section 9, the command must show the Forgejo tables.

---

## 8. Check access from the local network

On the working computer, open:

```text
http://192.168.100.220:3000
```

Replace IP with a value `FORGEJO_HOST`.

If the page opens, go to section 9.

If on the server `curl` Successful, but the page does not open from the computer:

### 8.1. Check network availability from a working computer

Windows PowerShell:

```powershell
Test-NetConnection 192.168.100.220 -Port 3000
```

Expected `TcpTestSucceeded : True`.

### 8.2. Check the firewalld on the server

```bash
sudo firewall-cmd --get-active-zones
```

```bash
sudo firewall-cmd --list-all
```

If the ports are blocked, add them to the active zone of the home network interface `FedoraWorkstation`; Use the actual name from the previous command:

```bash
sudo firewall-cmd --permanent --zone=FedoraWorkstation --add-port=3000/tcp
```

```bash
sudo firewall-cmd --permanent --zone=FedoraWorkstation --add-port=2222/tcp
```

```bash
sudo firewall-cmd --reload
```

```bash
sudo firewall-cmd --zone=FedoraWorkstation --list-ports
```

Do not configure port forwarding on your home router. These ports should not be accessed from the Internet.

> Docker manages its own network rules, and the main limitation in this configuration is publishing ports only on a particular LAN IP from the Internet `FORGEJO_HOST`, Not on all interfaces `0.0.0.0`.

---

## 9. Complete the initial setting in the browser

When first opened, Forgejo will show the initial installation page.

### 9.1. Database settings

The fields must already be filled in from the Docker Compose:

```text
Database Type: PostgreSQL
Host:          postgres-main:5432
Username:      forgejo
Database Name: forgejo
SSL:           Disable
```

Do not change the database password in the browser. If any field does not match, stop and check `/srv/forgejo/compose.yaml` and `.env`.

### 9.2. General settings

Check:

```text
Site Title:                Forgejo
Repository Root Path:      default
Git LFS Root Path:         default
Run As Username:           git
Server Domain:             192.168.100.220
SSH Server Port:           2222
Forgejo HTTP Listen Port:  3000
Forgejo Base URL:          http://192.168.100.220:3000/
Log Path:                  default
```

Replace IP with actual IP.

### 9.3. Create the first administrator

Open the section **Administrator Account Settings** and fill in:

```text
Administrator Username:  ikopyshev
Password:                separate long, unique password
Confirm Password:        password
Email Address:           owner's address
```

Administrator password must not match PostgreSQL password `.env`.

Push **Install Forgejo** and wait for the user panel to open. The first user created becomes the administrator.

### 9.4. Ensure that registration is closed

In Forgejo 15 open:

```text
Site Administration -> Configuration -> Summary
```

On the Summary page, find a section `service` And check it out:

```text
DISABLE_REGISTRATION = true
REQUIRE_SIGNIN_VIEW = true
```

Page `Configuration -> Settings` It contains another, small set of editable UI settings; there are no necessary parameters.

In addition, perform a reliable check of the actually recorded `app.ini` on the server:

```bash
cd /srv/forgejo
```

```bash
sudo docker compose exec forgejo grep -E '^(DISABLE_REGISTRATION|REQUIRE_SIGNIN_VIEW)[[:space:]]*=' /data/gitea/conf/app.ini
```

Expected:

```text
DISABLE_REGISTRATION = true
REQUIRE_SIGNIN_VIEW = true
```

These values are given by the environment variables in `/srv/forgejo/compose.yaml`, Therefore, it is not necessary to change them through the web-interface.

Future users should be created through:

```text
Site Administration -> User Accounts -> Create User Account
```

### 9.5. Enable 2FA Administrator Optionally

For the current stage, when Forgejo is only available on a trusted home network, 2FA is optional, with a unique long administrator password, closed registration and no port port tossing on the router.

2FA is recommended to be enabled now for additional account protection and **Be sure to activate before external access** — Through a public domain, VPS, tunnel, or untrusted network.

Open:

```text
Settings -> Security -> Two-Factor Authentication
```

When enabled, add TOTP to the authenticator application and save recovery codes to the password manager.Do not store a single copy of recovery codes on that server.

As long as normal HTTP is used, the TOTP configuration is performed only in a trusted LAN: 2FA does not encrypt the connection and does not replace the future HTTPS/VPN.

### 9.6. Check the database again

On the server:

```bash
sudo docker run --rm -it --network infrastructure postgres:17 psql -h postgres-main -U forgejo -d forgejo -c '\dt'
```

Enter the role password `forgejo`. Now there should be a long list of tables.

---

## 10. Add the SSH key of the working computer

Password input via Git-over-SSH is not used. Forgejo accepts an SSH key tied to the user.

### 10.1. Check the existing keys

On a work computer.

Windows PowerShell:

```powershell
Get-ChildItem $env:USERPROFILE\.ssh\*.pub
```

Linux/macOS:

```bash
ls -la ~/.ssh/*.pub
```

The existing key can technically be used for Forgejo `id_ed25519` It is already used for GitHub, servers or other purposes, it is recommended not to overwrite it and create a separate key with an explicit name.

Windows PowerShell:

```powershell
ssh-keygen -t ed25519 -a 100 -C "forgejo-workstation" -f "$env:USERPROFILE\.ssh\id_ed25519_forgejo"
```

Linux/macOS:

```bash
ssh-keygen -t ed25519 -a 100 -C "forgejo-workstation" -f ~/.ssh/id_ed25519_forgejo
```

If the file already exists, do not confirm its overwriting until the destination is determined, install passphrase on a new private key.

### 10.2. Copy the public key

Windows PowerShell:

```powershell
Get-Content "$env:USERPROFILE\.ssh\id_ed25519_forgejo.pub"
```

Linux/macOS:

```bash
cat ~/.ssh/id_ed25519_forgejo.pub
```

In Forgejo, open:

```text
Settings -> SSH / GPG Keys -> Add Key
```

Enter the computer name and insert one full line of the public key.

You can only copy a file with an extension `.pub`. Private file contents `id_ed25519_forgejo` Do not send it to anyone or insert it into Forgejo.

### 10.3. Configure key selection for IP Forgejo

Forgejo shows full standard SSH URI because Git-over-SSH runs on a non-standard port `2222`:

```text
ssh://git@192.168.100.220:2222/OWNER/REPOSITORY.git
```

So that the URL from the web-interface can be copied without changes, configure the choice of a separate key for the combination of IP `192.168.100.220` and the SSH user `git`. Administrative connection `engineer@192.168.100.220:22` This rule won't fall under.

On Windows, first create a file with an exact name `config` without extension if it is not already available:

```powershell
$sshConfig = "$env:USERPROFILE\.ssh\config"
```

```powershell
if (-not (Test-Path $sshConfig)) { New-Item -ItemType File -Path $sshConfig | Out-Null }
```

Then open the already created file:

```powershell
notepad $sshConfig
```

> If you open a non-existent path in Notepad and then save it as a plain text document, Windows can create a new path `config.txt`. OpenSSH does not use such a file.

A file is used on Linux/macOS `~/.ssh/config`.

Add this block closer to the beginning of the file, before the general rules `Host *`, if they exist:

```sshconfig
Match host 192.168.100.220 user git
    IdentityFile ~/.ssh/id_ed25519_forgejo
    IdentitiesOnly yes

Match all
```

`Match all` It completes the conditional block. Don't replace it with a simple one `Host 192.168.100.220` on `IdentitiesOnly yes`: This rule will also affect the administrative SSH under the user `engineer`.

On Windows, check the exact file name:

```powershell
Get-ChildItem "$env:USERPROFILE\.ssh\config*" | Select-Object Name, FullName
```

Must exist `config`, no `config.txt`. If it was previously created `config.txt`, eh `config` missing:

```powershell
Rename-Item "$env:USERPROFILE\.ssh\config.txt" "config"
```

Check the configuration specifically for Forgejo-connection:

```powershell
ssh -G -p 2222 git@192.168.100.220 | Select-String '^(hostname|user|port|identityfile|identitiesonly) '
```

The conclusion should be `hostname 192.168.100.220`, `user git`, `port 2222`, `identityfile ~/.ssh/id_ed25519_forgejo` and `identitiesonly yes`.

### 10.4. Check SSH

On the working computer:

```bash
ssh -T -p 2222 git@192.168.100.220
```

On the first connection, check the proposed fingerprint and confirm the addition of the host. Successful response Forgejo reports that authentication is done, but shell access is not provided. This is expected `git`; The name of the repository owner goes in the way of the repository.

The administrative connection remains the same and uses a different key/port:

```bash
ssh engineer@192.168.100.220
```

### 10.5. Configure Git for Windows once

To have Git use the same Windows OpenSSH file in all current and future repositories `%USERPROFILE%\.ssh\config`, Perform once in PowerShell:

```powershell
$sshPath = (Get-Command ssh).Source.Replace('\', '/')
```

```powershell
git config --global core.sshCommand $sshPath
```

Check the constant global setting:

```powershell
git config --global --get core.sshCommand
```

After that, the SSH URL from Forgejo looks like `ssh://git@192.168.100.220:2222/OWNER/REPOSITORY.git` must work in any local Git repository without alias and without additional `core.sshCommand` into `.git/config`.

---

## 11. Connect and check the homelab-platform repository

### 11.1. Create a repository in the web interface

In Forgejo, press **+ -> New Repository**:

```text
Owner:       ikopyshev
Name:        homelab-platform
Visibility:  Private
Initialize:  leave out README, .gitignore or License
```

Push **Create Repository**.

### 11.2. Connect an existing local repository

In Windows PowerShell, go to your existing working repository:

```powershell
Set-Location "E:\workspace\Laptop as a server"
```

Check the root, current branch and condition:

```powershell
git rev-parse --show-toplevel
```

```powershell
git branch --show-current
```

```powershell
git status --short --branch
```

For the current repository, a branch is expected `master`. Before the first push, make sure that the desired changes are shared; Git will not send unmarked files.

Check the existing remote:

```powershell
git remote -v
```

remotely `forgejo` Not yet available, add:

```powershell
git remote add forgejo ssh://git@192.168.100.220:2222/ikopyshev/homelab-platform.git
```

If `forgejo` It already exists, bring the URL to the correct value:

```powershell
git remote set-url forgejo ssh://git@192.168.100.220:2222/ikopyshev/homelab-platform.git
```

Use the entire URI from Forgejo in prefixed format `ssh://` After the hostname, the numerical port must be indicated `:2222`, The owner’s journey begins after `/`. Do not mix it with a scp-like shape `git@host:owner/repository.git`.

Check remote and access:

```powershell
git remote -v
```

```powershell
git remote show forgejo
```

Send the current branch `master` and assign upstream:

```powershell
git push -u forgejo master
```

Update the page `homelab-platform` You're going to have files, a branch `master` and the existing history of the Commites.

### 11.3. Check for reverse cloning

Go to another temporary folder and copy the SSH URL from Forgejo unchanged:

```bash
git clone ssh://git@192.168.100.220:2222/ikopyshev/homelab-platform.git homelab-platform-clone-check
```

```bash
git -C homelab-platform-clone-check log --oneline --decorate -n 3
```

The last commits of the branch are expected `master`.

Catalog `homelab-platform-clone-check` — It's just a separate verification copy, and the main working directory remains the same `E:\workspace\Laptop as a server`.

---

## 12. Check auto-start after restart

Before restarting, make sure there are no unfinished system operations:

```bash
systemctl --failed
```

Reboot the server:

```bash
sudo reboot
```

After restoring the SSH connection:

```bash
sudo systemctl status docker --no-pager
```

```bash
cd /srv/forgejo && sudo docker compose ps
```

```bash
FORGEJO_HOST=$(sudo sed -n 's/^FORGEJO_HOST=//p' /srv/forgejo/.env)
```

```bash
curl -sS -o /dev/null -w 'HTTP %{http_code}\n' "http://${FORGEJO_HOST}:3000/"
```

From your desktop computer, open Forgejo again and execute:

```powershell
git -C "E:\workspace\Laptop as a server" fetch forgejo
```

Output expected: Docker, `postgres-main` Forgejo is launched automatically, the web interface is available, Git fetch passes.

---

## 13. Daily Diagnostic commands

perform from `/srv/forgejo`:

```bash
cd /srv/forgejo
```

Status:

```bash
sudo docker compose ps
```

Latest magazines:

```bash
sudo docker compose logs --tail=100 forgejo
```

Follow the magazine in real time; the output— `Ctrl+C`:

```bash
sudo docker compose logs -f forgejo
```

Restart only Forgejo:

```bash
sudo docker compose restart forgejo
```

Stop the entire stack without deleting the data:

```bash
sudo docker compose stop
```

Run again:

```bash
sudo docker compose start
```

Check the use of the disc:

```bash
sudo du -sh /srv/forgejo/data
```

Do not `docker compose down -v` leave out `/srv/forgejo/data`, unless there is a verified backup and a clear intention to destroy the installation. PostgreSQL data is serviced separately in `/srv/postgres-main`; Forgejo stop commands must not stop or delete `postgres-main`.

---

## 14. Update inside Forgejo 15 LTS

Update only after creating and checking the backup. Switching to Forgejo 16 or another major version is a separate operation with learning the upgrade guide.

For patch update of branch 15:

```bash
cd /srv/forgejo
```

```bash
sudo docker compose pull forgejo
```

```bash
sudo docker compose up -d
```

```bash
sudo docker compose ps
```

```bash
sudo docker compose logs --tail=100 forgejo
```

```bash
sudo docker compose exec forgejo forgejo --version
```

These commands only update Forgejo and do not affect `postgres-main`. PostgreSQL is updated separately under section 13 of the instruction [Postgres-main.md](../0-server-initial/Postgres-main.md). Changing the major version of PostgreSQL requires a separate dump/restore or `pg_upgrade`.

---

## 15. What to send after completion

Secrets and contents `.env` It's enough to return it:

```text
1. Fedora version:
2. LAN IP servers:
3. Conclusion: sudo docker compose ps
4. Conclusion: sudo docker compose exec forgejo forgejo --version
5. The result HTTP-checks: code 200/302/303 mistake
6. Result: ssh -T -p 2222 git@192.168.100.220
7. Push branch master into ikopyshev/homelab-platform through remote forgejo: successfully / mistake
8. Checking after reboot: successfully / mistake
9. If there were any mistakes Forgejo: sudo docker compose logs --tail=100 forgejo
10. If there were any DB errors: cd /srv/postgres-main && sudo docker compose logs --tail=100 postgres-main
```

Before sending the log, review it and hide tokens, email addresses, and other sensitive data if they meet.

After a successful checkpoint, the following individual tasks will be:

1. Backup and recovery test Forgejo + PostgreSQL;
2. Caddy and the local name instead `IP:3000`;
3. Rules of updating and regulations of administration;
4. If necessary, secure access via VPN / VPS, without direct transfer of Forgejo from the home router.

---

## 16. Official sources

- [Forgejo: Installation with Docker](https://forgejo.org/docs/latest/admin/installation/docker/)
- [Forgejo: Database Preparation](https://forgejo.org/docs/latest/admin/installation/database-preparation/)
- [Forgejo: Configuration Cheat Sheet](https://forgejo.org/docs/latest/admin/config-cheat-sheet/)
- [Forgejo: Upgrade Guide](https://forgejo.org/docs/latest/admin/upgrade/)
- [Forgejo: Release Schedule](https://forgejo.org/docs/latest/admin/release-schedule/)

Instructions checked according to the official documentation relevant to the **August 3, 2026**.

---

## 17. Remove the existing Forgejo environment

This partition is executed only after the successful launch of GitLab and check that the desired repositories are available locally or already migrated. The operation irreversibly deletes the Forgejo server repositories, settings, users, issues and database.

### 17.1. Check the exact purpose of removal

```bash
sudo test -f /srv/forgejo/compose.yaml && echo forgejo-compose-found
```

```bash
sudo docker compose -f /srv/forgejo/compose.yaml ps -a
```

```bash
sudo du -sh /srv/forgejo /srv/forgejo/data
```

```bash
sudo docker inspect forgejo --format '{{.Name}} {{range .Mounts}}{{.Source}} -> {{.Destination}} {{end}}'
```

Expected:

- The Compose file is located in the `/srv/forgejo`;
- container `forgejo`;
- permanent data are assembled from `/srv/forgejo/data` into `/data`.

If the paths are different, do not continue: first find the actual Compose file and the data directory, do not substitute variables, glob patterns or computed paths for deletion commands.

If you need to make a final backup before deleting, if a server copy of Forgejo code and data is not exactly needed, this step can be skipped.

### 17.2. Stop and remove the Forgejo container

```bash
cd /srv/forgejo
```

```bash
sudo docker compose down --remove-orphans
```

Check that the container is no longer available:

```bash
sudo docker ps -a --filter name='^/forgejo$'
```

The command should not remove the container `forgejo`. External Docker network `infrastructure` container `postgres-main` They're still there.

### 17.3. Delete the Forgejo catalog

Check the literal path again:

```bash
sudo readlink -f /srv/forgejo
```

```bash
sudo test "$(sudo readlink -f /srv/forgejo)" = /srv/forgejo && echo target-ok
```

Continue only upon withdrawal:

```text
/srv/forgejo
target-ok
```

Remove the configuration, `.env` and server repositories:

```bash
sudo rm -rf --one-file-system /srv/forgejo
```

```bash
sudo test ! -e /srv/forgejo && echo forgejo-directory-removed
```

After this command, files from `/srv/forgejo` It can't be properly restored.

### 17.4. Remove the Forgejo database and role from postgres-main

First, make sure that the database is removed `forgejo` role `forgejo`:

```bash
sudo docker compose -f /srv/postgres-main/compose.yaml exec -T postgres-main \
  psql -U postgres -d postgres -c "SELECT datname FROM pg_database WHERE datname = 'forgejo';"
```

```bash

sudo docker compose -f /srv/postgres-main/compose.yaml exec -T postgres-main \
  psql -U postgres -d postgres -c "SELECT rolname FROM pg_roles WHERE rolname = 'forgejo';"
```

Complete the remaining Forgejo connections:

```bash
sudo docker compose -f /srv/postgres-main/compose.yaml exec -T postgres-main \
  psql -v ON_ERROR_STOP=1 -U postgres -d postgres \
  -c "SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE datname = 'forgejo' AND pid <> pg_backend_pid();"
```

Remove the database, then the role:

```bash
sudo docker compose -f /srv/postgres-main/compose.yaml exec -T postgres-main \
  psql -v ON_ERROR_STOP=1 -U postgres -d postgres -c 'DROP DATABASE IF EXISTS forgejo;'
```

```bash

sudo docker compose -f /srv/postgres-main/compose.yaml exec -T postgres-main \
  psql -v ON_ERROR_STOP=1 -U postgres -d postgres -c 'DROP ROLE IF EXISTS forgejo;'
```

Do not delete the catalogue `/srv/postgres-main`, PostgreSQL volume, container `postgres-main` net `infrastructure`: They are used by other services.

Check the result:

```bash
sudo docker compose -f /srv/postgres-main/compose.yaml exec -T postgres-main \
  psql -U postgres -d postgres \
  -c "SELECT datname FROM pg_database WHERE datname = 'forgejo'; SELECT rolname FROM pg_roles WHERE rolname = 'forgejo';"
```

Both requests must be returned `0 rows`.

### 17.5. Close old LAN ports

Check out the active firewalld zone:

```bash
sudo firewall-cmd --get-active-zones
```

If used `FedoraWorkstation`:

```bash
sudo firewall-cmd --permanent --zone=FedoraWorkstation --remove-port=3000/tcp
```

```bash
sudo firewall-cmd --permanent --zone=FedoraWorkstation --remove-port=2222/tcp
```

```bash
sudo firewall-cmd --reload
```

```bash
sudo firewall-cmd --zone=FedoraWorkstation --list-ports
```

If the LAN interface refers to another zone, replace the zone name with the actual one.

Check that the old ports are no longer in use:

```bash
sudo ss -lntp | grep -E ':(3000|2222)[[:space:]]' || echo forgejo-ports-closed
```

### 17.6. Optionally remove unused image

See if the image of Forgejo is still there:

```bash
sudo docker image ls codeberg.org/forgejo/forgejo
```

If it is no longer used by any container:

```bash
sudo docker image rm codeberg.org/forgejo/forgejo:15
```

This only frees up the image space and does not affect GitLab.

### 17.7. Clean the working computer and documentation

On Windows, remove the outdated SSH host key:

```powershell
ssh-keygen -R "[192.168.100.220]:2222"
```

From `%USERPROFILE%\.ssh\config` Remove only the Forgejo rule and `id_ed25519_forgejo`. Remove the private key only after checking that it is not used elsewhere.

In local repositories, check remotes:

```powershell
git remote -v
```

Remove or replace only the remote leading to the `192.168.100.220:2222`:

```powershell
git remote remove forgejo
```

V [port register](../../Ports.md) Remove Forgejo appointments `3000` and `2222` References to Forgejo in Jenkins and the old CI/CD instructions to save until you complete the transition to GitLab Runner only as historical documentation, not as a valid configuration.

### 17.8. Final inspection

```bash
sudo test ! -e /srv/forgejo && echo directory-ok
```

```bash
sudo docker ps -a --filter name='^/forgejo$'
```

```bash
sudo docker network inspect infrastructure >/dev/null && echo infrastructure-network-ok
```

```bash
sudo docker compose -f /srv/postgres-main/compose.yaml ps
```

Expected:

- `/srv/forgejo` absent;
- There is no Forgejo container;
- framework `forgejo` absent;
- port `3000` and `2222` closed;
- `postgres-main` continues to work;
- network `infrastructure` continues to exist;
- GitLab is available regardless of the remote Forgejo environment.
