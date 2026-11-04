# Source: Plane.md
# Section: ## 8. Ограничить сетевой доступ
# Block: 39. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
firewall-cmd --permanent --zone=home --add-port=3001/tcp
