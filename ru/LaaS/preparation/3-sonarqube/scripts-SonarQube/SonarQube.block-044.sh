# Source: SonarQube.md
# Section: ## 10. Запустить SonarQube
# Block: 44. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker compose logs -f --tail=200 sonarqube
