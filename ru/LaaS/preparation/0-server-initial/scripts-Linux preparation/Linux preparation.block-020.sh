# Source: Linux preparation.md
# Section: ## 9. Поведение крышки
# Block: 20. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
grep -E 'HandleLidSwitch|HandleLidSwitchExternalPower|HandleLidSwitchDocked' /etc/systemd/logind.conf
