<#
Install/uninstall script for CsvIntegrationService as a Windows Service.

Usage (run as Administrator):
.\install-service.ps1 -Action install -ServiceName CsvIntegrationService -ProjectPath . -PublishDir C:\Deploy\CsvIntegrationService -Runtime win-x64
.\install-service.ps1 -Action uninstall -ServiceName CsvIntegrationService -PublishDir C:\Deploy\CsvIntegrationService

The script publishes the project, creates the Windows service (start=auto) and starts it.
#>

param(
	[ValidateSet('install','uninstall')]
	[string]$Action = 'install',
	[string]$ServiceName = 'CsvIntegrationService',
	[string]$ProjectPath = '.',
	[string]$PublishDir = 'C:\Deploy\CsvIntegrationService',
	[string]$Runtime = 'win-x64'
)

function Assert-Administrator {
	$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
	if (-not $isAdmin) {
		Write-Error "This script must be run as Administrator. Right-click PowerShell and 'Run as administrator'."
		exit 1
	}
}

Assert-Administrator

$sc = Join-Path $env:SystemRoot 'System32\sc.exe'

if ($Action -eq 'install') {
	Write-Host "Publishing project to: $PublishDir"
	dotnet publish $ProjectPath -c Release -r $Runtime -o $PublishDir --self-contained false

	if (-not (Test-Path $PublishDir)) {
		Write-Error "Publish directory not found: $PublishDir"
		exit 1
	}

	$exe = Get-ChildItem -Path $PublishDir -Filter '*.exe' | Select-Object -First 1
	if (-not $exe) {
		Write-Error "No executable (.exe) found in publish folder: $PublishDir"
		exit 1
	}

	$exePath = $exe.FullName

	# If service exists, stop and delete it first
	$svc = Get-Service -Name $ServiceName -ErrorAction SilentlyContinue
	if ($svc) {
		Write-Host "Stopping existing service: $ServiceName"
		& $sc stop $ServiceName | Out-Null
		Start-Sleep -Seconds 2
		Write-Host "Deleting existing service: $ServiceName"
		& $sc delete $ServiceName | Out-Null
		Start-Sleep -Seconds 1
	}

	Write-Host "Creating service '$ServiceName' using: $exePath"
	& $sc create $ServiceName binPath= "`"$exePath`"" start= auto
	& $sc description $ServiceName "Csv integration worker service"

	Write-Host "Starting service: $ServiceName"
	& $sc start $ServiceName

	Write-Host "Installation completed. Use 'Get-Service -Name $ServiceName' to check status."
}
else {
	# uninstall
	$svc = Get-Service -Name $ServiceName -ErrorAction SilentlyContinue
	if (-not $svc) {
		Write-Host "Service '$ServiceName' not found. Nothing to uninstall."
		exit 0
	}

	Write-Host "Stopping service: $ServiceName"
	& $sc stop $ServiceName | Out-Null
	Start-Sleep -Seconds 2

	Write-Host "Deleting service: $ServiceName"
	& $sc delete $ServiceName | Out-Null

	Write-Host "Uninstallation completed."
}
