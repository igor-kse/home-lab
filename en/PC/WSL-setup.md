# WSL for agents and development

> PowerShell/Bash blocks below are also saved in the `scripts-WSL-setup` folder beside this document, linked before each block. These are individual instruction steps, not a single installer: follow the order, conditions, user account and working directory, and replace values as directed. To preserve variables between steps, run PowerShell files with `. 'full\path\file.ps1'` and Bash files with `source '/full/path/file.sh'` in the same session of the appropriate shell. Commands such as `exit`, SSH connections and entering WSL retain their original behavior; run subsequent steps in the shell specified in the text. Configuration, command output and other blocks are not scripts. Archived documents remain archived.

Updated: October 29, 2026. This describes the intended setup. Actual migration results, remaining steps, and troubleshooting are covered in [your first homeLab session](launcher/first-run.md). A successful helper check does not verify the complete IDE, CLI, Plane, or Testcontainers workflow.

The basic arrangement is to clone projects from the local GitLab into WSL 2's Linux filesystem. Git, the JDK, builds, and IDE integration run as engineer; agents run as a separate agent user directly in selected working projects under /builds/workspace. IntelliJ IDEA runs on Windows and opens the WSL project. Exiting an agent no longer terminates the distribution.

The previous guide is archived as [WSL-agent-only-legacy.md](WSL-agent-only-legacy.md). Its launcher, which uses temporary DrvFS mounts and automatic `wsl --terminate`, is NOT suitable for concurrent IDE use. The archive is for historical reference and diagnostics, not a second set of steps to execute alongside this guide.

## 1. Architecture and boundaries

If you already followed the old guide, use the [step-by-step legacy migration](WSL-migration-from-legacy.md) instead of installing the distribution again.

```text
Windows: IDEA, browser, trusted interactive launcher
  └─ WSL 2: homeLab
       ├─ /home/engineer/       personal keys and settings (700)
       ├─ /home/agent/          CLI, separate caches and credentials (700)
       ├─ /builds/             root-owned access gate for agent
       │    └─ workspace/      engineer's working projects; the same files are visible in the IDE
       └─ /var/lib/homelab-launcher/   root-only session state and ACL snapshots
```
`homeLab` is the chosen distribution name. Rename an existing AgentLab first using the migration guide. `engineer` is for the IDE and GitLab; `agent` is only for agent sessions. Neither has sudo privileges. The human invokes root from Windows to create the user and prepare or revoke access, but root does not execute Git, builds, hooks, or project code.

Personal SSH keys, PATs, GitLab settings, and the SSH-agent socket remain with `engineer`. Its home directory has mode 700; agent receives no traversal permission. `agent` has its own tools and only the credentials required for its CLI/MCP use. An agent can read its own tokens: a separate UID protects the human's keys, not secrets deliberately supplied to the agent.

Keep the agent's built-in restrictions enabled. A UID alone does not isolate publicly readable system files, the network, or services available without authentication. ACLs cannot revoke data already read. The basic design permits only one active session for the agent UID: concurrent sessions would see all directories simultaneously granted to that user and share its home.

Do not grant the agent access to a privileged Docker daemon. If Docker Desktop integration actually provides that access, the setup fails the isolation check: separate the agent environment from the developer's Docker-enabled WSL environment.

## 2. Check the distribution

In Windows PowerShell:

Script file: [WSL-setup.block-001.ps1](scripts-WSL-setup/WSL-setup.block-001.ps1).

```powershell
wsl --version
wsl --list --verbose
wsl -d homeLab -u engineer -- id
```

Select the newly created WSL distribution; its version must be `2`. Skip installation if it already exists. Before installing a new one, inspect available distributions and the options supported by your WSL installation:

Script file: [WSL-setup.block-002.ps1](scripts-WSL-setup/WSL-setup.block-002.ps1).

```powershell
wsl --list --online
wsl --help
```

Example, if Ubuntu-24.04 is available and `--name` / `--location` are supported:

Script file: [WSL-setup.block-003.ps1](scripts-WSL-setup/WSL-setup.block-003.ps1).

```powershell
wsl --install -d Ubuntu-24.04 --name homeLab --location 'E:\WSL\homeLab'
```

Create `engineer` on the first launch. Do not install over an existing distribution. The VHDX may reside on E:, while projects under `/builds/workspace` still use Linux ext4 rather than `/mnt/e`.

## 3. Prepare the system

In Windows PowerShell:

Script file: [WSL-setup.block-004.ps1](scripts-WSL-setup/WSL-setup.block-004.ps1).

```powershell
wsl -d homeLab -u root
```

In the Linux root shell:

Script file: [WSL-setup.block-005.sh](scripts-WSL-setup/WSL-setup.block-005.sh).

```bash
whoami
apt update
apt install ca-certificates curl git jq unzip zip build-essential iproute2 openssh-client bubblewrap acl openjdk-21-jdk
id engineer
```

JDK 21 is an example for projects that require it. If a project needs another version, install that version separately and select it in the IDE and build configuration. Do not upgrade a project's Java version merely because this guide uses it.

If `engineer` belongs to sudo, remove it from that group:

Script file: [WSL-setup.block-006.sh](scripts-WSL-setup/WSL-setup.block-006.sh).

```bash
gpasswd --delete engineer sudo
```

Entering WSL from Windows does not require a Linux password. If you do not plan to use password-based Linux authentication, you can retain the previous restriction:

Script file: [WSL-setup.block-007.sh](scripts-WSL-setup/WSL-setup.block-007.sh).

```bash
passwd --lock engineer
chmod 700 /home/engineer
exit
```

Create a separate user after confirming that `agent` is not already used by another account. From a root shell:

Script file: [WSL-setup.block-008.sh](scripts-WSL-setup/WSL-setup.block-008.sh).

```bash
adduser --disabled-password --gecos "" agent
chmod 700 /home/agent
id agent
install -d -o root -g root -m 0700 /builds
setfacl -m u:engineer:r-x /builds
install -d -o engineer -g engineer -m 0700 /builds/workspace
install -d -o root -g root -m 0700 /var/lib/homelab-launcher
```

Engineer needs directory listing and traversal (`r-x`) on `/builds` for `ls` and Tab completion when entering `/builds/workspace`. If the environment already uses the old `--x` ACL, do not recreate users or directories: apply the [targeted fix for an existing installation](launcher/first-run.md#tab-completion-and-listing-builds-as-engineer). Agent access is managed separately.

For an existing user, inspect groups and permissions first. `agent` must have no sudo privileges, privileged capabilities, or membership in docker/lxd/disk or similar groups. Do not copy engineer's entire home/config into agent's home. Install user-level CLIs and runtimes separately as agent; the system JDK may be shared read-only. Maven/Gradle caches and mise/npm settings are separate for each user.

Do not run the IDE, Git, user-tool installers, or builds as root. Do not recursively chown all projects without first understanding why ownership is wrong.

## 4. WSL settings and Windows integration

Start with the existing restrictions: Windows drives are not mounted automatically, and launching Windows executables from Linux is disabled. A Windows IDE can access WSL from the Windows side; disabling interop restricts the reverse direction. However, verify compatibility of the actual IDE, its plugins, and Docker credential helper with these restrictions using section 10.

Edit `/etc/wsl.conf` from a root shell, preserving needed existing settings and avoiding duplicate sections:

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

Before disabling fstab processing, inspect `cat /etc/fstab`: required Linux mounts need a separate solution. Preserve the existing systemd setting. The IDE itself does not require enabling systemd specifically.

On Windows, inspect `%UserProfile%\.wslconfig`. The old guide used `localhostForwarding=false`; for Windows access to development applications in NAT mode, change it to:

```ini
[wsl2]
localhostForwarding=true
```

Merge this fragment into the existing file; do not replace the whole file. Do not automatically change working networkingMode, VPN/DNS, proxy, or resource limits. localhostForwarding applies to NAT; networking behaves differently in mirrored mode. A Windows IDE does not require WSLg, which may remain disabled.

`.wslconfig` applies to all WSL 2 distributions. Choose memory and CPU limits based on Docker, JVM, and Windows IDE usage rather than universal values.

Apply changes only after saving files, stopping builds, and finishing active agent/IDE work. To restart one distribution:

Script file: [WSL-setup.block-009.ps1](scripts-WSL-setup/WSL-setup.block-009.ps1).

```powershell
wsl --terminate homeLab
```

Applying global settings may require `wsl --shutdown`, which stops ALL distributions and affects Docker Desktop. Do not call it from the launcher or use it as a routine end-of-day action while tasks are active.

If the IDE or a plugin requires Windows interop, inspect its logs and the specific reason first. Do not blindly enable automount/interop. Enabling interop changes the trust model: an accessible Windows executable may run commands with the Windows user's privileges, including launching WSL as root. If this integration is required, keep the restricted agent environment separate.

## 5. Projects and local GitLab

In PowerShell:

Script file: [WSL-setup.block-010.ps1](scripts-WSL-setup/WSL-setup.block-010.ps1).

```powershell
wsl -d homeLab -u engineer
```

In Linux:

Script file: [WSL-setup.block-011.sh](scripts-WSL-setup/WSL-setup.block-011.sh).

```bash
test -d /builds/workspace
cd /builds/workspace
```

From WSL, check DNS and connectivity to the actual GitLab address. Successful Windows access does not prove Linux access. For HTTPS with an internal CA, install the trusted CA in Linux; do not disable `sslVerify`. For SSH, create a separate key for this environment, add the public key to GitLab, and verify the server fingerprint through a trusted source. Do not transfer all Windows keys into WSL.

Copy the Clone URL from GitLab. For example, replacing this address with the actual one:

Script file: [WSL-setup.block-012.sh](scripts-WSL-setup/WSL-setup.block-012.sh).

```bash
git clone git@gitlab.example:group/project.git
cd project
git status
```

Configure your actual `user.name` and `user.email` for commits; do not embed a PAT in the clone URL. A GitLab clone does not transfer unpushed commits, uncommitted changes, `.env`, or ignored files from the old checkout. Transfer those separately if needed.

The project's Windows path is:

```text
\\wsl.localhost\homeLab\builds\workspace\project
```

Keep caches, dependencies, and build outputs in Linux. Use Linux Git and agree on line endings through the project's `.gitattributes`.

## 6. IntelliJ IDEA on Windows

The baseline uses Windows IDEA's native WSL support. It does not require a full Linux GUI IDE or an SSH server. Remote Development with a Linux backend is a separate option if needed; do not mix its settings with the baseline connection.

1. Launch a current IntelliJ IDEA version on Windows.
2. In **Settings → Plugins → Installed**, verify that **Remote Execution Agent: Binary Files** is enabled: the current JetBrains documentation requires it for Maven/Gradle WSL projects.
3. Use **File → Open** → `\\wsl.localhost\homeLab\builds\workspace\project`.
4. In **File → Project Structure → Project → SDK**, select a JDK inside the correct WSL distro. Check its Linux path using `readlink -f "$(command -v java)"`.
5. For Gradle, use **Settings → Build, Execution, Deployment → Build Tools → Gradle** to select the project wrapper and a Linux JDK for **Gradle JVM**.
6. For Maven, select the wrapper under **Build Tools → Maven** if one exists; verify the JDKs under **Importing** and **Runner**. Do not leave a Windows JDK selected for a Linux build.
7. In **Settings → Version Control → Git**, verify Linux Git for this WSL project and click **Test**.
8. In the IDE terminal, check `pwd`, `whoami`, `uname -s`, `command -v java`, and `command -v git`. Expect Linux, `engineer`, and a project path under `/builds/workspace`.
9. Build from the Maven/Gradle tool window, then test **Run** and **Debug** with a breakpoint. A successful terminal-only build does not verify IDE configuration.

Field names may differ across IDEA versions. Opening a UNC path alone does not prove that every plugin and run configuration uses Linux.

If using mise, check IDE JDK paths and run environments separately: a GUI process need not read your shell profile. Initially use an explicit path to the installed JDK. Keep Maven/Gradle Wrapper. Do not use nvm and mise simultaneously to manage the same Node installation without explicitly deciding which controls PATH.

## 7. Docker and tests

Docker Desktop integration applies to the entire distribution, not only engineer. Agent must not receive its socket, TCP API, credential helper, or credentials. Absence from the docker group is insufficient: during migration, agent could access Docker Desktop's `backend.sock` even though the ordinary `/run/docker.sock` was inaccessible. Therefore, **do not enable homeLab integration as a mandatory step in this guide**.

In the checked configuration, homeLab integration was disabled and preflight then passed. The procedure, checks, and consequences are described in [the first-session guide](launcher/first-run.md). This also removes engineer's previous Docker Desktop access inside homeLab. The basic agent profile currently supports work and tests without Docker; configure the developer's Docker/Testcontainers environment separately. Integration settings for another environment are under **Docker Desktop → Settings → Resources → WSL Integration**. Re-enable integration for homeLab only after resolving the access problem and repeating isolation checks.

Do not install a second Docker Engine through apt merely because the `docker` command is missing.

As `engineer`:

Script file: [WSL-setup.block-013.sh](scripts-WSL-setup/WSL-setup.block-013.sh).

```bash
docker version
docker compose version
docker run --rm hello-world
```

Engineer runs container-based checks after reviewing changes, in a separately prepared Docker environment. In the baseline profile, agent runs only tests that do not need Docker; do not grant daemon access just to make a test pass. A dedicated rootless runtime or separate VM is a separate task requiring isolation checks. After choosing the environment, run actual project Testcontainers tests from the terminal and IDE, and verify bind mounts, port access, and container termination. Successful tests in the old WSL do not prove the new setup works; homeLab container tests are not yet configured after integration is disabled.

With `interop=false`, `docker-credential-desktop.exe` may not run. Inspect `~/.docker/config.json` locally without publishing credentials. Do not remove `credsStore` using a line-based sed command: that may corrupt JSON or change how existing credentials are stored. For a private registry, choose a Linux-native helper and verify login/pull. Until configured and tested, private registry access is not ready.

Every client of this daemon may affect its containers and volumes. Do not run a global prune to clean up one task. Important home lab service data must not depend on experimental development volumes without separate backups.

## 8. Interactive launcher: the agent works, the human observes

Implementation: [launcher/startAgent.ps1 and Linux helper](launcher/README.md). Install the helper and configure its registry using the README; do not use the old legacy launcher. The agent changes the same working files the human has open in IDEA. No separate clones or worktrees are created. During the session, the human must not edit files or run checkout/reset/rebase, builds that generate files, or competing IDE automation. Save unsaved IDE buffers before startup. After the session, review changes and continue working.

### User workflow

1. Run `startAgent.ps1` without arguments. The trusted launcher profile selects the CLI; if none is configured, one-time setup selects a supported CLI.
2. The launcher scans immediate subdirectories of `/builds/workspace` and presents multiple selection. Non-Git directories are also valid. Show hidden directories explicitly instead of opening them automatically; do not include symbolic links automatically. Scan as engineer, not agent.
3. Select one project, several projects, or all of `/builds/workspace`. An empty selection offers the entire workspace and requires explicit confirmation of broad access. Canceling the menu stops startup; an empty directory or scan error must not trigger automatic startup.
4. Select zero or more MCP servers from the trusted registry, with a separate no-MCP option. A project cannot add executables to the registry.
5. If Plane is selected, choose a workspace by its readable name. The launcher stores and passes its slug internally. Retrieve the list only through a verified supported API with suitable authentication; until that is verified, use a trusted local label/slug list. An API error must not silently choose a different workspace.
6. Display the CLI, selected directories, MCP servers, and Plane workspace, then start. Do not display tokens or pass them as process arguments.
7. On completion, stop agent processes and revoke access while preserving the IDE, WSL, and work results.

Selecting the entire workspace also exposes root-level files, hidden files, `.env`, and projects created during the session. Selecting individual projects exposes their full contents, including .git and ignored files; other projects and root-level files remain inaccessible. Store personal keys and secrets outside the workspace. ACLs do not filter selected project contents using .gitignore.

### Access contract and root helper

- Keep the helper, registry, configuration, and ACL journal outside agent-writable paths. Root performs only fixed administrative operations; never run Git, hooks, builds, or the CLI as root.
- Canonicalize and validate input paths component by component inside `/builds/workspace`. Prevent substitution through symlinks, external mounts, external .git/worktree references, and other links outside the allowed set. Do not silently expand access for dependencies. Hardlinks can allow writes outside the selected tree; reject unsupported cases.
- Permit one active session per agent UID, with multiple projects inside it. Locking and recovery are mandatory. Agent must not modify /builds or the launcher registry. End all processes from the previous session before granting new access.
- `/builds` is a root-owned gate. Agent has no traversal access while idle. Grant agent `--x` on /builds only after permissions are prepared. For selected projects, grant traversal-only access to workspace and `rwX` plus necessary default ACLs to selected trees. For the whole workspace, grant inherited access throughout the tree. Other directories must not remain accessible through world/group permissions or residual ACLs.
- Before changing permissions, journal owners, modes, and access/default ACLs in root-only storage. Check the effective ACL mask. Preserve engineer's existing access and ensure access to new files. A creation mode of 0600 may restrict default ACLs, so verify result access separately.
- Root traversal must resist symlinks and path-substitution races and must not cross mounts. Calling `realpath` before unsafe recursive chown/setfacl on a mutable path is insufficient. Without safe traversal, the launcher is not ready.
- Display git status for selected repositories before startup. Do not delete existing changes or automatically commit them. Record the initial state to distinguish the agent's new changes.
- Run the CLI as agent with its own HOME and a sanitized environment, without engineer's SSH_AUTH_SOCK, GitLab credentials, or Docker endpoints. Set Git safe.directory only for selected repositories, never `*`. Personal credentials in project-local Git config are not allowed.
- For one project, use its directory as cwd. For multiple projects, use the first and pass the rest through `--add-dir`, without expanding the CLI sandbox to the whole workspace. Verify CLI support; if unsupported, explain the limitation instead of granting broader access.
- Connect only selected MCP servers. User/project settings must not silently add servers. Store the shared list and labels/slugs outside projects, and keep credentials separate from menus and command lines.

### Shutdown and permission recovery

First prevent new launches and terminate ALL agent processes, including background processes. Close traversal through root-owned /builds and verify that processes and open access are gone. Then safely restore original ACLs/modes on existing objects. Transfer newly created files to engineer and remove temporary/default agent rights according to the journal and new-file policy. Removing a named ACL alone does not revoke agent's owner permissions.

During cleanup, do not run Git or project commands as root, follow links, or erase new data. Do not restore the whole project from a snapshot: that would destroy the agent's work. A cleanup error keeps the gate closed and blocks the next session until recovery. Handle a closed Windows window, Ctrl+C, and launcher crashes; a finally block alone is insufficient.

After recovery, verify that agent cannot read any closed project and engineer can work with changed and new files. Before the next selective session, separately check for residual access to previously selected projects. Do not run wsl --terminate/shutdown.

Revoking access does not delete data already copied to agent's home/tmp or undo network transfers. Stronger isolation between tasks requires separate temporary environments. Engineer performs GitLab fetch/push after review, using personal keys. No transfer between clones is required: results already reside in the working project.
## 9. Risks and operation

| Risk | Practical measure |
|---|---|
| Agent changes files the human is working on | Human observes; no concurrent edits or Git operations, followed by diff review |
| Agent reads personal keys or other projects | Separate UID, restricted engineer home, ACLs only on selected projects, negative access checks |
| IDE, JVM, Docker, and agents compete for RAM/CPU | Measure a real build, limit concurrency, and consider all distros when changing global WSL limits |
| Stopping WSL interrupts work | Remove automatic termination from the workflow; perform maintenance after sessions finish |
| VHDX or unpushed data is lost | Git push plus separate backups and a restore test |
| Docker bypasses user permission boundaries | No shared daemon access for agent; use a separate environment if access cannot be restricted |
| GitLab works from Windows but not WSL | Verify Linux DNS, CA, SSH, and VPN before migrating projects |
| A development service is exposed more widely than expected | Bind to loopback where possible; publish Docker development ports on `127.0.0.1` and verify actual reachability |

WSL on a workstation depends on Windows sleep and restarts. It is suitable for development; continuously running home lab services need a separate availability solution.

## 10. Verify readiness using one project

These items have not all been checked on the new WSL:

- [ ] Correct distribution and Linux user selected; WSL 2.
- [ ] GitLab clone/fetch works from Linux; CA/SSH identity verified.
- [ ] Project resides under `/builds/workspace`, not `/mnt/c` or `/mnt/e`.
- [ ] Windows drives are not automatically mounted; `engineer` has no sudo privileges.
- [ ] IDEA opens, indexes, and imports dependencies under the chosen WSL restrictions.
- [ ] Builds and tests pass in the IDE and Linux terminal with the correct JDK.
- [ ] Debug stops at a breakpoint; the application runs in Linux.
- [ ] The Windows browser reaches the development application through localhost.
- [ ] If Docker is required, a separate container-testing environment is selected and verified, including Testcontainers and private registry access if needed. Disabled homeLab integration does not prove these tests are ready.
- [ ] Agent changes selected working projects and the changes appear immediately in the IDE; MCP connections and credentials are understood.
- [ ] Agent is denied access to /home/engineer, SSH keys, and another project; use test files without printing secrets.
- [ ] Docker daemon, engineer's SSH-agent socket, sudo, and Windows executables are inaccessible to agent; repeat after Docker/WSL restarts.
- [ ] Agent can read, write, create files, and make a local commit in selected projects; engineer can read the results.
- [ ] Test one/multiple projects, explicit whole-workspace selection, empty selection with confirmation, and cancellation; an unselected project remains inaccessible.
- [ ] Engineer retains access after the session, including to agent-created files; the next selective session does not open previous projects.
- [ ] Launcher rejects paths outside the allowlist, escaping symlinks, path substitution, argument injection, and a second session.
- [ ] After normal exit, Ctrl+C, and recovery, agent has no processes or access to closed projects.
- [ ] Exiting the agent leaves the IDE and application running.
- [ ] After a planned WSL restart, the project opens and runs again.
- [ ] A backup has been restored into a separate test WSL, and required files have been verified.

Only then migrate the remaining projects. Success means a complete working cycle without manually repairing paths and environments on every launch.

## 11. Backup and restore

GitLab stores only pushed Git data. Also preserve /builds/workspace working files, ACLs, session state, and required data for both users. After restoring, verify effective permissions separately. Account for uncommitted changes, unpushed branches, `.env`, local settings, and necessary secrets. Protect backups containing secrets with appropriate access controls.

After saving work and closing IDE/agent sessions, run in PowerShell:

Script file: [WSL-setup.block-014.ps1](scripts-WSL-setup/WSL-setup.block-014.ps1).

```powershell
New-Item -ItemType Directory -Path 'E:\WSL\backups' -Force
$backupPath = 'E:\WSL\backups\homeLab-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.tar'
wsl --terminate homeLab
wsl --export homeLab $backupPath
```

Check the exit code and file existence. Copy it to independent media or backup storage: keeping it on the same E: drive does not protect against drive failure. Do not manually copy a live VHDX.

Test restoration using an UNUSED name and a new directory:

Script file: [WSL-setup.block-015.ps1](scripts-WSL-setup/WSL-setup.block-015.ps1).

```powershell
wsl --import homeLab-RestoreCheck 'E:\WSL\homeLab-RestoreCheck' $backupPath --version 2
wsl -d homeLab-RestoreCheck -u engineer -- ls -la /builds/workspace
```

Before importing, ensure both name and directory are unused. Check important file contents and Git state in the test copy; do not automatically launch agents or services with duplicated credentials. Exporting the user WSL does not back up Docker Desktop volumes; those need separate dumps or copies.

## References

Checked when the document was updated on October 28, 2026:

- [Microsoft: WSL filesystems](https://learn.microsoft.com/en-us/windows/wsl/filesystems)
- [Microsoft: wsl.conf and .wslconfig](https://learn.microsoft.com/en-us/windows/wsl/wsl-config)
- [Microsoft: WSL commands and export/import](https://learn.microsoft.com/en-us/windows/wsl/basic-commands)
- [JetBrains: IntelliJ IDEA with WSL](https://www.jetbrains.com/help/idea/how-to-use-wsl-development-environment-in-product.html)
- [Docker Desktop: WSL backend and integration](https://docs.docker.com/desktop/features/wsl/)


- [Linux ACLs: inheritance and effective permissions](https://man7.org/linux/man-pages/man5/acl.5.html)
