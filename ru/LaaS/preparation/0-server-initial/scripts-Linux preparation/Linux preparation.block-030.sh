# Source: Linux preparation.md
# Section: ## 13. Структура `/srv`
# Block: 30. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo mkdir -p /srv/{app,postgres,forgejo,woodpecker,caddy,backups-local,health}
