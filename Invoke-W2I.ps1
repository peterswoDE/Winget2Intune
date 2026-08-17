# Import Modules
Import-Module (Join-Path $PSScriptRoot "Modules\W2I.Core.psm1") -Force
Import-Module (Join-Path $PSScriptRoot "Modules\W2I.Auth.psm1") -Force
Import-Module (Join-Path $PSScriptRoot "Modules\W2I.Winget.psm1") -Force
Import-Module (Join-Path $PSScriptRoot "Modules\W2I.Packaging.psm1") -Force
Import-Module (Join-Path $PSScriptRoot "Modules\W2I.Intune.psm1") -Force

Write-W2ILog "Starting W2I (Winget2Intune) Automation run..." "INFO"

try {
    # Load Config and Tracked Apps
    $config = Get-W2IConfig
    $apps = Get-W2ITrackedApps
    Write-W2ILog "Found $($apps.Count) tracked apps to process." "INFO"

    # Authenticate
    $graphToken = Connect-W2IGraph -Config $config
    
    # Process each app
    foreach ($app in $apps) {
        Write-W2ILog "Processing $($app.Name) ($($app.WingetId))..." "INFO"
        
        try {
            $wingetVersion = Get-WingetAppVersion -WingetId $app.WingetId
            Write-W2ILog "Latest Winget Version: $wingetVersion" "INFO"
            
            $intuneApps = Get-W2IIntuneApp -WingetId $app.WingetId -Token $graphToken
            if ($intuneApps -and $intuneApps.Count -gt 0) {
                $existingApp = $intuneApps[0]
                Write-W2ILog "App already exists in Intune. (Existing App: $($existingApp.displayName))" "INFO"
                Write-W2ILog "App update automation is skipped for now to avoid breaking existing assignments." "INFO"
                continue
            }
            
            $installer = Invoke-WingetDownload -WingetId $app.WingetId -DownloadDir $config.Paths.TempDownloadDir
            Write-W2ILog "Installer successfully downloaded: $installer" "SUCCESS"
            
            $intunewin = New-W2IIntuneWinPackage -InstallerPath $installer -OutputDir $config.Paths.TempIntunewinDir -IntuneWinAppUtilPath $config.Paths.IntuneWinAppUtil
            
            $newApp = New-W2IIntuneApp -AppConfig $app -IntunewinFilePath $intunewin -Token $graphToken
            
            if ($newApp -and $app.IconFile) {
                $iconPath = Join-Path $PSScriptRoot "Icons\$($app.IconFile)"
                Set-W2IIntuneAppIcon -AppId $newApp.id -IconPath $iconPath -Token $graphToken
            }
            
            Write-W2ILog "Cleaning up temporary files for $($app.Name)..." "INFO"
            Remove-Item $installer -Force -ErrorAction SilentlyContinue
            Remove-Item $intunewin -Force -ErrorAction SilentlyContinue
        }
        catch {
            Write-W2ILog "Error during processing $($app.Name): $_" "ERROR"
        }
        
        Write-W2ILog "Finished processing $($app.Name)." "INFO"
    }
}
catch {
    Write-W2ILog "A fatal error occurred during execution: $_" "ERROR"
}

Write-W2ILog "W2I Run completed." "SUCCESS"
