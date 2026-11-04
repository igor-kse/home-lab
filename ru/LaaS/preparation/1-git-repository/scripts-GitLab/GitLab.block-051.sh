# Source: GitLab.md
# Section: ### 9.1. Получить initial root password
# Block: 51. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker compose -f /srv/gitlab/compose.yaml exec gitlab \
  grep '^Password:' /etc/gitlab/initial_root_password
