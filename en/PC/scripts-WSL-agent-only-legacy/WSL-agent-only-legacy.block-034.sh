# Source: WSL-agent-only-legacy.md
# Section: #### Credential helper when Windows interop is disabled
# Block: 34. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
sed --in-place=.desktop-exe-backup -e /credsStore/d "$HOME/.docker/config.json"
