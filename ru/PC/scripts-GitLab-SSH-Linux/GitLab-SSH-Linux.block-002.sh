# Source: GitLab-SSH-Linux.md
# Section: ## 1. Создать ключи
# Block: 2. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
ssh-keygen -t ed25519 -C "engineer-homeLab-work" -f ~/.ssh/id_ed25519_gitlab_work
