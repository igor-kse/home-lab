# Source: Postgres-main.md
# Section: ### 3.2. Сгенерировать пароль PostgreSQL superuser
# Block: 18. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo stat -c '%a %U:%G %n' /srv/postgres-main/secrets/postgres_admin_password
