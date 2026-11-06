# Source: WSL-migration-from-legacy.md
# Section: ## 5. Add agent while retaining engineer
# Block: 8. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
adduser --disabled-password --gecos "" agent
chmod 700 /home/agent
chmod 700 /home/engineer
install -d -o root -g root -m 0700 /builds
setfacl -m u:engineer:r-x /builds
install -d -o engineer -g engineer -m 0700 /builds/workspace
install -d -o root -g root -m 0700 /var/lib/homelab-launcher
id engineer
id agent
