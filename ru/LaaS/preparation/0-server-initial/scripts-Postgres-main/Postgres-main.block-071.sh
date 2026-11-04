# Source: Postgres-main.md
# Section: ## 11. Проверить автозапуск после перезагрузки
# Block: 71. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker compose exec postgres-main pg_isready -U postgres -d postgres
