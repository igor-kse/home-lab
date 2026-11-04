# Source: Jenkins.md
# Section: ### 18.1. Update the Jenkins Controller
# Block: 119. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker compose exec jenkins java -jar /usr/share/jenkins/jenkins.war --version
