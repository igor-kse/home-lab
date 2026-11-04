# Source: SonarQube.md
# Section: ## 7. Create a PostgreSQL role and database
# Block: 25. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker exec -it postgres-main psql \
  -h 127.0.0.1 -U sonarqube -d sonarqube \
  -c 'select current_user, current_database();'
