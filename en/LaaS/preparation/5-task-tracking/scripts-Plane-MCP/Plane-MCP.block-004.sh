# Source: Plane-MCP.md
# Individual documented step; use the specified shell/user and preserve variables between steps.
test -x /home/agent/.local/bin/uv && /home/agent/.local/bin/uv --version
test -x /home/agent/.local/bin/uvx && /home/agent/.local/bin/uvx --version
