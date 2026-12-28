extends PanelContainer
## Persistent bottom 5-tab portrait mobile navigation dock with active highlights & quest alerts.

const TABS: Array[Dictionary] = [
	{"route": "home", "label": "HOME", "icon": "⌂"},
	{"route": "heroes", "label": "VANGUARDS", "icon": "⚔"},
	{"route": "campaign", "label": "CAMPAIGN", "icon": "✦"},
	{"route": "summon", "label": "SUMMON", "icon": "◈"},
	{"route": "shop", "label": "SHOP", "icon": "❖"},
]

@onready var tab_row: HBoxContainer = %TabRow
var _buttons: Dictionary = {}


func _ready() -> void:
	add_theme_stylebox_override("panel", UiFactory.make_panel_style(Color(0.05, 0.07, 0.14, 0.98), Color(0.32, 0.44, 0.72, 0.9), 2, 0, 12, 10))
	_build_tabs()
	GameEvents.navigation_changed.connect(set_active_route)
	GameEvents.quest_progress_updated.connect(func(_q: String) -> void: _refresh_badges())
	GameEvents.quest_claimed.connect(func(_q: String) -> void: _refresh_badges())
	set_active_route(SceneRouter.current_route)


func _build_tabs() -> void:
	for child in tab_row.get_children():
		child.queue_free()
	_buttons.clear()
	for tab in TABS:
		var route: String = tab["route"]
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 96)
		btn.text = "%s\n%s" % [tab["icon"], tab["label"]]
		btn.add_theme_font_size_override("font_size", 22)
		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_tap", true)
			SceneRouter.navigate_to(route, {}, true)
		)
		tab_row.add_child(btn)
		_buttons[route] = btn
	_refresh_badges()


func set_active_route(route_name: String) -> void:
	var effective := route_name
	if route_name == "trials":
		effective = "campaign"
	elif route_name == "quests":
		effective = "home"
	for route_key in _buttons.keys():
		var route: String = str(route_key)
		var btn: Button = _buttons[route_key]
		var is_active: bool = (route == effective)
		if is_active:
			UiFactory.style_action_button(btn, UiFactory.COL_GOLD, true)
		else:
			var normal := UiFactory.make_panel_style(Color(0.10, 0.13, 0.24, 0.95), Color(0.24, 0.32, 0.50, 0.7), 2, 14, 8, 8)
			btn.add_theme_stylebox_override("normal", normal)
			btn.add_theme_stylebox_override("hover", UiFactory.make_panel_style(Color(0.14, 0.19, 0.34, 1.0), UiFactory.COL_GOLD, 2, 14, 8, 8))
			btn.add_theme_stylebox_override("pressed", normal)
			btn.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96))
	_refresh_badges()


func _refresh_badges() -> void:
	if _buttons.has("home"):
		var claimable := GameState.get_claimable_quest_count()
		var home_btn: Button = _buttons["home"]
		home_btn.text = "⌂ (%d)\nHOME" % claimable if claimable > 0 else "⌂\nHOME"
