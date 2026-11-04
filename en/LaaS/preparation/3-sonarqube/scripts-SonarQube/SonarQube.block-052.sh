# Source: SonarQube.md
# Section: ### 12.4. Check contact with Jenkins agent
# Block: 52. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker compose --profile agent exec jenkins-agent \
  curl -fsS http://sonarqube:9000/api/system/status
