# Source: Plane-MCP.md
# Section: ### 8.2. MCP runner
# Block: 28. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
#!/usr/bin/env bash
set -euo pipefail

profile_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
session_slug="${PLANE_WORKSPACE_SLUG:?PLANE_WORKSPACE_SLUG is required}"

set -a
. "$profile_dir/env"
set +a

export PLANE_WORKSPACE_SLUG="$session_slug"

exec /home/engineer/.local/bin/uvx plane-mcp-server==0.3.3 stdio
