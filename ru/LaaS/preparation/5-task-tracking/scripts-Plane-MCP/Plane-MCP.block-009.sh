# Source: Plane-MCP.md
# Individual documented step; use the specified shell/user and preserve variables between steps.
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
