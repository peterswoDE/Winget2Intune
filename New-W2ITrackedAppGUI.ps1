# New-W2ITrackedAppGUI.ps1
param()

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$form = New-Object System.Windows.Forms.Form
$form.Text = "Winget2Intune - App Tracker Pipeline"
$form.Size = New-Object System.Drawing.Size(800, 600)
$form.StartPosition = "CenterScreen"
$form.FormBorderStyle = 'FixedDialog'
$form.MaximizeBox = $false
$form.Font = New-Object System.Drawing.Font("Segoe UI", 9)

# Header
$lblHeader = New-Object System.Windows.Forms.Label
$lblHeader.Text = "Search for a public Winget Package to add to the Autopilot deployment sequence:"
$lblHeader.Location = New-Object System.Drawing.Point(20, 20)
$lblHeader.Size = New-Object System.Drawing.Size(750, 20)
$lblHeader.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
$form.Controls.Add($lblHeader)

# Search Bar
$txtSearch = New-Object System.Windows.Forms.TextBox
$txtSearch.Location = New-Object System.Drawing.Point(20, 50)
$txtSearch.Size = New-Object System.Drawing.Size(400, 20)
$form.Controls.Add($txtSearch)

$btnSearch = New-Object System.Windows.Forms.Button
$btnSearch.Location = New-Object System.Drawing.Point(430, 48)
$btnSearch.Size = New-Object System.Drawing.Size(100, 25)
$btnSearch.Text = "Search"
$form.Controls.Add($btnSearch)

# ListBox
$lstResults = New-Object System.Windows.Forms.ListBox
$lstResults.Location = New-Object System.Drawing.Point(20, 80)
$lstResults.Size = New-Object System.Drawing.Size(350, 400)
$form.Controls.Add($lstResults)

# Details Group
$grpDetails = New-Object System.Windows.Forms.GroupBox
$grpDetails.Location = New-Object System.Drawing.Point(390, 80)
$grpDetails.Size = New-Object System.Drawing.Size(380, 400)
$grpDetails.Text = "Application Intune Metadata"
$form.Controls.Add($grpDetails)

$lblWingetId = New-Object System.Windows.Forms.Label
$lblWingetId.Location = New-Object System.Drawing.Point(15, 30); $lblWingetId.Size = New-Object System.Drawing.Size(80, 20); $lblWingetId.Text = "Winget ID:"
$grpDetails.Controls.Add($lblWingetId)
$txtWingetId = New-Object System.Windows.Forms.TextBox
$txtWingetId.Location = New-Object System.Drawing.Point(100, 30); $txtWingetId.Size = New-Object System.Drawing.Size(260, 20); $txtWingetId.ReadOnly = $true
$grpDetails.Controls.Add($txtWingetId)

$lblAppName = New-Object System.Windows.Forms.Label
$lblAppName.Location = New-Object System.Drawing.Point(15, 60); $lblAppName.Size = New-Object System.Drawing.Size(80, 20); $lblAppName.Text = "App Name:"
$grpDetails.Controls.Add($lblAppName)
$txtAppName = New-Object System.Windows.Forms.TextBox
$txtAppName.Location = New-Object System.Drawing.Point(100, 60); $txtAppName.Size = New-Object System.Drawing.Size(260, 20)
$grpDetails.Controls.Add($txtAppName)

$lblPublisher = New-Object System.Windows.Forms.Label
$lblPublisher.Location = New-Object System.Drawing.Point(15, 90); $lblPublisher.Size = New-Object System.Drawing.Size(80, 20); $lblPublisher.Text = "Publisher:"
$grpDetails.Controls.Add($lblPublisher)
$txtPublisher = New-Object System.Windows.Forms.TextBox
$txtPublisher.Location = New-Object System.Drawing.Point(100, 90); $txtPublisher.Size = New-Object System.Drawing.Size(260, 20)
$grpDetails.Controls.Add($txtPublisher)

$lblDesc = New-Object System.Windows.Forms.Label
$lblDesc.Location = New-Object System.Drawing.Point(15, 120); $lblDesc.Size = New-Object System.Drawing.Size(80, 20); $lblDesc.Text = "Description:"
$grpDetails.Controls.Add($lblDesc)
$txtDesc = New-Object System.Windows.Forms.TextBox
$txtDesc.Location = New-Object System.Drawing.Point(100, 120); $txtDesc.Size = New-Object System.Drawing.Size(260, 60); $txtDesc.Multiline = $true
$grpDetails.Controls.Add($txtDesc)

$lblIcon = New-Object System.Windows.Forms.Label
$lblIcon.Location = New-Object System.Drawing.Point(15, 190); $lblIcon.Size = New-Object System.Drawing.Size(80, 20); $lblIcon.Text = "App Icon:"
$grpDetails.Controls.Add($lblIcon)
$txtIcon = New-Object System.Windows.Forms.TextBox
$txtIcon.Location = New-Object System.Drawing.Point(100, 190); $txtIcon.Size = New-Object System.Drawing.Size(180, 20)
$grpDetails.Controls.Add($txtIcon)
$btnBrowse = New-Object System.Windows.Forms.Button
$btnBrowse.Location = New-Object System.Drawing.Point(290, 188); $btnBrowse.Size = New-Object System.Drawing.Size(70, 24); $btnBrowse.Text = "Browse"
$grpDetails.Controls.Add($btnBrowse)

$lblInstall = New-Object System.Windows.Forms.Label
$lblInstall.Location = New-Object System.Drawing.Point(15, 230); $lblInstall.Size = New-Object System.Drawing.Size(80, 20); $lblInstall.Text = "Install Cmd:"
$grpDetails.Controls.Add($lblInstall)
$txtInstall = New-Object System.Windows.Forms.TextBox
$txtInstall.Location = New-Object System.Drawing.Point(100, 230); $txtInstall.Size = New-Object System.Drawing.Size(260, 40); $txtInstall.Multiline = $true
$grpDetails.Controls.Add($txtInstall)

$lblDetect = New-Object System.Windows.Forms.Label
$lblDetect.Location = New-Object System.Drawing.Point(15, 275); $lblDetect.Size = New-Object System.Drawing.Size(80, 20); $lblDetect.Text = "Detection:"
$grpDetails.Controls.Add($lblDetect)

$optWingetDetect = New-Object System.Windows.Forms.RadioButton
$optWingetDetect.Location = New-Object System.Drawing.Point(100, 275); $optWingetDetect.Size = New-Object System.Drawing.Size(260, 20)
$optWingetDetect.Text = "Winget Script (Default, Recommended)"
$optWingetDetect.Checked = $true
$grpDetails.Controls.Add($optWingetDetect)

$optManualDetect = New-Object System.Windows.Forms.RadioButton
$optManualDetect.Location = New-Object System.Drawing.Point(100, 295); $optManualDetect.Size = New-Object System.Drawing.Size(260, 20)
$optManualDetect.Text = "Manual (Registry/FileSystem)"
$grpDetails.Controls.Add($optManualDetect)

$txtDetect = New-Object System.Windows.Forms.TextBox
$txtDetect.Location = New-Object System.Drawing.Point(100, 315); $txtDetect.Size = New-Object System.Drawing.Size(260, 60); $txtDetect.Multiline = $true
$txtDetect.Text = "Registry|HKEY_LOCAL_MACHINE\..."
$txtDetect.Enabled = $false
$grpDetails.Controls.Add($txtDetect)

$lblDetectNote = New-Object System.Windows.Forms.Label
$lblDetectNote.Location = New-Object System.Drawing.Point(100, 375); $lblDetectNote.Size = New-Object System.Drawing.Size(260, 30)
$lblDetectNote.Text = "Format: Registry|HKEY\Path or File|C:\Path\file.exe"
$lblDetectNote.Font = New-Object System.Drawing.Font("Segoe UI", 7, [System.Drawing.FontStyle]::Italic)
$grpDetails.Controls.Add($lblDetectNote)

$btnSave = New-Object System.Windows.Forms.Button
$btnSave.Location = New-Object System.Drawing.Point(520, 500)
$btnSave.Size = New-Object System.Drawing.Size(250, 40)
$btnSave.Text = "Add App to Tracker configuration"
$btnSave.BackColor = [System.Drawing.Color]::LightGreen
$btnSave.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
$form.Controls.Add($btnSave)

$optManualDetect.add_CheckedChanged({
        if ($optManualDetect.Checked) {
            $txtDetect.Enabled = $true
        }
        else {
            $txtDetect.Enabled = $false
        }
    })

# Event Handlers
$btnSearch.add_Click({
        $query = $txtSearch.Text.Trim()
        if (-not $query) { return }
        $lstResults.Items.Clear()
        $lstResults.Items.Add("Searching...")
        $form.Refresh()
    
        # Run winget search and parse output
        try {
            $results = winget search $query --accept-source-agreements | Select-Object -Skip 2 | Where-Object { $_ -match "\S+" }
            $lstResults.Items.Clear()
        
            $found = $false
            foreach ($line in $results) {
                # Basic parse: winget output is poorly formatted columns, Name and Id are the first two.
                # Usually: Name    Id    Version    Match    Source
                if ($line -match "^(.+?)\s+([\w\.]+) \s+(.+?)$") {
                    $found = $true
                    $lstResults.Items.Add($line.Trim())
                }
            }
            if (-not $found) {
                $lstResults.Items.Add("No explicitly valid ID parseable matches found.")
                # Winget formatting is highly volatile. Add raw lines as fallback.
                foreach ($line in $results) { $lstResults.Items.Add($line) }
            }
        }
        catch {
            $lstResults.Items.Clear()
            $lstResults.Items.Add("Search failed. Ensure winget is installed.")
        }
    })

$lstResults.add_SelectedIndexChanged({
        if ($lstResults.SelectedItem -and $lstResults.SelectedItem -notmatch "^Searching") {
            # Parse Id from list element
            $line = $lstResults.SelectedItem.ToString()
            $parts = $line -split '\s{2,}'
            if ($parts.Count -ge 2) {
                $id = $parts[1]
                $name = $parts[0]
            
                $txtWingetId.Text = $id
                $txtAppName.Text = $name
                $txtPublisher.Text = ($name.Split(' ')[0]) # Estimate
            
                $txtInstall.Text = "winget install --id $id --exact --silent --accept-package-agreements --accept-source-agreements"
            }
        }
    })

$btnBrowse.add_Click({
        $dialog = New-Object System.Windows.Forms.OpenFileDialog
        $dialog.Filter = "Image Files (*.png, *.jpg, *.ico)|*.png;*.jpg;*.ico|All Files (*.*)|*.*"
        if ($dialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
            $txtIcon.Text = $dialog.FileName
        }
    })

$btnSave.add_Click({
        if (-not $txtWingetId.Text) {
            [System.Windows.Forms.MessageBox]::Show("Please select a valid application from the search results.", "Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error) | Out-Null
            return
        }
    
        $trackerPath = Join-Path $PSScriptRoot "config\tracked_apps.json"
        $apps = @()
        if (Test-Path $trackerPath) {
            $loaded = Get-Content $trackerPath -Raw | ConvertFrom-Json
            if ($loaded) { $apps = @($loaded) }
        }
    
        # Handle Icon Migration
        $iconSafePath = ""
        if ($txtIcon.Text -and (Test-Path $txtIcon.Text)) {
            $iconDir = Join-Path $PSScriptRoot "Icons"
            if (-not (Test-Path $iconDir)) { New-Item -ItemType Directory -Path $iconDir -Force | Out-Null }
            $ext = [System.IO.Path]::GetExtension($txtIcon.Text)
            $cleanName = $txtWingetId.Text -replace "[^a-zA-Z0-9.\-]", "_"
            $destIcon = Join-Path $iconDir "$cleanName$ext"
            Copy-Item -Path $txtIcon.Text -Destination $destIcon -Force
            $iconSafePath = "Icons\$cleanName$ext"
        }

        $detectionLogic = "WingetScript"
        if ($optManualDetect.Checked) {
            $detectionLogic = $txtDetect.Text
        }

        $newApp = [PSCustomObject]@{
            WingetId       = $txtWingetId.Text
            Name           = $txtAppName.Text
            Publisher      = $txtPublisher.Text
            Description    = $txtDesc.Text
            IconPath       = $iconSafePath
            InstallCmd     = $txtInstall.Text
            UninstallCmd   = "winget uninstall --id $($txtWingetId.Text) --exact --silent"
            DetectionLogic = $detectionLogic
        }

        $apps += $newApp
        $apps | ConvertTo-Json -Depth 5 | Set-Content $trackerPath

        [System.Windows.Forms.MessageBox]::Show("Successfully appended '$($newApp.Name)' to the Tracking Configuration!", "Success", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information) | Out-Null
    
        $txtSearch.Text = ""
        $lstResults.Items.Clear()
    })

$form.ShowDialog() | Out-Null
