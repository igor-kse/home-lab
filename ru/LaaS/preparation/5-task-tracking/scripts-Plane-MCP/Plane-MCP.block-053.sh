# Source: Plane-MCP.md
# Section: ### 13.4. API возвращает 401 или 403
# Block: 53. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
curl --fail-with-body --header "x-api-key: $PLANE_API_KEY" "$PLANE_BASE_URL/api/v1/users/me/"
