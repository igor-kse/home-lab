# Source: README.md
# Section: ### 1. NVMe SMART raw
# Block: 1. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
smartctl -a /dev/nvme0
