# SonarQube Community Build: Installation and Preparation for Jenkins

> PowerShell/Bash blocks below are also saved in the `scripts-SonarQube` folder beside this document, linked before each block. These are individual instruction steps, not a single installer: follow the order, conditions, user account and working directory, and replace values as directed. To preserve variables between steps, run PowerShell files with `. 'full\path\file.ps1'` and Bash files with `source '/full/path/file.sh'` in the same session of the appropriate shell. Commands such as `exit`, SSH connections and entering WSL retain their original behavior; run subsequent steps in the shell specified in the text. Configuration, command output and other blocks are not scripts. Archived documents remain archived.

> The `sonar-report.sh` and `NotifyMe-Sonar-Skill.md` materials referenced in section 11 are not included in this repository. The invocation below is a historical example, not an available script in this directory.

> Materials `sonar-report.sh` and `NotifyMe-Sonar-Skill.md`, mentioned in section 11, are not in this repository, and the command to run them below is a historical example, not a ready-made script from this folder.

## 1. Objective and outcome chart

This instruction raises free of charge **SonarQube Community Build** Fedora-laptop `elitebook-server` And he's getting ready to run the Jenkins analysis.

Outline:

```text
Working computer
  |
  `-- HTTP: http://192.168.100.220:9000
                         |
                         v
                SonarQube Community Build
                /srv/sonarqube/{data,extensions,logs}
                         |
                         | Docker network: infrastructure
                         v
                postgres-main:5432
                database: sonarqube

Jenkins agent
  |
  | run tests and SonarScanner
  | sends out source, metrics coverage report
  v
SonarQube
  |
  | webhook result Quality Gate
  v
Jenkins controller
```

The exact Docker tag is used:

```text
sonarqube:26.7.0.124771-community
```

PostgreSQL 17 in the existing `postgres-main` The built-in H2 is not used: it is designed only for trial run, not for permanent installation.

The service data will be located here:

```text
/srv/sonarqube/data
/srv/sonarqube/extensions
/srv/sonarqube/logs
/srv/sonarqube/backups
/srv/sonarqube/compose.yaml
/srv/sonarqube/.env
```

Instructions checked according to the official documentation relevant to the **August 6, 2026**.

> All commands are executed on the Fedora server via SSH `sudo`.

Port summary table: [Register of Infrastructure Ports](../../Ports.md).

---

## 2. What exactly will the free version give

Community Build performs static analysis of supported languages, shows bugs, vulnerabilities, security hotspots, code smells, duplication, and receives test coverage reports. After background processing, it computes Quality Gate, and Jenkins can wait for the result and stop the pipeline.

It is important to distinguish between two data sources:

- SonarQube analyzes the code itself and finds the problems it supports;
- coverage first considers a test tool of the project, such as JaCoCo, Coverlet or `pytest-cov`, SonarScanner imports the finished report;
- SonarQube does not replace a separate dependency/SCA CVE scanner for libraries and container images.

### 2.1. Branch restriction and selected scheme

Community Build analyzes only **Main branch of one SonarQube project**. Parameter `sonar.branch.name=dev` It does not turn a free version into a full branch analysis.

For the current model `main + dev` We have two independent projects:

```text
repository: my-app

branch main -> project key: my-app-main -> his own Quality Gate
branch dev  -> project key: my-app-dev  -> his own Quality Gate
```

For each SonarQube project, the branch being analyzed is considered its main branch. Jenkins selects the project key by the name of the branch being assembled **transmitter** `sonar.branch.name`.

This gives you two full build results and two Quality Gates. The price of compromise is a separate history, settings and project metrics `main` and `dev`; There is no comparison between twigs and native PR decoration.

Specific project keys, scanner, and Jenkinsfile will be configured after the server is run.

---

## 3. Decisions adopted and security boundaries

### 3.1. Resources

For small pet projects, the container is given a starting limit:

```text
CPU: 4
RAM: 6 GB
```

The official reference point for a small installation is 4 GB RAM, 2 CPUs and about 30 GB drives. The 6 GB limit leaves room for the built-in Elasticsearch and Compute Engine, but does not reserve memory in advance: Docker allows the container to use it as needed.

At least 10% of the disk should be kept free. If parallel large analyses start, look at the actual metrics and logs first, and then change the JVM settings or limits.

### 3.2. Networks

SonarQube connects to two Docker networks:

- regular Compose network `sonarqube` — for the correct publication of the web-port and outgoing connections;
- shared network `infrastructure` — PostgreSQL and contact with Jenkins.

The database is available to the container as `postgres-main:5432`; host port `15432` It is not used for this purpose.

port `9000` Linked only to the LAN IP `192.168.100.220`, not to `0.0.0.0`. Port forwarding on the home router is not configured. Later, the direct port can be closed and put SonarQube behind Caddy/HTTPS.

### 3.3. Secrets

The database password and JWT-secret are in `/srv/sonarqube/.env` privileged `600`. They will be seen by root and Docker admins, which is consistent with the current single trusted admin model.

Jenkins receives a separate technical user token through Jenkins Credentials.Administrator password and tokens are not placed in Jenkinsfile and the repository.

---

## 4. Pre-installation checkpoint

### 4.1. Check the server and resources

Script file: [SonarQube.block-001.sh](scripts-SonarQube/SonarQube.block-001.sh).

```bash
hostnamectl
```

Script file: [SonarQube.block-002.sh](scripts-SonarQube/SonarQube.block-002.sh).

```bash
timedatectl
```

Script file: [SonarQube.block-003.sh](scripts-SonarQube/SonarQube.block-003.sh).

```bash
free -h
```

Script file: [SonarQube.block-004.sh](scripts-SonarQube/SonarQube.block-004.sh).

```bash
df -h / /srv /var/lib/docker
```

Expected Fedora headless, time zone `Asia/Tbilisi`, Enough RAM and free space.

### 4.2. Check out Docker and Compose

Script file: [SonarQube.block-005.sh](scripts-SonarQube/SonarQube.block-005.sh).

```bash
sudo docker version
```

Script file: [SonarQube.block-006.sh](scripts-SonarQube/SonarQube.block-006.sh).

```bash
sudo docker compose version
```

Script file: [SonarQube.block-007.sh](scripts-SonarQube/SonarQube.block-007.sh).

```bash
sudo systemctl is-active docker
```

### 4.3. Check port 9000

Script file: [SonarQube.block-008.sh](scripts-SonarQube/SonarQube.block-008.sh).

```bash
sudo ss -lntp | grep -E ':9000\b' || true
```

Script file: [SonarQube.block-009.sh](scripts-SonarQube/SonarQube.block-009.sh).

```bash
sudo docker ps --format 'table {{.Names}}\t{{.Ports}}'
```

Conclusion about busy `9000/tcp` It shouldn't be.

### 4.4. Check the shared network and PostgreSQL

Script file: [SonarQube.block-010.sh](scripts-SonarQube/SonarQube.block-010.sh).

```bash
sudo docker network inspect infrastructure >/dev/null
```

Script file: [SonarQube.block-011.sh](scripts-SonarQube/SonarQube.block-011.sh).

```bash
sudo docker inspect -f '{{json .NetworkSettings.Networks}}' postgres-main
```

Script file: [SonarQube.block-012.sh](scripts-SonarQube/SonarQube.block-012.sh).

```bash
sudo docker exec postgres-main pg_isready -U postgres
```

Container `postgres-main` must be networked `infrastructure`, eh `pg_isready` — return `accepting connections`.

If there is no network, do not create a new blind: first go back to the instructions [postgres-main](../0-server-initial/Postgres-main.md) Check the existing infrastructure.

---

## 5. Prepare Linux for built-in Elasticsearch

SonarQube uses Elasticsearch. On Linux, it needs increased limits on virtual displays of memory, files, and streams.

Create a separate sysctl file:

Script file: [SonarQube.block-013.sh](scripts-SonarQube/SonarQube.block-013.sh).

```bash
sudoedit /etc/sysctl.d/99-sonarqube.conf
```

Contents:

```text
vm.max_map_count=524288
fs.file-max=131072
```

Apply:

Script file: [SonarQube.block-014.sh](scripts-SonarQube/SonarQube.block-014.sh).

```bash
sudo sysctl --system
```

Check:

Script file: [SonarQube.block-015.sh](scripts-SonarQube/SonarQube.block-015.sh).

```bash
sysctl vm.max_map_count
```

Script file: [SonarQube.block-016.sh](scripts-SonarQube/SonarQube.block-016.sh).

```bash
sysctl fs.file-max
```

No less is expected:

```text
vm.max_map_count = 524288
fs.file-max = 131072
```

Limits `nofile=131072` and `nproc=8192` The container will be set directly to the Compose.

> Don't add `SONAR_ES_BOOTSTRAP_CHECKS_DISABLE=true`. Disabling checks masks the wrong setup of the host and is only suitable for a one-time demo.

---

## 6. Create a service catalogue

Script file: [SonarQube.block-017.sh](scripts-SonarQube/SonarQube.block-017.sh).

```bash
sudo mkdir -p \
  /srv/sonarqube/data \
  /srv/sonarqube/extensions \
  /srv/sonarqube/logs \
  /srv/sonarqube/backups
```

The official container is operated by an unprivileged user with UID/GID `1000:1000`. Give him the rights to the working catalogues:

Script file: [SonarQube.block-018.sh](scripts-SonarQube/SonarQube.block-018.sh).

```bash
sudo chown -R 1000:1000 \
  /srv/sonarqube/data \
  /srv/sonarqube/extensions \
  /srv/sonarqube/logs
```

Catalogue with configuration and backups leave under root:

Script file: [SonarQube.block-019.sh](scripts-SonarQube/SonarQube.block-019.sh).

```bash
sudo chown root:root /srv/sonarqube /srv/sonarqube/backups
```

Script file: [SonarQube.block-020.sh](scripts-SonarQube/SonarQube.block-020.sh).

```bash
sudo chmod 755 /srv/sonarqube
```

Script file: [SonarQube.block-021.sh](scripts-SonarQube/SonarQube.block-021.sh).

```bash
sudo chmod 750 /srv/sonarqube/backups
```

Check:

Script file: [SonarQube.block-022.sh](scripts-SonarQube/SonarQube.block-022.sh).

```bash
sudo ls -ld /srv/sonarqube /srv/sonarqube/{data,extensions,logs,backups}
```

---

## 7. Create a PostgreSQL role and database

First, create and save a separate long password in the password manager:

Script file: [SonarQube.block-023.sh](scripts-SonarQube/SonarQube.block-023.sh).

```bash
openssl rand -base64 36
```

Base64 does not contain any of this command `$`, It is therefore safe to use in Compose `.env`. Do not publish the resulting value in terminal logs, documentation and Git.

Open `psql`:

Script file: [SonarQube.block-024.sh](scripts-SonarQube/SonarQube.block-024.sh).

```bash
sudo docker exec -it postgres-main psql -U postgres
```

Create a role without administrative rights:

```sql
CREATE ROLE sonarqube
  WITH LOGIN
  NOSUPERUSER
  NOCREATEDB
  NOCREATEROLE
  NOREPLICATION;
```

Set the password interactively:

```sql
\password sonarqube
```

Insert the password twice. It won't appear in SQL history.

Establish a separate database:

```sql
CREATE DATABASE sonarqube
  WITH OWNER sonarqube
  TEMPLATE template0
  ENCODING 'UTF8';
```

Limit `PUBLIC` and to give the owner the necessary rights:

```sql
REVOKE ALL ON DATABASE sonarqube FROM PUBLIC;
```

```sql
GRANT CONNECT, TEMPORARY ON DATABASE sonarqube TO sonarqube;
```

```sql
\connect sonarqube
```

```sql
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
```

```sql
GRANT USAGE, CREATE ON SCHEMA public TO sonarqube;
```

Check:

```sql
\du sonarqube
```

```sql
\l+ sonarqube
```

```sql
\dn+
```

```sql
\q
```

Check the login with a password without displaying the secret to the command line:

Script file: [SonarQube.block-025.sh](scripts-SonarQube/SonarQube.block-025.sh).

```bash
sudo docker exec -it postgres-main psql \
  -h 127.0.0.1 -U sonarqube -d sonarqube \
  -c 'select current_user, current_database();'
```

`psql` will show the invitation `Password for user sonarqube:`. Enter the same password that was saved in the password manager and set above via `\password sonarqube`. At the time of entry, the terminal does not show any symbols or symbols `*` — that's okay.

The same password needs to be written in `/srv/sonarqube/.env` how `SONARQUBE_DB_PASSWORD`.

If the password wasn't saved, you can't find it from PostgreSQL:

Script file: [SonarQube.block-026.sh](scripts-SonarQube/SonarQube.block-026.sh).

```bash
sudo docker exec -it postgres-main psql -U postgres
```

```sql
\password sonarqube
```

```sql
\q
```

The new password is immediately saved in the password manager, used for this verification and later write to the password manager `.env`.

Expected `sonarqube | sonarqube`.

---

## 8. Create `.env`

Generate a separate JWT-secret to save user sessions after restarting:

Script file: [SonarQube.block-027.sh](scripts-SonarQube/SonarQube.block-027.sh).

```bash
openssl rand -base64 32
```

Save it separately from the database password. Then open the file:

Script file: [SonarQube.block-028.sh](scripts-SonarQube/SonarQube.block-028.sh).

```bash
sudoedit /srv/sonarqube/.env
```

Content where two values are replaced with real secrets:

```dotenv
SONARQUBE_HOST=192.168.100.220
SONARQUBE_PORT=9000
SONARQUBE_DB_PASSWORD=REPLACE_WITH_DATABASE_PASSWORD
SONARQUBE_JWT_SECRET=REPLACE_WITH_BASE64_JWT_SECRET
TZ=Asia/Tbilisi
```

Grant rights:

Script file: [SonarQube.block-029.sh](scripts-SonarQube/SonarQube.block-029.sh).

```bash
sudo chown root:root /srv/sonarqube/.env
```

Script file: [SonarQube.block-030.sh](scripts-SonarQube/SonarQube.block-030.sh).

```bash
sudo chmod 600 /srv/sonarqube/.env
```

Check only the names of variables without typing values:

Script file: [SonarQube.block-031.sh](scripts-SonarQube/SonarQube.block-031.sh).

```bash
sudo sed -E 's/=.*/=<hidden>/' /srv/sonarqube/.env
```

Script file: [SonarQube.block-032.sh](scripts-SonarQube/SonarQube.block-032.sh).

```bash
sudo stat -c '%U:%G %a %n' /srv/sonarqube/.env
```

Expected rights: `root:root 600`.

---

## 9. Create a Compose configuration

Script file: [SonarQube.block-033.sh](scripts-SonarQube/SonarQube.block-033.sh).

```bash
sudoedit /srv/sonarqube/compose.yaml
```

Contents:

```yaml
name: sonarqube

services:
  sonarqube:
    image: sonarqube:26.7.0.124771-community
    container_name: sonarqube
    restart: unless-stopped
    stop_grace_period: 2m

    environment:
      TZ: ${TZ:-Asia/Tbilisi}
      SONAR_JDBC_URL: jdbc:postgresql://postgres-main:5432/sonarqube
      SONAR_JDBC_USERNAME: sonarqube
      SONAR_JDBC_PASSWORD: ${SONARQUBE_DB_PASSWORD:?SONARQUBE_DB_PASSWORD is required}
      SONAR_AUTH_JWTBASE64HS256SECRET: ${SONARQUBE_JWT_SECRET:?SONARQUBE_JWT_SECRET is required}
      SONAR_TELEMETRY_ENABLE: "false"

    ports:
      - "${SONARQUBE_HOST:?SONARQUBE_HOST is required}:${SONARQUBE_PORT:-9000}:9000"

    volumes:
      - /srv/sonarqube/data:/opt/sonarqube/data:Z
      - /srv/sonarqube/extensions:/opt/sonarqube/extensions:Z
      - /srv/sonarqube/logs:/opt/sonarqube/logs:Z
      - /etc/localtime:/etc/localtime:ro

    tmpfs:
      - /tmp:size=256m,mode=1777

    ulimits:
      nofile:
        soft: 131072
        hard: 131072
      nproc: 8192

    mem_limit: 6g
    cpus: 4.0

    healthcheck:
      test:
        - CMD-SHELL
        - >-
          curl --fail --silent --show-error
          http://127.0.0.1:9000/api/system/status
          | grep -q '"status":"UP"'
      interval: 30s
      timeout: 10s
      retries: 10
      start_period: 3m

    logging:
      driver: local
      options:
        max-size: 20m
        max-file: "5"

    networks:
      - sonarqube
      - infrastructure

networks:
  sonarqube:
    name: sonarqube
  infrastructure:
    external: true
```

Why `/tmp` put out `tmpfs`: SonarQube 26.1+ Needs Read and Write Access `/tmp` For Java attach socket, this temporal data doesn't have to survive a restart.

Rights to the Compose file:

Script file: [SonarQube.block-034.sh](scripts-SonarQube/SonarQube.block-034.sh).

```bash
sudo chown root:root /srv/sonarqube/compose.yaml
```

Script file: [SonarQube.block-035.sh](scripts-SonarQube/SonarQube.block-035.sh).

```bash
sudo chmod 600 /srv/sonarqube/compose.yaml
```

Check the syntax and the final configuration. The second command will show the revealed secrets, so its output is not sent anywhere:

Script file: [SonarQube.block-036.sh](scripts-SonarQube/SonarQube.block-036.sh).

```bash
cd /srv/sonarqube
```

Script file: [SonarQube.block-037.sh](scripts-SonarQube/SonarQube.block-037.sh).

```bash
sudo docker compose config -q
```

Script file: [SonarQube.block-038.sh](scripts-SonarQube/SonarQube.block-038.sh).

```bash
sudo docker compose config >/dev/null
```

Check the fixed image:

Script file: [SonarQube.block-039.sh](scripts-SonarQube/SonarQube.block-039.sh).

```bash
sudo grep -E '^    image:' /srv/sonarqube/compose.yaml
```

---

## 10. Launch SonarQube

Download image:

Script file: [SonarQube.block-040.sh](scripts-SonarQube/SonarQube.block-040.sh).

```bash
cd /srv/sonarqube
```

Script file: [SonarQube.block-041.sh](scripts-SonarQube/SonarQube.block-041.sh).

```bash
sudo docker compose pull
```

Launch:

Script file: [SonarQube.block-042.sh](scripts-SonarQube/SonarQube.block-042.sh).

```bash
sudo docker compose up -d
```

The first run usually takes a few minutes: the database circuit is created and the Elasticsearch rises.

Keep an eye on the condition:

Script file: [SonarQube.block-043.sh](scripts-SonarQube/SonarQube.block-043.sh).

```bash
sudo docker compose ps
```

Script file: [SonarQube.block-044.sh](scripts-SonarQube/SonarQube.block-044.sh).

```bash
sudo docker compose logs -f --tail=200 sonarqube
```

Stop viewing the logs: `Ctrl+C`. It doesn't stop the container.

When the service is ready, a message about a regular launch appears in the logs, and the status of the container becomes `healthy`.

Check the API from the server:

Script file: [SonarQube.block-045.sh](scripts-SonarQube/SonarQube.block-045.sh).

```bash
curl -fsS http://192.168.100.220:9000/api/system/status
```

Script file: [SonarQube.block-046.sh](scripts-SonarQube/SonarQube.block-046.sh).

```bash
curl -fsS http://192.168.100.220:9000/api/server/version
```

Expected status `UP` version `26.7.0.124771`.

Check the publication of the port:

Script file: [SonarQube.block-047.sh](scripts-SonarQube/SonarQube.block-047.sh).

```bash
sudo ss -lntp | grep -E '192\.168\.100\.220:9000\b'
```

Script file: [SonarQube.block-048.sh](scripts-SonarQube/SonarQube.block-048.sh).

```bash
sudo docker port sonarqube
```

Check both Docker networks:

Script file: [SonarQube.block-049.sh](scripts-SonarQube/SonarQube.block-049.sh).

```bash
sudo docker inspect -f '{{json .NetworkSettings.Networks}}' sonarqube
```

---

## 11. Initial setting in the browser

Open:

```text
http://192.168.100.220:9000
```

First entrance:

```text
login:    admin
password: admin
```

SonarQube will require you to immediately change the password, use a unique long password and save it to the password manager.

After the entrance:

1. Open **Administration → Configuration → General Settings → General**.
2. Install **Server base URL** into `http://192.168.100.220:9000`.
3. In the security section, enable mandatory authentication so that an anonymous user does not see the projects.
4. Do not install third-party plugins without a specific need and check compatibility with the fixed version.

After the appearance of Caddy/HTTPS, the Server base URL value should be replaced with an external HTTPS URL `http://sonarqube:9000` It'll stay the same.

### 11.1. Create a technical user for Jenkins

Don't use `admin` for analysis.

1. Open the tab **Administration** And in the leftmost vertical panel, press the icon **shield** — This is a separate administrative section **Security**. Then open it **Users**. Don't pick a point **Security** listing **General settings**: that's where the security settings are, not the users. If the partition signatures are hidden, press the sidebar opening button in the upper left corner.
2. Create a local user `jenkins-sonar` with a unique random password.
3. Give him a global right **Execute Analysis**.
4. If the projects will be created first scan, temporarily or permanently issue **Create Projects**. The stricter option is to create projects by the administrator in advance and this right is not to issue.
5. Come in like `jenkins-sonar`, open **My Account → Security**.
6. Create a user token with a clear name, for example `jenkins-elitebook`.
7. Copy the token immediately in the password manager: SonarQube will not show it again.

User token of technical non-privileged account is convenient for several projects `main/dev`. When there are many projects or other users, you can switch to separate project analysis tokens and different Jenkins credentials.

### 11.2. Technical user for the agent (read-only)

A separate account, only for reading reports through the REST API (Quality Gate, metrics, issues) `jenkins-sonar` from 11.1, it is necessary **Execute Analysis** In order to run scans, you can't give it anything but viewing.

1. **Administration → Security → Users** (Same path as in 11.1, step 1).
2. Create a local user `agent` with a unique random password.
3. Explicit rights to the project probably do not need to be issued. `Browse` and `See Source Code` shown on the project page (**Project Settings → Permissions**only for **Private** Projects - if the project **Public**, these rights are not displayed there at all, because any logged-in user of the instance can already view the public project and its metrics: **Administration → Projects → Management**, badge `Public`/`Private` The project `Public` — This step is skipped, access to reading through the API is enough from the mere fact of the existence of the meter `agent`. If `Private` — Checkboxes will appear on the project page `Browse`/`See Source Code`, note only `Browse`. In any case, don't celebrate **Execute Analysis**, **Administer**, **Administer Issues**, **Administer Security Hotspots**, **Administer Architecture** — These rights `agent` It is not necessary under any appearance of the project.
4. Come in like `agent`, open **My Account → Security**.
5. Create a user token, for example `agent-readonly`.
6. The token isn't stored in this repository, it's not committed. It's placed on the Claude Code machine `~/.claude/secrets/sonar-readonly.token` (`chmod 600`), or transmitted through an environment variable `SONAR_TOKEN` before launching the script.

Use - script `sonar-report.sh` in the same folder:

Script file: [SonarQube.block-050.sh](scripts-SonarQube/SonarQube.block-050.sh).

```bash
preparation/3-sonarqube/sonar-report.sh notifyme-backend-dev
```

Prints Quality Gate status, key metrics and open issues without going to the web interface— `NotifyMe-Sonar-Skill.md`.

---

## 12. Connect the server to Jenkins

This section only connects Jenkins and SonarQube.Specific scanner, coverage format, project keys and Jenkinsfile stages are customized separately for each stack.

### 12.1. Installation of Jenkins plugin

At Jenkins, open:

```text
Manage Jenkins → Plugins → Available plugins
```

Find and install:

```text
SonarQube Scanner
```

`Docker Pipeline` SonarQube integration is optional. Scanner can run the project's build tool or a separate Docker container on Jenkins agent.

### 12.2. Save the token in Jenkins Credentials

Open:

```text
Manage Jenkins → Credentials → System → Global credentials → Add Credentials
```

Create:

```text
Kind:        Secret text
Secret:      token jenkins-sonar
ID:          sonarqube-jenkins-token
Description: SonarQube analysis token
```

### 12.3. Add a SonarQube server

Open:

```text
Manage Jenkins → System → SonarQube servers
```

Add a server:

```text
Name:                        SonarQube
Server URL:                  http://sonarqube:9000
Server authentication token: sonarqube-jenkins-token
```

Name `SonarQube` The URL intentionally uses the container name on the internal network rather than the LAN IP.

### 12.4. Check contact with Jenkins agent

On the Fedora server:

Script file: [SonarQube.block-051.sh](scripts-SonarQube/SonarQube.block-051.sh).

```bash
cd /srv/jenkins
```

Script file: [SonarQube.block-052.sh](scripts-SonarQube/SonarQube.block-052.sh).

```bash
sudo docker compose --profile agent exec jenkins-agent \
  curl -fsS http://sonarqube:9000/api/system/status
```

Expected JSON with Status `UP`.

If there is no agent in the image `curl`, perform an independent network verification:

Script file: [SonarQube.block-053.sh](scripts-SonarQube/SonarQube.block-053.sh).

```bash
sudo docker run --rm --network infrastructure curlimages/curl:8.16.0 \
  -fsS http://sonarqube:9000/api/system/status
```

### 12.5. Set up webhook for Quality Gate

The Jenkins Method `waitForQualityGate` After processing, SonarQube sends the result to Jenkins webhook.

First, generate and save a separate secret longer than 16 characters:

Script file: [SonarQube.block-054.sh](scripts-SonarQube/SonarQube.block-054.sh).

```bash
openssl rand -base64 32
```

Add it to Jenkins Credentials as `Secret text`, For example, with an ID:

```text
sonarqube-webhook-secret
```

Open SonarQube server settings in Jenkins **Advanced** and select this credential in the field **Webhook Secret**.

Then, in SonarQube, open:

```text
Administration → Configuration → Webhooks → Create
```

Fill in:

```text
Name:   Jenkins
URL:    http://jenkins:8080/sonarqube-webhook/
Secret: same webhook secret
```

`jenkins` This is not a user name for alias Fedora or a customer name for a LAN `jenkins` within a common Docker network `infrastructure`, similar to the address already used `postgres-main:5432`. There's no record in it `/etc/hosts`, Local DNS or additional Docker network aliases are not created for it.

On the outside of Docker, from a working computer, Jenkins still only opens on an approved LAN address `http://192.168.100.220:8080`. For container-to-container communication, the internal name is preferable: traffic does not go to the host port and does not depend on the LAN IP of the laptop.

Closing `/` In webhook, the URL is mandatory. Jenkins controller and SonarQube are already in the `infrastructure`, There is no need to publish an additional port.

After the first analysis, open the webhook and check the latest delivery: HTTP status should be `200`.

---

## 13. What will happen to the next Jenkinsfile

For each application, the pipeline must:

1. Make a full Git checkout, not a shallow clone;
2. to assemble the application;
3. Launch tests and create a coverage report;
4. select the project key `BRANCH_NAME` or `GIT_BRANCH`;
5. run a suitable scanner without `sonar.branch.name`;
6. cause `waitForQualityGate abortPipeline: true`;
7. Package/deploy only after a successful Quality Gate.

Minimum display:

```text
main -> <application>-main
dev  -> <application>-dev
branch-off -> check-in
```

The exact call depends on the project:

- Maven: `sonar:sonar`;
- Gradle: plugin `org.sonarqube`;
- .NET: `dotnet sonarscanner begin/build/test/end`;
- JavaScript/TypeScript and other stacks: SonarScanner CLI or corresponding scanner.

Do not add the token directly to the shell command or Jenkinsfile: it must be substituted by Jenkins Credentials`withSonarQubeEnv`.

---

## 14. Daily management

Script file: [SonarQube.block-055.sh](scripts-SonarQube/SonarQube.block-055.sh).

```bash
cd /srv/sonarqube
```

Status:

Script file: [SonarQube.block-056.sh](scripts-SonarQube/SonarQube.block-056.sh).

```bash
sudo docker compose ps
```

Script file: [SonarQube.block-057.sh](scripts-SonarQube/SonarQube.block-057.sh).

```bash
curl -fsS http://192.168.100.220:9000/api/system/status
```

Logs:

Script file: [SonarQube.block-058.sh](scripts-SonarQube/SonarQube.block-058.sh).

```bash
sudo docker compose logs --tail=200 sonarqube
```

Script file: [SonarQube.block-059.sh](scripts-SonarQube/SonarQube.block-059.sh).

```bash
sudo tail -n 200 /srv/sonarqube/logs/sonar.log
```

Script file: [SonarQube.block-060.sh](scripts-SonarQube/SonarQube.block-060.sh).

```bash
sudo tail -n 200 /srv/sonarqube/logs/web.log
```

Script file: [SonarQube.block-061.sh](scripts-SonarQube/SonarQube.block-061.sh).

```bash
sudo tail -n 200 /srv/sonarqube/logs/ce.log
```

Script file: [SonarQube.block-062.sh](scripts-SonarQube/SonarQube.block-062.sh).

```bash
sudo tail -n 200 /srv/sonarqube/logs/es.log
```

Restart:

Script file: [SonarQube.block-063.sh](scripts-SonarQube/SonarQube.block-063.sh).

```bash
sudo docker compose restart sonarqube
```

Stop and launch:

Script file: [SonarQube.block-064.sh](scripts-SonarQube/SonarQube.block-064.sh).

```bash
sudo docker compose stop
```

Script file: [SonarQube.block-065.sh](scripts-SonarQube/SonarQube.block-065.sh).

```bash
sudo docker compose start
```

Stop and remove only the container and the regular Compose network, saving bind-mounted data:

Script file: [SonarQube.block-066.sh](scripts-SonarQube/SonarQube.block-066.sh).

```bash
sudo docker compose down
```

> Don't use `docker compose down -v`, `docker volume prune` thoughtlessly `docker system prune`. The database resides in a separate PostgreSQL, but deleting Docker data could damage other infrastructure services.

Load:

Script file: [SonarQube.block-067.sh](scripts-SonarQube/SonarQube.block-067.sh).

```bash
sudo docker stats sonarqube --no-stream
```

Script file: [SonarQube.block-068.sh](scripts-SonarQube/SonarQube.block-068.sh).

```bash
sudo du -sh /srv/sonarqube/{data,extensions,logs}
```

---

## 15. Backup and recovery

### 15.1. What is the source of truth

Backup SonarQube – PostgreSQL database `sonarqube`. The Elasticsearch Index in `/srv/sonarqube/data` It is a derivative and can be rebuilt from DB.

Also retained are:

- `/srv/sonarqube/compose.yaml`;
- `/srv/sonarqube/.env`;
- `/srv/sonarqube/extensions`, If compatible third-party plugins are available later.

Logs and Elasticsearch index are not a mandatory part of backup.

### 15.2. Make a database dump

Create a dump in the existing PostgreSQL backups directory:

Script file: [SonarQube.block-069.sh](scripts-SonarQube/SonarQube.block-069.sh).

```bash
sudo sh -c 'docker exec postgres-main pg_dump \
  -U postgres \
  --format=custom \
  --create \
  sonarqube \
  > /srv/postgres-main/backups/sonarqube-$(date +%F-%H%M%S).dump'
```

Check the file:

Script file: [SonarQube.block-070.sh](scripts-SonarQube/SonarQube.block-070.sh).

```bash
sudo ls -lh /srv/postgres-main/backups/sonarqube-*.dump
```

Make a dump of roles if it is not already included in the general backup PostgreSQL:

Script file: [SonarQube.block-071.sh](scripts-SonarQube/SonarQube.block-071.sh).

```bash
sudo sh -c 'docker exec postgres-main pg_dumpall \
  -U postgres \
  --globals-only \
  > /srv/postgres-main/backups/globals-$(date +%F-%H%M%S).sql'
```

### 15.3. Maintain configuration

Script file: [SonarQube.block-072.sh](scripts-SonarQube/SonarQube.block-072.sh).

```bash
cd /srv/sonarqube
```

Script file: [SonarQube.block-073.sh](scripts-SonarQube/SonarQube.block-073.sh).

```bash
sudo tar -czf "/srv/sonarqube/backups/sonarqube-config-$(date +%F-%H%M%S).tar.gz" \
  compose.yaml .env extensions
```

backup `.env` It must remain encrypted or only be on a trusted medium with limited access.

Check the archive without unpacking:

Script file: [SonarQube.block-074.sh](scripts-SonarQube/SonarQube.block-074.sh).

```bash
sudo tar -tzf "$(sudo find /srv/sonarqube/backups -maxdepth 1 -name 'sonarqube-config-*.tar.gz' -printf '%T@ %p\n' | sort -nr | head -n1 | cut -d' ' -f2-)"
```

Complete recovery is performed in a separate procedure: stop SonarQube, restore role and database, return configuration/extensions, clear only the recoverable Elasticsearch index `data/es8`, then run SonarQube and wait for re-indexation. Before this operation, separately check the absolute path and the presence of fresh dump.

---

## 16. SonarQube Update

You can't replace the exact tag with `latest` You can’t update without a backup database.

Before the update:

1. Read release notes and update path;
2. Ensure that the new version supports PostgreSQL 17 and Java installed inside the image;
3. Check the compatibility of additional plugins;
4. Make and check the DBD dump;
5. retain `compose.yaml` and the exact tag.

Then:

Script file: [SonarQube.block-075.sh](scripts-SonarQube/SonarQube.block-075.sh).

```bash
cd /srv/sonarqube
```

Script file: [SonarQube.block-076.sh](scripts-SonarQube/SonarQube.block-076.sh).

```bash
sudo docker compose stop sonarqube
```

Script file: [SonarQube.block-077.sh](scripts-SonarQube/SonarQube.block-077.sh).

```bash
sudoedit /srv/sonarqube/compose.yaml
```

Script file: [SonarQube.block-078.sh](scripts-SonarQube/SonarQube.block-078.sh).

```bash
sudo docker compose pull
```

Script file: [SonarQube.block-079.sh](scripts-SonarQube/SonarQube.block-079.sh).

```bash
sudo docker compose up -d
```

Script file: [SonarQube.block-080.sh](scripts-SonarQube/SonarQube.block-080.sh).

```bash
sudo docker compose logs -f --tail=200 sonarqube
```

If the new version requires migration, open:

```text
http://192.168.100.220:9000/setup
```

After launch, check:

Script file: [SonarQube.block-081.sh](scripts-SonarQube/SonarQube.block-081.sh).

```bash
curl -fsS http://192.168.100.220:9000/api/system/status
```

Script file: [SonarQube.block-082.sh](scripts-SonarQube/SonarQube.block-082.sh).

```bash
curl -fsS http://192.168.100.220:9000/api/server/version
```

When transitioning between calendar years, Community Build may require an interim December version. Update path always double-check documentation before changing the tag.

---

## 17. Diagnostics

### 17.1. The container is immediately restarted

Script file: [SonarQube.block-083.sh](scripts-SonarQube/SonarQube.block-083.sh).

```bash
cd /srv/sonarqube
```

Script file: [SonarQube.block-084.sh](scripts-SonarQube/SonarQube.block-084.sh).

```bash
sudo docker compose ps -a
```

Script file: [SonarQube.block-085.sh](scripts-SonarQube/SonarQube.block-085.sh).

```bash
sudo docker compose logs --tail=300 sonarqube
```

Frequent causes:

- `vm.max_map_count` below `524288`;
- insufficient memory;
- bind mount directories are not available on UID `1000`;
- incorrect password or inaccessible database;
- container not connected to `infrastructure`;
- port `9000` I'm already busy.

### 17.2. Catalogue rights error

Script file: [SonarQube.block-086.sh](scripts-SonarQube/SonarQube.block-086.sh).

```bash
sudo ls -ldZ /srv/sonarqube/{data,extensions,logs}
```

Script file: [SonarQube.block-087.sh](scripts-SonarQube/SonarQube.block-087.sh).

```bash
sudo chown -R 1000:1000 /srv/sonarqube/{data,extensions,logs}
```

In Compose, bind mounts should have SELinux suffix `:Z`.

### 17.3. PostgreSQL connection error

Check DNS and TCP from the same network:

Script file: [SonarQube.block-088.sh](scripts-SonarQube/SonarQube.block-088.sh).

```bash
sudo docker run --rm --network infrastructure postgres:17-alpine \
  pg_isready -h postgres-main -p 5432 -U sonarqube -d sonarqube
```

Check that the value of the password in `.env` It matches the role's password. You can't log it into the chat room.

### 17.4. Web UI works, but health status works `unhealthy`

View the conclusion of the built-in check:

Script file: [SonarQube.block-089.sh](scripts-SonarQube/SonarQube.block-089.sh).

```bash
sudo docker inspect --format '{{json .State.Health}}' sonarqube
```

Script file: [SonarQube.block-090.sh](scripts-SonarQube/SonarQube.block-090.sh).

```bash
sudo docker exec sonarqube sh -c \
  'curl -fsS http://127.0.0.1:9000/api/system/status'
```

At the time of launch, the API naturally returns `STARTING`. After migration and launch, Elasticsearch is expected `UP`.

### 17.5. Jenkins doesn't see SonarQube

Script file: [SonarQube.block-091.sh](scripts-SonarQube/SonarQube.block-091.sh).

```bash
sudo docker network inspect infrastructure
```

Script file: [SonarQube.block-092.sh](scripts-SonarQube/SonarQube.block-092.sh).

```bash
sudo docker exec jenkins getent hosts sonarqube
```

Script file: [SonarQube.block-093.sh](scripts-SonarQube/SonarQube.block-093.sh).

```bash
sudo docker exec sonarqube getent hosts jenkins
```

Both containers must be present on the network. URL in Jenkins: `http://sonarqube:9000`, Webhook in SonarQube: `http://jenkins:8080/sonarqube-webhook/`.

### 17.6. Analysis loaded, but coverage is zero

SonarQube doesn't run tests instead of Jenkins:

- Tests are actually performed prior to scanner;
- coverage report created by workspace Jenkins agent;
- The scanner gets the right path to report;
- The report format is supported by the language analyzer;
- The path exists inside the same container/work directory where the scanner runs.

### 17.7. Quality Gate at Jenkins hovers

Check:

- plugin installed `SonarQube Scanner`;
- The Jenkins URL in webhook ends in `/sonarqube-webhook/`;
- Webhook Delivery Returns HTTP `200`;
- Secret is the same in SonarQube and Jenkins;
- `waitForQualityGate` It is performed after analysis and does not hold the build executor;
- Jenkins controller is available by SonarQube `jenkins` net `infrastructure`.

If Jenkins writes:

```text
The incoming webhook didn't match the configured webhook secret
Pipeline aborted due to failed webhook verification
```

The network connection is already working, but secret in SonarQube is not the same as Jenkins credential:

1. Fedora to execute `openssl rand -base64 32` And copy the value that's shown.
2. Update **Secret** Existing Jenkins Credential `sonarqube-webhook-secret`, retaining the old ID.
3. Check his selection in **Manage Jenkins → System → SonarQube installations → SonarQube → Advanced → Webhook Secret**.
4. V **SonarQube → Administration → Configuration → Webhooks** Update the secret webhook `Jenkins` The same is true for re-creating only this webhook.
5. Check that there is no second global or project webhook on the same URL with the old secret.
6. Run a new Jenkins build and check HTTP `200` The new webhook delivery.

`sonarqube-jenkins-token` It is designed to authenticate the scanner, not to verify the webhook.

---

## 18. Completion checkpoint

Installation is considered complete when the following is performed simultaneously:

- `vm.max_map_count >= 524288` and `fs.file-max >= 131072`;
- container `sonarqube` status `healthy`;
- `/api/system/status` return `UP`;
- The API version corresponds to the fixed Docker tag;
- Web UI opens on `http://192.168.100.220:9000`;
- password `admin` replaced;
- mandatory authentication is included;
- The server base URL is full;
- tech-user `jenkins-sonar` created without admin rights;
- The token is stored in Jenkins Credentials;
- Jenkins appeals to `http://sonarqube:9000`;
- Webhook is created with a secret URL and a final URL `/`;
- The first verified dump database was made `sonarqube`;
- After the Fedora reboot, the container returned to `healthy`.

Check after reboot:

Script file: [SonarQube.block-094.sh](scripts-SonarQube/SonarQube.block-094.sh).

```bash
sudo reboot
```

After reconnection:

Script file: [SonarQube.block-095.sh](scripts-SonarQube/SonarQube.block-095.sh).

```bash
sudo docker ps --filter name=sonarqube
```

Script file: [SonarQube.block-096.sh](scripts-SonarQube/SonarQube.block-096.sh).

```bash
curl -fsS http://192.168.100.220:9000/api/system/status
```

Script file: [SonarQube.block-097.sh](scripts-SonarQube/SonarQube.block-097.sh).

```bash
sudo docker compose -f /srv/sonarqube/compose.yaml logs --tail=100 sonarqube
```

Old Forgejo + Jenkins integration saved as [Deprecated Instruction CI/CD](../4-ci-cd-integration/%5BDeprecated%5D%20Jenkins%20-%20CI-CD-integration.md). A GitLab CI/CD target scheme will require a separate instruction with its own project keys, coverage, and Quality Gate verification.

---

## 19. Official sources

- [SonarQube Community Build: server host requirements](https://docs.sonarsource.com/sonarqube-community-build/server-installation/server-host-requirements)
- [Linux pre-installation requirements](https://docs.sonarsource.com/sonarqube-community-build/server-installation/pre-installation/linux)
- [Set up and start the Docker container](https://docs.sonarsource.com/sonarqube-community-build/server-installation/from-docker-image/set-up-and-start-container)
- [Installing the database](https://docs.sonarsource.com/sonarqube-community-build/server-installation/installing-the-database)
- [Docker Hub: official SonarQube tags](https://hub.docker.com/_/sonarqube/tags)
- [Analysis overview](https://docs.sonarsource.com/sonarqube-community-build/analyzing-source-code/analysis-overview)
- [Feature comparison](https://docs.sonarsource.com/sonarqube-community-build/feature-comparison-table)
- [Managing tokens](https://docs.sonarsource.com/sonarqube-community-build/user-guide/managing-tokens)
- [Configuring the server base URL](https://docs.sonarsource.com/sonarqube-community-build/instance-administration/server-base-url)
- [Backup and restore](https://docs.sonarsource.com/sonarqube-community-build/server-update-and-maintenance/maintenance/backup-and-restore)
- [Determine the update path](https://docs.sonarsource.com/sonarqube-community-build/server-update-and-maintenance/update/determine-path)
