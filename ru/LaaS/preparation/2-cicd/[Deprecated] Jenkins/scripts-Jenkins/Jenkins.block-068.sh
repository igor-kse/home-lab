# Source: Jenkins.md
# Section: ### 11.4. Запустить agent
# Block: 68. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker compose --profile agent logs --tail=100 jenkins-agent
