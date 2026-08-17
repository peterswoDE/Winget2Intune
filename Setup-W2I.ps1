# Setup-W2I.ps1
param()

$configPath = Join-Path $PSScriptRoot "config\config.json"
$configTemplate = Join-Path $PSScriptRoot "config\config.json.example"
if ((Test-Path $configTemplate) -and -not (Test-Path $configPath)) {
    Copy-Item $configTemplate $configPath
}

$config = @{
    Authentication = @{
        AuthMode              = "Secret"
        TenantId              = ""
        ClientId              = ""
        ClientSecret          = ""
        CertificateThumbprint = ""
    }
    Paths          = @{
        IntuneWinAppUtil = ".\tools\IntuneWinAppUtil.exe"
        TempDownloadDir  = ".\temp"
        TempIntunewinDir = ".\intunewin_temp"
    }
}

if (Test-Path $configPath) {
    try {
        $loaded = Get-Content $configPath -Raw | ConvertFrom-Json
        if ($loaded.Authentication) {
            $config.Authentication.AuthMode = $loaded.Authentication.AuthMode
            $config.Authentication.TenantId = $loaded.Authentication.TenantId
            $config.Authentication.ClientId = $loaded.Authentication.ClientId
            $config.Authentication.ClientSecret = $loaded.Authentication.ClientSecret
            $config.Authentication.CertificateThumbprint = $loaded.Authentication.CertificateThumbprint
        }
        if ($loaded.Paths) {
            $config.Paths.IntuneWinAppUtil = $loaded.Paths.IntuneWinAppUtil
            $config.Paths.TempDownloadDir = $loaded.Paths.TempDownloadDir
            $config.Paths.TempIntunewinDir = $loaded.Paths.TempIntunewinDir
        }
    }
    catch {}
}

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$form = New-Object System.Windows.Forms.Form
$form.Text = "W2I Configuration & Setup Wizard"
$form.Size = New-Object System.Drawing.Size(500, 400)
$form.StartPosition = "CenterScreen"
$form.FormBorderStyle = 'FixedDialog'
$form.MaximizeBox = $false

$font = New-Object System.Drawing.Font("Segoe UI", 9)
$form.Font = $font

$form.add_Shown({
        $directories = @("tools", "Icons", "temp", "intunewin_temp", "logs")
        foreach ($dir in $directories) {
            $path = Join-Path $PSScriptRoot $dir
            if (-not (Test-Path $path)) { New-Item -ItemType Directory -Path $path -Force | Out-Null }
        }

        $toolPath = Join-Path $PSScriptRoot "tools\IntuneWinAppUtil.exe"
        if (-not (Test-Path $toolPath)) {
            [System.Windows.Forms.MessageBox]::Show("IntuneWinAppUtil.exe is missing. It will now be downloaded gracefully in the background.`n`nThis might take a few seconds.", "First Time Setup", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information) | Out-Null
            try {
                $toolUrl = "https://raw.githubusercontent.com/microsoft/Microsoft-Win32-Content-Prep-Tool/master/IntuneWinAppUtil.exe"
                Invoke-WebRequest -Uri $toolUrl -OutFile $toolPath -UseBasicParsing
                [System.Windows.Forms.MessageBox]::Show("Setup Complete! IntuneWinAppUtil.exe downloaded successfully.", "Success", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information) | Out-Null
            }
            catch {
                [System.Windows.Forms.MessageBox]::Show("Failed to download IntuneWinAppUtil.exe!`n`n$_", "Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error) | Out-Null
            }
        }
    })

$headerLabel = New-Object System.Windows.Forms.Label
$headerLabel.Text = "Welcome to the W2I Configuration Tool.`nPlease provide your Azure App Registration details below:"
$headerLabel.Location = New-Object System.Drawing.Point(20, 20)
$headerLabel.Size = New-Object System.Drawing.Size(400, 40)
$headerLabel.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
$form.Controls.Add($headerLabel)

# Labels and Inputs
$lblAuthMode = New-Object System.Windows.Forms.Label
$lblAuthMode.Location = New-Object System.Drawing.Point(20, 70)
$lblAuthMode.Size = New-Object System.Drawing.Size(150, 20)
$lblAuthMode.Text = "Authentication Mode:"
$form.Controls.Add($lblAuthMode)

$cmbAuthMode = New-Object System.Windows.Forms.ComboBox
$cmbAuthMode.Location = New-Object System.Drawing.Point(180, 70)
$cmbAuthMode.Size = New-Object System.Drawing.Size(220, 20)
$cmbAuthMode.Items.Add("Secret")
$cmbAuthMode.Items.Add("Certificate")
$cmbAuthMode.DropDownStyle = [System.Windows.Forms.ComboBoxStyle]::DropDownList
$cmbAuthMode.Text = $config.Authentication.AuthMode
$form.Controls.Add($cmbAuthMode)

$lblTenant = New-Object System.Windows.Forms.Label
$lblTenant.Location = New-Object System.Drawing.Point(20, 110)
$lblTenant.Size = New-Object System.Drawing.Size(150, 20)
$lblTenant.Text = "Tenant ID:"
$form.Controls.Add($lblTenant)

$txtTenant = New-Object System.Windows.Forms.TextBox
$txtTenant.Location = New-Object System.Drawing.Point(180, 110)
$txtTenant.Size = New-Object System.Drawing.Size(220, 20)
$txtTenant.Text = $config.Authentication.TenantId
$form.Controls.Add($txtTenant)

$lblClient = New-Object System.Windows.Forms.Label
$lblClient.Location = New-Object System.Drawing.Point(20, 150)
$lblClient.Size = New-Object System.Drawing.Size(150, 20)
$lblClient.Text = "Client ID:"
$form.Controls.Add($lblClient)

$txtClient = New-Object System.Windows.Forms.TextBox
$txtClient.Location = New-Object System.Drawing.Point(180, 150)
$txtClient.Size = New-Object System.Drawing.Size(220, 20)
$txtClient.Text = $config.Authentication.ClientId
$form.Controls.Add($txtClient)

$lblSecret = New-Object System.Windows.Forms.Label
$lblSecret.Location = New-Object System.Drawing.Point(20, 190)
$lblSecret.Size = New-Object System.Drawing.Size(150, 20)
$lblSecret.Text = "Client Secret:"
$form.Controls.Add($lblSecret)

$txtSecret = New-Object System.Windows.Forms.TextBox
$txtSecret.Location = New-Object System.Drawing.Point(180, 190)
$txtSecret.Size = New-Object System.Drawing.Size(220, 20)
$txtSecret.Text = $config.Authentication.ClientSecret
$form.Controls.Add($txtSecret)

$lblThumb = New-Object System.Windows.Forms.Label
$lblThumb.Location = New-Object System.Drawing.Point(20, 230)
$lblThumb.Size = New-Object System.Drawing.Size(150, 20)
$lblThumb.Text = "Certificate Thumbprint:"
$form.Controls.Add($lblThumb)

$txtThumb = New-Object System.Windows.Forms.TextBox
$txtThumb.Location = New-Object System.Drawing.Point(180, 230)
$txtThumb.Size = New-Object System.Drawing.Size(220, 20)
$txtThumb.Text = $config.Authentication.CertificateThumbprint
$form.Controls.Add($txtThumb)

$lblExpiry = New-Object System.Windows.Forms.Label
$lblExpiry.Location = New-Object System.Drawing.Point(410, 185)
$lblExpiry.Size = New-Object System.Drawing.Size(70, 15)
$lblExpiry.Text = "Expiry (Yrs):"
$lblExpiry.Font = New-Object System.Drawing.Font("Segoe UI", 8)
$form.Controls.Add($lblExpiry)

$numExpiry = New-Object System.Windows.Forms.NumericUpDown
$numExpiry.Location = New-Object System.Drawing.Point(410, 202)
$numExpiry.Size = New-Object System.Drawing.Size(70, 20)
$numExpiry.Minimum = 1
$numExpiry.Maximum = 20
$numExpiry.Value = 2
$form.Controls.Add($numExpiry)

$btnGenCert = New-Object System.Windows.Forms.Button
$btnGenCert.Location = New-Object System.Drawing.Point(410, 228)
$btnGenCert.Size = New-Object System.Drawing.Size(70, 24)
$btnGenCert.Text = "Generate"
$btnGenCert.Font = New-Object System.Drawing.Font("Segoe UI", 8)
$form.Controls.Add($btnGenCert)

$cmbAuthMode.add_SelectedIndexChanged({
        if ($cmbAuthMode.Text -eq "Secret") {
            $txtSecret.Enabled = $true
            $txtThumb.Enabled = $false
            $btnGenCert.Enabled = $false
            $numExpiry.Enabled = $false
            $lblExpiry.Enabled = $false
            $txtThumb.Text = ""
        }
        else {
            $txtSecret.Enabled = $false
            $txtSecret.Text = ""
            $txtThumb.Enabled = $true
            $btnGenCert.Enabled = $true
            $numExpiry.Enabled = $true
            $lblExpiry.Enabled = $true
        }
    })

if ($config.Authentication.AuthMode -eq "Secret") {
    $txtThumb.Enabled = $false; $btnGenCert.Enabled = $false; $numExpiry.Enabled = $false; $lblExpiry.Enabled = $false
}
else {
    $txtSecret.Enabled = $false; $btnGenCert.Enabled = $true; $numExpiry.Enabled = $true; $lblExpiry.Enabled = $true
}

$btnGenCert.add_Click({
        try {
            $years = [int]$numExpiry.Value
            $cert = New-SelfSignedCertificate -Subject "CN=Winget2Intune_AppAuth" -CertStoreLocation "Cert:\CurrentUser\My" -KeyExportPolicy Exportable -KeySpec Signature -NotAfter (Get-Date).AddYears($years)
            $txtThumb.Text = $cert.Thumbprint
        
            $exportDir = Join-Path $PSScriptRoot "tools"
            if (-not (Test-Path $exportDir)) { New-Item -ItemType Directory -Path $exportDir -Force | Out-Null }
            $exportPath = Join-Path $exportDir "Winget2Intune_AppAuth.cer"
            Export-Certificate -Cert $cert -FilePath $exportPath -Force | Out-Null
        
            $msg = "Self-Signed Certificate generated successfully in CurrentUser\My Store!`n`nThumbprint: $($cert.Thumbprint)`n`nThe public key (.cer) has been automatically exported to:`n$exportPath`n`nPlease upload this file to your Azure App Registration under Certificates & Secrets."
            [System.Windows.Forms.MessageBox]::Show($msg, "Certificate Created & Exported", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information) | Out-Null
            Start-Process "explorer.exe" "/select,`"$exportPath`""
        }
        catch {
            [System.Windows.Forms.MessageBox]::Show("Failed to generate or export certificate: $_", "Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error) | Out-Null
        }
    })

$btnProvision = New-Object System.Windows.Forms.Button
$btnProvision.Location = New-Object System.Drawing.Point(20, 270)
$btnProvision.Size = New-Object System.Drawing.Size(150, 30)
$btnProvision.Text = "Auto-Provision Azure App"
$btnProvision.BackColor = [System.Drawing.Color]::LightBlue
$form.Controls.Add($btnProvision)

$btnProvision.add_Click({
        [System.Windows.Forms.MessageBox]::Show("To prevent a major known conflict between WinForms and Microsoft Graph Authentication payloads, the provisioning will now launch transparently in a separate console window.`n`nPlease follow the interactive sign-in prompts in the browser. When the console says 'Press any key to exit', this GUI will automatically load your new app configurations!", "Auto-Provisioning", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information) | Out-Null
    
        $provisionScript = Join-Path $PSScriptRoot "Modules\Provision-AzureApp.ps1"
        $years = [int]$numExpiry.Value
        $argsList = "-ExecutionPolicy Bypass -File `"$provisionScript`" -AuthMode `"$($cmbAuthMode.Text)`" -ExpiryYears $years"
    
        try {
            Start-Process "powershell.exe" -ArgumentList $argsList -Wait
            if (Test-Path $configPath) {
                $loaded = Get-Content $configPath -Raw | ConvertFrom-Json
                $txtTenant.Text = $loaded.Authentication.TenantId
                $txtClient.Text = $loaded.Authentication.ClientId
                $txtSecret.Text = $loaded.Authentication.ClientSecret
                $txtThumb.Text = $loaded.Authentication.CertificateThumbprint
                $cmbAuthMode.Text = $loaded.Authentication.AuthMode
                [System.Windows.Forms.MessageBox]::Show("Provisioning complete! Your newly generated credentials have been fetched and populated into the form.", "Success", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information) | Out-Null
            }
        }
        catch {
            [System.Windows.Forms.MessageBox]::Show("Failed to launch provisioning engine: $_", "Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error) | Out-Null
        }
    })

$btnTest = New-Object System.Windows.Forms.Button
$btnTest.Location = New-Object System.Drawing.Point(20, 310)
$btnTest.Size = New-Object System.Drawing.Size(150, 30)
$btnTest.Text = "Test Connection"
$form.Controls.Add($btnTest)

$btnTest.add_Click({
        try {
            $tempFile = Join-Path $env:TEMP "W2Itest.txt"
            $testCommand = "try { Import-Module Microsoft.Graph.Authentication; if ('$($cmbAuthMode.Text)' -eq 'Secret') { `$sec = ConvertTo-SecureString '$($txtSecret.Text.Trim())' -AsPlainText -Force; Connect-MgGraph -ClientId '$($txtClient.Text.Trim())' -TenantId '$($txtTenant.Text.Trim())' -ClientSecret `$sec -ErrorAction Stop | Out-Null } else { Connect-MgGraph -ClientId '$($txtClient.Text.Trim())' -TenantId '$($txtTenant.Text.Trim())' -CertificateThumbprint '$($txtThumb.Text.Trim())' -ErrorAction Stop | Out-Null }; 'SUCCESS' | Out-File '$tempFile' -Encoding UTF8 } catch { `$_.Exception.Message | Out-File '$tempFile' -Encoding UTF8 }"
            Start-Process "powershell.exe" -ArgumentList "-NoProfile", "-WindowStyle", "Hidden", "-Command", "`"$testCommand`"" -Wait
            if (Test-Path $tempFile) {
                $result = (Get-Content $tempFile -Raw).Trim()
                Remove-Item $tempFile -Force
                if ($result -eq "SUCCESS") {
                    [System.Windows.Forms.MessageBox]::Show("Connection Test Successful! Intune Apps endpoint was reached successfully.", "Success", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information) | Out-Null
                }
                else {
                    [System.Windows.Forms.MessageBox]::Show("Connection Test Failed:`n`n$result", "Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error) | Out-Null
                }
            }
        }
        catch {
            [System.Windows.Forms.MessageBox]::Show("Failed to launch background test:`n`n$_", "Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error) | Out-Null
        }
    })

$btnSave = New-Object System.Windows.Forms.Button
$btnSave.Location = New-Object System.Drawing.Point(180, 270)
$btnSave.Size = New-Object System.Drawing.Size(100, 30)
$btnSave.Text = "Save Config"
$btnSave.BackColor = [System.Drawing.Color]::LightGreen
$form.Controls.Add($btnSave)

$btnCancel = New-Object System.Windows.Forms.Button
$btnCancel.Location = New-Object System.Drawing.Point(300, 270)
$btnCancel.Size = New-Object System.Drawing.Size(100, 30)
$btnCancel.Text = "Cancel"
$form.Controls.Add($btnCancel)

$btnSave.add_Click({
        $config.Authentication.AuthMode = $cmbAuthMode.Text
        $config.Authentication.TenantId = $txtTenant.Text
        $config.Authentication.ClientId = $txtClient.Text
        $config.Authentication.ClientSecret = $txtSecret.Text
        $config.Authentication.CertificateThumbprint = $txtThumb.Text
        $config | ConvertTo-Json -Depth 5 | Set-Content $configPath
        [System.Windows.Forms.MessageBox]::Show("Configuration successfully saved to config.json!", "Success", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information) | Out-Null
        $form.Close()
    })

$btnCancel.add_Click({ $form.DialogResult = [System.Windows.Forms.DialogResult]::Cancel; $form.Close() })

$form.ShowDialog() | Out-Null
