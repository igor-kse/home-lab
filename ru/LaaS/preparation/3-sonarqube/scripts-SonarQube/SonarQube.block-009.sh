# Source: SonarQube.md
# Section: ### 4.3. Проверить порт 9000
# Block: 9. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker ps --format 'table {{.Names}}\t{{.Ports}}'
