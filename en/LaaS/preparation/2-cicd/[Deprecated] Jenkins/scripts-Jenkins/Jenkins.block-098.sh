# Source: Jenkins.md
# Section: ## 16. Check auto-start after restart
# Block: 98. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker inspect --format '{{.State.Health.Status}}' jenkins
