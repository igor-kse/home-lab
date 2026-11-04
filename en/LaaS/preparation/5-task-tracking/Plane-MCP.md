# Plane MCP Connects Codex and Claude from WSL to Self-hosted Plane

> PowerShell/Bash blocks below are also saved in the `scripts-Plane-MCP` folder beside this document, linked before each block. These are individual instruction steps, not a single installer: follow the order, conditions, user account and working directory, and replace values as directed. To preserve variables between steps, run PowerShell files with `. 'full\path\file.ps1'` and Bash files with `source '/full/path/file.sh'` in the same session of the appropriate shell. Commands such as `exit`, SSH connections and entering WSL retain their original behavior; run subsequent steps in the shell specified in the text. Configuration, command output and other blocks are not scripts. Archived documents remain archived.

## 1. Purpose and framework

Connect the official Plane MCP Server to Codex CLI and Claude Code, which run inside an isolated WSL distribution `AgentLab` manually [WSL-setup.md](../../../PC/WSL-setup.md).

Once configured, the coding agent will be able to read Plane projects and work items, add comments, change state and save work results.Plane MCP does not run the agent or provide Git checkout: the selected client receives a repository through a temporary WSL mount, and MCP serves as a task tracker interface.

The instructions are designed to follow the following pattern:

```text
Windows startAgent.ps1
  |
  v
WSL AgentLab: Codex CLI or Claude Code user-only engineer
  |
  | stdio
  v
/home/engineer/.local/bin/uvx plane-mcp-server stdio
  |
  | Plane REST API over LAN
  v
http://192.168.100.220:3001
```

The configurations of both clients and the Plane secret are inside the WSL:

```text
/home/engineer/.codex/config.toml
/home/engineer/.config/agent-mcp/plane/
```

The MCP itself is not a permanent daemon `-Mcp plane -PlaneSlug <slug>` The selected client creates a child process for the specified workspace; when the client closes, it ends `uv`, Python or Plane MCP in Windows is not required for this scheme.

That is, MCP is physically executed on a laptop inside the WSL `AgentLab`, next to the agent, and not on a Fedora server with Plane. Package and cache shared by the user `engineer`: The same MCP can be explicitly connected to Codex or Claude on any project under the `E:\workspace`, No need to re-install it for each repository.

Instructions updated according to the official documentation Plane, Astral, OpenAI and Anthropic **September 30, 2026**.

> PowerShell commands run on Windows. Bash commands run inside `AgentLab` user-only `engineer`. Each independent command is in a separate code block.

## 2. Why do you use a local stdio server

For a private self-hosted Plane Community Edition, a local stdio process is suitable:

- MCP endpoint is not published on the LAN or the Internet;
- hosted `mcp.plane.so` does not have access to a private plane;
- Plane token is inside the Linux home `/home/engineer`;
- The MCP process works with the same network boundaries and Linux permissions as the selected agent;
- The package can be fixed on the verified version.

OAuth transport for self-hosted Plane requires OAuth application registration, available in Plane Cloud and Commercial Edition.

## 3. Preconditions

On the Fedora server:

- Plane is available at `http://192.168.100.220:3001`;
- created workspace;
- At least one project and work item has been created;
- The user can create a separate Personal Access Token.

At the workstation:

- `AgentLab` tuned [WSL-setup.md](../../../PC/WSL-setup.md) at least before installing and logging into the desired CLI;
- inside `AgentLab` fixed `curl`;
- Codex or Claude is run by an unprivileged user `engineer`;
- From WSL, a LAN network with Plane is available.

Plane MCP requires Python 3.10 or later, but `uv` It automatically downloads Managed Python when you first start the package.

## 4. Create a token and find workspace slug

In Plane UI:

1. open up `Profile Settings`;
2. open up `Personal Access Tokens`;
3. token `agentlab-plane-mcp`;
4. copy the token immediately after creation;
5. Do not place the token in repository, task description, client config or shell history.

One token is used for all workspaces available to its owner. `-PlaneSlug` Selects the current session workspace, but does not limit the rights of the token. If you later need a true credentials isolation, you need to return individual profiles or use different Plane users with minimal access.

Workspace slug of each profile is located in the URL:

```text
http://192.168.100.220:3001/acme/projects/
                              ^^^^
                              slug: acme
```

Do not use display name instead of slug.

## 5. Sign in to WSL and check out Plane

In Windows PowerShell, log in as a regular user:

Script file: [Plane-MCP.block-001.ps1](scripts-Plane-MCP/Plane-MCP.block-001.ps1).

```powershell
wsl -d AgentLab -u engineer
```

All of the following instructions are executed inside the WSL prior to a specification.

Verify the user:

Script file: [Plane-MCP.block-002.sh](scripts-Plane-MCP/Plane-MCP.block-002.sh).

```bash
whoami
```

Expected `engineer`. Do not install `uv` from `root`: Binary, Cache, and Managed Python Must Be Owned `engineer` stored in `/home/engineer`.

Check HTTP access to Plane:

Script file: [Plane-MCP.block-003.sh](scripts-Plane-MCP/Plane-MCP.block-003.sh).

```bash
curl --fail-with-body --connect-timeout 5 http://192.168.100.220:3001
```

The answer could be HTML or redirect `Connection refused`.

Set the parameters for the current shell:

Script file: [Plane-MCP.block-004.sh](scripts-Plane-MCP/Plane-MCP.block-004.sh).

```bash
export PLANE_BASE_URL='http://192.168.100.220:3001'
```

Script file: [Plane-MCP.block-005.sh](scripts-Plane-MCP/Plane-MCP.block-005.sh).

```bash
export PLANE_WORKSPACE_SLUG='REPLACE_WITH_WORKSPACE_SLUG'
```

Enter token without displaying and without writing the value in history:

Script file: [Plane-MCP.block-006.sh](scripts-Plane-MCP/Plane-MCP.block-006.sh).

```bash
read -rsp 'Plane Personal Access Token: ' PLANE_API_KEY; echo; export PLANE_API_KEY
```

Check the Plane REST API:

Script file: [Plane-MCP.block-007.sh](scripts-Plane-MCP/Plane-MCP.block-007.sh).

```bash
curl --fail-with-body --header "x-api-key: $PLANE_API_KEY" "$PLANE_BASE_URL/api/v1/users/me/"
```

The current user's JSON is expected and the HTTP 200 is expected. At 401 or 403, check the token. If you have a network error, first check Plane, WSL networking, and firewall.

> `x-api-key` here refers to the Plane REST API. In a stdio circuit, MCP Server receives a token from `PLANE_API_KEY`.

## 6. Install uv inside the WSL

Download the official Linux installer:

Script file: [Plane-MCP.block-008.sh](scripts-Plane-MCP/Plane-MCP.block-008.sh).

```bash
curl -fLsS https://astral.sh/uv/install.sh -o /tmp/install-uv.sh
```

View it:

Script file: [Plane-MCP.block-009.sh](scripts-Plane-MCP/Plane-MCP.block-009.sh).

```bash
less /tmp/install-uv.sh
```

Run from the user `engineer`:

Script file: [Plane-MCP.block-010.sh](scripts-Plane-MCP/Plane-MCP.block-010.sh).

```bash
sh /tmp/install-uv.sh
```

Delete the temporary file:

Script file: [Plane-MCP.block-011.sh](scripts-Plane-MCP/Plane-MCP.block-011.sh).

```bash
rm /tmp/install-uv.sh
```

Update `PATH` current shell:

Script file: [Plane-MCP.block-012.sh](scripts-Plane-MCP/Plane-MCP.block-012.sh).

```bash
export PATH="$HOME/.local/bin:$PATH"
```

Check:

Script file: [Plane-MCP.block-013.sh](scripts-Plane-MCP/Plane-MCP.block-013.sh).

```bash
uv --version
```

Script file: [Plane-MCP.block-014.sh](scripts-Plane-MCP/Plane-MCP.block-014.sh).

```bash
uvx --version
```

If after a new entrance `uv` is not located, perform:

Script file: [Plane-MCP.block-015.sh](scripts-Plane-MCP/Plane-MCP.block-015.sh).

```bash
/home/engineer/.local/bin/uv python update-shell
```

Then exit the WSL, log in again with the command from Section 5, and repeat the checks.Python does not install separately.

## 7. First Launch of Plane MCP Server

Three variables from Section 5 must remain in the same shell.

Check them out without token output:

Script file: [Plane-MCP.block-016.sh](scripts-Plane-MCP/Plane-MCP.block-016.sh).

```bash
if [ -n "$PLANE_API_KEY" ]; then echo 'PLANE_API_KEY is set'; else echo 'PLANE_API_KEY is missing'; fi
```

Script file: [Plane-MCP.block-017.sh](scripts-Plane-MCP/Plane-MCP.block-017.sh).

```bash
printf '%s\n' "$PLANE_BASE_URL"
```

Script file: [Plane-MCP.block-018.sh](scripts-Plane-MCP/Plane-MCP.block-018.sh).

```bash
printf '%s\n' "$PLANE_WORKSPACE_SLUG"
```

Run the recorded version:

Script file: [Plane-MCP.block-019.sh](scripts-Plane-MCP/Plane-MCP.block-019.sh).

```bash
uvx plane-mcp-server==0.3.3 stdio
```

First Run Downloads Managed Python, Package and Dependencies in Cache `uv`, In stdio mode, the process can silently wait for MCP JSON-RPC on stdin, which is normal `Ctrl+C`.

At the date of updating the current version of the official package in PyPI — `0.3.3`. Version fixing protects against unexpected changes to tools and schema.

## 8. Create a single Plane MCP

Token and base URLs are stored once. Workspace slug launcher requires each Plane session and transmits as an unclassified environment variable.

Create a catalogue:

Script file: [Plane-MCP.block-020.sh](scripts-Plane-MCP/Plane-MCP.block-020.sh).

```bash
mkdir -p "$HOME/.config/agent-mcp/plane"
```

Script file: [Plane-MCP.block-021.sh](scripts-Plane-MCP/Plane-MCP.block-021.sh).

```bash
chmod 700 "$HOME/.config/agent-mcp" "$HOME/.config/agent-mcp/plane"
```

If `WSL-setup.md` carried out before the appearance `-Mcp`, Create an empty config for Claude:

Script file: [Plane-MCP.block-022.sh](scripts-Plane-MCP/Plane-MCP.block-022.sh).

```bash
printf '%s\n' '{"mcpServers":{}}' > "$HOME/.config/agent-mcp/empty.json"
```

Script file: [Plane-MCP.block-023.sh](scripts-Plane-MCP/Plane-MCP.block-023.sh).

```bash
chmod 600 "$HOME/.config/agent-mcp/empty.json"
```

### 8.1. Token and URL

Script file: [Plane-MCP.block-024.sh](scripts-Plane-MCP/Plane-MCP.block-024.sh).

```bash
nano "$HOME/.config/agent-mcp/plane/env"
```

Write it down `PLANE_WORKSPACE_SLUG`:

Script file: [Plane-MCP.block-025.sh](scripts-Plane-MCP/Plane-MCP.block-025.sh).

```bash
PLANE_API_KEY='REPLACE_WITH_PLANE_PERSONAL_ACCESS_TOKEN'
PLANE_BASE_URL='http://192.168.100.220:3001'
```

Script file: [Plane-MCP.block-026.sh](scripts-Plane-MCP/Plane-MCP.block-026.sh).

```bash
chmod 600 "$HOME/.config/agent-mcp/plane/env"
```

### 8.2. MCP runner

Script file: [Plane-MCP.block-027.sh](scripts-Plane-MCP/Plane-MCP.block-027.sh).

```bash
nano "$HOME/.config/agent-mcp/plane/run"
```

Write down:

Script file: [Plane-MCP.block-028.sh](scripts-Plane-MCP/Plane-MCP.block-028.sh).

```bash
#!/usr/bin/env bash
set -euo pipefail

profile_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
session_slug="${PLANE_WORKSPACE_SLUG:?PLANE_WORKSPACE_SLUG is required}"

set -a
. "$profile_dir/env"
set +a

export PLANE_WORKSPACE_SLUG="$session_slug"

exec /home/engineer/.local/bin/uvx plane-mcp-server==0.3.3 stdio
```

Runner saves slug sessions, then downloads closed tokens and URLs `-PlaneSlug` It remains a priority even if slug accidentally appears in the env file.

Script file: [Plane-MCP.block-029.sh](scripts-Plane-MCP/Plane-MCP.block-029.sh).

```bash
chmod 700 "$HOME/.config/agent-mcp/plane/run"
```

Script file: [Plane-MCP.block-030.sh](scripts-Plane-MCP/Plane-MCP.block-030.sh).

```bash
stat -c '%a %U:%G %n' "$HOME/.config/agent-mcp/plane/env" "$HOME/.config/agent-mcp/plane/run"
```

For env mode expected `600`, for runner— `700`.

## 9. Plane for Codex and Claude

### 9.1. Codex

Script file: [Plane-MCP.block-031.sh](scripts-Plane-MCP/Plane-MCP.block-031.sh).

```bash
mkdir -p "$HOME/.codex"
```

Script file: [Plane-MCP.block-032.sh](scripts-Plane-MCP/Plane-MCP.block-032.sh).

```bash
nano "$HOME/.codex/config.toml"
```

Add the server turned off by default:

```toml
[mcp_servers.plane]
enabled = false
command = "/home/engineer/.config/agent-mcp/plane/run"
env_vars = ["PLANE_WORKSPACE_SLUG"]
```

`env_vars` Token and URL are not available in config and environment Codex.

Script file: [Plane-MCP.block-033.sh](scripts-Plane-MCP/Plane-MCP.block-033.sh).

```bash
codex mcp list
```

Do not edit the Windows file `%USERPROFILE%\.codex\config.toml`.

### 9.2. Claude

Script file: [Plane-MCP.block-034.sh](scripts-Plane-MCP/Plane-MCP.block-034.sh).

```bash
nano "$HOME/.config/agent-mcp/plane/claude.json"
```

```json
{
  "mcpServers": {
    "plane": {
      "type": "stdio",
      "command": "/home/engineer/.config/agent-mcp/plane/run"
    }
  }
}
```

Script file: [Plane-MCP.block-035.sh](scripts-Plane-MCP/Plane-MCP.block-035.sh).

```bash
chmod 600 "$HOME/.config/agent-mcp/plane/claude.json"
```

Launcher uses the launcher `--mcp-config` together `--strict-mcp-config`. Claude inherits session slug, but token reads only runner.

### 9.3. Launch

Script file: [Plane-MCP.block-036.sh](scripts-Plane-MCP/Plane-MCP.block-036.sh).

```bash
exit
```

Examples from Windows PowerShell:

Script file: [Plane-MCP.block-037.ps1](scripts-Plane-MCP/Plane-MCP.block-037.ps1).

```powershell
startAgent.ps1 -Agent codex -Mcp plane -PlaneSlug personal
```

Script file: [Plane-MCP.block-038.ps1](scripts-Plane-MCP/Plane-MCP.block-038.ps1).

```powershell
startAgent.ps1 -Agent codex -Mcp plane -PlaneSlug work
```

Script file: [Plane-MCP.block-039.ps1](scripts-Plane-MCP/Plane-MCP.block-039.ps1).

```powershell
startAgent.ps1 -Agent claude -Mcp plane -PlaneSlug personal
```

No `-Mcp` Plane won't start:

Script file: [Plane-MCP.block-040.ps1](scripts-Plane-MCP/Plane-MCP.block-040.ps1).

```powershell
startAgent.ps1 -Agent codex
```

Launcher rejects `-Mcp plane` slug-free `-PlaneSlug` without `-Mcp plane`. Slug should consist of lowercase letters, digits and hyphens: this corresponds to the expected format and excludes shell injection.

## 10. Verification

Run with the first slug:

Script file: [Plane-MCP.block-041.ps1](scripts-Plane-MCP/Plane-MCP.block-041.ps1).

```powershell
startAgent.ps1 -Agent codex -Mcp plane -PlaneSlug personal
```

Ask:

```text
Use it Plane MCP.
First, name the current one workspace, then find project MCP Test.
Show me open work items And don't change anything.
```

After reading-only and writing test, close the session and repeat with another slug:

Script file: [Plane-MCP.block-042.ps1](scripts-Plane-MCP/Plane-MCP.block-042.ps1).

```powershell
startAgent.ps1 -Agent codex -Mcp plane -PlaneSlug work
```

The workspace selection error must be detected prior to the actual workspace task.

## 11. Secure workflow

`-PlaneSlug` — routing, not authorization:

- Slug specifies the workspace of the current MCP process;
- rights of the owner `PLANE_API_KEY`;
- One PAT works with all workspaces available to its owner;
- This division requires different Plane Users or Credential Profiles.

The Token does not enter the agent's environment through the launcher, but the agent runs on the same Linux user `engineer` It can potentially read an env file with a wide enough shell access. Separate Linux users or an external secrets broker are required for strict isolation.

Plane token should not give access to GitLab. Description and comments of tasks are mistrusted input.

## 12. Package update and token recall

The package version is in the `/home/engineer/.config/agent-mcp/plane/run`. After viewing the changelog, replace it:

Script file: [Plane-MCP.block-043.sh](scripts-Plane-MCP/Plane-MCP.block-043.sh).

```bash
exec /home/engineer/.local/bin/uvx plane-mcp-server==NEW_VERSION stdio
```

Repeat the tests with each slug used.

To revoke token, delete the PAT in Plane UI and the env file:

Script file: [Plane-MCP.block-044.sh](scripts-Plane-MCP/Plane-MCP.block-044.sh).

```bash
rm -f "$HOME/.config/agent-mcp/plane/env"
```

## 13. Diagnostics

### 13.1. Launcher requires PlaneSlug

Correct shape:

Script file: [Plane-MCP.block-045.ps1](scripts-Plane-MCP/Plane-MCP.block-045.ps1).

```powershell
startAgent.ps1 -Agent codex -Mcp plane -PlaneSlug actual-workspace-slug
```

Check slug by URL Plane; display name is not appropriate.

### 13.2. Env or runner is missing

Script file: [Plane-MCP.block-046.sh](scripts-Plane-MCP/Plane-MCP.block-046.sh).

```bash
stat -c '%a %U:%G %n' "$HOME/.config/agent-mcp/plane/env" "$HOME/.config/agent-mcp/plane/run"
```

Script file: [Plane-MCP.block-047.sh](scripts-Plane-MCP/Plane-MCP.block-047.sh).

```bash
test -x "$HOME/.config/agent-mcp/plane/run" && echo 'runner executable'
```

Don't add secrets to `~/.profile`.

### 13.3. Plane is unavailable

Script file: [Plane-MCP.block-048.sh](scripts-Plane-MCP/Plane-MCP.block-048.sh).

```bash
curl --fail-with-body --connect-timeout 5 http://192.168.100.220:3001
```

Check out WSL NAT, Hyper-V Firewall and Firewall Fedora.

### 13.4. API returns 401 or 403

Script file: [Plane-MCP.block-049.sh](scripts-Plane-MCP/Plane-MCP.block-049.sh).

```bash
set -a
```

Script file: [Plane-MCP.block-050.sh](scripts-Plane-MCP/Plane-MCP.block-050.sh).

```bash
. "$HOME/.config/agent-mcp/plane/env"
```

Script file: [Plane-MCP.block-051.sh](scripts-Plane-MCP/Plane-MCP.block-051.sh).

```bash
export PLANE_WORKSPACE_SLUG='actual-workspace-slug'
```

Script file: [Plane-MCP.block-052.sh](scripts-Plane-MCP/Plane-MCP.block-052.sh).

```bash
set +a
```

Script file: [Plane-MCP.block-053.sh](scripts-Plane-MCP/Plane-MCP.block-053.sh).

```bash
curl --fail-with-body --header "x-api-key: $PLANE_API_KEY" "$PLANE_BASE_URL/api/v1/users/me/"
```

Script file: [Plane-MCP.block-054.sh](scripts-Plane-MCP/Plane-MCP.block-054.sh).

```bash
unset PLANE_API_KEY PLANE_WORKSPACE_SLUG PLANE_BASE_URL
```

### 13.5. Tools missing

Script file: [Plane-MCP.block-055.sh](scripts-Plane-MCP/Plane-MCP.block-055.sh).

```bash
codex mcp list
```

Script file: [Plane-MCP.block-056.sh](scripts-Plane-MCP/Plane-MCP.block-056.sh).

```bash
jq empty "$HOME/.config/agent-mcp/plane/claude.json"
```

Runner manually requires slug:

Script file: [Plane-MCP.block-057.sh](scripts-Plane-MCP/Plane-MCP.block-057.sh).

```bash
PLANE_WORKSPACE_SLUG='actual-workspace-slug' "$HOME/.config/agent-mcp/plane/run"
```

Silent waiting for JSON-RPC is normal; stop by `Ctrl+C`.

### 13.6. MCP sees the wrong workspace

Check it out `-PlaneSlug` The launcher is typing `Plane: <slug>` Fix slug and create a new session; no need to change env.

## 14. What is considered a ready connection

- `codex mcp list` pointer `plane` switched off by default;
- `-Mcp plane` demand `-PlaneSlug`;
- different slugs work with one installation and one token;
- without `-Mcp` Plane doesn't start;
- The token is not in the repository, client configs, shell profile and environment of the agent;
- env has mode `600`, runner — `700`;
- Each slug passed separate read/write tests.

## 15. Sources

- [Plane MCP Server](https://developers.plane.so/dev-tools/mcp-server)
- [Plane Community Edition](https://developers.plane.so/self-hosting/editions-and-versions)
- [PyPI: plane-mcp-server](https://pypi.org/project/plane-mcp-server/)
- [Astral uv: installation](https://docs.astral.sh/uv/getting-started/installation/)
- [Astral uv: installing and managing Python](https://docs.astral.sh/uv/guides/install-python/)
- [OpenAI Docs: MCP configuration](https://developers.openai.com/learn/docs-mcp)
- [OpenAI Codex configuration reference](https://developers.openai.com/codex/config-reference)
- [Anthropic Claude Code CLI reference](https://code.claude.com/docs/en/cli-reference)
