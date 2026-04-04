<#
.SYNOPSIS
    Windows Auto-Startup Script for Local LLM Backend.

.DESCRIPTION
    Detects the project root, ensures the Docker daemon is running in WSL2,
    and starts the DevContainer using docker-compose in the background.

.PARAMETER WslDistribution
    Name of the WSL2 distribution to use (default: "Ubuntu").

.PARAMETER MaxRetries
    Number of times to retry checking Docker daemon readiness.

.EXAMPLE
    .\startup-local-llm.ps1 -WslDistribution "Debian"
#>

Param(
    [string]$WslDistribution = "Ubuntu",
    [int]$MaxRetries = 60
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# --- Utility Functions ---

function Write-Log {
    Param([string]$Message, [string]$Level = "Info")
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $color = switch ($Level) {
        "Error" { "Red" }
        "Warning" { "Yellow" }
        Default { "Cyan" }
    }
    Write-Host "[$timestamp] [$Level] $Message" -ForegroundColor $color
}

function Test-DockerReady {
    Param([string]$Distro)
    try {
        wsl -d $Distro -- bash -c "docker info >/dev/null 2>&1"
        return $LASTEXITCODE -eq 0
    } catch {
        return $false
    }
}

# --- Main Execution ---

try {
    Write-Log "Starting Local LLM Backend Auto-Startup..."

    # Get project root reliably using $PSScriptRoot
    # scripts/windows -> scripts -> project root requires going up 2 levels
    $ProjectRoot = Resolve-Path (Join-Path $PSScriptRoot "..\..") | Select-Object -ExpandProperty Path
    Write-Log "Project Root identified: $ProjectRoot"

    # Convert Windows path to WSL path 
    $WslPath = wsl -d $WslDistribution --exec wslpath -a -u "$ProjectRoot"
    if ($null -eq $WslPath) {
        throw "Failed to resolve WSL path for $ProjectRoot using 'wslpath'."
    }
    $WslPath = $WslPath.Trim()

    Write-Log "Waiting for Docker daemon in WSL2 ($WslDistribution) to become ready..."
    $retryCount = 0
    $dockerReady = $false

    while (-not $dockerReady -and $retryCount -lt $MaxRetries) {
        if (Test-DockerReady -Distro $WslDistribution) {
            $dockerReady = $true
            Write-Log "Docker daemon is ready!"
        } else {
            $retryCount++
            Write-Log "Docker not ready yet. Retrying in 3 seconds... ($retryCount/$MaxRetries)" "Warning"
            Start-Sleep -Seconds 3
        }
    }

    if (-not $dockerReady) {
        throw "Docker daemon did not become ready within the expected time ($MaxRetries retries)."
    }

    Write-Log "Starting DevContainer via docker-compose in background... ($WslPath)"
    wsl -d $WslDistribution -- bash -c "cd '$WslPath' && docker compose -f .devcontainer/docker-compose.yml up -d"

    Write-Log "Local LLM Backend is starting up in the background."
    Start-Sleep -Seconds 2

} catch {
    Write-Log "CRITICAL ERROR: $($_.Exception.Message)" "Error"
    exit 1
}
