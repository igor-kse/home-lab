# Source: WSL-setup.md
# Section: ## 11. Backup и восстановление
# Block: 14. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
New-Item -ItemType Directory -Path 'E:\WSL\backups' -Force
$backupPath = 'E:\WSL\backups\homeLab-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.tar'
wsl --terminate homeLab
wsl --export homeLab $backupPath
