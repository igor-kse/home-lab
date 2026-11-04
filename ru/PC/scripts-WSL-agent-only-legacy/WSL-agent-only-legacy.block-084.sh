# Source: WSL-agent-only-legacy.md
# Section: ## 11. Создать доверенный скрипт запуска сессии
# Block: 84. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
printf '%s\n' '{"mcpServers":{}}' > "$HOME/.config/agent-mcp/empty.json"
