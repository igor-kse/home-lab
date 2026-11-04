# Source: Postgres-main.md
# Section: ## 12. Daily Diagnostic commands
# Block: 80. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker compose exec postgres-main psql -U postgres -d postgres -c '\l+'
