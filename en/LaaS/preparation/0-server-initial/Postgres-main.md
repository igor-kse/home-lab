# postgres-main: the main PostgreSQL server infrastructure

> PowerShell/Bash blocks below are also saved in the `scripts-Postgres-main` folder beside this document, linked before each block. These are individual instruction steps, not a single installer: follow the order, conditions, user account and working directory, and replace values as directed. To preserve variables between steps, run PowerShell files with `. 'full\path\file.ps1'` and Bash files with `source '/full/path/file.sh'` in the same session of the appropriate shell. Commands such as `exit`, SSH connections and entering WSL retain their original behavior; run subsequent steps in the shell specified in the text. Configuration, command output and other blocks are not scripts. Archived documents remain archived.

## 1. Appointment and outcome

This instruction raises one PostgreSQL server for infrastructure applications on Fedora:

```text
Docker network: infrastructure
  |
  +-- postgres-main:5432
  |     +-- database: forgejo / role: forgejo
  |     +-- database: <future-service> / role: <future-service>
  |     `-- database: ...
  |
  +-- Forgejo
  +-- CI / service annexes
  `-- Other Infrastructure Containers

Local area network:
  pgAdmin --> LAN_IP_laptop:15432 --> postgres-main-lan --> postgres-main:5432
```

Principles:

- One physical PostgreSQL cluster serves an infrastructure loop;
- Each application has a separate database, role and password;
- Application roles are not superuser and do not have the right to connect to foreign databases;
- Docker PostgreSQL is available as `postgres-main:5432`;
- to the local network container port `5432` published `15432` only on the LAN IP laptop;
- Applications are connected by name `postgres-main` via a closed Docker network;
- bridge-network `postgres-main-lan` Used as a gateway for publishing a LAN port;
- Installation and placement of pgAdmin, Adminer and other graphics clients are not included in this instruction;
- commands in this instruction are executed through `psql` inside the container, but administration is also available via pgAdmin `LAN_IP:15432`;
- data are stored in `/srv/postgres-main/data`, not in a layer of container.

Used by PostgreSQL `17`. Branch 17 is maintained by PostgreSQL Global Development Group up to **November 8, 2029**. Image tag `postgres:17` receives patch releases of branch 17, but does not automatically translate the cluster to PostgreSQL 18 or 19.

> All commands are executed on the Fedora server via SSH `sudo`.

Summary table of host and container ports: [Register of Infrastructure Ports](../../Ports.md).

---

## 2. Check the prerequisites

Instructions must be carried out before the start [Docker Engine: Installation and Inspection](Docker.md).

Check:

Script file: [Postgres-main.block-001.sh](scripts-Postgres-main/Postgres-main.block-001.sh).

```bash
sudo docker version
```

Script file: [Postgres-main.block-002.sh](scripts-Postgres-main/Postgres-main.block-002.sh).

```bash
sudo docker compose version
```

Script file: [Postgres-main.block-003.sh](scripts-Postgres-main/Postgres-main.block-003.sh).

```bash
sudo systemctl is-enabled docker
```

Script file: [Postgres-main.block-004.sh](scripts-Postgres-main/Postgres-main.block-004.sh).

```bash
sudo systemctl is-active docker
```

Script file: [Postgres-main.block-005.sh](scripts-Postgres-main/Postgres-main.block-005.sh).

```bash
df -h /srv
```

Check that the PostgreSQL external port is not occupied:

Script file: [Postgres-main.block-006.sh](scripts-Postgres-main/Postgres-main.block-006.sh).

```bash
sudo ss -lntp | grep ':15432\b' || true
```

If the port is busy, stop and find out which process is using it; don't randomly select another port.

Find out the local IPv4 address of the laptop:

Script file: [Postgres-main.block-007.sh](scripts-Postgres-main/Postgres-main.block-007.sh).

```bash
ip -br -4 addr
```

You need a home network interface address. For the current server, this is `192.168.100.220`. Not to use `127.0.0.1`, It is advisable to assign the address to the laptop via the DHCP reservation on the router.

Expected:

- Docker shows Client and Server;
- Compose plugin is available;
- Docker — `enabled` and `active`;
- on `/srv` There's plenty of room.

Check to see if a container or catalogue already exists for this purpose:

Script file: [Postgres-main.block-008.sh](scripts-Postgres-main/Postgres-main.block-008.sh).

```bash
sudo docker ps -a --filter name=postgres-main
```

Script file: [Postgres-main.block-009.sh](scripts-Postgres-main/Postgres-main.block-009.sh).

```bash
sudo ls -la /srv/postgres-main 2>/dev/null || true
```

If an existing installation or data is detected, do not overwrite it and first find out the origin.

---

## 3. Create directories, local parameters and administrative secret

### 3.1. Create a structure

Script file: [Postgres-main.block-010.sh](scripts-Postgres-main/Postgres-main.block-010.sh).

```bash
sudo mkdir -p /srv/postgres-main/data /srv/postgres-main/backups /srv/postgres-main/secrets
```

Official Debian-based image `postgres:17` Uses UID/GID `999:999`:

Script file: [Postgres-main.block-011.sh](scripts-Postgres-main/Postgres-main.block-011.sh).

```bash
sudo chown -R 999:999 /srv/postgres-main/data
```

Script file: [Postgres-main.block-012.sh](scripts-Postgres-main/Postgres-main.block-012.sh).

```bash
sudo chown root:root /srv/postgres-main /srv/postgres-main/backups /srv/postgres-main/secrets
```

Script file: [Postgres-main.block-013.sh](scripts-Postgres-main/Postgres-main.block-013.sh).

```bash
sudo chmod 755 /srv/postgres-main
```

Script file: [Postgres-main.block-014.sh](scripts-Postgres-main/Postgres-main.block-014.sh).

```bash
sudo chmod 750 /srv/postgres-main/data /srv/postgres-main/backups /srv/postgres-main/secrets
```

Regime `755` on `/srv/postgres-main` allows a regular administrator to go to the directory and run commands from there through `sudo`. Contents `.env`, `compose.yaml`, `secrets`, `data` and `backups` It is protected by certain more stringent rights below `600`: without a bat `x` It is impossible to enter even if you have the right to read.

Check:

Script file: [Postgres-main.block-015.sh](scripts-Postgres-main/Postgres-main.block-015.sh).

```bash
sudo stat -c '%a %u:%g %n' /srv/postgres-main /srv/postgres-main/data /srv/postgres-main/backups /srv/postgres-main/secrets
```

Expected:

```text
755 root:root /srv/postgres-main
750 999:999 /srv/postgres-main/data
750 root:root /srv/postgres-main/backups
750 root:root /srv/postgres-main/secrets
```

### 3.2. Create a PostgreSQL superuser password

Create a secret immediately in a protected file:

Script file: [Postgres-main.block-016.sh](scripts-Postgres-main/Postgres-main.block-016.sh).

```bash
openssl rand -base64 48 | sudo tee /srv/postgres-main/secrets/postgres_admin_password >/dev/null
```

Script file: [Postgres-main.block-017.sh](scripts-Postgres-main/Postgres-main.block-017.sh).

```bash
sudo chmod 600 /srv/postgres-main/secrets/postgres_admin_password
```

Check the rights without displaying the password:

Script file: [Postgres-main.block-018.sh](scripts-Postgres-main/Postgres-main.block-018.sh).

```bash
sudo stat -c '%a %U:%G %n' /srv/postgres-main/secrets/postgres_admin_password
```

Expected:

```text
600 root:root /srv/postgres-main/secrets/postgres_admin_password
```

This password belongs to PostgreSQL superuser `postgres`. It should not be used by applications. Normal local administration through `docker compose exec` To connect pgAdmin, you will need to get the password from the secret file locally and save it to the password manager; do not send it or write it to this instruction.

> Variables and secrets of the official image only apply when the empty data directory is first initialized. Changing the file after the cluster is created does not in itself change the password in PostgreSQL.

### 3.3. Create local parameters

Script file: [Postgres-main.block-019.sh](scripts-Postgres-main/Postgres-main.block-019.sh).

```bash
sudoedit /srv/postgres-main/.env
```

Insert, replacing the IP with the actual LAN IP laptop:

```dotenv
POSTGRES_HOST=192.168.100.220
POSTGRES_PORT=15432
```

`POSTGRES_HOST` restricts the publication by the port of a specific LAN interface `0.0.0.0`, `127.0.0.1`, The address of the Docker network or VPN interface. `POSTGRES_PORT` — External port on Fedora host; Docker PostgreSQL continues to use `5432`.

Limit reading of the file:

Script file: [Postgres-main.block-020.sh](scripts-Postgres-main/Postgres-main.block-020.sh).

```bash
sudo chmod 600 /srv/postgres-main/.env
```

Script file: [Postgres-main.block-021.sh](scripts-Postgres-main/Postgres-main.block-021.sh).

```bash
sudo stat -c '%a %U:%G %n' /srv/postgres-main/.env
```

Expected `600 root:root /srv/postgres-main/.env`.

---

## 4. Create a closed Docker infrastructure network

Check network availability:

Script file: [Postgres-main.block-022.sh](scripts-Postgres-main/Postgres-main.block-022.sh).

```bash
sudo docker network inspect infrastructure >/dev/null 2>&1 && echo exists || echo missing
```

If it is shown `missing`, create:

Script file: [Postgres-main.block-023.sh](scripts-Postgres-main/Postgres-main.block-023.sh).

```bash
sudo docker network create --driver bridge --internal infrastructure
```

Check:

Script file: [Postgres-main.block-024.sh](scripts-Postgres-main/Postgres-main.block-024.sh).

```bash
sudo docker network inspect infrastructure
```

Check for signs of isolation:

Script file: [Postgres-main.block-025.sh](scripts-Postgres-main/Postgres-main.block-025.sh).

```bash
sudo docker network inspect infrastructure --format '{{.Internal}}'
```

Expected `true`.

The network is created as external to Compose projects, so it can be used simultaneously `postgres-main`, Forgejo and other explicitly connected infrastructure containers.

Parameter `--internal` It prohibits containers from using this network as a route to an external network, and if a service needs the Internet or a published host port, it additionally connects to its own conventional bridge network `postgres-main-lan` Compose will be created in the next section; applications still refer to the database only through `infrastructure`.

The presence of a container on this network does not cancel PostgreSQL authentication: each application still needs its own role with a password.

---

## 5. Create a Docker Compose configuration

Script file: [Postgres-main.block-026.sh](scripts-Postgres-main/Postgres-main.block-026.sh).

```bash
sudoedit /srv/postgres-main/compose.yaml
```

Insert the whole thing:

```yaml
name: postgres-main

services:
  postgres-main:
    image: postgres:17
    container_name: postgres-main
    restart: unless-stopped
    stop_grace_period: 1m
    shm_size: 256mb
    environment:
      POSTGRES_USER: postgres
      POSTGRES_DB: postgres
      POSTGRES_PASSWORD_FILE: /run/secrets/postgres_admin_password
      POSTGRES_INITDB_ARGS: --auth-host=scram-sha-256 --data-checksums
      TZ: Asia/Tbilisi
      PGTZ: Asia/Tbilisi
    volumes:
      - /srv/postgres-main/data:/var/lib/postgresql/data:Z
      - /srv/postgres-main/secrets/postgres_admin_password:/run/secrets/postgres_admin_password:ro,Z
      - /etc/localtime:/etc/localtime:ro
    ports:
      - "${POSTGRES_HOST:?set POSTGRES_HOST in .env}:${POSTGRES_PORT:?set POSTGRES_PORT in .env}:5432"
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U postgres -d postgres"]
      interval: 10s
      timeout: 5s
      retries: 10
      start_period: 30s
    command:
      - postgres
      - -c
      - password_encryption=scram-sha-256
      - -c
      - log_min_duration_statement=1000
      - -c
      - log_checkpoints=on
    logging:
      driver: local
      options:
        max-size: 20m
        max-file: "5"
    networks:
      postgres-lan:
      infrastructure:
        aliases:
          - postgres-main

networks:
  postgres-lan:
    name: postgres-main-lan
    driver: bridge
  infrastructure:
    external: true
    name: infrastructure
```

The password is connected to the container as a separate read-only bind mount:

```text
Fedora-host:       /srv/postgres-main/secrets/postgres_admin_password
                           |
                           | bind mount: ro,Z
                           v
inside the container: /run/secrets/postgres_admin_password
```

Option `ro` It prevents the container from changing the file `Z` Assigns a private SELinux tag to the source file so that the container can read it on Fedora `Z` file `/srv` may retain the type `var_t`, And SELinux will return `Permission denied`, Even if normal Unix rights are configured correctly.

`POSTGRES_PASSWORD_FILE` contains a container path `/run/secrets/postgres_admin_password`, not the way `/srv/...`, which is not inside the container. A separate copy of the password in the data directory is not created.

Records `${POSTGRES_HOST:?...}` and `${POSTGRES_PORT:?...}` require that both variables be given and not be empty in `.env`. If one of them is missing, `docker compose` It ends with an understandable error instead of launching with an unexpected address or port.

Publication `${POSTGRES_HOST}:15432:5432` means:

- net-box `infrastructure` plug in `postgres-main:5432`;
- pgAdmin and other LAN clients connect to `POSTGRES_HOST:15432`;
- bridge-network `postgres-main-lan` Provides a Docker gateway for NAT/port mapping;
- PostgreSQL is not listening `0.0.0.0` and is not published on the rest of the laptop interfaces;
- port `15432` does not conflict with another PostgreSQL, if he already publishes `5432` Fedora host.

We can't leave `postgres-main` net-only `infrastructure`, created by `--internal`: Docker will retain the requested binding in the container configuration, but will not create an actual publication of the port— `HostConfig.PortBindings` full, however `docker port postgres-main` It doesn't make any sense.

Changing a port number is not a security in itself. Access is limited to LAN IP binding, firewall rules, and SCRAM authentication. Do not configure port forwarding to `15432` Installation and placement of pgAdmin itself is outside the scope of this instruction.

Limit reading of the Compose file:

Script file: [Postgres-main.block-027.sh](scripts-Postgres-main/Postgres-main.block-027.sh).

```bash
sudo chmod 600 /srv/postgres-main/compose.yaml
```

Check the configuration:

Script file: [Postgres-main.block-028.sh](scripts-Postgres-main/Postgres-main.block-028.sh).

```bash
cd /srv/postgres-main
```

Script file: [Postgres-main.block-029.sh](scripts-Postgres-main/Postgres-main.block-029.sh).

```bash
sudo docker compose config --quiet
```

Success – the command is completed without withdrawal and error.

---

## 6. Launch PostgreSQL

### 6.1. Download the image

Script file: [Postgres-main.block-030.sh](scripts-Postgres-main/Postgres-main.block-030.sh).

```bash
cd /srv/postgres-main
```

Script file: [Postgres-main.block-031.sh](scripts-Postgres-main/Postgres-main.block-031.sh).

```bash
sudo docker compose pull
```

### 6.2. Launch the container

Script file: [Postgres-main.block-032.sh](scripts-Postgres-main/Postgres-main.block-032.sh).

```bash
sudo docker compose up -d
```

The first initialization usually takes a few seconds.

### 6.3. Check status

Script file: [Postgres-main.block-033.sh](scripts-Postgres-main/Postgres-main.block-033.sh).

```bash
sudo docker compose ps
```

Expected:

```text
postgres-main   Up ... (healthy)
```

View the latest messages without constant waiting:

Script file: [Postgres-main.block-034.sh](scripts-Postgres-main/Postgres-main.block-034.sh).

```bash
sudo docker compose logs --tail=100 postgres-main
```

There should be a line in the log that says you're ready to accept connections, `permission denied`, `invalid checkpoint`, `database files are incompatible` Or initialization errors.

### 6.4. Verify version and readiness

Script file: [Postgres-main.block-035.sh](scripts-Postgres-main/Postgres-main.block-035.sh).

```bash
sudo docker compose exec postgres-main postgres --version
```

Script file: [Postgres-main.block-036.sh](scripts-Postgres-main/Postgres-main.block-036.sh).

```bash
sudo docker compose exec postgres-main pg_isready -U postgres -d postgres
```

PostgreSQL expected `17.x` and `accepting connections`.

These commands do not verify the administrative password:

- `postgres --version` only outputs the executable file version and does not connect to the database;
- `pg_isready` checks the status of the server; for the result `accepting connections` It does not need the correct username, database, or password;
- command `psql` through `docker compose exec` By default, use a local Unix socket inside the container, for which the official image leaves local trusted authentication.

Password from `/run/secrets/postgres_admin_password` is read at the first initialization of the empty cluster and is given the role of PostgreSQL `postgres`. After that, it is required for TCP connections with password authentication, in particular for pgAdmin via `POSTGRES_HOST:15432`. Having local access without a password does not extend the access of an ordinary Fedora user `docker compose exec` This instruction can only be made through `sudo`.

---

## 7. Check basic security and integrity settings

### 7.1. Checksums and SCRAM

Check what Docker has applied to the mounted secret SELinux container tag:

Script file: [Postgres-main.block-037.sh](scripts-Postgres-main/Postgres-main.block-037.sh).

```bash
sudo ls -lZ /srv/postgres-main/secrets/postgres_admin_password
```

In the context of the file, the type is expected `container_file_t`, not `var_t`. The contents of the file are not displayed during this check.

Script file: [Postgres-main.block-038.sh](scripts-Postgres-main/Postgres-main.block-038.sh).

```bash
sudo docker compose exec postgres-main psql -U postgres -d postgres -c "SHOW data_checksums;"
```

Expected `on`.

Script file: [Postgres-main.block-039.sh](scripts-Postgres-main/Postgres-main.block-039.sh).

```bash
sudo docker compose exec postgres-main psql -U postgres -d postgres -c "SHOW password_encryption;"
```

Expected `scram-sha-256`.

Script file: [Postgres-main.block-040.sh](scripts-Postgres-main/Postgres-main.block-040.sh).

```bash
sudo docker compose exec postgres-main psql -U postgres -d postgres -c "SHOW listen_addresses;"
```

In the container image expected `*`, Access is limited to host port binding to a specific LAN IP, firewall rules, and SCRAM password authentication.

### 7.2. Check the mode of publication of the port

Check the connected networks:

Script file: [Postgres-main.block-041.sh](scripts-Postgres-main/Postgres-main.block-041.sh).

```bash
sudo docker inspect postgres-main --format '{{range $name, $_ := .NetworkSettings.Networks}}{{println $name}}{{end}}'
```

Both networks are expected:

```text
infrastructure
postgres-main-lan
```

Script file: [Postgres-main.block-042.sh](scripts-Postgres-main/Postgres-main.block-042.sh).

```bash
sudo docker port postgres-main
```

A line of type is expected:

```text
5432/tcp -> 192.168.100.220:15432
```

The IP must match the `POSTGRES_HOST`. Publications on `0.0.0.0` It shouldn't be.

Script file: [Postgres-main.block-043.sh](scripts-Postgres-main/Postgres-main.block-043.sh).

```bash
sudo ss -lntp | grep ':15432\b'
```

An audition is expected `15432` purely `POSTGRES_HOST`. External `5432` It doesn't take up the configuration.

### 7.3. Check the connection from the Docker network

Script file: [Postgres-main.block-044.sh](scripts-Postgres-main/Postgres-main.block-044.sh).

```bash
sudo docker run --rm --network infrastructure postgres:17 pg_isready -h postgres-main -p 5432
```

Expected `accepting connections`.

### 7.4. Check access from the local network

On a working Windows computer, perform by replacing the IP with the value `POSTGRES_HOST`:

Script file: [Postgres-main.block-045.ps1](scripts-Postgres-main/Postgres-main.block-045.ps1).

```powershell
Test-NetConnection 192.168.100.220 -Port 15432
```

Expected `TcpTestSucceeded : True`.

If the connection is blocked, check the active zone on Fedora:

Script file: [Postgres-main.block-046.sh](scripts-Postgres-main/Postgres-main.block-046.sh).

```bash
sudo firewall-cmd --get-active-zones
```

Script file: [Postgres-main.block-047.sh](scripts-Postgres-main/Postgres-main.block-047.sh).

```bash
sudo firewall-cmd --list-all
```

If necessary, allow `15432/tcp` It's only in the active zone of the home interface `FedoraWorkstation`; to use the actual name:

Script file: [Postgres-main.block-048.sh](scripts-Postgres-main/Postgres-main.block-048.sh).

```bash
sudo firewall-cmd --permanent --zone=FedoraWorkstation --add-port=15432/tcp
```

Script file: [Postgres-main.block-049.sh](scripts-Postgres-main/Postgres-main.block-049.sh).

```bash
sudo firewall-cmd --reload
```

Script file: [Postgres-main.block-050.sh](scripts-Postgres-main/Postgres-main.block-050.sh).

```bash
sudo firewall-cmd --zone=FedoraWorkstation --list-ports
```

> Docker manages its own network rules `POSTGRES_HOST`, not to `0.0.0.0`, It remains a mandatory restriction regardless of the firewalld settings.

In pgAdmin, use:

```text
Host:             significance POSTGRES_HOST: 192.168.100.220
Port:             15432
Maintenance DB:   postgres
Username:         postgres
Password:         password postgres_admin_password
```

Do not send or save an administrative password in the documentation. Installing pgAdmin and selecting a device for it are outside the scope of this instruction.

### 7.5. Closing Service databases from Application Roles

By default, at the rights level of the database, PostgreSQL issues pseudoroles `PUBLIC` privilege `CONNECT` toward `postgres` and `template1`. `PUBLIC` It means all existing and future roles, and it doesn't take away the password and the rules `pg_hba.conf`, After successful authentication, any role with `LOGIN` By default, the right to connect to these databases is checked.

For an infrastructure server, application roles do not require this:

Script file: [Postgres-main.block-051.sh](scripts-Postgres-main/Postgres-main.block-051.sh).

```bash
sudo docker compose exec postgres-main psql -U postgres -d postgres -v ON_ERROR_STOP=1 -c "REVOKE CONNECT ON DATABASE postgres FROM PUBLIC;"
```

Script file: [Postgres-main.block-052.sh](scripts-Postgres-main/Postgres-main.block-052.sh).

```bash
sudo docker compose exec postgres-main psql -U postgres -d postgres -v ON_ERROR_STOP=1 -c "REVOKE CONNECT ON DATABASE template1 FROM PUBLIC;"
```

These commands only revoke permission to establish new connections. They do not delete databases, roles, or data, and they do not terminate existing sessions. The `postgres` superuser bypasses privilege checks and retains administrative access.

`postgres` is the default administrative database, and `template1` is the template PostgreSQL copies by default when you run `CREATE DATABASE`. Applications should use neither as their working database. Each application role is explicitly granted `CONNECT` only to its own database below.

---

## 8. Create a dedicated Forgejo role and database

Forgejo does not have to be connected as `postgres`.

First, generate a separate role password `forgejo` And save it in the password manager:

Script file: [Postgres-main.block-053.sh](scripts-Postgres-main/Postgres-main.block-053.sh).

```bash
openssl rand -base64 32
```

Do not insert a password directly into the SQL command or shell history.

Open the interactive `psql`:

Script file: [Postgres-main.block-054.sh](scripts-Postgres-main/Postgres-main.block-054.sh).

```bash
cd /srv/postgres-main
```

Script file: [Postgres-main.block-055.sh](scripts-Postgres-main/Postgres-main.block-055.sh).

```bash
sudo docker compose exec postgres-main psql -U postgres -d postgres -v ON_ERROR_STOP=1
```

Run the following commands in order:

```sql
CREATE ROLE forgejo WITH LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION;
```

It is safe to set a previously generated password through the interactive prompt:

```text
\password forgejo
```

`psql` It will request a password twice and will not show it on the screen.

Establish a separate database:

```sql
CREATE DATABASE forgejo
    WITH OWNER forgejo
    TEMPLATE template0
    ENCODING 'UTF8';
```

Prohibit other normal roles from connecting to it by default:

```sql
REVOKE ALL ON DATABASE forgejo FROM PUBLIC;
```

```sql
GRANT CONNECT, TEMPORARY ON DATABASE forgejo TO forgejo;
```

Connect to the database you created:

```text
\connect forgejo
```

Close the establishment of facilities in `public` For extraneous roles and allow the owner to:

```sql
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
```

```sql
GRANT USAGE, CREATE ON SCHEMA public TO forgejo;
```

Exit:

```text
\quit
```

### 8.1. Check the role and owner of the database

Script file: [Postgres-main.block-056.sh](scripts-Postgres-main/Postgres-main.block-056.sh).

```bash
sudo docker compose exec postgres-main psql -U postgres -d postgres -c '\du forgejo'
```

The role shouldn't be `Superuser`, `Create role`, `Create DB` or `Replication`.

Script file: [Postgres-main.block-057.sh](scripts-Postgres-main/Postgres-main.block-057.sh).

```bash
sudo docker compose exec postgres-main psql -U postgres -d postgres -c '\l+ forgejo'
```

The owner of the database should be `forgejo`.

### 8.2. Check the real Forgejo-role connection

Launch a temporary one `psql`-A client on the same closed network:

Script file: [Postgres-main.block-058.sh](scripts-Postgres-main/Postgres-main.block-058.sh).

```bash
sudo docker run --rm -it --network infrastructure postgres:17 psql -h postgres-main -U forgejo -d forgejo -c 'SELECT current_user, current_database();'
```

Enter the role password `forgejo`, When the client asks for it.

Expected:

```text
current_user | current_database
forgejo      | forgejo
```

You'll need this password in `/srv/forgejo/.env` carrying out instructions [Forgejo](../1-git-repository/%5BDeprecated%5D%20Forgejo.md).

---

## 9. Template for adding another application

For each new infrastructure service, repeat the model:

```text
application: service_name
role:        service_name
database:    service_name
password:    singular secret
```

V `psql` on behalf `postgres`:

```sql
CREATE ROLE service_name WITH LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION;
```

```sql
\password service_name
```

```sql
CREATE DATABASE service_name WITH OWNER service_name TEMPLATE template0 ENCODING 'UTF8';
```

```sql
REVOKE ALL ON DATABASE service_name FROM PUBLIC;
```

```sql
GRANT CONNECT, TEMPORARY ON DATABASE service_name TO service_name;
```

```sql
\connect service_name
```

```sql
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
```

```sql
GRANT USAGE, CREATE ON SCHEMA public TO service_name;
```

Replace `service_name` a secure SQL name of lowercase Latin letters, numbers and `_`. Do not give the application superuser or use the role `postgres` in the application configuration.

The application container must be explicitly connected to the external network:

```yaml
services:
  application:
    networks:
      - infrastructure

networks:
  infrastructure:
    external: true
    name: infrastructure
```

The connection line within the network:

```text
postgresql://service_name:PASSWORD@postgres-main:5432/service_name
```

Don't publish `5432` Connect the container to the same server.

---

## 10. Perform the first manual backup

This partition creates an initial control copy, and the full schedule, external storage, retention, and regular restore test should be set up as a separate backup task.

### 10.1. Preserve global objects and roles

Script file: [Postgres-main.block-059.sh](scripts-Postgres-main/Postgres-main.block-059.sh).

```bash
sudo sh -c 'docker compose -f /srv/postgres-main/compose.yaml exec -T postgres-main pg_dumpall -U postgres --roles-only > /srv/postgres-main/backups/roles-$(date +%F-%H%M%S).sql'
```

### 10.2. Save the Forgejo database in custom format

Script file: [Postgres-main.block-060.sh](scripts-Postgres-main/Postgres-main.block-060.sh).

```bash
sudo sh -c 'docker compose -f /srv/postgres-main/compose.yaml exec -T postgres-main pg_dump -U postgres --format=custom --create forgejo > /srv/postgres-main/backups/forgejo-$(date +%F-%H%M%S).dump'
```

Close the reading of backup files:

Script file: [Postgres-main.block-061.sh](scripts-Postgres-main/Postgres-main.block-061.sh).

```bash
sudo chmod 600 /srv/postgres-main/backups/*
```

Check the files:

Script file: [Postgres-main.block-062.sh](scripts-Postgres-main/Postgres-main.block-062.sh).

```bash
sudo ls -lh /srv/postgres-main/backups
```

Check the structure of the last dump without recovery:

Script file: [Postgres-main.block-063.sh](scripts-Postgres-main/Postgres-main.block-063.sh).

```bash
sudo sh -c 'latest=$(ls -1t /srv/postgres-main/backups/forgejo-*.dump | head -n1); docker compose -f /srv/postgres-main/compose.yaml exec -T postgres-main pg_restore --list < "$latest" | head -n 20'
```

Important:

- Local backup on the same SSD does not protect against failure or loss of the laptop;
- Backup of the Forgejo database must be coordinated with backup `/srv/forgejo/data`;
- A reliable final copy of Forgejo is made when Forgejo is stopped or through an agreed snapshot;
- The backup is considered validated only after a test recovery.

---

## 11. Check auto-start after restart

A separate systemd unit for Compose is not created in this configuration. Autorun provides two layers:

1. `docker.service` Included in systemd and running Docker daemon after Fedora boots;
2. `restart: unless-stopped` into `compose.yaml` Docker is forced to restart an existing container `postgres-main` After restarting the daemon or laptop.

This is different from a unit file with `ExecStart=docker compose up -d`: such unit re-introduces the Compose project at each load. For one already created container, this is not required and duplicates the restart policy, `ExecStop=docker compose down` would remove the container when the unit stops, although the data in the `/srv/postgres-main/data` They'd still be there.

Verify that both auto-start conditions are met:

Script file: [Postgres-main.block-064.sh](scripts-Postgres-main/Postgres-main.block-064.sh).

```bash
sudo systemctl is-enabled docker
```

Expected `enabled`.

Script file: [Postgres-main.block-065.sh](scripts-Postgres-main/Postgres-main.block-065.sh).

```bash
sudo docker inspect postgres-main --format '{{.HostConfig.RestartPolicy.Name}}'
```

Expected `unless-stopped`.

If the container is manually stopped by the command `docker stop`, politics `unless-stopped` It will not pick it up automatically before reloading the container `Up ... (healthy)`.

Before the reboot:

Script file: [Postgres-main.block-066.sh](scripts-Postgres-main/Postgres-main.block-066.sh).

```bash
systemctl --failed
```

Script file: [Postgres-main.block-067.sh](scripts-Postgres-main/Postgres-main.block-067.sh).

```bash
cd /srv/postgres-main && sudo docker compose ps
```

Reboot the server:

Script file: [Postgres-main.block-068.sh](scripts-Postgres-main/Postgres-main.block-068.sh).

```bash
sudo reboot
```

After restoring the SSH connection:

Script file: [Postgres-main.block-069.sh](scripts-Postgres-main/Postgres-main.block-069.sh).

```bash
sudo systemctl is-active docker
```

Script file: [Postgres-main.block-070.sh](scripts-Postgres-main/Postgres-main.block-070.sh).

```bash
cd /srv/postgres-main && sudo docker compose ps
```

Script file: [Postgres-main.block-071.sh](scripts-Postgres-main/Postgres-main.block-071.sh).

```bash
sudo docker compose exec postgres-main pg_isready -U postgres -d postgres
```

Script file: [Postgres-main.block-072.sh](scripts-Postgres-main/Postgres-main.block-072.sh).

```bash
sudo docker run --rm --network infrastructure postgres:17 pg_isready -h postgres-main -p 5432
```

Script file: [Postgres-main.block-073.sh](scripts-Postgres-main/Postgres-main.block-073.sh).

```bash
sudo docker port postgres-main
```

Expected: Docker is active, `postgres-main` It is automatically up and healthy, the connections within the network are working `5432/tcp` republished only `POSTGRES_HOST:15432`.

---

## 12. Daily Diagnostic commands

Script file: [Postgres-main.block-074.sh](scripts-Postgres-main/Postgres-main.block-074.sh).

```bash
cd /srv/postgres-main
```

Status:

Script file: [Postgres-main.block-075.sh](scripts-Postgres-main/Postgres-main.block-075.sh).

```bash
sudo docker compose ps
```

Latest magazines:

Script file: [Postgres-main.block-076.sh](scripts-Postgres-main/Postgres-main.block-076.sh).

```bash
sudo docker compose logs --tail=100 postgres-main
```

Keep an eye on the magazine; the exit— `Ctrl+C`:

Script file: [Postgres-main.block-077.sh](scripts-Postgres-main/Postgres-main.block-077.sh).

```bash
sudo docker compose logs -f postgres-main
```

Check readiness:

Script file: [Postgres-main.block-078.sh](scripts-Postgres-main/Postgres-main.block-078.sh).

```bash
sudo docker compose exec postgres-main pg_isready -U postgres -d postgres
```

Open administrative `psql`:

Script file: [Postgres-main.block-079.sh](scripts-Postgres-main/Postgres-main.block-079.sh).

```bash
sudo docker compose exec postgres-main psql -U postgres -d postgres
```

List of bases:

Script file: [Postgres-main.block-080.sh](scripts-Postgres-main/Postgres-main.block-080.sh).

```bash
sudo docker compose exec postgres-main psql -U postgres -d postgres -c '\l+'
```

Role list:

Script file: [Postgres-main.block-081.sh](scripts-Postgres-main/Postgres-main.block-081.sh).

```bash
sudo docker compose exec postgres-main psql -U postgres -d postgres -c '\du'
```

Active connections:

Script file: [Postgres-main.block-082.sh](scripts-Postgres-main/Postgres-main.block-082.sh).

```bash
sudo docker compose exec postgres-main psql -U postgres -d postgres -c "SELECT datname, usename, application_name, client_addr, state FROM pg_stat_activity ORDER BY datname, usename;"
```

Base sizes:

Script file: [Postgres-main.block-083.sh](scripts-Postgres-main/Postgres-main.block-083.sh).

```bash
sudo docker compose exec postgres-main psql -U postgres -d postgres -c "SELECT datname, pg_size_pretty(pg_database_size(datname)) AS size FROM pg_database ORDER BY pg_database_size(datname) DESC;"
```

Use of the disc:

Script file: [Postgres-main.block-084.sh](scripts-Postgres-main/Postgres-main.block-084.sh).

```bash
sudo du -sh /srv/postgres-main/data /srv/postgres-main/backups
```

Soft restart:

Script file: [Postgres-main.block-085.sh](scripts-Postgres-main/Postgres-main.block-085.sh).

```bash
sudo docker compose restart postgres-main
```

Don't remove `/srv/postgres-main/data`, do not `docker compose down -v` keep out `initdb` on top of the existing cluster.

---

## 13. Patch update to PostgreSQL 17

Before updating, create a fresh backup and check the free space.

Script file: [Postgres-main.block-086.sh](scripts-Postgres-main/Postgres-main.block-086.sh).

```bash
cd /srv/postgres-main
```

Script file: [Postgres-main.block-087.sh](scripts-Postgres-main/Postgres-main.block-087.sh).

```bash
sudo docker compose pull postgres-main
```

Script file: [Postgres-main.block-088.sh](scripts-Postgres-main/Postgres-main.block-088.sh).

```bash
sudo docker compose up -d
```

Script file: [Postgres-main.block-089.sh](scripts-Postgres-main/Postgres-main.block-089.sh).

```bash
sudo docker compose ps
```

Script file: [Postgres-main.block-090.sh](scripts-Postgres-main/Postgres-main.block-090.sh).

```bash
sudo docker compose logs --tail=100 postgres-main
```

Script file: [Postgres-main.block-091.sh](scripts-Postgres-main/Postgres-main.block-091.sh).

```bash
sudo docker compose exec postgres-main postgres --version
```

Tag `postgres:17` Updates only patch releases 17.x. To change the major version can not simply replace `17` on `18`: we need a separate plan with `pg_dump`/`pg_restore` or `pg_upgrade`, Check the compatibility of applications and rollback plan.

---

## 14. What to send after completion

Do not send passwords, secret file contents or application connection strings.

```text
1. Conclusion: cd /srv/postgres-main && sudo docker compose ps
2. Conclusion: sudo docker compose exec postgres-main postgres --version
3. Conclusion: SHOW data_checksums;
4. Conclusion: SHOW password_encryption;
5. Conclusion: sudo docker port postgres-main
6. Test-NetConnection LAN_IP -Port 15432: successfully / mistake
7. Role verification forgejo through \du: successfully / mistake
8. Connection forgejo net infrastructure: successfully / mistake
9. First pg_dump and pg_restore --list: successfully / mistake
10. Checking after reboot: successfully / mistake
11. In case of error: sudo docker compose logs --tail=100 postgres-main
```

Before sending logs, review them and hide sensitive data.

---

## 15. Official sources

- [PostgreSQL: Versioning Policy](https://www.postgresql.org/support/versioning/)
- [PostgreSQL 17 Documentation](https://www.postgresql.org/docs/17/)
- [PostgreSQL: Password Authentication](https://www.postgresql.org/docs/17/auth-password.html)
- [PostgreSQL: Data Checksums](https://www.postgresql.org/docs/17/checksums.html)
- [PostgreSQL: pg_dump](https://www.postgresql.org/docs/17/app-pgdump.html)
- [Docker Official Image: postgres](https://hub.docker.com/_/postgres)
- [Docker Docs: Start containers automatically](https://docs.docker.com/engine/containers/start-containers-automatically/)
- [Docker Docs: Bind mounts and SELinux labels](https://docs.docker.com/engine/storage/bind-mounts/)
- [Docker Docs: Networking overview](https://docs.docker.com/engine/network/)
- [Docker Docs: Port publishing and mapping](https://docs.docker.com/engine/network/port-publishing/)

Instructions checked according to the official documentation relevant to the **August 3, 2026**.
