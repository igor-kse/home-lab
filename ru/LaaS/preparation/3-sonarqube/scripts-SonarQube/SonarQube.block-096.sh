# Source: SonarQube.md
# Section: ## 18. Контрольная точка завершения
# Block: 96. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
curl -fsS http://192.168.100.220:9000/api/system/status
