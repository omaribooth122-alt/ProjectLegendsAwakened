extends Control
## Visual-Novel Anime Story Cutscene Modal with expressive character portraits & typewriter dialogue.

signal dialogue_finished()

var sequence: DialogueSequenceData = null
var _line_index: int = 0
var _typing_tween: Tween = null
var _is_typing: bool = false
var _final_button_text: String = "BEGIN BATTLE ▶"

@onready var backdrop: TextureRect = %Backdrop
@onready var chapter_label: Label = %ChapterLabel
@onready var left_portrait: TextureRect = %LeftPortrait
@onready var right_portrait: TextureRect = %RightPortrait
@onready var speaker_label: Label = %SpeakerLabel
@onready var title_label: Label = %TitleLabel
@onready var body_label: Label = %BodyLabel
@onready var next_btn: Button = %NextBtn
@onready var skip_btn: Button = %SkipBtn


func _ready() -> void:
	UiFactory.style_action_button(next_btn, UiFactory.COL_GOLD, true)
	next_btn.pressed.connect(_on_advance)
	skip_btn.pressed.connect(request_close)


func setup(params: Dictionary) -> void:
	var dlg_id := str(params.get("dialogue_id", ""))
	_final_button_text = str(params.get("final_button_text", "BEGIN BATTLE ▶"))
	sequence = DataRegistry.get_dialogue(dlg_id)
	if sequence == null or sequence.lines.is_empty():
		request_close()
		return
	if ResourceLoader.exists(sequence.backdrop_path):
		backdrop.texture = ResourceLoader.load(sequence.backdrop_path) as Texture2D
	chapter_label.text = sequence.chapter_label
	_line_index = 0
	left_portrait.texture = null
	right_portrait.texture = null
	_show_current_line()


func _show_current_line() -> void:
	if sequence == null or _line_index >= sequence.lines.size():
		request_close()
		return
	var line: Dictionary = sequence.lines[_line_index]
	var side := str(line.get("side", "left"))
	var port_path := str(line.get("portrait", ""))
	if ResourceLoader.exists(port_path):
		var tex := ResourceLoader.load(port_path) as Texture2D
		if side == "right":
			right_portrait.texture = tex
		else:
			left_portrait.texture = tex

	left_portrait.modulate = Color.WHITE if side == "left" else Color(0.45, 0.48, 0.58, 0.65)
	right_portrait.modulate = Color.WHITE if side == "right" else Color(0.45, 0.48, 0.58, 0.65)

	speaker_label.text = str(line.get("speaker", "Vanguard"))
	title_label.text = str(line.get("title", ""))
	body_label.text = str(line.get("text", ""))
	body_label.visible_ratio = 0.0
	_is_typing = true

	if _typing_tween != null:
		_typing_tween.kill()
	_typing_tween = create_tween()
	var dur := clampf(float(body_label.text.length()) * 0.018, 0.45, 2.2)
	_typing_tween.tween_property(body_label, "visible_ratio", 1.0, dur)
	_typing_tween.tween_callback(func() -> void: _is_typing = false)

	var is_last := (_line_index >= sequence.lines.size() - 1)
	next_btn.text = _final_button_text if is_last else "CONTINUE ▶"


func _on_advance() -> void:
	AudioManager.play_sfx("ui_tap", true)
	if _is_typing:
		if _typing_tween != null:
			_typing_tween.kill()
		body_label.visible_ratio = 1.0
		_is_typing = false
		return
	_line_index += 1
	if sequence == null or _line_index >= sequence.lines.size():
		request_close()
	else:
		_show_current_line()


func request_close() -> void:
	if _typing_tween != null:
		_typing_tween.kill()
	dialogue_finished.emit()
	SceneRouter.close_modal(self)
