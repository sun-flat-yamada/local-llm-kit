<#
.SYNOPSIS
    Health Check Script for Local LLM Backend (Windows Host Side).

.DESCRIPTION
    Verifies connectivity to Ollama and LiteLLM Proxy from the Windows host.
    Checks if ports are open and if basic API endpoints return valid model lists.

.EXAMPLE
    .\check-local-llm.ps1
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = "Continue"

# --- Configuration ---
$OllamaUrl = "http://localhost:11434"
$LiteLLMUrl = "http://localhost:11435"

# --- Utility Functions ---
function Write-Status {
    Param(
        [string]$Service,
        [string]$Status,
        [string]$Message = "",
        [ConsoleColor]$Color = "White"
    )
    $timestamp = Get-Date -Format "HH:mm:ss"
    Write-Host ("[{0}] {1,-15} : " -f $timestamp, $Service) -NoNewline
    Write-Host $Status -ForegroundColor $Color -NoNewline
    if ($Message) {
        Write-Host (" - {0}" -f $Message)
    } else {
        Write-Host ""
    }
}

function Test-Port {
    Param([int]$Port)
    $connection = New-Object System.Net.Sockets.TcpClient
    try {
        $connection.Connect("localhost", $Port)
        return $true
    } catch {
        return $false
    } finally {
        if ($connection.Connected) { $connection.Close() }
    }
}

Write-Host "`n=== Local LLM Health Check (Windows Side) ===`n" -ForegroundColor Cyan

# 1. Check Ollama
Write-Status "Ollama Port" "Checking..." -NoNewline
if (Test-Port 11434) {
    Write-Status "Ollama Port" "READY" "Port 11434 is listening" -Color Green
    try {
        $tags = Invoke-RestMethod -Uri "$OllamaUrl/api/tags" -Method Get -TimeoutSec 5
        $modelCount = $tags.models.Count
        Write-Status "Ollama API" "OK" ("Found $modelCount models") -Color Green
        foreach ($model in $tags.models) {
            Write-Host "  - $($model.name) ($($model.details.parameter_size))" -ForegroundColor Gray
        }
    } catch {
        Write-Status "Ollama API" "ERROR" $_.Exception.Message -Color Red
    }
} else {
    Write-Status "Ollama Port" "DOWN" "Port 11434 is not responding" -Color Red
}

Write-Host ""

# 2. Check LiteLLM Proxy
Write-Status "LiteLLM Port" "Checking..." -NoNewline
if (Test-Port 11435) {
    Write-Status "LiteLLM Port" "READY" "Port 11435 is listening" -Color Green
    try {
        # LiteLLM /v1/models requires an API key header even if dummy
        $headers = @{ "Authorization" = "Bearer sk-local-dummy-key" }
        $models = Invoke-RestMethod -Uri "$LiteLLMUrl/v1/models" -Method Get -Headers $headers -TimeoutSec 5
        $modelCount = $models.data.Count
        Write-Status "LiteLLM API" "OK" ("Found $modelCount mapped models") -Color Green
        foreach ($m in $models.data) {
            Write-Host "  - $($m.id) (owned by $($m.owned_by))" -ForegroundColor Gray
        }
    } catch {
        Write-Status "LiteLLM API" "ERROR" $_.Exception.Message -Color Red
    }
} else {
    Write-Status "LiteLLM Port" "DOWN" "Port 11435 is not responding" -Color Red
}

Write-Host "`n==============================================`n"
if (Test-Port 11435) {
    Write-Host "Base URL for your applications: $LiteLLMUrl/v1" -ForegroundColor Cyan
    Write-Host "Try: curl $LiteLLMUrl/v1/models" -ForegroundColor Gray
} else {
    Write-Host "Hint: Make sure the DevContainer is running and ports are mapped correctly." -ForegroundColor Yellow
}
Write-Host ""
