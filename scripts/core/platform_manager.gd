extends Node
## Mobile Platform, Adaptive Graphics, Accessibility & Haptics Controller for Android & iOS.
## Applies target FPS caps, 3D dynamic resolution scale, Battery Saver, Colorblind Daltonization,
## Large Text scaling, Reduced Motion, High Contrast, and calibrated handheld haptic pulses.

var _accessibility_layer: CanvasLayer = null
var _accessibility_rect: ColorRect = null
var _accessibility_mat: ShaderMaterial = null
var _base_theme_font_sizes: Dictionary = {}


func _ready() -> void:
	_capture_base_theme_fonts()
	_build_accessibility_overlay()
	GameEvents.settings_changed.connect(apply_all_platform_settings)
	apply_all_platform_settings()


func _capture_base_theme_fonts() -> void:
	var th := ResourceLoader.load("res://assets/themes/legends_theme.tres") as Theme
	if th == null:
		return
	_base_theme_font_sizes = {
		"default": th.default_font_size,
		"Button": th.get_font_size("font_size", "Button"),
		"Label": th.get_font_size("font_size", "Label"),
		"LineEdit": th.get_font_size("font_size", "LineEdit"),
		"RichTextLabel": th.get_font_size("normal_font_size", "RichTextLabel"),
	}


func _build_accessibility_overlay() -> void:
	_accessibility_layer = CanvasLayer.new()
	_accessibility_layer.layer = 120
	add_child(_accessibility_layer)

	_accessibility_rect = ColorRect.new()
	_accessibility_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_accessibility_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_accessibility_rect.color = Color(1, 1, 1, 1)
	if ResourceLoader.exists("res://assets/shaders/colorblind_filter.gdshader"):
		_accessibility_mat = ShaderMaterial.new()
		_accessibility_mat.shader = ResourceLoader.load("res://assets/shaders/colorblind_filter.gdshader") as Shader
		_accessibility_mat.set_shader_parameter("cb_mode", 0)
		_accessibility_mat.set_shader_parameter("high_contrast_boost", 0.0)
		_accessibility_rect.material = _accessibility_mat
	_accessibility_rect.visible = false
	_accessibility_layer.add_child(_accessibility_rect)


func apply_all_platform_settings() -> void:
	_apply_fps_and_rendering()
	_apply_accessibility()


func _apply_fps_and_rendering() -> void:
	var battery_saver := bool(GameState.settings.get("battery_saver", false))
	var req_fps := int(GameState.settings.get("target_fps", 60))
	var eff_fps := 30 if battery_saver else clampi(req_fps, 30, 120)
	Engine.max_fps = eff_fps

	var req_scale := clampf(float(GameState.settings.get("render_scale", 1.0)), 0.65, 1.0)
	var eff_scale := 0.75 if battery_saver else req_scale
	var vp := get_viewport()
	if vp != null:
		vp.scaling_3d_scale = eff_scale


func _apply_accessibility() -> void:
	var cb_str := str(GameState.settings.get("colorblind_mode", "off")).to_lower()
	var cb_idx := 0
	match cb_str:
		"deuteranopia":
			cb_idx = 1
		"protanopia":
			cb_idx = 2
		"tritanopia":
			cb_idx = 3
		_:
			cb_idx = 0

	var high_contrast := bool(GameState.settings.get("high_contrast", false))
	if _accessibility_mat != null:
		_accessibility_mat.set_shader_parameter("cb_mode", cb_idx)
		_accessibility_mat.set_shader_parameter("high_contrast_boost", 0.16 if high_contrast else 0.0)
	if _accessibility_rect != null:
		_accessibility_rect.visible = (cb_idx > 0 or high_contrast)

	# Dynamic Text Scale (1.0 / 1.15 / 1.25)
	var t_scale := clampf(float(GameState.settings.get("text_scale", 1.0)), 1.0, 1.30)
	var th := ResourceLoader.load("res://assets/themes/legends_theme.tres") as Theme
	if th != null and not _base_theme_font_sizes.is_empty():
		th.default_font_size = int(round(float(_base_theme_font_sizes["default"]) * t_scale))
		th.set_font_size("font_size", "Button", int(round(float(_base_theme_font_sizes["Button"]) * t_scale)))
		th.set_font_size("font_size", "Label", int(round(float(_base_theme_font_sizes["Label"]) * t_scale)))
		th.set_font_size("font_size", "LineEdit", int(round(float(_base_theme_font_sizes["LineEdit"]) * t_scale)))
		th.set_font_size("normal_font_size", "RichTextLabel", int(round(float(_base_theme_font_sizes["RichTextLabel"]) * t_scale)))


func is_reduced_motion() -> bool:
	return bool(GameState.settings.get("reduced_motion", false))


func is_colorblind_symbols_enabled() -> bool:
	return bool(GameState.settings.get("colorblind_symbols", false)) or str(GameState.settings.get("colorblind_mode", "off")) != "off"


func get_touch_drag_threshold_px() -> float:
	var sens := clampf(float(GameState.settings.get("touch_sensitivity", 1.0)), 0.65, 1.45)
	return clampf(34.0 / sens, 20.0, 52.0)


func trigger_haptic(kind: String = "tap") -> void:
	if not bool(GameState.settings.get("haptics_enabled", true)):
		return
	if bool(GameState.settings.get("battery_saver", false)):
		return
	if not (OS.has_feature("android") or OS.has_feature("ios")):
		return
	var duration_ms := 14
	match kind:
		"confirm":
			duration_ms = 22
		"impact":
			duration_ms = 35
		"ultimate":
			duration_ms = 55
		"error":
			duration_ms = 28
		_:
			duration_ms = 12
	Input.vibrate_handheld(duration_ms)


func get_device_profile_summary() -> String:
	var vp_sz := Vector2i(DisplayServer.window_get_size())
	var aspect := float(vp_sz.x) / maxf(1.0, float(vp_sz.y))
	var form := "Tablet Portrait" if aspect >= 0.64 else ("Tall Phone" if aspect <= 0.50 else "Standard Phone")
	return "%s (%dx%d, %s) • %d Cores • MaxFPS %d • Scale %.0f%%" % [
		OS.get_name(), vp_sz.x, vp_sz.y, form, OS.get_processor_count(), Engine.max_fps,
		float(GameState.settings.get("render_scale", 1.0)) * 100.0
	]
