# Source: Jenkins.md
# Section: ## 9. Check access from the local network
# Block: 50. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo firewall-cmd --permanent --zone=FedoraWorkstation --add-port=8080/tcp
