# Source: Docker.md
# Section: ## 10. Проверить использование диска
# Block: 33. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo du -sh /var/lib/docker 2>/dev/null || true
