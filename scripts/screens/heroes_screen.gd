extends Control
## Complete Vanguard Collection, Codex & Squad Formation screen.
## Features multi-faceted collection filters (Search, Element, Rarity, Role, Ownership),
## 7 Sort orders, Collection Codex completion tracker, and high-res 2D anime card grid.

var filter_element: int = -1 # -1 = ALL
var filter_rarity: int = -1 # -1 = ALL
var filter_role: int = -1 # -1 = ALL
var filter_ownership: String = "all" # all, owned, unowned, squad
var search_query: String = ""
var sort_mode: String = "power" # power, rarity, level, stars, element, name, acquired

@onready var collection_label: Label = %CollectionLabel
@onready var collection_bar: ProgressBar = %CollectionBar
@onready var search_edit: LineEdit = %SearchEdit
@onready var reset_filters_btn: Button = %ResetFiltersBtn
@onready var element_row: HBoxContainer = %ElementRow
@onready var rarity_row: HBoxContainer = %RarityRow
@onready var ownership_row: HBoxContainer = %OwnershipRow
@onready var role_option: OptionButton = %RoleOption
@onready var sort_option: OptionButton = %SortOption
@onready var match_count_label: Label = %MatchCountLabel
@onready var roster_grid: GridContainer = %RosterGrid


func _ready() -> void:
	_build_filter_controls()
	search_edit.text_changed.connect(func(txt: String) -> void:
		search_query = txt.strip_edges().to_lower()
		refresh()
	)
	reset_filters_btn.pressed.connect(reset_all_filters)
	role_option.item_selected.connect(func(idx: int) -> void:
		filter_role = role_option.get_item_id(idx)
		AudioManager.play_sfx("ui_tap", true)
		refresh()
	)
	sort_option.item_selected.connect(func(idx: int) -> void:
		sort_mode = str(sort_option.get_item_metadata(idx))
		AudioManager.play_sfx("ui_tap", true)
		refresh()
	)

	GameEvents.hero_updated.connect(func(_h: String) -> void: refresh())
	GameEvents.hero_unlocked.connect(func(_h: String) -> void: refresh())
	GameEvents.squad_changed.connect(func(_s: PackedStringArray) -> void: refresh())
	refresh()


func setup(_params: Dictionary) -> void:
	refresh()


func reset_all_filters() -> void:
	filter_element = -1
	filter_rarity = -1
	filter_role = -1
	filter_ownership = "all"
	search_query = ""
	sort_mode = "power"
	search_edit.text = ""
	role_option.select(0)
	sort_option.select(0)
	AudioManager.play_sfx("ui_tap", true)
	_update_pill_styles()
	refresh()


func _build_filter_controls() -> void:
	# Element Pills
	for c in element_row.get_children():
		c.queue_free()
	for opt in [
		{"val": -1, "label": "ALL"},
		{"val": RpgTypes.Element.SOLAR, "label": "SOLAR"},
		{"val": RpgTypes.Element.UMBRA, "label": "UMBRA"},
		{"val": RpgTypes.Element.PYRO, "label": "PYRO"},
		{"val": RpgTypes.Element.VERDANT, "label": "VERDANT"},
		{"val": RpgTypes.Element.AZURE, "label": "AZURE"},
	]:
		var el_v: int = opt["val"]
		var btn := Button.new()
		btn.text = opt["label"]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 56)
		btn.add_theme_font_size_override("font_size", 18)
		btn.set_meta("val", el_v)
		btn.pressed.connect(func() -> void:
			filter_element = el_v
			AudioManager.play_sfx("ui_tap", true)
			_update_pill_styles()
			refresh()
		)
		element_row.add_child(btn)

	# Rarity Pills
	for c in rarity_row.get_children():
		c.queue_free()
	for opt in [
		{"val": -1, "label": "ALL RARITIES"},
		{"val": RpgTypes.Rarity.SSR, "label": "SSR"},
		{"val": RpgTypes.Rarity.SR, "label": "SR"},
		{"val": RpgTypes.Rarity.R, "label": "R"},
	]:
		var r_v: int = opt["val"]
		var btn := Button.new()
		btn.text = opt["label"]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 54)
		btn.add_theme_font_size_override("font_size", 19)
		btn.set_meta("val", r_v)
		btn.pressed.connect(func() -> void:
			filter_rarity = r_v
			AudioManager.play_sfx("ui_tap", true)
			_update_pill_styles()
			refresh()
		)
		rarity_row.add_child(btn)

	# Ownership Pills
	for c in ownership_row.get_children():
		c.queue_free()
	for opt in [
		{"val": "all", "label": "ALL"},
		{"val": "owned", "label": "OWNED"},
		{"val": "unowned", "label": "UNOWNED"},
		{"val": "squad", "label": "IN SQUAD"},
	]:
		var o_v: String = opt["val"]
		var btn := Button.new()
		btn.text = opt["label"]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 54)
		btn.add_theme_font_size_override("font_size", 19)
		btn.set_meta("val", o_v)
		btn.pressed.connect(func() -> void:
			filter_ownership = o_v
			AudioManager.play_sfx("ui_tap", true)
			_update_pill_styles()
			refresh()
		)
		ownership_row.add_child(btn)

	# Role Dropdown
	role_option.clear()
	role_option.add_item("Role: All", -1)
	for r_val in [
		RpgTypes.HeroRole.STRIKER,
		RpgTypes.HeroRole.GUARDIAN,
		RpgTypes.HeroRole.ORACLE,
		RpgTypes.HeroRole.RANGER,
		RpgTypes.HeroRole.ARCANIST,
		RpgTypes.HeroRole.SPECIALIST,
	]:
		role_option.add_item("Role: %s" % RpgTypes.role_name(r_val), r_val)

	# Sort Dropdown
	sort_option.clear()
	var sorts := [
		{"id": "power", "label": "Sort: Power (CP)"},
		{"id": "rarity", "label": "Sort: Rarity"},
		{"id": "level", "label": "Sort: Level"},
		{"id": "stars", "label": "Sort: Stars"},
		{"id": "element", "label": "Sort: Element"},
		{"id": "name", "label": "Sort: Name (A-Z)"},
		{"id": "acquired", "label": "Sort: Recently Acquired"},
	]
	for i in range(sorts.size()):
		sort_option.add_item(sorts[i]["label"], i)
		sort_option.set_item_metadata(i, sorts[i]["id"])

	_update_pill_styles()


func _update_pill_styles() -> void:
	for btn in element_row.get_children():
		if btn is Button:
			var v := int(btn.get_meta("val"))
			var active := (v == filter_element)
			var col := UiFactory.COL_GOLD if v < 0 else RpgTypes.element_color(v)
			UiFactory.style_action_button(btn, col if active else Color(0.14, 0.19, 0.34), active)
	for btn in rarity_row.get_children():
		if btn is Button:
			var v := int(btn.get_meta("val"))
			var active := (v == filter_rarity)
			var col := UiFactory.COL_GOLD if v < 0 else RpgTypes.rarity_color(v)
			UiFactory.style_action_button(btn, col if active else Color(0.14, 0.19, 0.34), active)
	for btn in ownership_row.get_children():
		if btn is Button:
			var v := str(btn.get_meta("val"))
			var active := (v == filter_ownership)
			UiFactory.style_action_button(btn, UiFactory.COL_EMERALD if active else Color(0.14, 0.19, 0.34), active)


func get_filtered_heroes() -> Array[HeroData]:
	var filtered: Array[HeroData] = []
	for bp in DataRegistry.hero_list:
		if filter_element >= 0 and bp.element != filter_element:
			continue
		if filter_rarity >= 0 and bp.rarity != filter_rarity:
			continue
		if filter_role >= 0 and bp.role != filter_role:
			continue
		var owned := GameState.is_hero_owned(bp.id)
		var in_sq := GameState.active_squad.has(bp.id)
		if filter_ownership == "owned" and not owned:
			continue
		if filter_ownership == "unowned" and owned:
			continue
		if filter_ownership == "squad" and not in_sq:
			continue
		if not search_query.is_empty():
			var hay := ("%s %s %s %s" % [bp.display_name, bp.title, bp.faction, RpgTypes.element_name(bp.element)]).to_lower()
			if not hay.contains(search_query):
				continue
		filtered.append(bp)

	filtered.sort_custom(_compare_heroes)
	return filtered


func _compare_heroes(a: HeroData, b: HeroData) -> bool:
	var a_own := GameState.is_hero_owned(a.id)
	var b_own := GameState.is_hero_owned(b.id)
	if sort_mode != "name" and sort_mode != "rarity" and sort_mode != "element" and a_own != b_own:
		return a_own
	match sort_mode:
		"rarity":
			if a.rarity != b.rarity:
				return a.rarity > b.rarity
			return a.display_name < b.display_name
		"level":
			var la := int(GameState.get_hero_instance(a.id).get("level", 0))
			var lb := int(GameState.get_hero_instance(b.id).get("level", 0))
			if la != lb:
				return la > lb
			return a.rarity > b.rarity
		"stars":
			var sa := int(GameState.get_hero_instance(a.id).get("stars", 0))
			var sb := int(GameState.get_hero_instance(b.id).get("stars", 0))
			if sa != sb:
				return sa > sb
			return a.rarity > b.rarity
		"element":
			if a.element != b.element:
				return a.element < b.element
			return a.rarity > b.rarity
		"name":
			return a.display_name < b.display_name
		"acquired":
			var ta := int(GameState.get_hero_instance(a.id).get("acquired_unix", 0))
			var tb := int(GameState.get_hero_instance(b.id).get("acquired_unix", 0))
			if ta != tb:
				return ta > tb
			return a.display_name < b.display_name
		_:
			var pa := GameState.get_hero_power(a.id)
			var pb := GameState.get_hero_power(b.id)
			if pa != pb:
				return pa > pb
			if a.rarity != b.rarity:
				return a.rarity > b.rarity
			return a.display_name < b.display_name


func refresh() -> void:
	var stats := GameState.get_collection_stats()
	collection_bar.max_value = maxi(1, int(stats["total"]))
	collection_bar.value = int(stats["owned"])
	collection_label.text = "CODEX: %d / %d (%d%%)  •  SSR %d/%d  •  SR %d/%d  •  R %d/%d  •  SQUAD CP: %d" % [
		int(stats["owned"]), int(stats["total"]), int(stats["percent"]),
		int(stats["ssr_owned"]), int(stats["ssr_total"]),
		int(stats["sr_owned"]), int(stats["sr_total"]),
		int(stats["r_owned"]), int(stats["r_total"]),
		GameState.get_squad_power(),
	]

	for c in roster_grid.get_children():
		c.queue_free()

	var heroes := get_filtered_heroes()
	match_count_label.text = "Showing %d of %d Vanguards" % [heroes.size(), DataRegistry.hero_list.size()]
	if heroes.is_empty():
		var empty := UiFactory.make_label("No Vanguards match the active filters.\nTap RESET to clear filters.", 24, UiFactory.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, true)
		roster_grid.add_child(empty)
		return

	for bp in heroes:
		roster_grid.add_child(_create_hero_card(bp))


func _create_hero_card(bp: HeroData) -> PanelContainer:
	var owned := GameState.is_hero_owned(bp.id)
	var in_squad := GameState.active_squad.has(bp.id)
	var inst := GameState.get_hero_instance(bp.id)

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var border_col := UiFactory.COL_GOLD if in_squad else (RpgTypes.rarity_color(bp.rarity) if owned else Color(0.24, 0.28, 0.38))
	card.add_theme_stylebox_override("panel", UiFactory.make_panel_style(UiFactory.COL_BG_CARD, border_col, 3 if in_squad else 2, 18, 12, 12))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 7)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 6)
	top_row.add_child(UiFactory.make_badge(RpgTypes.rarity_name(bp.rarity), RpgTypes.rarity_color(bp.rarity), Color(0.05, 0.06, 0.12), 17))
	top_row.add_child(UiFactory.make_badge(RpgTypes.element_name(bp.element), RpgTypes.element_color(bp.element), Color(0.05, 0.06, 0.12), 17))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(spacer)
	if in_squad:
		top_row.add_child(UiFactory.make_badge("SQUAD", UiFactory.COL_EMERALD, Color(0.04, 0.06, 0.10), 17))
	elif not owned:
		top_row.add_child(UiFactory.make_badge("CODEX", Color(0.32, 0.36, 0.48), Color.WHITE, 17))
	vb.add_child(top_row)

	# High-Resolution 2D Anime Collector Card Preview (3:4 aspect)
	var card_art := UiFactory.make_portrait_frame(bp.get_best_card_art(), RpgTypes.rarity_color(bp.rarity), Vector2(236, 330), owned and bp.rarity == RpgTypes.Rarity.SSR)
	card_art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if not owned:
		card_art.modulate = Color(0.54, 0.56, 0.66, 0.80)
	vb.add_child(card_art)

	vb.add_child(UiFactory.make_label(bp.display_name, 24, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UiFactory.make_label("%s • %s" % [bp.title, RpgTypes.role_name(bp.role)], 19, UiFactory.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER))

	if owned:
		var stars := int(inst.get("stars", bp.base_stars))
		var lvl := int(inst.get("level", 1))
		var copies := int(inst.get("copies_obtained", 1))
		vb.add_child(UiFactory.make_label(UiFactory.make_stars_string(stars, 6), 21, UiFactory.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		vb.add_child(UiFactory.make_label("Lv.%d  •  CP %d  •  x%d" % [lvl, GameState.get_hero_power(bp.id), copies], 20, UiFactory.COL_CYAN, HORIZONTAL_ALIGNMENT_CENTER))

		var act_row := HBoxContainer.new()
		act_row.add_theme_constant_override("separation", 8)
		var sq_btn := Button.new()
		sq_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sq_btn.custom_minimum_size = Vector2(0, 58)
		sq_btn.add_theme_font_size_override("font_size", 19)
		sq_btn.text = "REMOVE" if in_squad else "DEPLOY"
		UiFactory.style_action_button(sq_btn, Color(0.26, 0.24, 0.38) if in_squad else UiFactory.COL_EMERALD, not in_squad)
		sq_btn.pressed.connect(func() -> void:
			var res := GameState.toggle_hero_in_squad(bp.id)
			if bool(res["ok"]):
				AudioManager.play_sfx("ui_confirm", true)
			else:
				AudioManager.play_sfx("ui_error", true)
				GameEvents.emit_toast(str(res["reason"]), UiFactory.COL_CRIMSON)
		)
		act_row.add_child(sq_btn)

		var det_btn := Button.new()
		det_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		det_btn.custom_minimum_size = Vector2(0, 58)
		det_btn.add_theme_font_size_override("font_size", 19)
		det_btn.text = "UPGRADE"
		UiFactory.style_action_button(det_btn, UiFactory.COL_GOLD, true)
		det_btn.pressed.connect(func() -> void:
			SceneRouter.open_modal("hero_detail", {"hero_id": bp.id})
		)
		act_row.add_child(det_btn)
		vb.add_child(act_row)
	else:
		vb.add_child(UiFactory.make_label("Unowned • Preview Skills & Lore", 19, UiFactory.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		var act_row := HBoxContainer.new()
		act_row.add_theme_constant_override("separation", 8)
		var codex_btn := Button.new()
		codex_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		codex_btn.custom_minimum_size = Vector2(0, 58)
		codex_btn.text = "CODEX"
		codex_btn.add_theme_font_size_override("font_size", 19)
		codex_btn.pressed.connect(func() -> void:
			SceneRouter.open_modal("hero_detail", {"hero_id": bp.id})
		)
		act_row.add_child(codex_btn)

		var go_btn := Button.new()
		go_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		go_btn.custom_minimum_size = Vector2(0, 58)
		go_btn.text = "RECRUIT ▶"
		go_btn.add_theme_font_size_override("font_size", 19)
		UiFactory.style_action_button(go_btn, UiFactory.COL_CYAN, true)
		go_btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_tap", true)
			SceneRouter.navigate_to("summon", {}, true)
		)
		act_row.add_child(go_btn)
		vb.add_child(act_row)

	card.add_child(vb)
	return card
