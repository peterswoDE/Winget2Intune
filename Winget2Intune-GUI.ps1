# Winget2Intune-GUI.ps1
param()

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$form = New-Object System.Windows.Forms.Form
$form.Text = "Winget2Intune - Master Control Dashboard"
$form.Size = New-Object System.Drawing.Size(700, 500)
$form.StartPosition = "CenterScreen"
$form.FormBorderStyle = 'FixedDialog'
$form.MaximizeBox = $false
$form.Font = New-Object System.Drawing.Font("Segoe UI", 9)

# Title
$lblTitle = New-Object System.Windows.Forms.Label
$lblTitle.Text = "Winget Server to Microsoft Intune Bridge"
$lblTitle.Location = New-Object System.Drawing.Point(20, 20)
$lblTitle.Size = New-Object System.Drawing.Size(650, 30)
$lblTitle.Font = New-Object System.Drawing.Font("Segoe UI", 14, [System.Drawing.FontStyle]::Bold)
$form.Controls.Add($lblTitle)

# Configuration Group
$grpConfig = New-Object System.Windows.Forms.GroupBox
$grpConfig.Location = New-Object System.Drawing.Point(20, 60)
$grpConfig.Size = New-Object System.Drawing.Size(640, 120)
$grpConfig.Text = "Azure AD Configuration"
$grpConfig.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
$form.Controls.Add($grpConfig)

$lblAuth = New-Object System.Windows.Forms.Label
$lblAuth.Location = New-Object System.Drawing.Point(20, 30); $lblAuth.Size = New-Object System.Drawing.Size(100, 20); $lblAuth.Text = "Auth Mode:"; $lblAuth.Font = New-Object System.Drawing.Font("Segoe UI", 9)
$grpConfig.Controls.Add($lblAuth)
$txtAuth = New-Object System.Windows.Forms.TextBox
$txtAuth.Location = New-Object System.Drawing.Point(120, 30); $txtAuth.Size = New-Object System.Drawing.Size(150, 20); $txtAuth.ReadOnly = $true; $txtAuth.Font = New-Object System.Drawing.Font("Segoe UI", 9)
$grpConfig.Controls.Add($txtAuth)

$lblTenant = New-Object System.Windows.Forms.Label
$lblTenant.Location = New-Object System.Drawing.Point(320, 30); $lblTenant.Size = New-Object System.Drawing.Size(100, 20); $lblTenant.Text = "Tenant ID:"; $lblTenant.Font = New-Object System.Drawing.Font("Segoe UI", 9)
$grpConfig.Controls.Add($lblTenant)
$txtTenant = New-Object System.Windows.Forms.TextBox
$txtTenant.Location = New-Object System.Drawing.Point(420, 30); $txtTenant.Size = New-Object System.Drawing.Size(200, 20); $txtTenant.ReadOnly = $true; $txtTenant.Font = New-Object System.Drawing.Font("Segoe UI", 9)
$grpConfig.Controls.Add($txtTenant)

$lblClient = New-Object System.Windows.Forms.Label
$lblClient.Location = New-Object System.Drawing.Point(20, 60); $lblClient.Size = New-Object System.Drawing.Size(100, 20); $lblClient.Text = "Client ID:"; $lblClient.Font = New-Object System.Drawing.Font("Segoe UI", 9)
$grpConfig.Controls.Add($lblClient)
$txtClient = New-Object System.Windows.Forms.TextBox
$txtClient.Location = New-Object System.Drawing.Point(120, 60); $txtClient.Size = New-Object System.Drawing.Size(500, 20); $txtClient.ReadOnly = $true; $txtClient.Font = New-Object System.Drawing.Font("Segoe UI", 9)
$grpConfig.Controls.Add($txtClient)

$btnConfig = New-Object System.Windows.Forms.Button
$btnConfig.Location = New-Object System.Drawing.Point(420, 85); $btnConfig.Size = New-Object System.Drawing.Size(200, 25); $btnConfig.Text = "Edit Azure Configuration"
$btnConfig.Font = New-Object System.Drawing.Font("Segoe UI", 9)
$grpConfig.Controls.Add($btnConfig)

# Tracked Apps Group
$grpApps = New-Object System.Windows.Forms.GroupBox
$grpApps.Location = New-Object System.Drawing.Point(20, 200)
$grpApps.Size = New-Object System.Drawing.Size(640, 180)
$grpApps.Text = "Intune Tracked Applications"
$grpApps.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
$form.Controls.Add($grpApps)

$lstApps = New-Object System.Windows.Forms.ListBox
$lstApps.Location = New-Object System.Drawing.Point(20, 30); $lstApps.Size = New-Object System.Drawing.Size(400, 130); $lstApps.Font = New-Object System.Drawing.Font("Segoe UI", 9)
$grpApps.Controls.Add($lstApps)

$btnAddApp = New-Object System.Windows.Forms.Button
$btnAddApp.Location = New-Object System.Drawing.Point(440, 30); $btnAddApp.Size = New-Object System.Drawing.Size(180, 40); $btnAddApp.Text = "+ Add App (Winget)"
$btnAddApp.BackColor = [System.Drawing.Color]::LightBlue
$btnAddApp.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
$grpApps.Controls.Add($btnAddApp)

$btnRemoveApp = New-Object System.Windows.Forms.Button
$btnRemoveApp.Location = New-Object System.Drawing.Point(440, 80); $btnRemoveApp.Size = New-Object System.Drawing.Size(180, 25); $btnRemoveApp.Text = "- Remove Selected"
$btnRemoveApp.BackColor = [System.Drawing.Color]::LightCoral
$btnRemoveApp.Font = New-Object System.Drawing.Font("Segoe UI", 9)
$grpApps.Controls.Add($btnRemoveApp)

# Launch Pipeline Button
$btnLaunch = New-Object System.Windows.Forms.Button
$btnLaunch.Location = New-Object System.Drawing.Point(20, 400)
$btnLaunch.Size = New-Object System.Drawing.Size(640, 40)
$btnLaunch.Text = "Execute Winget2Intune Deployment Engine"
$btnLaunch.BackColor = [System.Drawing.Color]::LightGreen
$btnLaunch.Font = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)
$form.Controls.Add($btnLaunch)

# Function to refresh data
function Refresh-Dashboard {
    $configPath = Join-Path $PSScriptRoot "config\config.json"
    if (Test-Path $configPath) {
        try {
            $config = Get-Content $configPath -Raw | ConvertFrom-Json
            $txtAuth.Text = $config.Authentication.AuthMode
            $txtTenant.Text = $config.Authentication.TenantId
            $txtClient.Text = $config.Authentication.ClientId
        }
        catch {}
    }
    else {
        $txtAuth.Text = "MISSING"; $txtTenant.Text = "MISSING"; $txtClient.Text = "MISSING"
    }
    
    $trackerPath = Join-Path $PSScriptRoot "config\tracked_apps.json"
    $lstApps.Items.Clear()
    if (Test-Path $trackerPath) {
        try {
            $apps = Get-Content $trackerPath -Raw | ConvertFrom-Json
            if ($apps) {
                $appArray = @($apps)
                $grpApps.Text = "Intune Tracked Applications ($($appArray.Count))"
                foreach ($app in $appArray) {
                    $lstApps.Items.Add("$($app.Name)  [$($app.WingetId)]")
                }
            }
        }
        catch {}
    }
    else {
        $grpApps.Text = "Intune Tracked Applications (0)"
    }
}

$form.add_Shown({ Refresh-Dashboard })

# Event Handlers
$btnConfig.add_Click({
        $setupScript = Join-Path $PSScriptRoot "Setup-W2I.ps1"
        if (Test-Path $setupScript) {
            $form.Hide()
            Start-Process "powershell.exe" -ArgumentList "-ExecutionPolicy Bypass -WindowStyle Hidden -File `"$setupScript`"" -Wait
            Refresh-Dashboard
            $form.Show()
        }
        else {
            [System.Windows.Forms.MessageBox]::Show("Setup-W2I.ps1 not found in root.", "Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error) | Out-Null
        }
    })

$btnAddApp.add_Click({
        $trackerScript = Join-Path $PSScriptRoot "New-W2ITrackedAppGUI.ps1"
        if (Test-Path $trackerScript) {
            $form.Hide()
            Start-Process "powershell.exe" -ArgumentList "-ExecutionPolicy Bypass -WindowStyle Hidden -File `"$trackerScript`"" -Wait
            Refresh-Dashboard
            $form.Show()
        }
        else {
            [System.Windows.Forms.MessageBox]::Show("New-W2ITrackedAppGUI.ps1 not found in root.", "Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error) | Out-Null
        }
    })

$btnRemoveApp.add_Click({
        if ($lstApps.SelectedIndex -ge 0) {
            $selectedText = $lstApps.SelectedItem.ToString()
            $trackerPath = Join-Path $PSScriptRoot "config\tracked_apps.json"
            if (Test-Path $trackerPath) {
                $apps = Get-Content $trackerPath -Raw | ConvertFrom-Json
                if ($apps) {
                    if ($selectedText -match "\[(.*?)\]$") {
                        $idToRemove = $matches[1]
                        $newApps = @($apps) | Where-Object { $_.WingetId -ne $idToRemove }
                        $newApps | ConvertTo-Json -Depth 5 | Set-Content $trackerPath
                        Refresh-Dashboard
                    }
                }
            }
        }
        else {
            [System.Windows.Forms.MessageBox]::Show("Please select an app to remove.", "Notice", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information) | Out-Null
        }
    })

$btnLaunch.add_Click({
        $invokeScript = Join-Path $PSScriptRoot "Invoke-W2I.ps1"
        if (Test-Path $invokeScript) {
            Start-Process "powershell.exe" -ArgumentList "-ExecutionPolicy Bypass -NoExit -File `"$invokeScript`""
        }
        else {
            [System.Windows.Forms.MessageBox]::Show("Invoke-W2I.ps1 not found in root.", "Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error) | Out-Null
        }
    })

$form.ShowDialog() | Out-Null
