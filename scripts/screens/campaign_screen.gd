extends Control
## Complete 12-Chapter Story Campaign Map (48 playable missions across 4 Story Acts),
## with Claimable Chapter Star Milestone Chests (4★/8★/12★), Story Hero Unlock Badges,
## Awakening Material Drop Previews, Cutscene Replay, and 3★ Quick-Sweep.

var _current_chapter: int = 1

@onready var act_title_label: Label = %ActTitleLabel
@onready var chapter_scroll: ScrollContainer = %ChapterScroll
@onready var chapter_row: HBoxContainer = %ChapterRow
@onready var trials_switch_btn: Button = %TrialsSwitchBtn
@onready var chapter_banner_bg: TextureRect = %ChapterBannerBg
@onready var chapter_title_label: Label = %ChapterTitleLabel
@onready var chapter_stars_label: Label = %ChapterStarsLabel
@onready var chest_row: HBoxContainer = %ChestRow
@onready var stage_list_box: VBoxContainer = %StageListBox


func _ready() -> void:
	UiFactory.style_action_button(trials_switch_btn, UiFactory.COL_CYAN, true)
	trials_switch_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_tap", true)
		SceneRouter.navigate_to("trials")
	)
	_build_chapter_tabs()
	GameEvents.stage_cleared.connect(func(_id: String, _st: int, _fc: bool) -> void: refresh())
	GameEvents.chapter_chest_claimed.connect(func(_c: int, _t: int) -> void: refresh())
	_select_highest_unlocked_chapter()
	refresh()


func setup(params: Dictionary) -> void:
	if params.has("chapter"):
		_current_chapter = clampi(int(params["chapter"]), 1, DataRegistry.TOTAL_CHAPTERS)
	refresh()


func _select_highest_unlocked_chapter() -> void:
	var best := 1
	for ch in range(1, DataRegistry.TOTAL_CHAPTERS + 1):
		if GameState.is_chapter_unlocked(ch):
			best = ch
	_current_chapter = best


func _build_chapter_tabs() -> void:
	for c in chapter_row.get_children():
		c.queue_free()
	for ch in range(1, DataRegistry.TOTAL_CHAPTERS + 1):
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(146, 62)
		btn.text = "CH.%d" % ch
		btn.add_theme_font_size_override("font_size", 20)
		btn.set_meta("chapter", ch)
		btn.pressed.connect(func() -> void:
			_current_chapter = ch
			AudioManager.play_sfx("ui_tap", true)
			refresh()
		)
		chapter_row.add_child(btn)


func refresh() -> void:
	act_title_label.text = "%s  •  TOTAL ★ %d / %d" % [
		DataRegistry.get_chapter_act_name(_current_chapter),
		GameState.get_total_campaign_stars(),
		GameState.get_max_campaign_stars(),
	]

	for btn in chapter_row.get_children():
		if btn is Button:
			var ch := int(btn.get_meta("chapter"))
			var st_info := GameState.get_chapter_stars(ch)
			var unlocked := GameState.is_chapter_unlocked(ch)
			var lock_prefix := "" if unlocked else "🔒"
			btn.text = "%sCH.%d ★%d/%d" % [lock_prefix, ch, int(st_info["earned"]), int(st_info["total"])]
			if ch == _current_chapter:
				UiFactory.style_action_button(btn, UiFactory.COL_GOLD, true)
			elif unlocked:
				UiFactory.style_action_button(btn, Color(0.14, 0.20, 0.36), false)
			else:
				UiFactory.style_action_button(btn, Color(0.09, 0.11, 0.20), false)

	var stages := DataRegistry.get_stages_by_chapter(_current_chapter)
	chapter_title_label.text = DataRegistry.get_chapter_title(_current_chapter)
	var ch_stars := GameState.get_chapter_stars(_current_chapter)
	var ch_el := DataRegistry.get_chapter_element(_current_chapter)
	chapter_stars_label.text = "CHAPTER ★ %d / %d  •  DROPS: %s  •  SQUAD CP: %d" % [
		int(ch_stars["earned"]), int(ch_stars["total"]),
		RpgTypes.essence_display_name(ch_el).to_upper(),
		GameState.get_squad_power(),
	]
	if not stages.is_empty() and ResourceLoader.exists(stages[0].backdrop_path):
		chapter_banner_bg.texture = ResourceLoader.load(stages[0].backdrop_path) as Texture2D

	_rebuild_chapter_chests()

	for c in stage_list_box.get_children():
		c.queue_free()
	for st in stages:
		stage_list_box.add_child(_create_stage_card(st))
	call_deferred("_scroll_to_active_chapter")


func _scroll_to_active_chapter() -> void:
	if chapter_scroll != null and is_inside_tree():
		for btn in chapter_row.get_children():
			if btn is Button and int(btn.get_meta("chapter")) == _current_chapter:
				var center_x := int(btn.position.x + btn.size.x * 0.5 - chapter_scroll.size.x * 0.5)
				chapter_scroll.scroll_horizontal = maxi(0, center_x)
				return


func _rebuild_chapter_chests() -> void:
	for c in chest_row.get_children():
		c.queue_free()
	for th in [4, 8, 12]:
		var claimed := GameState.is_chapter_chest_claimed(_current_chapter, th)
		var ready := GameState.can_claim_chapter_chest(_current_chapter, th)
		var rew := GameState.get_chapter_chest_rewards(_current_chapter, th)
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 62)
		btn.add_theme_font_size_override("font_size", 18)
		if claimed:
			btn.text = "★%d CHEST ✓" % th
			btn.disabled = true
		elif ready:
			btn.text = "CLAIM ★%d (+%d💎)" % [th, int(rew["gems"])]
			UiFactory.style_action_button(btn, UiFactory.COL_EMERALD, true)
			btn.pressed.connect(func() -> void:
				var r := GameState.claim_chapter_chest(_current_chapter, th)
				if bool(r.get("ok", false)):
					AudioManager.play_sfx("level_up", true)
					GameEvents.emit_toast("Ch.%d ★%d Chest: +%d Gems, +%d Gold, +%d %s!" % [
						_current_chapter, th, int(r["gems"]), int(r["gold"]), int(r["essence_count"]),
						RpgTypes.essence_display_name(int(r["essence_element"]))
					], UiFactory.COL_EMERALD)
			)
		else:
			btn.text = "★%d CHEST (+%d💎)" % [th, int(rew["gems"])]
			UiFactory.style_action_button(btn, Color(0.11, 0.14, 0.25), false)
			btn.disabled = true
		chest_row.add_child(btn)


func _create_stage_card(st: StageData) -> PanelContainer:
	var unlocked := GameState.is_stage_unlocked(st.id)
	var stars := GameState.get_stage_stars(st.id)
	var is_boss_stage := (st.stage_number == 4)
	var border_col := UiFactory.COL_CRIMSON if is_boss_stage else (UiFactory.COL_GOLD if stars == 3 else (UiFactory.COL_CYAN if unlocked else Color(0.24, 0.28, 0.38)))

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiFactory.make_panel_style(UiFactory.COL_BG_CARD, border_col, 3 if is_boss_stage else 2, 18, 16, 14))
	if not unlocked:
		card.modulate = Color(0.62, 0.65, 0.74, 0.85)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	top.add_child(UiFactory.make_badge(st.code, UiFactory.COL_CRIMSON if is_boss_stage else UiFactory.COL_GOLD, Color(0.05, 0.06, 0.12), 21))
	var title := UiFactory.make_label(st.display_name, 26, Color.WHITE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	top.add_child(UiFactory.make_label(UiFactory.make_stars_string(stars, 3), 26, UiFactory.COL_GOLD))
	vb.add_child(top)

	vb.add_child(UiFactory.make_label(st.synopsis, 21, UiFactory.COL_MUTED, HORIZONTAL_ALIGNMENT_LEFT, true))

	# Story Hero Unlock / Essence Drop Strip
	if not st.first_clear_hero_id.is_empty():
		var u_bp := DataRegistry.get_hero(st.first_clear_hero_id)
		if u_bp != null:
			var already_owned := GameState.is_hero_owned(u_bp.id)
			var unlock_txt := ""
			if stars > 0:
				unlock_txt = "✓ STORY ALLY REWARD CLAIMED: [%s] %s" % [RpgTypes.rarity_name(u_bp.rarity), u_bp.display_name]
			elif already_owned:
				var sh := st.first_clear_hero_shards if st.first_clear_hero_shards > 0 else (40 if u_bp.rarity == RpgTypes.Rarity.SSR else 30)
				unlock_txt = "★ 1ST CLEAR: +%d %s SHARDS + 15 ECHOES!" % [sh, u_bp.display_name.to_upper()]
			else:
				unlock_txt = "★ 1ST CLEAR UNLOCKS VANGUARD: [%s] %s!" % [RpgTypes.rarity_name(u_bp.rarity), u_bp.display_name.to_upper()]
			vb.add_child(UiFactory.make_label(unlock_txt, 20, RpgTypes.rarity_color(u_bp.rarity), HORIZONTAL_ALIGNMENT_LEFT, true))

	var cp_col := UiFactory.COL_EMERALD if GameState.get_squad_power() >= st.recommended_power else UiFactory.COL_GOLD
	var meta_text := "Waves: %d • Lv.%d • Rec.CP: %d • Gold +%d" % [st.waves.size(), st.enemy_level, st.recommended_power, st.reward_gold]
	if st.drop_essence_element >= 0 and st.drop_essence_count > 0:
		meta_text += " • %s +%d" % [RpgTypes.essence_display_name(st.drop_essence_element), st.drop_essence_count]
	if st.drop_awakening_orbs > 0:
		meta_text += " • Orbs +%d" % st.drop_awakening_orbs
	if st.drop_meridian_cores > 0:
		meta_text += " • Core +%d" % st.drop_meridian_cores
	if stars == 0:
		meta_text += " • 1st Clear: +%d💎" % st.first_clear_gems
	vb.add_child(UiFactory.make_label(meta_text, 19, cp_col, HORIZONTAL_ALIGNMENT_LEFT, true))

	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 8)

	var btn := Button.new()
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0, 70)
	btn.add_theme_font_size_override("font_size", 24)
	if unlocked:
		btn.text = "DEPLOY (%d ⚡) ▶" % st.stamina_cost
		UiFactory.style_action_button(btn, UiFactory.COL_CRIMSON if is_boss_stage else UiFactory.COL_GOLD, not is_boss_stage)
		btn.pressed.connect(func() -> void: _deploy_stage(st))
	else:
		btn.text = "LOCKED — CLEAR PREVIOUS STAGE"
		btn.disabled = true
	action_row.add_child(btn)

	if stars >= 3:
		var sweep_btn := Button.new()
		sweep_btn.custom_minimum_size = Vector2(180, 70)
		sweep_btn.text = "SWEEP (%d⚡)" % st.stamina_cost
		sweep_btn.add_theme_font_size_override("font_size", 20)
		UiFactory.style_action_button(sweep_btn, UiFactory.COL_EMERALD, true)
		sweep_btn.pressed.connect(func() -> void: _sweep_stage(st))
		action_row.add_child(sweep_btn)

	if unlocked and (not st.pre_dialogue_id.is_empty() or (stars > 0 and not st.post_dialogue_id.is_empty())):
		var story_btn := Button.new()
		story_btn.custom_minimum_size = Vector2(130, 70)
		story_btn.text = "STORY"
		story_btn.add_theme_font_size_override("font_size", 20)
		UiFactory.style_action_button(story_btn, Color(0.24, 0.32, 0.56), false)
		story_btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_tap", true)
			var dlg_id := st.post_dialogue_id if (stars > 0 and not st.post_dialogue_id.is_empty()) else st.pre_dialogue_id
			SceneRouter.open_modal("dialogue", {"dialogue_id": dlg_id, "final_button_text": "CLOSE STORY ▶"})
		)
		action_row.add_child(story_btn)

	vb.add_child(action_row)
	card.add_child(vb)
	return card


func _deploy_stage(st: StageData) -> void:
	if not GameState.consume_stamina(st.stamina_cost):
		AudioManager.play_sfx("ui_error", true)
		GameEvents.emit_toast("Need %d Stamina! Tap + on the top bar or visit Shop." % st.stamina_cost, UiFactory.COL_CRIMSON)
		return
	AudioManager.play_sfx("ui_confirm", true)
	SceneRouter.navigate_to("battle", {"stage_id": st.id})


func _sweep_stage(st: StageData) -> void:
	var res := GameState.sweep_stage(st.id, 1)
	if bool(res.get("ok", false)):
		AudioManager.play_sfx("victory", true)
		GameEvents.emit_toast("Swept %s! +%d Gold, +%d Rift Tokens & Materials!" % [st.code, int(res["gold"]), int(res["rift_tokens"])], UiFactory.COL_EMERALD)
	else:
		AudioManager.play_sfx("ui_error", true)
		GameEvents.emit_toast(str(res.get("reason", "Sweep failed.")), UiFactory.COL_CRIMSON)
