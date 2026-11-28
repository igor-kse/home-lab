# Interactive homeLab launcher

> **Plane MCP setup for agent.** If `/mcp` shows `plane: failed` and the runner is missing, exit the current session and complete sections 3–9 of the [Plane MCP guide](../../LaaS/preparation/5-task-tracking/Plane-MCP.md). It installs uv and the runner in homeLab as agent. Registry does not install MCP. Check `/mcp` inside the session: a separate `codex mcp list` does not inherit its `-c` arguments.

> PowerShell/Bash blocks below are also saved in the `scripts-README` folder beside this document, linked before each block. These are individual instruction steps, not a single installer: follow the order, conditions, user account and working directory, and replace values as directed. To preserve variables between steps, run PowerShell files with `. 'full\path\file.ps1'` and Bash files with `source '/full/path/file.sh'` in the same session of the appropriate shell. Commands such as `exit`, SSH connections and entering WSL retain their original behavior; run subsequent steps in the shell specified in the text. Configuration, command output and other blocks are not scripts. Archived documents remain archived.

`startAgent.ps1` replaces the legacy launcher. Requirements: PowerShell 7, Linux Python 3.11+, and ext4 with POSIX ACLs. Install the Linux helper separately. The script does not migrate WSL or create users automatically.

## Normal startup

Before your first session, read the [setup and troubleshooting walkthrough](first-run.md): where the registry lives, why `isolationReviewed` is required, how to check Docker, and what `-Check` means. It also records the migration results as of October 29, 2026, separately from the intended design.

The `agent` user may belong to the supplementary `users` group, whose GID is resolved by name. Other supplementary groups block startup. The helper clears all supplementary groups when launching the CLI. Do not grant the `users` group access to personal keys or privileged resources.

Script file: [README.block-001.ps1](scripts-README/README.block-001.ps1).

```powershell
startAgent.ps1
```

1. The launcher lists immediate subdirectories of `/builds/workspace`, including hidden directories. Select them using comma-separated numbers.
2. Pressing Enter without selecting projects offers the entire workspace, then requires you to type `ALL`. `q` cancels startup.
3. Select MCP connections; Enter means no MCP.
4. If you select Plane, choose a workspace name from the registry. You do not enter its slug manually.
5. Confirm the summary. The agent works directly in the selected projects while the human observes in IDEA.

The CLI comes from `defaultAgent`. If that value is `null`, a Codex/Claude menu appears. For multiple projects, the first selected project becomes the working directory and the others are passed through `--add-dir`. This avoids granting access to the entire workspace merely to provide a common working directory.

## Installation after migration

First complete the [homeLab migration](../WSL-migration-from-legacy.md): rename the distro, prepare `engineer` and `agent`, create `/builds/workspace`, restrict home directories, and disable interop/automount. Do not run the new helper in legacy AgentLab merely to work around a missing homeLab distro.

In PowerShell 7 on Windows, from this directory or the installed `E:\WSL\tools` package:

Script file: [README.block-002.ps1](scripts-README/README.block-002.ps1).

```powershell
.\install-launcher.ps1
```

The installer places the helper at `/usr/local/lib/homelab-launcher/launcher.py`, creates `/etc/homelab-launcher/registry.json`, and prepares the root-only `/var/lib/homelab-launcher` directory. It does not overwrite an existing registry. Helper updates are blocked during active or unfinished sessions; the previous helper version is saved alongside the installed file. The installer does not change `.wslconfig`, users, Docker, or projects.

Check executable paths and PATH as agent. If Node was installed through nvm, put its actual `bin` directory in the registry: the launcher deliberately does not run a login shell or the user's profile.

Edit the registry in an administrative session:

Script file: [README.block-003.ps1](scripts-README/README.block-003.ps1).

```powershell
wsl -d homeLab -u root --cd / -- nano /etc/homelab-launcher/registry.json
```

If nano is unavailable, use another editor from a root shell. Do not edit this configuration as agent.

`registry.example.json` includes Plane as a configuration template. If you do not need Plane, remove its entry from `mcps`. Before using Plane, configure the runner and its credentials specifically for agent. The runner must read its own environment file and respect the supplied `PLANE_WORKSPACE_SLUG`, rather than always replacing it with a fixed slug. Do not put the token in the registry or command arguments. Engineer's existing runner is not copied automatically.

Enter the actual workspace names and slugs in `planeWorkspaces` once. For example, only if these workspaces really exist:

```json
"planeWorkspaces": [
  {"label": "Personal projects", "slug": "personal"},
  {"label": "Work", "slug": "work"}
]
```

The current list is local: undocumented Plane APIs and browser cookies are not used. The MCP registry supports stdio (`command`, `args`), including wrappers for HTTP services. Direct HTTP transport is not implemented in this version.

`isolationReviewed` defaults to `false`. Set it to `true` only after completing the main guide's checks: agent must have no sudo privileges, privileged group membership, access to the personal home directory, Windows executables, or Docker sockets/APIs. This is an administrator's confirmation, not an automatic proof of isolation. The helper additionally checks groups, WSL settings, active binfmt interop, and access to known Docker sockets. It does not scan the entire network for unsecured Docker APIs. If Docker Desktop grants agent access, separate the environments first; do not bypass the check.

Inspect the catalog and configuration without granting access:

Script file: [README.block-004.ps1](scripts-README/README.block-004.ps1).

```powershell
startAgent.ps1 -Check
```

`-Check` displays the menu/registry and whether an unfinished session exists. Full preflight checks run at startup. Use a test project without secrets for the first real session.

## Permissions, recovery, and limitations

- The root helper does not run Git or the CLI as root. Git status runs as engineer; the CLI runs as agent with a sanitized environment.
- ACLs, modes, and ownership are journaled before the workspace is changed. The entire workspace is checked at startup to prevent access to unselected public files or permissions left over from earlier sessions.
- One agent UID supports one session, which may include multiple projects. Do not use this UID for persistent services, cron jobs, or other interactive processes.
- On exit, `/builds` is closed to agent, all agent processes are terminated, and permissions are restored. New, replaced, and renamed files remain; they become engineer-owned with private permissions: 600, or 700 for directories/executables. Existing objects' permissions are restored from the journal.
- A separate guard restores access permissions if the root supervisor dies. Abrupt WSL termination or a power failure requires recovery at the next startup; a saved journal blocks a new session.

Script file: [README.block-005.ps1](scripts-README/README.block-005.ps1).

```powershell
startAgent.ps1 -Recover
```

Recovery does not run over a live session and never stops WSL. If traversal fails, the gate stays closed and the journal is retained. Fix the cause manually, then retry recovery. Guard log: `/var/lib/homelab-launcher/guard.log`.

**Conservative limitations of this first version:** startup rejects symlinks in the workspace, including internal ones, file hardlinks, nested mounts, special files, setuid/setgid, external `.git` files, and Git alternates. This may affect node_modules, .venv, and linked worktrees. Do not delete them automatically to get startup to pass; move dependencies to separate caches or implement and verify link support. A symlink created by the agent during a session is retained during cleanup without following it; review it before the next startup. The human must not concurrently move directories or change mounts or permissions.

The `/builds` root must remain root-owned and unwritable by engineer/agent; the workspace belongs to engineer. The helper uses pinned file descriptors and `O_NOFOLLOW` when changing permissions. A separate UID and ACLs do not provide network isolation or revoke data already copied into agent's home.

For Codex, the launcher first reads the actual MCP list, disables unselected servers individually, configures selected servers, then verifies the resulting set and transports. An empty MCP table does not clear merged configuration. An incompatible CLI causes startup to abort with cleanup. Claude uses `--strict-mcp-config` with an explicitly constructed list. Built-in command approvals remain enabled.

## Development checks

Script file: [README.block-006.ps1](scripts-README/README.block-006.ps1).

```powershell
.\test-menu.ps1
```

Run Linux tests as root in a test environment:

Script file: [README.block-007.sh](scripts-README/README.block-007.sh).

```bash
python3 test_launcher.py
```

They use temporary directories and numeric UIDs 60101/60102, which must be unused. Tests do not create real user accounts. They cover selection and ACLs, cleanup, supervisor SIGKILL, link protections, multiple directories, and a new session following an earlier one. They do not verify actual CLI authentication, Plane, or every Docker Desktop mechanism.

References: [Codex CLI](https://learn.chatgpt.com/docs/cli/reference), [Codex configuration](https://learn.chatgpt.com/docs/config-file/config-reference), [Claude CLI](https://code.claude.com/docs/en/cli-reference), [POSIX ACL](https://man7.org/linux/man-pages/man5/acl.5.html).
