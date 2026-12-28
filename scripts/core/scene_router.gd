extends Node
## Screen & modal navigation stack manager with threaded async loading screen,
## Android Back button + iOS/Android left-edge swipe-back gesture, and Reduced Motion support.

const ROUTE_SCENES: Dictionary = {
	"title": "res://scenes/screens/title_screen.tscn",
	"home": "res://scenes/screens/home_screen.tscn",
	"heroes": "res://scenes/screens/heroes_screen.tscn",
	"campaign": "res://scenes/screens/campaign_screen.tscn",
	"trials": "res://scenes/screens/trials_screen.tscn",
	"endgame": "res://scenes/screens/endgame_screen.tscn",
	"summon": "res://scenes/screens/summon_screen.tscn",
	"shop": "res://scenes/screens/shop_screen.tscn",
	"quests": "res://scenes/screens/quests_screen.tscn",
	"battle": "res://scenes/battle/battle_scene.tscn",
}

const MODAL_SCENES: Dictionary = {
	"hero_detail": "res://scenes/modals/hero_detail_modal.tscn",
	"settings": "res://scenes/modals/settings_modal.tscn",
	"dialogue": "res://scenes/modals/dialogue_modal.tscn",
	"relic_picker": "res://scenes/modals/relic_picker_modal.tscn",
	"recruitment": "res://scenes/modals/recruitment_modal.tscn",
	"rates": "res://scenes/modals/rates_modal.tscn",
	"admin": "res://scenes/modals/admin_modal.tscn",
}

const CHROME_HIDDEN_ROUTES: Array = ["title", "battle"]
const ASYNC_LOADING_ROUTES: Array = ["battle"]

var _app_root: Node = null
var _screen_host: Control = null
var _modal_host: Control = null
var _transition_rect: ColorRect = null
var _loading_overlay: LoadingOverlay = null

var current_route: String = ""
var current_screen: Node = null
var history_stack: Array[Dictionary] = []
var modal_stack: Array[Node] = []
var _is_transitioning: bool = false

# Mobile left-edge swipe-back tracking
var _edge_swipe_active: bool = false
var _edge_swipe_index: int = -1
var _edge_swipe_start: Vector2 = Vector2.ZERO


func bind_root(app_root: Node, screen_host: Control, modal_host: Control, transition_rect: ColorRect, loading_overlay: LoadingOverlay = null) -> void:
	_app_root = app_root
	_screen_host = screen_host
	_modal_host = modal_host
	_transition_rect = transition_rect
	_loading_overlay = loading_overlay


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		handle_back_pressed()


func _unhandled_input(event: InputEvent) -> void:
	if OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F9:
		open_modal("admin")
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_back"):
		handle_back_pressed()
		get_viewport().set_input_as_handled()
		return

	# Android / iOS Left-Edge Swipe-Back Gesture (disabled during active orb combat)
	if current_route == "battle" or current_route == "title":
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and st.position.x <= 42.0 and not _edge_swipe_active:
			_edge_swipe_active = true
			_edge_swipe_index = st.index
			_edge_swipe_start = st.position
		elif not st.pressed and st.index == _edge_swipe_index:
			_edge_swipe_active = false
			_edge_swipe_index = -1
	elif event is InputEventScreenDrag and _edge_swipe_active:
		var sd := event as InputEventScreenDrag
		if sd.index == _edge_swipe_index:
			var dx := sd.position.x - _edge_swipe_start.x
			var dy := absf(sd.position.y - _edge_swipe_start.y)
			if dx >= 115.0 and dy < 85.0:
				_edge_swipe_active = false
				_edge_swipe_index = -1
				PlatformManager.trigger_haptic("tap")
				handle_back_pressed()
				get_viewport().set_input_as_handled()


func handle_back_pressed() -> void:
	if not modal_stack.is_empty():
		var top_modal: Node = modal_stack.back()
		if top_modal != null and top_modal.has_method("request_close"):
			top_modal.call("request_close")
		else:
			close_top_modal()
		return
	if current_route == "battle":
		if current_screen != null and current_screen.has_method("toggle_pause"):
			current_screen.call("toggle_pause")
		return
	if history_stack.size() > 1:
		go_back()
	elif current_route != "home" and current_route != "title":
		navigate_to("home", {}, true)


func navigate_to(route_name: String, params: Dictionary = {}, clear_history: bool = false, instant: bool = false) -> bool:
	if not ROUTE_SCENES.has(route_name) or _screen_host == null:
		push_error("SceneRouter: Unknown route '%s' or unbound root." % route_name)
		return false
	if _is_transitioning:
		return false

	close_all_modals()
	if clear_history:
		history_stack.clear()
	history_stack.append({"route": route_name, "params": params.duplicate(true)})

	if instant or (_transition_rect == null and _loading_overlay == null):
		_swap_screen(route_name, params, null)
		return true

	# Branded threaded async loading screen for heavy combat scenes
	if _loading_overlay != null and ASYNC_LOADING_ROUTES.has(route_name):
		_navigate_with_loading_screen(route_name, params)
		return true

	if PlatformManager.is_reduced_motion():
		_swap_screen(route_name, params, null)
		return true

	_is_transitioning = true
	_transition_rect.visible = true
	_transition_rect.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_transition_rect, "modulate:a", 1.0, 0.12)
	tw.tween_callback(func() -> void:
		_swap_screen(route_name, params, null)
	)
	tw.tween_property(_transition_rect, "modulate:a", 0.0, 0.16)
	tw.tween_callback(func() -> void:
		_transition_rect.visible = false
		_is_transitioning = false
	)
	return true


func _navigate_with_loading_screen(route_name: String, params: Dictionary) -> void:
	_is_transitioning = true
	var dest_title := "ENTERING MERIDIAN ARENA..."
	if params.has("stage_id"):
		var st := DataRegistry.get_stage(str(params["stage_id"]))
		if st != null:
			dest_title = "DEPLOYING TO %s — %s" % [st.code, st.display_name]
	_loading_overlay.show_loading(dest_title)

	var scene_path: String = ROUTE_SCENES[route_name]
	var req_err := ResourceLoader.load_threaded_request(scene_path, "PackedScene")
	var packed: PackedScene = null
	if req_err == OK:
		var prog: Array = [0.0]
		var guard := 0
		while guard < 180:
			guard += 1
			var status := ResourceLoader.load_threaded_get_status(scene_path, prog)
			var p_val := clampf(float(prog[0]) if not prog.is_empty() else 0.5, 0.15, 0.95)
			_loading_overlay.set_progress(p_val)
			if status == ResourceLoader.THREAD_LOAD_LOADED:
				packed = ResourceLoader.load_threaded_get(scene_path) as PackedScene
				break
			elif status != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				break
			await get_tree().process_frame

	_loading_overlay.set_progress(1.0)
	_swap_screen(route_name, params, packed)
	await get_tree().process_frame
	_loading_overlay.hide_loading(false)
	_is_transitioning = false


func go_back() -> bool:
	if history_stack.size() <= 1:
		return false
	history_stack.pop_back()
	var prev: Dictionary = history_stack.back()
	_swap_screen(str(prev["route"]), prev.get("params", {}), null)
	return true


func _swap_screen(route_name: String, params: Dictionary, preloaded_scene: PackedScene = null) -> void:
	if current_screen != null and is_instance_valid(current_screen):
		current_screen.queue_free()
		current_screen = null

	var packed := preloaded_scene if preloaded_scene != null else (ResourceLoader.load(ROUTE_SCENES[route_name]) as PackedScene)
	if packed == null:
		CrashHandler.record_error("scene_router", "Failed to load scene '%s'" % ROUTE_SCENES[route_name], true)
		push_error("SceneRouter: Failed to load scene '%s'" % ROUTE_SCENES[route_name])
		return

	var instance := packed.instantiate()
	_screen_host.add_child(instance)
	if instance is Control:
		(instance as Control).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	current_screen = instance
	current_route = route_name

	if instance.has_method("setup"):
		instance.call("setup", params)

	if _app_root != null and _app_root.has_method("update_chrome_for_route"):
		_app_root.call("update_chrome_for_route", route_name, not CHROME_HIDDEN_ROUTES.has(route_name))

	if route_name != "battle":
		AudioManager.play_bgm("hub_theme")

	GameEvents.navigation_changed.emit(route_name)


func open_modal(modal_name: String, params: Dictionary = {}) -> Node:
	if not MODAL_SCENES.has(modal_name) or _modal_host == null:
		push_error("SceneRouter: Unknown modal '%s' or unbound modal host." % modal_name)
		return null
	var packed := ResourceLoader.load(MODAL_SCENES[modal_name]) as PackedScene
	if packed == null:
		CrashHandler.record_error("scene_router", "Failed to load modal '%s'" % MODAL_SCENES[modal_name], true)
		push_error("SceneRouter: Failed to load modal '%s'" % MODAL_SCENES[modal_name])
		return null

	var modal := packed.instantiate()
	_modal_host.add_child(modal)
	if modal is Control:
		(modal as Control).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_stack.append(modal)
	_modal_host.visible = true
	_modal_host.mouse_filter = Control.MOUSE_FILTER_STOP

	if modal.has_method("setup"):
		modal.call("setup", params)
	AudioManager.play_sfx("ui_tap", true)
	return modal


func close_modal(modal_node: Node) -> void:
	if modal_node == null:
		return
	modal_stack.erase(modal_node)
	if is_instance_valid(modal_node):
		modal_node.queue_free()
	_refresh_modal_host_visibility()


func close_top_modal() -> void:
	if modal_stack.is_empty():
		return
	var top: Node = modal_stack.pop_back()
	if is_instance_valid(top):
		top.queue_free()
	AudioManager.play_sfx("ui_back", true)
	_refresh_modal_host_visibility()


func close_all_modals() -> void:
	for m in modal_stack:
		if is_instance_valid(m):
			m.queue_free()
	modal_stack.clear()
	_refresh_modal_host_visibility()


func _refresh_modal_host_visibility() -> void:
	if _modal_host == null:
		return
	var has_modals := not modal_stack.is_empty()
	_modal_host.visible = has_modals
	_modal_host.mouse_filter = Control.MOUSE_FILTER_STOP if has_modals else Control.MOUSE_FILTER_IGNORE
