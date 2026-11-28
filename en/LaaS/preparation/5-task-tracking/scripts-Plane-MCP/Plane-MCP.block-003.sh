# Source: Plane-MCP.md
# Individual documented step; use the specified shell/user and preserve variables between steps.
curl --noproxy '*' --silent --show-error --output /dev/null --write-out 'HTTP %{http_code}\n' --connect-timeout 5 --max-time 15 http://192.168.100.220:3001
