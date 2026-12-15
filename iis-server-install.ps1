# IIS research environment
# Installs IIS and classic ASP.NET components.
# Keeps Windows and .NET security updates intact.

$ErrorActionPreference = "Stop"

$SiteName = "Lab"
$SitePath = "C:\Lab\Lab"
$PoolName = "LabPool"
$WEB_PORT = 8080

Write-Host "Installing IIS components..."

Install-WindowsFeature `
    Web-Server, `
    Web-WebServer, `
    Web-Common-Http, `
    Web-Default-Doc, `
    Web-Static-Content, `
    Web-Http-Errors, `
    Web-Http-Logging, `
    Web-Request-Monitor, `
    Web-Filtering, `
    Web-Asp-Net45, `
    Web-Net-Ext45, `
    Web-ISAPI-Ext, `
    Web-ISAPI-Filter, `
    Web-Mgmt-Console `
    -IncludeManagementTools

Import-Module WebAdministration

Write-Host "Creating website directory..."

New-Item -ItemType Directory `
    -Path $SitePath -Force | Out-Null

Write-Host "Creating sample ASP.NET page..."

@'
<%@ Page Language="C#" %>
<!DOCTYPE html>
<html>
<head>
    <title>IIS Research Lab</title>
</head>
<body>
    <h1>IIS Research Environment</h1>
    <p>ASP.NET Framework is running.</p>
    <p>Server: <%= Server.MachineName %></p>
    <p>Time: <%= DateTime.UtcNow.ToString("o") %></p>
    <p>Framework: <%= Environment.Version %></p>
</body>
</html>
'@ | Set-Content "$SitePath\Default.aspx"

icacls $SitePath /grant `
    "IIS_IUSRS:(OI)(CI)(RX)"

Write-Host "Creating application pool..."

if (-not (Test-Path "IIS:\AppPools\$PoolName")) {
    New-WebAppPool -Name $PoolName
}

Set-ItemProperty "IIS:\AppPools\$PoolName" `
    -Name managedRuntimeVersion -Value "v4.0"

Set-ItemProperty "IIS:\AppPools\$PoolName" `
    -Name managedPipelineMode -Value "Integrated"

Write-Host "Creating IIS website..."

if (-not (Get-Website -Name $SiteName -ErrorAction SilentlyContinue)) {
    New-Website `
        -Name $SiteName `
        -PhysicalPath $SitePath `
        -ApplicationPool $PoolName `
        -Port $WEB_PORT `
        -IPAddress "*"
}

Start-Website -Name $SiteName

Write-Host "Configuring firewall for host-only lab..."

New-NetFirewallRule `
    -DisplayName "Lab HTTP $WEB_PORT" `
    -Direction Inbound `
    -Protocol TCP `
    -LocalPort $WEB_PORT `
    -RemoteAddress Any `
    -Action Allow `
    -ErrorAction SilentlyContinue

Write-Host "`nInstallation complete."
Write-Host "Website: http://all-interfaces:$WEB_PORT/"
Write-Host "Application Pool: $PoolName"
Write-Host "Site: $SiteName"

Get-Website -Name $SiteName
