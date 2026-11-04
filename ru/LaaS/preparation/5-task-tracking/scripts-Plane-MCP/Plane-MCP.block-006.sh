# Source: Plane-MCP.md
# Section: ## 5. Войти в WSL и проверить Plane
# Block: 6. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
read -rsp 'Plane Personal Access Token: ' PLANE_API_KEY; echo; export PLANE_API_KEY
