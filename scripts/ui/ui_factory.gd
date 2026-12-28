class_name UiFactory
extends RefCounted
## Reusable mobile anime RPG UI styling & widget factory for consistent high-craft visual hierarchy.

const COL_BG_DARK := Color(0.06, 0.08, 0.16, 0.94)
const COL_BG_CARD := Color(0.09, 0.12, 0.23, 0.96)
const COL_BG_ELEVATED := Color(0.13, 0.17, 0.31, 0.98)
const COL_GOLD := Color(0.98, 0.78, 0.26)
const COL_CYAN := Color(0.30, 0.80, 1.0)
const COL_CRIMSON := Color(0.96, 0.34, 0.40)
const COL_EMERALD := Color(0.24, 0.86, 0.56)
const COL_MUTED := Color(0.68, 0.74, 0.88)


static func make_panel_style(bg: Color = COL_BG_CARD, border: Color = Color(0.30, 0.42, 0.68, 0.85), border_w: int = 2, radius: int = 18, pad_x: int = 18, pad_y: int = 14) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = border_w
	sb.border_width_top = border_w
	sb.border_width_right = border_w
	sb.border_width_bottom = border_w
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


static func style_action_button(btn: Button, accent: Color = COL_GOLD, dark_text: bool = true) -> void:
	var normal := make_panel_style(accent, accent.lightened(0.25), 2, 16, 22, 14)
	var hover := make_panel_style(accent.lightened(0.10), Color(1.0, 0.96, 0.82), 3, 16, 22, 14)
	var pressed := make_panel_style(accent.darkened(0.16), Color(1.0, 0.96, 0.82), 3, 16, 22, 14)
	var disabled := make_panel_style(Color(0.16, 0.18, 0.26, 0.85), Color(0.28, 0.32, 0.42, 0.7), 2, 16, 22, 14)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("disabled", disabled)
	var txt_col := Color(0.06, 0.07, 0.12) if dark_text else Color(0.98, 0.98, 1.0)
	btn.add_theme_color_override("font_color", txt_col)
	btn.add_theme_color_override("font_hover_color", txt_col)
	btn.add_theme_color_override("font_pressed_color", txt_col)
	btn.add_theme_color_override("font_disabled_color", Color(0.54, 0.58, 0.68))


static func make_label(text: String, font_size: int = 26, color: Color = Color(0.95, 0.97, 1.0), align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, wrap: bool = false) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.horizontal_alignment = align
	if wrap:
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return lbl


static func make_badge(text: String, bg: Color, text_col: Color = Color(0.05, 0.06, 0.12), font_size: int = 20) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", make_panel_style(bg, bg.lightened(0.2), 1, 10, 12, 4))
	var lbl := make_label(text, font_size, text_col, HORIZONTAL_ALIGNMENT_CENTER)
	panel.add_child(lbl)
	return panel


static func make_portrait_frame(texture_path: String, border_color: Color, size_px: Vector2 = Vector2(132, 132), holo_ssr: bool = false) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = size_px
	frame.add_theme_stylebox_override("panel", make_panel_style(Color(0.05, 0.06, 0.12, 1.0), border_color, 3, 16, 3, 3))
	var tex_rect := TextureRect.new()
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not texture_path.is_empty() and ResourceLoader.exists(texture_path):
		tex_rect.texture = ResourceLoader.load(texture_path) as Texture2D
	if holo_ssr and ResourceLoader.exists("res://assets/shaders/holo_sheen.gdshader"):
		var mat := ShaderMaterial.new()
		mat.shader = ResourceLoader.load("res://assets/shaders/holo_sheen.gdshader") as Shader
		tex_rect.material = mat
	frame.add_child(tex_rect)
	return frame


static func make_stars_string(stars: int, max_stars: int = 6) -> String:
	var s := ""
	for i in range(max_stars):
		s += "★" if i < stars else "☆"
	return s


static func format_duration_mmss(seconds: int) -> String:
	var s := maxi(0, seconds)
	var mins := int(s / 60)
	var rem := s % 60
	return "%02d:%02d" % [mins, rem]


static func format_number(val: int) -> String:
	if val >= 1000000:
		return "%.1fM" % (float(val) / 1000000.0)
	if val >= 10000:
		return "%.1fK" % (float(val) / 1000.0)
	return str(val)
