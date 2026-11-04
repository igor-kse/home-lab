# Source: Jenkins.md
# Section: ### 22.1. Удалить контейнеры Jenkins
# Block: 124. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker compose -f /srv/jenkins/compose.yaml --profile agent ps -a
