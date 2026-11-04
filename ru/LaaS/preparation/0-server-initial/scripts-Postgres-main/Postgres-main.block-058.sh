# Source: Postgres-main.md
# Section: ### 8.2. Проверить реальное подключение Forgejo-роли
# Block: 58. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker run --rm -it --network infrastructure postgres:17 psql -h postgres-main -U forgejo -d forgejo -c 'SELECT current_user, current_database();'
