# Source: WSL-setup.md
# Section: ## 11. Backup и восстановление
# Block: 15. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
wsl --import homeLab-RestoreCheck 'E:\WSL\homeLab-RestoreCheck' $backupPath --version 2
wsl -d homeLab-RestoreCheck -u engineer -- ls -la /builds/workspace
