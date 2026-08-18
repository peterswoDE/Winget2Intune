function Get-W2IIntuneApp {
    param(
        [Parameter(Mandatory = $true)]
        [string]$WingetId,
        [Parameter(Mandatory = $true)]
        [string]$Token
    )
    $url = "https://graph.microsoft.com/beta/deviceAppManagement/mobileApps"
    $headers = @{ "Authorization" = "Bearer $Token" }
    
    try {
        $response = Invoke-RestMethod -Method Get -Uri $url -Headers $headers
        # Search for apps matching WingetId in Notes field
        $matchedApps = $response.value | Where-Object { $_.notes -eq $WingetId }
        return $matchedApps
    }
    catch {
        Write-W2ILog "Error fetching Intune apps from MS Graph: $_" "ERROR"
        throw $_
    }
}

function New-W2IIntuneApp {
    param(
        [Parameter(Mandatory = $true)]
        [object]$AppConfig,
        
        [Parameter(Mandatory = $true)]
        [string]$IntunewinFilePath,
        
        [Parameter(Mandatory = $true)]
        [string]$Token
    )
    $headers = @{ 
        "Authorization" = "Bearer $Token" 
        "Content-Type"  = "application/json"
    }
    $baseName = [System.IO.Path]::GetFileNameWithoutExtension($IntunewinFilePath)
    $fileName = [System.IO.Path]::GetFileName($IntunewinFilePath)
    
    $rules = @()
    if ($AppConfig.DetectionLogic -eq "WingetScript") {
        $wingetScriptTemplate = @"
`$AppToDetect = "$($AppConfig.WingetId)"
Function Get-WingetCmd {
    `$WingetCmd = `$null
    try {
        `$WingetInfo = (Get-Item "`$env:ProgramFiles\WindowsApps\Microsoft.DesktopAppInstaller_*_8wekyb3d8bbwe\winget.exe" -ErrorAction Stop).VersionInfo | Sort-Object -Property FileVersionRaw
        `$WingetCmd = `$WingetInfo[-1].FileName
    }
    catch {
        if (Test-Path "`$env:LocalAppData\Microsoft\WindowsApps\Microsoft.DesktopAppInstaller_8wekyb3d8bbwe\winget.exe") {
            `$WingetCmd = "`$env:LocalAppData\Microsoft\WindowsApps\Microsoft.DesktopAppInstaller_8wekyb3d8bbwe\winget.exe"
        }
    }
    return `$WingetCmd
}
`$winget = Get-WingetCmd
`$JsonFile = "`$env:TEMP\InstalledApps_`$(New-Guid).json"
& `$winget export -o `$JsonFile --accept-source-agreements | Out-Null
`$Json = Get-Content `$JsonFile -Raw | ConvertFrom-Json
`$Packages = `$Json.Sources.Packages
Remove-Item `$JsonFile -Force -ErrorAction SilentlyContinue
`$Apps = `$Packages | Where-Object { `$_.PackageIdentifier -eq `$AppToDetect }
if (`$Apps) {
    Write-Output "Installed!"
}
"@
        $scriptBytes = [System.Text.Encoding]::UTF8.GetBytes($wingetScriptTemplate)
        $base64Script = [Convert]::ToBase64String($scriptBytes)

        $rules += @{
            "@odata.type"         = "#microsoft.graph.win32LobAppPowerShellScriptRule"
            ruleType              = "detection"
            scriptContent         = $base64Script
            runAs32Bit            = $false
            runAsAccount          = "system"
            enforceSignatureCheck = $false
            operationType         = "string"
            operator              = "equal"
            comparisonValue       = "Installed!"
        }
    }
    elseif ($AppConfig.DetectionLogic -match "^Registry\|(.+)$") {
        $rawKey = $matches[1]
        
        # Graph API strictly requires fully qualified Hive names
        $rawKey = $rawKey -ireplace "^HKLM\\", "HKEY_LOCAL_MACHINE\"
        $rawKey = $rawKey -ireplace "^HKCU\\", "HKEY_CURRENT_USER\"
        $rawKey = $rawKey -ireplace "^HKCR\\", "HKEY_CLASSES_ROOT\"
        $rawKey = $rawKey -ireplace "^HKU\\", "HKEY_USERS\"

        $rules += @{
            "@odata.type"        = "#microsoft.graph.win32LobAppRegistryRule"
            ruleType             = "detection"
            keyPath              = $rawKey
            check32BitOn64System = $false
            operationType        = "exists"
        }
    }
    elseif ($AppConfig.DetectionLogic -match "^File\|(.+)$") {
        $path = $matches[1]
        $rules += @{
            "@odata.type"        = "#microsoft.graph.win32LobAppFileSystemRule"
            ruleType             = "detection"
            path                 = Split-Path $path -Parent
            fileOrFolderName     = Split-Path $path -Leaf
            check32BitOn64System = $false
            operationType        = "exists"
        }
    }
    else {
        # Fallback fake registry detection to satisfy API requirements
        $rules += @{
            "@odata.type"        = "#microsoft.graph.win32LobAppRegistryRule"
            ruleType             = "detection"
            keyPath              = "HKEY_LOCAL_MACHINE\Software\Winget2IntuneFallback"
            check32BitOn64System = $false
            operationType        = "exists"
        }
    }

    $payload = @{
        "@odata.type"                   = "#microsoft.graph.win32LobApp"
        displayName                     = $AppConfig.Name
        description                     = $AppConfig.Description
        publisher                       = $AppConfig.Publisher
        developer                       = $AppConfig.Developer
        informationUrl                  = $AppConfig.InformationUrl
        privacyInformationUrl           = $AppConfig.PrivacyInformationUrl
        installCommandLine              = $AppConfig.InstallCommandLine
        uninstallCommandLine            = $AppConfig.UninstallCommandLine
        notes                           = $AppConfig.WingetId
        fileName                        = $fileName
        setupFilePath                   = "setup.exe"
        applicableArchitectures         = "x64"
        minimumSupportedOperatingSystem = @{ v10_1607 = $true }
        rules                           = $rules
        installExperience               = @{
            runAsAccount = "system"
        }
    }
    $url = "https://graph.microsoft.com/beta/deviceAppManagement/mobileApps"
    Write-W2ILog "Creating new App Object in Intune for $($AppConfig.Name)..." "INFO"
    $appResponse = Invoke-RestMethod -Method Post -Uri $url -Headers $headers -Body ($payload | ConvertTo-Json -Depth 5)
    
    Write-W2ILog "Intune App Object Created (App ID: $($appResponse.id))." "SUCCESS"
    
    return $appResponse
}

function Invoke-W2IIntunewinUpload {
    param(
        [Parameter(Mandatory = $true)]
        [string]$AppId,
        [Parameter(Mandatory = $true)]
        [string]$IntunewinFilePath,
        [Parameter(Mandatory = $true)]
        [string]$Token
    )
    $headers = @{ 
        "Authorization" = "Bearer $Token" 
        "Content-Type"  = "application/json"
    }

    Write-W2ILog "Extracting .intunewin payload to read encryption metadata..." "INFO"
    $extractPath = Join-Path $env:TEMP "W2I_Extract_$(New-Guid)"
    Move-Item -Path $IntunewinFilePath -Destination "$IntunewinFilePath.zip" -Force
    Expand-Archive -Path "$IntunewinFilePath.zip" -DestinationPath $extractPath -Force
    Move-Item -Path "$IntunewinFilePath.zip" -Destination $IntunewinFilePath -Force
    
    $xmlPath = Join-Path $extractPath "Metadata\Detection.xml"
    if (-not (Test-Path $xmlPath)) {
        throw "Could not find detection.xml in the packaged intunewin file."
    }
    
    [xml]$xml = Get-Content $xmlPath
    $fileInfo = $xml.ApplicationInfo.Files.File
    $encInfo = $xml.ApplicationInfo.EncryptionInfo
    
    $urlVersion = "https://graph.microsoft.com/beta/deviceAppManagement/mobileApps/$AppId/contentVersions"
    $versionResponse = Invoke-RestMethod -Method Post -Uri $urlVersion -Headers $headers -Body "{}"
    $versionId = $versionResponse.id
    
    $payloadFile = @{
        "@odata.type" = "#microsoft.graph.mobileAppContentFile"
        name          = $fileInfo.Name
        size          = $fileInfo.Size
        sizeEncrypted = $fileInfo.SizeEncrypted
        manifest      = $null
        isDependency  = $false
    }
    
    $urlFile = "https://graph.microsoft.com/beta/deviceAppManagement/mobileApps/$AppId/contentVersions/$versionId/files"
    $fileResponse = Invoke-RestMethod -Method Post -Uri $urlFile -Headers $headers -Body ($payloadFile | ConvertTo-Json -Depth 5)
    $fileId = $fileResponse.id
    
    $uploadUri = $null
    $retry = 0
    Write-W2ILog "Waiting for Azure Storage Blob URI reservation..." "INFO"
    while ([string]::IsNullOrEmpty($uploadUri) -and $retry -lt 15) {
        Start-Sleep -Seconds 3
        $checkResponse = Invoke-RestMethod -Method Get -Uri "$urlFile/$fileId" -Headers $headers
        if ($checkResponse.uploadState -eq "azureStorageUriRequestSuccess") {
            $uploadUri = $checkResponse.azureStorageUri
        }
        $retry++
    }
    
    if (-not $uploadUri) { throw "Failed to get Azure Storage upload URI from Intune." }
    
    Write-W2ILog "Uploading Encrypted Intune Payload to Azure Storage ($($fileInfo.SizeEncrypted) bytes)..." "INFO"
    $azureHeaders = @{ "x-ms-blob-type" = "BlockBlob" }
    Invoke-RestMethod -Method Put -Uri $uploadUri -Headers $azureHeaders -InFile $IntunewinFilePath
    
    $commitPayload = @{
        fileEncryptionInfo = @{
            "@odata.type"        = "#microsoft.graph.fileEncryptionInfo"
            encryptionKey        = $encInfo.EncryptionKey
            macKey               = $encInfo.MacKey
            initializationVector = $encInfo.InitializationVector
            mac                  = $encInfo.Mac
            profileIdentifier    = "ProfileVersion1"
            fileDigest           = $encInfo.FileDigest
            fileDigestAlgorithm  = $encInfo.FileDigestAlgorithm
        }
    }
    
    Write-W2ILog "Committing uploaded File Encryption info back to Intune..." "INFO"
    Invoke-RestMethod -Method Post -Uri "$urlFile/$fileId/commit" -Headers $headers -Body ($commitPayload | ConvertTo-Json -Depth 5)
    
    Remove-Item $extractPath -Recurse -Force
    Write-W2ILog "Upload process completed successfully!" "SUCCESS"
}

function Set-W2IIntuneAppIcon {
    param(
        [string]$AppId,
        [string]$IconPath,
        [string]$Token
    )
    if (-not (Test-Path $IconPath)) {
        Write-W2ILog "Icon file not found at $IconPath" "WARN"
        return
    }
    
    $headers = @{ 
        "Authorization" = "Bearer $Token" 
        "Content-Type"  = "application/json"
    }
    
    $iconBytes = [System.IO.File]::ReadAllBytes($IconPath)
    $base64 = [Convert]::ToBase64String($iconBytes)
    $ext = [System.IO.Path]::GetExtension($IconPath).ToLower()
    $mime = if ($ext -match "jpg|jpeg") { "image/jpeg" } else { "image/png" }
    
    $payload = @{
        largeIcon = @{
            type  = $mime
            value = $base64
        }
    }
    
    $url = "https://graph.microsoft.com/beta/deviceAppManagement/mobileApps/$AppId"
    Write-W2ILog "Uploading icon for app $AppId..." "INFO"
    try {
        Invoke-RestMethod -Method Patch -Uri $url -Headers $headers -Body ($payload | ConvertTo-Json -Depth 5)
        Write-W2ILog "Icon uploaded successfully." "SUCCESS"
    }
    catch {
        Write-W2ILog "Error uploading icon: $_" "ERROR"
    }
}
Export-ModuleMember -Function Get-W2IIntuneApp, New-W2IIntuneApp, Invoke-W2IIntunewinUpload, Set-W2IIntuneAppIcon
