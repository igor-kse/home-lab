# Source: Jenkins.md
# Section: ## 9. Check access from the local network
# Block: 47. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
Test-NetConnection 192.168.100.220 -Port 8080
