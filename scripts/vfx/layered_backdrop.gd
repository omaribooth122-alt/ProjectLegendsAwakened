class_name LayeredBackdrop
extends Control
## Multi-layer animated parallax battle backdrop combining chapter artwork with drifting
## atmospheric mist, celestial light shafts, camera breathing drift, and dynamic elemental sky shifts.

var _base_tex: TextureRect = null
var _atmosphere_rect: ColorRect = null
var _shade_rect: ColorRect = null
var _atmo_mat: ShaderMaterial = null
var _drift_time: float = 0.0
var _quality_tier: int = 1 # 0=Low, 1=Medium, 2=High


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_layers()
	GameEvents.settings_changed.connect(apply_quality_from_settings)
	apply_quality_from_settings()


func _build_layers() -> void:
	for c in get_children():
		c.queue_free()

	# Layer 1: Oversized chapter key-art for gentle parallax drift without exposing edges
	_base_tex = TextureRect.new()
	_base_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_base_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_base_tex.anchor_left = -0.04
	_base_tex.anchor_top = -0.03
	_base_tex.anchor_right = 1.04
	_base_tex.anchor_bottom = 1.03
	_base_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_base_tex)

	# Layer 2: Procedural drifting mist & celestial light shafts
	_atmosphere_rect = ColorRect.new()
	_atmosphere_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_atmosphere_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://assets/shaders/layered_backdrop_2d.gdshader"):
		_atmo_mat = ShaderMaterial.new()
		_atmo_mat.shader = ResourceLoader.load("res://assets/shaders/layered_backdrop_2d.gdshader") as Shader
		_atmo_mat.set_shader_parameter("aura_tint", Color(0.32, 0.62, 1.0))
		_atmo_mat.set_shader_parameter("tint_intensity", 0.14)
		_atmo_mat.set_shader_parameter("shaft_intensity", 0.14)
		_atmosphere_rect.material = _atmo_mat
	else:
		_atmosphere_rect.color = Color(0, 0, 0, 0)
	add_child(_atmosphere_rect)

	# Layer 3: Contrast shade for crisp foreground UI & orb readability
	_shade_rect = ColorRect.new()
	_shade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade_rect.color = Color(0.03, 0.04, 0.10, 0.56)
	_shade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade_rect)


func set_backdrop_texture(tex_path: String, default_tint: Color = Color(0.42, 0.70, 1.0)) -> void:
	if _base_tex != null and not tex_path.is_empty() and ResourceLoader.exists(tex_path):
		_base_tex.texture = ResourceLoader.load(tex_path) as Texture2D
	shift_atmosphere(default_tint, 0.18, 0.4)


func shift_atmosphere(tint_color: Color, intensity: float = 0.35, duration: float = 0.5) -> void:
	if _atmo_mat == null:
		return
	var cur_tint_v: Variant = _atmo_mat.get_shader_parameter("aura_tint")
	var cur_tint: Color = cur_tint_v if cur_tint_v is Color else Color(0.32, 0.62, 1.0)
	var cur_int_v: Variant = _atmo_mat.get_shader_parameter("tint_intensity")
	var cur_int: float = float(cur_int_v) if cur_int_v != null else 0.14
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_method(func(c: Color) -> void:
		if _atmo_mat != null:
			_atmo_mat.set_shader_parameter("aura_tint", c)
	, cur_tint, tint_color, duration)
	tw.tween_method(func(v: float) -> void:
		if _atmo_mat != null:
			_atmo_mat.set_shader_parameter("tint_intensity", v)
	, cur_int, intensity, duration)


func set_cinematic_dim(dimmed: bool, duration: float = 0.25) -> void:
	if _shade_rect == null:
		return
	var target_a := 0.80 if dimmed else 0.56
	var tw := create_tween()
	tw.tween_property(_shade_rect, "color:a", target_a, duration)


func apply_quality_from_settings() -> void:
	if bool(GameState.settings.get("battery_saver", false)) or PlatformManager.is_reduced_motion():
		_quality_tier = 0
	else:
		var q_str := str(GameState.settings.get("graphics_quality", "medium")).to_lower()
		_quality_tier = 0 if q_str == "low" else (2 if q_str == "high" else 1)
	if _atmosphere_rect != null:
		_atmosphere_rect.visible = (_quality_tier >= 1)
	if _atmo_mat != null:
		_atmo_mat.set_shader_parameter("shaft_intensity", 0.22 if _quality_tier == 2 else 0.12)


func _process(delta: float) -> void:
	if _base_tex == null or _quality_tier == 0:
		return
	_drift_time += delta
	var sway_x := sin(_drift_time * 0.42) * 18.0
	var sway_y := cos(_drift_time * 0.31) * 10.0
	_base_tex.position = Vector2(sway_x, sway_y)
