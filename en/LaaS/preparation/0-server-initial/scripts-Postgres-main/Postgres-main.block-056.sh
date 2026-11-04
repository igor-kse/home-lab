# Source: Postgres-main.md
# Section: ### 8.1. Check the role and owner of the database
# Block: 56. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker compose exec postgres-main psql -U postgres -d postgres -c '\du forgejo'
