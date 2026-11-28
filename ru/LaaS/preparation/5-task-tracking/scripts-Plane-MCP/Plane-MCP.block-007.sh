# Source: Plane-MCP.md
# Individual documented step; use the specified shell/user and preserve variables between steps.
/home/agent/.local/bin/uvx --python 3.12 --from plane-mcp-server==0.3.3 python -c 'from importlib.metadata import version; print("plane-mcp-server", version("plane-mcp-server"))'
