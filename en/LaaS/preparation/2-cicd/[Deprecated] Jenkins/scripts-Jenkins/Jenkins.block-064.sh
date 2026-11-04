# Source: Jenkins.md
# Section: ### 11.3. Collect an agent image
# Block: 64. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker run --rm local/jenkins-agent:3384-jdk21-docker docker --version
