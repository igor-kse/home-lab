# Source: Postgres-main.md
# Section: ### 10.1. Сохранить глобальные объекты и роли
# Block: 59. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo sh -c 'docker compose -f /srv/postgres-main/compose.yaml exec -T postgres-main pg_dumpall -U postgres --roles-only > /srv/postgres-main/backups/roles-$(date +%F-%H%M%S).sql'
