# Source: Postgres-main.md
# Section: ## 4. Create a closed Docker infrastructure network
# Block: 25. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker network inspect infrastructure --format '{{.Internal}}'
