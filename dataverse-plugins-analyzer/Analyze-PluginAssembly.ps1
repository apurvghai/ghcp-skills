<#
.SYNOPSIS
    Helper script to decompile a Dataverse plugin DLL for analysis.

.DESCRIPTION
    Uses ILSpy CLI to decompile a .NET assembly to C# source code
    that can then be analyzed by the Dataverse Plugin Analyzer skill.

.PARAMETER AssemblyPath
    Path to the .dll file to decompile.

.PARAMETER OutputPath
    Path where decompiled source will be written. Defaults to ./decompiled

.EXAMPLE
    .\Analyze-PluginAssembly.ps1 -AssemblyPath .\MyPlugin.dll
    .\Analyze-PluginAssembly.ps1 -AssemblyPath .\MyPlugin.dll -OutputPath .\src
#>

param(
    [Parameter(Mandatory=$true)]
    [string]$AssemblyPath,
    
    [Parameter(Mandatory=$false)]
    [string]$OutputPath = ".\decompiled"
)

$ErrorActionPreference = "Stop"

# Check if ILSpy CLI is installed
$ilspyInstalled = $null
try {
    $ilspyInstalled = Get-Command ilspycmd -ErrorAction SilentlyContinue
} catch {}

if (-not $ilspyInstalled) {
    Write-Host "ILSpy CLI not found. Installing..." -ForegroundColor Yellow
    dotnet tool install -g ilspycmd
    
    # Refresh PATH
    $env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")
}

# Verify assembly exists
if (-not (Test-Path $AssemblyPath)) {
    Write-Error "Assembly not found: $AssemblyPath"
    exit 1
}

# Create output directory
if (-not (Test-Path $OutputPath)) {
    New-Item -ItemType Directory -Path $OutputPath -Force | Out-Null
}

Write-Host "Decompiling $AssemblyPath to $OutputPath..." -ForegroundColor Cyan

# Decompile the assembly
ilspycmd $AssemblyPath -o $OutputPath -p

if ($LASTEXITCODE -eq 0) {
    Write-Host "`nDecompilation complete!" -ForegroundColor Green
    Write-Host "Decompiled source is at: $OutputPath" -ForegroundColor Green
    Write-Host "`nYou can now ask Copilot to analyze the plugin:" -ForegroundColor Cyan
    Write-Host "  > Analyze the Dataverse plugin code in $OutputPath for best practices" -ForegroundColor White
} else {
    Write-Error "Decompilation failed with exit code $LASTEXITCODE"
}
