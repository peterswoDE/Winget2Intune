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
        Write-W2ILog "Certificate Auth is pending implementation in LaterStage. Please use Secret Auth Mode for now." "WARN"
        throw "Certificate Auth Mode not yet fully implemented. Please use Secret."
    }
    else {
        throw "Invalid AuthMode specified in config.json"
    }
}
Export-ModuleMember -Function Connect-W2IGraph
