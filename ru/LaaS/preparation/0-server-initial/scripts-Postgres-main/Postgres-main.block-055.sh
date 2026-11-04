# Source: Postgres-main.md
# Section: ## 8. Создать отдельную роль и базу Forgejo
# Block: 55. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker compose exec postgres-main psql -U postgres -d postgres -v ON_ERROR_STOP=1
