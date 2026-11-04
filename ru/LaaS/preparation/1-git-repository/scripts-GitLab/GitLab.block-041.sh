# Source: GitLab.md
# Section: ### 7.4. Проверить HTTP на сервере
# Block: 41. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.

curl --fail --show-error http://192.168.100.220:8929/health_check
