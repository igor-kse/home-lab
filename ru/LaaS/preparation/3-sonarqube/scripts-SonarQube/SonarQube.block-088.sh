# Source: SonarQube.md
# Section: ### 17.3. Ошибка подключения к PostgreSQL
# Block: 88. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker run --rm --network infrastructure postgres:17-alpine \
  pg_isready -h postgres-main -p 5432 -U sonarqube -d sonarqube
