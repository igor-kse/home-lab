# Source: SonarQube.md
# Section: ## 18. Контрольная точка завершения
# Block: 97. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker compose -f /srv/sonarqube/compose.yaml logs --tail=100 sonarqube
