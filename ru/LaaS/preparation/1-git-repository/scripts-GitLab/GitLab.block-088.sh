# Source: GitLab.md
# Section: ## 15. Обновление GitLab
# Block: 88. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker compose -f /srv/gitlab/compose.yaml exec gitlab \
  gitlab-rake gitlab:env:info
