# Source: Jenkins.md
# Section: ## 16. Проверить автозапуск после перезагрузки
# Block: 99. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
curl -sS -o /dev/null -w 'HTTP %{http_code}\n' http://192.168.100.220:8080/login
