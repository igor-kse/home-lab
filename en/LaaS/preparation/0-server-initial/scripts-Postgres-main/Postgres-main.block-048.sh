# Source: Postgres-main.md
# Section: ### 7.4. Check access from the local network
# Block: 48. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo firewall-cmd --permanent --zone=FedoraWorkstation --add-port=15432/tcp
