function Connect-W2IGraph {
    param(
        [Parameter(Mandatory = $true)]
        $Config
    )
    $auth = $Config.Authentication
    if ($auth.AuthMode -eq "Secret") {
        Write-W2ILog "Authenticating via Client Secret..." "INFO"
        $body = @{
            client_id     = $auth.ClientId
            client_secret = $auth.ClientSecret
            scope         = "https://graph.microsoft.com/.default"
            grant_type    = "client_credentials"
        }
        $url = "https://login.microsoftonline.com/$($auth.TenantId)/oauth2/v2.0/token"
        
        try {
            $response = Invoke-RestMethod -Method Post -Uri $url -ContentType "application/x-www-form-urlencoded" -Body $body
            Write-W2ILog "Successfully acquired Graph Access Token via Secret." "SUCCESS"
            return $response.access_token
        }
        catch {
            Write-W2ILog "Failed to authenticate with MS Graph via Secret: $_" "ERROR"
            throw $_
        }
    }
    elseif ($auth.AuthMode -eq "Certificate") {
        Write-W2ILog "Authenticating via Certificate (Thumbprint: $($auth.CertificateThumbprint))..." "INFO"
        try {
            Import-Module Microsoft.Graph.Authentication -ErrorAction Stop
            
            $msalPaths = Get-ChildItem -Path (Get-Module Microsoft.Graph.Authentication -ListAvailable | Select-Object -First 1).ModuleBase -Filter "Microsoft.Identity.Client.dll" -Recurse
            $msalPath = ($msalPaths | Select-Object -First 1).FullName
            if ($msalPath) { Add-Type -Path $msalPath -ErrorAction Ignore }
            
            $cert = Get-Item "Cert:\CurrentUser\My\$($auth.CertificateThumbprint)" -ErrorAction Stop
            
            $app = [Microsoft.Identity.Client.ConfidentialClientApplicationBuilder]::Create($auth.ClientId).WithTenantId($auth.TenantId).WithCertificate($cert).Build()
            [string[]]$scopes = @("https://graph.microsoft.com/.default")
            $result = $app.AcquireTokenForClient($scopes).ExecuteAsync().GetAwaiter().GetResult()
            
            Write-W2ILog "Successfully acquired Graph Access Token via Certificate." "SUCCESS"
            return $result.AccessToken
        }
        catch {
            Write-W2ILog "Failed to authenticate with MS Graph via Certificate: $_" "ERROR"
            throw $_
        }
    }
    else {
        throw "Invalid AuthMode specified in config.json"
    }
}
Export-ModuleMember -Function Connect-W2IGraph
