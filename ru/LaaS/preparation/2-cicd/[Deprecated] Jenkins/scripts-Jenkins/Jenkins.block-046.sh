# Source: Jenkins.md
# Section: ### 8.4. Проверить HTTP на сервере
# Block: 46. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
curl -sS -o /dev/null -w 'HTTP %{http_code}\n' "http://${JENKINS_HOST}:${JENKINS_PORT}/login"
