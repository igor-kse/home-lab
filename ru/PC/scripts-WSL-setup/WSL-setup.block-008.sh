# Source: WSL-setup.md
# Section: ## 3. Системная подготовка
# Block: 8. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
adduser --disabled-password --gecos "" agent
chmod 700 /home/agent
id agent
install -d -o root -g root -m 0700 /builds
setfacl -m u:engineer:--x /builds
install -d -o engineer -g engineer -m 0700 /builds/workspace
install -d -o root -g root -m 0700 /var/lib/homelab-launcher
