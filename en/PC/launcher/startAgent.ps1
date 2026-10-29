#requires -Version 7.0
[CmdletBinding()]
param(
    [ValidatePattern('^[A-Za-z0-9_-]+$')][string]$Distro = 'homeLab',
    [switch]$Recover,
    [switch]$Check
)
$ErrorActionPreference = 'Stop'
$helper = '/usr/local/lib/homelab-launcher/launcher.py'

function Invoke-HelperJson([string]$Action) {
    $result = & wsl.exe -d $Distro -u root --cd / -- /usr/bin/python3 -I $helper $Action
    if ($LASTEXITCODE -ne 0) { throw "Launcher check failed ($Action). See the message above." }
    return (($result -join "`n") | ConvertFrom-Json)
}

function Select-Items([string]$Title, [object[]]$Items, [string]$EmptyLabel, [switch]$Single) {
    Write-Host "`n$Title"
    for ($i = 0; $i -lt $Items.Count; $i++) { Write-Host ('  {0}. {1}' -f ($i + 1), $Items[$i].label) }
    Write-Host "  Enter: $EmptyLabel; q: cancel"
    while ($true) {
        $answer = (Read-Host 'Selection (numbers separated by commas)').Trim()
        if ($answer -eq 'q') { throw [OperationCanceledException]::new('Cancelled; no access granted.') }
        if (-not $answer) { return @() }
        if ($answer -notmatch '^\d+(\s*,\s*\d+)*$') { Write-Warning 'Use numbers, commas or q.'; continue }
        $numbers = @($answer -split ',' | ForEach-Object { [int]$_.Trim() } | Sort-Object -Unique)
        if (($numbers | Where-Object { $_ -lt 1 -or $_ -gt $Items.Count }) -or ($Single -and $numbers.Count -ne 1)) {
            Write-Warning 'Invalid selection.'; continue
        }
        return @($numbers | ForEach-Object { $Items[$_ - 1] })
    }
}

try {
    $distros = @(& wsl.exe --list --quiet | ForEach-Object { ($_ -replace "`0", '').Trim() })
    if ($LASTEXITCODE -ne 0 -or $Distro -notin $distros) {
        throw "WSL '$Distro' is unavailable. Complete the homeLab migration first. The launcher never renames or stops WSL."
    }
    if ($Recover) {
        & wsl.exe -d $Distro -u root --cd / -- /usr/bin/python3 -I $helper recover
        if ($LASTEXITCODE -ne 0) { throw 'Recovery failed; workspace remains closed to agent.' }
        return
    }
    $catalog = Invoke-HelperJson 'catalog'
    if ($Check) { $catalog | ConvertTo-Json -Depth 8; return }
    if ($catalog.recoveryRequired) { throw 'An interrupted session exists. Run startAgent.ps1 -Recover before starting another.' }
    $projects = @(Select-Items 'Projects in /builds/workspace' @($catalog.projects) 'ALL /builds/workspace')
    $whole = $projects.Count -eq 0
    if ($whole -and (Read-Host 'Grant access to ALL /builds/workspace, including root files? Type ALL') -cne 'ALL') {
        throw [OperationCanceledException]::new('Cancelled; no access granted.')
    }
    $mcps = @(Select-Items 'MCP connections' @($catalog.mcps) 'No MCP')
    $plane = $null
    $planeLabel = $null
    if ('plane' -in @($mcps | ForEach-Object { $_.id })) {
        if (-not $catalog.planeWorkspaces.Count) { throw 'Configure Plane workspace labels/slugs in the trusted registry first.' }
        $chosen = @(Select-Items 'Plane workspace' @($catalog.planeWorkspaces) 'Cancel' -Single)
        if (-not $chosen.Count) { throw [OperationCanceledException]::new('Cancelled; no access granted.') }
        $plane = $chosen[0].slug
        $planeLabel = $chosen[0].label
    }
    $cli = $catalog.defaultAgent
    if (-not $cli) {
        $chosen = @(Select-Items 'Agent CLI' @($catalog.agents) 'Cancel' -Single)
        if (-not $chosen.Count) { throw [OperationCanceledException]::new('Cancelled; no access granted.') }
        $cli = $chosen[0].id
    }
    $request = @{
        projects = @($projects | ForEach-Object { $_.id })
        all = $whole; agent = $cli; mcp = @($mcps | ForEach-Object { $_.id }); plane = $plane
    }
    Write-Host "`nAgent: $cli | WSL: $Distro"
    Write-Host ('Access: ' + $(if ($whole) { '/builds/workspace (ALL)' } else { ($projects.label -join ', ') }))
    Write-Host ('MCP: ' + $(if ($mcps.Count) { $mcps.label -join ', ' } else { 'none' }))
    if ($plane) { Write-Host "Plane: $planeLabel [$plane]" }
    Write-Host 'Save IDE buffers. Do not edit, build or switch branches while the agent runs.'
    if ((Read-Host 'Start? [y/N]') -ine 'y') { return }
    # JSON travels as one base64 argument. No shell interpolation or secrets.
    $payload = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes(($request | ConvertTo-Json -Compress)))
    & wsl.exe -d $Distro -u root --cd / -- /usr/bin/python3 -I $helper run $payload
    if ($LASTEXITCODE -ne 0) { throw 'Session failed. Read the helper message; use -Recover if cleanup was interrupted.' }
}
catch [OperationCanceledException] { Write-Host $_.Exception.Message }
catch { Write-Error $_; exit 1 }
