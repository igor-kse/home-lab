# Source: SonarQube.md
# Section: ### 17.4. Web UI works, but health status works `unhealthy`
# Block: 90. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker exec sonarqube sh -c \
  'curl -fsS http://127.0.0.1:9000/api/system/status'
