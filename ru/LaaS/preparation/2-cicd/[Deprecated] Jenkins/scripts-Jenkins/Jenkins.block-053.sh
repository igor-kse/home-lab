# Source: Jenkins.md
# Section: ### 10.1. Получить initial admin password
# Block: 53. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker compose -f /srv/jenkins/compose.yaml exec jenkins cat /var/jenkins_home/secrets/initialAdminPassword
