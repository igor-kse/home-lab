# Source: WSL-agent-only-legacy.md
# Section: ## 7. Настроить непривилегированного пользователя
# Block: 49. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
gpasswd --delete engineer sudo
