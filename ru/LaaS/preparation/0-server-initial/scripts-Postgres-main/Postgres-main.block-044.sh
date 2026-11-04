# Source: Postgres-main.md
# Section: ### 7.3. Проверить подключение из Docker-сети
# Block: 44. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker run --rm --network infrastructure postgres:17 pg_isready -h postgres-main -p 5432
