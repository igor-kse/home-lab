# Source: WSL-migration-from-legacy.md
# Section: ## 1. Зафиксировать исходное состояние
# Block: 1. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
wsl --list --verbose
wsl --version
Get-Command startAgent.ps1 -All
Get-Content "$env:USERPROFILE\.wslconfig"
