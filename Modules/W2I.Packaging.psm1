function New-W2IIntuneWinPackage {
    param(
        [Parameter(Mandatory = $true)]
        [string]$InstallerPath,
        
        [Parameter(Mandatory = $true)]
        [string]$OutputDir,
        
        [Parameter(Mandatory = $true)]
        [string]$IntuneWinAppUtilPath
    )
    if (-not (Test-Path $IntuneWinAppUtilPath)) {
        throw "IntuneWinAppUtil executable not found at $IntuneWinAppUtilPath"
    }
    if (-not (Test-Path $OutputDir)) { New-Item -ItemType Directory -Path $OutputDir | Out-Null }
    
    $setupFile = Split-Path $InstallerPath -Leaf
    $sourceDir = Split-Path $InstallerPath -Parent
    
    $argsList = @(
        "-c", "`"$sourceDir`"",
        "-s", "`"$setupFile`"",
        "-o", "`"$OutputDir`"",
        "-q"
    )
    
    Write-W2ILog "Starting packaging for $setupFile into $OutputDir..." "INFO"
    
    $processInfo = New-Object System.Diagnostics.ProcessStartInfo
    $processInfo.FileName = $IntuneWinAppUtilPath
    $processInfo.Arguments = ($argsList -join " ")
    $processInfo.UseShellExecute = $false
    
    $process = [System.Diagnostics.Process]::Start($processInfo)
    $process.WaitForExit()
    
    if ($process.ExitCode -ne 0) {
        throw "IntuneWinAppUtil failed with exit code $($process.ExitCode)"
    }
    
    $baseName = [System.IO.Path]::GetFileNameWithoutExtension($setupFile)
    $intunewinFile = Join-Path $OutputDir "$baseName.intunewin"
    if (Test-Path $intunewinFile) {
        Write-W2ILog "Successfully built intunewin package: $intunewinFile" "SUCCESS"
        return $intunewinFile
    }
    
    # Fallback in case of weird extension handling by Microsoft's Tool
    $intunewinFileFallback = Join-Path $OutputDir "$setupFile.intunewin"
    if (Test-Path $intunewinFileFallback) {
        return $intunewinFileFallback
    }

    throw "Packaging completed but could not find expected file: $intunewinFile"
}
Export-ModuleMember -Function New-W2IIntuneWinPackage
