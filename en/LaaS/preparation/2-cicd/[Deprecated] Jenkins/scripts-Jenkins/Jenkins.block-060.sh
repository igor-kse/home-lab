# Source: Jenkins.md
# Section: ### 11.3. Collect an agent image
# Block: 60. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker run --rm --network jenkins jenkins/inbound-agent:3384.v60d89463d9e0-1-jdk21 getent ahosts deb.debian.org
