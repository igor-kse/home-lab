# Source: Plane.md
# Section: ## 7. Настроить Plane
# Block: 38. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
docker compose --env-file plane.env -f docker-compose.yaml config --images
