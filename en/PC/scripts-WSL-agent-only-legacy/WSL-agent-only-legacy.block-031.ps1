# Source: WSL-agent-only-legacy.md
# Section: #### Recovery after a zero proxy file
# Block: 31. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
winget upgrade --exact --id Docker.DockerDesktop
