# Source: Fedora commands.md
# Section: ### Verify SSH after reboot
# Block: 19. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
systemctl status sshd --no-pager
