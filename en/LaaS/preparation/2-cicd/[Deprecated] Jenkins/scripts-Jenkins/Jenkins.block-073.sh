# Source: Jenkins.md
# Section: ### 11.5. Check the Docker from the agent
# Block: 73. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
cd /srv/jenkins && sudo docker compose --profile agent up -d --force-recreate jenkins-agent
