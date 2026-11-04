# Source: GitLab.md
# Section: ## 13. Проверить автозапуск
# Block: 74. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
cd /srv/gitlab && sudo docker compose ps
