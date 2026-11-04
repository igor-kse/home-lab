# Source: Jenkins.md
# Section: ## 15. Perform the first manual backup
# Block: 87. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo tar --xattrs --selinux -C /srv/jenkins -czf "/srv/jenkins/backups/jenkins-$(date +%F-%H%M%S).tar.gz" home compose.yaml Dockerfile.agent .env
