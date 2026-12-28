extends PanelContainer
## Persistent top mobile HUD bar displaying Commander rank, Stamina (+live regen countdown & potion button),
## Gold, Astral Gems, and Settings access.

@onready var rank_label: Label = %RankLabel
@onready var name_label: Label = %NameLabel
@onready var stamina_label: Label = %StaminaLabel
@onready var regen_label: Label = %RegenLabel
@onready var stamina_plus_btn: Button = %StaminaPlusBtn
@onready var gold_label: Label = %GoldLabel
@onready var gems_label: Label = %GemsLabel
@onready var admin_btn: Button = %AdminBtn
@onready var settings_btn: Button = %SettingsBtn


func _ready() -> void:
	add_theme_stylebox_override("panel", UiFactory.make_panel_style(Color(0.05, 0.07, 0.14, 0.96), Color(0.28, 0.38, 0.62, 0.9), 2, 0, 16, 10))
	UiFactory.style_action_button(admin_btn, UiFactory.COL_GOLD, true)
	admin_btn.visible = OS.is_debug_build()
	stamina_plus_btn.pressed.connect(_on_stamina_plus_pressed)
	admin_btn.pressed.connect(func() -> void: SceneRouter.open_modal("admin"))
	settings_btn.pressed.connect(_on_settings_pressed)
	GameEvents.currencies_changed.connect(refresh)
	GameEvents.stamina_changed.connect(_on_stamina_changed)
	GameEvents.commander_leveled_up.connect(func(_lv: int) -> void: refresh())
	refresh()


func refresh() -> void:
	rank_label.text = "LV.%d" % GameState.commander_level
	name_label.text = GameState.commander_name
	gold_label.text = UiFactory.format_number(GameState.gold)
	gems_label.text = UiFactory.format_number(GameState.gems)
	var secs := GameState.refresh_stamina(-1, false)
	_on_stamina_changed(GameState.stamina, GameState.get_max_stamina(), secs)


func _on_stamina_changed(cur: int, max_s: int, secs_left: int) -> void:
	stamina_label.text = "%d/%d" % [cur, max_s]
	if secs_left > 0:
		regen_label.text = "+1 in %s" % UiFactory.format_duration_mmss(secs_left)
		regen_label.visible = true
	else:
		regen_label.text = "FULL"
		regen_label.visible = true


func _on_stamina_plus_pressed() -> void:
	if GameState.use_stamina_potion():
		AudioManager.play_sfx("heal", true)
		GameEvents.emit_toast("+40 Stamina restored! (%d Tonics left)" % GameState.get_item_count("stamina_potion"), UiFactory.COL_EMERALD)
	else:
		AudioManager.play_sfx("ui_error", true)
		GameEvents.emit_toast("No Stamina Potions! Buy Aether Tonics in the Shop.", UiFactory.COL_CRIMSON)


func _on_settings_pressed() -> void:
	SceneRouter.open_modal("settings")
