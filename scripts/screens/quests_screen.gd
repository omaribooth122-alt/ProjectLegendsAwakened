extends Control
## Daily Missions (with UTC calendar-day reset & 25/50/75/100 Activity Chests),
## 12-Chapter Story Milestones, and 16 Permanent Commander Achievements.

var _category: String = "daily"

@onready var daily_tab_btn: Button = %DailyTabBtn
@onready var mile_tab_btn: Button = %MileTabBtn
@onready var ach_tab_btn: Button = %AchTabBtn
@onready var daily_header_panel: PanelContainer = %DailyHeaderPanel
@onready var daily_info_label: Label = %DailyInfoLabel
@onready var daily_activity_bar: ProgressBar = %DailyActivityBar
@onready var daily_chest_row: HBoxContainer = %DailyChestRow
@onready var claim_all_btn: Button = %ClaimAllBtn
@onready var back_home_btn: Button = %BackHomeBtn
@onready var quest_list_box: VBoxContainer = %QuestListBox


func _ready() -> void:
	daily_tab_btn.pressed.connect(func() -> void:
		_category = "daily"
		AudioManager.play_sfx("ui_tap", true)
		refresh()
	)
	mile_tab_btn.pressed.connect(func() -> void:
		_category = "milestone"
		AudioManager.play_sfx("ui_tap", true)
		refresh()
	)
	ach_tab_btn.pressed.connect(func() -> void:
		_category = "achievement"
		AudioManager.play_sfx("ui_tap", true)
		refresh()
	)
	claim_all_btn.pressed.connect(_on_claim_all)
	back_home_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_back", true)
		SceneRouter.navigate_to("home", {}, true)
	)
	GameEvents.quest_progress_updated.connect(func(_q: String) -> void: refresh())
	GameEvents.quest_claimed.connect(func(_q: String) -> void: refresh())
	GameEvents.daily_reset_occurred.connect(func(_d: String) -> void: refresh())
	refresh()


func setup(params: Dictionary) -> void:
	if params.has("category"):
		_category = str(params["category"])
	GameState.check_daily_reset()
	refresh()


func refresh() -> void:
	var c_daily := GameState.get_claimable_quest_count("daily")
	var c_mile := GameState.get_claimable_quest_count("milestone")
	var c_ach := GameState.get_claimable_quest_count("achievement")

	daily_tab_btn.text = "DAILY%s" % (" (%d)" % c_daily if c_daily > 0 else "")
	mile_tab_btn.text = "MILESTONES%s" % (" (%d)" % c_mile if c_mile > 0 else "")
	ach_tab_btn.text = "ACHIEVEMENTS%s" % (" (%d)" % c_ach if c_ach > 0 else "")

	UiFactory.style_action_button(daily_tab_btn, UiFactory.COL_GOLD if _category == "daily" else Color(0.14, 0.19, 0.34), _category == "daily")
	UiFactory.style_action_button(mile_tab_btn, UiFactory.COL_GOLD if _category == "milestone" else Color(0.14, 0.19, 0.34), _category == "milestone")
	UiFactory.style_action_button(ach_tab_btn, UiFactory.COL_GOLD if _category == "achievement" else Color(0.14, 0.19, 0.34), _category == "achievement")

	_refresh_header_panel()

	var claimable := GameState.get_claimable_quest_count()
	claim_all_btn.disabled = (claimable == 0)
	claim_all_btn.text = "CLAIM ALL READY (%d)" % claimable
	if claimable > 0:
		UiFactory.style_action_button(claim_all_btn, UiFactory.COL_EMERALD, true)
	else:
		UiFactory.style_action_button(claim_all_btn, Color(0.14, 0.19, 0.34), false)

	for c in quest_list_box.get_children():
		c.queue_free()

	for q in DataRegistry.quest_list:
		if q.category != _category:
			continue
		quest_list_box.add_child(_create_quest_card(q))


func _refresh_header_panel() -> void:
	if _category == "daily":
		daily_header_panel.visible = true
		daily_activity_bar.visible = true
		daily_chest_row.visible = true
		daily_info_label.text = "DAILY ACTIVITY: %d / 100 PTS  •  DAY %s (UTC RESET)" % [
			GameState.daily_activity_points, GameState.daily_reset_day_key
		]
		daily_activity_bar.max_value = 100
		daily_activity_bar.value = mini(100, GameState.daily_activity_points)
		for c in daily_chest_row.get_children():
			c.queue_free()
		for th in [25, 50, 75, 100]:
			var claimed := GameState.is_daily_chest_claimed(th)
			var ready := GameState.can_claim_daily_chest(th)
			var rew := GameState.get_daily_chest_rewards(th)
			var btn := Button.new()
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.custom_minimum_size = Vector2(0, 56)
			btn.add_theme_font_size_override("font_size", 17)
			if claimed:
				btn.text = "%dpt ✓" % th
				btn.disabled = true
			elif ready:
				btn.text = "CLAIM %dpt!" % th
				UiFactory.style_action_button(btn, UiFactory.COL_EMERALD, true)
				btn.pressed.connect(func() -> void:
					var r := GameState.claim_daily_chest(th)
					if bool(r.get("ok", false)):
						AudioManager.play_sfx("level_up", true)
						GameEvents.emit_toast("Daily %dpt Chest: +%d Gems, +%d Gold!" % [th, int(r["gems"]), int(r["gold"])], UiFactory.COL_EMERALD)
				)
			else:
				btn.text = "%dpt (+%d💎)" % [th, int(rew["gems"])]
				UiFactory.style_action_button(btn, Color(0.11, 0.14, 0.25), false)
				btn.disabled = true
			daily_chest_row.add_child(btn)
	elif _category == "achievement":
		daily_header_panel.visible = true
		daily_activity_bar.visible = true
		daily_chest_row.visible = false
		var summ := GameState.get_achievement_points_summary()
		daily_info_label.text = "COMMANDER ACHIEVEMENT SCORE: %d / %d PTS  •  COMPLETED: %d / %d" % [
			int(summ["earned_points"]), int(summ["total_points"]),
			int(summ["claimed_count"]), int(summ["total_count"]),
		]
		daily_activity_bar.max_value = maxi(1, int(summ["total_points"]))
		daily_activity_bar.value = int(summ["earned_points"])
	else:
		daily_header_panel.visible = true
		daily_activity_bar.visible = true
		daily_chest_row.visible = false
		daily_info_label.text = "12-CHAPTER STORY PROGRESSION: %d / 12 BOSSES  •  ★ %d / %d STARS" % [
			GameState.get_chapter_bosses_cleared_count(),
			GameState.get_total_campaign_stars(),
			GameState.get_max_campaign_stars(),
		]
		daily_activity_bar.max_value = maxi(1, GameState.get_max_campaign_stars())
		daily_activity_bar.value = GameState.get_total_campaign_stars()


func _create_quest_card(q: QuestData) -> PanelContainer:
	var prog := GameState.get_quest_progress(q.id)
	var claimed := GameState.is_quest_claimed(q.id)
	var ready := GameState.can_claim_quest(q.id)

	var card := PanelContainer.new()
	var border := UiFactory.COL_EMERALD if ready else (Color(0.24, 0.28, 0.38) if claimed else Color(0.32, 0.44, 0.70))
	card.add_theme_stylebox_override("panel", UiFactory.make_panel_style(UiFactory.COL_BG_CARD, border, 3 if ready else 2, 16, 16, 12))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 7)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	if q.category == "achievement" and not q.achievement_tier.is_empty():
		top.add_child(UiFactory.make_badge("%s +%d" % [q.achievement_tier.to_upper(), q.achievement_points], _tier_color(q.achievement_tier), Color(0.05, 0.06, 0.12), 17))
	elif q.category == "daily":
		top.add_child(UiFactory.make_badge("+%d PTS" % q.daily_points, UiFactory.COL_CYAN, Color(0.05, 0.06, 0.12), 17))
	var title := UiFactory.make_label(q.title, 25, UiFactory.COL_GOLD if ready else Color.WHITE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	top.add_child(UiFactory.make_label("%d / %d" % [prog, q.target_count], 23, UiFactory.COL_EMERALD if prog >= q.target_count else UiFactory.COL_CYAN))
	vb.add_child(top)

	vb.add_child(UiFactory.make_label(q.description, 20, UiFactory.COL_MUTED, HORIZONTAL_ALIGNMENT_LEFT, true))

	var pbar := ProgressBar.new()
	pbar.custom_minimum_size = Vector2(0, 16)
	pbar.max_value = q.target_count
	pbar.value = prog
	pbar.show_percentage = false
	vb.add_child(pbar)

	var rewards := _format_rewards(q)
	var bot := HBoxContainer.new()
	bot.add_theme_constant_override("separation", 10)
	var rew_lbl := UiFactory.make_label("Rewards: " + rewards, 19, UiFactory.COL_GOLD, HORIZONTAL_ALIGNMENT_LEFT, true)
	rew_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot.add_child(rew_lbl)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(190, 62)
	btn.add_theme_font_size_override("font_size", 21)
	if claimed:
		btn.text = "CLAIMED ✓"
		btn.disabled = true
	elif ready:
		btn.text = "CLAIM!"
		UiFactory.style_action_button(btn, UiFactory.COL_EMERALD, true)
		btn.pressed.connect(func() -> void:
			var r := GameState.claim_quest(q.id)
			if bool(r["ok"]):
				AudioManager.play_sfx("level_up", true)
				GameEvents.emit_toast("Claimed: %s" % rewards, UiFactory.COL_EMERALD)
		)
	else:
		btn.text = "IN PROGRESS"
		btn.disabled = true
	bot.add_child(btn)
	vb.add_child(bot)

	card.add_child(vb)
	return card


func _tier_color(tier: String) -> Color:
	match tier:
		"legend":
			return Color(1.0, 0.78, 0.24)
		"gold":
			return Color(0.98, 0.66, 0.26)
		"silver":
			return Color(0.56, 0.84, 1.0)
		_:
			return Color(0.84, 0.56, 0.36)


func _on_claim_all() -> void:
	var count := 0
	for q in DataRegistry.quest_list:
		if GameState.can_claim_quest(q.id):
			var r := GameState.claim_quest(q.id)
			if bool(r["ok"]):
				count += 1
	for th in [25, 50, 75, 100]:
		if GameState.can_claim_daily_chest(th):
			var cr := GameState.claim_daily_chest(th)
			if bool(cr.get("ok", false)):
				count += 1
	if count > 0:
		AudioManager.play_sfx("level_up", true)
		GameEvents.emit_toast("Claimed %d mission/chest reward(s)!" % count, UiFactory.COL_EMERALD)
		refresh()


func _format_rewards(q: QuestData) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if q.reward_gems > 0:
		parts.append("%d Gems" % q.reward_gems)
	if q.reward_gold > 0:
		parts.append("%d Gold" % q.reward_gold)
	if q.reward_tickets > 0:
		parts.append("%d Tickets" % q.reward_tickets)
	if q.reward_exp_tomes > 0:
		parts.append("%d Tomes" % q.reward_exp_tomes)
	if q.reward_relic_dust > 0:
		parts.append("%d Dust" % q.reward_relic_dust)
	if q.reward_awakening_orbs > 0:
		parts.append("%d Orbs" % q.reward_awakening_orbs)
	if q.reward_meridian_cores > 0:
		parts.append("%d Core" % q.reward_meridian_cores)
	if q.reward_essence_element >= 0 and q.reward_essence_count > 0:
		parts.append("%d %s" % [q.reward_essence_count, RpgTypes.essence_display_name(q.reward_essence_element)])
	if q.reward_stamina > 0:
		parts.append("+%d ⚡" % q.reward_stamina)
	return ", ".join(parts)
