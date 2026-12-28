class_name PerfOverlay
extends PanelContainer
## Live non-blocking mobile performance profiler HUD overlay.
## Displays FPS, 1% Low FPS, Frame Time (avg / p95), Static RAM, VRAM, Draw Calls, Nodes, & Texture Cache.

var _accum: float = 0.0
@onready var perf_label: Label = %PerfLabel


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", UiFactory.make_panel_style(Color(0.02, 0.04, 0.09, 0.84), Color(0.28, 0.88, 0.62, 0.85), 2, 10, 12, 8))
	GameEvents.settings_changed.connect(_refresh_visibility)
	_refresh_visibility()


func _refresh_visibility() -> void:
	visible = PerformanceProfiler.enabled_overlay


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		var next_val := not bool(GameState.settings.get("show_perf_overlay", false))
		GameState.update_setting("show_perf_overlay", next_val)


func _process(delta: float) -> void:
	if not visible:
		return
	_accum += delta
	if _accum >= 0.25:
		_accum = 0.0
		if perf_label != null:
			perf_label.text = PerformanceProfiler.format_hud_summary()
