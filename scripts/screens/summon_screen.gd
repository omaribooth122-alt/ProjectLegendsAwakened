extends Control
## Transparent Astral Resonance Recruitment Altar (100% Gameplay-Earned — Zero Paid Gambling).
## Supports 3 configurable banners, high-resolution 2D anime card previews, live Soft/Hard/SR+
## pity protection + Featured SSR guarantee tracking, Resonance Tickets & Earned Gems,
## Rates Inspector Modal, and Animated Recruitment Sequence Modal.

var _selected_banner_id: String = ""

@onready var banner_tabs: HBoxContainer = %BannerTabs
@onready var currency_strip: Label = %CurrencyStrip
@onready var banner_bg: TextureRect = %BannerBg
@onready var banner_title: Label = %BannerTitle
@onready var banner_subtitle: Label = %BannerSubtitle
@onready var banner_desc: Label = %BannerDesc
@onready var featured_row: HBoxContainer = %FeaturedRow
@onready var rates_btn: Button = %RatesBtn
@onready var pity_label: Label = %PityLabel
@onready var pity_bar: ProgressBar = %PityBar
@onready var pity_sub_label: Label = %PitySubLabel
@onready var pull_one_btn: Button = %PullOneBtn
@onready var pull_ten_btn: Button = %PullTenBtn
@onready var history_box: VBoxContainer = %HistoryBox


func _ready() -> void:
	UiFactory.style_action_button(pull_one_btn, UiFactory.COL_CYAN, true)
	UiFactory.style_action_button(pull_ten_btn, UiFactory.COL_GOLD, true)
	UiFactory.style_action_button(rates_btn, Color(0.20, 0.28, 0.46), false)

	pull_one_btn.pressed.connect(func() -> void: _do_pull(1))
	pull_ten_btn.pressed.connect(func() -> void: _do_pull(10))
	rates_btn.pressed.connect(_on_open_rates)

	if not DataRegistry.banner_list.is_empty():
		_selected_banner_id = DataRegistry.banner_list[0].id
	_build_banner_tabs()
	GameEvents.currencies_changed.connect(refresh)
	GameEvents.inventory_changed.connect(refresh)
	refresh()


func setup(_params: Dictionary) -> void:
	refresh()


func _build_banner_tabs() -> void:
	for c in banner_tabs.get_children():
		c.queue_free()
	for b in DataRegistry.banner_list:
		var bid := b.id
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 66)
		btn.text = b.display_name
		btn.add_theme_font_size_override("font_size", 19)
		btn.set_meta("banner_id", bid)
		btn.pressed.connect(func() -> void:
			_selected_banner_id = bid
			AudioManager.play_sfx("ui_tap", true)
			refresh()
		)
		banner_tabs.add_child(btn)


func refresh() -> void:
	var banner := DataRegistry.get_banner(_selected_banner_id)
	if banner == null and not DataRegistry.banner_list.is_empty():
		banner = DataRegistry.banner_list[0]
		_selected_banner_id = banner.id
	if banner == null:
		return

	var tickets := GameState.get_item_count("summon_ticket")
	currency_strip.text = "GAMEPLAY-EARNED POOL  •  Tickets: %d  •  Gems: %d  •  Starlight Echoes: %d" % [
		tickets, GameState.gems, GameState.starlight_echoes
	]

	for btn in banner_tabs.get_children():
		if btn is Button:
			var active := str(btn.get_meta("banner_id")) == _selected_banner_id
			UiFactory.style_action_button(btn, banner.accent_color if active else Color(0.14, 0.19, 0.34), active)

	if ResourceLoader.exists(banner.backdrop_path):
		banner_bg.texture = ResourceLoader.load(banner.backdrop_path) as Texture2D
	banner_title.text = banner.display_name.to_upper()
	banner_title.add_theme_color_override("font_color", banner.accent_color)
	banner_subtitle.text = banner.subtitle
	banner_desc.text = banner.description

	# Featured High-Res 2D Anime Collector Cards (or top 2 SSR showcase for standard banner)
	for c in featured_row.get_children():
		c.queue_free()
	var showcase_ids := banner.featured_ssr_ids if not banner.featured_ssr_ids.is_empty() else PackedStringArray(["kaelen_voss", "vespera_nyx"])
	for hid in showcase_ids:
		var bp := DataRegistry.get_hero(hid)
		if bp == null:
			continue
		var box := VBoxContainer.new()
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_theme_constant_override("separation", 6)
		var card_preview := UiFactory.make_portrait_frame(bp.get_best_card_art(), UiFactory.COL_GOLD, Vector2(210, 294), true)
		box.add_child(card_preview)
		box.add_child(UiFactory.make_label("%s (SSR)" % bp.display_name, 21, UiFactory.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		var preview_btn := Button.new()
		preview_btn.text = "PREVIEW CARD"
		preview_btn.custom_minimum_size = Vector2(0, 46)
		preview_btn.add_theme_font_size_override("font_size", 18)
		var target_hid := hid
		preview_btn.pressed.connect(func() -> void:
			SceneRouter.open_modal("hero_detail", {"hero_id": target_hid})
		)
		box.add_child(preview_btn)
		featured_row.add_child(box)

	# Live Transparent Pity Dashboard
	var ps := GameState.get_banner_pity_state(banner.id)
	var ssr_pity := int(ps["ssr_pity"])
	var sr_pity := int(ps["sr_pity"])
	var feat_guar := bool(ps["featured_guaranteed"])
	var live := SummonSystem.compute_live_rates(banner, ssr_pity, sr_pity)

	pity_bar.max_value = banner.hard_pity_pulls
	pity_bar.value = ssr_pity
	pity_label.text = "SSR PITY: %d / %d  (Live Next-Pull SSR: %.1f%%)  •  SR+ PITY: %d / %d" % [
		ssr_pity, banner.hard_pity_pulls, float(live["ssr"]) * 100.0, sr_pity, banner.sr_pity_pulls
	]

	var sub_parts: PackedStringArray = PackedStringArray()
	if bool(live["hard_pity_next"]):
		sub_parts.append("★ NEXT PULL IS 100% GUARANTEED SSR!")
	elif bool(live["soft_pity_active"]):
		sub_parts.append("★ SOFT PITY BOOST ACTIVE (+%d%% SSR!)" % int(round((float(live["ssr"]) - banner.ssr_rate) * 100.0)))
	else:
		sub_parts.append("Soft Pity begins at Pull %d • Hard Pity at Pull %d" % [banner.soft_pity_start, banner.hard_pity_pulls])

	if feat_guar:
		sub_parts.append("★ FEATURED SSR GUARANTEE ARMED (100%)")
	elif banner.enable_featured_guarantee and not banner.featured_ssr_ids.is_empty():
		sub_parts.append("Featured Guarantee Protection Enabled")
	pity_sub_label.text = "  |  ".join(sub_parts)

	# Clear Ticket vs Earned Gem Button Costs
	var can_1_ticket := banner.allows_tickets and tickets >= banner.single_cost_tickets
	var can_10_ticket := banner.allows_tickets and tickets >= banner.multi_cost_tickets
	pull_one_btn.text = "1x RECRUIT\n%d Resonance Ticket" % banner.single_cost_tickets if can_1_ticket else "1x RECRUIT\n%d Earned Gems" % banner.single_cost_gems
	pull_ten_btn.text = "10x RECRUIT (SSR PITY!)\n%d Resonance Tickets" % banner.multi_cost_tickets if can_10_ticket else "10x RECRUIT (SSR PITY!)\n%d Earned Gems" % banner.multi_cost_gems

	_refresh_history()


func _on_open_rates() -> void:
	SceneRouter.open_modal("rates", {"banner_id": _selected_banner_id})


func _do_pull(count: int) -> void:
	var res := GameState.perform_summon(_selected_banner_id, count, null, "auto")
	if not bool(res.get("ok", false)):
		AudioManager.play_sfx("ui_error", true)
		GameEvents.emit_toast(str(res.get("reason", "Recruitment failed.")), UiFactory.COL_CRIMSON)
		return

	refresh()
	SceneRouter.open_modal("recruitment", {"payload": res})


func _refresh_history() -> void:
	for c in history_box.get_children():
		c.queue_free()
	if GameState.summon_history.is_empty():
		history_box.add_child(UiFactory.make_label("No recruitments recorded yet. Earn Astral Gems & Resonance Tickets through Campaign, Trials, and Quests!", 20, UiFactory.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, true))
		return
	var shown := mini(10, GameState.summon_history.size())
	for i in range(shown):
		var entry: Dictionary = GameState.summon_history[i]
		var bp := DataRegistry.get_hero(str(entry["hero_id"]))
		var nm := bp.display_name if bp != null else str(entry["hero_id"])
		var rar := int(entry["rarity"])
		var suffix := "★ NEW" if bool(entry["is_new"]) else (
			"MAX +%d Echoes" % int(entry.get("echoes", 0)) if bool(entry.get("is_overflow", false)) else "+%d Shards • +%d Echo" % [int(entry.get("shards", 0)), int(entry.get("echoes", 0))]
		)
		var pity_tag := ("  [%s]" % str(entry["pity_reason"])) if not str(entry.get("pity_reason", "")).is_empty() else ""
		history_box.add_child(UiFactory.make_label("• [%s] %s — %s%s" % [RpgTypes.rarity_name(rar), nm, suffix, pity_tag], 20, RpgTypes.rarity_color(rar), HORIZONTAL_ALIGNMENT_LEFT, true))
