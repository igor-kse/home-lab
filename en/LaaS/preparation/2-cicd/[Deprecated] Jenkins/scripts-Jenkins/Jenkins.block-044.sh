# Source: Jenkins.md
# Section: ### 8.4. Check HTTP on the server
# Block: 44. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
JENKINS_HOST=$(sudo sed -n 's/^JENKINS_HOST=//p' /srv/jenkins/.env)
