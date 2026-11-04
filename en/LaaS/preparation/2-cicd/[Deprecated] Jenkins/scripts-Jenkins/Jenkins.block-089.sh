# Source: Jenkins.md
# Section: ## 15. Perform the first manual backup
# Block: 89. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo sh -c 'latest=$(ls -1t /srv/jenkins/backups/jenkins-*.tar.gz | head -n1); tar -tzf "$latest" | head -n 30'
