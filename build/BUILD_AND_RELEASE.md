# Build & Mobile Release Guide — PROJECT: LEGENDS AWAKENED

## Engine & Rendering Target
- **Godot Version**: Godot 4.8 Stable (`Mobile` Vulkan/Metal renderer)
- **Base Portrait Resolution**: `1080 × 1920` (`canvas_items` stretch mode, `expand` aspect, portrait-locked)
- **Notch & Gesture Safety**: Dynamic `SafeAreaContainer` reading `DisplayServer.get_display_safe_area()` on iOS & Android edge-to-edge screens
- **VRAM Compression**: ETC2 / ASTC enabled (`rendering/textures/vram_compression/import_etc2_astc=true`)
- **Bundle / Package ID**: `com.dawnbreaker.legendsawakened`

---

## Prerequisites

### 1. Godot 4.8 Export Templates
1. Open Godot 4.8 Editor -> **Editor > Manage Export Templates...**
2. Download and install the official **4.8.stable** templates.

### 2. Android Setup (APK & Google Play AAB)
1. Install **JDK 17** and **Android SDK** (Platform 35, Build-Tools 35.0.0, NDK r26+ or r27, Command-line Tools).
2. Configure paths in **Editor > Editor Settings > Export > Android** (or set `ANDROID_HOME` and `JAVA_HOME`).
3. Install the Gradle Android Build Template via **Project > Install Android Build Template...**
4. Generate a release upload keystore (never commit to git):
   ```bash
   keytool -genkey -v -keystore release.keystore -alias legends_release -keyalg RSA -keysize 2048 -validity 10000
   ```
5. Enter keystore path and credentials in **Project > Export > Android Release (AAB)** (Godot stores credentials locally in `.godot/export_credentials.cfg`, which is git-ignored).
6. Run the automated build script (includes full headless test gate):
   ```powershell
   .\build\build_android.ps1 -GodotExe "path\to\Godot_v4.8-stable_win64_console.exe" -Target Debug
   .\build\build_android.ps1 -GodotExe "path\to\Godot_v4.8-stable_win64_console.exe" -Target Release
   ```

### 3. iOS Setup (Xcode Project & App Store IPA)
1. Requires **macOS** with **Xcode 16+** and an Apple Developer account.
2. In **Project > Export > iOS Debug / iOS Release**, set:
   - `application/app_store_team_id`
   - `application/provisioning_profile_uuid_debug` / `_release`
3. Export via CLI:
   ```bash
   ./build/build_ios.sh /Applications/Godot.app/Contents/MacOS/Godot debug
   ./build/build_ios.sh /Applications/Godot.app/Contents/MacOS/Godot release
   ```
4. For device testing or App Store distribution, open the exported `.xcodeproj` in Xcode, confirm Signing & Capabilities (`com.dawnbreaker.legendsawakened`, Portrait-only), archive, and upload via Xcode Organizer.

### 4. Cloud macOS iOS `.ipa` Build (No Mac Required — GitHub Actions)
This repository includes `.github/workflows/build_ios_ipa.yml` running on Apple Silicon `macos-15`:
1. Push the project folder to a GitHub repository.
2. Open the **Actions** tab → **Build iOS IPA (PROJECT LEGENDS AWAKENED)** → **Run workflow**.
3. Choose **`unsigned`** (default — zero paid Apple Developer account needed; downloads `ProjectLegendsAwakened_v1.4.0_unsigned.ipa` ready to sideload onto iPhone/iPad via **AltStore**, **SideStore**, or **Sideloadly**) OR choose **`signed`** after adding repository secrets `IOS_CERT_P12_BASE64`, `IOS_CERT_PASSWORD`, `IOS_PROVISIONING_PROFILE_BASE64`, and `IOS_TEAM_ID`.

---

## Release Configuration Artifacts (`build/config/`)
- `.github/workflows/build_ios_ipa.yml` — Automated cloud macOS-15 workflow that installs Godot 4.8 + iOS templates, runs the 679-check test suite, compiles the Xcode bundle, and outputs a downloadable `.ipa`
- `build/config/android_release.gradle.properties` — Gradle JVM tuning, Android 15+ 16 KB page-size alignment, R8 full-mode shrinking, SDK 24–35 targets
- `build/config/android_proguard_rules.pro` — Godot 4.8 mobile ProGuard/R8 keep rules
- `build/config/ios_export_options_release.plist` — `xcodebuild -exportArchive` App Store Connect release plist
- `build/config/ios_PrivacyInfo.xcprivacy` — Apple mandatory Privacy Manifest (zero tracking, Required Reason APIs declared)
- `build/config/release_manifest.json` — Machine-readable version/bundle/target specification (`v1.4.0` / build `140`)
- `build/verify_release_readiness.ps1` — Automated preflight gate validating configs, icons, SHA-256 asset hashes, toolchain status, and full Godot 4.8 test suite

## Asset Pipeline Regeneration
To rebuild all mobile-optimized textures, adaptive app icons, vector emblems, procedural audio tracks, and `assets/manifest.json`:
```powershell
.\tools\run_asset_pipeline.ps1
```
Then re-run Godot import and tests:
```powershell
& "path\to\Godot_v4.8-stable_win64_console.exe" --headless --path . --import
& "path\to\Godot_v4.8-stable_win64_console.exe" --headless --path . res://tests/test_runner.tscn
```
