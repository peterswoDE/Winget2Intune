# Provision-AzureApp.ps1
param(
    [string]$AuthMode = "Secret",
    [int]$ExpiryYears = 2
)
Write-Host "Starting Auto-Provisioning for Azure AD App..." -ForegroundColor Cyan
if (-not (Get-Module -ListAvailable -Name Microsoft.Graph.Applications)) {
    Write-Host "Installing Microsoft.Graph.Applications module. This may take a moment..."
    Install-Module -Name Microsoft.Graph.Applications -Force -AllowClobber -Scope CurrentUser
}
Import-Module Microsoft.Graph.Applications

Write-Host "Azure AD Interactive Login relies on Windows WAM which can crash during account switching." -ForegroundColor Yellow
Write-Host "Purging stale Graph token caches to enforce a clean login..." -ForegroundColor Cyan
Disconnect-MgGraph -ErrorAction SilentlyContinue | Out-Null
Remove-Item -Path "$env:USERPROFILE\.mg*" -Recurse -Force -ErrorAction SilentlyContinue

try {
    Connect-MgGraph -TenantId "organizations" -Scopes "Application.ReadWrite.All", "AppRoleAssignment.ReadWrite.All", "Directory.Read.All" -UseDeviceAuthentication -ErrorAction Stop
}
catch {
    Write-Host "Authentication was explicitly blocked or cancelled! Exiting..." -ForegroundColor Red
    Write-Host "Error: $_" -ForegroundColor Red
    Write-Host "`nPress any key to return to the GUI..."
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    exit
}
        
$tenantId = (Get-MgContext).TenantId

Write-Host "Retrieving MS Graph Service Principal to assign App Roles..."
$graphSp = Get-MgServicePrincipal -Filter "AppId eq '00000003-0000-0000-c000-000000000000'"
$appRole = $graphSp.AppRoles | Where-Object { $_.Value -eq "DeviceManagementApps.ReadWrite.All" }

$configPath = Join-Path (Split-Path $PSScriptRoot -Parent) "config\config.json"
$config = Get-Content $configPath -Raw | ConvertFrom-Json
$existingClientId = $config.Authentication.ClientId
$newApp = $null

if ($existingClientId) {
    Write-Host "Checking for existing App Registration ($existingClientId)..."
    $existingApp = Get-MgApplication -Filter "appId eq '$existingClientId'" -ErrorAction SilentlyContinue
    if ($existingApp) {
        $newApp = $existingApp
        Write-Host "Found existing App: $($newApp.DisplayName). Re-using this App instead of creating a new one!" -ForegroundColor Green
    }
}

if (-not $newApp) {
    $appParams = @{
        DisplayName            = "Winget2Intune_AutomatedApp_$(Get-Date -Format 'MMdd')"
        SignInAudience         = "AzureADMyOrg"
        RequiredResourceAccess = @(
            @{
                ResourceAppId  = "00000003-0000-0000-c000-000000000000"
                ResourceAccess = @(
                    @{ Id = $appRole.Id; Type = "Role" }
                )
            }
        )
    }
    Write-Host "Creating new Azure App Registration..."
    $newApp = New-MgApplication @appParams
    
    Write-Host "Waiting 10 seconds for Azure AD object replication..."
    Start-Sleep -Seconds 10
}

Write-Host "Granting Admin Consent for Intune API..." -ForegroundColor Cyan
$sp = Get-MgServicePrincipal -Filter "appId eq '$($newApp.AppId)'"
if (-not $sp) {
    Write-Host "Instantiating Service Principal..."
    $sp = New-MgServicePrincipal -AppId $newApp.AppId
    Start-Sleep -Seconds 5
}
$existingRoles = Get-MgServicePrincipalAppRoleAssignment -ServicePrincipalId $sp.Id
if (-not ($existingRoles | Where-Object { $_.AppRoleId -eq $appRole.Id })) {
    New-MgServicePrincipalAppRoleAssignment -ServicePrincipalId $sp.Id -PrincipalId $sp.Id -ResourceId $graphSp.Id -AppRoleId $appRole.Id | Out-Null
    Write-Host "Admin Consent Granted Successfully!" -ForegroundColor Green
}
else {
    Write-Host "Admin Consent was already explicitly granted." -ForegroundColor Green
}

$config.Authentication.AuthMode = $AuthMode
$config.Authentication.TenantId = $tenantId
$config.Authentication.ClientId = $newApp.AppId

if ($AuthMode -eq "Secret") {
    Write-Host "Generating App Secret..."
    $secretParams = @{ DisplayName = "W2I Secret" }
    
    $retry = 0; $success = $false
    while (-not $success -and $retry -lt 3) {
        try {
            $newSecret = Add-MgApplicationPassword -ApplicationId $newApp.Id -PasswordCredential $secretParams -ErrorAction Stop
            $config.Authentication.ClientSecret = $newSecret.SecretText
            $success = $true
        }
        catch {
            Write-Host "Replication delay caught... retrying in 5 seconds. ($_)" -ForegroundColor Yellow
            Start-Sleep -Seconds 5
            $retry++
        }
    }
    if ($success) { Write-Host "Azure App created with Secret successfully!" -ForegroundColor Green }
    else { Write-Host "Failed to create secret. You may lack 'Application.ReadWrite.All' Admin Consent." -ForegroundColor Red }

}
else {
    Write-Host "Generating Self-Signed Certificate ($ExpiryYears Years)..."
    $cert = New-SelfSignedCertificate -Subject "CN=Winget2Intune_AppAuth" -CertStoreLocation "Cert:\CurrentUser\My" -KeyExportPolicy Exportable -KeySpec Signature -NotAfter (Get-Date).AddYears($ExpiryYears)
    $config.Authentication.CertificateThumbprint = $cert.Thumbprint
    
    $exportDir = Join-Path (Split-Path $PSScriptRoot -Parent) "tools"
    if (-not (Test-Path $exportDir)) { New-Item -ItemType Directory -Path $exportDir -Force | Out-Null }
    $exportPath = Join-Path $exportDir "Winget2Intune_AppAuth.cer"
    Export-Certificate -Cert $cert -FilePath $exportPath -Force | Out-Null
    
    Write-Host "Uploading Certificate to Azure App..."
    $certBytes = [System.IO.File]::ReadAllBytes($exportPath)
    $base64Cert = [Convert]::ToBase64String($certBytes)
    
    $body = @{
        keyCredential = @{
            type        = "AsymmetricX509Cert"
            usage       = "Verify"
            keyId       = [Guid]::NewGuid().ToString()
            key         = $base64Cert
            displayName = "W2I Certificate"
        }
    } | ConvertTo-Json -Depth 5 -Compress
    
    $retry = 0; $success = $false
    while (-not $success -and $retry -lt 3) {
        try {
            Invoke-MgGraphRequest -Method POST -Uri "https://graph.microsoft.com/v1.0/applications/$($newApp.Id)/addKey" -Body $body -ContentType "application/json" -ErrorAction Stop | Out-Null
            $success = $true
        }
        catch {
            Write-Host "Replication delay caught... retrying in 5 seconds. ($_)" -ForegroundColor Yellow
            Start-Sleep -Seconds 5
            $retry++
        }
    }
    
    if ($success) { Write-Host "Azure App created and Certificate uploaded successfully!" -ForegroundColor Green }
    else { Write-Host "Failed to upload certificate. You may lack 'Application.ReadWrite.All' Admin Consent." -ForegroundColor Red }
}

$config | ConvertTo-Json -Depth 5 | Set-Content $configPath
Write-Host "Configuration saved to config.json automatically." -ForegroundColor Green
Write-Host "`nPress any key to exit and return to the GUI..."
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
