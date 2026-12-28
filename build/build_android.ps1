<#
.SYNOPSIS
    Build & export automation script for PROJECT: LEGENDS AWAKENED (Android APK / AAB).
.EXAMPLE
    .\build\build_android.ps1 -GodotExe "C:\Godot\Godot_v4.8-stable_win64_console.exe" -Target Debug
    .\build\build_android.ps1 -GodotExe "C:\Godot\Godot_v4.8-stable_win64_console.exe" -Target Release -SkipTests:$false
#>
param(
    [Parameter(Mandatory = $false)]
    [string]$GodotExe = "godot",

    [Parameter(Mandatory = $false)]
    [ValidateSet("Debug", "Release")]
    [string]$Target = "Debug",

    [switch]$SkipTests
)

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$OutputDir = Join-Path $ProjectRoot "build\output\android"
New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null

Write-Host "=== PROJECT: LEGENDS AWAKENED | Android Build ($Target) ===" -ForegroundColor Cyan
Write-Host "Project Root : $ProjectRoot"
Write-Host "Godot Binary : $GodotExe"

# 1. Verify Godot binary
& $GodotExe --version
if ($LASTEXITCODE -ne 0) {
    throw "Godot binary failed to execute. Pass -GodotExe with the path to Godot 4.8 console executable."
}

# 2. Import project resources headlessly
Write-Host "[1/4] Importing project resources..." -ForegroundColor Yellow
& $GodotExe --headless --path $ProjectRoot --import
if ($LASTEXITCODE -ne 0) { throw "Godot resource import failed." }

# 3. Run automated verification test gate
if (-not $SkipTests) {
    Write-Host "[2/4] Running Godot automated test suite..." -ForegroundColor Yellow
    & $GodotExe --headless --path $ProjectRoot "res://tests/test_runner.tscn"
    if ($LASTEXITCODE -ne 0) { throw "Automated tests failed. Aborting Android export." }
} else {
    Write-Host "[2/4] Skipping tests (-SkipTests passed)." -ForegroundColor DarkYellow
}

# 4. Validate Android SDK / Java prerequisites
if (-not $env:ANDROID_HOME -and -not $env:ANDROID_SDK_ROOT) {
    Write-Warning "ANDROID_HOME / ANDROID_SDK_ROOT is not set in environment. Configure Android SDK in Godot Editor Settings -> Export -> Android."
}

# 5. Export APK or AAB
$PresetName = if ($Target -eq "Release") { "Android Release (AAB)" } else { "Android Debug (APK)" }
$ExportFlag = if ($Target -eq "Release") { "--export-release" } else { "--export-debug" }
$OutFile = if ($Target -eq "Release") {
    Join-Path $OutputDir "ProjectLegendsAwakened_release.aab"
} else {
    Join-Path $OutputDir "ProjectLegendsAwakened_debug.apk"
}

Write-Host "[3/4] Exporting preset '$PresetName' -> $OutFile ..." -ForegroundColor Yellow
& $GodotExe --headless --path $ProjectRoot $ExportFlag $PresetName $OutFile
if ($LASTEXITCODE -ne 0) {
    throw "Android export failed. Ensure Godot 4.8 export templates, Android Build Template, and keystore credentials (.godot/export_credentials.cfg) are installed."
}

Write-Host "[4/4] Android build succeeded: $OutFile" -ForegroundColor Green
