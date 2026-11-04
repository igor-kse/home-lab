# Source: Jenkins.md
# Section: ### 3.4. Check out the Docker infrastructure network
# Block: 13. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker network inspect infrastructure >/dev/null && echo infrastructure-network-ok
