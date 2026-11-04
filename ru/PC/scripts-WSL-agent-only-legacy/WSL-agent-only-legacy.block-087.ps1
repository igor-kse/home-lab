# Source: WSL-agent-only-legacy.md
# Section: ## 11. Создать доверенный скрипт запуска сессии
# Block: 87. Read the surrounding instructions before running.
# Run only this step in the documented shell, user account and working directory.
# Earlier steps may define variables required here; this is not a standalone installer.
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('codex', 'claude')]
    [string] $Agent,

    [Parameter()]
    [string] $ProjectPath = (Get-Location).Path,

    [Parameter()]
    [ValidateSet('plane')]
    [string[]] $Mcp = @(),

    [Parameter()]
    [string] $PlaneSlug
)

$ErrorActionPreference = 'Stop'

$Distro = 'AgentLab'
$LinuxUser = 'engineer'
$AllowedRoot = 'E:\workspace'
$McpRoot = "/home/$LinuxUser/.config/agent-mcp"

# Add a name here only after its env file and Claude JSON have been reviewed.
# The same name must also have a disabled-by-default entry in Codex config.
$McpDefinitions = @{
    plane = @{
        EnvFile       = "$McpRoot/plane/env"
        Runner        = "$McpRoot/plane/run"
        ClaudeConfig  = "$McpRoot/plane/claude.json"
        CodexOverride = 'mcp_servers.plane.enabled=true'
    }
}

$selectedMcp = @($Mcp | Sort-Object -Unique)
$planeSelected = $selectedMcp -contains 'plane'
$planeSlugProvided = $PSBoundParameters.ContainsKey('PlaneSlug')

if ($planeSelected -and [string]::IsNullOrWhiteSpace($PlaneSlug)) {
    throw "PlaneSlug is required when MCP 'plane' is selected."
}

if (-not $planeSelected -and $planeSlugProvided) {
    throw "PlaneSlug can only be used together with '-Mcp plane'."
}

if ($planeSelected -and $PlaneSlug -notmatch '^[a-z0-9][a-z0-9-]*$') {
    throw "PlaneSlug must contain only lowercase letters, digits, and hyphens."
}

$sessionEnvironment = ''
if ($planeSelected) {
    $sessionEnvironment = "export PLANE_WORKSPACE_SLUG='$PlaneSlug'; "
}

$codexOverrides = @()
$claudeConfigs = @()

foreach ($mcpName in $selectedMcp) {
    if (-not $McpDefinitions.ContainsKey($mcpName)) {
        throw "MCP '$mcpName' is not present in the trusted launcher registry."
    }

    $definition = $McpDefinitions[$mcpName]

    & wsl.exe -d $Distro -u $LinuxUser --cd / -- test -r $definition.EnvFile
    if ($LASTEXITCODE -ne 0) {
        throw "MCP '$mcpName' environment file is missing or unreadable: $($definition.EnvFile)"
    }

    & wsl.exe -d $Distro -u $LinuxUser --cd / -- test -x $definition.Runner
    if ($LASTEXITCODE -ne 0) {
        throw "MCP '$mcpName' runner is missing or not executable: $($definition.Runner)"
    }

    $codexOverrides += "-c $($definition.CodexOverride)"

    if ($Agent -eq 'claude') {
        & wsl.exe -d $Distro -u $LinuxUser --cd / -- test -r $definition.ClaudeConfig
        if ($LASTEXITCODE -ne 0) {
            throw "MCP '$mcpName' Claude config is missing or unreadable: $($definition.ClaudeConfig)"
        }

        $claudeConfigs += "'$($definition.ClaudeConfig)'"
    }
}

if ($Agent -eq 'codex') {
    $agentCommand = $sessionEnvironment + 'exec codex'
    if ($codexOverrides.Count -gt 0) {
        $agentCommand += ' ' + ($codexOverrides -join ' ')
    }
}
else {
    if ($claudeConfigs.Count -eq 0) {
        $emptyClaudeConfig = "$McpRoot/empty.json"
        & wsl.exe -d $Distro -u $LinuxUser --cd / -- test -r $emptyClaudeConfig
        if ($LASTEXITCODE -ne 0) {
            throw "Empty Claude MCP config is missing or unreadable: $emptyClaudeConfig"
        }
        $claudeConfigs = @("'$emptyClaudeConfig'")
    }

    $agentCommand = $sessionEnvironment +
        'exec claude --strict-mcp-config --mcp-config ' +
        ($claudeConfigs -join ' ')
}

$allowedFull = [System.IO.Path]::GetFullPath($AllowedRoot).TrimEnd('\')
$projectItem = Get-Item -LiteralPath $ProjectPath -ErrorAction Stop

if (-not $projectItem.PSIsContainer) {
    throw "ProjectPath must point to an existing directory."
}

$projectFull = [System.IO.Path]::GetFullPath($projectItem.FullName).TrimEnd('\')
$allowedPrefix = $allowedFull + '\'

if (-not $projectFull.StartsWith(
        $allowedPrefix,
        [System.StringComparison]::OrdinalIgnoreCase)) {
    throw "Project must be located below $AllowedRoot."
}

$relativeProject = $projectFull.Substring($allowedPrefix.Length)
$MountPoint = '/workspace/' + $Agent + '/' + $relativeProject.Replace('\', '/')

Write-Host "Agent:   $Agent"
Write-Host "Project: $projectFull"
Write-Host "Mount:   $MountPoint"
Write-Host "Distro:  $Distro"
Write-Host "MCP:     $(if ($selectedMcp.Count) { $selectedMcp -join ', ' } else { 'none' })"
if ($planeSelected) {
    Write-Host "Plane:   $PlaneSlug"
}

$SessionMutex = [System.Threading.Mutex]::new(
    $false,
    'Local\AgentLabSessionMounts'
)
$lockHeld = $false
$mounted = $false

function Enter-SessionLock {
    try {
        $acquired = $SessionMutex.WaitOne([TimeSpan]::FromSeconds(30))
    }
    catch [System.Threading.AbandonedMutexException] {
        $acquired = $true
    }

    if (-not $acquired) {
        throw "Timed out waiting for the AgentLab session lock."
    }

    $script:lockHeld = $true
}

function Exit-SessionLock {
    if ($script:lockHeld) {
        $SessionMutex.ReleaseMutex()
        $script:lockHeld = $false
    }
}

try {
    Enter-SessionLock
    try {
        $uidOutput = & wsl.exe -d $Distro -u root --cd / -- id -u $LinuxUser
        if ($LASTEXITCODE -ne 0 -or -not $uidOutput) {
            throw "Cannot resolve UID for Linux user $LinuxUser."
        }
        $uid = ([string] $uidOutput).Trim()

        $gidOutput = & wsl.exe -d $Distro -u root --cd / -- id -g $LinuxUser
        if ($LASTEXITCODE -ne 0 -or -not $gidOutput) {
            throw "Cannot resolve GID for Linux user $LinuxUser."
        }
        $gid = ([string] $gidOutput).Trim()

        & wsl.exe -d $Distro -u root --cd / -- mkdir -p $MountPoint
        if ($LASTEXITCODE -ne 0) {
            throw "Cannot create mount point $MountPoint."
        }

        & wsl.exe -d $Distro -u root --cd / -- mountpoint -q -- $MountPoint
        if ($LASTEXITCODE -eq 0) {
            throw "Project already has an active session at $MountPoint."
        }
        # util-linux mountpoint returns 32 when the path is not a mount point.
        if ($LASTEXITCODE -ne 32) {
            throw "Cannot inspect mount point $MountPoint."
        }

        $mountOptions = "metadata,uid=$uid,gid=$gid,umask=022,nosuid,nodev"
        $mountSource = $projectFull.Replace('\', '/')

        & wsl.exe -d $Distro -u root --cd / -- mount `
            -t drvfs `
            -o $mountOptions `
            $mountSource `
            $MountPoint

        if ($LASTEXITCODE -ne 0) {
            throw "Cannot mount the selected project."
        }

        $mounted = $true
    }
    finally {
        Exit-SessionLock
    }

    & wsl.exe `
        --distribution $Distro `
        --user $LinuxUser `
        --cd $MountPoint `
        --exec bash -lc $agentCommand

    if ($LASTEXITCODE -ne 0) {
        Write-Warning "$Agent exited with code $LASTEXITCODE."
    }
}
finally {
    Write-Host "Removing project mount $MountPoint..."
    Enter-SessionLock
    try {
        if ($mounted) {
            & wsl.exe -d $Distro -u root --cd / -- umount -- $MountPoint
            if ($LASTEXITCODE -ne 0) {
                Write-Warning "Cannot unmount $MountPoint; AgentLab will remain running."
            }
            else {
                $mounted = $false
            }
        }

        $mountTargets = @(& wsl.exe -d $Distro -u root --cd / -- findmnt -rn -o TARGET)
        if ($LASTEXITCODE -ne 0) {
            Write-Warning "Cannot inspect remaining mounts; AgentLab will remain running."
        }
        else {
            $activeProjectMounts = @(
                $mountTargets | Where-Object {
                    ([string] $_).Trim().StartsWith('/workspace/')
                }
            )

            if ($activeProjectMounts.Count -eq 0) {
                Write-Host "No active project sessions remain. Stopping $Distro..."
                & wsl.exe --terminate $Distro 2>$null
            }
            else {
                Write-Host "Other project sessions remain active; keeping $Distro running."
            }
        }
    }
    finally {
        Exit-SessionLock
        $SessionMutex.Dispose()
    }
}
