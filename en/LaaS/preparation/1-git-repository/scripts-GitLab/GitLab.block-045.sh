# Source: GitLab.md
# Section: ## 8. Open access only from the LAN
# Block: 45. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo firewall-cmd --permanent --zone=FedoraWorkstation --add-port=8929/tcp
