# Source: GitLab.md
# Section: ### 12.2. Create backup configurations and secrets
# Block: 71. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.

sudo find /srv/gitlab/config-backups -maxdepth 1 -type f -printf '%TY-%Tm-%Td %TH:%TM %s %p\n'
