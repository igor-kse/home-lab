# Source: Docker.md
# Section: ## 6. Start Docker and enable auto-start
# Block: 19. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo journalctl -u docker -n 100 --no-pager
