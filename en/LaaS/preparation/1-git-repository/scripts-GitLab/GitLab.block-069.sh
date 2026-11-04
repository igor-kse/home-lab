# Source: GitLab.md
# Section: ### 12.1. Create an application backup
# Block: 69. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo find /srv/gitlab/data/backups -maxdepth 1 -type f -printf '%TY-%Tm-%Td %TH:%TM %s %p\n'
