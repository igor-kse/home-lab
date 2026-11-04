# Source: SonarQube.md
# Section: ## 14. Повседневное управление
# Block: 58. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker compose logs --tail=200 sonarqube
