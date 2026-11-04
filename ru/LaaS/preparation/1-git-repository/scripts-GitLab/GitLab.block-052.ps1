# Source: GitLab.md
# Section: ### 10.1. Создать отдельный ключ
# Block: 52. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
ssh-keygen -t ed25519 -C "gitlab-home" -f "$HOME\.ssh\id_ed25519_gitlab_home"
