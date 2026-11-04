# Source: Plane.md
# Section: ## 9. Запустить Plane
# Block: 46. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
docker compose --env-file plane.env -f docker-compose.yaml logs --tail=200 migrator
