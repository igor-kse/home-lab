# Source: Plane.md
# Section: ## 6. Сгенерировать Compose-конфигурацию
# Block: 33. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
docker compose --env-file plane.env -f docker-compose.yaml config --quiet
