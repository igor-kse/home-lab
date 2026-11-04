# Source: Jenkins.md
# Section: ### 18.2. Обновить inbound agent
# Block: 123. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker compose --profile agent logs --tail=100 jenkins-agent
