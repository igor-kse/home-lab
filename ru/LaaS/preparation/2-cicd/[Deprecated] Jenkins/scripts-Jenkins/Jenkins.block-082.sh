# Source: Jenkins.md
# Section: ### 14.4. Проверить нагрузку
# Block: 82. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo journalctl -u docker --since '1 hour ago' --no-pager
