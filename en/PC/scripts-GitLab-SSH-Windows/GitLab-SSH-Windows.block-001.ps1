# Source: GitLab-SSH-Windows.md
# Section: ## 1. Check the client and create keys
# Block: 1. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
$gitSsh = "$env:WINDIR\System32\OpenSSH\ssh.exe"
& $gitSsh -V
New-Item -ItemType Directory -Path "$env:USERPROFILE\.ssh" -Force | Out-Null
