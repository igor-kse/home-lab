# Source: SonarQube.md
# Section: ## 6. Create a service catalogue
# Block: 18. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo chown -R 1000:1000 \
  /srv/sonarqube/data \
  /srv/sonarqube/extensions \
  /srv/sonarqube/logs
