# Source: first-run.md
# Section: ## Docker: a decision before enabling the agent
# Block: 3. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
wsl -d homeLab -u agent -- sh -c 'if test -w /mnt/wsl/docker-desktop/shared-sockets/host-services/backend.sock; then echo ACCESSIBLE; else echo BLOCKED; fi'
