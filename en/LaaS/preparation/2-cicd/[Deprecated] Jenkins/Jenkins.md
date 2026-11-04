# Jenkins: Install controller and local Docker-agent

> PowerShell/Bash blocks below are also saved in the `scripts-Jenkins` folder beside this document, linked before each block. These are individual instruction steps, not a single installer: follow the order, conditions, user account and working directory, and replace values as directed. To preserve variables between steps, run PowerShell files with `. 'full\path\file.ps1'` and Bash files with `source '/full/path/file.sh'` in the same session of the appropriate shell. Commands such as `exit`, SSH connections and entering WSL retain their original behavior; run subsequent steps in the shell specified in the text. Configuration, command output and other blocks are not scripts. Archived documents remain archived.

## 1. Objective and outcome chart

This instruction picks up Jenkins on a Fedora laptop `elitebook-server` for local pet projects.

Outline:

```text
Working computer
  |
  `-- HTTP: http://192.168.100.220:8080
                      |
                      v
              Jenkins controller
              executors: 0
              JENKINS_HOME:
              /srv/jenkins/home
                      |
                      | WebSocket inside Docker-network
                      v
              Jenkins Docker agent
              executors: 1
              workspace:
              /srv/jenkins/agent
                      |
                      | /var/run/docker.sock
                      v
              Docker daemon Fedora-host
                      |
                      +-- build containers
                      +-- Docker images
                      `-- local deploy

Docker network: infrastructure
  +-- Forgejo
  +-- Jenkins controller
  +-- Jenkins agent
  `-- SonarQube, later
```

The Jenkins controller stores configuration, credentials, plug-ins, and build history, but the pipeline itself does not.

This separation does not turn any assembly into a process with direct access to the `/var/jenkins_home`. Docker socket gets agent only.Port Jenkins for inbound agents `50000/tcp` WebSocket is not published or enabled: WebSocket works through a regular Jenkins HTTP port.

The data is stored on the Fedora host outside the containers:

```text
/srv/jenkins/home             JENKINS_HOME: configuration, plugins, jobs, credentials
/srv/jenkins/agent            workspace local build-agent
/srv/jenkins/backups          field-control backup-copy
/srv/jenkins/compose.yaml
/srv/jenkins/Dockerfile.agent
/srv/jenkins/.env             LAN IP, port, Docker GID and secret agent
```

Used by Jenkins `2.568.1 LTS` In Java 21, the controller version is fixed with an exact Docker tag `jenkins/jenkins:2.568.1-jdk21`. The local agent is based on the fixed version of the official inbound-agent `jenkins/inbound-agent:3384.v60d89463d9e0-1-jdk21`.

Instructions checked according to the official documentation relevant to the **August 4, 2026**.

> All commands are executed on the Fedora server via SSH `sudo`.

Summary table of host and container ports: [Register of Infrastructure Ports](../../../Ports.md).

---

## 2. Decisions adopted and security boundaries

### 2.1. Why Docker Compose and not RPM

Jenkins can be installed with Fedora/RPM, but in the current infrastructure, Docker Compose is selected:

- The same method of operation is already used for `postgres-main` and Forgejo;
- The Jenkins and Java versions are clearly fixed;
- `JENKINS_HOME` separated from the image;
- The controller and the agent are updated independently;
- Recovery does not depend on the state of the system RPM packet;
- Docker CLI is installed only in the agent image, not in the controller.

### 2.2. Why the Controller and the Agent Are Separated

The official documentation of Jenkins does not recommend building on built-in node. Pipeline code is able to run arbitrary processes, read available files and exhaust CPU/RAM:

```text
controller: 0 executors
agent:      1 executor
```

One executor is a safe start for a laptop. The second executor is added only after observing the CPU, RAM, temperature and disk I/O of real projects.

### 2.3. What does access to Docker socket mean

File `/var/run/docker.sock` It gives Jenkins agent virtually administrative access to Fedora. Pipeline with access to Docker can:

- Launch a privileged container;
- install the file system of the host;
- read or change the data of other containers;
- Stop infrastructure services;
- Get root-equivalent access to the server.

Therefore, the rules apply for this installation:

- Jenkins is only available from a trusted LAN, later a LAN/VPN;
- Self-registration of users is disabled;
- Anonymous access is off;
- The right to change jobs and Jenkinsfile is granted only to the server owner;
- Untrusted pull requests are not automatically collected;
- Secrets are stored in Jenkins Credentials, not Jenkinsfile;
- The controller does not receive a Docker socket;
- The pipeline deploy should refer only to the explicitly named Compose project;
- commands for mass removal of Docker containers and volumes in pipelines are prohibited.

The division into controller and agent protects `JENKINS_HOME` For a personal local CI, this is a deliberate compromise for the sake of Docker-based builds and deploys to the same server.

### 2.4. What is not included in the installation yet

This instruction does not configure:

- Forgejo webhook and specific jobs;
- Jenkinsfile pet projects;
- SonarQube and Quality Gate;
- Caddy and HTTPS;
- External access via VPN/VPS;
- automatic backup on schedule;
- Configuration as Code;
- container registry.

These layers are added after a successful Jenkins checkpoint.

---

## 3. Pre-installation checkpoint

### 3.1. Check time, disk and memory

Script file: [Jenkins.block-001.sh](scripts-Jenkins/Jenkins.block-001.sh).

```bash
hostnamectl
```

Script file: [Jenkins.block-002.sh](scripts-Jenkins/Jenkins.block-002.sh).

```bash
timedatectl
```

Script file: [Jenkins.block-003.sh](scripts-Jenkins/Jenkins.block-003.sh).

```bash
free -h
```

Script file: [Jenkins.block-004.sh](scripts-Jenkins/Jenkins.block-004.sh).

```bash
df -h / /srv /var/lib/docker
```

Expected:

- The server is Fedora headless;
- time zone— `Asia/Tbilisi`;
- RAM corresponds to the configuration of the laptop;
- loosely `150–200 GB`, as is customary in [Headless Server Baseline](../../../../Headless%20Server%20Baseline.md);
- The file system is not more than 85-90% full.

Jenkins controller itself is not a heavy-duty service, with workspaces, build history, artifacts, Docker images, and build cache creating the bulk of the drive's growth.

### 3.2. Check the LAN IP and port

Script file: [Jenkins.block-005.sh](scripts-Jenkins/Jenkins.block-005.sh).

```bash
ip -br -4 addr
```

For the current server is used:

```text
192.168.100.220
```

Check that the port `8080/tcp` free:

Script file: [Jenkins.block-006.sh](scripts-Jenkins/Jenkins.block-006.sh).

```bash
sudo ss -lntp | grep -E ':8080\b' || true
```

Check out Docker's publications:

Script file: [Jenkins.block-007.sh](scripts-Jenkins/Jenkins.block-007.sh).

```bash
sudo docker ps --format 'table {{.Names}}\t{{.Ports}}'
```

If the port is busy, stop and identify the owner.Do not change Jenkins to a random port without simultaneously updating [Ports.md](../../../Ports.md).

It is desirable to fix `192.168.100.220` behind a laptop in the router's DHCP settings.

### 3.3. Check out Docker prerequisites

Instructions must be completed before Jenkins is installed [Docker Engine: Installation and Inspection](../../0-server-initial/Docker.md).

Script file: [Jenkins.block-008.sh](scripts-Jenkins/Jenkins.block-008.sh).

```bash
sudo docker version
```

Script file: [Jenkins.block-009.sh](scripts-Jenkins/Jenkins.block-009.sh).

```bash
sudo docker compose version
```

Script file: [Jenkins.block-010.sh](scripts-Jenkins/Jenkins.block-010.sh).

```bash
sudo docker buildx version
```

Script file: [Jenkins.block-011.sh](scripts-Jenkins/Jenkins.block-011.sh).

```bash
sudo systemctl is-enabled docker
```

Script file: [Jenkins.block-012.sh](scripts-Jenkins/Jenkins.block-012.sh).

```bash
sudo systemctl is-active docker
```

Expected:

- Docker shows Client and Server sections;
- Compose and Buildx are available;
- `docker.service` — `enabled` and `active`.

### 3.4. Check out the Docker infrastructure network

Network `infrastructure` It is already created during installation `postgres-main` It's used by Forgejo.

Script file: [Jenkins.block-013.sh](scripts-Jenkins/Jenkins.block-013.sh).

```bash
sudo docker network inspect infrastructure >/dev/null && echo infrastructure-network-ok
```

Script file: [Jenkins.block-014.sh](scripts-Jenkins/Jenkins.block-014.sh).

```bash
sudo docker network inspect infrastructure --format '{{.Internal}}'
```

Expected:

```text
infrastructure-network-ok
true
```

Don't create a second network with a similar name. Jenkins Compose connects to an existing network as a network `external`.

### 3.5. Check out Forgejo

Forgejo is not a technical prerequisite for running UI Jenkins, but must be available before setting up the first pipeline.

Script file: [Jenkins.block-015.sh](scripts-Jenkins/Jenkins.block-015.sh).

```bash
cd /srv/forgejo && sudo docker compose ps
```

Script file: [Jenkins.block-016.sh](scripts-Jenkins/Jenkins.block-016.sh).

```bash
curl -sS -o /dev/null -w 'HTTP %{http_code}\n' http://192.168.100.220:3000/
```

Permissible HTTP code— `200`, `302` or `303`.

---

## 4. Create Jenkins catalogs

Script file: [Jenkins.block-017.sh](scripts-Jenkins/Jenkins.block-017.sh).

```bash
sudo mkdir -p /srv/jenkins/home /srv/jenkins/agent /srv/jenkins/backups
```

Jenkins Images Use UID/GID `1000:1000`:

Script file: [Jenkins.block-018.sh](scripts-Jenkins/Jenkins.block-018.sh).

```bash
sudo chown -R 1000:1000 /srv/jenkins/home /srv/jenkins/agent
```

Script file: [Jenkins.block-019.sh](scripts-Jenkins/Jenkins.block-019.sh).

```bash
sudo chmod 750 /srv/jenkins/home /srv/jenkins/agent
```

Leave the backup directory under root control:

Script file: [Jenkins.block-020.sh](scripts-Jenkins/Jenkins.block-020.sh).

```bash
sudo chown root:root /srv/jenkins/backups
```

Script file: [Jenkins.block-021.sh](scripts-Jenkins/Jenkins.block-021.sh).

```bash
sudo chmod 700 /srv/jenkins/backups
```

Check:

Script file: [Jenkins.block-022.sh](scripts-Jenkins/Jenkins.block-022.sh).

```bash
sudo ls -ld /srv/jenkins /srv/jenkins/home /srv/jenkins/agent /srv/jenkins/backups
```

Do not use the same directory for `JENKINS_HOME` and a workspace agent.

---

## 5. Create local parameters

### 5.1. Find out the GID Docker socket

Script file: [Jenkins.block-023.sh](scripts-Jenkins/Jenkins.block-023.sh).

```bash
sudo stat -c '%g %G %n' /var/run/docker.sock
```

Remember the first number. Example:

```text
994 docker /var/run/docker.sock
```

The number on a particular server may be different. It is added by the agent as a supplemental group to the user `jenkins` You can access Docker daemon without running an agent from root.

If Docker is reinstalled or the group has changed, the value must be re-checked and the agent container recreated.

### 5.2. Create `/srv/jenkins/.env`

Script file: [Jenkins.block-024.sh](scripts-Jenkins/Jenkins.block-024.sh).

```bash
sudoedit /srv/jenkins/.env
```

Insert, replace `DOCKER_GID` by the actual number:

```dotenv
JENKINS_HOST=192.168.100.220
JENKINS_PORT=8080
DOCKER_GID=994
JENKINS_AGENT_SECRET=CHANGE_AFTER_NODE_CREATION
TZ=Asia/Tbilisi
```

At this stage `JENKINS_AGENT_SECRET` The real secret will appear when the node is created through Jenkins UI in Section 11.

Rules:

- `JENKINS_HOST` — the actual LAN IP laptop, not `0.0.0.0`;
- `JENKINS_PORT` — host port Fedora;
- Inside the container, Jenkins continues to listen `8080`;
- don't add gaps around `=`;
- leave out `.env` in Git;
- Do not display the full file after an agent secret appears.

Close the file:

Script file: [Jenkins.block-025.sh](scripts-Jenkins/Jenkins.block-025.sh).

```bash
sudo chmod 600 /srv/jenkins/.env
```

Script file: [Jenkins.block-026.sh](scripts-Jenkins/Jenkins.block-026.sh).

```bash
sudo stat -c '%a %U:%G %n' /srv/jenkins/.env
```

Expected:

```text
600 root:root /srv/jenkins/.env
```

---

## 6. Create a local Docker-agent image

Controller uses an official image without a Docker CLI. For an agent, a small derivative image is created with Git, Docker CLI, Buildx, Compose, `curl` and `jq`.

Script file: [Jenkins.block-027.sh](scripts-Jenkins/Jenkins.block-027.sh).

```bash
sudoedit /srv/jenkins/Dockerfile.agent
```

Insert the whole thing:

```dockerfile
FROM jenkins/inbound-agent:3384.v60d89463d9e0-1-jdk21

USER root

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        git \
        gnupg \
        jq \
        lsb-release \
    && install -m 0755 -d /etc/apt/keyrings \
    && curl -fsSL https://download.docker.com/linux/debian/gpg \
        -o /etc/apt/keyrings/docker.asc \
    && chmod a+r /etc/apt/keyrings/docker.asc \
    && echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian $(. /etc/os-release && echo "$VERSION_CODENAME") stable" \
        > /etc/apt/sources.list.d/docker.list \
    && apt-get update \
    && apt-get install -y --no-install-recommends \
        docker-buildx-plugin \
        docker-ce-cli \
        docker-compose-plugin \
    && rm -rf /var/lib/apt/lists/*

USER jenkins
```

This Dockerfile:

- Docker daemon does not run inside the agent;
- establishes only the client;
- Executing an agent from an unprivileged user `jenkins`;
- accesses Docker daemon Fedora via a socket connected to Compose;
- It does not contain credentials and can be saved to backup.

Check the rights:

Script file: [Jenkins.block-028.sh](scripts-Jenkins/Jenkins.block-028.sh).

```bash
sudo chown root:root /srv/jenkins/Dockerfile.agent
```

Script file: [Jenkins.block-029.sh](scripts-Jenkins/Jenkins.block-029.sh).

```bash
sudo chmod 644 /srv/jenkins/Dockerfile.agent
```

---

## 7. Create a Docker Compose configuration

Script file: [Jenkins.block-030.sh](scripts-Jenkins/Jenkins.block-030.sh).

```bash
sudoedit /srv/jenkins/compose.yaml
```

Insert the whole thing:

```yaml
name: jenkins

services:
  jenkins:
    image: jenkins/jenkins:2.568.1-jdk21
    container_name: jenkins
    restart: unless-stopped
    stop_grace_period: 2m
    user: "1000:1000"
    environment:
      TZ: ${TZ:-Asia/Tbilisi}
      JENKINS_JAVA_OPTS: >-
        -Xms512m
        -Xmx2g
        -XX:+UseG1GC
        -Duser.timezone=${TZ:-Asia/Tbilisi}
    volumes:
      - /srv/jenkins/home:/var/jenkins_home:Z
      - /etc/localtime:/etc/localtime:ro
    ports:
      - "${JENKINS_HOST:?set JENKINS_HOST in .env}:${JENKINS_PORT:?set JENKINS_PORT in .env}:8080"
    healthcheck:
      test: ["CMD-SHELL", "curl -fsS http://127.0.0.1:8080/login >/dev/null || exit 1"]
      interval: 15s
      timeout: 5s
      retries: 30
      start_period: 90s
    mem_limit: 3g
    cpus: 2.0
    logging:
      driver: local
      options:
        max-size: 20m
        max-file: "5"
    networks:
      - jenkins
      - infrastructure

  jenkins-agent:
    profiles:
      - agent
    build:
      context: /srv/jenkins
      dockerfile: Dockerfile.agent
      network: host
    image: local/jenkins-agent:3384-jdk21-docker
    container_name: jenkins-agent
    restart: unless-stopped
    init: true
    user: "1000:1000"
    depends_on:
      jenkins:
        condition: service_healthy
    environment:
      TZ: ${TZ:-Asia/Tbilisi}
      JENKINS_URL: http://jenkins:8080/
      JENKINS_AGENT_NAME: docker-agent
      JENKINS_AGENT_WORKDIR: /srv/jenkins/agent
      JENKINS_SECRET: ${JENKINS_AGENT_SECRET}
      JENKINS_WEB_SOCKET: "true"
      JENKINS_JAVA_OPTS: -Duser.timezone=${TZ:-Asia/Tbilisi}
    group_add:
      - "${DOCKER_GID:?set DOCKER_GID in .env}"
    volumes:
      - /srv/jenkins/agent:/srv/jenkins/agent
      - /var/run/docker.sock:/var/run/docker.sock
      - /etc/localtime:/etc/localtime:ro
    security_opt:
      - label=disable
    mem_limit: 2g
    cpus: 2.0
    logging:
      driver: local
      options:
        max-size: 20m
        max-file: "5"
    networks:
      - jenkins
      - infrastructure

networks:
  jenkins:
    name: jenkins
    driver: bridge
  infrastructure:
    external: true
    name: infrastructure
```

Why does an agent use the same path `/srv/jenkins/agent` inside the container and on the Fedora host: Docker Pipeline runs build containers through the daemon host and must mount workspace along a path that exists simultaneously in the agent and on the host. Different paths would lead to empty or inaccessible workspace inside the build container.

Parameter `build.network: host` applies only `RUN`-On this Fedora server, it allows BuildKit to use the host's working DNS when loading Debian and Docker CLI packets. The launched agent does not use the host network and remains in the networks `jenkins` and `infrastructure`.

Why is the agent listed `label=disable`: SELinux on Fedora generally prohibits the container from accessing the system Docker socket `/var/run/docker.sock` through `:Z`. For agent SELinux, the label is explicitly disabled; this container already has root-equivalent access via the Docker API. The Controller remains under normal SELinux isolation.

Restrictions `mem_limit` and `cpus` They do not limit the build containers that the agent runs through Docker socket, but build containers should be limited in Jenkinsfile.

Close the Compose file from accidental change:

Script file: [Jenkins.block-031.sh](scripts-Jenkins/Jenkins.block-031.sh).

```bash
sudo chown root:root /srv/jenkins/compose.yaml
```

Script file: [Jenkins.block-032.sh](scripts-Jenkins/Jenkins.block-032.sh).

```bash
sudo chmod 600 /srv/jenkins/compose.yaml
```

Check the configuration without inferring substituted values:

Script file: [Jenkins.block-033.sh](scripts-Jenkins/Jenkins.block-033.sh).

```bash
cd /srv/jenkins
```

Script file: [Jenkins.block-034.sh](scripts-Jenkins/Jenkins.block-034.sh).

```bash
sudo docker compose config --quiet
```

Script file: [Jenkins.block-035.sh](scripts-Jenkins/Jenkins.block-035.sh).

```bash
sudo docker compose --profile agent config --quiet
```

Both commands must be completed without withdrawal or error.

> Do not `sudo docker compose --profile agent config` without `--quiet` after the addition of this `JENKINS_AGENT_SECRET`: The full output contains a secret agent.

Check that the LAN IP is from `.env` exists on the server:

Script file: [Jenkins.block-036.sh](scripts-Jenkins/Jenkins.block-036.sh).

```bash
sudo awk -F= '$1 == "JENKINS_HOST" {print $2}' /srv/jenkins/.env | xargs -I{} ip -4 addr show to {}/32
```

An empty result means an incorrect IP.

---

## 8. Run the Jenkins Controller

### 8.1. Download the image

Script file: [Jenkins.block-037.sh](scripts-Jenkins/Jenkins.block-037.sh).

```bash
cd /srv/jenkins
```

Script file: [Jenkins.block-038.sh](scripts-Jenkins/Jenkins.block-038.sh).

```bash
sudo docker compose pull jenkins
```

### 8.2. Run only the controller

Until a secret agent is created, a profile `agent` not include:

Script file: [Jenkins.block-039.sh](scripts-Jenkins/Jenkins.block-039.sh).

```bash
sudo docker compose up -d jenkins
```

### 8.3. Check status

Script file: [Jenkins.block-040.sh](scripts-Jenkins/Jenkins.block-040.sh).

```bash
sudo docker compose ps
```

The first launch and initialization of the plugins can take several minutes `healthy`:

Script file: [Jenkins.block-041.sh](scripts-Jenkins/Jenkins.block-041.sh).

```bash
sudo docker inspect --format '{{.State.Health.Status}}' jenkins
```

Check out the latest magazines:

Script file: [Jenkins.block-042.sh](scripts-Jenkins/Jenkins.block-042.sh).

```bash
sudo docker compose logs --tail=150 jenkins
```

There should be no cyclical restart, `Permission denied`, `No space left on device` Java OutOfMemoryError.

Check the version:

Script file: [Jenkins.block-043.sh](scripts-Jenkins/Jenkins.block-043.sh).

```bash
sudo docker compose exec jenkins java -jar /usr/share/jenkins/jenkins.war --version
```

Expected:

```text
2.568.1
```

### 8.4. Check HTTP on the server

Script file: [Jenkins.block-044.sh](scripts-Jenkins/Jenkins.block-044.sh).

```bash
JENKINS_HOST=$(sudo sed -n 's/^JENKINS_HOST=//p' /srv/jenkins/.env)
```

Script file: [Jenkins.block-045.sh](scripts-Jenkins/Jenkins.block-045.sh).

```bash
JENKINS_PORT=$(sudo sed -n 's/^JENKINS_PORT=//p' /srv/jenkins/.env)
```

Script file: [Jenkins.block-046.sh](scripts-Jenkins/Jenkins.block-046.sh).

```bash
curl -sS -o /dev/null -w 'HTTP %{http_code}\n' "http://${JENKINS_HOST}:${JENKINS_PORT}/login"
```

Permissible result – HTTP `200` redirect `302/303`.

---

## 9. Check access from the local network

On a working computer, run in PowerShell:

Script file: [Jenkins.block-047.ps1](scripts-Jenkins/Jenkins.block-047.ps1).

```powershell
Test-NetConnection 192.168.100.220 -Port 8080
```

Expected:

```text
TcpTestSucceeded : True
```

Then open:

```text
http://192.168.100.220:8080
```

If HTTP verification on the server is successful, but the working computer is not connected, check the firewalld:

Script file: [Jenkins.block-048.sh](scripts-Jenkins/Jenkins.block-048.sh).

```bash
sudo firewall-cmd --get-active-zones
```

Script file: [Jenkins.block-049.sh](scripts-Jenkins/Jenkins.block-049.sh).

```bash
sudo firewall-cmd --list-all
```

If `8080/tcp` If you lock it, add it only to the active zone of the home LAN interface `FedoraWorkstation`; use the actual area:

Script file: [Jenkins.block-050.sh](scripts-Jenkins/Jenkins.block-050.sh).

```bash
sudo firewall-cmd --permanent --zone=FedoraWorkstation --add-port=8080/tcp
```

Script file: [Jenkins.block-051.sh](scripts-Jenkins/Jenkins.block-051.sh).

```bash
sudo firewall-cmd --reload
```

Script file: [Jenkins.block-052.sh](scripts-Jenkins/Jenkins.block-052.sh).

```bash
sudo firewall-cmd --zone=FedoraWorkstation --list-ports
```

Do not configure port forwarding for `8080` Don't open Jenkins on the Internet over HTTP.

---

## 10. Perform the initial setting in the browser

### 10.1. Get an initial admin password

On the Fedora server:

Script file: [Jenkins.block-053.sh](scripts-Jenkins/Jenkins.block-053.sh).

```bash
sudo docker compose -f /srv/jenkins/compose.yaml exec jenkins cat /var/jenkins_home/secrets/initialAdminPassword
```

Copy the value, paste it on the page **Unlock Jenkins** and do not save in Git or project notes.

### 10.2. Install a minimum set of plugins

On the page **Customize Jenkins** choose **Select plugins to install**.

In the initial setup, you must select the basic plugins available:

```text
Pipeline
Git
Credentials Binding
```

The remaining plugins can be selected in the wizard, if they are displayed, or installed immediately after the creation of the administrator **Manage Jenkins → Plugins → Available plugins**:

```text
Docker Pipeline
Workspace Cleanup
Timestamper
Build Timeout
```

Jenkins will automatically set the required dependencies for the selected plugins.

The Initial Configuration wizard may not show the entire update center directory **Docker Pipeline** Do not block the installation of Jenkins: end the setup with `Pipeline`, `Git` and `Credentials Binding`, Enter the UI and search for plugin by name or ID:

```text
Name: Docker Pipeline
ID:   docker-workflow
```

Not to be confused with plugin **Docker** ID `docker-plugin`. `docker-workflow` Adds Pipeline designs `agent { docker { ... } }`, `docker.image(...)` and related steps. `docker-plugin` Designed for dynamic creation of Jenkins agents through Docker Cloud and for selected permanent architecture `docker-agent` It's not necessary.

To run the controller, connect the permanent agent and smoke test from section 12 `Docker Pipeline` Not required: Smoke test causes Docker CLI `sh`-Plugin can be installed before the development of the first true Jenkinsfile.

Until unnecessarily installed:

```text
Blue Ocean
Kubernetes
GitHub Branch Source
GitLab
SonarQube Scanner
email integrations
cloud agents
large UI/theme bundles
```

SonarQube Scanner, Generic Webhook Trigger and possible Forgejo/Gitea integration are added together with the corresponding task when the exact pipeline flow is understood.

If the desired plugin is not displayed after the setup:

1. open up **Manage Jenkins → Plugins → Advanced settings**;
2. Update the update center data via **Check now**, if the button is available;
3. reload the page **Available plugins**;
4. Look for the exact ID, for example `docker-workflow`.

Empty list of Available plugins along with message `This Jenkins instance appears to be offline` means a problem with DNS or outgoing HTTPS from the Jenkins container, in which case, check the controller logs and access to `https://updates.jenkins.io`, instead of loading `.hpi/.jpi` from unofficial sites.

### 10.3. Create the first administrator

Create a separate local Jenkins user:

```text
Username: personal name
Password: unique long password
Full name: name-name
Email: Real address or local technical address
```

Do not use the password Fedora, Forgejo, PostgreSQL or Enterprise Jenkins.

Save the password in the password manager.

### 10.4. Indicate Jenkins URL

In the first phase:

```text
Jenkins URL: http://192.168.100.220:8080/
```

After the introduction of Caddy, the URL will be replaced by a local HTTPS/HTTP address, for example `https://ci.local/` Or another approved domain.

### 10.5. Check basic security

Open **Manage Jenkins → Security** And check it out:

```text
Security Realm: Jenkins' own user database
Allow users to sign up: switched off
Authorization: Logged-in users can do anything
Allow anonymous read access: switched off
CSRF Protection: included
TCP port for inbound agents: Disabled
Agent → Controller Access Control: switched on and off
```

For a single owner, the option `Logged-in users can do anything` When other users appear, switch to the Matrix Authorization Strategy and issue minimum rights.

Do not include anonymous read: build logs may contain internal URLs, repository names, and diagnostic data.

### 10.6. Check out plugin warnings

Open:

```text
Manage Jenkins → System Information
Manage Jenkins → Plugins → Installed plugins
Manage Jenkins → Manage Old Data
```

The homepage should not include unread security warnings about Jenkins core or plugins.

---

## 11. Create a local Docker-agent

### 11.1. Create a node in Jenkins

In the browser, open:

```text
Manage Jenkins → Nodes → New Node
```

Specify:

```text
Node name:             docker-agent
Type:                  Permanent Agent
Number of executors:   1
Remote root directory: /srv/jenkins/agent
Labels:                linux docker local
Usage:                 Only build jobs with label expressions matching this node
Launch method:         Launch agent by connecting it to the controller
```

Save it. Node will be expected `offline`.

Open the page `docker-agent`. Jenkins will show you a secret and an example connection command `-secret` or a value expressly designated as secret.

### 11.2. Record an agent secret

Script file: [Jenkins.block-054.sh](scripts-Jenkins/Jenkins.block-054.sh).

```bash
sudoedit /srv/jenkins/.env
```

Replace:

```dotenv
JENKINS_AGENT_SECRET=CHANGE_AFTER_NODE_CREATION
```

on:

```dotenv
JENKINS_AGENT_SECRET=Significance_Iz_JENKINS
```

Re-check the rights without displaying the content:

Script file: [Jenkins.block-055.sh](scripts-Jenkins/Jenkins.block-055.sh).

```bash
sudo chmod 600 /srv/jenkins/.env
```

Script file: [Jenkins.block-056.sh](scripts-Jenkins/Jenkins.block-056.sh).

```bash
sudo stat -c '%a %U:%G %n' /srv/jenkins/.env
```

### 11.3. Collect an agent image

Script file: [Jenkins.block-057.sh](scripts-Jenkins/Jenkins.block-057.sh).

```bash
cd /srv/jenkins
```

Script file: [Jenkins.block-058.sh](scripts-Jenkins/Jenkins.block-058.sh).

```bash
sudo docker compose --profile agent build --pull jenkins-agent
```

If the assembly ends with a message:

```text
Temporary failure resolving 'deb.debian.org'
```

First, check the Fedora DNS host:

Script file: [Jenkins.block-059.sh](scripts-Jenkins/Jenkins.block-059.sh).

```bash
getent ahosts deb.debian.org
```

Then check the regular container on the Jenkins network:

Script file: [Jenkins.block-060.sh](scripts-Jenkins/Jenkins.block-060.sh).

```bash
sudo docker run --rm --network jenkins jenkins/inbound-agent:3384.v60d89463d9e0-1-jdk21 getent ahosts deb.debian.org
```

If both commands return IP addresses, repeat the Compose build `compose.yaml` at `jenkins-agent.build` The parameter must be present:

```yaml
network: host
```

If the DNS does not already work on the Fedora host, do not mask the problem with a public DNS inside the same container: first fix the system DNS / NetworkManager `jenkins` — No, collect before changing Docker daemon:

Script file: [Jenkins.block-061.sh](scripts-Jenkins/Jenkins.block-061.sh).

```bash
cat /etc/resolv.conf
```

Script file: [Jenkins.block-062.sh](scripts-Jenkins/Jenkins.block-062.sh).

```bash
sudo docker network inspect jenkins
```

Script file: [Jenkins.block-063.sh](scripts-Jenkins/Jenkins.block-063.sh).

```bash
sudo docker run --rm jenkins/inbound-agent:3384.v60d89463d9e0-1-jdk21 cat /etc/resolv.conf
```

Do not publish content `/srv/jenkins/.env` Diagnosing DNS.

Check the installed tools without running a permanent agent:

Script file: [Jenkins.block-064.sh](scripts-Jenkins/Jenkins.block-064.sh).

```bash
sudo docker run --rm local/jenkins-agent:3384-jdk21-docker docker --version
```

Script file: [Jenkins.block-065.sh](scripts-Jenkins/Jenkins.block-065.sh).

```bash
sudo docker run --rm local/jenkins-agent:3384-jdk21-docker git --version
```

### 11.4. Launch an agent

Script file: [Jenkins.block-066.sh](scripts-Jenkins/Jenkins.block-066.sh).

```bash
sudo docker compose --profile agent up -d jenkins-agent
```

Script file: [Jenkins.block-067.sh](scripts-Jenkins/Jenkins.block-067.sh).

```bash
sudo docker compose --profile agent ps
```

Script file: [Jenkins.block-068.sh](scripts-Jenkins/Jenkins.block-068.sh).

```bash
sudo docker compose --profile agent logs --tail=100 jenkins-agent
```

Logs are expected to report a successful WebSocket connection and agent readiness:

```text
403
Unknown client name
provided port is not reachable
Permission denied
```

UI node `docker-agent` should `online`.

### 11.5. Check the Docker from the agent

Script file: [Jenkins.block-069.sh](scripts-Jenkins/Jenkins.block-069.sh).

```bash
sudo docker compose --profile agent exec jenkins-agent docker version
```

Output must include Client and Server.

Script file: [Jenkins.block-070.sh](scripts-Jenkins/Jenkins.block-070.sh).

```bash
sudo docker compose --profile agent exec jenkins-agent docker compose version
```

Script file: [Jenkins.block-071.sh](scripts-Jenkins/Jenkins.block-071.sh).

```bash
sudo docker compose --profile agent exec jenkins-agent docker buildx version
```

Script file: [Jenkins.block-072.sh](scripts-Jenkins/Jenkins.block-072.sh).

```bash
sudo docker compose --profile agent exec jenkins-agent id
```

If Docker returns `permission denied` on socket:

1. Get the GID back through again `sudo stat -c '%g' /var/run/docker.sock`;
2. correct `DOCKER_GID` into `/srv/jenkins/.env`;
3. Recreate only the agent:

Script file: [Jenkins.block-073.sh](scripts-Jenkins/Jenkins.block-073.sh).

```bash
cd /srv/jenkins && sudo docker compose --profile agent up -d --force-recreate jenkins-agent
```

Do not run an agent from root as a bypass of the problem.

### 11.6. Disable executors built-in node

After `docker-agent` became online:

```text
Manage Jenkins
  → Nodes
  → Built-In Node
  → Configure
  → Number of executors: 0
```

Save it.

Check on dashboard:

```text
Built-In Node: 0 executors
docker-agent:  1 executor, online
```

Do not leave built-in node with executor "just in case." If the agent is broken, you need to fix the agent, rather than transfer builds to credentials and controller data.

---

## 12. Minimum Smoke Test Agent

Before creating a real pipeline, it is useful to check the node of a separate temporary Pipeline job.

At Jenkins, create:

```text
New Item
Name: jenkins-agent-smoke-test
Type: Pipeline
```

Temporarily insert Pipeline script:

```groovy
pipeline {
    agent { label 'docker' }

    options {
        timeout(time: 5, unit: 'MINUTES')
        timestamps()
    }

    stages {
        stage('Agent') {
            steps {
                sh 'id'
                sh 'java -version'
                sh 'git --version'
            }
        }

        stage('Docker') {
            steps {
                sh 'docker version'
                sh 'docker compose version'
                sh 'docker buildx version'
            }
        }

        stage('Ephemeral container') {
            steps {
                sh 'docker run --rm hello-world'
            }
        }
    }
}
```

Launch **Build Now**.

The criteria for success:

- the job is performed on `docker-agent`;
- `id`, Java and Git work;
- Docker shows Client and Server;
- `hello-world` completed successfully;
- Work is not performed on built-in node;
- After work, there is no container `hello-world`.

After checking, delete the temporary job or leave it off as diagnostic. Don't add credentials to it.

---

## 13. Check the network connections within the infrastructure

### 13.1. Check out Forgejo from Agent

Script file: [Jenkins.block-074.sh](scripts-Jenkins/Jenkins.block-074.sh).

```bash
sudo docker compose -f /srv/jenkins/compose.yaml --profile agent exec jenkins-agent curl -sS -o /dev/null -w 'HTTP %{http_code}\n' http://forgejo:3000/
```

The acceptable outcome is— `200`, `302` or `303`.

### 13.2. Check the controller from the agent

Script file: [Jenkins.block-075.sh](scripts-Jenkins/Jenkins.block-075.sh).

```bash
sudo docker compose -f /srv/jenkins/compose.yaml --profile agent exec jenkins-agent curl -sS -o /dev/null -w 'HTTP %{http_code}\n' http://jenkins:8080/login
```

Expected `200` Or redirect.

### 13.3. Check the permission of names

Script file: [Jenkins.block-076.sh](scripts-Jenkins/Jenkins.block-076.sh).

```bash
sudo docker compose -f /srv/jenkins/compose.yaml --profile agent exec jenkins-agent getent hosts jenkins forgejo postgres-main
```

Availability of an address `postgres-main` Confirms shared network, but Jenkins should not use role `postgres`, An administrative password or a Forgejo database.

Later, SonarQube will connect to the same network with its own name and a separate database `http://sonarqube:9000`, SonarQube sends Quality Gate webhook to `http://jenkins:8080/sonarqube-webhook/`.

---

## 14. Configure the basic operation of Jenkins

### 14.1. Limiting Build History

For each future job, include **Discard old builds**:

```text
Days to keep builds:       30
Max # of builds to keep:   20
Max # of builds with artifacts to keep: 10
```

Specific values can be reduced for frequently launched jobs.

In Declarative Jenkinsfile, additionally use:

```groovy
options {
    buildDiscarder(logRotator(
        numToKeepStr: '20',
        artifactNumToKeepStr: '10'
    ))
    disableConcurrentBuilds()
    timeout(time: 30, unit: 'MINUTES')
    timestamps()
}
```

### 14.2. Limiting workspace

At the end of the pipeline, use `deleteDir()` Do not remove shared caches simultaneously with each build without a separate solution.

Check:

Script file: [Jenkins.block-077.sh](scripts-Jenkins/Jenkins.block-077.sh).

```bash
sudo du -sh /srv/jenkins/home /srv/jenkins/agent
```

Script file: [Jenkins.block-078.sh](scripts-Jenkins/Jenkins.block-078.sh).

```bash
sudo docker system df
```

Do not perform automatically:

```text
docker system prune -a
```

```text
docker volume prune
```

```text
docker builder prune -a
```

These commands can remove images, cache, and volumes of other projects.

### 14.3. Credentials

Add all the secrets through:

```text
Manage Jenkins → Credentials → System → Global credentials
```

Rules:

- SSH private key — `SSH Username with private key`;
- API token — `Secret text`;
- login/password— `Username with password`;
- The credential identifier must not contain the secret itself;
- leave out `params`, `env` and the URL with the entire credentials;
- Do not store tokens in Jenkinsfile;
- Forgejo token, Sonar token and deploy credentials must be different;
- Jenkins administrative credentials are not used in the pipeline.

### 14.4. Check the load

On Fedora:

Script file: [Jenkins.block-079.sh](scripts-Jenkins/Jenkins.block-079.sh).

```bash
sudo docker stats --no-stream jenkins jenkins-agent
```

Script file: [Jenkins.block-080.sh](scripts-Jenkins/Jenkins.block-080.sh).

```bash
free -h
```

Script file: [Jenkins.block-081.sh](scripts-Jenkins/Jenkins.block-081.sh).

```bash
df -h /srv /var/lib/docker
```

Script file: [Jenkins.block-082.sh](scripts-Jenkins/Jenkins.block-082.sh).

```bash
sudo journalctl -u docker --since '1 hour ago' --no-pager
```

First projects run sequentially with one executor.

---

## 15. Perform the first manual backup

Jenkins backup should include `JENKINS_HOME`. Workspace agent and Docker build cache are considered recoverable and are not included in the mandatory backup.

For the agreed first copy, stop the agent and controller:

Script file: [Jenkins.block-083.sh](scripts-Jenkins/Jenkins.block-083.sh).

```bash
cd /srv/jenkins
```

Script file: [Jenkins.block-084.sh](scripts-Jenkins/Jenkins.block-084.sh).

```bash
sudo docker compose --profile agent stop jenkins-agent
```

Script file: [Jenkins.block-085.sh](scripts-Jenkins/Jenkins.block-085.sh).

```bash
sudo docker compose stop jenkins
```

Make sure that the containers are stopped:

Script file: [Jenkins.block-086.sh](scripts-Jenkins/Jenkins.block-086.sh).

```bash
sudo docker compose --profile agent ps -a
```

Create an archive:

Script file: [Jenkins.block-087.sh](scripts-Jenkins/Jenkins.block-087.sh).

```bash
sudo tar --xattrs --selinux -C /srv/jenkins -czf "/srv/jenkins/backups/jenkins-$(date +%F-%H%M%S).tar.gz" home compose.yaml Dockerfile.agent .env
```

Close the reading:

Script file: [Jenkins.block-088.sh](scripts-Jenkins/Jenkins.block-088.sh).

```bash
sudo chmod 600 /srv/jenkins/backups/jenkins-*.tar.gz
```

Check the latest archive without unpacking:

Script file: [Jenkins.block-089.sh](scripts-Jenkins/Jenkins.block-089.sh).

```bash
sudo sh -c 'latest=$(ls -1t /srv/jenkins/backups/jenkins-*.tar.gz | head -n1); tar -tzf "$latest" | head -n 30'
```

Start the Controller and Agent again:

Script file: [Jenkins.block-090.sh](scripts-Jenkins/Jenkins.block-090.sh).

```bash
sudo docker compose up -d jenkins
```

Script file: [Jenkins.block-091.sh](scripts-Jenkins/Jenkins.block-091.sh).

```bash
sudo docker compose --profile agent up -d jenkins-agent
```

Script file: [Jenkins.block-092.sh](scripts-Jenkins/Jenkins.block-092.sh).

```bash
sudo docker compose --profile agent ps
```

Important:

- The archive contains Jenkins credentials and agent secret;
- keep it in a regimen only `600` and transfer to an encrypted backup;
- Local copy on the same SSD does not protect against laptop failure;
- The backup is considered validated only after test recovery;
- When Jenkins is running, files can change during copying, so for the first control copy, the controller stops.

---

## 16. Check auto-start after restart

Before the reboot:

Script file: [Jenkins.block-093.sh](scripts-Jenkins/Jenkins.block-093.sh).

```bash
systemctl --failed
```

Script file: [Jenkins.block-094.sh](scripts-Jenkins/Jenkins.block-094.sh).

```bash
cd /srv/jenkins && sudo docker compose --profile agent ps
```

Reboot:

Script file: [Jenkins.block-095.sh](scripts-Jenkins/Jenkins.block-095.sh).

```bash
sudo reboot
```

After recovering the SSH:

Script file: [Jenkins.block-096.sh](scripts-Jenkins/Jenkins.block-096.sh).

```bash
sudo systemctl status docker --no-pager
```

Script file: [Jenkins.block-097.sh](scripts-Jenkins/Jenkins.block-097.sh).

```bash
cd /srv/jenkins && sudo docker compose --profile agent ps
```

Script file: [Jenkins.block-098.sh](scripts-Jenkins/Jenkins.block-098.sh).

```bash
sudo docker inspect --format '{{.State.Health.Status}}' jenkins
```

Script file: [Jenkins.block-099.sh](scripts-Jenkins/Jenkins.block-099.sh).

```bash
curl -sS -o /dev/null -w 'HTTP %{http_code}\n' http://192.168.100.220:8080/login
```

Script file: [Jenkins.block-100.sh](scripts-Jenkins/Jenkins.block-100.sh).

```bash
sudo docker compose --profile agent logs --tail=50 jenkins-agent
```

Open Jenkins from your computer and check that `docker-agent` online.

Output expected:

- Docker went up automatically;
- controller — `Up ... (healthy)`;
- agent — `Up` and connected to WebSocket;
- UI is available from the LAN;
- built-in node has 0 executors;
- The agent has 1 executor.

---

## 17. Daily Diagnostic commands

perform from `/srv/jenkins`:

Script file: [Jenkins.block-101.sh](scripts-Jenkins/Jenkins.block-101.sh).

```bash
cd /srv/jenkins
```

The status of all services, including profile agent:

Script file: [Jenkins.block-102.sh](scripts-Jenkins/Jenkins.block-102.sh).

```bash
sudo docker compose --profile agent ps
```

Controller logs:

Script file: [Jenkins.block-103.sh](scripts-Jenkins/Jenkins.block-103.sh).

```bash
sudo docker compose logs --tail=150 jenkins
```

Agent magazines:

Script file: [Jenkins.block-104.sh](scripts-Jenkins/Jenkins.block-104.sh).

```bash
sudo docker compose --profile agent logs --tail=150 jenkins-agent
```

Keep track of magazines in real time; output— `Ctrl+C`:

Script file: [Jenkins.block-105.sh](scripts-Jenkins/Jenkins.block-105.sh).

```bash
sudo docker compose --profile agent logs -f
```

Restart the controller:

Script file: [Jenkins.block-106.sh](scripts-Jenkins/Jenkins.block-106.sh).

```bash
sudo docker compose restart jenkins
```

Reboot agent:

Script file: [Jenkins.block-107.sh](scripts-Jenkins/Jenkins.block-107.sh).

```bash
sudo docker compose --profile agent restart jenkins-agent
```

Check Docker from the agent:

Script file: [Jenkins.block-108.sh](scripts-Jenkins/Jenkins.block-108.sh).

```bash
sudo docker compose --profile agent exec jenkins-agent docker info
```

Verify resources:

Script file: [Jenkins.block-109.sh](scripts-Jenkins/Jenkins.block-109.sh).

```bash
sudo docker stats --no-stream jenkins jenkins-agent
```

Check the size of the data:

Script file: [Jenkins.block-110.sh](scripts-Jenkins/Jenkins.block-110.sh).

```bash
sudo du -sh /srv/jenkins/home /srv/jenkins/agent /srv/jenkins/backups
```

Check out Docker Disk Use:

Script file: [Jenkins.block-111.sh](scripts-Jenkins/Jenkins.block-111.sh).

```bash
sudo docker system df
```

Stop without deleting data:

Script file: [Jenkins.block-112.sh](scripts-Jenkins/Jenkins.block-112.sh).

```bash
sudo docker compose --profile agent stop
```

Run again:

Script file: [Jenkins.block-113.sh](scripts-Jenkins/Jenkins.block-113.sh).

```bash
sudo docker compose up -d jenkins
```

Script file: [Jenkins.block-114.sh](scripts-Jenkins/Jenkins.block-114.sh).

```bash
sudo docker compose --profile agent up -d jenkins-agent
```

Do not `docker compose down -v` leave out `/srv/jenkins/home`, unless there is a proven backup and clear intent to destroy Jenkins.

---

## 18. Jenkins LTS and Agent Update

Jenkins can usually be upgraded forward, but downgrade may not be compatible with modified data and plugins. Update only after backup and reading the LTS upgrade guide.

### 18.1. Update the Jenkins Controller

1. Check out the latest LTS patch and security advisories.
2. Create and verify the backup of section 15.
3. Replace the exact tag in `/srv/jenkins/compose.yaml`:

```yaml
image: jenkins/jenkins:NEW_LTS_PATCH-jdk21
```

4. Download and recreate only the controller:

Script file: [Jenkins.block-115.sh](scripts-Jenkins/Jenkins.block-115.sh).

```bash
cd /srv/jenkins
```

Script file: [Jenkins.block-116.sh](scripts-Jenkins/Jenkins.block-116.sh).

```bash
sudo docker compose pull jenkins
```

Script file: [Jenkins.block-117.sh](scripts-Jenkins/Jenkins.block-117.sh).

```bash
sudo docker compose up -d jenkins
```

Script file: [Jenkins.block-118.sh](scripts-Jenkins/Jenkins.block-118.sh).

```bash
sudo docker compose logs --tail=150 jenkins
```

Script file: [Jenkins.block-119.sh](scripts-Jenkins/Jenkins.block-119.sh).

```bash
sudo docker compose exec jenkins java -jar /usr/share/jenkins/jenkins.war --version
```

Check the UI, plugins, node and one smoke-test job.

Do not use floating `jenkins/jenkins:latest`. Swimming `lts-jdk21` allow for manual verification of the available version, but not as the source of the reproduced production Compose.

### 18.2. Update inbound agent

The agent version is updated separately:

1. select the current accurate tag `jenkins/inbound-agent:*‑jdk21`;
2. replace `FROM` into `/srv/jenkins/Dockerfile.agent`;
3. If necessary, change the local image tag in Compose;
4. reassemble:

Script file: [Jenkins.block-120.sh](scripts-Jenkins/Jenkins.block-120.sh).

```bash
cd /srv/jenkins
```

Script file: [Jenkins.block-121.sh](scripts-Jenkins/Jenkins.block-121.sh).

```bash
sudo docker compose --profile agent build --pull --no-cache jenkins-agent
```

Script file: [Jenkins.block-122.sh](scripts-Jenkins/Jenkins.block-122.sh).

```bash
sudo docker compose --profile agent up -d --force-recreate jenkins-agent
```

Script file: [Jenkins.block-123.sh](scripts-Jenkins/Jenkins.block-123.sh).

```bash
sudo docker compose --profile agent logs --tail=100 jenkins-agent
```

Agent secret does not change during normal re-creation.

### 18.3. Update plugins

Before the massive plugins update:

- create a backup;
- Read warnings and release notes of key plugins;
- Do not update core and all plugins at the same time without a checkpoint;
- After the update, restart Jenkins via UI or Compose;
- Check Pipeline, Git, Docker Pipeline and credentials bindings.

Do not enable automatic uncontrolled installation of plugin updates.

---

## 19. When Caddy arrives

In the first phase, Jenkins is published as:

```text
192.168.100.220:8080 -> jenkins:8080
```

After implementing local Caddy, the target option is:

```text
Browser -> Caddy :80/:443 -> jenkins:8080
Forgejo -> Caddy or infrastructure network -> Jenkins webhook
```

After checking Caddy:

- Change the Jenkins URL to **Manage Jenkins → System → Jenkins Location**;
- Update Forgejo webhooks;
- Update SonarQube webhook when it appears;
- close out direct LAN access to `8080`;
- remove `8080/tcp` from firewalld;
- freshen [Ports.md](../../../Ports.md).

Jenkins, Forgejo and SonarQube do not publish directly to the Internet; external administrative access is allowed only through a trusted VPN.

---

## 20. What to send after completion

Before sending logs, hide agent secret, cookies, tokens, credentials IDs with sensitive names, internal URLs and user data.

```text
1. Fedora version:
2. LAN IP servers:
3. Conclusion: sudo docker compose --profile agent ps
4. Version Jenkins controller:
5. The result HTTP-checks from the server:
6. The result Test-NetConnection from the working computer:
7. Jenkins UI available: yes / no
8. Built-In Node executors: 0 / differential
9. docker-agent: online / offline
10. Docker Client+Server from agent: successfully / mistake
11. Smoke-test pipeline: successfully / mistake
12. Checking after reboot: successfully / mistake
13. Size /srv/jenkins/home and /srv/jenkins/agent:
14. If there are mistakes controller: last 100–150 lineage logs
15. If there are mistakes agent: last 100–150 lineage logs
```

Don't send `/srv/jenkins/.env`, `initialAdminPassword`, Agent secret or content of Jenkins Credentials.

After a successful checkpoint, the following individual tasks will be:

1. Creating a Forgejo service account/credentials;
2. Forgejo webhook and the first Pipeline job;
3. Minimum safe Jenkinsfile for `main` and `dev`;
4. SonarQube Community Build and Quality Gate;
5. backup schedule and recovery test;
6. Caddy and the local name Jenkins.

After the installation of Jenkins and SonarQube is completed, the old chain is described in [Deprecated instructions CI/CD](../../4-ci-cd-integration/%5BDeprecated%5D%20Jenkins%20-%20CI-CD-integration.md). Specific repositories, branches, Jenkinsfiles, and runtime parameters are then set in a separate instruction manual for each project.

---

## 21. Official sources

- [Jenkins: Installing with Docker](https://www.jenkins.io/doc/book/installing/docker/)
- [Jenkins official Docker image](https://github.com/jenkinsci/docker)
- [Jenkins: LTS release line](https://www.jenkins.io/download/lts/)
- [Jenkins: Managing Nodes](https://www.jenkins.io/doc/book/managing/nodes/)
- [Jenkins: Controller Isolation](https://www.jenkins.io/doc/book/security/controller-isolation/)
- [Jenkins: Securing Jenkins](https://www.jenkins.io/doc/book/security/)
- [Jenkins: Using Docker with Pipeline](https://www.jenkins.io/doc/book/pipeline/docker/)
- [Jenkins inbound-agent image](https://github.com/jenkinsci/docker-agents/blob/master/README_inbound-agent.md)
- [Docker: Linux post-installation and Docker daemon access](https://docs.docker.com/engine/install/linux-postinstall/)

---

## 22. Complete removal of Jenkins

Jenkins is no longer in use: for new projects, GitLab CI is selected with a separate GitLab Runner. Runner can be installed with the first project. Jenkins does not need to save current data, so this section runs without backup.

All commands below run on the Fedora server via SSH. will be deleted controller, agent and the entire directory `/srv/jenkins`, including jobs, credentials, plugins, workspace, `.env` and local backups.

### 22.1. Remove Jenkins containers

Check the composition of the Compose-project:

Script file: [Jenkins.block-124.sh](scripts-Jenkins/Jenkins.block-124.sh).

```bash
sudo docker compose -f /srv/jenkins/compose.yaml --profile agent ps -a
```

Stop and remove its containers and its own network `jenkins`:

Script file: [Jenkins.block-125.sh](scripts-Jenkins/Jenkins.block-125.sh).

```bash
sudo docker compose -f /srv/jenkins/compose.yaml --profile agent down
```

Profile `agent` remove `jenkins-agent`. External network `infrastructure` The data in bind mounts is still on the disk.

If the command ends with an error, first eliminate it; the directory with the Compose file is deleted only after successful removal of the containers.

### 22.2. Delete data and configuration

Go to the Jenkins directory and check the path:

Script file: [Jenkins.block-126.sh](scripts-Jenkins/Jenkins.block-126.sh).

```bash
cd /srv
```

Script file: [Jenkins.block-127.sh](scripts-Jenkins/Jenkins.block-127.sh).

```bash
sudo realpath /srv/jenkins
```

Script file: [Jenkins.block-128.sh](scripts-Jenkins/Jenkins.block-128.sh).

```bash
sudo du -sh /srv/jenkins
```

The expected path is exactly `/srv/jenkins`. If another path is shown, stop and find out why. Then delete the entire catalogue:

Script file: [Jenkins.block-129.sh](scripts-Jenkins/Jenkins.block-129.sh).

```bash
sudo rm -rf --one-file-system -- /srv/jenkins
```

This is the ultimate deletion of Jenkins' data `infrastructure`, Docker Engine and directories of other services, including `/srv/gitlab` and `/srv/postgres-main`, You don't need to delete.

### 22.3. Remove unnecessary Jenkins images

For versions from this instruction:

Script file: [Jenkins.block-130.sh](scripts-Jenkins/Jenkins.block-130.sh).

```bash
sudo docker image rm local/jenkins-agent:3384-jdk21-docker jenkins/jenkins:2.568.1-jdk21
```

If the basic agent image is stored separately, it can also be deleted:

Script file: [Jenkins.block-131.sh](scripts-Jenkins/Jenkins.block-131.sh).

```bash
sudo docker image rm jenkins/inbound-agent:3384.v60d89463d9e0-1-jdk21
```

`No such image` It means that the image is gone. If the versions have changed, look at it `sudo docker image ls` If the image is being used by another container, check that container first; flag `--force` General build cache and assemblies imagery may remain: mass `docker system prune -a --volumes` Jenkins is not required to be removed.

### 22.4. Remove the firewall rule and old integrations

If section 9 opens `8080/tcp` and that port is no longer needed by another service, remove the rule from the same zone `FedoraWorkstation`; another zone may have been used for installation:

Script file: [Jenkins.block-132.sh](scripts-Jenkins/Jenkins.block-132.sh).

```bash
sudo firewall-cmd --zone=FedoraWorkstation --remove-port=8080/tcp
```

Script file: [Jenkins.block-133.sh](scripts-Jenkins/Jenkins.block-133.sh).

```bash
sudo firewall-cmd --permanent --zone=FedoraWorkstation --remove-port=8080/tcp
```

If Jenkins webhooks, reverse proxy, backup jobs or external tokens specifically for Jenkins were configured separately, delete these settings and revoke such tokens in the relevant services [Ports.md](../../../Ports.md) note `8080/tcp` as released after the removal.

### 22.5. Check the result

Script file: [Jenkins.block-134.sh](scripts-Jenkins/Jenkins.block-134.sh).

```bash
sudo docker ps -a --filter name=jenkins --format 'table {{.Names}}\t{{.Status}}'
```

Script file: [Jenkins.block-135.sh](scripts-Jenkins/Jenkins.block-135.sh).

```bash
sudo test ! -e /srv/jenkins && echo jenkins-data-removed
```

Script file: [Jenkins.block-136.sh](scripts-Jenkins/Jenkins.block-136.sh).

```bash
sudo docker network inspect infrastructure --format '{{.Name}}'
```

Script file: [Jenkins.block-137.sh](scripts-Jenkins/Jenkins.block-137.sh).

```bash
sudo docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'
```

Expected: containers `jenkins` and `jenkins-agent` No, it's out `jenkins-data-removed`, network `infrastructure` The rest of the services are still working.
