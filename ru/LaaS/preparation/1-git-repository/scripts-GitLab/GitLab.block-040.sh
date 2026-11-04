# Source: GitLab.md
# Section: ### 7.4. Проверить HTTP на сервере
# Block: 40. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
curl --fail --show-error --location --output /dev/null \
  --write-out 'HTTP %{http_code}\n' \
  http://192.168.100.220:8929/users/sign_in
