# Source: Jenkins.md
# Section: ### 13.3. Check the permission of names
# Block: 76. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker compose -f /srv/jenkins/compose.yaml --profile agent exec jenkins-agent getent hosts jenkins forgejo postgres-main
