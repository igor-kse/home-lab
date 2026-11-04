# Source: WSL-agent-only-legacy.md
# Section: #### Восстановление после нулевого proxy-файла
# Block: 33. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
wsl -d AgentLab -u root -- stat -c "mode=%A size=%s path=%n" /mnt/wsl/docker-desktop/docker-desktop-user-distro
