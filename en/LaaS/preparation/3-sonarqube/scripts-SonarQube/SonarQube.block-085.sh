# Source: SonarQube.md
# Section: ### 17.1. The container is immediately restarted
# Block: 85. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker compose logs --tail=300 sonarqube
