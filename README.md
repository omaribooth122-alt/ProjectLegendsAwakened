# PROJECT: LEGENDS AWAKENED

**Original Tactical Anime Mobile RPG built in Godot 4.8 for Android & iOS.**

Set in the original sky-continent world of **Aethelgard**, players lead the **Dawnbreaker Order** across a complete beginning-to-end **20-Chapter Original Story Campaign (Acts I–VI to THE END)** (80 playable missions across 6 Story Acts, 57 original visual-novel story cutscenes culminating in **Chapter XX: The Eternal Meridian — True Ending**, 20 distinct Bosses culminating in **Aethelon, Architect of the Eternal Meridian**, 9 Story-Unlockable Vanguards assembling the full 12-hero roster through gameplay, and 60 claimable Chapter Star Milestone Chests), **10 Repeatable Resource/Awakening Trials & Endgame Boss Rush Challenges** (with Daily 1.5x Bonus Runs, Personal Turn Records, and 3★ Quick-Sweep), **Phase 21 Ultimate Endgame Citadel** (**30-Floor Astral Tower of Ascension** with 5 combat Mutators, 6 Milestone Chests, & Floor 30 **Malakor Ascended**, **4 Rotating 10-Turn Sovereign Rift Score-Attack Raids** with C→SSS Personal Best tiers, **Mythic Transcendence T1–T5** beyond 6★ with T1/T3/T5 combat perks, **3 Deterministic Mythic Astral Relics & Forge**, and **Squad Leader Aura & Elemental Synergy**), **Meridian Resonance Orb-Matching RPG Combat** (6×5 interactive touch/swipe energy-orb board with cascading chains, Special Resonance Cores [`LINE_H`/`LINE_V`, `NOVA_CORE`, `MERIDIAN_PRISM`], Boss 3-Phase Rift-Locked Hazards, free-action Vanguard Skills, **Meridian Ascension Transformation** Awakening Ultimates, and the shared **Team Link: Meridian Overdrive** team ability), paired with a **real-time Hybrid 3D + 2D Mobile Cinematic VFX Pipeline** (3D-lit `Sprite3D` 2D artwork projection, 3D plasma vortices & rotating rings, procedural 3D lightning arcs, GPU 3D particles, dynamic 3D lighting & HDR glow, multi-layer parallax backdrops, 2D shockwaves & speed-lines, kinetic cut-in banners, and scalable `LOW` / `MEDIUM` / `HIGH` mobile graphics quality), **12 original playable Vanguards** (4 SSR, 4 SR, 4 R), high-resolution `768×1080` framed 2D anime collector cards, Astral & Mythic Relics, **Elemental Awakening & Transcendence Materials** (5 Elemental Essences + Awakening Orbs + Meridian Cores + Astral Crowns + Mythic Relic Fragments), transparent 100% gameplay-earned recruitment with Soft/Hard/SR+ Pity & Featured Guarantee protection, Duplicate & Max-6★ Overflow conversion, multi-faceted Collection & Codex filtering, **8 Daily Missions (UTC daily reset + 25/50/75/100 Activity Chests), 15 Story Milestones, & 21 Permanent Achievements**, Deterministic Supply Shop, and atomic checksummed save persistence (`SAVE_VERSION = 4` with automatic v1/v2/v3→v4 migration).

---

## Project Structure

- `project.godot` — Godot 4.8 Mobile renderer (`1080×1920` portrait, `canvas_items` + `expand`, ETC2/ASTC VRAM compression, file logging, 11 production autoloads)
- `export_presets.cfg` & `build/config/` — 4 production presets (`v1.4.0` / build `140`: Android Debug APK, Android Release AAB, iOS Debug Xcode, iOS Release App Store) + Android Gradle/R8/ProGuard configs, iOS App Store `ExportOptions.plist`, Apple `PrivacyInfo.xcprivacy` manifest, and `verify_release_readiness.ps1` preflight gate
- `default_bus_layout.tres` — `Master`, `Music`, `SFX`, and `UI` 4-bus audio layout with background auto-mute & dynamic music ducking
- `scripts/core/` — `RpgTypes`, `GameEvents`, `DataRegistry`, `EndgameSystem` (Tower Mutators, Raid Tiers, Mythic Forge Recipes, Squad Leader Aura & Synergy), `SummonSystem`, `SaveManager` (atomic SHA-256 v4 + backup recovery), `CrashHandler` (unclean-shutdown sentinel + JSON diagnostics), `MemoryManager` (bounded LRU texture cache + background trim), `GameState`, `CloudSaveManager` (offline-first queue + conflict detection + Smart Merge), `PerformanceProfiler`, `PlatformManager` (FPS cap, render scale, battery saver, haptics, accessibility), `AudioManager`, `SceneRouter` (threaded async loading + edge swipe-back), `AppRoot`
- `scripts/resources/` — 9 typed `Resource` blueprints (`HeroData`, `SkillData`, `EnemyData`, `StageData`, `RelicData`, `QuestData`, `ShopItemData`, `BannerData`, `DialogueSequenceData`)
- `scripts/battle/` — `OrbBoard`, `OrbBoardView`, `OrbBattleEngine`, `BattleUnit`, `BattleEngine`, `BattleUnitCard`, `BattleScene`
- `scripts/vfx/` & `scenes/vfx/` — `CinematicStage3D` (SubViewport 3D camera/lights/HDR glow/`Sprite3D`/vortex/lightning/`GPUParticles3D` + `LOW`/`MEDIUM`/`HIGH` quality scaling), `CinematicDirector` (Meridian Ascension Transformation, Ultimate Attacks, 3-Vanguard Team Link Overdrive, Boss Phase Rift Storms, real-time screen impacts), `LayeredBackdrop` (multi-layer parallax battle backdrop + atmospheric shader)
- `scripts/ui/` — `SafeAreaContainer` (iOS/Android notch safety + adaptive tablet portrait column centering), `UiFactory`, `TopHud`, `BottomNav`, `LoadingOverlay` (branded threaded async loading screen with rotating tips), `PerfOverlay` (live FPS/RAM/VRAM/DrawCalls profiler HUD)
- `scripts/screens/` & `scenes/screens/` — Title, Home Hub (with Squad Leader/Synergy readout & Endgame Citadel link), Vanguards Collection & Codex (Search/Element/Rarity/Role/Ownership/Sort), Story Campaign, Astral Trials, **Endgame Citadel** (Astral Tower F1–F30 / Sovereign Rift Raids / Mythic Relic Forge & Transcendence), Transparent Recruitment Altar, Supply Shop, Dawnbreaker Quests
- `scripts/modals/` & `scenes/modals/` — Animated Recruitment Sequence (`RecruitmentModal`), Transparent Rates & Fair-Play Inspector (`RatesModal`), Vanguard Workshop, 6★→T5 Transcendence & Unowned Codex Preview (`HeroDetailModal`), Astral Relic Forge (`RelicPickerModal`), Visual-Novel Cutscenes (`DialogueModal`), Settings & Save Transfer (`SettingsModal`), Debug/Playtest Admin Console (`AdminModal`, debug-gated)
- `data/` — 355 serialized Godot `.tres` game data resources (12 Heroes, 69 Skills, 33 Enemies & 20 Bosses including Malakor Ascended & Final Boss Aethelon, 80 Campaign Stages across 20 Chapters, 10 Repeatable Trials & Boss Rush Challenges, 30 Astral Tower Floors, 4 Sovereign Rift Raids, 15 Relics including 3 Mythic Relics, 14 Shop Items, 44 Daily Missions/Milestones/Achievements, 3 Banners, 57 Original Story Dialogues)
- `assets/` — 12 high-resolution `768×1080` framed 2D anime collector cards, 12 `512×512` character portraits, 20 boss & 13 enemy illustrations, 8 `1080×1920` biome chapter backdrops (including Celestial Horizon & Eternal Meridian), element/relic (including Mythic)/currency (including Astral Crown & Mythic Fragment)/awakening essence icons, Android adaptive & iOS AppIcons, 8 custom `.gdshader` 3D & 2D VFX/accessibility shaders (`energy_vortex_3d`, `lightning_bolt_3d`, `shockwave_2d`, `layered_backdrop_2d`, `colorblind_filter`, `holo_sheen`, `hit_flash`, `aura_glow`), synthesized BGM/SFX `.wav` library, `legends_theme.tres`, and `manifest.json` (149 processed assets)
- `tools/` — `run_asset_pipeline.ps1`, `build_audio.ps1`, `build_game_data.gd`
- `build/` — `build_android.ps1`, `build_ios.sh`, `BUILD_AND_RELEASE.md`
- `tests/` — `test_runner.tscn` + `test_suite.gd` (full automated Godot 4.8 verification suite)

---

## Running & Testing Locally

```powershell
# 1. Regenerate audio & processed mobile art + high-res 2D anime cards (optional)
.\tools\build_audio.ps1
.\tools\run_asset_pipeline.ps1

# 2. Import project in Godot 4.8
& "path\to\Godot_v4.8-stable_win64_console.exe" --headless --path . --import

# 3. Run full automated test suite
& "path\to\Godot_v4.8-stable_win64_console.exe" --headless --path . res://tests/test_runner.tscn

# 4. Play interactively in portrait mobile preview window
& "path\to\Godot_v4.8-stable_win64.exe" --path .
```

See [build/BUILD_AND_RELEASE.md](build/BUILD_AND_RELEASE.md) for Android APK/AAB and iOS Xcode/App Store build steps.
