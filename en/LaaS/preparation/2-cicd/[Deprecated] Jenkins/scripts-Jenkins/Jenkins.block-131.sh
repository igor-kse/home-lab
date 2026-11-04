# Source: Jenkins.md
# Section: ### 22.3. Remove unnecessary Jenkins images
# Block: 131. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker image rm jenkins/inbound-agent:3384.v60d89463d9e0-1-jdk21
