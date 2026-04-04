<#
.SYNOPSIS
    Verify Local LLM setup for GitHub Copilot integration (2026 April Update).
.DESCRIPTION
    1. Checks if LiteLLM Proxy is running on localhost:11435.
    2. Checks if the mandatory 'Provider Extension' or 'Native BYOK' is configured.
    3. Checks settings.json for the new 'github.copilot.chat.byok.ollamaEndpoint' key.
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = "Continue"

$LiteLLMUrl = "http://localhost:11435"
$OllamaUrl = "http://localhost:11434"
$VSCodeSettingsPath = "$env:APPDATA\Code\User\settings.json"
if (-not (Test-Path $VSCodeSettingsPath)) {
    $VSCodeSettingsPath = "$env:APPDATA\Code - Insiders\User\settings.json"
}

# 認識するプロバイダー拡張機能のID (Verified April 2026)
$ProviderExtensionId = "johnny-zhao.oai-compatible-copilot"

function Write-Status {
    Param([string]$Service, [string]$Status, [string]$Message = "", [ConsoleColor]$Color = "White")
    Write-Host ("[{0,-25}] : " -f $Service) -NoNewline
    Write-Host $Status -ForegroundColor $Color -NoNewline
    if ($Message) { Write-Host (" - {0}" -f $Message) } else { Write-Host "" }
}

Write-Host "`n=== GitHub Copilot Local LLM Verification (2026 April) ===`n" -ForegroundColor Cyan

# 1. Check LiteLLM Connectivity (Optional but recommended for this repo)
Write-Status "LiteLLM Connection" "Checking..."
try {
    $headers = @{ "Authorization" = "Bearer sk-local-dummy-key" }
    $models = Invoke-RestMethod -Uri "$LiteLLMUrl/v1/models" -Method Get -Headers $headers -TimeoutSec 3
    Write-Status "LiteLLM Connection" "OK" ("Found $($models.data.Count) models via LiteLLM.") -Color Green
} catch {
    Write-Status "LiteLLM Connection" "FAILED" "Check if DevContainer/LiteLLM is running on 11435." -Color Yellow
}

# 2. Check Native BYOK Configuration
Write-Status "Native Ollama Config" "Scanning..."
if (Test-Path $VSCodeSettingsPath) {
    try {
        $settingsJson = Get-Content $VSCodeSettingsPath -Raw | ConvertFrom-Json
        $nativeEndpoint = $settingsJson.'github.copilot.chat.byok.ollamaEndpoint'
        if ($null -ne $nativeEndpoint) {
            Write-Status "Native Ollama Config" "FOUND" "Endpoint: $nativeEndpoint" -Color Green
        } else {
            Write-Status "Native Ollama Config" "MISSING" "Key 'github.copilot.chat.byok.ollamaEndpoint' not found." -Color White
        }
    } catch {
        Write-Status "Native Ollama Config" "ERROR" "Failed to parse settings.json." -Color Red
    }
}

# 3. Check Provider Extension (Bridge method)
Write-Status "Provider Extension" "Scanning..."
try {
    # Check if 'code' command is available
    if (Get-Command "code" -ErrorAction SilentlyContinue) {
        $extensions = code --list-extensions
        if ($extensions -contains $ProviderExtensionId) {
            Write-Status "Provider Extension" "INSTALLED" "$ProviderExtensionId found." -Color Green
        } else {
            Write-Status "Provider Extension" "MISSING" "ID: $ProviderExtensionId" -Color Yellow
            Write-Host "  -> Needed only if using Method B (LiteLLM Bridge)." -ForegroundColor Gray
        }
    } else {
        Write-Status "Provider Extension" "SKIPPED" "'code' CLI not found in PATH." -Color Gray
    }
} catch {
    Write-Status "Provider Extension" "ERROR" "Failed to list extensions." -Color Red
}

Write-Host "`n=== Verification Complete ===`n" -ForegroundColor Cyan
