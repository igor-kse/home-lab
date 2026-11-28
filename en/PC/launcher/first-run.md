# Your first homeLab session: what to configure and why

> **Plane MCP setup for agent.** If `/mcp` shows `plane: failed` and the runner is missing, exit the current session and complete sections 3–9 of the [Plane MCP guide](../../LaaS/preparation/5-task-tracking/Plane-MCP.md). It installs uv and the runner in homeLab as agent. Registry does not install MCP. Check `/mcp` inside the session: a separate `codex mcp list` does not inherit its `-c` arguments.

> PowerShell/Bash blocks below are also saved in the `scripts-first-run` folder beside this document, linked before each block. These are individual instruction steps, not a single installer: follow the order, conditions, user account and working directory, and replace values as directed. To preserve variables between steps, run PowerShell files with `. 'full\path\file.ps1'` and Bash files with `source '/full/path/file.sh'` in the same session of the appropriate shell. Commands such as `exit`, SSH connections and entering WSL retain their original behavior; run subsequent steps in the shell specified in the text. Configuration, command output and other blocks are not scripts. Archived documents remain archived.

Updated on October 29, 2026, based on the migration from the legacy setup. This supplements the [migration guide](../WSL-migration-from-legacy.md) and [launcher README](README.md); it does not replace WSL preparation.

## How the setup works

`engineer` uses the IDE, GitLab, and personal SSH keys. `agent` runs the CLI and tests with its own settings. Restricting access to engineer's home protects those keys; temporary ACLs give the agent access to selected projects. The root helper grants and revokes access, but project code runs as an ordinary user. During a session, the human observes: concurrent IDE edits or builds could interfere with the agent's work.

A separate user does not isolate the network or publicly accessible services. Docker Desktop deserves particular attention: its API may provide capabilities beyond the selected project. Simply keeping the user out of the `docker` group is therefore insufficient.

## Where everything lives

| Location | Purpose |
| --- | --- |
| Windows: `E:\WSL\tools` | Launcher package: PowerShell scripts, helper source, and example registry |
| WSL: `/usr/local/lib/homelab-launcher/launcher.py` | Installed helper actually invoked by the launcher |
| WSL: `/etc/homelab-launcher/registry.json` | Active configuration: CLI, PATH, MCP servers, Plane workspaces, and isolation confirmation |
| WSL: `/var/lib/homelab-launcher` | Lock, access journal, and recovery state; this is not the configuration registry |
| WSL: `/builds/workspace` | Engineer's projects available for agent selection |
| WSL: `/home/agent` | The agent's own CLI installations, caches, and credentials |

The registry is owned by root but is **not located in `/root`**. It is not the Windows Registry either. `registry.example.json` is only a template: editing it does not change an existing registry.

Open the active file from PowerShell:

Script file: [first-run.block-001.ps1](scripts-first-run/first-run.block-001.ps1).

```powershell
wsl -d homeLab -u root -- nano /etc/homelab-launcher/registry.json
```

In nano, press `Ctrl+O`, then Enter to save, and `Ctrl+X` to exit. If nano is unavailable, use another Linux editor as root. Do not replace the entire JSON file with the example: that could erase your paths and Plane workspace list. Store tokens in restricted runner files, not in the registry.

## Tab completion and listing /builds as engineer

Shell completion needs directory read (`r`) and traversal (`x`) permissions. Earlier instructions granted engineer only `--x` on `/builds`: `cd /builds/workspace` worked, but `ls /builds` and completing entries inside `/builds` could fail. Grant engineer `r-x`, without write access to `/builds`. The `/builds/workspace` directory should be owned by engineer with read, write and traversal access.

For an existing installation, finish active launcher sessions and run in Windows PowerShell:

Script file: [enable-engineer-listing.ps1](scripts-first-run/enable-engineer-listing.ps1).

```powershell
wsl -d homeLab -u root -- setfacl -m u:engineer:r-x /builds
```

This changes only engineer's named ACL; root still owns `/builds`. Do not use `chmod 755`, recursive chmod/chown or permissions for everyone to fix completion. The launcher manages agent's ACL separately and preserves engineer's access.

As engineer, run `ls /builds`, then type `cd /builds/wo` and press Tab: it should complete to `/builds/workspace/`. Entering workspace and listing it should also work. No new shell session is needed.

If access still fails, run `wsl -d homeLab -u root -- getfacl -p /builds /builds/workspace` from PowerShell. Expect `user:engineer:r-x` on `/builds` without an effective ACL mask restriction, and engineer ownership with `rwx` on workspace. Completing `/bu` to `/builds` instead needs read access to the parent `/`; diagnose that separately without blindly changing system directory permissions.

## Installation and updates

You need **PowerShell 7 on Windows** and **Python 3.11+ inside WSL**. Windows PowerShell 5.1 is not supported. From the package directory:

Script file: [first-run.block-002.ps1](scripts-first-run/first-run.block-002.ps1).

```powershell
pwsh
.\install-launcher.ps1
```

Keep all package files together, including `launcher.py` and `registry.example.json`. The installer updates the installed helper and preserves the existing registry. Editing the Windows copy of `launcher.py` alone is not enough: run the installer again after updating the package. Finish the agent session before updating.

If `startAgent.ps1` is missing, check whether the new script was renamed to `.legacy-disabled` during migration. Restore the new script from the repository's `en/PC/launcher` directory; do not restore the legacy launcher that mounts directories and automatically terminates WSL. To invoke the script by name, the tools directory must be in PATH. From that directory, use `.\startAgent.ps1`.

## Docker: a decision before enabling the agent

During the October 29 check, agent had neither sudo privileges nor membership in the docker group. The standard `/run/docker.sock` was inaccessible, but the following socket was accessible:

```text
/mnt/wsl/docker-desktop/shared-sockets/host-services/backend.sock
```

The helper conservatively rejects accessible Docker Desktop sockets. We checked permissions; we did not perform privileged operations through the backend API. Do not work around this by disabling the check or applying a one-off chmod: Docker Desktop can recreate the socket.

To disable integration:

1. Save files and finish WSL builds and agent sessions.
2. In Docker Desktop, open **Settings → Resources → WSL Integration**.
3. Disable `homeLab`. If it is the default distro, also disable **Enable integration with my default WSL distro**.
4. Click **Apply** / **Apply & Restart**. Restarting Docker may interrupt running containers.
5. In PowerShell, run `wsl --terminate homeLab`. This stops all homeLab processes, including the IDE backend; reconnect the IDE afterward. This is a one-time step to apply settings, not the normal way to end a launcher session.
6. Check access as agent:

Script file: [first-run.block-003.ps1](scripts-first-run/first-run.block-003.ps1).

```powershell
wsl -d homeLab -u agent -- sh -c 'if test -w /mnt/wsl/docker-desktop/shared-sockets/host-services/backend.sock; then echo ACCESSIBLE; else echo BLOCKED; fi'
```

`BLOCKED` means this particular path is absent or not writable by the user. It is not a complete isolation check.

**Integration applies to the entire distribution.** Disabling Docker Desktop integration also removes engineer's previous way of accessing Docker inside homeLab. Work and tests that do not require Docker can continue; Testcontainers and Docker builds in homeLab must not be considered ready. They require a separately configured development environment or another verified runtime. Do not re-enable integration while assuming the agent remains isolated, and do not install a second daemon through apt as an improvised workaround.

## Checks and the meaning of isolationReviewed

`"isolationReviewed": false` is the initial state. It reminds the administrator to finish checking the environment. Setting it to `true` does not close sockets or fix permissions; it allows the launcher to proceed to the remaining checks and startup.

Before changing it:

- Check groups: `wsl -d homeLab -u root -- id agent`. The primary agent group and supplementary `users` group are allowed. The helper rejects `sudo`, `docker`, `lxd`, `disk`, and all other supplementary groups. Supplementary groups are cleared when the child process starts.
- Check sudo rules: `wsl -d homeLab -u root -- sudo -l -U agent`. The user should have no permitted commands, not merely be absent from the sudo group.
- Check `/etc/wsl.conf`: `automount.enabled=false`, `interop.enabled=false`, and `interop.appendWindowsPath=false`. Save your work and restart the distro after changing these settings.
- Verify that agent cannot read or traverse `/home/engineer`, use the human's SSH-agent socket, access Windows drives/executables, or access Docker sockets/APIs. Account for ACLs and network endpoints, not just group names. Secrets accessible within the project itself are also accessible to the agent.
- Repeat the checks after restarting Docker Desktop and homeLab. A successful check while Docker is stopped is insufficient if you intend to run Docker later.


### Manual access checks

Follow the detailed [step-by-step access checks in the Russian companion](../../../ru/PC/launcher/first-run.md#как-выполнить-ручные-проверки-доступа). Run them from Windows PowerShell 7 with Docker Desktop running, after agent sessions have ended. The companion covers effective home/ACL access, Windows mounts and interop, the actual engineer SSH-agent socket, Docker Unix sockets, configured TCP endpoints, expected results and inconclusive errors. Repeat after restarting Docker Desktop and homeLab before setting `isolationReviewed`.

To run the built-in preflight **without changing the registry, starting the CLI, or granting project access**, execute this in PowerShell:

Script file: [first-run.block-004.ps1](scripts-first-run/first-run.block-004.ps1).

```powershell
$audit = @'
import runpy
m = runpy.run_path('/usr/local/lib/homelab-launcher/launcher.py', run_name='audit')
cfg = m['read_registry']()
cfg['isolationReviewed'] = True  # In-memory copy only, to check the remaining conditions.
eng, agent = m['users']()
m['preflight'](cfg, eng, agent)
print('Preflight passed; registry unchanged')
'@
wsl -d homeLab -u root -- /usr/bin/python3 -I -c $audit
```

This diagnostic calls internal functions in the current helper version. It checks groups, WSL settings, active interop, read access to engineer's home, and access to known Docker sockets. It does not check every sudoers rule, SSH socket, network Docker API, or possible privilege escalation route; the manual checklist above is still necessary.

After the checks pass, the administrator opens the registry using the command above and changes only:

```json
"isolationReviewed": true
```

Keep the JSON valid, including the required commas between fields. If the access model changes—Docker, interop, sudo, or groups—set this back to `false` until you repeat the checks.

## Project selection and the first session

Script file: [first-run.block-005.ps1](scripts-first-run/first-run.block-005.ps1).

```powershell
startAgent.ps1 -Check
startAgent.ps1
```

`-Check` displays the project catalog, CLI/MCP profile, and `recoveryRequired` status. It **does not confirm** full isolation readiness or CLI/Plane authentication.

The launcher looks only at immediate subdirectories of `/builds/workspace`. For example, `/home/agent/elinotify` will not appear in the menu. The working checkout should belong to engineer and reside at `/builds/workspace/elinotify`. Before moving it, preserve uncommitted and ignored files; do not blindly delete the old copy.

Enter project numbers in the menu (`1` or `1,2`). For the entire workspace, first press **Enter**, then type `ALL` at the confirmation prompt. The first menu does not accept the word `ALL`. Selecting the entire workspace also grants access to files in its root; for the first check, select one small project without secrets.

Next, select MCP servers; Enter means none. If you select Plane, choose a workspace name from the registry's local list. Separately verify that the runner and its token are configured for agent. When the CLI exits, review the project changes; access is revoked, but the work remains.

## If startup stops

| Message | Action |
| --- | --- |
| PowerShell 7.0 required | Run `pwsh`, not Windows PowerShell 5.1 |
| `agent must have no supplementary groups` when `users` is the only supplementary group | The installed helper is outdated. Update the package and rerun the installer; do not grant sudo as a workaround |
| `forbidden supplementary group IDs` | Check `id agent`, investigate the extra groups, and remove unnecessary privileges |
| `Set isolationReviewed=true only after migration checks` | Complete the checks above, then explicitly confirm them in the active registry |
| `agent can access engineer home or Docker socket` | Remove the access; for Docker Desktop, start with the Docker section above |
| `projects: []` | Check the checkout's actual location; agent's home directory is not scanned |
| `Session failed ... use -Recover if cleanup was interrupted` | Read the preceding helper message. This is a generic failure message, not a requirement to run recovery every time |

If `-Check` reports `recoveryRequired: true`, finish any live session and run `startAgent.ps1 -Recover`. With `false`, a preflight error alone does not require recovery. Do not manually delete the journal just to allow another launch.

## What the migration has confirmed

As of October 29, 2026, the helper had been updated to allow the `users` group, and 11 tests had passed previously. After Docker integration was disabled, the user obtained `BLOCKED`. Live checks then confirmed no sudo privileges, no access to engineer's home, disabled interop, and a successful built-in preflight. The checked local Docker TCP ports, 2375/2376, were closed; this was not a network scan.

An attempt to write `isolationReviewed=true` automatically was blocked by the tool's approval review. A successful flag update and a complete CLI session with Plane were **not confirmed in this chat**. Check the actual registry; this report does not replace checks after future changes. Restoring engineer's Docker/Testcontainers workflow after disabling integration also remains a separate unfinished task.

Integration settings reference: [Docker Desktop WSL](https://docs.docker.com/desktop/features/wsl/).
