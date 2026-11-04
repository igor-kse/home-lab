# Source: Jenkins.md
# Section: ### 5.1. Find out the GID Docker socket
# Block: 23. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo stat -c '%g %G %n' /var/run/docker.sock
