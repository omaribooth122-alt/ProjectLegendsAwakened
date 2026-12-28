extends Control
## Dawnbreaker Command Hub: showcase hero, active squad preview, next story mission deploy,
## and quick-access navigation to Trials, Quests, Summon, and Roster.

var _showcase_index: int = 0

@onready var showcase_portrait: TextureRect = %ShowcasePortrait
@onready var showcase_name: Label = %ShowcaseName
@onready var showcase_title: Label = %ShowcaseTitle
@onready var showcase_quote: Label = %ShowcaseQuote
@onready var cycle_hero_btn: Button = %CycleHeroBtn
@onready var inspect_hero_btn: Button = %InspectHeroBtn

@onready var exp_bar: ProgressBar = %ExpBar
@onready var exp_label: Label = %ExpLabel
@onready var squad_power_label: Label = %SquadPowerLabel
@onready var squad_synergy_label: Label = %SquadSynergyLabel
@onready var squad_row: HBoxContainer = %SquadRow
@onready var endgame_btn: Button = %EndgameBtn

@onready var next_stage_title: Label = %NextStageTitle
@onready var next_stage_desc: Label = %NextStageDesc
@onready var deploy_next_btn: Button = %DeployNextBtn

@onready var trials_btn: Button = %TrialsBtn
@onready var quests_btn: Button = %QuestsBtn
@onready var summon_btn: Button = %SummonBtn
@onready var roster_btn: Button = %RosterBtn


func _ready() -> void:
	UiFactory.style_action_button(deploy_next_btn, UiFactory.COL_GOLD, true)
	UiFactory.style_action_button(endgame_btn, Color(1.0, 0.34, 0.56), false)
	UiFactory.style_action_button(trials_btn, UiFactory.COL_CYAN, true)
	UiFactory.style_action_button(quests_btn, UiFactory.COL_EMERALD, true)
	UiFactory.style_action_button(summon_btn, Color(0.76, 0.44, 0.98), false)
	UiFactory.style_action_button(roster_btn, Color(0.22, 0.30, 0.50), false)

	cycle_hero_btn.pressed.connect(_on_cycle_hero)
	inspect_hero_btn.pressed.connect(_on_inspect_hero)
	deploy_next_btn.pressed.connect(_on_deploy_next)
	endgame_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_confirm", true)
		SceneRouter.navigate_to("endgame")
	)
	trials_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_tap", true)
		SceneRouter.navigate_to("trials")
	)
	quests_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_tap", true)
		SceneRouter.navigate_to("quests")
	)
	summon_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_tap", true)
		SceneRouter.navigate_to("summon", {}, true)
	)
	roster_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_tap", true)
		SceneRouter.navigate_to("heroes", {}, true)
	)

	GameEvents.squad_changed.connect(func(_s: PackedStringArray) -> void: refresh())
	GameEvents.hero_updated.connect(func(_h: String) -> void: refresh())
	GameEvents.quest_progress_updated.connect(func(_q: String) -> void: refresh())
	GameEvents.quest_claimed.connect(func(_q: String) -> void: refresh())
	refresh()


func setup(_params: Dictionary) -> void:
	refresh()


func refresh() -> void:
	# Commander EXP bar
	var needed := GameState.get_commander_exp_needed()
	exp_bar.max_value = needed
	exp_bar.value = GameState.commander_exp
	exp_label.text = "COMMANDER RANK %d  •  EXP %d / %d  •  BATTLES WON: %d" % [
		GameState.commander_level, GameState.commander_exp, needed, int(GameState.stats_counters.get("battles_won", 0))
	]

	# Featured Showcase Vanguard
	var squad := GameState.active_squad
	if not squad.is_empty():
		_showcase_index = _showcase_index % squad.size()
		var hid := squad[_showcase_index]
		var bp := DataRegistry.get_hero(hid)
		var inst := GameState.get_hero_instance(hid)
		if bp != null:
			if ResourceLoader.exists(bp.portrait_path):
				showcase_portrait.texture = ResourceLoader.load(bp.portrait_path) as Texture2D
			showcase_name.text = "%s  (Lv.%d  %s)" % [bp.display_name, int(inst.get("level", 1)), UiFactory.make_stars_string(int(inst.get("stars", 3)), 6)]
			showcase_title.text = "%s  •  %s %s  •  CP %d" % [bp.title, RpgTypes.element_name(bp.element), RpgTypes.role_name(bp.role), GameState.get_hero_power(hid)]
			var ult := DataRegistry.get_skill(bp.ultimate_skill_id)
			showcase_quote.text = "\"%s\"" % (ult.cut_in_quote if ult != null and not ult.cut_in_quote.is_empty() else bp.lore)

	# Active Squad Row + Leader Aura & Elemental Synergy
	squad_power_label.text = "ACTIVE SQUAD  •  TOTAL CP: %d" % GameState.get_squad_power()
	var syn := EndgameSystem.compute_squad_synergy(squad)
	squad_synergy_label.text = str(syn["summary"])
	endgame_btn.text = "✦ ENDGAME CITADEL — TOWER F%d/30 • RAIDS & MYTHIC FORGE ▶" % GameState.tower_highest_floor
	for c in squad_row.get_children():
		c.queue_free()
	for i in range(GameState.SQUAD_SIZE):
		if i < squad.size():
			var hid := squad[i]
			var bp := DataRegistry.get_hero(hid)
			var inst := GameState.get_hero_instance(hid)
			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.add_theme_stylebox_override("panel", UiFactory.make_panel_style(UiFactory.COL_BG_ELEVATED, RpgTypes.rarity_color(bp.rarity), 2, 14, 10, 10))
			var vb := VBoxContainer.new()
			vb.add_theme_constant_override("separation", 6)
			vb.alignment = BoxContainer.ALIGNMENT_CENTER
			var port := UiFactory.make_portrait_frame(bp.portrait_path, RpgTypes.element_color(bp.element), Vector2(118, 118), bp.rarity == RpgTypes.Rarity.SSR)
			port.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			vb.add_child(port)
			vb.add_child(UiFactory.make_label(bp.display_name.split(" ")[0], 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
			vb.add_child(UiFactory.make_label("Lv.%d  CP %d" % [int(inst.get("level", 1)), GameState.get_hero_power(hid)], 19, UiFactory.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
			var btn := Button.new()
			btn.text = "INSPECT"
			btn.custom_minimum_size = Vector2(0, 48)
			btn.add_theme_font_size_override("font_size", 19)
			btn.pressed.connect(func() -> void: SceneRouter.open_modal("hero_detail", {"hero_id": hid}))
			vb.add_child(btn)
			card.add_child(vb)
			squad_row.add_child(card)
		else:
			var empty_card := PanelContainer.new()
			empty_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			empty_card.add_theme_stylebox_override("panel", UiFactory.make_panel_style(Color(0.06, 0.08, 0.15, 0.75), Color(0.24, 0.30, 0.44, 0.6), 2, 14, 10, 10))
			var btn := Button.new()
			btn.text = "+ ADD\nVANGUARD"
			btn.flat = true
			btn.pressed.connect(func() -> void: SceneRouter.navigate_to("heroes", {}, true))
			empty_card.add_child(btn)
			squad_row.add_child(empty_card)

	# Next Recommended Campaign Stage
	var nxt := _find_next_uncompleted_stage()
	if nxt != null:
		next_stage_title.text = "NEXT SORTIE: %s — %s" % [nxt.code, nxt.display_name]
		next_stage_desc.text = "Rec. CP: %d  •  Cost: %d Stamina  •  %s" % [nxt.recommended_power, nxt.stamina_cost, nxt.synopsis]
		deploy_next_btn.text = "DEPLOY TO %s (%d ⚡) ▶" % [nxt.code, nxt.stamina_cost]

	# Quests Alert Badge
	var claimable := GameState.get_claimable_quest_count()
	quests_btn.text = "QUESTS (%d READY!)" % claimable if claimable > 0 else "QUESTS & ORDERS"


func _find_next_uncompleted_stage() -> StageData:
	for st in DataRegistry.stage_list:
		if GameState.is_stage_unlocked(st.id) and GameState.get_stage_stars(st.id) == 0:
			return st
	return DataRegistry.stage_list.back() if not DataRegistry.stage_list.is_empty() else null


func _on_cycle_hero() -> void:
	if GameState.active_squad.size() > 1:
		_showcase_index = (_showcase_index + 1) % GameState.active_squad.size()
		AudioManager.play_sfx("ui_tap", true)
		refresh()


func _on_inspect_hero() -> void:
	if not GameState.active_squad.is_empty():
		var hid := GameState.active_squad[_showcase_index % GameState.active_squad.size()]
		SceneRouter.open_modal("hero_detail", {"hero_id": hid})


func _on_deploy_next() -> void:
	var nxt := _find_next_uncompleted_stage()
	if nxt == null:
		return
	if not GameState.consume_stamina(nxt.stamina_cost):
		AudioManager.play_sfx("ui_error", true)
		GameEvents.emit_toast("Need %d Stamina! Tap + on the top bar to use a Potion." % nxt.stamina_cost, UiFactory.COL_CRIMSON)
		return
	AudioManager.play_sfx("ui_confirm", true)
	SceneRouter.navigate_to("battle", {"stage_id": nxt.id})
