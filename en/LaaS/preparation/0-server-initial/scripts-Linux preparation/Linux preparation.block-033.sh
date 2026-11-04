# Source: Linux preparation.md
# Section: ## 14. Limit systemd journal
# Block: 33. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo systemctl restart systemd-journald
