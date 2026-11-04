# Source: Postgres-main.md
# Section: ## 4. Создать закрытую инфраструктурную Docker-сеть
# Block: 25. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker network inspect infrastructure --format '{{.Internal}}'
