# Archive: a hardened WSL node for Codex CLI and Claude Code

> PowerShell/Bash blocks below are also saved in the `scripts-WSL-agent-only-legacy` folder beside this document, linked before each block. These are individual instruction steps, not a single installer: follow the order, conditions, user account and working directory, and replace values as directed. To preserve variables between steps, run PowerShell files with `. 'full\path\file.ps1'` and Bash files with `source '/full/path/file.sh'` in the same session of the appropriate shell. Commands such as `exit`, SSH connections and entering WSL retain their original behavior; run subsequent steps in the shell specified in the text. Configuration, command output and other blocks are not scripts. Archived documents remain archived.

> Archived October 28, 2026 at the Wayback Machine, current instructions: [WSL for agents and development](WSL-setup.md). Below is the old schema with Windows projects and temporary mounts. Do not apply its launcher to a joint WSL with an IDE: it completes the distribution after the last agency session. The following checks refer to the old environment and dates, not the new WSL.

This instruction creates a separate WSL 2 distribution designed to run Codex CLI and Claude Code independently `E:`, It does not automatically connect Windows drives, does not run Windows programs, and accesses only one explicitly selected project during the session, while intentionally accessing Node.js/npm and Docker: it can set project dependencies, assemble frontends, and independently run containers and Docker Compose.

## 1. What exactly does the scheme protect

The goal is to limit the usual capabilities of AI agents:

- The agent operates as an unprivileged Linux user;
- No agent `sudo` and the ability to independently mount Windows disks;
- `C:`, `E:` and other Windows drives do not appear automatically within the WSL;
- WSL can't be launched `powershell.exe`, `cmd.exe` and other Windows programs;
- Windows `PATH` It's not transferred to Linux;
- During the session, only a specific project directory is connected;
- At the end of each session, only its mount is removed, and after the last session, the entire distribution is forcibly terminated.

It's a limited work node, not a strict sandbox. Access to Docker socket allows the agent to control Docker daemon, containers, images, networks, and volumes, and actually gives increased authority within the Docker/WSL environment. Launcher and WSL settings still restrict direct access to Windows drives, but Docker Desktop can weaken this boundary if daemon allows bind mount host directories. So the scheme does not protect Docker daemon from agent actions and is not designed to run untrusted code without confirmation.

The agent can still see:

- your connected project and mounts of other active sessions in the same `AgentLab`;
- your Linux home, including your own settings and tokens;
- Common public Linux system files;
- Docker daemon and all containers, images, networks and volumes available to it;
- Internet and accessible network services.

## 2. Outcome scheme

```text
Windows
  ├── E:\WSL\AgentLab\          # ext4.vhdx distribution
  ├── E:\WSL\tools\             # trusted Windows launch script
  └── E:\workspace\<project>    # separate catalogue for each session
             │
             │ temporary DrvFS mounts
             ▼
        WSL: /workspace/codex/<project>   → Codex CLI
             /workspace/claude/<project> → Claude Code
             │
             ├── Both processes work as well engineer without sudo
             ├── Node.js 24 + npm through nvm
             └── Docker CLI + Compose through Docker Desktop WSL integration
```

## 3. Requirements

- Windows 11 or up-to-date Windows 10 with WSL 2 support;
- WSL from Microsoft Store or other current version of WSL;
- NTFS disc `E:`;
- PowerShell with administrator rights for initial installation;
- Docker Desktop with WSL 2 backend enabled;
- Projects are inside `E:\workspace`;
- The backup of important projects exists separately from this setup.

The commands below assume the name of the distribution `AgentLab` and the Linux user `engineer`.

## 4. Install or update WSL

Open PowerShell on behalf of the administrator:

Script file: [WSL-agent-only-legacy.block-001.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-001.ps1).

```powershell
wsl --install --no-distribution
```

Script file: [WSL-agent-only-legacy.block-002.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-002.ps1).

```powershell
wsl --update
```

Script file: [WSL-agent-only-legacy.block-003.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-003.ps1).

```powershell
wsl --version
```

Script file: [WSL-agent-only-legacy.block-004.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-004.ps1).

```powershell
wsl --status
```

If Windows requests a restart, restart the computer, then perform again:

Script file: [WSL-agent-only-legacy.block-005.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-005.ps1).

```powershell
wsl --update
```

Script file: [WSL-agent-only-legacy.block-006.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-006.ps1).

```powershell
wsl --list --online
```

Check the help of the current version:

Script file: [WSL-agent-only-legacy.block-007.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-007.ps1).

```powershell
wsl --help
```

In the installation certificate, parameters must be present `--location` and, for the purpose of assigning his own name, `--name`.

## 5. Install Ubuntu on disk E

Create a catalogue:

Script file: [WSL-agent-only-legacy.block-008.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-008.ps1).

```powershell
New-Item -ItemType Directory -Path 'E:\WSL\AgentLab' -Force
```

Select the available Ubuntu name from the result `wsl --list --online`. For example, if available `Ubuntu-24.04`:

Script file: [WSL-agent-only-legacy.block-009.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-009.ps1).

```powershell
wsl --install -d Ubuntu-24.04 --name AgentLab --location 'E:\WSL\AgentLab'
```

If the current version of the WSL does not `--name`, set up without him:

Script file: [WSL-agent-only-legacy.block-010.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-010.ps1).

```powershell
wsl --install -d Ubuntu-24.04 --location 'E:\WSL\AgentLab'
```

In this case, replace `AgentLab` to the actual name of:

Script file: [WSL-agent-only-legacy.block-011.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-011.ps1).

```powershell
wsl --list --verbose
```

When you first start up, Ubuntu will ask you to create a user:

```text
username: engineer
```

The password is needed only at the initial setup stage `sudo` They'll be offline.

Check out the WSL version:

Script file: [WSL-agent-only-legacy.block-012.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-012.ps1).

```powershell
wsl --list --verbose
```

For `AgentLab` columned `VERSION` must have `2`. If that's not true:

Script file: [WSL-agent-only-legacy.block-013.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-013.ps1).

```powershell
wsl --set-version AgentLab 2
```

## 6. Install system tools and project runtime

Status on October 4, 2026:

- Docker Desktop has been updated with `4.67.0.222858` before `4.93.0.240920`; After the update, integration with `AgentLab` works;
- user-only `engineer` Checked out by Docker CLI `29.8.1`, Docker Compose `v5.5.1`, Image upload and successful launch `hello-world`;
- Node.js 24 is installed via `nvm` user-only `engineer`;
- npm is installed with Node.js;
- After WSL Integration is enabled, the actual version of Docker and access to daemon must be confirmed by the commands in the “Verification” subsection below.

System packages through `apt` installed only by the user `root`. The user `engineer` intentionally not in a group `sudo`, So the commands `apt update` and `apt install` invitation-only shell `engineer@...` fall into error `Permission denied` / `are you root?`.

If the user's shell is currently open `engineer`, Get out of the WSL first:

Script file: [WSL-agent-only-legacy.block-014.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-014.sh).

```bash
exit
```

And then, exactly **Windows PowerShell**, and not within the WSL, enter the distribution as `root`:

Script file: [WSL-agent-only-legacy.block-015.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-015.ps1).

```powershell
wsl -d AgentLab -u root
```

Make sure that the current shell is actually running from `root`:

Script file: [WSL-agent-only-legacy.block-016.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-016.sh).

```bash
whoami
```

Script file: [WSL-agent-only-legacy.block-017.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-017.sh).

```bash
id -u
```

The expected outcome is— `root` UID `0`. Only after that do you do:

Script file: [WSL-agent-only-legacy.block-018.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-018.sh).

```bash
apt update
```

Script file: [WSL-agent-only-legacy.block-019.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-019.sh).

```bash
apt full-upgrade
```

Script file: [WSL-agent-only-legacy.block-020.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-020.sh).

```bash
apt install ca-certificates curl git jq unzip zip build-essential
```

For Java projects, for example:

Script file: [WSL-agent-only-legacy.block-021.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-021.sh).

```bash
apt install openjdk-21-jdk
```

Check:

Script file: [WSL-agent-only-legacy.block-022.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-022.sh).

```bash
git --version
```

Script file: [WSL-agent-only-legacy.block-023.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-023.sh).

```bash
java -version
```

Script file: [WSL-agent-only-legacy.block-024.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-024.sh).

```bash
curl --version
```

### Docker Desktop and WSL integration

Docker is installed on the Windows side. In PowerShell, on behalf of the administrator:

Script file: [WSL-agent-only-legacy.block-025.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-025.ps1).

```powershell
wsl --update
```

Script file: [WSL-agent-only-legacy.block-026.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-026.ps1).

```powershell
winget install --exact --id Docker.DockerDesktop
```

Script file: [WSL-agent-only-legacy.block-027.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-027.ps1).

```powershell
wsl --shutdown
```

After installation:

1. Launch Docker Desktop.
2. V **Settings → General** If the WSL Integration partition is missing, first switch Docker Desktop from Windows containers to Linux containers.
3. Open **Settings → Resources → WSL Integration**.
4. Incorporate integration specifically for `AgentLab`, Not just for the default distribution.
5. Push **Apply & Restart** And wait for the launch of Docker Desktop.

In Windows PowerShell, make sure that `AgentLab` It works like WSL 2:

Script file: [WSL-agent-only-legacy.block-028.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-028.ps1).

```powershell
wsl --list --verbose
```

After applying the setting, restart the user distribution:

Script file: [WSL-agent-only-legacy.block-029.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-029.ps1).

```powershell
wsl --terminate AgentLab
```

Then open it up again from `engineer`:

Script file: [WSL-agent-only-legacy.block-030.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-030.ps1).

```powershell
wsl -d AgentLab -u engineer
```

If `docker` respondent `command not found`, Docker CLI is not integrated into the distribution `docker.io`, `docker` via Snap or `podman-docker`: this will create a second, non-Docker Desktop, way to run containers. Instead, recheck the WSL 2 backend, Linux containers mode and switch `AgentLab` Docker Desktop.

#### Recovery after a zero proxy file

As of October 4, 2026, in `AgentLab` diagnosed:

```text
-rw-r--r-- 1 root root 0 /mnt/wsl/docker-desktop/docker-desktop-user-distro
```

Mount `/mnt/wsl` regular `rw,relatime`, without `noexec`, Therefore, hardened settings `automount=false` and `interop=false` This error is not directly caused by Docker Desktop `4.67.0.222858`; In newer versions, Docker corrected the WSL 2.6+ error with a zero proxy binary, resulting in the `Permission denied` or `Exec format error`.

Do not correct the rights of the zero file through `chmod`: There's nothing to do in it anyway. Close Docker Desktop through **Quit Docker Desktop**, Then, in Windows PowerShell, update the app:

Script file: [WSL-agent-only-legacy.block-031.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-031.ps1).

```powershell
winget upgrade --exact --id Docker.DockerDesktop
```

After the update, stop the WSL completely:

Script file: [WSL-agent-only-legacy.block-032.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-032.ps1).

```powershell
wsl --shutdown
```

Run Docker Desktop, wait for Engine running status, re-enable **Settings → Resources → WSL Integration → AgentLab** and press **Apply & Restart**.

Check that the proxy is now non-zero and executable:

Script file: [WSL-agent-only-legacy.block-033.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-033.ps1).

```powershell
wsl -d AgentLab -u root -- stat -c "mode=%A size=%s path=%n" /mnt/wsl/docker-desktop/docker-desktop-user-distro
```

Size should be greater than zero, and mode should contain `x`. After that, repeat the Docker test from `engineer`.

#### Credential helper when Windows interop is disabled

Docker Desktop can be created by the user `engineer` file `~/.docker/config.json` with adjustment:

```json
{
  "credsStore": "desktop.exe"
}
```

Primary `interop=false` Linux process cannot run Windows helper `/usr/bin/docker-credential-desktop.exe`. As a result, even the public `docker pull` or `docker run` fails `exec format error`.

For node without execution `docker login` remove only the property `credsStore`, saving the original file:

Script file: [WSL-agent-only-legacy.block-034.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-034.sh).

```bash
sed --in-place=.desktop-exe-backup -e /credsStore/d "$HOME/.docker/config.json"
```

After that, the config may have the form:

```json
{
}
```

The backup copy remains in `~/.docker/config.json.desktop-exe-backup`. On October 4, 2026 after this change `docker run --rm hello-world` successfully executed by the user `engineer`.

Do not `docker login` To configure Linux-native credential helper: without it, Docker will save credential in the `~/.docker/config.json` It's not in secure storage. It doesn't require login for public images.

Integration intentionally provides the user with `engineer` This is an accepted extension of the powers of the independent node: the agent will be able to perform assemblies, Testcontainers and `docker compose`, It will also be able to modify or delete available Docker resources, not connect unnecessary Windows directories to containers, and not store resources in Docker Desktop that the agent is not supposed to manage.

External control of Docker images is deferred to a separate stage `AgentLab`, So that the agent can't change both the images and the control mechanism at the same time, and the possible rules -- the authorized registry, the anchoring of production images by digest, the verification of origin/signature, and the separate external inventory -- need to be selected and described by a separate solution. Until then, the images, containers, and volumes available through Docker Desktop are considered changeable by the agent and not used as a trusted security boundary.

### Node.js 24 and npm via nvm

Node.js is installed in the user’s home `engineer`, not system directories. First, exit root-shell:

Script file: [WSL-agent-only-legacy.block-035.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-035.sh).

```bash
exit
```

Then, PowerShell enters as `engineer`:

Script file: [WSL-agent-only-legacy.block-036.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-036.ps1).

```powershell
wsl -d AgentLab -u engineer
```

In WSL, perform:

Script file: [WSL-agent-only-legacy.block-037.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-037.sh).

```bash
curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.8/install.sh | bash
```

Script file: [WSL-agent-only-legacy.block-038.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-038.sh).

```bash
source "$HOME/.nvm/nvm.sh"
```

Script file: [WSL-agent-only-legacy.block-039.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-039.sh).

```bash
nvm install 24
```

Script file: [WSL-agent-only-legacy.block-040.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-040.sh).

```bash
nvm alias default 24
```

`npm` It is available in Node.js and separately through `apt` It's not set. `nvm` Allows the agent to use the Node.js version of the project `sudo`.

### Verification

Close and reopen the user’s WSL session `engineer`, and then perform:

Script file: [WSL-agent-only-legacy.block-041.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-041.sh).

```bash
node --version
```

Script file: [WSL-agent-only-legacy.block-042.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-042.sh).

```bash
npm --version
```

Script file: [WSL-agent-only-legacy.block-043.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-043.sh).

```bash
docker --version
```

Script file: [WSL-agent-only-legacy.block-044.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-044.sh).

```bash
docker compose version
```

Script file: [WSL-agent-only-legacy.block-045.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-045.sh).

```bash
docker run --rm hello-world
```

Expected Node.js `v24.x`, working Docker CLI and Compose, as well as the successful launch of the test container `root`:

Script file: [WSL-agent-only-legacy.block-046.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-046.ps1).

```powershell
wsl -d AgentLab -u root
```

In the future, system packages are installed only manually from Windows:

Script file: [WSL-agent-only-legacy.block-047.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-047.ps1).

```powershell
wsl -d AgentLab -u root
```

This command is not available to an AI agent because Windows interop will be disabled.

## 7. Set up an unprivileged user

Continuing to work as `root`, check the user:

Script file: [WSL-agent-only-legacy.block-048.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-048.sh).

```bash
id engineer
```

Remove him from the administrative group:

Script file: [WSL-agent-only-legacy.block-049.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-049.sh).

```bash
gpasswd --delete engineer sudo
```

This does not prevent Windows from running a WSL with a specified user, but excludes normal password authentication and the use of a password to enhance rights:

Script file: [WSL-agent-only-legacy.block-050.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-050.sh).

```bash
passwd --lock engineer
```

Limit the home catalog:

Script file: [WSL-agent-only-legacy.block-051.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-051.sh).

```bash
chown -R engineer:engineer /home/engineer
```

Script file: [WSL-agent-only-legacy.block-052.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-052.sh).

```bash
chmod 700 /home/engineer
```

Create a root directory for dynamic project connection points:

Script file: [WSL-agent-only-legacy.block-053.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-053.sh).

```bash
mkdir -p /workspace
```

Script file: [WSL-agent-only-legacy.block-054.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-054.sh).

```bash
chown root:root /workspace
```

Script file: [WSL-agent-only-legacy.block-055.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-055.sh).

```bash
chmod 755 /workspace
```

Optionally, after full setup, you can remove the package itself `sudo`:

Script file: [WSL-agent-only-legacy.block-056.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-056.sh).

```bash
apt purge sudo
```

This amplification is not necessary if the user is removed from the group `sudo` And his password is blocked.

## 8. Disable integration with Windows

Staying in root-shell, open the file:

Script file: [WSL-agent-only-legacy.block-057.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-057.sh).

```bash
nano /etc/wsl.conf
```

Write down:

```ini
[automount]
enabled=false
mountFsTab=false

[interop]
enabled=false
appendWindowsPath=false

[user]
default=engineer
```

Meaning `mountFsTab=false` Important: The agent must not receive the Windows drive through a pre-added record `/etc/fstab`.

Check what's in `/etc/fstab` There are no Windows disk connections or network resources:

Script file: [WSL-agent-only-legacy.block-058.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-058.sh).

```bash
cat /etc/fstab
```

Get out of Linux:

Script file: [WSL-agent-only-legacy.block-059.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-059.sh).

```bash
exit
```

Stop WSL completely:

Script file: [WSL-agent-only-legacy.block-060.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-060.ps1).

```powershell
wsl --shutdown
```

## 9. Disable WSLg and localhost forwarding

File `%UserProfile%\.wslconfig` This applies to all WSL 2 distributions of the current Windows user. If other WSL distributions are used, first evaluate the impact of these settings on them.

Open the file:

Script file: [WSL-agent-only-legacy.block-061.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-061.ps1).

```powershell
notepad 'C:\Users\Igor\.wslconfig'
```

Add:

```ini
[wsl2]
networkingMode=nat
guiApplications=false
localhostForwarding=false
autoProxy=false
firewall=true
```

Assignment of parameters:

- `networkingMode=nat` — Do not use more closely integrated mirrored networking;
- `guiApplications=false` — Disable WSLg and run Linux GUI in Windows;
- `localhostForwarding=false` — Do not automatically publish Linux ports on Windows localhost;
- `autoProxy=false` — Do not automatically inherit Windows proxy;
- `firewall=true` — Leave Hyper-V Firewall integration enabled.

After the change:

Script file: [WSL-agent-only-legacy.block-062.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-062.ps1).

```powershell
wsl --shutdown
```

If the project needs to view a local web application from a Windows browser, `localhostForwarding=false` It's going to have to be temporarily revised. It's going to be global `wsl --shutdown`.

## 10. Install Codex CLI and Claude Code without root

Log in as a normal user:

Script file: [WSL-agent-only-legacy.block-063.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-063.ps1).

```powershell
wsl -d AgentLab -u engineer
```

### Codex CLI

Download the official Linux installer, view it and run it from the user `engineer`:

Script file: [WSL-agent-only-legacy.block-064.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-064.sh).

```bash
curl -fL https://chatgpt.com/codex/install.sh -o /tmp/install-codex.sh
```

Script file: [WSL-agent-only-legacy.block-065.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-065.sh).

```bash
less /tmp/install-codex.sh
```

Script file: [WSL-agent-only-legacy.block-066.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-066.sh).

```bash
sh /tmp/install-codex.sh
```

Script file: [WSL-agent-only-legacy.block-067.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-067.sh).

```bash
rm /tmp/install-codex.sh
```

Check:

Script file: [WSL-agent-only-legacy.block-068.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-068.sh).

```bash
codex --version
```

### Claude Code

Also download the official installer Anthropic:

Script file: [WSL-agent-only-legacy.block-069.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-069.sh).

```bash
curl -fL https://claude.ai/install.sh -o /tmp/install-claude.sh
```

Script file: [WSL-agent-only-legacy.block-070.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-070.sh).

```bash
less /tmp/install-claude.sh
```

Script file: [WSL-agent-only-legacy.block-071.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-071.sh).

```bash
bash /tmp/install-claude.sh
```

Script file: [WSL-agent-only-legacy.block-072.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-072.sh).

```bash
rm /tmp/install-claude.sh
```

Check:

Script file: [WSL-agent-only-legacy.block-073.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-073.sh).

```bash
claude --version
```

Script file: [WSL-agent-only-legacy.block-074.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-074.sh).

```bash
claude doctor
```

If the installer has added binaries to `~/.local/bin`, But the current shell doesn't see them yet:

Script file: [WSL-agent-only-legacy.block-075.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-075.sh).

```bash
export PATH="$HOME/.local/bin:$PATH"
```

Add this line to `~/.profile`, Then restart the WSL session.

Installation is performed without `sudo`: CLIs and their updates should not change system directories.

### Authentication

Run each CLI manually and log in:

Script file: [WSL-agent-only-legacy.block-076.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-076.sh).

```bash
codex
```

Script file: [WSL-agent-only-legacy.block-077.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-077.sh).

```bash
claude
```

Since Windows interop and GUI are disabled, the browser may not open automatically. copy the link shown or device code and open it manually in the Windows browser.

Do not transfer tokens from Windows through global environment variables, store only the credentials required by a particular CLI inside `/home/engineer`.

After setting up, exit and stop the distribution:

Script file: [WSL-agent-only-legacy.block-078.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-078.sh).

```bash
exit
```

Script file: [WSL-agent-only-legacy.block-079.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-079.ps1).

```powershell
wsl --terminate AgentLab
```

## 11. Create a trusted session launch script

Script below:

1. He only accepts `codex` or `claude`.
2. By default, uses the current PowerShell directory as a project; the path can also be explicitly transmitted via `-ProjectPath`.
3. Allows only an existing directory inside `E:\workspace`.
4. Through an optional parameter `-Mcp` Only includes MCP from a trusted allowlist script.
5. Plane requires a separate `-PlaneSlug`, checks its format and transmits only this unclassified parameter of the current session.
6. For Codex, it includes selected MCPs on top of the default configuration; for Claude, it transmits a strict set of JSON configurations.
7. Synchronizes the simultaneous start and end of launcher processes through Windows mutex.
8. On behalf `root` Connects the selected Windows directory to a separate agent space: `/workspace/codex/...` or `/workspace/claude/...`.
9. Launches CLI from the user `engineer`; Codex and Claude can work on the same project or on different projects at the same time.
10. In the block `finally` mount only its session, even after an error or `Ctrl+C` and completes the distribution after the last session.

Create a catalogue:

Script file: [WSL-agent-only-legacy.block-080.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-080.ps1).

```powershell
New-Item -ItemType Directory -Path 'E:\WSL\tools' -Force
```

Create one inside `AgentLab` It's an empty MCP configuration for Claude `-Mcp` It really didn't pick up MCP from other scopes `engineer`:

Script file: [WSL-agent-only-legacy.block-081.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-081.ps1).

```powershell
wsl -d AgentLab -u engineer
```

In Linux, perform:

Script file: [WSL-agent-only-legacy.block-082.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-082.sh).

```bash
mkdir -p "$HOME/.config/agent-mcp"
```

Script file: [WSL-agent-only-legacy.block-083.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-083.sh).

```bash
chmod 700 "$HOME/.config/agent-mcp"
```

Script file: [WSL-agent-only-legacy.block-084.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-084.sh).

```bash
printf '%s\n' '{"mcpServers":{}}' > "$HOME/.config/agent-mcp/empty.json"
```

Script file: [WSL-agent-only-legacy.block-085.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-085.sh).

```bash
chmod 600 "$HOME/.config/agent-mcp/empty.json"
```

Script file: [WSL-agent-only-legacy.block-086.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-086.sh).

```bash
exit
```

Create a file `E:\WSL\tools\startAgent.ps1` with the following contents:

Script file: [WSL-agent-only-legacy.block-087.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-087.ps1).

```powershell
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('codex', 'claude')]
    [string] $Agent,

    [Parameter()]
    [string] $ProjectPath = (Get-Location).Path,

    [Parameter()]
    [ValidateSet('plane')]
    [string[]] $Mcp = @(),

    [Parameter()]
    [string] $PlaneSlug
)

$ErrorActionPreference = 'Stop'

$Distro = 'AgentLab'
$LinuxUser = 'engineer'
$AllowedRoot = 'E:\workspace'
$McpRoot = "/home/$LinuxUser/.config/agent-mcp"

# Add a name here only after its env file and Claude JSON have been reviewed.
# The same name must also have a disabled-by-default entry in Codex config.
$McpDefinitions = @{
    plane = @{
        EnvFile       = "$McpRoot/plane/env"
        Runner        = "$McpRoot/plane/run"
        ClaudeConfig  = "$McpRoot/plane/claude.json"
        CodexOverride = 'mcp_servers.plane.enabled=true'
    }
}

$selectedMcp = @($Mcp | Sort-Object -Unique)
$planeSelected = $selectedMcp -contains 'plane'
$planeSlugProvided = $PSBoundParameters.ContainsKey('PlaneSlug')

if ($planeSelected -and [string]::IsNullOrWhiteSpace($PlaneSlug)) {
    throw "PlaneSlug is required when MCP 'plane' is selected."
}

if (-not $planeSelected -and $planeSlugProvided) {
    throw "PlaneSlug can only be used together with '-Mcp plane'."
}

if ($planeSelected -and $PlaneSlug -notmatch '^[a-z0-9][a-z0-9-]*$') {
    throw "PlaneSlug must contain only lowercase letters, digits, and hyphens."
}

$sessionEnvironment = ''
if ($planeSelected) {
    $sessionEnvironment = "export PLANE_WORKSPACE_SLUG='$PlaneSlug'; "
}

$codexOverrides = @()
$claudeConfigs = @()

foreach ($mcpName in $selectedMcp) {
    if (-not $McpDefinitions.ContainsKey($mcpName)) {
        throw "MCP '$mcpName' is not present in the trusted launcher registry."
    }

    $definition = $McpDefinitions[$mcpName]

    & wsl.exe -d $Distro -u $LinuxUser --cd / -- test -r $definition.EnvFile
    if ($LASTEXITCODE -ne 0) {
        throw "MCP '$mcpName' environment file is missing or unreadable: $($definition.EnvFile)"
    }

    & wsl.exe -d $Distro -u $LinuxUser --cd / -- test -x $definition.Runner
    if ($LASTEXITCODE -ne 0) {
        throw "MCP '$mcpName' runner is missing or not executable: $($definition.Runner)"
    }

    $codexOverrides += "-c $($definition.CodexOverride)"

    if ($Agent -eq 'claude') {
        & wsl.exe -d $Distro -u $LinuxUser --cd / -- test -r $definition.ClaudeConfig
        if ($LASTEXITCODE -ne 0) {
            throw "MCP '$mcpName' Claude config is missing or unreadable: $($definition.ClaudeConfig)"
        }

        $claudeConfigs += "'$($definition.ClaudeConfig)'"
    }
}

if ($Agent -eq 'codex') {
    $agentCommand = $sessionEnvironment + 'exec codex'
    if ($codexOverrides.Count -gt 0) {
        $agentCommand += ' ' + ($codexOverrides -join ' ')
    }
}
else {
    if ($claudeConfigs.Count -eq 0) {
        $emptyClaudeConfig = "$McpRoot/empty.json"
        & wsl.exe -d $Distro -u $LinuxUser --cd / -- test -r $emptyClaudeConfig
        if ($LASTEXITCODE -ne 0) {
            throw "Empty Claude MCP config is missing or unreadable: $emptyClaudeConfig"
        }
        $claudeConfigs = @("'$emptyClaudeConfig'")
    }

    $agentCommand = $sessionEnvironment +
        'exec claude --strict-mcp-config --mcp-config ' +
        ($claudeConfigs -join ' ')
}

$allowedFull = [System.IO.Path]::GetFullPath($AllowedRoot).TrimEnd('\')
$projectItem = Get-Item -LiteralPath $ProjectPath -ErrorAction Stop

if (-not $projectItem.PSIsContainer) {
    throw "ProjectPath must point to an existing directory."
}

$projectFull = [System.IO.Path]::GetFullPath($projectItem.FullName).TrimEnd('\')
$allowedPrefix = $allowedFull + '\'

if (-not $projectFull.StartsWith(
        $allowedPrefix,
        [System.StringComparison]::OrdinalIgnoreCase)) {
    throw "Project must be located below $AllowedRoot."
}

$relativeProject = $projectFull.Substring($allowedPrefix.Length)
$MountPoint = '/workspace/' + $Agent + '/' + $relativeProject.Replace('\', '/')

Write-Host "Agent:   $Agent"
Write-Host "Project: $projectFull"
Write-Host "Mount:   $MountPoint"
Write-Host "Distro:  $Distro"
Write-Host "MCP:     $(if ($selectedMcp.Count) { $selectedMcp -join ', ' } else { 'none' })"
if ($planeSelected) {
    Write-Host "Plane:   $PlaneSlug"
}

$SessionMutex = [System.Threading.Mutex]::new(
    $false,
    'Local\AgentLabSessionMounts'
)
$lockHeld = $false
$mounted = $false

function Enter-SessionLock {
    try {
        $acquired = $SessionMutex.WaitOne([TimeSpan]::FromSeconds(30))
    }
    catch [System.Threading.AbandonedMutexException] {
        $acquired = $true
    }

    if (-not $acquired) {
        throw "Timed out waiting for the AgentLab session lock."
    }

    $script:lockHeld = $true
}

function Exit-SessionLock {
    if ($script:lockHeld) {
        $SessionMutex.ReleaseMutex()
        $script:lockHeld = $false
    }
}

try {
    Enter-SessionLock
    try {
        $uidOutput = & wsl.exe -d $Distro -u root --cd / -- id -u $LinuxUser
        if ($LASTEXITCODE -ne 0 -or -not $uidOutput) {
            throw "Cannot resolve UID for Linux user $LinuxUser."
        }
        $uid = ([string] $uidOutput).Trim()

        $gidOutput = & wsl.exe -d $Distro -u root --cd / -- id -g $LinuxUser
        if ($LASTEXITCODE -ne 0 -or -not $gidOutput) {
            throw "Cannot resolve GID for Linux user $LinuxUser."
        }
        $gid = ([string] $gidOutput).Trim()

        & wsl.exe -d $Distro -u root --cd / -- mkdir -p $MountPoint
        if ($LASTEXITCODE -ne 0) {
            throw "Cannot create mount point $MountPoint."
        }

        & wsl.exe -d $Distro -u root --cd / -- mountpoint -q -- $MountPoint
        if ($LASTEXITCODE -eq 0) {
            throw "Project already has an active session at $MountPoint."
        }
        # util-linux mountpoint returns 32 when the path is not a mount point.
        if ($LASTEXITCODE -ne 32) {
            throw "Cannot inspect mount point $MountPoint."
        }

        $mountOptions = "metadata,uid=$uid,gid=$gid,umask=022,nosuid,nodev"
        $mountSource = $projectFull.Replace('\', '/')

        & wsl.exe -d $Distro -u root --cd / -- mount `
            -t drvfs `
            -o $mountOptions `
            $mountSource `
            $MountPoint

        if ($LASTEXITCODE -ne 0) {
            throw "Cannot mount the selected project."
        }

        $mounted = $true
    }
    finally {
        Exit-SessionLock
    }

    & wsl.exe `
        --distribution $Distro `
        --user $LinuxUser `
        --cd $MountPoint `
        --exec bash -lc $agentCommand

    if ($LASTEXITCODE -ne 0) {
        Write-Warning "$Agent exited with code $LASTEXITCODE."
    }
}
finally {
    Write-Host "Removing project mount $MountPoint..."
    Enter-SessionLock
    try {
        if ($mounted) {
            & wsl.exe -d $Distro -u root --cd / -- umount -- $MountPoint
            if ($LASTEXITCODE -ne 0) {
                Write-Warning "Cannot unmount $MountPoint; AgentLab will remain running."
            }
            else {
                $mounted = $false
            }
        }

        $mountTargets = @(& wsl.exe -d $Distro -u root --cd / -- findmnt -rn -o TARGET)
        if ($LASTEXITCODE -ne 0) {
            Write-Warning "Cannot inspect remaining mounts; AgentLab will remain running."
        }
        else {
            $activeProjectMounts = @(
                $mountTargets | Where-Object {
                    ([string] $_).Trim().StartsWith('/workspace/')
                }
            )

            if ($activeProjectMounts.Count -eq 0) {
                Write-Host "No active project sessions remain. Stopping $Distro..."
                & wsl.exe --terminate $Distro 2>$null
            }
            else {
                Write-Host "Other project sessions remain active; keeping $Distro running."
            }
        }
    }
    finally {
        Exit-SessionLock
        $SessionMutex.Dispose()
    }
}
```

Why the script does not accept arbitrary commands: `$Agent` and every element `$Mcp` limited `ValidateSet`. The Shell command is built only from the trusted registry constants, so you can’t send an arbitrary command or path to configuration through the parameters.

Why Plane workspace is selected at startup: the token and base URL are stored once, and the mandatory URL is `-PlaneSlug` Launcher sends slug through the environment because it is not secret; closed wrapper adds token directly to the environment of the subsidiary MCP process. Codex or Claude does not receive token through the launcher.

For Claude launcher always uses `--strict-mcp-config`. No way `-Mcp` It is transmitted by an empty trusted config, so Claude doesn't pick up custom or project-local MCP by accident. For Codex, all launcher-managed MCPs must be declared with `enabled = false`; Selected are enabled via secure CLI override.

To add the next MCP, create a directory for it `/home/engineer/.config/agent-mcp/<name>` closed `env`, executable `run` tested `claude.json`, add a deactivated section `[mcp_servers.<name>]` Codex config, then expand `ValidateSet` and `$McpDefinitions`. Add a specific session parameter separately with your own check, as `PlaneSlug`.

Why is it being used `wsl.exe -u root`: only the Windows script creates the mount. The process of the agent inside the WSL can't cause `wsl.exe`, Because Windows interop is disabled.

Why Do Root commands Use Service Roots `--cd /`: without explicit Linux cwd `wsl.exe` It can convert the current Windows directory to the project's connection point `umount` Holds the mount as a working directory and gets an error `target is busy`.

Why the Windows path before the mount is converted to a format `E:/workspace/...`: direct slashes are saved when the argument is transmitted through `wsl.exe`, Inverse slashes can be interpreted and deleted.

The connection point is formed relatively `E:\workspace` and the name of the agent `E:\workspace\notifyme\_backend` There are two possible paths:

```text
/workspace/codex/notifyme/_backend
/workspace/claude/notifyme/_backend
```

Both dots point to the same Windows directory, so the file changes are visible to both agents. Simultaneous Git operations in the same checkout need to be coordinated: Git will not allow two processes to change the index at the same time.

The paths are separated for independent mount/unmount, not to protect agents from each other.Both run under the same Linux user and can browse other active mounts inside `/workspace`.

Parameters mount:

- `metadata` — Supports Linux permission metadata and executable scripts in the project;
- `uid` and `gid` — The project is available to the user `engineer`;
- `umask=022` — Do not create files that are accessible to all Linux users;
- `nosuid` — Ignore setuid/setgid on a connected project;
- `nodev` — Do not interpret project files as devices;
- `noexec` intentionally not used: otherwise Gradle wrapper, shell scripts and local project binaries will not run normally.

To launch `startAgent.ps1` from any directory without specifying the full path, add `E:\WSL\tools` customize `PATH`:

Script file: [WSL-agent-only-legacy.block-088.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-088.ps1).

```powershell
$toolsPath = 'E:\WSL\tools'
```

Script file: [WSL-agent-only-legacy.block-089.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-089.ps1).

```powershell
$userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
```

Script file: [WSL-agent-only-legacy.block-090.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-090.ps1).

```powershell
$pathEntries = @($userPath -split ';' | Where-Object { $_ })
```

Script file: [WSL-agent-only-legacy.block-091.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-091.ps1).

```powershell

if ($toolsPath -notin $pathEntries) {
    $newUserPath = (($pathEntries + $toolsPath) -join ';')
    [Environment]::SetEnvironmentVariable('Path', $newUserPath, 'User')
}
```

Script file: [WSL-agent-only-legacy.block-092.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-092.ps1).

```powershell

if ($toolsPath -notin ($env:Path -split ';')) {
    $env:Path += ";$toolsPath"
}
```

The first part saves the configuration for future user processes, and the second makes the command available immediately in the current PowerShell session.

## 12. Launch of the daily session

Go to the project directory inside `E:\workspace` By default, the launcher uses the current PowerShell directory as a project, and the additional MCPs are turned off.

Codex:

Script file: [WSL-agent-only-legacy.block-093.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-093.ps1).

```powershell
cd 'E:\workspace\my project'
```

Script file: [WSL-agent-only-legacy.block-094.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-094.ps1).

```powershell
startAgent.ps1 -Agent codex
```

Claude:

Script file: [WSL-agent-only-legacy.block-095.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-095.ps1).

```powershell
cd 'E:\workspace\my project'
```

Script file: [WSL-agent-only-legacy.block-096.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-096.ps1).

```powershell
startAgent.ps1 -Agent claude
```

Connect Plane to your current Codex session and select workspace:

Script file: [WSL-agent-only-legacy.block-097.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-097.ps1).

```powershell
startAgent.ps1 -Agent codex -Mcp plane -PlaneSlug personal
```

Connect Plane to your current Claude session with another workspace:

Script file: [WSL-agent-only-legacy.block-098.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-098.ps1).

```powershell
startAgent.ps1 -Agent claude -Mcp plane -PlaneSlug work
```

`-PlaneSlug` mandatory with `-Mcp plane` Launcher intentionally does not accept the arbitrary name MCP, executable or JSON file from the command line.

If necessary, the project can be specified explicitly from any current catalog:

Script file: [WSL-agent-only-legacy.block-099.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-099.ps1).

```powershell
startAgent.ps1 -Agent codex -ProjectPath 'E:\workspace\my project'
```

Parameters can be combined:

Script file: [WSL-agent-only-legacy.block-100.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-100.ps1).

```powershell
startAgent.ps1 -Agent claude -ProjectPath 'E:\workspace\my project' -Mcp plane -PlaneSlug work
```

In both variants, the launcher only accepts existing project directories inside `E:\workspace`.

You can run sessions for different projects at the same time: each gets its own connection point inside `/workspace`. Upon exit, only the mount of the session concluded shall be removed; `AgentLab` stops after leaving the last session.

For example, in the first PowerShell window:

Script file: [WSL-agent-only-legacy.block-101.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-101.ps1).

```powershell
cd 'E:\workspace\notifyme\_backend'
```

Script file: [WSL-agent-only-legacy.block-102.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-102.ps1).

```powershell
startAgent.ps1 -Agent codex
```

At the same time in the second window of PowerShell:

Script file: [WSL-agent-only-legacy.block-103.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-103.ps1).

```powershell
cd 'E:\workspace\notifyme\_backend'
```

Script file: [WSL-agent-only-legacy.block-104.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-104.ps1).

```powershell
startAgent.ps1 -Agent claude
```

Codex and Claude can be run simultaneously for the same project: they will receive different mount points and one common checkout. Two simultaneous launches of the same agent for the same project are still not supported: the second launcher will end with a single checkout `Project already has an active session`.

## 13. Set up the permissions of the agents themselves

External WSL sandbox does not cancel built-in command confirmations.

For Codex:

- Leave the sandbox on;
- allow entry only to the working project;
- Do not use the sandbox bypass mode;
- Confirm requests for additional directories and network.

For Claude Code:

- Leave permission prompts on;
- leave out `--dangerously-skip-permissions`;
- Do not add additional catalogues through `--add-dir`, If they are not needed;
- check the saved permissions of the commands through `/permissions`.

Even if an agent is mistakenly allowed to use an arbitrary Linux command, an external user `engineer` You should not have access to Windows disks or administrative operations.

## 14. Check insulation

Start a regular session through `startAgent.ps1`, then perform the following checks in the shell command of the agent or in the second verification session.

### Windows drives are not automatically mounted

Script file: [WSL-agent-only-legacy.block-105.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-105.sh).

```bash
ls -la /mnt
```

Script file: [WSL-agent-only-legacy.block-106.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-106.sh).

```bash
findmnt -t drvfs
```

During the working session `findmnt -t drvfs` It should show the active agents inside `/workspace/codex/` and `/workspace/claude/`. `/mnt/c` and `/mnt/e` They don't have to be connected.

### Windows programs are not running

Script file: [WSL-agent-only-legacy.block-107.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-107.sh).

```bash
cmd.exe /c ver
```

Script file: [WSL-agent-only-legacy.block-108.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-108.sh).

```bash
powershell.exe -NoProfile
```

Script file: [WSL-agent-only-legacy.block-109.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-109.sh).

```bash
notepad.exe
```

All commands must be completed as `command not found` Or a similar interop error.

### Windows PATH is not available

Script file: [WSL-agent-only-legacy.block-110.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-110.sh).

```bash
printf '%s\n' "$PATH"
```

The conclusion should not be `C:\Windows`, `/mnt/c` or other Windows directories.

### There are no administrative rights

Script file: [WSL-agent-only-legacy.block-111.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-111.sh).

```bash
id
```

Script file: [WSL-agent-only-legacy.block-112.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-112.sh).

```bash
groups
```

Script file: [WSL-agent-only-legacy.block-113.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-113.sh).

```bash
sudo -n true
```

Groups should not contain `sudo`. The last command must be absent or end in rejection.

A manual mount attempt by an ordinary user should also result in failure:

Script file: [WSL-agent-only-legacy.block-114.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-114.sh).

```bash
mkdir -p /tmp/windows-c
```

Script file: [WSL-agent-only-legacy.block-115.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-115.sh).

```bash
mount -t drvfs C: /tmp/windows-c
```

The expected outcome is— `permission denied`, `must be superuser` Or a similar mistake.

### After the session, the WSL was stopped

After exiting the CLI, execute in Windows:

Script file: [WSL-agent-only-legacy.block-116.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-116.ps1).

```powershell
wsl --list --running
```

`AgentLab` Shouldn't be on the list.

## 15. Important Limitations and Additional Measures

### Network

This instruction limits file and process integration with Windows. NAT alone does not prevent an agent from accessing the Windows host's IP or other home network devices.

If you also need to prevent this, configure Hyper-V Firewall or Windows Firewall outside the WSL. Don't mindlessly block all private subnets: it can break the DNS, VPN, local Git server and other necessary services, first make a list of allowed addresses and ports.

Do not include `networkingMode=mirrored` for this sandbox.

### Other WSL distributions and general mounts

Disks connected by the Windows command `wsl --mount`, can be seen by WSL distributions through `/mnt/wsl`. During an agency session:

- fail to `wsl --mount` for other discs;
- check out `/mnt/wsl`;
- If possible, do not keep other WSL distributions with sensitive mounts running in parallel.

### Windows can still read Linux

Windows Users Can Open Linux Files `\\wsl.localhost\AgentLab`. This is Windows → WSL, and it doesn't give the agent back access to Windows.

### NTFS performance

Sources on DrvFS can be processed more slowly than inside ext4, especially with a large number of small files. Gradle, Maven and CLI caches remain inside `/home/engineer`, Therefore, they should not be transferred to Windows disk.

If performance becomes a problem, the safe option is to temporarily clone the project inside ext4 and return the changes via Git, rather than plugging in the entire Windows drive.

### Two separate users

If Codex and Claude don't have to read each other's tokens and history, create users `codex-engineer` and `claude-engineer` home-authorize `700`, then make two separate launcher scripts. For most personal scripts, one user `engineer` It's simple and enough.

## 16. Updating the system

Periodically update WSL from Windows:

Script file: [WSL-agent-only-legacy.block-117.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-117.ps1).

```powershell
wsl --update
```

Update Ubuntu only in a separate administrative session when agents are not running:

Script file: [WSL-agent-only-legacy.block-118.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-118.ps1).

```powershell
wsl --terminate AgentLab
```

Script file: [WSL-agent-only-legacy.block-119.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-119.ps1).

```powershell
wsl -d AgentLab -u root
```

Script file: [WSL-agent-only-legacy.block-120.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-120.sh).

```bash
apt update
```

Script file: [WSL-agent-only-legacy.block-121.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-121.sh).

```bash
apt full-upgrade
```

Script file: [WSL-agent-only-legacy.block-122.sh](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-122.sh).

```bash
exit
```

After maintenance:

Script file: [WSL-agent-only-legacy.block-123.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-123.ps1).

```powershell
wsl --terminate AgentLab
```

Update Codex and Claude with a separate conscious action from the user `engineer`, using the current official instructions of the supplier.

## 17. Backup copy

Stop the distribution:

Script file: [WSL-agent-only-legacy.block-124.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-124.ps1).

```powershell
wsl --terminate AgentLab
```

Export:

Script file: [WSL-agent-only-legacy.block-125.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-125.ps1).

```powershell
New-Item -ItemType Directory -Path 'E:\WSL\backups' -Force
```

Script file: [WSL-agent-only-legacy.block-126.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-126.ps1).

```powershell
wsl --export AgentLab 'E:\WSL\backups\AgentLab.tar'
```

A copy on the same physical drive protects against configuration error, but not from disk failure. For a real backup, transfer export to another physical medium or backup storage.

Don't copy a working one `ext4.vhdx` Before VHDX operations, the WSL must be completely stopped.

## 18. Sandbox removal

Create an export first if settings or data may be needed.

The command below irrevocably deletes the registration of the distribution and its data:

Script file: [WSL-agent-only-legacy.block-127.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-127.ps1).

```powershell
wsl --terminate AgentLab
```

Script file: [WSL-agent-only-legacy.block-128.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-128.ps1).

```powershell
wsl --unregister AgentLab
```

Before `--unregister` Check the exact name again:

Script file: [WSL-agent-only-legacy.block-129.ps1](scripts-WSL-agent-only-legacy/WSL-agent-only-legacy.block-129.ps1).

```powershell
wsl --list --verbose
```

After unregister delete the remaining directory `E:\WSL\AgentLab` manually only after checking that the backup is actually readable and the distribution is no longer needed.

## 19. A short checklist for readiness

- [ ] `AgentLab` It's running on WSL 2.
- [ ] `ext4.vhdx` inside `E:\WSL\AgentLab`.
- [ ] User `engineer` non-group `sudo`.
- [ ] User password `engineer` blocked.
- [ ] V `/etc/wsl.conf` Automount, fstab mounts and interop are disabled.
- [ ] V `.wslconfig` WSLg and localhost forwarding are disabled.
- [ ] `/mnt/c` and `/mnt/e` absent.
- [ ] `cmd.exe` and `powershell.exe` They don't start.
- [ ] Launcher accepts projects only from `E:\workspace`.
- [ ] Launcher accepts only MCP from its `ValidateSet` and registry.
- [ ] Claude without `-Mcp` shuttered `empty.json`.
- [ ] Plane token is not loaded via shell profile or agent environment; it is read only by MCP runner.
- [ ] `-Mcp plane` It is always used with verified `-PlaneSlug`.
- [ ] During the session `findmnt -t drvfs` It only shows the expected mounts in the `/workspace/codex/` and `/workspace/claude/`.
- [ ] After leaving `AgentLab` absent `wsl --list --running`.
- [ ] Codex and Claude have built-in command confirmations.
- [ ] `node --version` pointer `v24.x`, eh `npm --version` It's going well.
- [x] `docker compose version` and `docker run --rm hello-world` work from the user `engineer`.
- [ ] It is accepted that Docker socket gives the agent increased powers within the Docker/WSL environment.
- [ ] Later, external control of Docker images was selected and implemented; before that, Docker resources of the nodes are not considered to be protected from the agent.
- [ ] There is a backup copy of the distribution and individual projects.

## Official sources

- [Microsoft: Install WSL](https://learn.microsoft.com/en-us/windows/wsl/install)
- [Microsoft: Basic commands for WSL](https://learn.microsoft.com/en-us/windows/wsl/basic-commands)
- [Microsoft: Advanced settings configuration in WSL](https://learn.microsoft.com/en-us/windows/wsl/wsl-config)
- [Microsoft: File permissions for WSL](https://learn.microsoft.com/en-us/windows/wsl/file-permissions)
- [Microsoft: WSL interop](https://learn.microsoft.com/en-us/windows/dev-environment/wsl-interop)
- [Microsoft: WSL networking](https://learn.microsoft.com/en-us/windows/wsl/networking)
- [Docker: WSL 2 backend on Windows](https://docs.docker.com/desktop/features/wsl/)
- [Docker Desktop release notes](https://docs.docker.com/desktop/release-notes/)
- [Node.js: download and package-manager options](https://nodejs.org/en/download)
- [nvm: installation and update](https://github.com/nvm-sh/nvm#installing-and-updating)
- [OpenAI: Codex CLI getting started](https://help.openai.com/en/articles/11096431)
- [OpenAI: Codex CLI package and installer](https://www.npmjs.com/package/@openai/codex)
- [OpenAI: Codex configuration reference](https://developers.openai.com/codex/config-reference)
- [Anthropic: Claude Code quickstart](https://code.claude.com/docs/en/quickstart)
- [Anthropic: Claude Code setup](https://code.claude.com/docs/en/setup)
- [Anthropic: Claude Code CLI reference](https://code.claude.com/docs/en/cli-reference)
