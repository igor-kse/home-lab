# Source: GitLab-SSH-Windows.md
# Section: ## 1. Check the client and create keys
# Block: 5. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
Get-Content "$env:USERPROFILE\.ssh\id_ed25519_gitlab_work.pub" | Set-Clipboard
