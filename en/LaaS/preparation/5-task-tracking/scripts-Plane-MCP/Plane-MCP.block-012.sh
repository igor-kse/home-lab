# Source: Plane-MCP.md
# Individual documented step; use the specified shell/user and preserve variables between steps.
env -i HOME=/home/agent USER=agent LOGNAME=agent PATH=/usr/local/bin:/usr/bin:/bin LANG=C.UTF-8 PLANE_WORKSPACE_SLUG="$PLANE_WORKSPACE_SLUG" /home/agent/.config/agent-mcp/plane/run
