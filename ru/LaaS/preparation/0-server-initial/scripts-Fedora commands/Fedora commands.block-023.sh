# Source: Fedora commands.md
# Section: ### SMART / NVMe tools
# Block: 23. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo nvme smart-log /dev/nvme0
