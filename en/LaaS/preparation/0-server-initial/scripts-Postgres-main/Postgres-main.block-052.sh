# Source: Postgres-main.md
# Section: ### 7.5. Closing Service databases from Application Roles
# Block: 52. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker compose exec postgres-main psql -U postgres -d postgres -v ON_ERROR_STOP=1 -c "REVOKE CONNECT ON DATABASE template1 FROM PUBLIC;"
