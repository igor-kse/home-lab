# Source: GitLab-SSH-Windows.md
# Section: ## 1. Проверить клиент и создать ключи
# Block: 2. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
& "$env:WINDIR\System32\OpenSSH\ssh-keygen.exe" -t ed25519 -C "windows-home" -f "$env:USERPROFILE\.ssh\id_ed25519_gitlab_home"
