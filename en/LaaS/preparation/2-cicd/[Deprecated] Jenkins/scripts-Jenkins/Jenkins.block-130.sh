# Source: Jenkins.md
# Section: ### 22.3. Remove unnecessary Jenkins images
# Block: 130. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker image rm local/jenkins-agent:3384-jdk21-docker jenkins/jenkins:2.568.1-jdk21
