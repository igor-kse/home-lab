# Source: WSL-migration-from-legacy.md
# Section: ## 1. Record the initial state
# Block: 2. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
id
cat /etc/wsl.conf
findmnt -t drvfs
command -v git java node npm
