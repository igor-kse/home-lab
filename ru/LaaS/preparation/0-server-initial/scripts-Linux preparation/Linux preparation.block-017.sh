# Source: Linux preparation.md
# Section: ## 8. Отключить sleep
# Block: 17. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
systemctl status sleep.target suspend.target hibernate.target hybrid-sleep.target --no-pager
