# Source: Jenkins.md
# Section: ### 8.3. Проверить состояние
# Block: 41. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker inspect --format '{{.State.Health.Status}}' jenkins
