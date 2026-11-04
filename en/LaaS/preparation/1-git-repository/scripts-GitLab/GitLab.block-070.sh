# Source: GitLab.md
# Section: ### 12.2. Create backup configurations and secrets
# Block: 70. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo tar --xattrs --selinux \
  -C /srv/gitlab \
  -czf "/srv/gitlab/config-backups/gitlab-config-$(date +%F-%H%M%S).tar.gz" \
  config compose.yaml .env
