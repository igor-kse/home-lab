# Source: WSL-agent-only-legacy.md
# Section: ## 12. Launch of the daily session
# Block: 100. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
startAgent.ps1 -Agent claude -ProjectPath 'E:\workspace\my project' -Mcp plane -PlaneSlug work
