# Source: SonarQube.md
# Section: ### 4.4. Check the shared network and PostgreSQL
# Block: 12. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker exec postgres-main pg_isready -U postgres
