# Source: GitLab-SSH-Linux.md
# Section: ## 3. Проверить и подключить репозиторий
# Block: 10. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
eval "$(ssh-agent -s)"
ssh-add ~/.ssh/id_ed25519_gitlab_home
ssh-add ~/.ssh/id_ed25519_gitlab_work
