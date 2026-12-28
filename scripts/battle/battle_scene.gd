extends Control
## Complete Interactive Meridian Resonance Orb-Matching RPG Battle Scene
## with Integrated Hybrid 3D-VFX + 2D-Anime Cinematics (LayeredBackdrop + CinematicDirector).

const UNIT_CARD_SCENE := preload("res://scenes/battle/battle_unit_card.tscn")

var stage: StageData = null
var engine: OrbBattleEngine = OrbBattleEngine.new()
var unit_cards: Dictionary = {}
var selected_enemy: BattleUnit = null
var auto_battle: bool = false
var speed_mult: float = 1.0
var is_paused: bool = false
var _busy: bool = false
var _aborted: bool = false

@onready var layered_backdrop: LayeredBackdrop = %LayeredBackdrop
@onready var cinematic: CinematicDirector = %CinematicDirector
@onready var arena_root: Control = %ArenaRoot
@onready var stage_label: Label = %StageLabel
@onready var wave_label: Label = %WaveLabel
@onready var turn_label: Label = %TurnLabel
@onready var hint_btn: Button = %HintBtn
@onready var auto_btn: Button = %AutoBtn
@onready var speed_btn: Button = %SpeedBtn
@onready var battle_admin_btn: Button = %BattleAdminBtn
@onready var pause_btn: Button = %PauseBtn
@onready var banner_label: Label = %BannerLabel

@onready var enemy_row: HBoxContainer = %EnemyRow
@onready var ally_row: HBoxContainer = %AllyRow

@onready var team_link_bar: ProgressBar = %TeamLinkBar
@onready var team_overdrive_btn: Button = %TeamOverdriveBtn
@onready var board_status_label: Label = %BoardStatusLabel
@onready var orb_board_view: OrbBoardView = %OrbBoardView

@onready var pause_overlay: ColorRect = %PauseOverlay
@onready var resume_btn: Button = %ResumeBtn
@onready var retreat_btn: Button = %RetreatBtn

@onready var result_overlay: ColorRect = %ResultOverlay
@onready var result_title: Label = %ResultTitle
@onready var result_stars: Label = %ResultStars
@onready var result_details: VBoxContainer = %ResultDetails
@onready var next_stage_btn: Button = %NextStageBtn
@onready var replay_btn: Button = %ReplayBtn
@onready var return_btn: Button = %ReturnBtn


func _ready() -> void:
	cinematic.bind_backdrop(layered_backdrop)
	hint_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_tap", true)
		orb_board_view.show_hint()
	)
	auto_btn.pressed.connect(_on_toggle_auto)
	speed_btn.pressed.connect(_on_toggle_speed)
	UiFactory.style_action_button(battle_admin_btn, UiFactory.COL_GOLD, true)
	battle_admin_btn.visible = OS.is_debug_build()
	battle_admin_btn.pressed.connect(func() -> void: SceneRouter.open_modal("admin"))
	pause_btn.pressed.connect(toggle_pause)
	resume_btn.pressed.connect(toggle_pause)
	retreat_btn.pressed.connect(_on_retreat)
	team_overdrive_btn.pressed.connect(_on_team_overdrive_pressed)
	orb_board_view.swap_requested.connect(_on_orb_swap_requested)

	next_stage_btn.pressed.connect(_on_next_stage)
	replay_btn.pressed.connect(_on_replay_stage)
	return_btn.pressed.connect(_on_return_map)

	UiFactory.style_action_button(resume_btn, UiFactory.COL_GOLD, true)
	UiFactory.style_action_button(retreat_btn, UiFactory.COL_CRIMSON, false)
	UiFactory.style_action_button(next_stage_btn, UiFactory.COL_GOLD, true)
	UiFactory.style_action_button(return_btn, UiFactory.COL_CYAN, true)


func _exit_tree() -> void:
	_aborted = true
	is_paused = true


func setup(params: Dictionary) -> void:
	var stage_id := str(params.get("stage_id", "ch1_s1"))
	stage = DataRegistry.get_stage(stage_id)
	if stage == null:
		GameEvents.emit_toast("Stage not found.", UiFactory.COL_CRIMSON)
		SceneRouter.navigate_to("campaign", {}, true)
		return

	auto_battle = bool(GameState.settings.get("auto_battle_default", false))
	speed_mult = float(GameState.settings.get("battle_speed", 1))
	is_paused = false
	_busy = false
	_aborted = false
	pause_overlay.visible = false
	result_overlay.visible = false

	var ch_tint := Color(1.0, 0.78, 0.36) if stage.chapter == 1 else (Color(0.32, 0.80, 1.0) if stage.chapter == 2 else Color(0.84, 0.34, 1.0))
	if stage.chapter >= 17:
		ch_tint = Color(1.0, 0.42, 0.72)
	elif stage.chapter >= 13:
		ch_tint = Color(1.0, 0.86, 0.42)
	if stage.is_raid:
		ch_tint = Color(1.0, 0.34, 0.56)
	elif stage.is_tower:
		ch_tint = Color(0.72, 0.44, 1.0)
	layered_backdrop.set_backdrop_texture(stage.backdrop_path, ch_tint)
	stage_label.text = "%s  %s" % [stage.code, stage.display_name]
	AudioManager.play_bgm(stage.bgm_id)

	if not engine.setup_encounter(stage, GameState.active_squad):
		GameEvents.emit_toast("Could not initialize Vanguard squad.", UiFactory.COL_CRIMSON)
		SceneRouter.navigate_to("campaign", {}, true)
		return

	orb_board_view.bind_board(engine.board)
	_refresh_control_toggles()
	_rebuild_unit_cards()
	_select_default_enemy()
	_refresh_hud()

	if not stage.pre_dialogue_id.is_empty() and not bool(GameState.seen_dialogues.get(stage.pre_dialogue_id, false)):
		GameState.seen_dialogues[stage.pre_dialogue_id] = true
		GameState.save_now()
		var dlg_modal := SceneRouter.open_modal("dialogue", {"dialogue_id": stage.pre_dialogue_id})
		if dlg_modal != null and dlg_modal.has_signal("dialogue_finished"):
			await dlg_modal.dialogue_finished

	if not _aborted and auto_battle:
		_trigger_auto_step()


func toggle_pause() -> void:
	if engine.is_finished:
		return
	is_paused = not is_paused
	pause_overlay.visible = is_paused
	orb_board_view.input_locked = is_paused or _busy
	AudioManager.play_sfx("ui_tap", true)
	if not is_paused and auto_battle and not _busy:
		_trigger_auto_step()


func _on_retreat() -> void:
	_aborted = true
	is_paused = false
	AudioManager.play_sfx("ui_back", true)
	var dest := "endgame" if (stage != null and (stage.is_tower or stage.is_raid)) else ("trials" if stage != null and stage.is_trial else "campaign")
	SceneRouter.navigate_to(dest, {}, true)


func _on_toggle_auto() -> void:
	auto_battle = not auto_battle
	GameState.update_setting("auto_battle_default", auto_battle)
	_refresh_control_toggles()
	AudioManager.play_sfx("ui_tap", true)
	if auto_battle and not _busy and not is_paused and not engine.is_finished:
		_trigger_auto_step()


func _on_toggle_speed() -> void:
	speed_mult = 2.0 if speed_mult < 1.5 else 1.0
	GameState.update_setting("battle_speed", int(speed_mult))
	_refresh_control_toggles()
	AudioManager.play_sfx("ui_tap", true)


func _refresh_control_toggles() -> void:
	auto_btn.text = "AUTO: ON" if auto_battle else "AUTO: OFF"
	UiFactory.style_action_button(auto_btn, UiFactory.COL_EMERALD if auto_battle else Color(0.18, 0.24, 0.40), auto_battle)
	speed_btn.text = "2x" if speed_mult >= 1.5 else "1x"


func _rebuild_unit_cards() -> void:
	for c in enemy_row.get_children():
		c.queue_free()
	for c in ally_row.get_children():
		c.queue_free()
	unit_cards.clear()

	for e in engine.enemy_units:
		var card := UNIT_CARD_SCENE.instantiate()
		enemy_row.add_child(card)
		card.bind_unit(e)
		card.card_tapped.connect(_on_unit_card_tapped)
		unit_cards[e.uid] = card

	for p in engine.player_units:
		var card := UNIT_CARD_SCENE.instantiate()
		ally_row.add_child(card)
		card.bind_unit(p)
		card.skill_tapped.connect(_on_vanguard_skill_tapped)
		unit_cards[p.uid] = card


func _on_unit_card_tapped(u: BattleUnit) -> void:
	if not u.is_player and u.is_alive():
		selected_enemy = u
		AudioManager.play_sfx("ui_tap", true)
		_refresh_card_highlights()


func _select_default_enemy() -> void:
	if selected_enemy != null and selected_enemy.is_alive() and engine.enemy_units.has(selected_enemy):
		return
	var alive := engine.get_alive_enemies()
	selected_enemy = alive[0] if not alive.is_empty() else null


func _refresh_hud() -> void:
	if stage.is_raid:
		var r_rank := EndgameSystem.get_raid_rank_for_damage(engine.total_raid_damage)
		wave_label.text = "RAID DMG: %d [%s]" % [engine.total_raid_damage, r_rank]
		turn_label.text = "TURN %d / %d" % [engine.player_turns_taken, stage.raid_turn_limit]
	elif stage.is_tower:
		wave_label.text = "TOWER F%d • W%d/%d" % [stage.tower_floor, engine.current_wave_index + 1, engine.total_waves]
		turn_label.text = "TURN %d (3★ ≤ %d)" % [engine.player_turns_taken, stage.turn_limit_3star]
	else:
		wave_label.text = "WAVE %d / %d" % [engine.current_wave_index + 1, engine.total_waves]
		turn_label.text = "TURN %d (3★ ≤ %d)" % [engine.player_turns_taken, stage.turn_limit_3star]

	team_link_bar.max_value = OrbBattleEngine.TEAM_LINK_MAX
	team_link_bar.value = engine.team_link_gauge
	var ready_od := engine.can_trigger_team_overdrive() and not _busy
	team_overdrive_btn.disabled = not ready_od
	if ready_od:
		team_overdrive_btn.text = "✦ TEAM OVERDRIVE READY! (TAP) ✦"
		UiFactory.style_action_button(team_overdrive_btn, UiFactory.COL_GOLD, true)
	else:
		team_overdrive_btn.text = "MERIDIAN LINK: %d%%" % engine.team_link_gauge
		UiFactory.style_action_button(team_overdrive_btn, Color(0.14, 0.19, 0.34), false)

	var hazards := engine.board.count_rift_hazards()
	if hazards > 0:
		board_status_label.text = "⚠ %d RIFT HAZARD%s — Match adjacent orbs or blast to purify (+15%% Shatter DMG!)" % [hazards, "" if hazards == 1 else "S"]
		board_status_label.add_theme_color_override("font_color", Color(0.95, 0.50, 1.0))
	elif not engine.active_mutator_id.is_empty():
		var m_info := EndgameSystem.get_mutator_info(engine.active_mutator_id)
		var lead_lbl := str(engine.squad_synergy.get("leader_title", ""))
		board_status_label.text = "✦ MUTATOR: %s (%s)  •  %s" % [str(m_info.get("name", "")), str(m_info.get("short", "")), lead_lbl]
		board_status_label.add_theme_color_override("font_color", m_info.get("color", UiFactory.COL_GOLD))
	else:
		board_status_label.text = "%s" % str(engine.squad_synergy.get("summary", "SWIPE OR TAP 2 ORBS TO MATCH 3+"))
		board_status_label.add_theme_color_override("font_color", Color(0.76, 0.84, 0.98))

	orb_board_view.input_locked = _busy or is_paused or engine.is_finished
	_refresh_card_highlights()


func _refresh_card_highlights() -> void:
	_select_default_enemy()
	var allow_sk := not _busy and not is_paused and not engine.is_finished
	for uid in unit_cards.keys():
		var card = unit_cards[uid]
		if not is_instance_valid(card):
			continue
		var u: BattleUnit = card.unit
		card.set_highlights(false, u == selected_enemy, allow_sk)


# ==================== PLAYER INTERACTIONS ====================

func _on_orb_swap_requested(pos_a: Vector2i, pos_b: Vector2i) -> void:
	if _busy or is_paused or engine.is_finished:
		return
	if not engine.board.can_swap(pos_a, pos_b):
		AudioManager.play_sfx("ui_error", true)
		orb_board_view.play_invalid_swap(pos_a, pos_b)
		return
	_execute_orb_move_animated(pos_a, pos_b)


func _on_vanguard_skill_tapped(unit: BattleUnit, skill_kind: int) -> void:
	if _busy or is_paused or engine.is_finished:
		return
	var sk := unit.active_skill if skill_kind == RpgTypes.SkillKind.ACTIVE else unit.ultimate_skill
	if sk == null or not unit.can_use_skill(sk):
		AudioManager.play_sfx("ui_error", true)
		return
	_execute_vanguard_skill_animated(unit, sk)


func _on_team_overdrive_pressed() -> void:
	if _busy or is_paused or not engine.can_trigger_team_overdrive():
		return
	_execute_team_overdrive_animated()


# ==================== ANIMATED 3D+2D TURN SEQUENCES ====================

func _execute_orb_move_animated(pos_a: Vector2i, pos_b: Vector2i) -> void:
	_busy = true
	_refresh_hud()

	var res := engine.execute_orb_move(pos_a, pos_b, selected_enemy)
	if not bool(res.get("ok", false)):
		_busy = false
		_refresh_hud()
		return

	var swap_data: Dictionary = res["swap"]
	var steps: Array = swap_data.get("cascade_steps", [])

	# 1. Animate each cascade step with live 3D particle bursts & lightning on big chains / specials!
	for step in steps:
		var ch := int(step["chain"])
		var tag := str(step.get("combo_tag", ""))
		var pur := int(step.get("purified_count", 0))
		var sp_trig := int(step.get("specials_triggered", 0))
		if not tag.is_empty():
			_show_quick_banner("✦ %s ✦" % tag, UiFactory.COL_GOLD)
			AudioManager.play_sfx("ultimate")
			cinematic.play_screen_impact(UiFactory.COL_GOLD, 0.95, 0.72, true)
		elif sp_trig > 0:
			AudioManager.play_sfx("magic")
			cinematic.play_screen_impact(UiFactory.COL_CYAN, 0.80, 0.72, true)
		elif ch >= 2:
			_show_quick_banner("✦ CHAIN x%d! (+%d%% DMG) ✦" % [ch, (ch - 1) * 25], UiFactory.COL_GOLD)
			AudioManager.play_sfx("level_up")
			cinematic.play_screen_impact(UiFactory.COL_GOLD, minf(0.95, 0.42 + float(ch) * 0.14), 0.72, ch >= 3)
		else:
			AudioManager.play_sfx("ui_confirm")
		if pur > 0:
			_show_quick_banner("✦ %d RIFT HAZARD PURIFIED! (+SHATTER DMG) ✦" % pur, Color(0.86, 0.56, 1.0))
			cinematic.play_screen_impact(Color(0.86, 0.42, 1.0), 0.78, 0.65, true)
		await orb_board_view.animate_cascade_step(step, speed_mult)
		if _aborted:
			return

	if bool(res.get("elemental_convergence", false)):
		_show_quick_banner("✦ ELEMENTAL CONVERGENCE! (+20% SQUAD BURST) ✦", UiFactory.COL_CYAN)
		cinematic.play_screen_impact(UiFactory.COL_CYAN, 0.65, 0.30, false)

	if bool(swap_data.get("reshuffled", false)):
		_show_quick_banner("✦ MERIDIAN REALIGNMENT — BOARD SHUFFLED ✦", UiFactory.COL_CYAN)
		orb_board_view.render_snapshot(engine.board.snapshot_grid())

	# 2. Show Aether Orb Healing
	for hev in res.get("heal_events", []):
		var tgt: BattleUnit = hev["target"]
		if unit_cards.has(tgt.uid):
			unit_cards[tgt.uid].spawn_floating_text("+%d AETHER" % int(hev["heal"]), UiFactory.COL_EMERALD, false)
	if not res.get("heal_events", []).is_empty():
		AudioManager.play_sfx("heal")
		cinematic.play_screen_impact(UiFactory.COL_EMERALD, 0.52, 0.44, false)

	# 3. Animate Vanguard Elemental Attacks + 3D Impact Particles
	var any_crit := false
	var lead_col := UiFactory.COL_GOLD
	for aev in res.get("attack_events", []):
		var actor: BattleUnit = aev["actor"]
		var tgt: BattleUnit = aev["target"]
		var dmg := int(aev["damage"])
		var is_crit := bool(aev["is_crit"])
		var elem_mult := float(aev["elem_mult"])
		lead_col = RpgTypes.element_color(actor.element)
		if is_crit:
			any_crit = true
		if unit_cards.has(actor.uid):
			unit_cards[actor.uid].play_attack_lunge(speed_mult)
		if unit_cards.has(tgt.uid):
			var tag := " WEAK!" if elem_mult > 1.05 else (" RES" if elem_mult < 0.95 else "")
			var txt := ("CRIT -%d%s" % [dmg, tag]) if is_crit else ("-%d%s" % [dmg, tag])
			var col := UiFactory.COL_GOLD if is_crit else (Color(1.0, 0.44, 0.44) if elem_mult > 1.05 else Color.WHITE)
			unit_cards[tgt.uid].play_hit_effect(lead_col, is_crit, speed_mult)
			unit_cards[tgt.uid].spawn_floating_text(txt, col, is_crit)

	if not res.get("attack_events", []).is_empty():
		AudioManager.play_sfx("crit" if any_crit else "slash")
		if any_crit or int(res["total_chains"]) >= 2:
			cinematic.play_screen_impact(lead_col, 0.85 if any_crit else 0.55, 0.24, any_crit)
			_play_screen_shake(14.0 if any_crit else 8.0)

	_refresh_card_highlights()
	await get_tree().create_timer(0.38 / speed_mult).timeout
	if _aborted:
		return

	# 4. Boss Phase Transitions with Full 3D Rift Lightning Storm!
	for pev in res.get("boss_phase_events", []):
		AudioManager.play_sfx("ultimate")
		_play_screen_shake(18.0)
		await cinematic.play_boss_phase_sequence(pev["boss"], int(pev["phase"]), str(pev["banner"]), speed_mult)
		if _aborted:
			return
		orb_board_view.render_snapshot(engine.board.snapshot_grid())
		orb_board_view.highlight_cells(pev.get("corrupted_cells", []), Color(1.0, 0.35, 1.0))

	# 5. Enemy Countdown Turn Animations
	var e_turns: Array = res.get("enemy_turn_events", [])
	if not e_turns.is_empty():
		for et in e_turns:
			var actor: BattleUnit = et["actor"]
			var kind := str(et["kind"])
			if kind == "burn":
				if unit_cards.has(actor.uid):
					unit_cards[actor.uid].spawn_floating_text("-%d BURN" % int(et["damage"]), Color(1.0, 0.48, 0.20), false)
			elif kind == "stunned":
				if unit_cards.has(actor.uid):
					unit_cards[actor.uid].spawn_floating_text("STUNNED!", UiFactory.COL_CYAN, true)
			elif kind == "skill":
				var sk: SkillData = et["skill"]
				if sk.kind == RpgTypes.SkillKind.ULTIMATE:
					AudioManager.play_sfx("ultimate")
					await cinematic.play_ultimate_sequence(actor, sk, speed_mult)
					if _aborted:
						return
				if unit_cards.has(actor.uid):
					unit_cards[actor.uid].play_attack_lunge(speed_mult)
				for h in et.get("hits", []):
					var t: BattleUnit = h["target"]
					if not unit_cards.has(t.uid):
						continue
					if int(h.get("damage", 0)) > 0:
						unit_cards[t.uid].play_hit_effect(sk.vfx_color, bool(h.get("is_crit", false)), speed_mult)
						unit_cards[t.uid].spawn_floating_text("-%d" % int(h["damage"]), Color(1.0, 0.42, 0.46), bool(h.get("is_crit", false)))
					elif int(h.get("heal", 0)) > 0:
						unit_cards[t.uid].spawn_floating_text("+%d HP" % int(h["heal"]), UiFactory.COL_EMERALD, false)
				AudioManager.play_sfx("magic" if sk.target_scope == RpgTypes.TargetScope.ALL_ENEMIES else "slash")
				if not et.get("corrupted_cells", []).is_empty():
					orb_board_view.render_snapshot(engine.board.snapshot_grid())
			_refresh_card_highlights()
			await get_tree().create_timer(0.30 / speed_mult).timeout
			if _aborted:
				return

	await _post_action_wave_and_end_check(bool(res["wave_advanced"]), bool(res["battle_over"]))


func _execute_vanguard_skill_animated(actor: BattleUnit, skill: SkillData) -> void:
	_busy = true
	_refresh_hud()

	# First Ultimate in battle triggers full 3D+2D MERIDIAN ASCENSION TRANSFORMATION!
	var will_transform := (skill.kind == RpgTypes.SkillKind.ULTIMATE and not actor.is_awakened_form)
	if will_transform:
		var bp := DataRegistry.get_hero(actor.source_id)
		if bp != null and bool(GameState.settings.get("cut_in_enabled", true)):
			var tf_sub := "+30% ATK • +22% CRIT • T3 ASCENDED SURGE" if actor.transcendence_rank >= 3 else "+20% ATK • +15% CRIT • 3-ORB ELEMENTAL SURGE"
			await cinematic.play_transformation_sequence(bp, tf_sub, speed_mult)
			if _aborted:
				return
	elif skill.kind == RpgTypes.SkillKind.ULTIMATE:
		AudioManager.play_sfx("ultimate")
		await cinematic.play_ultimate_sequence(actor, skill, speed_mult)
		if _aborted:
			return
	else:
		cinematic.play_screen_impact(RpgTypes.element_color(skill.element), 0.62, 0.30, false)

	if unit_cards.has(actor.uid):
		unit_cards[actor.uid].play_attack_lunge(speed_mult)

	var res := engine.execute_vanguard_skill(actor, skill, selected_enemy)
	if not bool(res.get("ok", false)):
		_busy = false
		_refresh_hud()
		return

	var any_dmg := false
	var any_heal := false
	for ev in res.get("events", []):
		var tgt: BattleUnit = ev["target"]
		var card = unit_cards.get(tgt.uid, null)
		if int(ev["damage"]) > 0:
			any_dmg = true
			if card != null:
				card.play_hit_effect(skill.vfx_color, bool(ev["is_crit"]), speed_mult)
				var txt := ("CRIT -%d" % int(ev["damage"])) if bool(ev["is_crit"]) else ("-%d" % int(ev["damage"]))
				card.spawn_floating_text(txt, UiFactory.COL_GOLD if bool(ev["is_crit"]) else Color.WHITE, bool(ev["is_crit"]))
		if int(ev["heal"]) > 0:
			any_heal = true
			if card != null:
				card.spawn_floating_text("+%d HP" % int(ev["heal"]), UiFactory.COL_EMERALD, false)
		if int(ev["shield_granted"]) > 0 and card != null:
			card.spawn_floating_text("+%d SHLD" % int(ev["shield_granted"]), UiFactory.COL_CYAN, false)
		if int(ev["status_applied"]) != RpgTypes.StatusEffectType.NONE and card != null:
			card.spawn_floating_text(RpgTypes.status_short_name(int(ev["status_applied"])), RpgTypes.status_color(int(ev["status_applied"])), false)

	AudioManager.play_sfx("magic" if any_dmg else ("heal" if any_heal else "ui_confirm"))
	if skill.kind == RpgTypes.SkillKind.ULTIMATE:
		_play_screen_shake(18.0)

	var conv: Array = res.get("converted_orbs", [])
	if not conv.is_empty():
		orb_board_view.render_snapshot(engine.board.snapshot_grid())
		orb_board_view.highlight_cells(conv, RpgTypes.element_color(actor.element))

	for pev in res.get("boss_phase_events", []):
		AudioManager.play_sfx("ultimate")
		await cinematic.play_boss_phase_sequence(pev["boss"], int(pev["phase"]), str(pev["banner"]), speed_mult)
		if _aborted:
			return
		orb_board_view.render_snapshot(engine.board.snapshot_grid())

	_refresh_card_highlights()
	await get_tree().create_timer(0.36 / speed_mult).timeout
	await _post_action_wave_and_end_check(bool(res["wave_advanced"]), bool(res["battle_over"]))


func _execute_team_overdrive_animated() -> void:
	_busy = true
	_refresh_hud()
	AudioManager.play_sfx("ultimate")
	await cinematic.play_team_overdrive_sequence(engine.get_alive_players(), speed_mult)
	if _aborted:
		return

	var res := engine.execute_team_overdrive()
	if not bool(res.get("ok", false)):
		_busy = false
		_refresh_hud()
		return

	_play_screen_shake(22.0)
	for h in res.get("hit_events", []):
		var tgt: BattleUnit = h["target"]
		if unit_cards.has(tgt.uid):
			unit_cards[tgt.uid].play_hit_effect(UiFactory.COL_GOLD, true, speed_mult)
			unit_cards[tgt.uid].spawn_floating_text("LINK -%d" % int(h["damage"]), UiFactory.COL_GOLD, true)

	orb_board_view.render_snapshot(engine.board.snapshot_grid())
	if not res.get("converted_orbs", []).is_empty():
		orb_board_view.highlight_cells(res["converted_orbs"], UiFactory.COL_GOLD)

	for pev in res.get("boss_phase_events", []):
		await cinematic.play_boss_phase_sequence(pev["boss"], int(pev["phase"]), str(pev["banner"]), speed_mult)
		if _aborted:
			return
		orb_board_view.render_snapshot(engine.board.snapshot_grid())

	_refresh_card_highlights()
	await get_tree().create_timer(0.42 / speed_mult).timeout
	await _post_action_wave_and_end_check(bool(res["wave_advanced"]), bool(res["battle_over"]))


func _post_action_wave_and_end_check(wave_advanced: bool, battle_over: bool) -> void:
	if _aborted:
		return
	if wave_advanced:
		cinematic.play_screen_impact(UiFactory.COL_GOLD, 0.72, 0.30, true)
		await _play_blocking_banner("✦ WAVE %d / %d — REINFORCEMENTS! ✦" % [engine.current_wave_index + 1, engine.total_waves])
		_rebuild_unit_cards()
		_select_default_enemy()
		orb_board_view.render_snapshot(engine.board.snapshot_grid())

	_busy = false
	_refresh_hud()

	if battle_over or engine.is_finished:
		_finish_battle()
	elif auto_battle and not is_paused:
		_trigger_auto_step()


func _trigger_auto_step() -> void:
	await get_tree().create_timer(0.28 / speed_mult).timeout
	if not auto_battle or _busy or is_paused or _aborted or engine.is_finished:
		return
	var plan := engine.choose_auto_action(selected_enemy)
	match str(plan.get("action", "")):
		"overdrive":
			_execute_team_overdrive_animated()
		"skill":
			_execute_vanguard_skill_animated(plan["unit"], plan["skill"])
		"orb_swap":
			var mv: Dictionary = plan.get("move", {})
			if mv.has("a") and mv.has("b"):
				_execute_orb_move_animated(mv["a"], mv["b"])


# ==================== BANNERS, SHAKE & REWARD SUMMARY ====================

func _show_quick_banner(text: String, col: Color) -> void:
	banner_label.text = text
	banner_label.add_theme_color_override("font_color", col)
	banner_label.visible = true
	banner_label.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(0.75 / speed_mult)
	tw.tween_property(banner_label, "modulate:a", 0.0, 0.25 / speed_mult)
	tw.tween_callback(func() -> void: banner_label.visible = false)


func _play_blocking_banner(text: String) -> void:
	banner_label.text = text
	banner_label.add_theme_color_override("font_color", UiFactory.COL_GOLD)
	banner_label.visible = true
	banner_label.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(banner_label, "modulate:a", 1.0, 0.16 / speed_mult)
	tw.tween_interval(0.70 / speed_mult)
	tw.tween_property(banner_label, "modulate:a", 0.0, 0.20 / speed_mult)
	await tw.finished
	banner_label.visible = false


func _play_screen_shake(strength: float) -> void:
	if not bool(GameState.settings.get("screen_shake_enabled", true)):
		return
	var orig := arena_root.position
	var tw := create_tween()
	tw.tween_property(arena_root, "position", orig + Vector2(-strength, strength * 0.4), 0.04)
	tw.tween_property(arena_root, "position", orig + Vector2(strength, -strength * 0.4), 0.04)
	tw.tween_property(arena_root, "position", orig, 0.05)


func _finish_battle() -> void:
	orb_board_view.input_locked = true
	for c in result_details.get_children():
		c.queue_free()

	var metrics := {
		"turns_taken": engine.player_turns_taken,
		"max_chain": engine.max_chain_achieved,
		"hazards_purified": engine.total_hazards_purified,
		"transformations": engine.transformations_triggered,
		"overdrives": engine.overdrives_triggered,
	}

	if stage.is_raid:
		var raid_rew := GameState.record_raid_result(stage, engine.total_raid_damage, engine.enemies_defeated_count, null, metrics)
		AudioManager.play_sfx("victory")
		var r_rank := str(raid_rew["raid_rank"])
		result_title.text = "✦ RAID COMPLETE — RANK %s ✦" % r_rank
		result_title.add_theme_color_override("font_color", Color(1.0, 0.34, 0.56) if r_rank in ["S", "SS", "SSS"] else UiFactory.COL_GOLD)
		result_stars.text = "TOTAL DAMAGE: %d" % int(raid_rew["total_damage"])
		result_stars.visible = true

		var rec_tag := "  ★ NEW PERSONAL BEST! ★" if bool(raid_rew.get("is_new_record", false)) else ""
		_add_result_line("Best Record: %d%s" % [int(raid_rew["best_damage"]), rec_tag], UiFactory.COL_CYAN)
		_add_result_line("Turns: %d / %d  •  Max Chain: x%d  •  Overdrives: %d" % [
			engine.player_turns_taken, stage.raid_turn_limit, engine.max_chain_achieved, engine.overdrives_triggered
		], UiFactory.COL_MUTED)
		_add_result_line("+%d Gold   |   +%d Rift Tokens" % [int(raid_rew["gold"]), int(raid_rew["rift_tokens"])], UiFactory.COL_GOLD)
		var r_items: Dictionary = raid_rew.get("items", {})
		if not r_items.is_empty():
			var parts: PackedStringArray = PackedStringArray()
			for k in r_items.keys():
				parts.append("%s x%d" % [str(k).replace("_", " ").capitalize(), int(r_items[k])])
			_add_result_line("Raid Spoils: " + ", ".join(parts), Color(1.0, 0.58, 0.74))
		_add_result_line("Claim C -> SSS Damage Tier Chests in the Endgame Citadel!", UiFactory.COL_EMERALD)
		next_stage_btn.visible = false
	elif engine.player_won:
		var stars := engine.evaluate_stars()
		var reward := GameState.record_stage_victory(stage, stars, engine.enemies_defeated_count, null, metrics)
		AudioManager.play_sfx("victory")

		if bool(reward["first_clear"]) and not stage.post_dialogue_id.is_empty():
			var dlg := SceneRouter.open_modal("dialogue", {"dialogue_id": stage.post_dialogue_id, "final_button_text": "CONTINUE ▶"})
			if dlg != null and dlg.has_signal("dialogue_finished"):
				await dlg.dialogue_finished

		if stage.is_tower:
			result_title.text = "✦ TOWER APEX CONQUERED! ✦" if stage.tower_floor >= EndgameSystem.TOWER_TOTAL_FLOORS else "✦ FLOOR %d CONQUERED! ✦" % stage.tower_floor
		elif stage.id == "ch20_s4":
			result_title.text = "✦ THE END — LEGENDS ETERNAL! ✦"
		elif stage.id == "ch12_s4":
			result_title.text = "✦ ACT IV CLEARED — ACT V UNLOCKED! ✦"
		else:
			result_title.text = "VICTORY!"
		result_title.add_theme_color_override("font_color", UiFactory.COL_GOLD)
		result_stars.text = UiFactory.make_stars_string(stars, 3)
		result_stars.visible = true

		_add_result_line("Turns: %d (3★ ≤ %d)  •  Max Chain: x%d  •  Hazards Purified: %d" % [
			engine.player_turns_taken, stage.turn_limit_3star, engine.max_chain_achieved, engine.total_hazards_purified
		], UiFactory.COL_MUTED)
		var bonus_tag := "  [DAILY 1.5x BONUS!]" if bool(reward.get("daily_bonus", false)) else ""
		_add_result_line("+%d Gold   |   +%d Rift Tokens%s" % [int(reward["gold"]), int(reward["rift_tokens"]), bonus_tag], UiFactory.COL_GOLD)
		if int(reward["gems"]) > 0:
			_add_result_line("FIRST CLEAR BONUS: +%d Earned Astral Gems!" % int(reward["gems"]), UiFactory.COL_CYAN)
		var unlocked_hid := str(reward.get("unlocked_hero_id", ""))
		if not unlocked_hid.is_empty():
			var u_bp := DataRegistry.get_hero(unlocked_hid)
			if u_bp != null:
				_add_result_line("★ STORY VANGUARD UNLOCKED: [%s] %s! ★" % [RpgTypes.rarity_name(u_bp.rarity), u_bp.display_name], RpgTypes.rarity_color(u_bp.rarity))
		var bonus_hid := str(reward.get("bonus_hero_id", ""))
		if not bonus_hid.is_empty():
			var b_bp := DataRegistry.get_hero(bonus_hid)
			if b_bp != null:
				_add_result_line("★ BONUS SHARDS: %s +%d Shards & +15 Starlight Echoes!" % [b_bp.display_name, int(reward.get("bonus_hero_shards", 0))], UiFactory.COL_GOLD)
		_add_result_line("Commander EXP +%d   |   Squad EXP +%d" % [int(reward["commander_exp"]), int(reward["hero_exp"])], UiFactory.COL_EMERALD)
		if bool(reward["commander_leveled"]):
			_add_result_line("★ COMMANDER LEVEL UP! Now Lv.%d (+30 Stamina)" % GameState.commander_level, UiFactory.COL_GOLD)
		var items_dict: Dictionary = reward.get("items", {})
		if not items_dict.is_empty():
			var parts: PackedStringArray = PackedStringArray()
			for k in items_dict.keys():
				parts.append("%s x%d" % [str(k).replace("_", " ").capitalize(), int(items_dict[k])])
			_add_result_line("Drops: " + ", ".join(parts), Color(0.92, 0.94, 1.0))
		for rel in reward.get("relics", []):
			var r_data := DataRegistry.get_relic(str(rel["relic_id"]))
			if r_data != null:
				_add_result_line("★ RELIC FOUND: %s (%s)" % [r_data.display_name, RpgTypes.relic_rarity_name(r_data.rarity)], RpgTypes.relic_rarity_color(r_data.rarity))

		next_stage_btn.visible = _find_next_stage() != null
	else:
		AudioManager.play_sfx("defeat")
		result_title.text = "DEFEAT"
		result_title.add_theme_color_override("font_color", UiFactory.COL_CRIMSON)
		result_stars.visible = false
		_add_result_line("Your Vanguard squad fell on Wave %d / %d." % [engine.current_wave_index + 1, engine.total_waves], UiFactory.COL_MUTED)
		_add_result_line("Tip: Match Aether (pink) orbs to heal, purify Boss Rift Hazards, and unleash Team Overdrive!", UiFactory.COL_GOLD)
		next_stage_btn.visible = false

	result_overlay.visible = true


func _add_result_line(text: String, col: Color) -> void:
	result_details.add_child(UiFactory.make_label(text, 24, col, HORIZONTAL_ALIGNMENT_CENTER, true))


func _find_next_stage() -> StageData:
	if stage == null or stage.is_trial or stage.is_raid:
		return null
	if stage.is_tower:
		var nxt_floor := DataRegistry.get_tower_floor(stage.tower_floor + 1)
		if nxt_floor != null and GameState.is_tower_floor_unlocked(nxt_floor.tower_floor):
			return nxt_floor
		return null
	var idx := DataRegistry.stage_list.find(stage)
	if idx >= 0 and idx + 1 < DataRegistry.stage_list.size():
		var candidate := DataRegistry.stage_list[idx + 1]
		if GameState.is_stage_unlocked(candidate.id):
			return candidate
	return null


func _on_next_stage() -> void:
	var nxt := _find_next_stage()
	if nxt == null:
		return
	if not GameState.consume_stamina(nxt.stamina_cost):
		AudioManager.play_sfx("ui_error", true)
		GameEvents.emit_toast("Need %d Stamina!" % nxt.stamina_cost, UiFactory.COL_CRIMSON)
		return
	SceneRouter.navigate_to("battle", {"stage_id": nxt.id}, false)


func _on_replay_stage() -> void:
	if stage == null:
		return
	if not GameState.consume_stamina(stage.stamina_cost):
		AudioManager.play_sfx("ui_error", true)
		GameEvents.emit_toast("Need %d Stamina!" % stage.stamina_cost, UiFactory.COL_CRIMSON)
		return
	SceneRouter.navigate_to("battle", {"stage_id": stage.id}, false)


func _on_return_map() -> void:
	AudioManager.play_sfx("ui_confirm", true)
	var dest := "endgame" if (stage != null and (stage.is_tower or stage.is_raid)) else ("trials" if stage != null and stage.is_trial else "campaign")
	SceneRouter.navigate_to(dest, {}, true)
