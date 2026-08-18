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
    $trackerUpdated = $false
    foreach ($app in $apps) {
        Write-W2ILog "Processing $($app.Name) ($($app.WingetId))..." "INFO"
        
        try {
            $wingetVersion = Get-WingetAppVersion -WingetId $app.WingetId
            Write-W2ILog "Latest Winget Version: $wingetVersion" "INFO"
            
            $existingAppId = $app.IntuneAppId
            if (-not $existingAppId) {
                $intuneApps = Get-W2IIntuneApp -WingetId $app.WingetId -Token $graphToken
                if ($intuneApps -and $intuneApps.Count -gt 0) {
                    $existingAppId = $intuneApps[0].id
                    $app | Add-Member -MemberType NoteProperty -Name "IntuneAppId" -Value $existingAppId -Force
                    $trackerUpdated = $true
                    Write-W2ILog "Adopted existing Intune App ID: $existingAppId" "INFO"
                }
            }
            
            if ($existingAppId -and $app.LastDeployedVersion -eq $wingetVersion) {
                Write-W2ILog "App ($($app.Name)) is already on latest version ($wingetVersion). Skipping." "SUCCESS"
                continue
            }
            
            $installer = Invoke-WingetDownload -WingetId $app.WingetId -DownloadDir $config.Paths.TempDownloadDir
            Write-W2ILog "Installer successfully downloaded: $installer" "SUCCESS"
            
            $intunewin = New-W2IIntuneWinPackage -InstallerPath $installer -OutputDir $config.Paths.TempIntunewinDir -IntuneWinAppUtilPath $config.Paths.IntuneWinAppUtil
            
            if ($existingAppId) {
                Write-W2ILog "Updating existing Intune App ($existingAppId) to version $wingetVersion..." "INFO"
                Invoke-W2IIntunewinUpload -AppId $existingAppId -IntunewinFilePath $intunewin -Token $graphToken
            }
            else {
                $newApp = New-W2IIntuneApp -AppConfig $app -IntunewinFilePath $intunewin -Token $graphToken
                $app | Add-Member -MemberType NoteProperty -Name "IntuneAppId" -Value $newApp.id -Force
                $trackerUpdated = $true
                Write-W2ILog "Uploading payload to newly created Intune App ($($newApp.id))..." "INFO"
                Invoke-W2IIntunewinUpload -AppId $newApp.id -IntunewinFilePath $intunewin -Token $graphToken
            }
            
            if ($newApp -and $app.IconFile) {
                $iconPath = Join-Path $PSScriptRoot "Icons\$($app.IconFile)"
                Set-W2IIntuneAppIcon -AppId $newApp.id -IconPath $iconPath -Token $graphToken
            }
            
            $app | Add-Member -MemberType NoteProperty -Name "LastDeployedVersion" -Value $wingetVersion -Force
            $trackerUpdated = $true
            
            Write-W2ILog "Cleaning up temporary files for $($app.Name)..." "INFO"
            Remove-Item $installer -Force -ErrorAction SilentlyContinue
            Remove-Item $intunewin -Force -ErrorAction SilentlyContinue
        }
        catch {
            Write-W2ILog "Error during processing $($app.Name): $_" "ERROR"
        }
        
        Write-W2ILog "Finished processing $($app.Name)." "INFO"
    }
    
    if ($trackerUpdated) {
        $trackerPath = Join-Path $PSScriptRoot "config\tracked_apps.json"
        Write-W2ILog "Saving tracked app metadata states..." "INFO"
        $apps | ConvertTo-Json -Depth 5 | Set-Content $trackerPath
    }
}
catch {
    Write-W2ILog "A fatal error occurred during execution: $_" "ERROR"
}

Write-W2ILog "W2I Run completed." "SUCCESS"
