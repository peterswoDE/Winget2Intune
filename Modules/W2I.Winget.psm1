function Get-WingetAppVersion {
    param(
        [Parameter(Mandatory = $true)]
        [string]$WingetId
    )
    $output = winget show --id $WingetId --exact --accept-source-agreements 2>$null
    foreach ($line in $output) {
        if ($line -match "^Version:\s+(.*)$") {
            return $matches[1].Trim()
        }
    }
    return $null
}

function Invoke-WingetDownload {
    param(
        [Parameter(Mandatory = $true)]
        [string]$WingetId,
        
        [Parameter(Mandatory = $true)]
        [string]$DownloadDir
    )
    if (-not (Test-Path $DownloadDir)) { New-Item -ItemType Directory -Path $DownloadDir | Out-Null }
    
    # Clear directory before download to ensure we only have one file
    Get-ChildItem -Path $DownloadDir | Remove-Item -Force -Recurse
    
    $processInfo = New-Object System.Diagnostics.ProcessStartInfo
    $processInfo.FileName = "winget"
    $processInfo.Arguments = "download --id $WingetId --exact --accept-source-agreements --accept-package-agreements --download-directory `"$DownloadDir`""
    $processInfo.RedirectStandardOutput = $true
    $processInfo.RedirectStandardError = $true
    $processInfo.UseShellExecute = $false
    
    Write-W2ILog "Starting download for $WingetId via Winget..." "INFO"
    $process = [System.Diagnostics.Process]::Start($processInfo)
    $process.WaitForExit()
    
    if ($process.ExitCode -ne 0) {
        $errorOut = $process.StandardError.ReadToEnd()
        throw "Winget download failed for $WingetId with exit code $($process.ExitCode): $errorOut"
    }

    $files = Get-ChildItem -Path $DownloadDir -File
    if ($files.Count -eq 0) {
        throw "Winget download completed but no files found in $DownloadDir"
    }
    
    return $files[0].FullName
}
Export-ModuleMember -Function Get-WingetAppVersion, Invoke-WingetDownload
