extends Control
## Repeatable Resource/Awakening Trials (6) & Endgame Boss Rush Challenges (4)
## with Daily 1.5x Bonus Runs, Personal Best Turn Records, Elemental Awakening Essence Stock, & 3★ Quick-Sweep.

var _show_challenges: bool = false

@onready var back_campaign_btn: Button = %BackCampaignBtn
@onready var endgame_link_btn: Button = %EndgameLinkBtn
@onready var resource_tab_btn: Button = %ResourceTabBtn
@onready var challenge_tab_btn: Button = %ChallengeTabBtn
@onready var material_bar_label: Label = %MaterialBarLabel
@onready var trial_list_box: VBoxContainer = %TrialListBox


func _ready() -> void:
	back_campaign_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_back", true)
		SceneRouter.navigate_to("campaign", {}, true)
	)
	UiFactory.style_action_button(endgame_link_btn, Color(1.0, 0.34, 0.56), false)
	endgame_link_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_confirm", true)
		SceneRouter.navigate_to("endgame")
	)
	resource_tab_btn.pressed.connect(func() -> void:
		_show_challenges = false
		AudioManager.play_sfx("ui_tap", true)
		refresh()
	)
	challenge_tab_btn.pressed.connect(func() -> void:
		_show_challenges = true
		AudioManager.play_sfx("ui_tap", true)
		refresh()
	)
	GameEvents.inventory_changed.connect(refresh)
	GameEvents.stage_cleared.connect(func(_id: String, _s: int, _fc: bool) -> void: refresh())
	GameEvents.daily_reset_occurred.connect(func(_d: String) -> void: refresh())
	refresh()


func setup(params: Dictionary) -> void:
	if params.has("challenges"):
		_show_challenges = bool(params["challenges"])
	GameState.check_daily_reset()
	refresh()


func refresh() -> void:
	UiFactory.style_action_button(resource_tab_btn, UiFactory.COL_CYAN if not _show_challenges else Color(0.14, 0.19, 0.34), not _show_challenges)
	UiFactory.style_action_button(challenge_tab_btn, UiFactory.COL_GOLD if _show_challenges else Color(0.14, 0.19, 0.34), _show_challenges)

	material_bar_label.text = "STOCK: Tomes %d • Dust %d • Scrolls %d • Orbs %d • Cores %d • Rift %d\nESSENCES: Solar %d • Azure %d • Pyro %d • Verdant %d • Umbra %d" % [
		GameState.get_item_count("exp_tome"),
		GameState.get_item_count("relic_dust"),
		GameState.get_item_count("skill_scroll"),
		GameState.get_item_count("awakening_orb"),
		GameState.get_item_count("meridian_core"),
		GameState.rift_tokens,
		GameState.get_item_count("essence_solar"),
		GameState.get_item_count("essence_azure"),
		GameState.get_item_count("essence_pyro"),
		GameState.get_item_count("essence_verdant"),
		GameState.get_item_count("essence_umbra"),
	]

	for c in trial_list_box.get_children():
		c.queue_free()

	var list := DataRegistry.get_trials_by_type(_show_challenges)
	for tr in list:
		trial_list_box.add_child(_create_trial_card(tr))


func _create_trial_card(tr: StageData) -> PanelContainer:
	var card := PanelContainer.new()
	var border := UiFactory.COL_CRIMSON if tr.is_challenge else (UiFactory.COL_GOLD if tr.stage_number >= 4 else UiFactory.COL_CYAN)
	card.add_theme_stylebox_override("panel", UiFactory.make_panel_style(UiFactory.COL_BG_CARD, border, 3 if tr.is_challenge else 2, 18, 16, 14))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.add_child(UiFactory.make_badge(tr.code, border, Color(0.05, 0.06, 0.12), 21))
	var name_lbl := UiFactory.make_label(tr.display_name, 26, Color.WHITE)
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name_lbl)
	var stars := GameState.get_stage_stars(tr.id)
	top.add_child(UiFactory.make_label(UiFactory.make_stars_string(stars, 3), 25, UiFactory.COL_GOLD))
	vb.add_child(top)

	if tr.is_challenge:
		var rem_bonus := GameState.get_challenge_remaining_bonus_runs(tr.id)
		var best_t := GameState.get_challenge_best_turns(tr.id)
		var best_str := ("BEST RECORD: %d TURNS" % best_t) if best_t > 0 else "NO RECORD YET"
		var b_col := UiFactory.COL_GOLD if rem_bonus > 0 else UiFactory.COL_MUTED
		vb.add_child(UiFactory.make_label("DAILY 1.5x BONUS RUNS: %d / %d   •   %s" % [rem_bonus, tr.daily_bonus_runs, best_str], 19, b_col))

	vb.add_child(UiFactory.make_label(tr.synopsis, 20, UiFactory.COL_MUTED, HORIZONTAL_ALIGNMENT_LEFT, true))

	var drops := "Rec.CP %d | Gold +%d • Tomes +%d • Dust +%d • Orbs +%d • Rift +%d" % [
		tr.recommended_power, tr.reward_gold, tr.drop_exp_tomes, tr.drop_relic_dust, tr.drop_awakening_orbs, tr.drop_rift_tokens
	]
	if tr.drop_essence_element >= 0 and tr.drop_essence_count > 0:
		drops += " • %s +%d" % [RpgTypes.essence_display_name(tr.drop_essence_element), tr.drop_essence_count]
	if tr.drop_meridian_cores > 0:
		drops += " • Core +%d" % tr.drop_meridian_cores
	vb.add_child(UiFactory.make_label(drops, 19, UiFactory.COL_EMERALD, HORIZONTAL_ALIGNMENT_LEFT, true))

	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 8)

	var btn := Button.new()
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0, 70)
	btn.text = "%s (%d ⚡) ▶" % ["CHALLENGE BOSS RUSH" if tr.is_challenge else "ENTER TRIAL", tr.stamina_cost]
	btn.add_theme_font_size_override("font_size", 23)
	UiFactory.style_action_button(btn, border, not tr.is_challenge)
	btn.pressed.connect(func() -> void:
		if not GameState.consume_stamina(tr.stamina_cost):
			AudioManager.play_sfx("ui_error", true)
			GameEvents.emit_toast("Need %d Stamina!" % tr.stamina_cost, UiFactory.COL_CRIMSON)
			return
		AudioManager.play_sfx("ui_confirm", true)
		SceneRouter.navigate_to("battle", {"stage_id": tr.id})
	)
	act_row.add_child(btn)

	if stars >= 3:
		var sweep_btn := Button.new()
		sweep_btn.custom_minimum_size = Vector2(180, 70)
		sweep_btn.text = "SWEEP (%d⚡)" % tr.stamina_cost
		sweep_btn.add_theme_font_size_override("font_size", 20)
		UiFactory.style_action_button(sweep_btn, UiFactory.COL_EMERALD, true)
		sweep_btn.pressed.connect(func() -> void:
			var res := GameState.sweep_stage(tr.id, 1)
			if bool(res.get("ok", false)):
				AudioManager.play_sfx("victory", true)
				GameEvents.emit_toast("Swept %s! +%d Gold & Awakening Drops!" % [tr.code, int(res["gold"])], UiFactory.COL_EMERALD)
			else:
				AudioManager.play_sfx("ui_error", true)
				GameEvents.emit_toast(str(res.get("reason", "Sweep failed.")), UiFactory.COL_CRIMSON)
		)
		act_row.add_child(sweep_btn)

	vb.add_child(act_row)
	card.add_child(vb)
	return card
