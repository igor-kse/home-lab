# Plane MCP: Codex and Claude in homeLab

Updated November 28, 2026. This guide matches the interactive `startAgent.ps1` in this repository.

## 0. Where to start

If `/mcp` shows `plane: failed` and `/home/agent/.config/agent-mcp/plane/run` does not exist, **start at section 3 and complete sections 3–9 in order**. First find the actual slug and prepare a token using section 2. There is no need to reinstall Plane, WSL or the launcher for this issue.

Exit the current agent session normally before setup. Run setup manually in a separate terminal: the launcher allows one session and terminates all `agent` processes during cleanup. Exit the setup shell with `exit` before starting the launcher again.

Run PowerShell blocks in Windows and Bash blocks in the same WSL shell as `agent` unless stated otherwise. The adjacent scripts are individual steps, not an installer. Source Bash steps that define variables in that same shell. Text/JSON blocks are file contents or examples, not shell commands. Do not run all scripts automatically.

## 1. Connection architecture

`Windows startAgent.ps1 → WSL homeLab / agent → local stdio runner → Plane REST API`.

Projects live in `/builds/workspace`; the launcher grants temporary ACL access to selected directories. MCP neither mounts projects nor creates checkouts.

- `engineer` is the human user's account with its own keys.
- `agent` has its own uv, cache, runner and credentials under `/home/agent`.
- `/etc/homelab-launcher/registry.json` specifies the runner path and workspace list; it does not install dependencies or create the runner.
- Codex receives MCP settings through `-c` arguments; Claude receives `--strict-mcp-config` and `--mcp-config`. This launcher does not require a Plane entry in the user's `config.toml`, or `claude.json`/`empty.json` files.
- The launcher clears the environment and does not load shell profiles. The runner below uses absolute paths.

Do not copy engineer's home or secrets or grant agent access to them. The launcher installer installs the helper/registry, not Plane MCP. See [WSL setup](../../../PC/WSL-setup.md).

## 2. Prepare the URL, slug and token

Open your Plane instance. In `http://192.168.100.220:3001/acme/projects/`, the slug is `acme`. Use the workspace switcher to find your workspaces. `personal` in older examples is a placeholder, not a discovered workspace.

Create a separate Personal Access Token in Plane profile settings, or use a suitable token already prepared for this connection. Keep it for section 5; do not paste it into chat, Git, registry or a command line. Token permissions determine access; choosing a slug does not restrict those permissions.

The example URL below is `http://192.168.100.220:3001`. Replace it if your instance uses another address. This guide uses local stdio, not the public hosted MCP endpoint.

## 3. Enter WSL as agent and check connectivity

In Windows PowerShell:

Step script: [Plane-MCP.block-001.ps1](scripts-Plane-MCP/Plane-MCP.block-001.ps1).

```powershell
wsl -d homeLab -u agent --cd /home/agent
```

In WSL:

Step script: [Plane-MCP.block-002.sh](scripts-Plane-MCP/Plane-MCP.block-002.sh).

```bash
id -un
printf '%s\n' "$HOME"
command -v curl
command -v python3
```

Expect `agent`, `/home/agent`, and available curl/python3. If the user or HOME differs, stop and correct the login. Python 3 is also required by the launcher. Do not run the following setup as root.

Step script: [Plane-MCP.block-003.sh](scripts-Plane-MCP/Plane-MCP.block-003.sh).

```bash
curl --noproxy '*' --silent --show-error --output /dev/null --write-out 'HTTP %{http_code}\n' --connect-timeout 5 --max-time 15 http://192.168.100.220:3001
```

HTTP 200 or a redirect confirms web connectivity only, not the token, slug or MCP. Resolve network errors first.

## 4. Install uv and prepare the package

Run every command in this section in the **WSL homeLab terminal as agent** opened in section 3, not in Windows PowerShell. `uv` is Python tooling from Astral; its companion `uvx` will run Plane MCP and prepare its dependencies. This step installs those utilities, not the Plane service itself.

First check whether both executables are installed:

Step script: [Plane-MCP.block-004.sh](scripts-Plane-MCP/Plane-MCP.block-004.sh).

```bash
test -x /home/agent/.local/bin/uv && /home/agent/.local/bin/uv --version
test -x /home/agent/.local/bin/uvx && /home/agent/.local/bin/uvx --version
```

If **both commands print the versions** of `uv` and `uvx` without errors, skip blocks 005 and 006 and continue to block 007, which downloads the Plane MCP package below. If either command prints nothing or fails, install the utilities.

The next block downloads the **Linux uv installer from the official Astral website**: [astral.sh/uv/install.sh](https://astral.sh/uv/install.sh). You do not need to find or download anything in a browser. Paste the whole block into the current WSL terminal: `mktemp -d` creates a private temporary directory, `curl` saves `install.sh` there, and `less` opens it for inspection. This step does not run the installer yet.

Step script: [Plane-MCP.block-005.sh](scripts-Plane-MCP/Plane-MCP.block-005.sh).

```bash
uv_install_dir="$(mktemp -d)"
curl --fail --location --silent --show-error https://astral.sh/uv/install.sh -o "$uv_install_dir/install.sh"
less "$uv_install_dir/install.sh"
```

Press **q** to exit the `less` viewer. If the download failed, resolve the error and repeat block 005 before installing.

Then run the next block **in the same WSL terminal** so the `uv_install_dir` variable from the previous step is still available. The first command runs the downloaded installer as agent and installs `uv`/`uvx` in `/home/agent/.local/bin` without modifying shell profiles. The remaining commands remove the temporary installer and check the result. Both final checks should print versions; resolve installation errors before downloading Plane MCP.

Step script: [Plane-MCP.block-006.sh](scripts-Plane-MCP/Plane-MCP.block-006.sh).

```bash
UV_INSTALL_DIR=/home/agent/.local/bin UV_NO_MODIFY_PATH=1 sh "$uv_install_dir/install.sh"
rm -- "$uv_install_dir/install.sh"
rmdir -- "$uv_install_dir"
unset uv_install_dir
/home/agent/.local/bin/uv --version
/home/agent/.local/bin/uvx --version
```

Once uv and uvx are available, run the next block **in the same WSL environment as agent**. It uses uvx to download `plane-mcp-server` version `0.3.3` and its dependencies, then prints the installed version using Python package metadata. Expect `plane-mcp-server 0.3.3`. This version does not support a `--help` server mode; do not pass that argument to the server. This prepares the local MCP tool; it does not reinstall the Plane server. Downloading in advance avoids spending the first MCP connection timeout on installation:

Step script: [Plane-MCP.block-007.sh](scripts-Plane-MCP/Plane-MCP.block-007.sh).

```bash
/home/agent/.local/bin/uvx --python 3.12 --from plane-mcp-server==0.3.3 python -c 'from importlib.metadata import version; print("plane-mcp-server", version("plane-mcp-server"))'
```

Internet access is required. uv downloads managed Python if needed. Version `0.3.3` is retained as a pin, not a promise of compatibility with every Plane version. Resolve installation errors before continuing.

## 5. Create the private credentials file

Step script: [Plane-MCP.block-008.sh](scripts-Plane-MCP/Plane-MCP.block-008.sh).

```bash
umask 077
mkdir -p /home/agent/.config/agent-mcp/plane
chmod 700 /home/agent/.config/agent-mcp /home/agent/.config/agent-mcp/plane
touch /home/agent/.config/agent-mcp/plane/env
chmod 600 /home/agent/.config/agent-mcp/plane/env
nano /home/agent/.config/agent-mcp/plane/env
```

Enter real values in the editor. Do not replace an existing working token with a placeholder. This is file content, not shell commands:

```text
PLANE_API_KEY='REPLACE_WITH_YOUR_TOKEN'
PLANE_BASE_URL='http://192.168.100.220:3001'
```

Do not set the slug here. The file uses Bash syntax and is sourced by the runner. The agent can read its own token; mode 600 protects against other ordinary users, not agent itself.

## 6. Create the runner

This command backs up an existing runner before replacing it. Paste the entire block:

Step script: [Plane-MCP.block-009.sh](scripts-Plane-MCP/Plane-MCP.block-009.sh).

```bash
if [ -e /home/agent/.config/agent-mcp/plane/run ]; then
  cp -p /home/agent/.config/agent-mcp/plane/run "/home/agent/.config/agent-mcp/plane/run.backup.$(date +%s)"
fi
cat > /home/agent/.config/agent-mcp/plane/run <<'PLANE_RUNNER'
#!/bin/bash
set -euo pipefail
session_slug="${PLANE_WORKSPACE_SLUG:?PLANE_WORKSPACE_SLUG is required}"
credentials=/home/agent/.config/agent-mcp/plane/env
uvx=/home/agent/.local/bin/uvx
[[ -r "$credentials" ]] || { echo 'Plane MCP: credentials file is missing or unreadable' >&2; exit 1; }
[[ -x "$uvx" ]] || { echo 'Plane MCP: /home/agent/.local/bin/uvx is missing or not executable' >&2; exit 1; }
set -a
. "$credentials"
set +a
: "${PLANE_API_KEY:?PLANE_API_KEY is missing}"
: "${PLANE_BASE_URL:?PLANE_BASE_URL is missing}"
export PLANE_WORKSPACE_SLUG="$session_slug"
exec "$uvx" --python 3.12 plane-mcp-server==0.3.3 stdio
PLANE_RUNNER
chmod 700 /home/agent/.config/agent-mcp/plane/run
/bin/bash -n /home/agent/.config/agent-mcp/plane/run
stat -c '%a %U:%G %n' /home/agent/.config/agent-mcp/plane/env /home/agent/.config/agent-mcp/plane/run
```

Expect agent ownership and modes 600 for env, 700 for run. Diagnostic messages go to stderr, preserving MCP stdout. The launcher-selected slug takes priority even if the env file accidentally contains another slug.

## 7. Check the API and launch without a shell profile

Enter the actual slug, not the display name:

Step script: [Plane-MCP.block-010.sh](scripts-Plane-MCP/Plane-MCP.block-010.sh).

```bash
read -rp 'Plane workspace slug: ' PLANE_WORKSPACE_SLUG
export PLANE_WORKSPACE_SLUG
```

This read-only projects request does not print the token. Credentials are loaded in a subshell only:

Step script: [Plane-MCP.block-011.sh](scripts-Plane-MCP/Plane-MCP.block-011.sh).

```bash
(
  set -a
  . /home/agent/.config/agent-mcp/plane/env
  set +a
  /usr/bin/python3 - <<'PLANE_CHECK'
import json, os, urllib.request, urllib.error
from urllib.parse import quote
base = os.environ['PLANE_BASE_URL'].rstrip('/')
slug = os.environ['PLANE_WORKSPACE_SLUG']
url = base + '/api/v1/workspaces/' + quote(slug, safe='') + '/projects/'
request = urllib.request.Request(url, headers={'x-api-key': os.environ['PLANE_API_KEY']})
try:
    opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))
    with opener.open(request, timeout=15) as response:
        data = json.load(response)
        print('Workspace projects API: HTTP', response.status)
        projects = data if isinstance(data, list) else data.get('results', [])
        print('Projects returned on this page:', len(projects))
except urllib.error.HTTPError as error:
    print('Workspace projects API: HTTP', error.code)
    raise SystemExit(1)
except (urllib.error.URLError, TimeoutError):
    print('Network error: check Plane URL and WSL connectivity')
    raise SystemExit(1)
PLANE_CHECK
)
```

HTTP 200 confirms access to the selected workspace's project list, not MCP handshake. For 401/403 check credentials/permissions; for 404 check slug, workspace access and API URL. Do not print the env file to diagnose errors.

Start the runner with a minimal environment and no token in its arguments:

Step script: [Plane-MCP.block-012.sh](scripts-Plane-MCP/Plane-MCP.block-012.sh).

```bash
env -i HOME=/home/agent USER=agent LOGNAME=agent PATH=/usr/local/bin:/usr/bin:/bin LANG=C.UTF-8 PLANE_WORKSPACE_SLUG="$PLANE_WORKSPACE_SLUG" /home/agent/.config/agent-mcp/plane/run
```

If it remains running waiting for input, stop it with Ctrl+C. This checks process startup, not handshake; section 9 checks the connection. Resolve errors before using the launcher. If registry uses a custom path, repeat with that PATH too. Missing uvx on PATH is not an issue for this runner: its path is absolute.

Exit the setup shell:

Step script: [Plane-MCP.block-013.sh](scripts-Plane-MCP/Plane-MCP.block-013.sh).

```bash
exit
```

## 8. Check the launcher registry

Open the administrative registry from Windows PowerShell:

Step script: [Plane-MCP.block-014.ps1](scripts-Plane-MCP/Plane-MCP.block-014.ps1).

```powershell
wsl -d homeLab -u root --cd / -- nano /etc/homelab-launcher/registry.json
```

Merge these fields into the existing JSON, preserving agents, path, defaultAgent, isolationReviewed and other MCP entries. Do not replace the entire file or change the isolation flag to enable MCP. Replace the example slug acme with the verified value:

```json
{
  "mcps": {
    "plane": {
      "label": "Plane",
      "command": "/home/agent/.config/agent-mcp/plane/run",
      "args": []
    }
  },
  "planeWorkspaces": [
    {"label": "My projects", "slug": "acme"}
  ]
}
```

No token belongs in registry. Workspaces come from this local list; they are not discovered from Plane. Leave a correct runner path unchanged. The launcher installer preserves an existing registry.

## 9. Start and verify real tools

In Windows PowerShell:

Step script: [Plane-MCP.block-015.ps1](scripts-Plane-MCP/Plane-MCP.block-015.ps1).

```powershell
startAgent.ps1 -Check
startAgent.ps1
```

`-Check` inspects the catalog/config but does not start MCP. Select a project, Plane MCP, the workspace and confirm launch. The current launcher does not support the old `-Agent`, `-Mcp`, `-PlaneSlug` flags. The CLI comes from defaultAgent, or a menu when it is null.

Inside Codex run `/mcp`, then `/mcp verbose` if needed. Expect connected plane and available tools. Ask:

```text
Use only Plane MCP to check access. List projects in the selected workspace without changing anything. If tools are unavailable, say so; do not treat an HTTP check as an MCP check.
```

Compare the projects with Plane UI. Test writes separately on a test work item only if needed. To switch workspace, exit and select another on the next launch. In Claude inspect MCP through its interface and make the same read-only request.

## 10. Troubleshooting this setup

| Symptom | Check |
| --- | --- |
| `plane: failed (0 tools)` | Actual command/args passed to the current process, runner existence, startup as agent using sections 6–7, and startup/handshake errors in this session's logs. |
| Runner `No such file or directory` | Sections 3–6. Registry does not install the runner. Check agent paths, not engineer paths from the old guide. |
| Standalone `codex mcp list` says `No MCP servers configured yet` | That command does not inherit the interactive process's `-c` arguments. It cannot establish absence of Plane from that session. Use `/mcp` inside it. |
| `Auth: Unsupported` | Does not by itself prove a bad Plane token. The stdio runner loads credentials. Find the actual startup/API error. |
| Homepage HTTP 200 | Does not verify token, workspace or MCP. Complete sections 7 and 9. |
| First-start error/timeout | Finish package download in section 4, then check the minimal environment. Do not blindly raise timeouts. |
| Unexpected projects | Compare the selected slug with registry and Plane URL; check token permissions. Restart with the right selection. |

Look for a Plane startup/handshake error in the current session's logs. Do not publish full environments, credentials, raw process arguments that may contain secrets, or unreviewed logs. If logs are unavailable, state that explicitly rather than inferring an error.

Ready means: runner/dependencies installed for agent; workspace API responds; `/mcp` exposes tools; a read-only MCP request returns the expected projects. This document does not establish that those checks passed on any particular machine.

To upgrade, review release notes, change the pinned version in the runner, pre-download the package and repeat sections 7–9. To revoke access, revoke the token in Plane and end the current MCP session; deleting a local file does not revoke a token.

## Sources

- [Plane MCP: stdio, environment variables, API](https://developers.plane.so/dev-tools/mcp-server)
- [uv installation](https://docs.astral.sh/uv/getting-started/installation/)
- [uv installer options](https://docs.astral.sh/uv/reference/installer/)
- [Codex MCP](https://learn.chatgpt.com/docs/extend/mcp)
- [HomeLab launcher](../../../PC/launcher/README.md)
