# Source: Postgres-main.md
# Section: ### 10.2. Save the Forgejo database in custom format
# Block: 60. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo sh -c 'docker compose -f /srv/postgres-main/compose.yaml exec -T postgres-main pg_dump -U postgres --format=custom --create forgejo > /srv/postgres-main/backups/forgejo-$(date +%F-%H%M%S).dump'
