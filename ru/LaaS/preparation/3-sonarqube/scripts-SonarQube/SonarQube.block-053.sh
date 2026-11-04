# Source: SonarQube.md
# Section: ### 12.4. Проверить связь из Jenkins agent
# Block: 53. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker run --rm --network infrastructure curlimages/curl:8.16.0 \
  -fsS http://sonarqube:9000/api/system/status
