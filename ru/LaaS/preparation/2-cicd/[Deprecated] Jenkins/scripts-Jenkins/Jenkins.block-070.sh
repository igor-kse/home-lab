# Source: Jenkins.md
# Section: ### 11.5. Проверить Docker из agent
# Block: 70. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker compose --profile agent exec jenkins-agent docker compose version
