# Source: WSL-migration-from-legacy.md
# Section: ## 3а. Переименовать AgentLab в homeLab
# Block: 5. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
wsl --shutdown
if ($LASTEXITCODE -ne 0) { throw 'WSL shutdown failed' }
$wslRegistryRoot = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Lxss'
$wslEntries = @(Get-ChildItem -LiteralPath $wslRegistryRoot | Get-ItemProperty)
$renameSource = @($wslEntries | Where-Object { $_.DistributionName -ceq 'AgentLab' })
$renameTarget = @($wslEntries | Where-Object { $_.DistributionName -ieq 'homeLab' })
if ($renameSource.Count -ne 1 -or $renameTarget.Count -ne 0) {
    throw 'Expected exactly one AgentLab and no existing homeLab; inspect registrations'
}
reg.exe export 'HKCU\Software\Microsoft\Windows\CurrentVersion\Lxss' (Join-Path $migrationBackup 'Lxss-before.reg') /y
if ($LASTEXITCODE -ne 0) { throw 'Registry backup failed' }
Set-ItemProperty -LiteralPath $renameSource[0].PSPath -Name DistributionName -Value 'homeLab' -ErrorAction Stop
wsl --list --verbose
wsl -d homeLab -u engineer -- id
