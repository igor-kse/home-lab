# Source: WSL-setup.md
# Section: ## 2. Check the distribution
# Block: 1. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
wsl --version
wsl --list --verbose
wsl -d homeLab -u engineer -- id
