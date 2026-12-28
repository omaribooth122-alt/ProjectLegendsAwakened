class_name SafeAreaContainer
extends MarginContainer
## Mobile-responsive SafeArea & Adaptive Aspect-Ratio Container for Android & iOS.
## - Maps physical display safe_area (iOS Dynamic Island/notch, Android display cutouts & gesture bars)
##   into Godot canvas_items virtual coordinates dynamically.
## - Automatically centers content within a balanced max portrait column on wide tablets (iPad 3:4, foldables)
##   while filling edge-to-edge on standard 16:9 and tall 20:9/21:9 phones.

@export var apply_top_inset: bool = true
@export var apply_bottom_inset: bool = true
@export var apply_side_insets: bool = true
@export var max_content_width: float = 1180.0
@export var extra_padding: Vector4 = Vector4(0, 0, 0, 0) # left, top, right, bottom

var last_computed_margins: Vector4i = Vector4i.ZERO
var last_form_factor: String = "phone"


func _ready() -> void:
	get_viewport().size_changed.connect(refresh_safe_area)
	refresh_safe_area()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED or what == NOTIFICATION_WM_SIZE_CHANGED:
		refresh_safe_area()


func refresh_safe_area() -> void:
	var left_pad := int(extra_padding.x)
	var top_pad := int(extra_padding.y)
	var right_pad := int(extra_padding.z)
	var bottom_pad := int(extra_padding.w)

	var win := get_window()
	var screen_size := Vector2(DisplayServer.screen_get_size())
	var safe_rect := Rect2(DisplayServer.get_display_safe_area())
	var vp_size := get_viewport_rect().size

	if win != null and screen_size.x > 0.0 and screen_size.y > 0.0 and safe_rect.size.x > 0.0 and safe_rect.size.y > 0.0 and vp_size.x > 0.0 and vp_size.y > 0.0:
		var scale_x := vp_size.x / screen_size.x
		var scale_y := vp_size.y / screen_size.y
		var inset_left := maxf(0.0, safe_rect.position.x) * scale_x
		var inset_top := maxf(0.0, safe_rect.position.y) * scale_y
		var inset_right := maxf(0.0, screen_size.x - (safe_rect.position.x + safe_rect.size.x)) * scale_x
		var inset_bottom := maxf(0.0, screen_size.y - (safe_rect.position.y + safe_rect.size.y)) * scale_y

		if OS.has_feature("android") or OS.has_feature("ios"):
			if apply_side_insets:
				left_pad += int(round(clampf(inset_left, 0.0, 120.0)))
				right_pad += int(round(clampf(inset_right, 0.0, 120.0)))
			if apply_top_inset:
				top_pad += int(round(clampf(inset_top, 0.0, 140.0)))
			if apply_bottom_inset:
				bottom_pad += int(round(clampf(inset_bottom, 0.0, 120.0)))

	# Adaptive Tablet / Foldable Portrait Column Centering (prevents over-stretching on iPad 3:4 & unfoldables)
	if vp_size.x > 0.0 and vp_size.y > 0.0:
		var aspect := vp_size.x / vp_size.y
		if aspect >= 0.64:
			last_form_factor = "tablet"
			var usable_w := vp_size.x - float(left_pad + right_pad)
			if max_content_width > 0.0 and usable_w > max_content_width:
				var extra_side := int(floor((usable_w - max_content_width) * 0.5))
				left_pad += extra_side
				right_pad += extra_side
		elif aspect <= 0.50:
			last_form_factor = "tall_phone"
		else:
			last_form_factor = "phone"

	last_computed_margins = Vector4i(left_pad, top_pad, right_pad, bottom_pad)
	add_theme_constant_override("margin_left", left_pad)
	add_theme_constant_override("margin_top", top_pad)
	add_theme_constant_override("margin_right", right_pad)
	add_theme_constant_override("margin_bottom", bottom_pad)
