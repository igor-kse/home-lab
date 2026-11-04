# Source: Postgres-main.md
# Section: ## 12. Повседневные диагностические команды
# Block: 82. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker compose exec postgres-main psql -U postgres -d postgres -c "SELECT datname, usename, application_name, client_addr, state FROM pg_stat_activity ORDER BY datname, usename;"
