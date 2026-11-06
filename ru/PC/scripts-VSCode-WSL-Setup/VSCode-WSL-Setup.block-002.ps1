# Source: ../VSCode-WSL-Setup.md; read the surrounding instructions before running this step.
$sshLog = Get-ChildItem -LiteralPath (Join-Path $env:APPDATA 'Code\logs') -Recurse -File |
    Where-Object { $_.Name -like '*Remote - SSH*' } |
    Sort-Object LastWriteTime -Descending |
    Select-Object -First 1
if ($sshLog) {
    $sshLog.FullName
    Get-Content -LiteralPath $sshLog.FullName -Tail 100
} else {
    Write-Host 'Remote SSH log not found in the standard VS Code profile.'
}
