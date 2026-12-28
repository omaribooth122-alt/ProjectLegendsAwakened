extends Control
## Animated Astral Resonance Recruitment Sequence Modal.
## Phases:
## 1. Astral Meteor / Pillar Intro (color telegraphs highest rarity pulled: Sapphire / Amethyst / Golden Prism)
## 2. High-Resolution 2D Anime Card Flip Reveal (768x1080 collector card, holo sheen, quote, NEW or Duplicate conversion)
## 3. Full Summary Board for 10x recruitments (staggered card pop-in + totals + tap to inspect)

signal recruitment_closed()

var summon_payload: Dictionary = {}
var results: Array = []
var _reveal_index: int = 0
var _in_summary: bool = false
var _anim_busy: bool = false
var _active_tween: Tween = null

@onready var aura_bg: ColorRect = %AuraBg
@onready var flash_rect: ColorRect = %FlashRect

# Phase 1: Meteor Intro
@onready var intro_stage: Control = %IntroStage
@onready var pillar_beam: ColorRect = %PillarBeam
@onready var core_orb: PanelContainer = %CoreOrb
@onready var intro_caption: Label = %IntroCaption

# Phase 2: Single High-Res Card Reveal
@onready var reveal_stage: Control = %RevealStage
@onready var reveal_counter: Label = %RevealCounter
@onready var card_flip_holder: Control = %CardFlipHolder
@onready var card_art_frame: PanelContainer = %CardArtFrame
@onready var card_art_rect: TextureRect = %CardArtRect
@onready var card_back_panel: PanelContainer = %CardBackPanel
@onready var badge_row: HBoxContainer = %BadgeRow
@onready var hero_name_label: Label = %HeroNameLabel
@onready var hero_title_label: Label = %HeroTitleLabel
@onready var quote_label: Label = %QuoteLabel
@onready var conversion_panel: PanelContainer = %ConversionPanel
@onready var conversion_label: Label = %ConversionLabel
@onready var next_reveal_btn: Button = %NextRevealBtn
@onready var skip_btn: Button = %SkipBtn

# Phase 3: Summary Grid
@onready var summary_stage: Control = %SummaryStage
@onready var summary_title: Label = %SummaryTitle
@onready var summary_totals: Label = %SummaryTotals
@onready var summary_grid: GridContainer = %SummaryGrid
@onready var close_summary_btn: Button = %CloseSummaryBtn


func _ready() -> void:
	UiFactory.style_action_button(next_reveal_btn, UiFactory.COL_GOLD, true)
	UiFactory.style_action_button(close_summary_btn, UiFactory.COL_GOLD, true)
	next_reveal_btn.pressed.connect(_on_next_reveal)
	skip_btn.pressed.connect(skip_to_summary)
	close_summary_btn.pressed.connect(request_close)


func _exit_tree() -> void:
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()


func setup(params: Dictionary) -> void:
	summon_payload = params.get("payload", {})
	results = summon_payload.get("results", [])
	if results.is_empty():
		request_close()
		return

	_reveal_index = 0
	_in_summary = false
	intro_stage.visible = true
	reveal_stage.visible = false
	summary_stage.visible = false
	flash_rect.visible = false
	skip_btn.visible = results.size() > 1

	_play_intro_sequence()


func _play_intro_sequence() -> void:
	_anim_busy = true
	var highest := int(summon_payload.get("highest_rarity", RpgTypes.Rarity.R))
	var col := RpgTypes.rarity_color(highest)
	var caption := "✦ GOLDEN MERIDIAN AWAKENING — SSR SIGNAL DETECTED! ✦" if highest == RpgTypes.Rarity.SSR else (
		"✦ AMETHYST RESONANCE SURGE — SR SIGNAL DETECTED! ✦" if highest == RpgTypes.Rarity.SR else "✦ ASTRAL MERIDIAN ALIGNING... ✦"
	)
	intro_caption.text = caption
	intro_caption.add_theme_color_override("font_color", col)
	pillar_beam.color = Color(col.r, col.g, col.b, 0.0)
	core_orb.add_theme_stylebox_override("panel", UiFactory.make_panel_style(col, Color.WHITE, 6, 120, 0, 0))
	core_orb.pivot_offset = core_orb.size * 0.5
	core_orb.scale = Vector2(0.35, 0.35)

	AudioManager.play_sfx("summon_ssr" if highest == RpgTypes.Rarity.SSR else "magic", true)

	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()
	_active_tween = create_tween()
	_active_tween.set_parallel(true)
	_active_tween.tween_property(pillar_beam, "color:a", 0.85, 0.42).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_active_tween.tween_property(core_orb, "scale", Vector2(1.35, 1.35), 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_active_tween.chain().tween_callback(func() -> void:
		if not is_inside_tree() or _in_summary:
			return
		_flash_burst(col)
		intro_stage.visible = false
		reveal_stage.visible = true
		_anim_busy = false
		_show_card_at_index(0)
	)


func _flash_burst(col: Color) -> void:
	flash_rect.color = Color(col.r, col.g, col.b, 0.92)
	flash_rect.visible = true
	var tw := create_tween()
	tw.tween_property(flash_rect, "color:a", 0.0, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: flash_rect.visible = false)


func _show_card_at_index(idx: int) -> void:
	if idx < 0 or idx >= results.size():
		show_summary()
		return
	_reveal_index = idx
	var entry: Dictionary = results[idx]
	var hid := str(entry["hero_id"])
	var bp := DataRegistry.get_hero(hid)
	if bp == null:
		return

	var rar := int(entry["rarity"])
	var rar_col := RpgTypes.rarity_color(rar)
	var el_col := RpgTypes.element_color(bp.element)

	reveal_counter.text = "RECRUITMENT %d / %d" % [idx + 1, results.size()]
	hero_name_label.text = bp.display_name
	hero_name_label.add_theme_color_override("font_color", rar_col)
	hero_title_label.text = "%s  •  %s %s  •  %s" % [bp.title, RpgTypes.element_name(bp.element), RpgTypes.role_name(bp.role), bp.faction]
	quote_label.text = "\"%s\"" % (bp.recruitment_quote if not bp.recruitment_quote.is_empty() else bp.lore)

	# Load high-resolution 768x1080 anime card art
	var art_path := bp.get_best_card_art()
	if ResourceLoader.exists(art_path):
		card_art_rect.texture = ResourceLoader.load(art_path) as Texture2D

	card_art_frame.add_theme_stylebox_override("panel", UiFactory.make_panel_style(Color(0.05, 0.06, 0.12, 1.0), rar_col, 5 if rar == RpgTypes.Rarity.SSR else 3, 22, 6, 6))
	if rar >= RpgTypes.Rarity.SR and ResourceLoader.exists("res://assets/shaders/holo_sheen.gdshader"):
		var mat := ShaderMaterial.new()
		mat.shader = ResourceLoader.load("res://assets/shaders/holo_sheen.gdshader") as Shader
		mat.set_shader_parameter("sheen_color", Color(rar_col.r, rar_col.g, rar_col.b, 0.45 if rar == RpgTypes.Rarity.SSR else 0.25))
		card_art_rect.material = mat
	else:
		card_art_rect.material = null

	# Rebuild rarity/element/pity badges
	for c in badge_row.get_children():
		c.queue_free()
	badge_row.add_child(UiFactory.make_badge(RpgTypes.rarity_name(rar), rar_col, Color(0.05, 0.06, 0.12), 24))
	badge_row.add_child(UiFactory.make_badge(RpgTypes.element_name(bp.element), el_col, Color(0.05, 0.06, 0.12), 22))
	if bool(entry.get("is_featured", false)):
		badge_row.add_child(UiFactory.make_badge("★ RATE UP", UiFactory.COL_GOLD, Color(0.05, 0.06, 0.12), 20))
	var pity_reason := str(entry.get("pity_reason", ""))
	if not pity_reason.is_empty():
		badge_row.add_child(UiFactory.make_badge(pity_reason, UiFactory.COL_CYAN, Color(0.05, 0.06, 0.12), 19))

	# NEW vs Duplicate Conversion Callout
	if bool(entry["is_new"]):
		conversion_panel.add_theme_stylebox_override("panel", UiFactory.make_panel_style(Color(0.07, 0.22, 0.16, 0.96), UiFactory.COL_EMERALD, 3, 14, 16, 10))
		conversion_label.text = "★ NEW VANGUARD RECRUITED!  Added permanently to your Collection."
		conversion_label.add_theme_color_override("font_color", UiFactory.COL_EMERALD)
	elif bool(entry.get("is_overflow", false)):
		conversion_panel.add_theme_stylebox_override("panel", UiFactory.make_panel_style(Color(0.22, 0.10, 0.28, 0.96), Color(0.95, 0.56, 1.0), 3, 14, 16, 10))
		var orb_txt := "  +  %d Awakening Orb!" % int(entry["awakening_orbs"]) if int(entry.get("awakening_orbs", 0)) > 0 else ""
		conversion_label.text = "MAX 6★ OVERFLOW BONUS:  +%d Starlight Echoes%s" % [int(entry["echoes"]), orb_txt]
		conversion_label.add_theme_color_override("font_color", Color(0.98, 0.78, 1.0))
	else:
		conversion_panel.add_theme_stylebox_override("panel", UiFactory.make_panel_style(Color(0.08, 0.15, 0.28, 0.96), UiFactory.COL_CYAN, 2, 14, 16, 10))
		conversion_label.text = "DUPLICATE CONVERTED:  +%d Astral Shards (for Awakening)  •  +%d Starlight Echoes" % [int(entry["shards"]), int(entry["echoes"])]
		conversion_label.add_theme_color_override("font_color", UiFactory.COL_CYAN)

	if results.size() == 1:
		next_reveal_btn.text = "CONFIRM & COLLECT ✓"
	elif idx >= results.size() - 1:
		next_reveal_btn.text = "VIEW 10x SUMMARY ▶"
	else:
		next_reveal_btn.text = "NEXT REVEAL (%d / %d) ▶" % [idx + 2, results.size()]

	# Play smooth horizontal card-flip animation
	_play_card_flip(rar_col, rar)


func _play_card_flip(rar_col: Color, rar: int) -> void:
	_anim_busy = true
	card_flip_holder.pivot_offset = card_flip_holder.size * 0.5
	card_back_panel.visible = true
	card_art_frame.visible = false
	card_flip_holder.scale = Vector2(1.0, 1.0)

	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()
	_active_tween = create_tween()
	_active_tween.tween_property(card_flip_holder, "scale:x", 0.02, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_active_tween.tween_callback(func() -> void:
		card_back_panel.visible = false
		card_art_frame.visible = true
		if rar == RpgTypes.Rarity.SSR:
			AudioManager.play_sfx("summon_ssr", true)
			_flash_burst(rar_col)
		elif rar == RpgTypes.Rarity.SR:
			AudioManager.play_sfx("level_up", true)
		else:
			AudioManager.play_sfx("ui_confirm", true)
	)
	_active_tween.tween_property(card_flip_holder, "scale:x", 1.0, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_active_tween.tween_callback(func() -> void: _anim_busy = false)


func _on_next_reveal() -> void:
	if _anim_busy:
		return
	AudioManager.play_sfx("ui_tap", true)
	if results.size() == 1:
		request_close()
	elif _reveal_index + 1 < results.size():
		_show_card_at_index(_reveal_index + 1)
	else:
		show_summary()


func skip_to_summary() -> void:
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()
	_anim_busy = false
	show_summary()


func show_summary() -> void:
	_in_summary = true
	intro_stage.visible = false
	reveal_stage.visible = false
	summary_stage.visible = true

	var new_count := 0
	var ssr_count := 0
	for r in results:
		if bool(r["is_new"]):
			new_count += 1
		if int(r["rarity"]) == RpgTypes.Rarity.SSR:
			ssr_count += 1

	summary_title.text = "✦ %dx RESONANCE COMPLETE ✦" % results.size()
	summary_totals.text = "New Vanguards: %d  •  SSR: %d  •  Total Shards: +%d  •  Starlight Echoes: +%d" % [
		new_count, ssr_count, int(summon_payload.get("total_shards", 0)), int(summon_payload.get("total_echoes", 0))
	]

	for c in summary_grid.get_children():
		c.queue_free()
	summary_grid.columns = 2

	for i in range(results.size()):
		var entry: Dictionary = results[i]
		var hid := str(entry["hero_id"])
		var bp := DataRegistry.get_hero(hid)
		if bp == null:
			continue
		var rar := int(entry["rarity"])
		var col := RpgTypes.rarity_color(rar)
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UiFactory.make_panel_style(UiFactory.COL_BG_ELEVATED, col, 3 if rar == RpgTypes.Rarity.SSR else 2, 16, 12, 10))

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		var mini_card := UiFactory.make_portrait_frame(bp.get_best_card_art(), col, Vector2(96, 134), rar == RpgTypes.Rarity.SSR)
		hb.add_child(mini_card)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.alignment = BoxContainer.ALIGNMENT_CENTER
		info.add_theme_constant_override("separation", 4)
		info.add_child(UiFactory.make_label("[%s] %s" % [RpgTypes.rarity_name(rar), bp.display_name], 22, col, HORIZONTAL_ALIGNMENT_LEFT, true))
		info.add_child(UiFactory.make_label("%s • %s" % [RpgTypes.element_name(bp.element), RpgTypes.role_name(bp.role)], 18, UiFactory.COL_MUTED))
		if bool(entry["is_new"]):
			info.add_child(UiFactory.make_badge("★ NEW!", UiFactory.COL_EMERALD, Color(0.04, 0.06, 0.10), 17))
		elif bool(entry.get("is_overflow", false)):
			info.add_child(UiFactory.make_badge("MAX +%d Echoes" % int(entry["echoes"]), Color(0.92, 0.56, 1.0), Color(0.04, 0.06, 0.10), 17))
		else:
			info.add_child(UiFactory.make_badge("+%d Shards • +%d Echo" % [int(entry["shards"]), int(entry["echoes"])], UiFactory.COL_CYAN, Color(0.04, 0.06, 0.10), 16))
		if not str(entry.get("pity_reason", "")).is_empty():
			info.add_child(UiFactory.make_label(str(entry["pity_reason"]), 16, UiFactory.COL_GOLD))

		var inspect_btn := Button.new()
		inspect_btn.text = "VIEW"
		inspect_btn.custom_minimum_size = Vector2(0, 44)
		inspect_btn.add_theme_font_size_override("font_size", 17)
		inspect_btn.pressed.connect(func() -> void:
			SceneRouter.open_modal("hero_detail", {"hero_id": hid})
		)
		info.add_child(inspect_btn)
		hb.add_child(info)
		card.add_child(hb)

		card.modulate.a = 0.0
		summary_grid.add_child(card)
		var st_tw := create_tween()
		st_tw.tween_property(card, "modulate:a", 1.0, 0.22).set_delay(float(i) * 0.04)


func request_close() -> void:
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()
	recruitment_closed.emit()
	SceneRouter.close_modal(self)
