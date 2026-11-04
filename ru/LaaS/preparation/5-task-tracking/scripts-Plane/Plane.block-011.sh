# Source: Plane.md
# Section: ### 3.3. Проверить LAN IP и порты
# Block: 11. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sudo ss -lntp | grep -E ':(3001|3443)[[:space:]]'
