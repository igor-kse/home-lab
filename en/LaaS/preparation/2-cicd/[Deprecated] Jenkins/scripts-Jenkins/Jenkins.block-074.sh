# Source: Jenkins.md
# Section: ### 13.1. Check out Forgejo from Agent
# Block: 74. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker compose -f /srv/jenkins/compose.yaml --profile agent exec jenkins-agent curl -sS -o /dev/null -w 'HTTP %{http_code}\n' http://forgejo:3000/
