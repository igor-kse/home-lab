# Source: Plane-MCP.md
# Section: ### 13.2. Env или runner отсутствует
# Block: 46. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
stat -c '%a %U:%G %n' "$HOME/.config/agent-mcp/plane/env" "$HOME/.config/agent-mcp/plane/run"
