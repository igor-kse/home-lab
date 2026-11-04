# Source: WSL-agent-only-legacy.md
# Section: # The same name must also have a disabled-by-default entry in Codex config.
# Block: 90. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
$pathEntries = @($userPath -split ';' | Where-Object { $_ })
