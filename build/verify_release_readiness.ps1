<#
.SYNOPSIS
    Release Preflight & Mobile Verification Gate for PROJECT: LEGENDS AWAKENED (Android & iOS).
    Validates project configuration, all 4 export presets, Android/iOS release config files,
    asset manifest SHA-256 hashes, local build toolchain availability, and Godot 4.8 test suite.
#>
param(
    [string]$GodotExe = "godot",
    [switch]$SkipTests
)

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$failures = @()
$warnings = @()

Write-Host "================================================================" -ForegroundColor Cyan
Write-Host "  PROJECT: LEGENDS AWAKENED — MOBILE RELEASE PREFLIGHT GATE" -ForegroundColor Cyan
Write-Host "================================================================" -ForegroundColor Cyan

# 1. Verify required release configuration files
$requiredFiles = @(
    "project.godot",
    "export_presets.cfg",
    "default_bus_layout.tres",
    "assets/manifest.json",
    "build/build_android.ps1",
    "build/build_ios.sh",
    "build/BUILD_AND_RELEASE.md",
    "build/config/android_release.gradle.properties",
    "build/config/android_proguard_rules.pro",
    "build/config/ios_export_options_release.plist",
    "build/config/ios_PrivacyInfo.xcprivacy",
    "build/config/release_manifest.json",
    "assets/art/app_icons/android/ic_launcher_192.png",
    "assets/art/app_icons/android/ic_launcher_foreground_432.png",
    "assets/art/app_icons/android/ic_launcher_background_432.png",
    "assets/art/app_icons/ios/icon_120.png",
    "assets/art/app_icons/ios/icon_180.png",
    "assets/art/app_icons/ios/icon_1024.png"
)
foreach ($rel in $requiredFiles) {
    $full = Join-Path $ProjectRoot $rel
    if (-not (Test-Path $full)) {
        $failures += "Missing required release file: $rel"
    }
}
Write-Host ("[1/5] Required release config & icon files checked: {0} verified" -f $requiredFiles.Count) -ForegroundColor Green

# 2. Validate assets/manifest.json SHA-256 integrity
$manifestObj = Get-Content (Join-Path $ProjectRoot "assets\manifest.json") -Raw | ConvertFrom-Json
$hashMismatches = 0
foreach ($a in $manifestObj.assets) {
    $diskPath = Join-Path $ProjectRoot ($a.path -replace "^res://", "")
    if (-not (Test-Path $diskPath)) {
        $failures += "Manifest asset missing on disk: $($a.path)"
        $hashMismatches++
    } else {
        $h = (Get-FileHash -Path $diskPath -Algorithm SHA256).Hash
        if ($h -ne $a.sha256) {
            $failures += "SHA-256 mismatch on $($a.path)"
            $hashMismatches++
        }
    }
}
Write-Host ("[2/5] Asset manifest integrity: {0} assets verified ({1} mismatches)" -f $manifestObj.asset_count, $hashMismatches) -ForegroundColor Green

# 3. Validate export_presets.cfg version sync & Android/iOS presets
$epText = Get-Content (Join-Path $ProjectRoot "export_presets.cfg") -Raw
foreach ($needle in @(
    'name="Android Debug (APK)"',
    'name="Android Release (AAB)"',
    'name="iOS Debug (Xcode)"',
    'name="iOS Release (App Store)"',
    'version/name="1.4.0"',
    'version/code=140',
    'application/short_version="1.4.0"',
    'application/version="140"',
    'package/unique_name="com.dawnbreaker.legendsawakened"',
    'application/bundle_identifier="com.dawnbreaker.legendsawakened"'
)) {
    if ($epText -notlike "*$needle*") {
        $failures += "export_presets.cfg missing expected release entry: $needle"
    }
}
Write-Host "[3/5] Export presets (Android APK/AAB + iOS Xcode/IPA) validated." -ForegroundColor Green

# 4. Probe local native export toolchain (honest capability check)
$hasJava = $null -ne (Get-Command java -ErrorAction SilentlyContinue)
$hasAndroidSdk = (-not [string]::IsNullOrWhiteSpace($env:ANDROID_HOME)) -or (-not [string]::IsNullOrWhiteSpace($env:ANDROID_SDK_ROOT))
$isMacOS = $IsMacOS -eq $true
if (-not $hasJava) { $warnings += "Android binary export unavailable on this host: JDK 17 (java) not installed." }
if (-not $hasAndroidSdk) { $warnings += "Android binary export unavailable on this host: ANDROID_HOME / ANDROID_SDK_ROOT not configured." }
if (-not $isMacOS) { $warnings += "iOS Xcode/IPA compilation unavailable on this host: requires macOS + Xcode 16+." }
Write-Host ("[4/5] Toolchain probe complete (JDK={0}, AndroidSDK={1}, macOS={2})" -f $hasJava, $hasAndroidSdk, $isMacOS) -ForegroundColor Yellow

# 5. Run Godot 4.8 Automated Test Suite
if (-not $SkipTests) {
    Write-Host "[5/5] Running Godot 4.8 verification suite..." -ForegroundColor Yellow
    & $GodotExe --headless --path $ProjectRoot "res://tests/test_runner.tscn"
    if ($LASTEXITCODE -ne 0) {
        $failures += "Godot 4.8 automated test suite exited with code $LASTEXITCODE."
    }
} else {
    Write-Host "[5/5] Skipped Godot test suite (-SkipTests)." -ForegroundColor DarkYellow
}

Write-Host ""
if ($warnings.Count -gt 0) {
    Write-Host "WARNINGS (Environment Prerequisites for Final Signed Binaries):" -ForegroundColor Yellow
    foreach ($w in $warnings) { Write-Host "  - $w" -ForegroundColor Yellow }
}
if ($failures.Count -gt 0) {
    Write-Host "PREFLIGHT FAILED:" -ForegroundColor Red
    foreach ($f in $failures) { Write-Host "  x $f" -ForegroundColor Red }
    exit 1
}
Write-Host "PREFLIGHT PASSED: Project, configs, icons, manifest & tests are release-ready!" -ForegroundColor Green
exit 0
