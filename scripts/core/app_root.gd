extends Control
## Root application shell hosting SafeArea chrome, Screen stack, Modal stack, Toasts,
## Branded Async Loading Overlay, Live Performance Profiler HUD, and Crash Recovery notices.

@onready var safe_root: SafeAreaContainer = %SafeRoot
@onready var top_hud: Control = %TopHud
@onready var screen_host: Control = %ScreenHost
@onready var bottom_nav: Control = %BottomNav
@onready var modal_host: Control = %ModalHost
@onready var toast_box: VBoxContainer = %ToastBox
@onready var loading_overlay: LoadingOverlay = %LoadingOverlay
@onready var perf_overlay: PerfOverlay = %PerfOverlay
@onready var transition_rect: ColorRect = %TransitionRect


func _ready() -> void:
	SceneRouter.bind_root(self, screen_host, modal_host, transition_rect, loading_overlay)
	GameEvents.toast_requested.connect(_show_toast)
	SceneRouter.navigate_to("title", {}, true, true)
	if CrashHandler.recovered_from_unclean_shutdown:
		call_deferred("_notify_crash_recovery")


func _notify_crash_recovery() -> void:
	GameEvents.emit_toast("Session recovered safely after unexpected exit. Save integrity verified!", UiFactory.COL_CYAN)


func update_chrome_for_route(route_name: String, show_chrome: bool) -> void:
	top_hud.visible = show_chrome
	bottom_nav.visible = show_chrome
	if bottom_nav.has_method("set_active_route"):
		bottom_nav.call("set_active_route", route_name)
	if top_hud.has_method("refresh"):
		top_hud.call("refresh")


func _show_toast(message: String, accent: Color) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiFactory.make_panel_style(Color(0.06, 0.08, 0.16, 0.96), accent, 3, 14, 22, 14))
	var lbl := UiFactory.make_label(message, 25, Color(0.98, 0.98, 1.0), HORIZONTAL_ALIGNMENT_CENTER, true)
	panel.add_child(lbl)
	panel.modulate.a = 0.0
	toast_box.add_child(panel)

	var tw := create_tween()
	tw.tween_property(panel, "modulate:a", 1.0, 0.16)
	tw.tween_interval(2.4)
	tw.tween_property(panel, "modulate:a", 0.0, 0.25)
	tw.tween_callback(panel.queue_free)
