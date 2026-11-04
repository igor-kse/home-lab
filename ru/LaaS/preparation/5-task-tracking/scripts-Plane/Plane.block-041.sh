# Source: Plane.md
# Section: ## 8. Ограничить сетевой доступ
# Block: 41. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
firewall-cmd --zone=home --query-port=3001/tcp
