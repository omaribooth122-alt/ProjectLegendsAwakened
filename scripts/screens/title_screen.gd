extends Control
## Title / Boot Splash Screen with animated meridian sky, Save Profile detection, and Commander setup.

@onready var hero_preview: TextureRect = %HeroPreview
@onready var profile_status: Label = %ProfileStatus
@onready var name_input: LineEdit = %NameInput
@onready var play_btn: Button = %PlayBtn
@onready var version_label: Label = %VersionLabel


func _ready() -> void:
	UiFactory.style_action_button(play_btn, UiFactory.COL_GOLD, true)
	play_btn.pressed.connect(_on_play_pressed)
	version_label.text = "v1.0.0  •  Godot 4.8 Mobile  •  Original IP"
	_refresh_title()


func setup(_params: Dictionary) -> void:
	_refresh_title()


func _refresh_title() -> void:
	if ResourceLoader.exists("res://assets/art/portraits/hero_kaelen_voss.png"):
		hero_preview.texture = ResourceLoader.load("res://assets/art/portraits/hero_kaelen_voss.png") as Texture2D

	if SaveManager.has_save():
		profile_status.text = "SAVE DETECTED: %s  (Lv.%d  •  CP %d)" % [GameState.commander_name, GameState.commander_level, GameState.get_squad_power()]
		name_input.visible = false
		play_btn.text = "CONTINUE JOURNEY ▶"
	else:
		profile_status.text = "ENTER YOUR COMMANDER CALLSIGN TO AWAKEN THE MERIDIAN"
		name_input.visible = true
		name_input.text = GameState.commander_name
		play_btn.text = "AWAKEN & PLAY ▶"


func _on_play_pressed() -> void:
	if name_input.visible:
		var chosen := name_input.text.strip_edges()
		if chosen.length() >= 2:
			GameState.commander_name = chosen.substr(0, 18)
		GameState.save_now()
	AudioManager.play_sfx("ui_confirm", true)
	SceneRouter.navigate_to("home", {}, true)
