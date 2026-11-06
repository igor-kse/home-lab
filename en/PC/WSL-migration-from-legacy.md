# Migrating from legacy AgentLab to homeLab for development and agents

> PowerShell/Bash blocks below are also saved in the `scripts-WSL-migration-from-legacy` folder beside this document, linked before each block. These are individual instruction steps, not a single installer: follow the order, conditions, user account and working directory, and replace values as directed. To preserve variables between steps, run PowerShell files with `. 'full\path\file.ps1'` and Bash files with `source '/full/path/file.sh'` in the same session of the appropriate shell. Commands such as `exit`, SSH connections and entering WSL retain their original behavior; run subsequent steps in the shell specified in the text. Configuration, command output and other blocks are not scripts. Archived documents remain archived.

Date: October 28, 2026. This guide is for an environment already configured using the [legacy document](WSL-agent-only-legacy.md). The target setup and launcher requirements are described in [WSL-setup.md](WSL-setup.md).

The commands below are steps for the human to perform, not a report of a completed migration. We do not recreate the distro: we rename the AgentLab registration to homeLab, retain engineer, and add agent. Commands before step 3a use AgentLab; subsequent commands use homeLab. If the original name differs, replace only that original name in checks and backup commands.

**Readiness boundary:** the new [launcher and installer](launcher/README.md) are implemented. After migration, install the Linux helper, configure the registry, and complete isolation checks on this machine. The old launcher is not a substitute for the new one.

## What changes

| Before | After |
|---|---|
| Projects on E:\workspace, temporarily mounted under /workspace | Primary projects under /builds/workspace |
| CLIs run as engineer | IDE/GitLab use engineer; agents use agent |
| Shared home, keys, and caches | Separate homes, credentials, and caches |
| startAgent.ps1 mounts a Windows directory | Interactive launcher grants ACL access to selected working projects |
| The last agent exit terminates WSL | Agent processes end and project access closes; the IDE keeps running |
| Agent uses shared Docker Desktop | Agent has no Docker access; configure engineer's Docker environment separately after disabling homeLab integration |
| localhostForwarding=false | localhostForwarding=true for NAT and the Windows browser |

Keep WSL 2, ext4.vhdx on E:, engineer without sudo, a restricted home, disabled Windows automount/interop, and disabled Windows PATH forwarding. Windows IDEA does not require WSLg. Both users may use system JDK/Git installations; do not expose engineer's user-level installations to agent.

## 1. Record the initial state

In Windows PowerShell:

Script file: [WSL-migration-from-legacy.block-001.ps1](scripts-WSL-migration-from-legacy/WSL-migration-from-legacy.block-001.ps1).

```powershell
wsl --list --verbose
wsl --version
Get-Command startAgent.ps1 -All
Get-Content "$env:USERPROFILE\.wslconfig"
```

If .wslconfig is absent, record that; do not create it just to read it. Record the WSL name, launcher path, VHDX path, and enabled Docker Desktop integrations. Check shortcuts and terminal profiles that invoke the old launcher.

As engineer in WSL:

Script file: [WSL-migration-from-legacy.block-002.sh](scripts-WSL-migration-from-legacy/WSL-migration-from-legacy.block-002.sh).

```bash
id
cat /etc/wsl.conf
findmnt -t drvfs
command -v git java node npm
```

Do not publish credential-file contents. Make a local inventory of CLIs, MCP servers, and configuration paths. In the legacy setup, the Plane runner and environment file may reside under /home/engineer/.config/agent-mcp; inspect existence and permissions without printing tokens.

For each old Windows checkout, inspect git status, local branches, and unpushed commits. Ensure required commits are pushed to GitLab or backed up separately. Git clone does not transfer uncommitted changes, .env, ignored files, or local databases. Do not delete E:\workspace after cloning until comparison and transfer are complete.

## 2. Finish sessions and make a backup

First wait for agents to finish, save changes, and terminate ALL old launcher processes. Their finally blocks may terminate WSL even after new work has started. Do not shut down WSL while tasks are active.

Create a new uniquely named backup directory in PowerShell:

Script file: [WSL-migration-from-legacy.block-003.ps1](scripts-WSL-migration-from-legacy/WSL-migration-from-legacy.block-003.ps1).

```powershell
$migrationBackup = 'E:\WSL\backups\migration-' + (Get-Date -Format 'yyyyMMdd-HHmmss')
New-Item -ItemType Directory -Path $migrationBackup -ErrorAction Stop
if (Test-Path -LiteralPath "$env:USERPROFILE\.wslconfig") {
    Copy-Item -LiteralPath "$env:USERPROFILE\.wslconfig" -Destination (Join-Path $migrationBackup 'wslconfig.before')
}
Copy-Item -LiteralPath 'E:\WSL\tools\startAgent.ps1' -Destination (Join-Path $migrationBackup 'startAgent.ps1.before') -ErrorAction Stop
wsl --terminate AgentLab
wsl --export AgentLab (Join-Path $migrationBackup 'AgentLab-before.tar')
if ($LASTEXITCODE -ne 0) { throw 'WSL export failed' }
```

Replace the launcher path with the one found in step 1. Separately back up Windows projects and Docker Desktop volumes/dumps: the AgentLab export does not include them. Copy the backup to independent media. The export contains secrets; restrict access.

Test-import the export under a new unused name and directory following the main guide's Backup section. Verify required files; do not automatically launch restored agents or services. Do not use unregister to test a backup.

## 3. Disable the old launch method

After its processes exit, rename the actual **legacy** launcher. Skip this step if the new interactive launcher is already installed. This standard-path example checks for the new helper:

Script file: [WSL-migration-from-legacy.block-004.ps1](scripts-WSL-migration-from-legacy/WSL-migration-from-legacy.block-004.ps1).

```powershell
$launcher = 'E:\WSL\tools\startAgent.ps1'
if (Test-Path -LiteralPath $launcher) {
    if (Select-String -LiteralPath $launcher -SimpleMatch '/usr/local/lib/homelab-launcher/launcher.py' -Quiet) {
        Write-Host 'The new launcher is already installed; skipping rename.'
    } else {
        Rename-Item -LiteralPath $launcher -NewName 'startAgent.ps1.legacy-disabled' -ErrorAction Stop
    }
}
```

If the destination name exists, choose a unique archive name instead of overwriting it. Update or disable shortcuts and profiles; remove functions/aliases invoking the old command. The tools directory may remain in PATH for the new launcher.

Do not recursively delete /workspace: Windows project mounts may remain there. After stopping and restarting the distro, inspect mounts; an unmounted leftover directory does not need to be deleted for migration.

## 3a. Rename AgentLab to homeLab

This changes only the WSL registration name. Linux users and files are preserved. The `E:\WSL\AgentLab` directory and VHDX remain where they are; do not rename them manually. The main guide uses `E:\WSL\homeLab` for new installations, but renaming an existing distro does not require moving its VHDX. The Linux hostname is not changed automatically either.

Ubuntu documents renaming through `DistributionName` in the Windows Registry. Do this after backup and disabling the old launcher, during a downtime window for all WSL distributions and Docker Desktop. In PowerShell as your ordinary Windows user:

Script file: [WSL-migration-from-legacy.block-005.ps1](scripts-WSL-migration-from-legacy/WSL-migration-from-legacy.block-005.ps1).

```powershell
wsl --shutdown
if ($LASTEXITCODE -ne 0) { throw 'WSL shutdown failed' }
$wslRegistryRoot = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Lxss'
$wslEntries = @(Get-ChildItem -LiteralPath $wslRegistryRoot | Get-ItemProperty)
$renameSource = @($wslEntries | Where-Object { $_.DistributionName -ceq 'AgentLab' })
$renameTarget = @($wslEntries | Where-Object { $_.DistributionName -ieq 'homeLab' })
if ($renameSource.Count -ne 1 -or $renameTarget.Count -ne 0) {
    throw 'Expected exactly one AgentLab and no existing homeLab; inspect registrations'
}
reg.exe export 'HKCU\Software\Microsoft\Windows\CurrentVersion\Lxss' (Join-Path $migrationBackup 'Lxss-before.reg') /y
if ($LASTEXITCODE -ne 0) { throw 'Registry backup failed' }
Set-ItemProperty -LiteralPath $renameSource[0].PSPath -Name DistributionName -Value 'homeLab' -ErrorAction Stop
wsl --list --verbose
wsl -d homeLab -u engineer -- id
```

`$migrationBackup` is the directory created in step 2. In a new PowerShell session, assign its actual path to the variable; do not create a different backup in place of the completed one.

Verify that homeLab appears in the list, AgentLab no longer does, and engineer's UID is unchanged. If verification fails, do not unregister/import over the existing registration. To roll back, stop WSL and change only this same key's DistributionName back to AgentLab after confirming that name is free. Do not import the entire registry backup over other registrations that may have changed.

After renaming:

- Inspect **Resources → WSL Integration** in Docker Desktop. Do not automatically enable homeLab: follow the Docker decision in section 7. Integration applies to both engineer and agent, not to one user.
- Update the WSL name in Windows Terminal, IDEA, future launcher settings, shortcuts, and backup jobs.
- Use the new UNC path `\\wsl.localhost\homeLab\...`; old AgentLab paths no longer apply.
- If you want it as the default WSL, deliberately run `wsl --set-default homeLab`; commands using `-d homeLab` do not require this.

## 4. Keep restrictions and enable access to the development application

Inspect /etc/wsl.conf through an administrative session from Windows:

Script file: [WSL-migration-from-legacy.block-006.ps1](scripts-WSL-migration-from-legacy/WSL-migration-from-legacy.block-006.ps1).

```powershell
wsl -d homeLab -u root
```

Preserve existing settings and ensure these entries are present:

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

Do not enable interop merely for agent convenience: invoking a Windows executable can bypass Linux user separation. Do not change systemd/DNS/fstab without a specific reason.

In %UserProfile%\.wslconfig, for existing NAT networking, change only localhostForwarding=false to true in the [wsl2] section. This applies globally to all WSL 2 distributions. Preserve other settings and do not add a duplicate section. This setting does not apply in mirrored mode; do not automatically change networking mode.

Apply the global setting during an agreed downtime window: exit Linux, close IDE/agent sessions, account for Docker Desktop stopping, then run `wsl --shutdown` from Windows. Restart Docker Desktop and the required WSL afterward. This is an administrative migration step, not a daily launcher action.

## 5. Add agent while retaining engineer

In a root shell, install ACL support and create the user following section 3 of the main guide:

Script file: [WSL-migration-from-legacy.block-007.sh](scripts-WSL-migration-from-legacy/WSL-migration-from-legacy.block-007.sh).

```bash
apt update
apt install acl
getent passwd agent
```

If agent already exists, inspect its purpose, home, and groups; do not repurpose an unknown account. If it does not exist:

Script file: [WSL-migration-from-legacy.block-008.sh](scripts-WSL-migration-from-legacy/WSL-migration-from-legacy.block-008.sh).

```bash
adduser --disabled-password --gecos "" agent
chmod 700 /home/agent
chmod 700 /home/engineer
install -d -o root -g root -m 0700 /builds
setfacl -m u:engineer:r-x /builds
install -d -o engineer -g engineer -m 0700 /builds/workspace
install -d -o root -g root -m 0700 /var/lib/homelab-launcher
id engineer
id agent
```

Engineer needs directory listing and traversal (`r-x`) on `/builds` for `ls` and Tab completion when entering `/builds/workspace`. If the environment already uses the old `--x` ACL, do not recreate users or directories: apply the [targeted fix for an existing installation](launcher/first-run.md#tab-completion-and-listing-builds-as-engineer). Agent access is managed separately.

Neither user has sudo; agent must also stay out of docker/lxd/disk and other privileged groups. If engineer has additional ACLs, inspect them with getfacl: chmod alone is not a complete permission audit. Do not run chown -R /home/engineer agent or grant agent traversal access to engineer's home.

Install CLIs and necessary user runtimes afresh as agent using current vendor instructions. Engineer's existing nvm/Node stays with engineer. A suitable system JDK does not need reinstalling. Do not make adopting mise a mandatory part of this migration.

Open a separate shell for setup:

Script file: [WSL-migration-from-legacy.block-009.ps1](scripts-WSL-migration-from-legacy/WSL-migration-from-legacy.block-009.ps1).

```powershell
wsl -d homeLab -u agent --cd /home/agent
```

Do not copy all of engineer's .ssh, .config, .local, .docker, shell profiles, or home. Authenticate the CLI anew in agent's profile. Do not pass SSH_AUTH_SOCK or GitLab credentials. After backup and verification of the new session, engineer's old CLI credentials may be removed through the supported procedure; this is not required for the first IDE launch.

## 6. Move projects and connect IDEA

As engineer, clone GitLab projects into the prepared /builds/workspace using section 5 of the main guide. GitLab SSH keys belong to engineer. If an internal CA is used, trust it in Linux rather than disabling TLS verification.

For each project:

1. Compare the branch and commit with the old checkout.
2. Separately transfer required uncommitted files and local settings, without copying node_modules/target/build or caches from Windows.
3. Open `\\wsl.localhost\homeLab\builds\workspace\project` in Windows IDEA.
4. Select Linux JDK, Git, and the wrapper according to section 6 of the main guide.
5. Verify import, build, tests, Debug, and Windows browser access to localhost.

Keep original Windows checkouts until the result is confirmed. Git history alone does not preserve .env or other ignored files.

## 7. Check Docker: a required decision

First read the [Docker and first-session walkthrough](launcher/first-run.md). Docker Desktop integration does not separate engineer and agent: disabling it for homeLab affects both. During migration, agent could access `backend.sock`; disabling integration allowed preflight to pass. Preserving Docker/Testcontainers inside homeLab is therefore not an automatically completed migration step. Container tests require a separately prepared environment.

As agent, run:

Script file: [WSL-migration-from-legacy.block-010.sh](scripts-WSL-migration-from-legacy/WSL-migration-from-legacy.block-010.sh).

```bash
id
printenv DOCKER_HOST DOCKER_CONTEXT SSH_AUTH_SOCK
docker version
```

Expect no access to the Docker server. A Client-only result does not indicate daemon access; absence of the docker command does not prove the socket is closed either. The administrator must inspect actual Unix sockets, ACLs, groups, possible TCP endpoints, and Docker Desktop mounts. Repeat after Docker/WSL restarts: integration may recreate permissions.

- If agent genuinely cannot connect to the daemon, continue.
- If it can, **the agent portion of migration is not ready**. Do not rely on a promise to avoid dangerous commands or enable Docker for agent merely to run tests. Separate the agent environment from the developer's Docker-enabled WSL, or design and verify another runtime.

Engineer performs container tests after review in an environment where Docker has been separately configured and checked. Do not expect the previous Testcontainers workflow in homeLab after disabling integration. The new model deliberately does not preserve the agent's previous unrestricted Docker access.

## 8. Migrate MCP and introduce the new launcher

You may work in IDEA as engineer before installing the helper and completing isolation checks; do not use the old launcher. Follow the [launcher README](launcher/README.md) for installation and configuration.

The required next stage is [first startup and isolation confirmation](launcher/first-run.md). The active registry is inside homeLab at `/etc/homelab-launcher/registry.json`. It belongs to root but is not in `/root`. The installer preserves an existing file. An administrator sets `isolationReviewed=true` after checking isolation; `startAgent.ps1 -Check` does not replace those checks. Installing the helper and reaching the menu do not prove startup readiness.

Install the implementation of the main guide's section 8 contract using the launcher README. Startup without parameters follows this sequence: scan immediate /builds/workspace subdirectories → select one/multiple projects or the entire workspace → select MCP → choose a workspace if Plane is selected → confirm the summary. An empty selection offers the whole workspace with explicit confirmation; canceling exits the launcher. The Plane list comes from a verified API or trusted local label/slug configuration, without entering slugs manually during normal startup.

Agent receives direct access to selected working projects, without separate session clones or worktrees. The human observes in the IDE, without editing or running competing Git/file-generation operations. Save IDE buffers first and review the initial git status. Results remain in place.

The design requires fixed UIDs/CLIs, a trusted helper and registry, path/link validation, one agent session, snapshots of original ACLs and owners, temporary access through root-owned /builds, correct recovery of permissions on existing and new files, background-process control, and recovery. After cleanup, a new selective session must not expose a previously selected project. Agent's ownership permissions on created files must also be removed, not merely its named ACL.

Do not run Git/checkout as root. Do not pass arbitrary shell code to the new launcher as a command. Do not migrate the old mount/unmount/terminate block.

Migrate MCP selectively:

- Inventory genuinely required servers and permissions.
- Create separate agent configurations with verified paths.
- Where possible, issue separate tokens with minimum necessary access.
- Preserve explicit server and Plane workspace selection; direct CLI startup does not automatically reproduce the old launcher's allowlist.
- Verify that an unselected server is not unexpectedly connected through user/project configuration.
- Remember that MCP tokens accessible to agent processes are also accessible to agent itself.

Engineer's personal GitLab/SSH credentials remain inaccessible. Do not automatically migrate the entire old registry/environment file.

## 9. Acceptance checks and switchover

First run checks on a small test repository without secrets:

- [ ] Agent cannot read a restricted test file in engineer's home or another project.
- [ ] No access to sudo, Windows executables, Docker daemon, or engineer's SSH-agent socket.
- [ ] Agent can modify selected working projects and its own home; this does not promise a ban on writes to every public /tmp directory.
- [ ] Local commits, required non-Docker tests, and human access to results work.
- [ ] Test one/multiple projects, the entire workspace, empty selection with confirmation, and cancellation; unselected projects remain inaccessible.
- [ ] After the session, access to previous projects is closed and engineer's permissions are restored, including on agent-created files.
- [ ] Launcher rejects allowlist escapes, symlink substitution, and a second simultaneous session.
- [ ] Exit/Ctrl+C terminates background agent processes and closes session access.
- [ ] After forcibly closing the launcher, recovery does not leave the old session open at the next startup.
- [ ] Engineer's IDEA and application keep running after agent exits.
- [ ] Changes appear immediately in the IDE and are reviewed in the same checkout; engineer can access new files after cleanup.
- [ ] Backup and restore are tested; important Windows files have been transferred.

Only after these checks should the new launcher become the daily startup method. Results remain in working projects and are not deleted by cleanup. Revoking ACLs does not remove data already copied into agent's home; isolating successive tasks requires separate temporary users/environments.

## 10. Roll back without losing new work

First preserve new-environment results: commits and uncommitted work under /builds/workspace, plus the permission journal under /var/lib/homelab-launcher. Stop new agent processes; do not delete the new WSL to roll back.

Prefer importing AgentLab-before.tar into a new directory under a separate unused name, such as AgentLab-Legacy-Restore. Verify data without overwriting the active homeLab. If using the old launcher, make a separate copy and explicitly change its distro name to the restored one. It must operate only on the old Windows checkouts and must not stop the WSL hosting the new IDE.

.wslconfig is not part of the export and applies globally. Restore individual values from backup only after evaluating effects on the new and other WSL distributions. Do not blindly replace the whole file. Docker Desktop data and Windows checkouts likewise require their own backups.

Returning to legacy restores the old restrictions and the agent's former broad Docker access. You cannot simply enable the old launcher on the new WSL while retaining expectations of the new isolation model.

## References and related documents

- [Current WSL preparation](WSL-setup.md)
- [Legacy archive](WSL-agent-only-legacy.md)
- [Microsoft: export/import and distribution management](https://learn.microsoft.com/en-us/windows/wsl/basic-commands)
- [Microsoft: WSL setting scopes](https://learn.microsoft.com/en-us/windows/wsl/wsl-config)
- [Linux ACLs](https://man7.org/linux/man-pages/man5/acl.5.html)

- [Ubuntu: renaming an existing WSL through DistributionName](https://ubuntu.com/wsl/docs/stable/howto/manage-and-configure/)
