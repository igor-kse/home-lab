# Docker Engine: installation and verification on Fedora Server

> PowerShell/Bash blocks below are also saved in the `scripts-Docker` folder beside this document, linked before each block. These are individual instruction steps, not a single installer: follow the order, conditions, user account and working directory, and replace values as directed. To preserve variables between steps, run PowerShell files with `. 'full\path\file.ps1'` and Bash files with `source '/full/path/file.sh'` in the same session of the appropriate shell. Commands such as `exit`, SSH connections and entering WSL retain their original behavior; run subsequent steps in the shell specified in the text. Configuration, command output and other blocks are not scripts. Archived documents remain archived.

## 1. Purpose

This instruction sets out on Fedora:

- Docker Engine;
- Docker CLI;
- containerd;
- Docker Buildx;
- Docker Compose plugin.

After execution, Docker starts automatically together with the server, the command `docker compose` It is available and the test container is working well.

> All commands are executed on the Fedora server via SSH. In the instruction, Docker is run via `sudo`.

---

## 2. Check Fedora and Architecture

Script file: [Docker.block-001.sh](scripts-Docker/Docker.block-001.sh).

```bash
cat /etc/fedora-release
```

Script file: [Docker.block-002.sh](scripts-Docker/Docker.block-002.sh).

```bash
uname -m
```

Script file: [Docker.block-003.sh](scripts-Docker/Docker.block-003.sh).

```bash
uname -r
```

Nana **August 3, 2026** Docker lists Fedora 43 and Fedora 44 as supported versions.

Output expected:

- Fedora is supported by Docker;
- architecture— `x86_64` or other architecture for which Docker publishes packages;
- The system is updated and loads normally.

If Fedora is older than the supported versions, update the operating system first and then install Docker.

---

## 3. Check to see if Docker has been installed before

Script file: [Docker.block-004.sh](scripts-Docker/Docker.block-004.sh).

```bash
command -v docker || true
```

Script file: [Docker.block-005.sh](scripts-Docker/Docker.block-005.sh).

```bash
sudo docker version 2>/dev/null || true
```

Script file: [Docker.block-006.sh](scripts-Docker/Docker.block-006.sh).

```bash
sudo docker compose version 2>/dev/null || true
```

Script file: [Docker.block-007.sh](scripts-Docker/Docker.block-007.sh).

```bash
sudo systemctl status docker --no-pager 2>/dev/null || true
```

If `docker version` and `docker compose version` If you're successful, don't reinstall Docker blindly. Go to section 7 and do all the checks.

If the command `docker` exists, but the installation is incomplete or of unknown origin, to collect information:

Script file: [Docker.block-008.sh](scripts-Docker/Docker.block-008.sh).

```bash
rpm -qa | grep -Ei 'docker|containerd|moby|podman' | sort
```

Podman can be installed at the same time as Docker.Do not remove Podman for no particular reason.Old or unofficial Docker installation packages may conflict with Docker CE.

---

## 4. Remove only conflicting old packages

Execute this section when you first install Docker CE. The command does not delete the data directory `/var/lib/docker`, but can delete listed old packets if installed.

First look at the plan of operation without confirmation:

Script file: [Docker.block-009.sh](scripts-Docker/Docker.block-009.sh).

```bash
sudo dnf remove --assumeno docker docker-client docker-client-latest docker-common docker-latest docker-latest-logrotate docker-logrotate docker-selinux docker-engine-selinux docker-engine
```

It is normal for the DNF to report that some or all packets are not installed.

If the removal plan does not have the necessary extraneous applications and the old conflicting packages are actually found, perform:

Script file: [Docker.block-010.sh](scripts-Docker/Docker.block-010.sh).

```bash
sudo dnf remove docker docker-client docker-client-latest docker-common docker-latest docker-latest-logrotate docker-logrotate docker-selinux docker-engine-selinux docker-engine
```

> Don't remove `/var/lib/docker` or `/var/lib/containerd`. If the car already had containers or images, first find out their purpose and make a backup copy.

---

## 5. Install Docker from an official RPM repository

### 5.1. Add a Docker repository

Script file: [Docker.block-011.sh](scripts-Docker/Docker.block-011.sh).

```bash
sudo dnf config-manager addrepo --from-repofile https://download.docker.com/linux/fedora/docker-ce.repo
```

Check that the repository has appeared:

Script file: [Docker.block-012.sh](scripts-Docker/Docker.block-012.sh).

```bash
sudo dnf repolist | grep -i docker
```

### 5.2. Install packages

Script file: [Docker.block-013.sh](scripts-Docker/Docker.block-013.sh).

```bash
sudo dnf install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
```

When requesting confirmation of the GPG key, check the fingerprint:

```text
060A 61C5 1B55 8A7F 742B 77AA C52F EB6B 621E 9F35
```

If the fingerprint is different, do not confirm the installation and check the repository settings.

### 5.3. Check installed packages

Script file: [Docker.block-014.sh](scripts-Docker/Docker.block-014.sh).

```bash
rpm -q docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
```

All five packages must have an installed version.

---

## 6. Start Docker and enable auto-start

Script file: [Docker.block-015.sh](scripts-Docker/Docker.block-015.sh).

```bash
sudo systemctl enable --now docker
```

Check the service:

Script file: [Docker.block-016.sh](scripts-Docker/Docker.block-016.sh).

```bash
sudo systemctl status docker --no-pager
```

Script file: [Docker.block-017.sh](scripts-Docker/Docker.block-017.sh).

```bash
sudo systemctl is-enabled docker
```

Script file: [Docker.block-018.sh](scripts-Docker/Docker.block-018.sh).

```bash
sudo systemctl is-active docker
```

Expected:

```text
enabled
active
```

If Docker doesn’t start, check out the magazine:

Script file: [Docker.block-019.sh](scripts-Docker/Docker.block-019.sh).

```bash
sudo journalctl -u docker -n 100 --no-pager
```

If there's a journal `failed to find iptables`:

Script file: [Docker.block-020.sh](scripts-Docker/Docker.block-020.sh).

```bash
sudo alternatives --set iptables /usr/bin/iptables-nft
```

Script file: [Docker.block-021.sh](scripts-Docker/Docker.block-021.sh).

```bash
sudo systemctl restart docker
```

After the correction, check the status of the service again.

---

## 7. Check Docker Engine, Compose and Buildx

### 7.1. Check the Docker client and server

Script file: [Docker.block-022.sh](scripts-Docker/Docker.block-022.sh).

```bash
sudo docker version
```

The output should contain both sections:

```text
Client
Server
```

### 7.2. Launch the official test container

Script file: [Docker.block-023.sh](scripts-Docker/Docker.block-023.sh).

```bash
sudo docker run --rm hello-world
```

A report is expected:

```text
Hello from Docker!
```

Parameter `--rm` It removes the stopped test container after execution, and the downloaded small image can remain in the local cache, which is normal.

### 7.3. Check out the Docker Compose plugin

Script file: [Docker.block-024.sh](scripts-Docker/Docker.block-024.sh).

```bash
sudo docker compose version
```

A modern command is used `docker compose` It's an old, separate command `docker-compose` You don't need that architecture.

### 7.4. Check out Buildx

Script file: [Docker.block-025.sh](scripts-Docker/Docker.block-025.sh).

```bash
sudo docker buildx version
```

### 7.5. Check the basic information about Docker

Script file: [Docker.block-026.sh](scripts-Docker/Docker.block-026.sh).

```bash
sudo docker info
```

There should be no connection errors with Daemon.

---

## 8. Verify access rights

Script file: [Docker.block-027.sh](scripts-Docker/Docker.block-027.sh).

```bash
getent group docker
```

Docker Creates a System Group `docker`, But you don't have to add a regular user to it `docker` You can get virtually full administrative access to the host via Docker daemon.

For this local server, use:

Script file: [Docker.block-028.sh](scripts-Docker/Docker.block-028.sh).

```bash
sudo docker ...
```

and:

Script file: [Docker.block-029.sh](scripts-Docker/Docker.block-029.sh).

```bash
sudo docker compose ...
```

If the user is already a member of the group `docker`, This is not a mistake, but must be a deliberate administrative decision.

---

## 9. Check the Docker network

Script file: [Docker.block-030.sh](scripts-Docker/Docker.block-030.sh).

```bash
sudo docker network ls
```

There should be at least one standard network:

```text
bridge
host
none
```

Check the standard bridge network:

Script file: [Docker.block-031.sh](scripts-Docker/Docker.block-031.sh).

```bash
sudo docker network inspect bridge
```

Do not publish test ports on the Internet or configure port forwarding on a home router.

> Docker manages its own iptables/nftables rules `ports:` requires separate control of the anchor address and should not be considered secure just because of the general firewalld settings.

---

## 10. Check the use of the disc

Script file: [Docker.block-032.sh](scripts-Docker/Docker.block-032.sh).

```bash
sudo docker system df
```

Script file: [Docker.block-033.sh](scripts-Docker/Docker.block-033.sh).

```bash
sudo du -sh /var/lib/docker 2>/dev/null || true
```

In a clean installation, disk usage should be small, and Docker images, build cache and logs should be monitored.

Do not run automatic cleaning commands such as `docker system prune -a` without checking the list of containers, images and the need to restore them.

---

## 11. Check auto-start after restart

Before the reboot:

Script file: [Docker.block-034.sh](scripts-Docker/Docker.block-034.sh).

```bash
systemctl --failed
```

If there are no unexpected errors, restart the server:

Script file: [Docker.block-035.sh](scripts-Docker/Docker.block-035.sh).

```bash
sudo reboot
```

After restoring the SSH connection:

Script file: [Docker.block-036.sh](scripts-Docker/Docker.block-036.sh).

```bash
sudo systemctl is-enabled docker
```

Script file: [Docker.block-037.sh](scripts-Docker/Docker.block-037.sh).

```bash
sudo systemctl is-active docker
```

Script file: [Docker.block-038.sh](scripts-Docker/Docker.block-038.sh).

```bash
sudo docker version
```

Script file: [Docker.block-039.sh](scripts-Docker/Docker.block-039.sh).

```bash
sudo docker run --rm hello-world
```

Expected: Docker is running automatically, daemon is available, test container is running.

---

## 12. Final checkpoint

Perform:

Script file: [Docker.block-040.sh](scripts-Docker/Docker.block-040.sh).

```bash
cat /etc/fedora-release
```

Script file: [Docker.block-041.sh](scripts-Docker/Docker.block-041.sh).

```bash
sudo systemctl is-enabled docker
```

Script file: [Docker.block-042.sh](scripts-Docker/Docker.block-042.sh).

```bash
sudo systemctl is-active docker
```

Script file: [Docker.block-043.sh](scripts-Docker/Docker.block-043.sh).

```bash
sudo docker version
```

Script file: [Docker.block-044.sh](scripts-Docker/Docker.block-044.sh).

```bash
sudo docker compose version
```

Script file: [Docker.block-045.sh](scripts-Docker/Docker.block-045.sh).

```bash
sudo docker buildx version
```

Script file: [Docker.block-046.sh](scripts-Docker/Docker.block-046.sh).

```bash
sudo docker system df
```

Docker is ready to install server services if:

- Fedora is supported;
- Docker — `enabled` and `active`;
- `docker version` Shows Client and Server;
- `hello-world` successfully implemented;
- Compose and Buildx are available;
- After the reboot, everything continues to work.

---

## 14. Official sources

- [Docker Engine: Install on Fedora](https://docs.docker.com/engine/install/fedora/)
- [Docker Engine: Linux post-installation steps](https://docs.docker.com/engine/install/linux-postinstall/)
- [Docker Engine security](https://docs.docker.com/engine/security/)
- [Docker packet filtering and firewalls](https://docs.docker.com/engine/network/packet-filtering-firewalls/)

Instructions checked according to the official documentation relevant to the **August 3, 2026**.
