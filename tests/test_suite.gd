extends Node
## Comprehensive automated Godot 4.8 verification suite for PROJECT: LEGENDS AWAKENED.
## Verifies all 12 original Vanguards, 768x1080 2D anime cards, transparent probabilities,
## Soft/Hard/SR+ Pity, Featured 50/50 Guarantee, Duplicate & 6★ Overflow conversion,
## Save v1->v2 migration & persistence, Collection Filters, Recruitment & Rates Modals,
## Battle Engine, Navigation, and Android/iOS Export Presets.

var _passed: int = 0
var _failed: int = 0
var _failures: PackedStringArray = PackedStringArray()


func _ready() -> void:
	call_deferred("_run_all")


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		_failures.append(msg)
		push_error("[FAIL] " + msg)


func _section(title: String) -> void:
	print("\n--- [TEST] %s ---" % title)


func _run_all() -> void:
	print("============================================================")
	print("  PROJECT: LEGENDS AWAKENED — GODOT 4.8 VERIFICATION SUITE")
	print("============================================================")

	SaveManager.save_dir = "user://test_saves_pla"
	SaveManager.delete_save()
	GameState.auto_save_enabled = true

	_test_script_and_scene_compilation()
	_test_asset_pipeline_and_highres_cards()
	_test_data_registry_integrity()
	_test_elemental_and_stat_math()
	_test_save_system_v2_migration_and_backup_recovery()
	_test_stamina_regeneration_and_potions()
	_test_hero_progression_and_relic_forge()
	_test_transparent_probabilities_and_pity_protection()
	_test_duplicate_overflow_and_full_persistence()
	_test_shop_echoes_and_quest_systems()
	_test_orb_board_matching_specials_cascades_and_hazards()
	_test_orb_battle_engine_full_combat_and_boss_phases()
	await _test_3d_cinematic_vfx_shaders_and_mobile_quality()
	_test_12_chapter_campaign_daily_reset_achievements_and_challenges()
	_test_battle_engine_mechanics_and_simulation()
	await _test_collection_filters_recruitment_and_navigation()
	_test_mobile_build_export_presets()
	await _test_mobile_platform_touch_cloud_accessibility_crash_and_profiler()
	await _test_phase21_ultimate_endgame_expansion()

	SaveManager.delete_save()

	print("\n============================================================")
	print("  RESULTS: %d PASSED  |  %d FAILED" % [_passed, _failed])
	print("============================================================")
	if _failed > 0:
		for f in _failures:
			print("  ✗ " + f)
		get_tree().quit(1)
	else:
		print("  ALL SYSTEMS VERIFIED CLEANLY IN GODOT 4.8!")
		get_tree().quit(0)


func _test_script_and_scene_compilation() -> void:
	_section("0. All Scripts & Scenes Compile Cleanly")
	var script_paths := _collect_files("res://scripts", ".gd")
	_assert(script_paths.size() >= 28, "Discovered >= 28 project scripts (got %d)" % script_paths.size())
	for sp in script_paths:
		var loaded := ResourceLoader.load(sp)
		_assert(loaded != null, "Script compiles & loads cleanly: %s" % sp)

	var scene_paths := _collect_files("res://scenes", ".tscn")
	_assert(scene_paths.size() >= 17, "Discovered >= 17 project scenes (got %d)" % scene_paths.size())
	for sc in scene_paths:
		var packed := ResourceLoader.load(sc) as PackedScene
		_assert(packed != null, "Scene loads cleanly: %s" % sc)


func _collect_files(dir_path: String, ext: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return out
	dir.list_dir_begin()
	var name := dir.get_next()
	while not name.is_empty():
		var full := dir_path.path_join(name)
		if dir.current_is_dir():
			if not name.begins_with("."):
				out.append_array(_collect_files(full, ext))
		elif name.ends_with(ext):
			out.append(full)
		name = dir.get_next()
	dir.list_dir_end()
	return out


func _test_asset_pipeline_and_highres_cards() -> void:
	_section("1. Asset Pipeline, Manifest & 12 High-Res 2D Anime Collector Cards")
	var manifest_path := "res://assets/manifest.json"
	_assert(FileAccess.file_exists(manifest_path), "assets/manifest.json exists")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(manifest_path))
	_assert(typeof(parsed) == TYPE_DICTIONARY, "manifest.json parses as Dictionary")
	var assets_arr: Array = parsed.get("assets", [])
	_assert(assets_arr.size() >= 90, "Manifest indexes >= 90 processed assets (got %d)" % assets_arr.size())

	var missing_files := 0
	var checked_portraits := 0
	var checked_cards := 0
	var checked_backdrops := 0
	var checked_bosses := 0
	for entry in assets_arr:
		var p := str(entry.get("path", ""))
		if not FileAccess.file_exists(p):
			missing_files += 1
		if p.begins_with("res://assets/art/portraits/hero_") and p.ends_with(".png"):
			_assert(int(entry["width"]) == 512 and int(entry["height"]) == 512, "Hero portrait %s is 512x512" % p)
			checked_portraits += 1
		if p.begins_with("res://assets/art/cards/card_") and p.ends_with(".png"):
			_assert(int(entry["width"]) == 768 and int(entry["height"]) == 1080, "High-res 2D card %s is 768x1080" % p)
			checked_cards += 1
		if p.begins_with("res://assets/art/enemies/boss_") and p.ends_with(".png"):
			_assert(int(entry["width"]) == 512 and int(entry["height"]) == 512, "Boss portrait %s is 512x512" % p)
			checked_bosses += 1
		if p.begins_with("res://assets/art/backgrounds/bg_") and p.ends_with(".png"):
			_assert(int(entry["width"]) == 1080 and int(entry["height"]) == 1920, "Backdrop %s is 1080x1920" % p)
			checked_backdrops += 1
	_assert(missing_files == 0, "Zero missing files referenced in manifest.json")
	_assert(checked_portraits == 12, "All 12 Vanguard portraits processed at 512x512 (got %d)" % checked_portraits)
	_assert(checked_cards == 12, "All 12 High-Res 2D Anime Cards processed at 768x1080 (got %d)" % checked_cards)
	_assert(checked_bosses == 20, "All 20 Boss portraits (19 Chapter + Ascended Malakor) processed at 512x512 (got %d)" % checked_bosses)
	_assert(checked_backdrops == 8, "All 8 Biome Chapter backdrops (incl. Celestial Horizon & Eternal Meridian) processed at 1080x1920 (got %d)" % checked_backdrops)
	_assert(ResourceLoader.exists("res://assets/themes/legends_theme.tres"), "Custom mobile theme exists")


func _test_data_registry_integrity() -> void:
	_section("2. DataRegistry Custom .tres Resources (12-Chapter Campaign, 48 Stages, 10 Challenges, 36 Missions)")
	DataRegistry.reload_all()
	_assert(DataRegistry.hero_list.size() == 12, "12 Original Vanguards loaded (got %d)" % DataRegistry.hero_list.size())
	_assert(DataRegistry.skills.size() == 69, "69 Unique Skills loaded (got %d)" % DataRegistry.skills.size())
	_assert(DataRegistry.enemies.size() == 33, "33 Enemies & Bosses loaded (got %d)" % DataRegistry.enemies.size())
	_assert(DataRegistry.stage_list.size() == 80, "80 Story Campaign Missions (20 Chapters x 4) loaded (got %d)" % DataRegistry.stage_list.size())
	_assert(DataRegistry.trial_list.size() == 10, "10 Repeatable Trials & Boss Challenges loaded (got %d)" % DataRegistry.trial_list.size())
	_assert(DataRegistry.tower_list.size() == 30, "30 Astral Tower Floors loaded (got %d)" % DataRegistry.tower_list.size())
	_assert(DataRegistry.raid_list.size() == 4, "4 Sovereign Rift Raids loaded (got %d)" % DataRegistry.raid_list.size())
	_assert(DataRegistry.relic_list.size() == 15, "15 Astral & Mythic Relics loaded (got %d)" % DataRegistry.relic_list.size())
	_assert(DataRegistry.shop_item_list.size() == 14, "14 Shop Items loaded (got %d)" % DataRegistry.shop_item_list.size())
	_assert(DataRegistry.quest_list.size() == 44, "44 Daily Missions, Milestones & Achievements loaded (got %d)" % DataRegistry.quest_list.size())
	_assert(DataRegistry.banner_list.size() == 3, "3 Configurable Banners loaded (got %d)" % DataRegistry.banner_list.size())
	_assert(DataRegistry.dialogues.size() >= 52, ">= 52 Original Story Dialogues loaded (Ch.1-20 + True Ending, got %d)" % DataRegistry.dialogues.size())

	# Verify balanced 4 SSR / 4 SR / 4 R roster
	var counts := {RpgTypes.Rarity.SSR: 0, RpgTypes.Rarity.SR: 0, RpgTypes.Rarity.R: 0}
	for bp in DataRegistry.hero_list:
		counts[bp.rarity] = int(counts[bp.rarity]) + 1
		_assert(not bp.recruitment_quote.is_empty(), "Hero %s has original recruitment quote" % bp.id)
	_assert(counts[RpgTypes.Rarity.SSR] == 4 and counts[RpgTypes.Rarity.SR] == 4 and counts[RpgTypes.Rarity.R] == 4, "Balanced 4 SSR / 4 SR / 4 R original roster")

	var errs := DataRegistry.validate_integrity()
	for e in errs:
		push_error("DataRegistry error: " + e)
	_assert(errs.is_empty(), "DataRegistry.validate_integrity() reports 0 errors (got %d)" % errs.size())


func _test_elemental_and_stat_math() -> void:
	_section("3. Elemental Affinity & Stat Scaling Formulas")
	_assert(is_equal_approx(RpgTypes.get_element_multiplier(RpgTypes.Element.PYRO, RpgTypes.Element.VERDANT), 1.30), "Pyro > Verdant = 1.30x")
	_assert(is_equal_approx(RpgTypes.get_element_multiplier(RpgTypes.Element.VERDANT, RpgTypes.Element.AZURE), 1.30), "Verdant > Azure = 1.30x")
	_assert(is_equal_approx(RpgTypes.get_element_multiplier(RpgTypes.Element.AZURE, RpgTypes.Element.PYRO), 1.30), "Azure > Pyro = 1.30x")
	_assert(is_equal_approx(RpgTypes.get_element_multiplier(RpgTypes.Element.PYRO, RpgTypes.Element.AZURE), 0.80), "Pyro < Azure = 0.80x")
	_assert(is_equal_approx(RpgTypes.get_element_multiplier(RpgTypes.Element.SOLAR, RpgTypes.Element.UMBRA), 1.25), "Solar vs Umbra = 1.25x")
	_assert(is_equal_approx(RpgTypes.get_element_multiplier(RpgTypes.Element.UMBRA, RpgTypes.Element.SOLAR), 1.25), "Umbra vs Solar = 1.25x")

	var soraia := DataRegistry.get_hero("soraia_windcrest")
	var s1 := soraia.compute_base_stats(1, 2)
	var s20 := soraia.compute_base_stats(20, 2)
	var s20_5 := soraia.compute_base_stats(20, 5)
	_assert(int(s20["atk"]) > int(s1["atk"]), "Hero ATK grows with level")
	_assert(int(s20_5["atk"]) > int(s20["atk"]), "Hero ATK grows with star awakening")


func _test_save_system_v2_migration_and_backup_recovery() -> void:
	_section("4. Atomic Save v2, Legacy v1->v2 Migration, Backup Recovery & Transfer Code")
	GameState.initialize_new_game("CommanderTest", true)
	GameState.gold = 9876
	GameState.gems = 4321
	GameState.stage_stars["ch1_s1"] = 3
	_assert(GameState.save_now(), "First atomic save succeeds")
	GameState.gold = 11111
	_assert(GameState.save_now(), "Second atomic save updates primary & backup")

	var loaded := SaveManager.load_payload()
	_assert(SaveManager.last_load_source == "primary", "Loaded cleanly from primary")
	_assert(int(loaded.get("gold", 0)) == 11111, "Primary save gold matches 11111")

	# Deliberate corruption -> automatic recovery from rolling .bak
	var f := FileAccess.open(SaveManager.get_primary_path(), FileAccess.WRITE)
	f.store_string("{ \"corrupted\": true, \"checksum\": \"deadbeef\" }")
	f.close()
	var recovered := SaveManager.load_payload()
	_assert(SaveManager.last_load_source == "backup", "Corrupted primary automatically recovered from rolling .bak")
	_assert(int(recovered.get("gold", 0)) == 9876, "Recovered backup contains prior valid gold (9876)")

	# Verify v1 -> v2 schema migration preserves legacy banner_pity cleanly
	var v1_payload := {
		"commander_name": "LegacyCmdr",
		"commander_level": 4,
		"gold": 2500,
		"gems": 800,
		"banner_pity": {"banner_dawnbreaker": 6},
		"owned_heroes": {"kaelen_voss": {"id": "kaelen_voss", "level": 5, "stars": 3, "shards": 10}},
	}
	var v1_env := {
		"save_version": 1,
		"app_version": "1.0.0",
		"saved_at_unix": 1790000000,
		"checksum": SaveManager.compute_checksum(v1_payload),
		"payload": v1_payload,
	}
	var v1_code := Marshalls.utf8_to_base64(JSON.stringify(v1_env, "", true))
	var migrated := SaveManager.import_save_code(v1_code)
	_assert(not migrated.is_empty(), "Legacy v1 save code imported & migrated cleanly")
	_assert(int(migrated.get("banner_pity_states", {}).get("banner_dawnbreaker", {}).get("ssr_pity", 0)) == 6, "v1->v2 migration preserved banner_dawnbreaker SSR pity == 6")
	_assert(int(migrated.get("owned_heroes", {}).get("kaelen_voss", {}).get("copies_obtained", 0)) == 1, "v1->v2 migration backfilled copies_obtained == 1")

	# Transfer code export & tamper rejection
	var code := SaveManager.export_save_code(GameState.to_save_dict())
	var imported := SaveManager.import_save_code(code)
	_assert(str(imported.get("commander_name", "")) == "CommanderTest", "Export/Import transfer code round-trip succeeds")
	var tampered := SaveManager.import_save_code(code.substr(0, code.length() - 6) + "AAAAAA")
	_assert(tampered.is_empty(), "Tampered save transfer code rejected by SHA-256 check")


func _test_stamina_regeneration_and_potions() -> void:
	_section("5. Wall-Clock Stamina Regeneration & Potions")
	GameState.initialize_new_game("StaminaTester", true)
	var base_ts := 1800000000
	GameState.stamina = GameState.get_max_stamina()
	GameState.stamina_updated_unix = base_ts
	_assert(GameState.consume_stamina(20), "Consumed 20 stamina")
	GameState.stamina_updated_unix = base_ts
	var secs_left := GameState.refresh_stamina(base_ts + 920, false)
	_assert(GameState.stamina == GameState.get_max_stamina() - 17, "Regenerated +3 stamina after 920s")
	_assert(secs_left == 280, "Countdown reports 280s remaining")
	var before_pot := GameState.stamina
	_assert(GameState.use_stamina_potion(), "Used Stamina Potion")
	_assert(GameState.stamina == before_pot + 40, "Potion restored +40 stamina")


func _test_hero_progression_and_relic_forge() -> void:
	_section("6. Hero Level-Up, Skills, Awakening, Squad & Relic Forge")
	GameState.initialize_new_game("ProgressTester", true)
	var cp_before := GameState.get_hero_power("kaelen_voss")
	var lv_res := GameState.level_up_hero_with_tomes("kaelen_voss", 3)
	_assert(bool(lv_res["ok"]) and int(lv_res["levels_gained"]) >= 2, "Leveling Kaelen succeeded")
	_assert(GameState.get_hero_power("kaelen_voss") > cp_before, "Hero CP increased after level up")

	var sk_res := GameState.upgrade_hero_skill("kaelen_voss", 1)
	_assert(bool(sk_res["ok"]) and int(sk_res["new_level"]) == 2, "Skill upgraded to Lv.2")

	var new_rel := GameState.add_relic("relic_cinder_katana")
	var uid := str(new_rel["uid"])
	_assert(GameState.equip_relic("kaelen_voss", uid), "Equipped Epic Katana on Kaelen")
	var atk_pre := int(GameState.get_hero_stats("kaelen_voss")["atk"])
	var enh_res := GameState.enhance_relic(uid)
	_assert(bool(enh_res["ok"]) and int(enh_res["new_level"]) == 1, "Enhanced Katana to +1")
	_assert(int(GameState.get_hero_stats("kaelen_voss")["atk"]) > atk_pre, "Relic +1 increased ATK")

	_assert(GameState.equip_relic("seraphina_lin", uid), "Swapped Katana onto Seraphina")
	_assert(str(GameState.owned_heroes["kaelen_voss"]["equipped_relics"]["weapon"]) == "", "Relic cleanly unequipped from prior holder")

	GameState.owned_heroes["kaelen_voss"]["shards"] = 100
	GameState.gold += 5000
	var aw_res := GameState.awaken_hero("kaelen_voss")
	_assert(bool(aw_res["ok"]) and int(aw_res["new_stars"]) == 4, "Awakened Kaelen to 4★")


func _test_transparent_probabilities_and_pity_protection() -> void:
	_section("7. Transparent Summon Probabilities, Soft/Hard/SR+ Pity & Featured Guarantee")
	for banner in DataRegistry.banner_list:
		# Verify per-character odds sum strictly to 100.0% across all pity states!
		for test_case in [
			{"ssr": 0, "sr": 0, "fg": false, "name": "Base"},
			{"ssr": 6, "sr": 2, "fg": false, "name": "Soft Pity Pull 7"},
			{"ssr": 8, "sr": 4, "fg": false, "name": "SR+ Pity Pull 5"},
			{"ssr": 9, "sr": 0, "fg": false, "name": "Hard Pity Pull 10"},
			{"ssr": 9, "sr": 0, "fg": true, "name": "Hard Pity + Featured Guarantee"},
		]:
			var rows := SummonSystem.get_per_character_odds(banner, test_case["ssr"], test_case["sr"], test_case["fg"])
			var total_prob := 0.0
			for r in rows:
				total_prob += float(r["probability"])
			_assert(absf(total_prob - 1.0) < 0.0005, "Banner '%s' [%s] per-hero odds sum to 100%% (got %.4f%%)" % [banner.id, test_case["name"], total_prob * 100.0])

	# Verify Soft Pity escalation strictly increases SSR rate from Pull 7..10
	var b_dawn := DataRegistry.get_banner("banner_dawnbreaker")
	var r_base := SummonSystem.compute_live_rates(b_dawn, 0, 0)
	var r_p7 := SummonSystem.compute_live_rates(b_dawn, 6, 0)
	var r_p8 := SummonSystem.compute_live_rates(b_dawn, 7, 0)
	var r_p10 := SummonSystem.compute_live_rates(b_dawn, 9, 0)
	_assert(float(r_p7["ssr"]) > float(r_base["ssr"]) and bool(r_p7["soft_pity_active"]), "Soft Pity activates on Pull 7 (%0.1f%% > %0.1f%%)" % [float(r_p7["ssr"]) * 100.0, float(r_base["ssr"]) * 100.0])
	_assert(float(r_p8["ssr"]) > float(r_p7["ssr"]), "Soft Pity escalates further on Pull 8")
	_assert(is_equal_approx(float(r_p10["ssr"]), 1.0) and bool(r_p10["hard_pity_next"]), "Hard Pity reaches 100% SSR on Pull 10")

	# Verify SR+ Pity guarantees SR or SSR at pull 5 (R rate == 0%)
	var r_sr5 := SummonSystem.compute_live_rates(b_dawn, 4, 4)
	_assert(is_equal_approx(float(r_sr5["r"]), 0.0) and bool(r_sr5["sr_pity_next"]), "SR+ Pity eliminates R drops on Pull 5")

	# Verify Featured 50/50 Guarantee Protection mechanically
	var ps := {"ssr_pity": 9, "sr_pity": 0, "featured_guaranteed": true}
	var det_rng := RandomNumberGenerator.new()
	det_rng.seed = 777
	var feat_roll := SummonSystem.roll_single(b_dawn, ps, det_rng)
	_assert(int(feat_roll["rarity"]) == RpgTypes.Rarity.SSR, "Guaranteed pull yields SSR")
	_assert(b_dawn.featured_ssr_ids.has(str(feat_roll["hero_id"])), "Featured Guarantee guarantees Featured SSR (%s)" % str(feat_roll["hero_id"]))
	_assert(bool(feat_roll["used_featured_guarantee"]), "Result tags used_featured_guarantee=true")
	_assert(not bool(ps["featured_guaranteed"]), "Featured Guarantee resets after delivering Featured SSR")

	# Verify Ticket vs Earned Gem payment modes
	GameState.initialize_new_game("TicketTester", true)
	var tickets_start := GameState.get_item_count("summon_ticket")
	var gems_start := GameState.gems
	var t_res := GameState.perform_summon("banner_dawnbreaker", 1, det_rng, "auto")
	_assert(bool(t_res["ok"]) and str(t_res["paid_with"]) == "tickets", "Auto mode spends earned Resonance Ticket before Gems")
	_assert(GameState.get_item_count("summon_ticket") == tickets_start - 1 and GameState.gems == gems_start, "1 Ticket deducted, 0 Gems spent")

	var g_res := GameState.perform_summon("banner_dawnbreaker", 10, det_rng, "gems")
	_assert(bool(g_res["ok"]) and str(g_res["paid_with"]) == "gems", "10x Recruitment with earned Gems succeeded")
	_assert(GameState.gems == gems_start - 1600, "1,600 earned Gems deducted")
	var got_ssr := false
	for p in g_res["results"]:
		if int(p["rarity"]) == RpgTypes.Rarity.SSR:
			got_ssr = true
			break
	_assert(got_ssr, "10x Recruitment guarantees >= 1 SSR")


func _test_duplicate_overflow_and_full_persistence() -> void:
	_section("8. Duplicate Conversion, 6★ Overflow Protection & Earned Hero Persistence")
	GameState.initialize_new_game("DupPersistTester", true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 99901

	# Force a Featured SSR duplicate on Kaelen/Seraphina (both owned at 3★)
	GameState.set_banner_pity_state("banner_dawnbreaker", 9, 0, true)
	var shards_k_pre := int(GameState.owned_heroes["kaelen_voss"]["shards"])
	var shards_s_pre := int(GameState.owned_heroes["seraphina_lin"]["shards"])
	var dup_res := GameState.perform_summon("banner_dawnbreaker", 1, rng, "tickets")
	_assert(bool(dup_res["ok"]), "Forced duplicate SSR pull succeeded")
	var entry: Dictionary = dup_res["results"][0]
	var dup_id := str(entry["hero_id"])
	_assert(not bool(entry["is_new"]) and not bool(entry["is_overflow"]), "Owned 3★ SSR handled as normal duplicate")
	_assert(int(entry["shards"]) == 40 and int(entry["echoes"]) == 15, "SSR duplicate yielded +40 Shards and +15 Starlight Echoes")
	_assert(GameState.starlight_echoes == 15, "Starlight Echoes balance credited (+15)")
	_assert(int(GameState.owned_heroes[dup_id]["copies_obtained"]) == 2, "copies_obtained incremented to 2")
	var expected_shards := (shards_k_pre if dup_id == "kaelen_voss" else shards_s_pre) + 40
	_assert(int(GameState.owned_heroes[dup_id]["shards"]) == expected_shards, "Astral Shards credited to hero instance")

	# Force Max-6★ Overflow duplicate on BOTH Kaelen and Seraphina
	GameState.owned_heroes["kaelen_voss"]["stars"] = 6
	GameState.owned_heroes["seraphina_lin"]["stars"] = 6
	var orbs_pre := GameState.get_item_count("awakening_orb")
	var echoes_pre := GameState.starlight_echoes
	GameState.set_banner_pity_state("banner_dawnbreaker", 9, 0, true)
	var ov_res := GameState.perform_summon("banner_dawnbreaker", 1, rng, "tickets")
	var ov_entry: Dictionary = ov_res["results"][0]
	_assert(bool(ov_entry["is_overflow"]), "6★ SSR duplicate detected as Max-Awakened Overflow")
	_assert(int(ov_entry["shards"]) == 0 and int(ov_entry["echoes"]) == 40 and int(ov_entry["awakening_orbs"]) == 1, "6★ SSR Overflow yielded +40 Echoes & +1 Awakening Orb")
	_assert(GameState.starlight_echoes == echoes_pre + 40, "Overflow Starlight Echoes persisted")
	_assert(GameState.get_item_count("awakening_orb") == orbs_pre + 1, "Overflow Awakening Orb credited")

	# Perform a full 10x on Eclipse banner to earn NEW heroes & verify full disk persistence across reload
	GameState.gems = 3200
	GameState.set_banner_pity_state("banner_eclipse", 4, 2, true)
	var earn_res := GameState.perform_summon("banner_eclipse", 10, rng, "gems")
	_assert(bool(earn_res["ok"]), "10x Eclipse recruitment succeeded")
	var owned_snapshot := GameState.owned_heroes.keys()
	var echoes_snapshot := GameState.starlight_echoes
	var history_len := GameState.summon_history.size()
	var eclipse_pity_snapshot := GameState.get_banner_pity_state("banner_eclipse")

	# Wipe runtime state completely and reload from SaveManager disk file!
	GameState.owned_heroes.clear()
	GameState.starlight_echoes = 0
	GameState.banner_pity_states.clear()
	GameState.summon_history.clear()
	var reloaded := SaveManager.load_payload()
	_assert(not reloaded.is_empty(), "Reloaded persisted save cleanly from disk")
	GameState.apply_save_dict(reloaded)

	_assert(GameState.owned_heroes.size() == owned_snapshot.size(), "All %d earned Vanguards persisted accurately across reload" % owned_snapshot.size())
	for hid in owned_snapshot:
		_assert(GameState.is_hero_owned(str(hid)), "Persisted earned Vanguard '%s' restored after reload" % str(hid))
	_assert(GameState.starlight_echoes == echoes_snapshot, "Starlight Echoes (%d) persisted across reload" % echoes_snapshot)
	_assert(GameState.summon_history.size() == history_len, "Summon History (%d entries) persisted across reload" % history_len)
	_assert(GameState.get_banner_pity_state("banner_eclipse") == eclipse_pity_snapshot, "Banner pity protection state persisted across reload")


func _test_shop_echoes_and_quest_systems() -> void:
	_section("9. Deterministic Starlight Echo Exchange, Shop & Quests")
	GameState.initialize_new_game("ShopTester", true)
	GameState.starlight_echoes = 50
	var tickets_pre := GameState.get_item_count("summon_ticket")
	var echo_buy := GameState.buy_shop_item("shop_09_echo_tickets")
	_assert(bool(echo_buy["ok"]), "Exchanged 10 Starlight Echoes for 2 Resonance Tickets")
	_assert(GameState.starlight_echoes == 40 and GameState.get_item_count("summon_ticket") == tickets_pre + 2, "Echo balance and Tickets updated accurately")

	# Direct deterministic unlock of Vespera Nyx via Starlight Echoes (zero RNG!)
	_assert(not GameState.is_hero_owned("vespera_nyx"), "Vespera initially unowned")
	var vesp_buy := GameState.buy_shop_item("shop_10_echo_vespera")
	_assert(bool(vesp_buy["ok"]) and GameState.is_hero_owned("vespera_nyx"), "Deterministic Starlight Echo exchange unlocked Vespera Nyx directly")

	_assert(GameState.can_claim_quest("q_daily_05_shop"), "Shop quest claimable")
	var claim_res := GameState.claim_quest("q_daily_05_shop")
	_assert(bool(claim_res["ok"]), "Claimed shop quest reward cleanly")


func _test_orb_board_matching_specials_cascades_and_hazards() -> void:
	_section("10A. Energy-Orb Board: Matching, Special Cores, Cascades, Hazards & Deadlock Shuffle")
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026001
	var b := OrbBoard.new()
	b.initialize(rng, [OrbBoard.OrbColor.SOLAR, OrbBoard.OrbColor.AZURE])
	_assert(b.find_match_clusters().is_empty(), "Fresh 6x5 board has zero accidental initial matches")
	_assert(not b.find_valid_moves().is_empty(), "Fresh 6x5 board guarantees >= 1 valid move")

	# Helper to fill entire board with safe non-matching checkerboard
	var fill_safe := func(board_ref: OrbBoard) -> void:
		for r in range(OrbBoard.ROWS):
			for c in range(OrbBoard.COLS):
				board_ref.set_orb(Vector2i(c, r), (r * 2 + c) % 5, OrbBoard.SpecialKind.NONE, false)

	# 1. Invalid non-matching swap rejected without mutating board
	fill_safe.call(b)
	_assert(not b.can_swap(Vector2i(0, 0), Vector2i(1, 0)), "Non-matching adjacent swap rejected cleanly")
	var bad_res := b.execute_swap(Vector2i(0, 0), Vector2i(1, 0))
	_assert(not bool(bad_res["ok"]), "execute_swap returns ok=false on invalid move")

	# 2. Match-4 horizontal creates LINE_H special orb
	fill_safe.call(b)
	b.set_orb(Vector2i(0, 4), OrbBoard.OrbColor.SOLAR)
	b.set_orb(Vector2i(1, 4), OrbBoard.OrbColor.SOLAR)
	b.set_orb(Vector2i(2, 3), OrbBoard.OrbColor.SOLAR)
	b.set_orb(Vector2i(3, 4), OrbBoard.OrbColor.SOLAR)
	var m4 := b.execute_swap(Vector2i(2, 3), Vector2i(2, 4))
	_assert(bool(m4["ok"]) and int(m4["specials_created"]) >= 1, "Match-4 swap created Special Line Core")
	var spawned_line := false
	for sp in m4["cascade_steps"][0]["special_spawns"]:
		if int(sp["special"]) == OrbBoard.SpecialKind.LINE_H:
			spawned_line = true
	_assert(spawned_line, "Horizontal Match-4 spawned LINE_H Resonance Core")

	# 3. L-shape 5-orb intersection creates NOVA_CORE (3x3 blast)
	fill_safe.call(b)
	b.set_orb(Vector2i(2, 2), OrbBoard.OrbColor.PYRO)
	b.set_orb(Vector2i(3, 2), OrbBoard.OrbColor.PYRO)
	b.set_orb(Vector2i(4, 2), OrbBoard.OrbColor.PYRO)
	b.set_orb(Vector2i(2, 3), OrbBoard.OrbColor.PYRO)
	b.set_orb(Vector2i(2, 4), OrbBoard.OrbColor.PYRO)
	# Break at (2,2) and put Pyro at (1,2) so swapping (1,2)->(2,2) completes L-shape!
	b.set_orb(Vector2i(2, 2), OrbBoard.OrbColor.AZURE)
	b.set_orb(Vector2i(1, 2), OrbBoard.OrbColor.PYRO)
	var m_nova := b.execute_swap(Vector2i(1, 2), Vector2i(2, 2))
	var spawned_nova := false
	if bool(m_nova["ok"]):
		for sp in m_nova["cascade_steps"][0]["special_spawns"]:
			if int(sp["special"]) == OrbBoard.SpecialKind.NOVA_CORE:
				spawned_nova = true
	_assert(spawned_nova, "L-shape 5-orb intersection spawned NOVA_CORE")

	# 4. Match-5 straight line creates MERIDIAN_PRISM & Prism swap absorbs entire target color
	fill_safe.call(b)
	b.set_orb(Vector2i(0, 4), OrbBoard.OrbColor.AZURE)
	b.set_orb(Vector2i(1, 4), OrbBoard.OrbColor.AZURE)
	b.set_orb(Vector2i(2, 3), OrbBoard.OrbColor.AZURE)
	b.set_orb(Vector2i(3, 4), OrbBoard.OrbColor.AZURE)
	b.set_orb(Vector2i(4, 4), OrbBoard.OrbColor.AZURE)
	var m5 := b.execute_swap(Vector2i(2, 3), Vector2i(2, 4))
	var spawned_prism := false
	if bool(m5["ok"]):
		for sp in m5["cascade_steps"][0]["special_spawns"]:
			if int(sp["special"]) == OrbBoard.SpecialKind.MERIDIAN_PRISM:
				spawned_prism = true
	_assert(spawned_prism, "5-in-a-row match spawned MERIDIAN_PRISM")

	# Test Dual Prism Supernova clears entire 30-orb board!
	fill_safe.call(b)
	b.set_orb(Vector2i(2, 2), OrbBoard.OrbColor.SOLAR, OrbBoard.SpecialKind.MERIDIAN_PRISM)
	b.set_orb(Vector2i(3, 2), OrbBoard.OrbColor.UMBRA, OrbBoard.SpecialKind.MERIDIAN_PRISM)
	var dual := b.execute_swap(Vector2i(2, 2), Vector2i(3, 2))
	_assert(bool(dual["ok"]) and int(dual["cascade_steps"][0]["cleared_count"]) == 30, "Dual Meridian Prism swap clears all 30 board cells")

	# 5. Deterministic 2-Chain Cascade Reaction
	# Row 4: [Verdant, Verdant, Solar, Pyro, Solar], Row 3: [..., ..., Verdant, Solar, ...]
	# Swapping (3,3)<->(3,4) clears Solar (2,4)(3,4)(4,4) on Chain 1 -> Verdant at (2,3) falls to (2,4)
	# -> forms Verdant (0,4)(1,4)(2,4) on Chain 2 + Elemental Convergence!
	fill_safe.call(b)
	b.set_orb(Vector2i(0, 4), OrbBoard.OrbColor.VERDANT)
	b.set_orb(Vector2i(1, 4), OrbBoard.OrbColor.VERDANT)
	b.set_orb(Vector2i(2, 4), OrbBoard.OrbColor.SOLAR)
	b.set_orb(Vector2i(3, 4), OrbBoard.OrbColor.PYRO)
	b.set_orb(Vector2i(4, 4), OrbBoard.OrbColor.SOLAR)
	b.set_orb(Vector2i(2, 3), OrbBoard.OrbColor.VERDANT)
	b.set_orb(Vector2i(3, 3), OrbBoard.OrbColor.SOLAR)
	var casc := b.execute_swap(Vector2i(3, 3), Vector2i(3, 4))
	_assert(bool(casc["ok"]) and int(casc["total_chains"]) >= 2, "Gravity cascade triggered Chain x2+ (got x%d)" % int(casc.get("total_chains", 0)))
	_assert(bool(casc["elemental_convergence"]), "Matching Solar + Verdant triggered Elemental Convergence")

	# 6. Boss Rift-Locked Hazard cannot be swapped directly, but is purified by adjacent match!
	fill_safe.call(b)
	b.set_orb(Vector2i(0, 4), OrbBoard.OrbColor.SOLAR)
	b.set_orb(Vector2i(1, 4), OrbBoard.OrbColor.SOLAR)
	b.set_orb(Vector2i(2, 3), OrbBoard.OrbColor.SOLAR)
	b.set_orb(Vector2i(1, 3), OrbBoard.OrbColor.UMBRA, OrbBoard.SpecialKind.NONE, true) # Rift-Locked directly above match!
	_assert(not b.can_swap(Vector2i(1, 3), Vector2i(1, 4)), "Rift-Locked hazard orb cannot be swapped directly")
	var pur := b.execute_swap(Vector2i(2, 3), Vector2i(2, 4))
	_assert(bool(pur["ok"]) and int(pur["purified_hazards"]) == 1, "Adjacent match purified Rift-Locked Boss Hazard")
	_assert(b.count_rift_hazards() == 0, "Zero Rift Hazards remain after purification")

	# 7. Deadlock detection & automatic Meridian Realignment shuffle
	fill_safe.call(b)
	_assert(b.find_valid_moves().is_empty(), "Checkerboard layout confirmed deadlocked")
	var reshuf := b.ensure_playable_board()
	_assert(reshuf and not b.find_valid_moves().is_empty(), "Deadlocked board automatically reshuffled into playable state")


func _test_orb_battle_engine_full_combat_and_boss_phases() -> void:
	_section("10B. Orb-Matching RPG Combat: Attacks, Elements, Crits, Status, Team Link, Boss Phases & Victory/Defeat")
	GameState.initialize_new_game("OrbCombatTester", true)
	GameState._grant_hero_internal("ryohei_kurogane", 0)
	GameState._grant_hero_internal("bram_ironbastion", 0)
	GameState.set_squad(PackedStringArray(["kaelen_voss", "ryohei_kurogane", "seraphina_lin"]))
	GameState.add_item("exp_tome", 25)
	GameState.gold += 10000
	for hid in GameState.active_squad:
		GameState.level_up_hero_with_tomes(hid, 8)

	var rng := RandomNumberGenerator.new()
	rng.seed = 8080
	var st_boss := DataRegistry.get_stage("ch1_s4")
	var eng := OrbBattleEngine.new()
	_assert(eng.setup_encounter(st_boss, GameState.active_squad, rng), "OrbBattleEngine initialized Stage 1-4")
	eng._spawn_wave(1)
	var valkor := eng.enemy_units[0]
	var kaelen := eng.player_units[0]
	var ryohei := eng.player_units[1]
	var seraphina := eng.player_units[2]

	# 1. Elemental Advantage & Critical Hit Math
	var dmg_pyro_vs_verdant := eng._apply_damage_calculation(ryohei, _make_dummy_enemy(RpgTypes.Element.VERDANT), RpgTypes.Element.PYRO, 1.0, -1.0)
	var dmg_pyro_vs_azure := eng._apply_damage_calculation(ryohei, _make_dummy_enemy(RpgTypes.Element.AZURE), RpgTypes.Element.PYRO, 1.0, -1.0)
	_assert(int(dmg_pyro_vs_verdant["damage"]) > int(dmg_pyro_vs_azure["damage"]), "Pyro vs Verdant (1.30x) > Pyro vs Azure (0.80x)")

	var dummy_norm := _make_dummy_enemy(RpgTypes.Element.SOLAR)
	var dummy_crit := _make_dummy_enemy(RpgTypes.Element.SOLAR)
	var non_crit := eng._apply_damage_calculation(kaelen, dummy_norm, RpgTypes.Element.SOLAR, 1.0, -1.0)
	var forced_crit := eng._apply_damage_calculation(kaelen, dummy_crit, RpgTypes.Element.SOLAR, 1.0, 1.0)
	_assert(bool(forced_crit["is_crit"]) and int(forced_crit["damage"]) > int(float(non_crit["damage"]) * 1.40), "Critical Hit scales damage by Crit DMG multiplier")

	# 2. Aether Orb Healing + Solar Orb Vanguard Attack in execute_orb_move
	for r in range(OrbBoard.ROWS):
		for c in range(OrbBoard.COLS):
			eng.board.set_orb(Vector2i(c, r), (r * 2 + c) % 5, OrbBoard.SpecialKind.NONE, false)
	eng.board.set_orb(Vector2i(0, 4), OrbBoard.OrbColor.AETHER)
	eng.board.set_orb(Vector2i(1, 4), OrbBoard.OrbColor.AETHER)
	eng.board.set_orb(Vector2i(2, 3), OrbBoard.OrbColor.AETHER)
	kaelen.current_hp = int(kaelen.max_hp * 0.5)
	var hp_pre_aether := kaelen.current_hp
	var aether_turn := eng.execute_orb_move(Vector2i(2, 3), Vector2i(2, 4), valkor)
	_assert(bool(aether_turn["ok"]) and kaelen.current_hp > hp_pre_aether, "Aether Orb Match-3 healed injured Vanguard squad")
	_assert(eng.team_link_gauge > 25, "Orb match charged shared Team Link Gauge")

	# 3. Free-Action Vanguard Skills, Meridian Ascension Transformation (+20% ATK / +15% CRIT / 3 Orbs), & Status Effects
	var sk_res := eng.execute_vanguard_skill(kaelen, kaelen.active_skill, valkor)
	_assert(bool(sk_res["ok"]) and valkor.has_status(RpgTypes.StatusEffectType.ARMOR_BREAK), "Kaelen Meridian Breaker applied Armor Break (DEF-) without ending turn")
	var atk_before_tf := kaelen.get_effective_atk()
	var crit_before_tf := kaelen.get_effective_crit_rate()
	_assert(not kaelen.is_awakened_form, "Vanguard starts battle in base form before first Awakening Ultimate")
	kaelen.energy = 100
	var ult_res := eng.execute_vanguard_skill(kaelen, kaelen.ultimate_skill, valkor)
	_assert(bool(ult_res["ok"]) and kaelen.energy == 0 and bool(ult_res.get("transformed_now", false)), "First Awakening Ultimate triggered Meridian Ascension Transformation")
	_assert(kaelen.is_awakened_form and ult_res.get("converted_orbs", []).size() == 3, "First Awakening Transformation set is_awakened_form and converted 3 board orbs to Solar")
	_assert(kaelen.get_effective_atk() >= int(float(atk_before_tf) * 1.19), "Meridian Ascension Form permanently increased ATK by +20%% (%d -> %d)" % [atk_before_tf, kaelen.get_effective_atk()])
	_assert(absf(kaelen.get_effective_crit_rate() - (crit_before_tf + 0.15)) < 0.002, "Meridian Ascension Form permanently increased Crit Rate by +15%%")
	kaelen.energy = 100
	var ult_res2 := eng.execute_vanguard_skill(kaelen, kaelen.ultimate_skill, valkor)
	_assert(bool(ult_res2["ok"]) and not bool(ult_res2.get("transformed_now", false)) and ult_res2.get("converted_orbs", []).size() == 2, "Subsequent Awakening Ultimate does not re-transform and converts 2 board orbs")

	# 4. Boss 3-Phase Transitions (Phase 1 -> Phase 2 @ <=65% HP -> Phase 3 @ <=35% HP) with Rift Hazards!
	valkor.boss_phase = 1
	valkor.current_hp = int(valkor.max_hp * 0.60)
	var p2 := eng._check_boss_phase_transition(valkor)
	_assert(valkor.boss_phase == 2 and not p2.is_empty() and eng.board.count_rift_hazards() >= 2, "Boss <=65% HP triggered Phase 2 Resonance Surge & spawned 2 Rift Hazards")
	valkor.current_hp = int(valkor.max_hp * 0.30)
	var p3 := eng._check_boss_phase_transition(valkor)
	_assert(valkor.boss_phase == 3 and not p3.is_empty() and valkor.max_countdown == 2, "Boss <=35% HP triggered Phase 3 Eclipse Overdrive & accelerated countdown")

	# 5. Team Ability: MERIDIAN OVERDRIVE clears ALL Rift Hazards, buffs squad ATK+, damages all foes!
	eng.team_link_gauge = OrbBattleEngine.TEAM_LINK_MAX
	_assert(eng.can_trigger_team_overdrive(), "Meridian Overdrive unlocked at 100% Team Link")
	var hp_boss_pre_od := valkor.current_hp
	var od_res := eng.execute_team_overdrive()
	_assert(bool(od_res["ok"]) and eng.team_link_gauge == 0, "Meridian Overdrive executed and consumed Link Gauge")
	_assert(eng.board.count_rift_hazards() == 0, "Meridian Overdrive purified all Boss Rift Hazards")
	_assert(kaelen.has_status(RpgTypes.StatusEffectType.ATK_UP), "Meridian Overdrive granted squad ATK+")
	_assert(valkor.current_hp < hp_boss_pre_od, "Meridian Overdrive dealt synchronized combo damage to Boss")

	# 6. Full End-to-End Auto-Battle Simulation of Stage 1-1 to Victory & Rewards
	var st1 := DataRegistry.get_stage("ch1_s1")
	var sim := OrbBattleEngine.new()
	_assert(sim.setup_encounter(st1, GameState.active_squad, rng), "Stage 1-1 OrbBattleEngine initialized")
	var safety := 0
	var saw_wave2 := false
	while not sim.is_finished and safety < 80:
		safety += 1
		var plan := sim.choose_auto_action(null)
		var out: Dictionary = {}
		match str(plan.get("action", "")):
			"overdrive":
				out = sim.execute_team_overdrive()
			"skill":
				out = sim.execute_vanguard_skill(plan["unit"], plan["skill"], null)
			"orb_swap":
				var mv: Dictionary = plan.get("move", {})
				out = sim.execute_orb_move(mv["a"], mv["b"], null)
		if bool(out.get("wave_advanced", false)):
			saw_wave2 = true
	_assert(sim.is_finished and sim.player_won and saw_wave2, "Full multi-wave Orb-Matching battle ended in Victory (turns: %d, max chain: x%d)" % [sim.player_turns_taken, sim.max_chain_achieved])
	var stars := sim.evaluate_stars()
	_assert(stars >= 2, "Earned >= 2★ on orb-matching Stage 1-1 (got %d★)" % stars)
	var vic := GameState.record_stage_victory(st1, stars, sim.enemies_defeated_count, rng)
	_assert(bool(vic["first_clear"]) and GameState.is_stage_unlocked("ch1_s2"), "Victory rewards credited & Stage 1-2 unlocked")

	# 7. Defeat Logic Verification
	var def_eng := OrbBattleEngine.new()
	def_eng.setup_encounter(st1, GameState.active_squad, rng)
	for p in def_eng.player_units:
		p.current_hp = 0
	var def_chk := def_eng._check_wave_or_end()
	_assert(bool(def_chk["battle_over"]) and def_eng.is_finished and not def_eng.player_won and def_eng.evaluate_stars() == 0, "Defeat logic triggers cleanly with 0★ when all Vanguards fall")


func _test_3d_cinematic_vfx_shaders_and_mobile_quality() -> void:
	_section("10C. 3D/2D Cinematic VFX, Shaders, Transformations & Scalable Mobile Quality")
	# 1. Verify all 4 new 3D & 2D cinematic shaders exist and load cleanly
	var vfx_shaders := [
		"res://assets/shaders/energy_vortex_3d.gdshader",
		"res://assets/shaders/lightning_bolt_3d.gdshader",
		"res://assets/shaders/shockwave_2d.gdshader",
		"res://assets/shaders/layered_backdrop_2d.gdshader",
	]
	for sh_path in vfx_shaders:
		_assert(ResourceLoader.exists(sh_path), "Cinematic shader exists: %s" % sh_path)
		var sh := ResourceLoader.load(sh_path) as Shader
		_assert(sh != null and not sh.code.is_empty(), "Cinematic shader loaded cleanly: %s" % sh_path)

	# 2. Instantiate LayeredBackdrop + CinematicDirector & test scalable mobile quality tiers
	var host := Control.new()
	host.size = Vector2(1080, 1920)
	get_tree().root.add_child(host)

	var backdrop := LayeredBackdrop.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(backdrop)

	var dir_packed := ResourceLoader.load("res://scenes/vfx/cinematic_director.tscn") as PackedScene
	_assert(dir_packed != null, "cinematic_director.tscn packed scene loaded")
	var director := dir_packed.instantiate() as CinematicDirector
	host.add_child(director)
	director.bind_backdrop(backdrop)
	await get_tree().process_frame

	_assert(director.stage_3d != null and director.stage_3d.get_hero_sprite_3d() != null, "CinematicStage3D initialized SubViewport, Camera3D, Sprite3D, Lights, Lightning & GPUParticles3D")
	backdrop.set_backdrop_texture("res://assets/art/backdrops/bg_dawn_meridian.png", UiFactory.COL_GOLD)

	# Test LOW / MEDIUM / HIGH mobile quality tiers
	GameState.update_setting("graphics_quality", "low")
	await get_tree().process_frame
	_assert(director.stage_3d.current_quality == CinematicStage3D.QualityTier.LOW and director.stage_3d.stretch_shrink == 2, "LOW mobile quality applies 2x SubViewport stretch_shrink")
	_assert(not director.stage_3d.get_aura_light().visible, "LOW mobile quality disables dynamic OmniLight3D")

	GameState.update_setting("graphics_quality", "high")
	await get_tree().process_frame
	_assert(director.stage_3d.current_quality == CinematicStage3D.QualityTier.HIGH and director.stage_3d.stretch_shrink == 1, "HIGH mobile quality runs full-res SubViewport")
	_assert(director.stage_3d.get_aura_light().visible, "HIGH mobile quality enables dynamic OmniLight3D + HDR Glow")

	# Verify graphics_quality persists cleanly across SaveManager save & reload
	_assert(GameState.save_now(), "Saved game with graphics_quality='high'")
	GameState.settings["graphics_quality"] = "low"
	var reloaded: Dictionary = SaveManager.load_payload()
	GameState.apply_save_dict(reloaded)
	_assert(str(GameState.settings.get("graphics_quality", "")) == "high", "graphics_quality persisted cleanly across SaveManager reload")
	GameState.update_setting("graphics_quality", "medium")
	await get_tree().process_frame
	_assert(director.stage_3d.current_quality == CinematicStage3D.QualityTier.MEDIUM, "MEDIUM mobile quality restored via GameEvents.settings_changed")

	# 3. Execute ALL 5 real animated VFX sequences cleanly in-tree (accelerated via speed_scale=12.0)
	director.play_screen_impact(UiFactory.COL_GOLD, 0.85, 0.45, true)
	await get_tree().process_frame

	var kaelen_bp: HeroData = DataRegistry.get_hero("kaelen_voss")
	await director.play_transformation_sequence(kaelen_bp, "+20% ATK • +15% CRIT • TEST", 12.0)
	_assert(not director.is_playing and not director.stage_3d.get_hero_stage_root().visible, "3-stage Meridian Ascension Transformation sequence ran & cleaned up cleanly")

	var eng := OrbBattleEngine.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	eng.setup_encounter(DataRegistry.get_stage("ch1_s4"), GameState.active_squad, rng)
	eng._spawn_wave(1)
	var u_kaelen := eng.player_units[0]
	var u_valkor := eng.enemy_units[0]

	await director.play_ultimate_sequence(u_kaelen, u_kaelen.ultimate_skill, 12.0)
	_assert(not director.is_playing, "Animated 3D+2D Ultimate Attack sequence ran & cleaned up cleanly")

	await director.play_team_overdrive_sequence(eng.player_units, 12.0)
	_assert(not director.is_playing, "Animated 3-Vanguard Team Link Overdrive sequence ran & cleaned up cleanly")

	await director.play_boss_phase_sequence(u_valkor, 2, "PHASE 2: RESONANCE SURGE!", 12.0)
	_assert(not director.is_playing, "Animated Boss Phase Rift Storm sequence ran & cleaned up cleanly")

	host.queue_free()
	await get_tree().process_frame


func _test_12_chapter_campaign_daily_reset_achievements_and_challenges() -> void:
	_section("10D. Complete 12-Chapter Story Campaign, Story Unlocks, Awakening Materials, Daily Reset, Achievements & Repeatable Challenges")
	GameState.initialize_new_game("CampaignHero", true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1212

	# 1. Verify all 12 chapters have 4 stages each (48 total) & every single stage + 10 trials/challenges boot in OrbBattleEngine!
	for ch in range(1, DataRegistry.TOTAL_CHAPTERS + 1):
		var ch_stages := DataRegistry.get_stages_by_chapter(ch)
		_assert(ch_stages.size() == 4, "Chapter %d has 4 playable missions" % ch)
		_assert(not ch_stages[0].pre_dialogue_id.is_empty(), "Chapter %d opens with original story dialogue" % ch)
		_assert(not ch_stages[3].pre_dialogue_id.is_empty(), "Chapter %d Boss stage has original climax dialogue" % ch)

	var all_playable: Array[StageData] = []
	all_playable.append_array(DataRegistry.stage_list)
	all_playable.append_array(DataRegistry.trial_list)
	var all_spawn_ok := true
	for st in all_playable:
		var eng := OrbBattleEngine.new()
		if not eng.setup_encounter(st, GameState.active_squad, rng):
			all_spawn_ok = false
			break
		for w_idx in range(st.waves.size()):
			eng._spawn_wave(w_idx)
			if eng.enemy_units.is_empty():
				all_spawn_ok = false
				break
	_assert(all_spawn_ok, "All 90 missions (80 Campaign across 20 Chapters + 10 Trials/Challenges) instantiate cleanly with valid multi-wave enemies & bosses")

	# 2. Beginning-to-End 20-Chapter Grand Finale Campaign Progression (1-1 -> 20-4 THE END!)
	_assert(GameState.owned_heroes.size() == 3, "Fresh campaign starts with 3 starter Vanguards")
	_assert(not GameState.is_chapter_unlocked(2), "Chapter 2 locked before clearing Chapter 1")
	_assert(not GameState.is_chapter_unlocked(13), "Act V Chapter 13 locked before clearing Chapter 12")
	var story_unlock_count := 0
	var final_ch20_res: Dictionary = {}
	for st in DataRegistry.stage_list:
		_assert(GameState.is_stage_unlocked(st.id), "Stage %s unlocked in sequential progression" % st.code)
		var metrics := {"turns_taken": 6, "max_chain": 4, "hazards_purified": 1, "transformations": 1, "overdrives": 1}
		var res := GameState.record_stage_victory(st, 3, 4, rng, metrics)
		if not str(res.get("unlocked_hero_id", "")).is_empty():
			story_unlock_count += 1
		if st.id == "ch20_s4":
			final_ch20_res = res
	_assert(story_unlock_count == 9, "Clearing Chapters 1-20 unlocked all 9 Story Vanguards naturally (got %d)" % story_unlock_count)
	_assert(GameState.owned_heroes.size() == 12, "Full 12/12 Original Vanguard Roster assembled through Story Campaign!")
	_assert(GameState.get_total_campaign_stars() == 240, "Earned full 240/240 Campaign Stars across all 20 chapters (got %d)" % GameState.get_total_campaign_stars())
	_assert(GameState.get_chapter_bosses_cleared_count() == 20, "All 20 Chapter Bosses (through Aethelon!) recorded as defeated")
	_assert(not final_ch20_res.is_empty() and int(final_ch20_res.get("gems", 0)) == 2000, "Chapter 20 Finale Boss 20-4 awarded +2,000 First-Clear Gems & True Ending spoils")
	_assert(DataRegistry.get_dialogue("dlg_ch20_true_ending") != null, "Chapter 20 True Ending Visual-Novel Cutscene loaded cleanly")
	_assert(GameState.get_item_count("meridian_core") >= 20 and GameState.get_item_count("astral_crown") >= 20, "Acts V-VI Chapters 13-20 granted Meridian Cores & Astral Crowns")
	_assert(GameState.get_item_count("essence_solar") > 10 and GameState.get_item_count("essence_umbra") > 10, "Earned Elemental Awakening Essences across chapters")

	# 3. Claim Chapter Star Milestone Chests (including Ch.20 12★ Finale Chest with Crowns & Mythic Fragments!)
	var ch1_c4 := GameState.claim_chapter_chest(1, 4)
	var ch12_c12 := GameState.claim_chapter_chest(12, 12)
	var ch20_c12 := GameState.claim_chapter_chest(20, 12)
	_assert(bool(ch1_c4.get("ok", false)) and bool(ch12_c12.get("ok", false)) and bool(ch20_c12.get("ok", false)), "Chapter Star Milestone Chests (Ch.1, Ch.12 & Ch.20 12★) claim cleanly")
	_assert(int(ch20_c12.get("astral_crowns", 0)) == 4 and int(ch20_c12.get("mythic_fragments", 0)) == 14, "Chapter 20 12★ Chest awarded 4 Astral Crowns & 14 Mythic Fragments")
	_assert(not GameState.can_claim_chapter_chest(20, 12), "Already-claimed Chapter 20 Chest cannot be double-claimed")

	# 4. Elemental Awakening Essence + Meridian Core 5★ -> 6★ Legend Ascension!
	GameState.owned_heroes["kaelen_voss"]["stars"] = 5
	GameState.owned_heroes["kaelen_voss"]["shards"] = 200
	GameState.add_item("awakening_orb", 10)
	GameState.add_item("essence_solar", 20)
	GameState.add_item("meridian_core", 2)
	GameState.gold += 20000
	var cores_before := GameState.get_item_count("meridian_core")
	var ess_before := GameState.get_item_count("essence_solar")
	var awk6 := GameState.awaken_hero("kaelen_voss")
	_assert(bool(awk6.get("ok", false)) and int(awk6["new_stars"]) == 6, "6★ Legend Awakening succeeded with Solar Essence + Meridian Core")
	_assert(GameState.get_item_count("meridian_core") == cores_before - 1 and GameState.get_item_count("essence_solar") == ess_before - 10, "6★ Awakening consumed 1 Meridian Core & 10 Solar Essence")

	# 5. Repeatable Boss Rush Challenges (Daily 1.5x Bonus + Personal Best Turn Record + 3★ Quick-Sweep)
	var ch_boss := DataRegistry.get_stage("challenge_01_spire_rematch")
	_assert(ch_boss != null and ch_boss.is_challenge and GameState.get_challenge_remaining_bonus_runs(ch_boss.id) == 2, "Challenge C-1 starts with 2 Daily 1.5x Bonus Runs")
	var r_ch1 := GameState.record_stage_victory(ch_boss, 3, 4, rng, {"turns_taken": 9})
	_assert(bool(r_ch1["daily_bonus"]) and int(r_ch1["gold"]) == int(round(float(ch_boss.reward_gold) * 1.5)), "Challenge Run 1 granted Daily 1.5x Bonus Drops")
	_assert(GameState.get_challenge_best_turns(ch_boss.id) == 9, "Challenge Personal Best Turn Record saved (9 turns)")
	GameState.record_stage_victory(ch_boss, 3, 4, rng, {"turns_taken": 7})
	_assert(GameState.get_challenge_best_turns(ch_boss.id) == 7 and GameState.get_challenge_remaining_bonus_runs(ch_boss.id) == 0, "Faster clear updated Best Turn Record (7) & exhausted 2/2 Daily Bonus Runs")
	GameState.stamina = 100
	var sw_ok := GameState.sweep_stage("ch1_s1", 2, rng)
	_assert(bool(sw_ok.get("ok", false)) and int(sw_ok["runs"]) == 2, "3★ Quick-Sweep ran 2x cleanly and awarded repeatable materials")

	# 6. Daily Missions Activity Points, Daily Chests (25/50/75/100) & UTC Calendar-Day Reset + Permanent Achievements!
	var d_claim1 := GameState.claim_quest("q_daily_01_stage")
	var d_claim2 := GameState.claim_quest("q_daily_02_trial")
	var d_claim3 := GameState.claim_quest("q_daily_06_enemies")
	var d_claim4 := GameState.claim_quest("q_daily_07_challenge")
	_assert(bool(d_claim1["ok"]) and bool(d_claim2["ok"]) and bool(d_claim3["ok"]) and bool(d_claim4["ok"]), "Claimed 4 completed Daily Missions cleanly")
	_assert(GameState.daily_activity_points >= 75, "Daily Activity Points accumulated to >= 75 pts (got %d)" % GameState.daily_activity_points)
	_assert(bool(GameState.claim_daily_chest(25)["ok"]) and bool(GameState.claim_daily_chest(50)["ok"]) and bool(GameState.claim_daily_chest(75)["ok"]), "Claimed 25pt, 50pt, and 75pt Daily Bonus Chests")

	# Claim permanent achievements earned through full campaign run!
	_assert(bool(GameState.claim_quest("ach_03_sovereign_bane")["ok"]), "Legend Achievement 'Sovereign Vanquisher' unlocked & claimed!")
	_assert(bool(GameState.claim_quest("ach_05_roster_12")["ok"]), "Legend Achievement 'Twelve Legends Assembled' unlocked & claimed!")
	_assert(bool(GameState.claim_quest("ach_16_stars_120")["ok"]), "Legend Achievement 'Constellation Sovereign' unlocked & claimed!")
	_assert(bool(GameState.claim_quest("ach_21_eternal_architect")["ok"]), "Legend Achievement 'Architect's Equal (THE END)' unlocked & claimed after Ch.20!")
	_assert(bool(GameState.claim_quest("q_mile_14_act6_end")["ok"]) and bool(GameState.claim_quest("q_mile_15_stars240")["ok"]), "Act VI Finale & 240★ Campaign Milestones claimed cleanly!")
	var ach_sum := GameState.get_achievement_points_summary()
	_assert(int(ach_sum["earned_points"]) >= 450 and int(ach_sum["total_count"]) == 21, "Achievement Score tracks earned points cleanly (%d/%d pts)" % [int(ach_sum["earned_points"]), int(ach_sum["total_points"])])

	# Persist Save v3 -> Reload -> Verify v3 fields intact -> Trigger UTC Next-Day Daily Reset!
	_assert(GameState.save_now(), "Save v3 persisted 12-chapter progression, chests, daily state & challenge records")
	var reload_v3: Dictionary = SaveManager.load_payload()
	GameState.apply_save_dict(reload_v3)
	_assert(GameState.is_chapter_chest_claimed(12, 12) and GameState.get_challenge_best_turns(ch_boss.id) == 7, "Save v3 restored Chapter Chests & Challenge Turn Records")
	_assert(GameState.check_daily_reset("2099-01-02"), "UTC Calendar-Day Daily Reset triggered on new day")
	_assert(GameState.daily_activity_points == 0 and not GameState.is_quest_claimed("q_daily_01_stage") and GameState.get_challenge_remaining_bonus_runs(ch_boss.id) == 2, "Daily Reset cleared Daily Missions, Activity Points & Daily Challenge Bonus Runs")
	_assert(GameState.is_quest_claimed("ach_03_sovereign_bane") and GameState.get_total_campaign_stars() == 240, "Daily Reset preserved Permanent Achievements & 20-Chapter Story Progress!")


func _make_dummy_enemy(el: int) -> BattleUnit:
	var u := BattleUnit.new()
	u.is_player = false
	u.element = el
	u.max_hp = 5000
	u.current_hp = 5000
	u.base_def = 80
	return u


func _test_battle_engine_mechanics_and_simulation() -> void:
	_section("10. Tactical BattleEngine Simulation (Including New Vanguards!)")
	GameState.initialize_new_game("BattleTester", true)
	# Unlock new Vanguards and test Soraia & Noxian directly in combat!
	GameState._grant_hero_internal("soraia_windcrest", 0)
	GameState._grant_hero_internal("noxian_drift", 0)
	GameState.set_squad(PackedStringArray(["kaelen_voss", "soraia_windcrest", "noxian_drift"]))
	GameState.add_item("exp_tome", 25)
	GameState.gold += 10000
	for hid in GameState.active_squad:
		GameState.level_up_hero_with_tomes(hid, 8)

	var st1 := DataRegistry.get_stage("ch1_s1")
	var eng := BattleEngine.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	_assert(eng.setup_encounter(st1, GameState.active_squad, rng), "Battle initialized with Kaelen + Soraia + Noxian")

	var safety := 0
	var saw_wave_2 := false
	while not eng.is_finished and safety < 120:
		safety += 1
		var turn := eng.advance_to_next_turn()
		if bool(turn.get("wave_advanced", false)):
			saw_wave_2 = true
			continue
		if bool(turn.get("battle_over", false)):
			break
		if bool(turn.get("skipped_stun", false)) or bool(turn.get("died_to_burn", false)):
			continue
		var actor: BattleUnit = turn["unit"]
		var plan := eng.choose_ai_action(actor)
		var ex := eng.execute_skill(actor, plan["skill"], plan["target"])
		if bool(ex.get("wave_advanced", false)):
			saw_wave_2 = true

	_assert(eng.is_finished and eng.player_won and saw_wave_2, "New Vanguard squad cleared multi-wave Stage 1-1 cleanly")
	var vic := GameState.record_stage_victory(st1, eng.evaluate_stars(), eng.enemies_defeated_count, rng)
	_assert(bool(vic["first_clear"]) and GameState.is_stage_unlocked("ch1_s2"), "Victory unlocked Stage 1-2")


func _test_collection_filters_recruitment_and_navigation() -> void:
	_section("11. Collection Filters, Recruitment Animation Modal, Rates Modal & Navigation")
	GameState.initialize_new_game("NavTester", true)
	var app_packed := ResourceLoader.load("res://scenes/core/app_root.tscn") as PackedScene
	var app := app_packed.instantiate()
	get_tree().root.add_child(app)
	await get_tree().process_frame

	# Navigate to Heroes Collection screen and verify EVERY filter & sort combination!
	SceneRouter.navigate_to("heroes", {}, true, true)
	await get_tree().process_frame
	var h_screen := SceneRouter.current_screen
	_assert(h_screen != null and h_screen.has_method("get_filtered_heroes"), "HeroesScreen loaded with collection filter API")

	_assert(h_screen.get_filtered_heroes().size() == 12, "Default filter returns all 12 Vanguards")

	h_screen.filter_rarity = RpgTypes.Rarity.SSR
	_assert(h_screen.get_filtered_heroes().size() == 4, "Rarity=SSR filter returns 4 Vanguards")
	h_screen.filter_rarity = RpgTypes.Rarity.R
	_assert(h_screen.get_filtered_heroes().size() == 4, "Rarity=R filter returns 4 Vanguards")
	h_screen.filter_rarity = -1

	h_screen.filter_element = RpgTypes.Element.VERDANT
	_assert(h_screen.get_filtered_heroes().size() == 3, "Element=Verdant returns 3 Vanguards (Lyra, Soraia, Elowen)")
	h_screen.filter_role = RpgTypes.HeroRole.ORACLE
	_assert(h_screen.get_filtered_heroes().size() == 2, "Compound Verdant + Oracle filter returns 2 Vanguards (Soraia, Elowen)")
	h_screen.reset_all_filters()

	h_screen.filter_ownership = "owned"
	_assert(h_screen.get_filtered_heroes().size() == 3, "Ownership=owned returns 3 starter Vanguards")
	h_screen.filter_ownership = "unowned"
	_assert(h_screen.get_filtered_heroes().size() == 9, "Ownership=unowned returns 9 recruitable Vanguards")
	h_screen.filter_ownership = "all"

	h_screen.search_query = "soraia"
	_assert(h_screen.get_filtered_heroes().size() == 1 and h_screen.get_filtered_heroes()[0].id == "soraia_windcrest", "Live search finds Soraia Windcrest")
	h_screen.reset_all_filters()

	# Test all 7 sort modes cleanly without error
	for sm in ["power", "rarity", "level", "stars", "element", "name", "acquired"]:
		h_screen.sort_mode = sm
		var sorted_list: Array = h_screen.get_filtered_heroes()
		_assert(sorted_list.size() == 12, "Sort mode '%s' cleanly sorted 12 Vanguards" % sm)

	# Test Codex Preview Mode on an UNOWNED hero in HeroDetailModal
	var m_codex := SceneRouter.open_modal("hero_detail", {"hero_id": "soraia_windcrest"})
	await get_tree().process_frame
	_assert(m_codex != null, "Opened Unowned Codex Preview Modal for Soraia Windcrest")
	SceneRouter.close_all_modals()
	await get_tree().process_frame

	# Navigate to Summon Altar, open RatesModal for all 3 banners, and trigger animated RecruitmentModal!
	SceneRouter.navigate_to("summon", {}, true, true)
	await get_tree().process_frame
	for b in DataRegistry.banner_list:
		var m_rates := SceneRouter.open_modal("rates", {"banner_id": b.id})
		await get_tree().process_frame
		_assert(m_rates != null, "Opened Transparent Rates Modal for '%s'" % b.display_name)
		SceneRouter.close_top_modal()
		await get_tree().process_frame

	var det_rng := RandomNumberGenerator.new()
	det_rng.seed = 2026
	var pull_payload := GameState.perform_summon("banner_dawnbreaker", 10, det_rng, "gems")
	var m_rec := SceneRouter.open_modal("recruitment", {"payload": pull_payload})
	await get_tree().process_frame
	_assert(m_rec != null, "Launched Animated RecruitmentModal for 10x pull")
	m_rec.skip_to_summary()
	await get_tree().process_frame
	_assert(m_rec.summary_stage.visible and m_rec.summary_grid.get_child_count() == 10, "RecruitmentModal rendered 10 high-res summary cards cleanly")
	m_rec.request_close()
	await get_tree().process_frame

	# Traverse remaining screens
	for route in ["home", "campaign", "trials", "shop", "quests", "battle"]:
		var params := {"stage_id": "ch1_s1"} if route == "battle" else {}
		var ok := SceneRouter.navigate_to(route, params, false, true)
		await get_tree().process_frame
		_assert(ok and SceneRouter.current_route == route, "Navigated cleanly to '%s'" % route)

	SceneRouter.close_all_modals()
	SceneRouter.navigate_to("home", {}, true, true)
	AudioManager.stop_bgm()
	await get_tree().process_frame
	app.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _test_mobile_build_export_presets() -> void:
	_section("12. Android & iOS Export Presets & Release Config Artifacts Verification")
	var cfg := ConfigFile.new()
	_assert(cfg.load("res://export_presets.cfg") == OK, "export_presets.cfg parsed cleanly")
	for idx in range(4):
		_assert(cfg.has_section("preset.%d" % idx), "Export preset %d exists" % idx)
	_assert(str(cfg.get_value("preset.1.options", "version/name", "")) == "1.4.0", "Android Release preset synced to v1.4.0")
	_assert(int(cfg.get_value("preset.1.options", "version/code", 0)) == 140, "Android Release preset synced to versionCode 140")
	_assert(str(cfg.get_value("preset.3.options", "application/short_version", "")) == "1.4.0", "iOS Release preset synced to v1.4.0")
	_assert(str(cfg.get_value("preset.3.options", "application/version", "")) == "140", "iOS Release preset synced to build 140")
	for rel_cfg in [
		"res://build/config/android_release.gradle.properties",
		"res://build/config/android_proguard_rules.pro",
		"res://build/config/ios_export_options_release.plist",
		"res://build/config/ios_PrivacyInfo.xcprivacy",
		"res://build/config/release_manifest.json",
	]:
		_assert(FileAccess.file_exists(rel_cfg), "Mobile release artifact exists: %s" % rel_cfg)


func _test_mobile_platform_touch_cloud_accessibility_crash_and_profiler() -> void:
	_section("13. Mobile Touch, Adaptive UI, Graphics/FPS, Memory LRU, Cloud Sync, Accessibility, Loading, Crash & Profiler")
	GameState.initialize_new_game("MobileTester", true)

	# 1. Graphics, FPS Cap, Dynamic Resolution Scale & Battery Saver
	GameState.update_setting("battery_saver", false)
	GameState.update_setting("target_fps", 30)
	_assert(Engine.max_fps == 30, "Target FPS 30 applied to Engine.max_fps")
	GameState.update_setting("target_fps", 120)
	_assert(Engine.max_fps == 120, "Target FPS 120 applied to Engine.max_fps")
	GameState.update_setting("render_scale", 0.75)
	_assert(absf(get_viewport().scaling_3d_scale - 0.75) < 0.01, "Dynamic 3D render_scale 0.75 applied to Viewport")
	GameState.update_setting("battery_saver", true)
	_assert(Engine.max_fps == 30 and absf(get_viewport().scaling_3d_scale - 0.75) < 0.01, "Battery Saver forces 30 FPS & 0.75 3D scale")
	GameState.update_setting("battery_saver", false)
	GameState.update_setting("target_fps", 60)
	GameState.update_setting("render_scale", 1.0)

	# 2. Accessibility Suite (Colorblind Shader + Orb Symbols + Large Text + Reduced Motion + High Contrast)
	_assert(ResourceLoader.exists("res://assets/shaders/colorblind_filter.gdshader"), "Colorblind daltonization shader exists")
	GameState.update_setting("colorblind_mode", "deuteranopia")
	_assert(PlatformManager.is_colorblind_symbols_enabled(), "Enabling Deuteranopia filter automatically enables Orb Colorblind Symbols")
	GameState.update_setting("text_scale", 1.25)
	var th := ResourceLoader.load("res://assets/themes/legends_theme.tres") as Theme
	_assert(th != null and th.default_font_size >= 34, "Large Text 125%% scaled base Theme font size cleanly (got %d)" % (th.default_font_size if th != null else 0))
	GameState.update_setting("reduced_motion", true)
	_assert(PlatformManager.is_reduced_motion(), "Reduced Motion flag active in PlatformManager")
	GameState.update_setting("colorblind_mode", "off")
	GameState.update_setting("colorblind_symbols", false)
	GameState.update_setting("text_scale", 1.0)
	GameState.update_setting("reduced_motion", false)

	# 3. Touch Sensitivity & Multi-Touch Finger Isolation on OrbBoardView
	GameState.update_setting("touch_sensitivity", 1.35)
	var fast_thresh := PlatformManager.get_touch_drag_threshold_px()
	GameState.update_setting("touch_sensitivity", 0.75)
	var slow_thresh := PlatformManager.get_touch_drag_threshold_px()
	_assert(fast_thresh < slow_thresh, "Fast swipe sensitivity threshold (%.1fpx) < Precise threshold (%.1fpx)" % [fast_thresh, slow_thresh])
	GameState.update_setting("touch_sensitivity", 1.0)

	var board := OrbBoard.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	board.initialize(rng)
	var bv := OrbBoardView.new()
	bv.size = Vector2(840, 680)
	get_tree().root.add_child(bv)
	await get_tree().process_frame
	bv.bind_board(board)
	var swaps_received: Array = []
	bv.swap_requested.connect(func(a: Vector2i, b: Vector2i) -> void: swaps_received.append([a, b]))
	var touch_down := InputEventScreenTouch.new()
	touch_down.index = 0
	touch_down.pressed = true
	touch_down.position = Vector2(20, 20)
	bv._on_cell_gui_input(Vector2i(1, 1), touch_down)
	# Second finger drag (index 1) must be ignored while index 0 owns gesture!
	var rogue_drag := InputEventScreenDrag.new()
	rogue_drag.index = 1
	rogue_drag.position = Vector2(120, 20)
	bv._on_cell_gui_input(Vector2i(1, 1), rogue_drag)
	_assert(swaps_received.is_empty(), "Multi-touch second finger (index=1) ignored cleanly during active swipe")
	var valid_drag := InputEventScreenDrag.new()
	valid_drag.index = 0
	valid_drag.position = Vector2(90, 20)
	bv._on_cell_gui_input(Vector2i(1, 1), valid_drag)
	_assert(swaps_received.size() == 1 and swaps_received[0][0] == Vector2i(1, 1) and swaps_received[0][1] == Vector2i(2, 1), "Primary touch drag emitted accurate OrbBoardView swap_requested(1,1 -> 2,1)")
	bv.queue_free()
	await get_tree().process_frame

	# 4. MemoryManager Bounded LRU Cache & Aggressive Trim
	MemoryManager.clear_all_caches()
	var prev_budget := MemoryManager.max_cached_textures
	MemoryManager.max_cached_textures = 4
	for p in [
		"res://assets/art/portraits/hero_kaelen_voss.png",
		"res://assets/art/portraits/hero_seraphina_lin.png",
		"res://assets/art/portraits/hero_ryohei_kurogane.png",
		"res://assets/art/portraits/hero_vespera_nyx.png",
		"res://assets/art/portraits/hero_lyra_sylphwind.png",
		"res://assets/art/portraits/hero_bram_ironbastion.png",
	]:
		var tex := MemoryManager.get_texture(p)
		_assert(tex != null, "MemoryManager loaded texture: %s" % p.get_file())
	_assert(MemoryManager.get_cached_texture_count() <= 4, "MemoryManager LRU enforced max budget (4 textures)")
	var hits_before := MemoryManager.cache_hits
	MemoryManager.get_texture("res://assets/art/portraits/hero_bram_ironbastion.png")
	_assert(MemoryManager.cache_hits == hits_before + 1, "MemoryManager recorded LRU cache hit")
	MemoryManager.max_cached_textures = prev_budget
	MemoryManager.trim_caches(true)

	# 5. Offline Save Queue & Cloud-Save Architecture with Conflict Detection & Smart Merge!
	CloudSaveManager.cloud_vault_dir = "user://test_cloud_vault_pla"
	CloudSaveManager.clear_vault("unit_test")
	CloudSaveManager.backend_mode = CloudSaveManager.BackendMode.LOCAL_VAULT
	GameState.gold = 5500
	GameState.stage_stars["ch1_s1"] = 3
	var up := CloudSaveManager.upload_to_cloud("unit_test")
	_assert(bool(up.get("ok", false)), "CloudSaveManager uploaded local save cleanly to vault")
	var st_sync := CloudSaveManager.inspect_sync_state("unit_test")
	_assert(int(st_sync["state"]) == CloudSaveManager.SyncState.IN_SYNC, "CloudSaveManager reports IN_SYNC after upload")

	# Simulate a second device writing a divergent cloud save with an extra hero & Chapter 2 progress!
	var remote_p := GameState.to_save_dict()
	remote_p["gold"] = 1200
	remote_p["stage_stars"]["ch1_s2"] = 3
	remote_p["owned_heroes"]["mira_emberheart"] = {"id": "mira_emberheart", "level": 12, "exp": 0, "stars": 3, "shards": 10, "acquired_unix": 1790000000, "copies_obtained": 1, "skill_levels": [1, 1, 1], "equipped_relics": {"weapon": "", "armor": "", "charm": ""}}
	var remote_env := CloudSaveManager.build_cloud_envelope(remote_p, 99, "ios_other_device_999")
	var rf := FileAccess.open(CloudSaveManager.get_vault_slot_path("unit_test"), FileAccess.WRITE)
	rf.store_string(JSON.stringify(remote_env, "\t", true))
	rf.close()

	var st_conf := CloudSaveManager.inspect_sync_state("unit_test")
	_assert(int(st_conf["state"]) == CloudSaveManager.SyncState.CONFLICT, "CloudSaveManager detected divergent multi-device CONFLICT")
	var merge_res := CloudSaveManager.resolve_conflict("smart_merge", "unit_test")
	_assert(bool(merge_res.get("ok", false)), "CloudSaveManager Smart Merge succeeded")
	_assert(GameState.gold == 5500 and GameState.is_hero_owned("mira_emberheart") and GameState.get_stage_stars("ch1_s2") == 3, "Smart Merge preserved highest local Gold (5500) + remote unlocked Mira + remote ch1_s2 3★!")
	_assert(FileAccess.file_exists(SaveManager.save_dir.path_join("pre_cloud_sync_backup.json")), "Pre-sync local rollback backup created before conflict resolution")

	# Verify REST_HTTPS offline graceful degradation
	CloudSaveManager.backend_mode = CloudSaveManager.BackendMode.REST_HTTPS
	CloudSaveManager.rest_endpoint_url = ""
	var off_res := CloudSaveManager.upload_to_cloud("unit_test")
	_assert(bool(off_res.get("offline_queued", false)) and not CloudSaveManager.pending_offline_queue.is_empty(), "REST Cloud backend degrades gracefully offline into persistent sync queue")
	CloudSaveManager.backend_mode = CloudSaveManager.BackendMode.LOCAL_VAULT
	CloudSaveManager.clear_vault("unit_test")

	# 6. CrashHandler Unclean-Shutdown Sentinel & Structured Diagnostics Report
	var prev_diag := CrashHandler.diag_dir
	CrashHandler.diag_dir = "user://test_diag_pla"
	CrashHandler.recovered_from_unclean_shutdown = false
	CrashHandler._write_session_sentinel("battle")
	CrashHandler._check_previous_session_sentinel()
	_assert(CrashHandler.recovered_from_unclean_shutdown and not CrashHandler.last_crash_report_path.is_empty(), "CrashHandler detected uncleared crash sentinel & generated recovery diagnostic report")
	_assert(FileAccess.file_exists(CrashHandler.last_crash_report_path), "Crash diagnostic JSON file exists on disk")
	var parsed_rep: Variant = JSON.parse_string(FileAccess.get_file_as_string(CrashHandler.last_crash_report_path))
	_assert(typeof(parsed_rep) == TYPE_DICTIONARY and parsed_rep.has("breadcrumbs") and parsed_rep.has("memory"), "Diagnostic report parses with breadcrumbs, device & memory telemetry")
	CrashHandler.mark_clean_shutdown()
	_assert(not FileAccess.file_exists(CrashHandler.get_sentinel_path()), "Clean shutdown removed session sentinel lock")
	for rep_p in CrashHandler.list_diagnostic_reports():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(rep_p))
	CrashHandler.diag_dir = prev_diag
	CrashHandler.recovered_from_unclean_shutdown = false

	# 7. 4-Bus Independent Audio Controls & Music Ducking
	GameState.update_setting("muted", false)
	GameState.update_setting("music_volume", 0.80)
	GameState.update_setting("ui_volume", 0.40)
	var ui_idx := AudioServer.get_bus_index("UI")
	var mus_idx := AudioServer.get_bus_index("Music")
	_assert(ui_idx >= 0 and mus_idx >= 0, "Music and UI audio buses exist in AudioServer")
	var mus_db_norm := AudioServer.get_bus_volume_db(mus_idx)
	AudioManager.set_music_ducked(true)
	var mus_db_ducked := AudioServer.get_bus_volume_db(mus_idx)
	_assert(mus_db_ducked < mus_db_norm - 3.0, "Dynamic Music Ducking lowered Music bus cleanly (%.1f dB -> %.1f dB)" % [mus_db_norm, mus_db_ducked])
	AudioManager.set_music_ducked(false)

	# 8. Branded Async LoadingOverlay, PerfOverlay & Tabbed SettingsModal inside AppRoot
	var app_packed := ResourceLoader.load("res://scenes/core/app_root.tscn") as PackedScene
	var app := app_packed.instantiate()
	get_tree().root.add_child(app)
	await get_tree().process_frame
	_assert(app.loading_overlay != null and app.perf_overlay != null, "AppRoot mounted branded LoadingOverlay & PerfOverlay")
	GameState.update_setting("show_perf_overlay", true)
	await get_tree().process_frame
	_assert(app.perf_overlay.visible, "PerfOverlay toggled visible via show_perf_overlay setting")
	for tab in ["general", "access", "save"]:
		var m_set := SceneRouter.open_modal("settings", {"tab": tab})
		await get_tree().process_frame
		_assert(m_set != null, "Opened SettingsModal tab '%s' cleanly" % tab)
		SceneRouter.close_top_modal()
		await get_tree().process_frame

	# Verify AdminModal opens cleanly and executes playtest admin commands
	var m_adm := SceneRouter.open_modal("admin")
	await get_tree().process_frame
	_assert(m_adm != null, "Opened AdminModal cleanly")
	m_adm._admin_unlock_all_heroes()
	m_adm._admin_max_active_squad()
	m_adm._admin_unlock_all_chapters()
	_assert(GameState.owned_heroes.size() == 12 and GameState.get_total_campaign_stars() == 240, "AdminModal unlocked all 12 Vanguards, maxed squad & unlocked 240/240 Campaign Stars across 20 Chapters")
	SceneRouter.close_top_modal()
	await get_tree().process_frame
	# Test real threaded async scene navigation into BattleScene via LoadingOverlay
	SceneRouter.navigate_to("battle", {"stage_id": "ch1_s1"}, false, false)
	for _f in range(12):
		await get_tree().process_frame
	_assert(SceneRouter.current_route == "battle", "Threaded async LoadingOverlay transitioned cleanly into BattleScene")
	var prof := PerformanceProfiler.get_live_metrics()
	print("  [PROFILE] FPS=%d | Frame=%.2fms (p95 %.2fms) | RAM=%.2fMB | VRAM=%.2fMB | Nodes=%d | Orphans=%d" % [
		int(prof["fps"]), float(prof["avg_frame_ms"]), float(prof["p95_frame_ms"]),
		float(prof["static_mb"]), float(prof["vram_mb"]), int(prof["nodes"]), int(prof["orphans"])
	])
	_assert(float(prof["static_mb"]) > 0.0 and int(prof["nodes"]) > 0, "PerformanceProfiler captured live RAM, frame-time & node telemetry")

	GameState.update_setting("show_perf_overlay", false)
	SceneRouter.close_all_modals()
	SceneRouter.navigate_to("home", {}, true, true)
	AudioManager.stop_bgm()
	await get_tree().process_frame
	app.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _test_phase21_ultimate_endgame_expansion() -> void:
	_section("14. Phase 21 Ultimate Endgame Expansion (30-Floor Tower, 5 Mutators, T1-T5 Transcendence, 4 Raids, Mythic Forge & Synergy)")
	GameState.initialize_new_game("EndgameTester", true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 212101

	# 1. Verify all 30 Tower Floors & 4 Sovereign Raids load and instantiate multi-wave encounters in OrbBattleEngine
	var all_endgame_ok := true
	for fl in DataRegistry.tower_list:
		var eng_t := OrbBattleEngine.new()
		if not eng_t.setup_encounter(fl, GameState.active_squad, rng):
			all_endgame_ok = false
			break
		for wi in range(fl.waves.size()):
			eng_t._spawn_wave(wi)
			if eng_t.enemy_units.is_empty():
				all_endgame_ok = false
				break
	for rd in DataRegistry.raid_list:
		var eng_r := OrbBattleEngine.new()
		if not eng_r.setup_encounter(rd, GameState.active_squad, rng) or eng_r.enemy_units.is_empty():
			all_endgame_ok = false
			break
	_assert(all_endgame_ok, "All 30 Astral Tower Floors & 4 Sovereign Raids instantiate cleanly in OrbBattleEngine")

	# 2. Verify all 5 Combat Mutators mechanically inside OrbBattleEngine!
	# rift_corruption -> >=2 start hazards on board
	var eng_m_rift := OrbBattleEngine.new()
	eng_m_rift.setup_encounter(DataRegistry.get_tower_floor(2), GameState.active_squad, rng)
	_assert(eng_m_rift.active_mutator_id == "rift_corruption" and eng_m_rift.board.count_rift_hazards() >= 2, "Mutator 'rift_corruption' spawns >=2 start Rift Hazards")

	# fast_cd -> enemy max_countdown == 2
	var eng_m_fast := OrbBattleEngine.new()
	eng_m_fast.setup_encounter(DataRegistry.get_tower_floor(3), GameState.active_squad, rng)
	_assert(eng_m_fast.active_mutator_id == "fast_cd" and eng_m_fast.enemy_units[0].max_countdown == 2, "Mutator 'fast_cd' accelerates enemy max_countdown to 2")

	# shielded_foes -> enemies spawn with 25% Max HP barrier shield
	var eng_m_shld := OrbBattleEngine.new()
	eng_m_shld.setup_encounter(DataRegistry.get_tower_floor(4), GameState.active_squad, rng)
	_assert(eng_m_shld.active_mutator_id == "shielded_foes" and eng_m_shld.enemy_units[0].shield_hp >= int(float(eng_m_shld.enemy_units[0].max_hp) * 0.24), "Mutator 'shielded_foes' grants enemies 25%% Max HP Barrier Shield")

	# solar_surge -> Solar/Pyro deals +25% bonus damage vs neutral baseline
	var eng_norm := OrbBattleEngine.new()
	eng_norm.setup_encounter(DataRegistry.get_stage("ch1_s1"), GameState.active_squad, rng)
	var eng_solar := OrbBattleEngine.new()
	eng_solar.setup_encounter(DataRegistry.get_tower_floor(1), GameState.active_squad, rng)
	var d_base := eng_norm._apply_damage_calculation(eng_norm.player_units[0], _make_dummy_enemy(RpgTypes.Element.VERDANT), RpgTypes.Element.SOLAR, 1.0, -1.0)
	var d_surge := eng_solar._apply_damage_calculation(eng_solar.player_units[0], _make_dummy_enemy(RpgTypes.Element.VERDANT), RpgTypes.Element.SOLAR, 1.0, -1.0)
	_assert(eng_solar.active_mutator_id == "solar_surge" and int(d_surge["damage"]) > int(float(d_base["damage"]) * 1.12), "Mutator 'solar_surge' amplifies Solar/Pyro damage (+25%%)")

	# chain_overload -> Floor 5 uses chain_overload mutator cleanly
	var fl5 := DataRegistry.get_tower_floor(5)
	_assert(fl5 != null and fl5.mutator_id == "chain_overload", "Tower Floor 5 uses 'chain_overload' (Meridian Convergence) mutator")

	# 3. Verify Squad Leader Aura & Elemental Synergy calculations + live engine application!
	var syn_tri := EndgameSystem.compute_squad_synergy(PackedStringArray(["kaelen_voss", "seraphina_lin", "talen_frostveil"]))
	_assert(str(syn_tri["leader_title"]).find("Vanguard Assault") >= 0, "Striker Lead grants Vanguard Assault (+12% ATK)")
	var syn_3el := EndgameSystem.compute_squad_synergy(PackedStringArray(["kaelen_voss", "seraphina_lin", "lyra_sylphwind"]))
	_assert(float(syn_3el["chain_bonus_mult"]) > 1.10 and float(syn_3el["atk_mult"]) > 1.18, "3-Element Squad activates Tri-Meridian Convergence (+12% Chains, +8% ATK/HP)")
	var syn_duo := EndgameSystem.compute_squad_synergy(PackedStringArray(["bram_ironbastion", "kaelen_voss", "seraphina_lin"]))
	_assert(float(syn_duo["hp_mult"]) >= 1.14 and float(syn_duo["matching_orb_mult"]) >= 1.11, "Guardian Lead + 2 Solar activates Iron Citadel + Elemental Harmony")

	# 4. Sequential Tower Ascent F1 -> F30 (Ascended Malakor) + 6 Milestone Chests
	_assert(GameState.is_tower_floor_unlocked(1) and not GameState.is_tower_floor_unlocked(2), "Tower starts with Floor 1 unlocked & Floor 2 locked")
	for fl in DataRegistry.tower_list:
		_assert(GameState.is_tower_floor_unlocked(fl.tower_floor), "Tower Floor %d unlocked sequentially" % fl.tower_floor)
		GameState.record_stage_victory(fl, 3, 4, rng, {"turns_taken": 8})
	_assert(GameState.tower_highest_floor == 30, "Tower progressed cleanly to Floor 30 (Ascended Malakor)")
	_assert(GameState.get_item_count("astral_crown") >= 30 and GameState.get_item_count("mythic_fragment") >= 80, "Tower ascent yielded Astral Crowns & Mythic Fragments")
	for m in EndgameSystem.TOWER_MILESTONE_FLOORS:
		var m_int := int(m)
		_assert(GameState.can_claim_tower_chest(m_int), "Tower Milestone Chest F%d ready" % m_int)
		var c_res := GameState.claim_tower_chest(m_int)
		_assert(bool(c_res.get("ok", false)) and not GameState.can_claim_tower_chest(m_int), "Tower Milestone Chest F%d claimed & locked against double-claim" % m_int)
	_assert(GameState.can_claim_quest("ach_17_tower_15") and GameState.can_claim_quest("ach_18_tower_30"), "Tower achievements (F15 & F30) unlocked automatically")

	# 5. Mythic Transcendence (T1 -> T5 beyond 6★) + Combat Perks (T1 Energy, T3 Ascended Form, T5 Barrier Shield)
	GameState.owned_heroes["kaelen_voss"]["stars"] = 5
	var fail_t := GameState.transcend_hero("kaelen_voss")
	_assert(not bool(fail_t["ok"]), "Transcendence correctly rejected before 6★ Awakening")

	GameState.owned_heroes["kaelen_voss"]["stars"] = 6
	GameState.owned_heroes["kaelen_voss"]["shards"] = 800
	GameState.add_item("astral_crown", 30)
	GameState.add_item("meridian_core", 20)
	GameState.add_item("essence_solar", 100)
	GameState.gold += 200000
	var atk_t0 := int(GameState.get_hero_stats("kaelen_voss")["atk"])
	for expected_rank in range(1, 6):
		var tr := GameState.transcend_hero("kaelen_voss")
		_assert(bool(tr["ok"]) and int(tr["new_rank"]) == expected_rank, "Transcended Kaelen cleanly to T%d" % expected_rank)
	var atk_t5 := int(GameState.get_hero_stats("kaelen_voss")["atk"])
	_assert(atk_t5 > int(float(atk_t0) * 1.32), "T5 Mythic Transcendence boosted ATK by +40%% base (%d -> %d)" % [atk_t0, atk_t5])
	var fail_t6 := GameState.transcend_hero("kaelen_voss")
	_assert(not bool(fail_t6["ok"]), "T5 MAX cap prevents exceeding T5")

	# Verify T1 (+35 Start Energy), T3 (+30% ATK / +22% Crit Awakened Form), & T5 (20% Max HP Start Shield) in OrbBattleEngine!
	var eng_t5 := OrbBattleEngine.new()
	eng_t5.setup_encounter(DataRegistry.get_stage("ch1_s1"), PackedStringArray(["kaelen_voss", "seraphina_lin", "talen_frostveil"]), rng)
	var k_u := eng_t5.player_units[0]
	_assert(k_u.transcendence_rank == 5, "BattleUnit received transcendence_rank=5")
	_assert(k_u.energy >= 70, "T1 Transcendence granted +35 Battle-Start Awakening Energy (got %d)" % k_u.energy)
	_assert(k_u.shield_hp >= int(float(k_u.max_hp) * 0.19), "T5 Transcendence granted 20%% Max HP Battle-Start Barrier Shield (got %d)" % k_u.shield_hp)
	var atk_pre_t3 := k_u.get_effective_atk()
	k_u.is_awakened_form = true
	_assert(k_u.get_effective_atk() >= atk_pre_t3 * 1.29, "T3 Transcendence upgraded Meridian Ascension Form to +30%% ATK")

	# 6. Sovereign Rift Raid 10-Turn Score-Attack & C -> SSS Tier Claims
	var raid_stage := DataRegistry.get_stage("raid_04_eclipse")
	var eng_raid := OrbBattleEngine.new()
	_assert(eng_raid.setup_encounter(raid_stage, GameState.active_squad, rng), "Sovereign Raid IV initialized in OrbBattleEngine")
	var safety_r := 0
	while not eng_raid.is_finished and safety_r < 40:
		safety_r += 1
		var plan := eng_raid.choose_auto_action(null)
		match str(plan.get("action", "")):
			"overdrive": eng_raid.execute_team_overdrive()
			"skill": eng_raid.execute_vanguard_skill(plan["unit"], plan["skill"], null)
			"orb_swap":
				var mv: Dictionary = plan.get("move", {})
				eng_raid.execute_orb_move(mv["a"], mv["b"], null)
	_assert(eng_raid.is_finished and eng_raid.total_raid_damage > 0, "10-Turn Sovereign Raid finished cleanly with tracked Raid Damage (%d)" % eng_raid.total_raid_damage)
	var raid_rec := GameState.record_raid_result(raid_stage, 210000, 0, rng, {"max_chain": 3})
	_assert(str(raid_rec["raid_rank"]) == "S" and GameState.get_raid_best_damage(raid_stage.id) == 210000, "Raid record persisted with Rank S (210,000 DMG)")
	_assert(GameState.can_claim_raid_tier(raid_stage.id, "C") and GameState.can_claim_raid_tier(raid_stage.id, "S") and not GameState.can_claim_raid_tier(raid_stage.id, "SSS"), "Raid C..S tiers unlocked while SSS remains locked")
	var rt_claim := GameState.claim_raid_tier(raid_stage.id, "S")
	_assert(bool(rt_claim.get("ok", false)) and GameState.is_raid_tier_claimed(raid_stage.id, "S"), "Claimed Raid Rank S milestone rewards cleanly")
	_assert(GameState.can_claim_quest("ach_19_raid_s_rank"), "Achievement 'Sovereign Raid Destroyer' unlocked at Rank S")

	# 7. Deterministic Mythic Relic Forge (all 3 Mythic Relics)
	GameState.add_item("mythic_fragment", 100)
	GameState.add_item("meridian_core", 15)
	GameState.add_item("relic_dust", 300)
	GameState.gold += 100000
	for rec in EndgameSystem.MYTHIC_RECIPES:
		var rid := str(rec["relic_id"])
		var cr := GameState.craft_mythic_relic(rid)
		_assert(bool(cr.get("ok", false)), "Crafted Mythic Relic '%s' deterministically" % rid)
		var r_uid := str(cr["relic"]["uid"])
		_assert(GameState.equip_relic("kaelen_voss", r_uid), "Equipped Mythic Relic '%s' onto Kaelen" % rid)
		_assert(bool(GameState.enhance_relic(r_uid)["ok"]), "Enhanced Mythic Relic '%s' cleanly" % rid)
	_assert(GameState.can_claim_quest("ach_20_transcend_mythic"), "Achievement 'Mythic Artificer' unlocked after forging Mythic Relic")

	# 8. Save v3 -> v4 Migration & CloudSaveManager Smart Merge for Phase 21 State
	var v3_payload := {
		"commander_name": "V3Migrator",
		"commander_level": 20,
		"gold": 5000,
		"items": {"meridian_core": 2},
		"owned_heroes": {"kaelen_voss": {"id": "kaelen_voss", "level": 60, "stars": 6, "shards": 50}},
	}
	var v3_env := {
		"save_version": 3,
		"app_version": "1.2.0",
		"saved_at_unix": 1795000000,
		"checksum": SaveManager.compute_checksum(v3_payload),
		"payload": v3_payload,
	}
	var v3_code := Marshalls.utf8_to_base64(JSON.stringify(v3_env, "", true))
	var mig_v4 := SaveManager.import_save_code(v3_code)
	_assert(not mig_v4.is_empty() and int(mig_v4.get("tower_highest_floor", -1)) == 0, "Save v3->v4 migration initialized tower_highest_floor=0")
	_assert(mig_v4.get("items", {}).has("astral_crown") and mig_v4.get("items", {}).has("mythic_fragment"), "Save v3->v4 migration initialized astral_crown & mythic_fragment")
	_assert(int(mig_v4.get("owned_heroes", {}).get("kaelen_voss", {}).get("transcendence", -1)) == 0, "Save v3->v4 migration initialized hero transcendence=0")

	# Smart Merge preserves max tower_highest_floor, raid_best_damage & hero transcendence!
	var lp := GameState.to_save_dict()
	var rp := GameState.to_save_dict()
	lp["tower_highest_floor"] = 18
	rp["tower_highest_floor"] = 27
	lp["raid_best_damage"]["raid_01_solar"] = 120000
	rp["raid_best_damage"]["raid_01_solar"] = 340000
	lp["owned_heroes"]["kaelen_voss"]["transcendence"] = 2
	rp["owned_heroes"]["kaelen_voss"]["transcendence"] = 5
	var sm_v4 := CloudSaveManager.smart_merge_payloads(lp, rp)
	_assert(int(sm_v4["tower_highest_floor"]) == 27 and int(sm_v4["raid_best_damage"]["raid_01_solar"]) == 340000 and int(sm_v4["owned_heroes"]["kaelen_voss"]["transcendence"]) == 5, "CloudSaveManager Smart Merge preserves max Tower Floor, Raid Damage & Transcendence rank")

	# 9. UI Integration: Navigate EndgameScreen (all 3 tabs), HeroDetailModal (6★ Transcendence), & Phase 21 AdminModal!
	var app_packed := ResourceLoader.load("res://scenes/core/app_root.tscn") as PackedScene
	var app := app_packed.instantiate()
	get_tree().root.add_child(app)
	await get_tree().process_frame

	for tab_name in ["tower", "raids", "forge"]:
		var nav_ok := SceneRouter.navigate_to("endgame", {"tab": tab_name}, false, true)
		await get_tree().process_frame
		_assert(nav_ok and SceneRouter.current_route == "endgame", "Navigated cleanly to EndgameScreen tab '%s'" % tab_name)

	var hd := SceneRouter.open_modal("hero_detail", {"hero_id": "kaelen_voss"})
	await get_tree().process_frame
	_assert(hd != null, "Opened HeroDetailModal in 6★ Mythic Transcendence mode")
	SceneRouter.close_top_modal()
	await get_tree().process_frame

	var adm := SceneRouter.open_modal("admin")
	await get_tree().process_frame
	_assert(adm != null, "Opened AdminModal with Phase 21 Endgame Controls")
	adm._admin_grant_endgame_mats()
	adm._admin_max_squad_t5()
	adm._admin_unlock_tower_30()
	_assert(GameState.tower_highest_floor == 30 and GameState.get_hero_transcendence("kaelen_voss") == 5, "Phase 21 AdminModal shortcuts executed cleanly")

	SceneRouter.close_all_modals()
	SceneRouter.navigate_to("home", {}, true, true)
	AudioManager.stop_bgm()
	await get_tree().process_frame
	app.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
