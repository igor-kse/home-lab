# Source: Postgres-main.md
# Section: ## 2. Проверить prerequisites
# Block: 6. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo ss -lntp | grep ':15432\b' || true
