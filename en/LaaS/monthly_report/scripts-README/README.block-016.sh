# Source: README.md
# Section: ### 1. Warning/error journal slice
# Block: 16. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
journalctl -p warning..alert --since "30 days ago"
