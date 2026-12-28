extends Control
## Interactive Admin & Playtest QA Console for PROJECT: LEGENDS AWAKENED.
## Grants instant currencies/materials, unlocks all 12 Vanguards & 12 Chapters, maxes squads/relics,
## warps directly to any Chapter Boss or Apex Challenge, controls live battles, and triggers 3D cinematics.

@onready var close_btn: Button = %CloseBtn
@onready var status_label: Label = %StatusLabel
@onready var list_box: VBoxContainer = %List


func _ready() -> void:
	close_btn.pressed.connect(request_close)
	_build_controls()
	refresh()


func setup(_params: Dictionary) -> void:
	refresh()


func request_close() -> void:
	SceneRouter.close_modal(self)


func refresh() -> void:
	status_label.text = "ROUTE: %s  •  HEROES: %d/12  •  STARS: %d/%d  •  TOWER: F%d/30  •  CP: %d" % [
		SceneRouter.current_route.to_upper(),
		GameState.owned_heroes.size(),
		GameState.get_total_campaign_stars(),
		GameState.get_max_campaign_stars(),
		GameState.tower_highest_floor,
		GameState.get_squad_power(),
	]


func _add_header(txt: String) -> void:
	list_box.add_child(UiFactory.make_label(txt, 21, UiFactory.COL_CYAN))


func _add_btn_row(defs: Array) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	for d in defs:
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 60)
		btn.text = str(d["text"])
		btn.add_theme_font_size_override("font_size", 18)
		var col: Color = d.get("color", Color(0.16, 0.22, 0.38))
		var dark_txt: bool = bool(d.get("dark_text", false))
		UiFactory.style_action_button(btn, col, dark_txt)
		var cb: Callable = d["cb"]
		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_confirm", true)
			cb.call()
			if is_inside_tree():
				refresh()
		)
		hb.add_child(btn)
	list_box.add_child(hb)


func _build_controls() -> void:
	for c in list_box.get_children():
		c.queue_free()

	# 1. Live Battle Controls (shown prominently when inside a battle)
	if SceneRouter.current_route == "battle" and SceneRouter.current_screen != null:
		_add_header("LIVE BATTLE CONTROLS")
		_add_btn_row([
			{"text": "100% ALL ULTS", "color": UiFactory.COL_GOLD, "dark_text": true, "cb": _admin_fill_ults},
			{"text": "100% OVERDRIVE", "color": UiFactory.COL_CYAN, "dark_text": true, "cb": _admin_fill_overdrive},
		])
		_add_btn_row([
			{"text": "FULL HEAL SQUAD", "color": UiFactory.COL_EMERALD, "dark_text": true, "cb": _admin_heal_squad},
			{"text": "SPAWN 3 HAZARDS", "color": Color(0.74, 0.36, 0.96), "cb": _admin_spawn_hazards},
		])
		_add_btn_row([
			{"text": "INSTANT VICTORY (3★)", "color": UiFactory.COL_CRIMSON, "cb": _admin_instant_win},
		])

	# 2. Currencies & Awakening Materials
	_add_header("CURRENCIES & AWAKENING MATERIALS")
	_add_btn_row([
		{"text": "+50K GOLD", "color": UiFactory.COL_GOLD, "dark_text": true, "cb": _admin_add_gold},
		{"text": "+10K GEMS", "color": UiFactory.COL_CYAN, "dark_text": true, "cb": _admin_add_gems},
		{"text": "+50 TICKETS", "color": Color(0.84, 0.48, 1.0), "cb": _admin_add_tickets},
	])
	_add_btn_row([
		{"text": "+500 RIFT", "color": Color(0.56, 0.34, 0.92), "cb": _admin_add_rift},
		{"text": "+200 ECHOES", "color": Color(0.86, 0.42, 0.88), "cb": _admin_add_echoes},
		{"text": "+100 STAMINA", "color": UiFactory.COL_EMERALD, "dark_text": true, "cb": _admin_add_stamina},
	])
	_add_btn_row([
		{"text": "+50 ALL AWAKENING MATERIALS, ESSENCES & 10 CORES", "color": UiFactory.COL_EMERALD, "dark_text": true, "cb": _admin_grant_all_materials},
	])

	# 3. Roster & Equipment
	_add_header("VANGUARD ROSTER & RELICS")
	_add_btn_row([
		{"text": "UNLOCK ALL 12 VANGUARDS", "color": UiFactory.COL_GOLD, "dark_text": true, "cb": _admin_unlock_all_heroes},
		{"text": "MAX ACTIVE SQUAD (LV.60 6★)", "color": Color(0.84, 0.44, 1.0), "cb": _admin_max_active_squad},
	])
	_add_btn_row([
		{"text": "GRANT ALL 15 RELICS (+10 MAX)", "color": UiFactory.COL_CYAN, "dark_text": true, "cb": _admin_grant_all_relics},
	])

	# 3b. Phase 21 Ultimate Endgame Expansion Controls
	_add_header("PHASE 21 ULTIMATE ENDGAME (TOWER, RAIDS & MYTHIC)")
	_add_btn_row([
		{"text": "+25 CROWNS & +50 FRAGS", "color": Color(1.0, 0.34, 0.56), "cb": _admin_grant_endgame_mats},
		{"text": "MAX SQUAD T5 MYTHIC", "color": UiFactory.COL_GOLD, "dark_text": true, "cb": _admin_max_squad_t5},
	])
	_add_btn_row([
		{"text": "UNLOCK TOWER F30", "color": Color(0.70, 0.42, 1.0), "cb": _admin_unlock_tower_30},
		{"text": "OPEN ENDGAME CITADEL", "color": UiFactory.COL_CYAN, "dark_text": true, "cb": _admin_open_endgame},
	])
	_add_btn_row([
		{"text": "WARP: TOWER F30 MALAKOR", "color": Color(1.0, 0.34, 0.56), "cb": _warp_battle.bind("tower_f30")},
		{"text": "WARP: ECLIPSE RAID BOSS", "color": UiFactory.COL_CRIMSON, "cb": _warp_battle.bind("raid_04_eclipse")},
	])

	# 4. 20-Chapter Story Campaign & Instant Boss Warps
	_add_header("20-CHAPTER GRAND FINALE CAMPAIGN & BOSS WARPS")
	_add_btn_row([
		{"text": "UNLOCK ALL 20 CHAPTERS (240★)", "color": UiFactory.COL_GOLD, "dark_text": true, "cb": _admin_unlock_all_chapters},
	])
	_add_btn_row([
		{"text": "BOSS CH.1: VALKOR", "color": UiFactory.COL_CRIMSON, "cb": _warp_battle.bind("ch1_s4")},
		{"text": "BOSS CH.12: MALAKOR", "color": UiFactory.COL_CRIMSON, "cb": _warp_battle.bind("ch12_s4")},
	])
	_add_btn_row([
		{"text": "BOSS CH.16: PYRAXION", "color": Color(1.0, 0.42, 0.18), "cb": _warp_battle.bind("ch16_s4")},
		{"text": "BOSS CH.19: SERAPHIEL", "color": UiFactory.COL_GOLD, "dark_text": true, "cb": _warp_battle.bind("ch19_s4")},
	])
	_add_btn_row([
		{"text": "✦ CH.20 FINAL: AETHELON ✦", "color": Color(1.0, 0.34, 0.56), "cb": _warp_battle.bind("ch20_s4")},
		{"text": "C-4 SOVEREIGN APEX", "color": Color(0.76, 0.24, 0.94), "cb": _warp_battle.bind("trial_rift_apex")},
	])

	# 5. 3D VFX & Story Cutscene Showcase
	_add_header("3D VFX & STORY SHOWCASE")
	_add_btn_row([
		{"text": "PLAY 3D TRANSFORMATION", "color": UiFactory.COL_GOLD, "dark_text": true, "cb": _admin_play_3d_transformation},
		{"text": "PLAY CH.20 TRUE ENDING", "color": Color(1.0, 0.34, 0.56), "cb": _admin_play_epilogue},
	])

	# 6. Missions, Daily Reset & Profiling QA
	_add_header("MISSIONS, DAILY RESET & QA")
	_add_btn_row([
		{"text": "COMPLETE ALL DAILIES", "color": UiFactory.COL_EMERALD, "dark_text": true, "cb": _admin_complete_dailies},
		{"text": "SIMULATE DAILY RESET", "color": Color(0.24, 0.34, 0.56), "cb": _admin_trigger_daily_reset},
	])
	_add_btn_row([
		{"text": "TOGGLE PERF PROFILER HUD", "color": Color(0.18, 0.28, 0.48), "cb": _admin_toggle_perf_hud},
	])


func _sync_state(toast_msg: String) -> void:
	GameEvents.currencies_changed.emit()
	GameEvents.inventory_changed.emit()
	GameState.save_now()
	GameEvents.emit_toast("[ADMIN] " + toast_msg, UiFactory.COL_GOLD)


func _admin_add_gold() -> void:
	GameState.gold += 50000
	_sync_state("Granted +50,000 Gold!")


func _admin_add_gems() -> void:
	GameState.gems += 10000
	_sync_state("Granted +10,000 Astral Gems!")


func _admin_add_tickets() -> void:
	GameState.add_item("summon_ticket", 50)
	_sync_state("Granted +50 Resonance Tickets!")


func _admin_add_rift() -> void:
	GameState.rift_tokens += 500
	_sync_state("Granted +500 Rift Tokens!")


func _admin_add_echoes() -> void:
	GameState.starlight_echoes += 200
	_sync_state("Granted +200 Starlight Echoes!")


func _admin_add_stamina() -> void:
	GameState.stamina += 100
	GameEvents.stamina_changed.emit(GameState.stamina, GameState.get_max_stamina(), 0)
	_sync_state("Granted +100 Stamina!")


func _admin_grant_all_materials() -> void:
	for item_id in ["exp_tome", "relic_dust", "skill_scroll", "awakening_orb", "stamina_potion", "essence_solar", "essence_azure", "essence_pyro", "essence_verdant", "essence_umbra"]:
		GameState.add_item(item_id, 50)
	GameState.add_item("meridian_core", 10)
	_sync_state("Added +50 of every material/essence & +10 Meridian Cores!")


func _admin_unlock_all_heroes() -> void:
	var added := 0
	var ts := int(Time.get_unix_time_from_system())
	for bp in DataRegistry.hero_list:
		if not GameState.is_hero_owned(bp.id):
			GameState._grant_hero_internal(bp.id, 100, ts)
			GameEvents.hero_unlocked.emit(bp.id)
			added += 1
		else:
			GameState.owned_heroes[bp.id]["shards"] = int(GameState.owned_heroes[bp.id]["shards"]) + 100
			GameEvents.hero_updated.emit(bp.id)
	GameState._sync_stateful_quests()
	_sync_state("All 12 Vanguards unlocked (+%d new, +100 Shards each)!" % added)


func _admin_max_active_squad() -> void:
	for hid in GameState.active_squad:
		if GameState.owned_heroes.has(hid):
			var h: Dictionary = GameState.owned_heroes[hid]
			h["level"] = GameState.MAX_HERO_LEVEL
			h["stars"] = GameState.MAX_HERO_STARS
			h["shards"] = int(h.get("shards", 0)) + 150
			h["skill_levels"] = [GameState.MAX_SKILL_LEVEL, GameState.MAX_SKILL_LEVEL, GameState.MAX_SKILL_LEVEL]
			GameState.owned_heroes[hid] = h
			GameEvents.hero_updated.emit(hid)
	GameState.commander_level = maxi(GameState.commander_level, 30)
	GameEvents.commander_leveled_up.emit(GameState.commander_level)
	_sync_state("Active Squad maxed to Lv.60 • 6★ • Skills Lv.5!")


func _admin_grant_all_relics() -> void:
	for r in DataRegistry.relic_list:
		var inst := GameState.add_relic(r.id, false)
		if not inst.is_empty():
			GameState.owned_relics[str(inst["uid"])]["level"] = GameState.MAX_RELIC_LEVEL
	GameEvents.relic_inventory_changed.emit()
	_sync_state("Granted all %d Astral & Mythic Relics at +10 MAX!" % DataRegistry.relic_list.size())


func _admin_grant_endgame_mats() -> void:
	GameState.add_item("astral_crown", 25)
	GameState.add_item("mythic_fragment", 50)
	GameState.add_item("meridian_core", 10)
	GameState.add_item("relic_dust", 150)
	GameState.gold += 50000
	_sync_state("Granted +25 Astral Crowns, +50 Mythic Frags, +10 Cores & +50K Gold!")


func _admin_max_squad_t5() -> void:
	_admin_max_active_squad()
	for hid in GameState.active_squad:
		if GameState.owned_heroes.has(hid):
			GameState.owned_heroes[hid]["transcendence"] = GameState.MAX_TRANSCENDENCE
			GameEvents.hero_updated.emit(hid)
			GameEvents.hero_transcended.emit(hid, GameState.MAX_TRANSCENDENCE)
	GameState._sync_stateful_quests()
	_sync_state("Active Squad ascended to 6★ + Apex Transcendence T5!")


func _admin_unlock_tower_30() -> void:
	GameState.tower_highest_floor = EndgameSystem.TOWER_TOTAL_FLOORS
	for fl in DataRegistry.tower_list:
		GameState.stage_stars[fl.id] = 3
	GameState._sync_stateful_quests()
	GameEvents.tower_floor_cleared.emit(30, false)
	_sync_state("Astral Tower Floors 1–30 unlocked & all 6 Milestone Chests ready!")


func _admin_open_endgame() -> void:
	request_close()
	SceneRouter.navigate_to("endgame")


func _admin_unlock_all_chapters() -> void:
	for st in DataRegistry.stage_list:
		GameState.stage_stars[st.id] = 3
	GameState.stats_counters["chapter_bosses_cleared"] = DataRegistry.TOTAL_CHAPTERS
	GameState._sync_stateful_quests()
	GameEvents.stage_cleared.emit("ch20_s4", 3, false)
	_sync_state("Unlocked all 20 Chapters (80 stages, 240/240★)!")


func _warp_battle(stage_id: String) -> void:
	request_close()
	SceneRouter.navigate_to("battle", {"stage_id": stage_id})


func _admin_fill_ults() -> void:
	var bs := SceneRouter.current_screen
	if bs != null and "engine" in bs:
		for p in bs.engine.player_units:
			if p.is_alive():
				p.energy = p.max_energy
				p.active_cooldown = 0
		if bs.has_method("_refresh_hud"):
			bs.call("_refresh_hud")
		GameEvents.emit_toast("[ADMIN] All Vanguards at 100% Ultimate Energy!", UiFactory.COL_GOLD)


func _admin_fill_overdrive() -> void:
	var bs := SceneRouter.current_screen
	if bs != null and "engine" in bs:
		bs.engine.team_link_gauge = OrbBattleEngine.TEAM_LINK_MAX
		if bs.has_method("_refresh_hud"):
			bs.call("_refresh_hud")
		GameEvents.emit_toast("[ADMIN] Team Link Meridian Overdrive 100% READY!", UiFactory.COL_CYAN)


func _admin_heal_squad() -> void:
	var bs := SceneRouter.current_screen
	if bs != null and "engine" in bs:
		for p in bs.engine.player_units:
			p.current_hp = p.max_hp
		if bs.has_method("_refresh_hud"):
			bs.call("_refresh_hud")
		GameEvents.emit_toast("[ADMIN] Squad fully restored to 100% HP!", UiFactory.COL_EMERALD)


func _admin_spawn_hazards() -> void:
	var bs := SceneRouter.current_screen
	if bs != null and "engine" in bs:
		bs.engine.board.corrupt_random_orbs(3)
		if "orb_board_view" in bs:
			bs.orb_board_view.render_snapshot(bs.engine.board.snapshot_grid())
		if bs.has_method("_refresh_hud"):
			bs.call("_refresh_hud")
		GameEvents.emit_toast("[ADMIN] Spawned 3 Corrupted Rift Hazards on board!", Color(0.84, 0.36, 1.0))


func _admin_instant_win() -> void:
	var bs := SceneRouter.current_screen
	if bs != null and "engine" in bs:
		bs.engine.current_wave_index = bs.engine.total_waves - 1
		for e in bs.engine.enemy_units:
			e.current_hp = 0
		bs.engine.enemies_defeated_count = maxi(4, bs.engine.enemies_defeated_count + 2)
		bs.engine.is_finished = true
		bs.engine.player_won = true
		request_close()
		if bs.has_method("_finish_battle"):
			bs.call("_finish_battle")


func _admin_play_3d_transformation() -> void:
	var lead_id := GameState.active_squad[0] if not GameState.active_squad.is_empty() else "kaelen_voss"
	var bp := DataRegistry.get_hero(lead_id)
	if bp == null:
		return
	var dir_scene := ResourceLoader.load("res://scenes/vfx/cinematic_director.tscn") as PackedScene
	if dir_scene == null:
		return
	var dir := dir_scene.instantiate() as CinematicDirector
	get_tree().root.add_child(dir)
	request_close()
	await dir.play_transformation_sequence(bp, "+20% ATK • +15% CRIT • ADMIN 3D SHOWCASE", 1.0)
	if is_instance_valid(dir):
		dir.queue_free()


func _admin_play_epilogue() -> void:
	request_close()
	SceneRouter.open_modal("dialogue", {"dialogue_id": "dlg_ch20_true_ending", "final_button_text": "FIN — LEGENDS ETERNAL ✦"})


func _admin_complete_dailies() -> void:
	for q in DataRegistry.quest_list:
		if q.category == "daily":
			GameState.quest_progress[q.id] = q.target_count
			GameEvents.quest_progress_updated.emit(q.id)
	_sync_state("All 8 Daily Missions marked READY to claim!")


func _admin_trigger_daily_reset() -> void:
	var fake_next_day := "2099-12-%02d" % randi_range(10, 28)
	GameState.check_daily_reset(fake_next_day)
	GameEvents.emit_toast("[ADMIN] Simulated UTC Daily Reset (%s)!" % fake_next_day, UiFactory.COL_CYAN)


func _admin_toggle_perf_hud() -> void:
	var next_v := not bool(GameState.settings.get("show_perf_overlay", false))
	GameState.update_setting("show_perf_overlay", next_v)
	GameEvents.emit_toast("Perf Profiler HUD: %s" % ("ON" if next_v else "OFF"), UiFactory.COL_CYAN)
