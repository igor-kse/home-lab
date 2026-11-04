# Source: Jenkins.md
# Section: ## 17. Повседневные диагностические команды
# Block: 110. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo du -sh /srv/jenkins/home /srv/jenkins/agent /srv/jenkins/backups
