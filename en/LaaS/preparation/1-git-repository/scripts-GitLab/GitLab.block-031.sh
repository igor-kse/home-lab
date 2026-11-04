# Source: GitLab.md
# Section: ### 6.1. Check out Compose
# Block: 31. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo docker compose config --format json | grep -o '192.168.100.220:[0-9]*:[0-9]*' || true
