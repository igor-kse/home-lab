# Source: WSL-migration-from-legacy.md
# Section: ## 3. Отключить старый способ запуска
# Block: 4. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
$launcher = 'E:\WSL\tools\startAgent.ps1'
if (Test-Path -LiteralPath $launcher) {
    if (Select-String -LiteralPath $launcher -SimpleMatch '/usr/local/lib/homelab-launcher/launcher.py' -Quiet) {
        Write-Host 'Новый launcher уже установлен; переименование пропущено.'
    } else {
        Rename-Item -LiteralPath $launcher -NewName 'startAgent.ps1.legacy-disabled' -ErrorAction Stop
    }
}
