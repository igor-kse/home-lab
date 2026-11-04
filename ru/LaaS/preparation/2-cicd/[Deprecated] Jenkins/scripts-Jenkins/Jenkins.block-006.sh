# Source: Jenkins.md
# Section: ### 3.2. Проверить LAN IP и порт
# Block: 6. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo ss -lntp | grep -E ':8080\b' || true
