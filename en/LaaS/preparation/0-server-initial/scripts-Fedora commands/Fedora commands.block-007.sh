# Source: Fedora commands.md
# Section: ### No sleep whatever
# Block: 7. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target
