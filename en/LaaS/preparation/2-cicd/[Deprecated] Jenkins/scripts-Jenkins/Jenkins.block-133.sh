# Source: Jenkins.md
# Section: ### 22.4. Remove the firewall rule and old integrations
# Block: 133. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo firewall-cmd --permanent --zone=FedoraWorkstation --remove-port=8080/tcp
