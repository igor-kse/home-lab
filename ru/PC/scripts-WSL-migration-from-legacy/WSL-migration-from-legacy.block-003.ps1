# Source: WSL-migration-from-legacy.md
# Section: ## 2. Завершить сессии и сделать резервную копию
# Block: 3. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
$migrationBackup = 'E:\WSL\backups\migration-' + (Get-Date -Format 'yyyyMMdd-HHmmss')
New-Item -ItemType Directory -Path $migrationBackup -ErrorAction Stop
if (Test-Path -LiteralPath "$env:USERPROFILE\.wslconfig") {
    Copy-Item -LiteralPath "$env:USERPROFILE\.wslconfig" -Destination (Join-Path $migrationBackup 'wslconfig.before')
}
Copy-Item -LiteralPath 'E:\WSL\tools\startAgent.ps1' -Destination (Join-Path $migrationBackup 'startAgent.ps1.before') -ErrorAction Stop
wsl --terminate AgentLab
wsl --export AgentLab (Join-Path $migrationBackup 'AgentLab-before.tar')
if ($LASTEXITCODE -ne 0) { throw 'WSL export failed' }
