function Write-W2ILog {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Message,
        
        [ValidateSet("INFO", "WARN", "ERROR", "SUCCESS")]
        [string]$Level = "INFO"
    )
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logLine = "[$timestamp] [$Level] $Message"
    Write-Host $logLine
    
    $logDir = Join-Path -Path $PSScriptRoot -ChildPath "..\logs"
    if (-not (Test-Path $logDir)) { New-Item -ItemType Directory -Path $logDir -Force | Out-Null }
    $logFile = Join-Path -Path $logDir -ChildPath "W2I_$(Get-Date -Format 'yyyy-MM-dd').log"
    
    Add-Content -Path $logFile -Value $logLine
}

function Get-W2IConfig {
    $configPath = Join-Path -Path $PSScriptRoot -ChildPath "..\config\config.json"
    if (Test-Path $configPath) {
        $json = Get-Content -Path $configPath -Raw | ConvertFrom-Json
        return $json
    }
    throw "config.json not found at $configPath"
}

function Get-W2ITrackedApps {
    $trackedPath = Join-Path -Path $PSScriptRoot -ChildPath "..\config\tracked_apps.json"
    if (Test-Path $trackedPath) {
        $json = Get-Content -Path $trackedPath -Raw | ConvertFrom-Json
        return $json
    }
    throw "tracked_apps.json not found at $trackedPath"
}
Export-ModuleMember -Function Write-W2ILog, Get-W2IConfig, Get-W2ITrackedApps
