# Source: Plane.md
# Section: ### 12.1. Посмотреть состояние
# Block: 55. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
docker compose --env-file plane.env -f docker-compose.yaml ps
