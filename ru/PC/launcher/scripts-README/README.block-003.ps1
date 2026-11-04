# Source: README.md
# Section: ## Установка после миграции
# Block: 3. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
wsl -d homeLab -u root --cd / -- nano /etc/homelab-launcher/registry.json
