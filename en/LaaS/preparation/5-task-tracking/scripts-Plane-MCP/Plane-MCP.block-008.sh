# Source: Plane-MCP.md
# Individual documented step; use the specified shell/user and preserve variables between steps.
umask 077
mkdir -p /home/agent/.config/agent-mcp/plane
chmod 700 /home/agent/.config/agent-mcp /home/agent/.config/agent-mcp/plane
touch /home/agent/.config/agent-mcp/plane/env
chmod 600 /home/agent/.config/agent-mcp/plane/env
nano /home/agent/.config/agent-mcp/plane/env
