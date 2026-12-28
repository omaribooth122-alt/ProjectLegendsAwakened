extends PanelContainer
## Compact tactical combatant card for Meridian Resonance Orb Combat.
## Enemies show live Turn Countdown badges & Boss Phase tags; Vanguards show quick-tap Skill/Ultimate buttons.

signal card_tapped(unit: BattleUnit)
signal skill_tapped(unit: BattleUnit, skill_kind: int)

var unit: BattleUnit = null
var is_selected_target: bool = false
var is_active_turn: bool = false

@onready var portrait_rect: TextureRect = %PortraitRect
@onready var element_icon: TextureRect = %ElementIcon
@onready var name_label: Label = %NameLabel
@onready var countdown_badge: Label = %CountdownBadge
@onready var hp_bar: ProgressBar = %HpBar
@onready var hp_label: Label = %HpLabel
@onready var shield_label: Label = %ShieldLabel
@onready var energy_bar: ProgressBar = %EnergyBar
@onready var status_row: HBoxContainer = %StatusRow
@onready var target_tag: Label = %TargetTag
@onready var tap_btn: Button = %TapBtn
@onready var skill_bar: HBoxContainer = %SkillBar
@onready var active_btn: Button = %ActiveBtn
@onready var ult_btn: Button = %UltBtn

var _shader_mat: ShaderMaterial = null


func _ready() -> void:
	tap_btn.pressed.connect(func() -> void:
		if unit != null and unit.is_alive():
			card_tapped.emit(unit)
	)
	active_btn.pressed.connect(func() -> void:
		if unit != null and unit.is_alive():
			skill_tapped.emit(unit, RpgTypes.SkillKind.ACTIVE)
	)
	ult_btn.pressed.connect(func() -> void:
		if unit != null and unit.is_alive():
			skill_tapped.emit(unit, RpgTypes.SkillKind.ULTIMATE)
	)
	if ResourceLoader.exists("res://assets/shaders/hit_flash.gdshader"):
		_shader_mat = ShaderMaterial.new()
		_shader_mat.shader = ResourceLoader.load("res://assets/shaders/hit_flash.gdshader") as Shader
		portrait_rect.material = _shader_mat


func bind_unit(u: BattleUnit) -> void:
	unit = u
	if unit.is_boss:
		custom_minimum_size = Vector2(360, 315)
	elif not unit.is_player:
		custom_minimum_size = Vector2(288, 285)
	else:
		custom_minimum_size = Vector2(306, 266)

	if not unit.portrait_path.is_empty() and ResourceLoader.exists(unit.portrait_path):
		portrait_rect.texture = ResourceLoader.load(unit.portrait_path) as Texture2D
	var el_path := RpgTypes.element_icon_path(unit.element)
	if ResourceLoader.exists(el_path):
		element_icon.texture = ResourceLoader.load(el_path) as Texture2D

	skill_bar.visible = unit.is_player
	countdown_badge.visible = not unit.is_player
	tap_btn.visible = not unit.is_player
	_setup_bar_colors()
	refresh()


func _setup_bar_colors() -> void:
	var hp_col := Color(0.24, 0.86, 0.56) if unit.is_player else (Color(0.95, 0.28, 0.42) if unit.is_boss else Color(0.96, 0.44, 0.34))
	hp_bar.add_theme_stylebox_override("fill", UiFactory.make_panel_style(hp_col, hp_col.lightened(0.2), 1, 6, 0, 0))
	energy_bar.add_theme_stylebox_override("fill", UiFactory.make_panel_style(Color(0.98, 0.78, 0.26), Color(1.0, 0.92, 0.58), 1, 5, 0, 0))


func set_highlights(active_turn: bool, selected_target: bool, allow_skills: bool = true) -> void:
	is_active_turn = active_turn
	is_selected_target = selected_target
	refresh(allow_skills)


func refresh(allow_skills: bool = true) -> void:
	if unit == null:
		return

	var t_suffix := " [T%d]" % unit.transcendence_rank if (unit.is_player and unit.transcendence_rank > 0) else ""
	if unit.is_boss:
		name_label.text = "%s [P%d]" % [unit.display_name, unit.boss_phase]
		if unit.boss_phase >= 2:
			name_label.add_theme_color_override("font_color", Color(1.0, 0.44, 0.56))
	elif unit.is_awakened_form:
		name_label.text = "✦ %s%s" % [unit.display_name, t_suffix]
		name_label.add_theme_color_override("font_color", UiFactory.COL_GOLD)
	else:
		name_label.text = "%s%s" % [unit.display_name, t_suffix]
		if unit.is_player and unit.transcendence_rank > 0:
			name_label.add_theme_color_override("font_color", Color(1.0, 0.52, 0.72))

	if not unit.is_player:
		if unit.has_status(RpgTypes.StatusEffectType.STUN):
			countdown_badge.text = "STUN"
			countdown_badge.add_theme_color_override("font_color", UiFactory.COL_CYAN)
		elif unit.turn_countdown <= 1:
			countdown_badge.text = "ACT!"
			countdown_badge.add_theme_color_override("font_color", UiFactory.COL_CRIMSON)
		else:
			countdown_badge.text = "CD:%d" % unit.turn_countdown
			countdown_badge.add_theme_color_override("font_color", UiFactory.COL_GOLD)

	hp_bar.max_value = maxi(1, unit.max_hp)
	hp_bar.value = unit.current_hp
	hp_label.text = "%d / %d" % [unit.current_hp, unit.max_hp]
	shield_label.visible = unit.shield_hp > 0
	shield_label.text = "🛡 %d" % unit.shield_hp
	energy_bar.max_value = unit.max_energy
	energy_bar.value = unit.energy

	target_tag.visible = is_selected_target and unit.is_alive() and not unit.is_player

	# Update Vanguard free-action Skill & Awakening Ultimate buttons
	if unit.is_player:
		var can_act := allow_skills and unit.can_use_skill(unit.active_skill)
		active_btn.disabled = not can_act
		active_btn.text = "SKILL" if unit.active_cooldown <= 0 else "CD %d" % unit.active_cooldown
		if can_act:
			UiFactory.style_action_button(active_btn, RpgTypes.element_color(unit.element), true)
		else:
			UiFactory.style_action_button(active_btn, Color(0.16, 0.19, 0.30), false)

		var can_ult := allow_skills and unit.can_use_skill(unit.ultimate_skill)
		ult_btn.disabled = not can_ult
		ult_btn.text = "✦ ULT!" if can_ult else "%d%%" % unit.energy
		if can_ult:
			UiFactory.style_action_button(ult_btn, UiFactory.COL_GOLD, true)
		else:
			UiFactory.style_action_button(ult_btn, Color(0.16, 0.19, 0.30), false)

	for child in status_row.get_children():
		child.queue_free()
	for st in unit.statuses:
		var short := RpgTypes.status_short_name(int(st["type"]))
		if short.is_empty():
			continue
		var col := RpgTypes.status_color(int(st["type"]))
		status_row.add_child(UiFactory.make_badge("%s %d" % [short, int(st["turns"])], col, Color(0.05, 0.06, 0.12), 14))

	if not unit.is_alive():
		modulate = Color(0.45, 0.45, 0.52, 0.55)
		if _shader_mat != null:
			_shader_mat.set_shader_parameter("dissolve_amount", 0.55)
	else:
		modulate = Color.WHITE
		if _shader_mat != null:
			_shader_mat.set_shader_parameter("dissolve_amount", 0.0)

	_refresh_frame_style()


func _refresh_frame_style() -> void:
	if unit == null:
		return
	var border := RpgTypes.element_color(unit.element).darkened(0.10)
	var width := 3
	var bg := Color(0.08, 0.10, 0.20, 0.94)
	if is_selected_target and unit.is_alive() and not unit.is_player:
		border = Color(1.0, 0.34, 0.44)
		width = 5
	elif unit.is_player and (unit.can_use_skill(unit.ultimate_skill) or unit.is_awakened_form):
		border = UiFactory.COL_GOLD
		width = 4
		if unit.is_awakened_form:
			bg = Color(0.14, 0.13, 0.24, 0.96)
	elif unit.is_player and unit.transcendence_rank > 0:
		border = Color(1.0, 0.34, 0.56)
		width = 4
	add_theme_stylebox_override("panel", UiFactory.make_panel_style(bg, border, width, 14, 8, 8))


func play_attack_lunge(speed_scale: float = 1.0) -> void:
	var dir := -22.0 if unit.is_player else 22.0
	var orig_y := position.y
	var tw := create_tween()
	tw.tween_property(self, "position:y", orig_y + dir, 0.09 / speed_scale)
	tw.tween_property(self, "position:y", orig_y, 0.12 / speed_scale)


func play_hit_effect(flash_col: Color, is_crit: bool, speed_scale: float = 1.0) -> void:
	if _shader_mat != null:
		_shader_mat.set_shader_parameter("flash_color", flash_col)
		_shader_mat.set_shader_parameter("flash_amount", 0.95)
		var tw_mat := create_tween()
		tw_mat.tween_method(func(v: float) -> void:
			if _shader_mat != null:
				_shader_mat.set_shader_parameter("flash_amount", v)
		, 0.95, 0.0, 0.24 / speed_scale)

	var amp := 14.0 if is_crit else 8.0
	var orig_x := position.x
	var tw := create_tween()
	tw.tween_property(self, "position:x", orig_x - amp, 0.04 / speed_scale)
	tw.tween_property(self, "position:x", orig_x + amp, 0.04 / speed_scale)
	tw.tween_property(self, "position:x", orig_x, 0.05 / speed_scale)


func spawn_floating_text(text: String, color: Color, big: bool = false) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 36 if big else 26)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.08, 1.0))
	lbl.add_theme_constant_override("outline_size", 7)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.z_index = 20
	lbl.position = Vector2(size.x * 0.08, size.y * 0.18)
	lbl.custom_minimum_size = Vector2(size.x * 0.84, 46)
	add_child(lbl)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 68.0, 0.72).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.30).set_delay(0.42)
	tw.chain().tween_callback(lbl.queue_free)
