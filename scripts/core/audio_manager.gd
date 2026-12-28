extends Node
## Audio manager driving Music, SFX, and UI buses with BGM crossfading and polyphonic SFX pool.

const BGM_PATHS: Dictionary = {
	"hub_theme": "res://assets/audio/bgm/bgm_hub_meridian.wav",
	"battle_standard": "res://assets/audio/bgm/bgm_battle_vanguard.wav",
	"battle_boss": "res://assets/audio/bgm/bgm_boss_eclipse.wav",
}

const SFX_PATHS: Dictionary = {
	"ui_tap": "res://assets/audio/sfx/sfx_ui_tap.wav",
	"ui_confirm": "res://assets/audio/sfx/sfx_ui_confirm.wav",
	"ui_back": "res://assets/audio/sfx/sfx_ui_back.wav",
	"ui_error": "res://assets/audio/sfx/sfx_ui_error.wav",
	"slash": "res://assets/audio/sfx/sfx_slash.wav",
	"magic": "res://assets/audio/sfx/sfx_magic.wav",
	"crit": "res://assets/audio/sfx/sfx_crit.wav",
	"heal": "res://assets/audio/sfx/sfx_heal.wav",
	"ultimate": "res://assets/audio/sfx/sfx_ultimate.wav",
	"summon_ssr": "res://assets/audio/sfx/sfx_summon_ssr.wav",
	"level_up": "res://assets/audio/sfx/sfx_level_up.wav",
	"victory": "res://assets/audio/sfx/sfx_victory.wav",
	"defeat": "res://assets/audio/sfx/sfx_defeat.wav",
}

var _bgm_player_a: AudioStreamPlayer
var _bgm_player_b: AudioStreamPlayer
var _active_bgm_player: AudioStreamPlayer
var _bgm_tween: Tween = null
var _current_bgm_id: String = ""
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0
var _stream_cache: Dictionary = {}
var _app_backgrounded: bool = false
var _music_ducked: bool = false


func _ready() -> void:
	_bgm_player_a = AudioStreamPlayer.new()
	_bgm_player_a.bus = &"Music"
	add_child(_bgm_player_a)

	_bgm_player_b = AudioStreamPlayer.new()
	_bgm_player_b.bus = &"Music"
	add_child(_bgm_player_b)
	_active_bgm_player = _bgm_player_a

	for _i in range(8):
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_sfx_pool.append(p)

	GameEvents.settings_changed.connect(apply_audio_settings)
	apply_audio_settings()


func _exit_tree() -> void:
	stop_bgm()
	for p in _sfx_pool:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	_stream_cache.clear()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_app_backgrounded = true
		apply_audio_settings()
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_app_backgrounded = false
		apply_audio_settings()


func apply_audio_settings() -> void:
	var muted := bool(GameState.settings.get("muted", false)) or _app_backgrounded
	var master_vol := clampf(float(GameState.settings.get("master_volume", 0.85)), 0.0, 1.0)
	var music_vol := clampf(float(GameState.settings.get("music_volume", 0.70)), 0.0, 1.0)
	if _music_ducked:
		music_vol *= 0.45
	var sfx_vol := clampf(float(GameState.settings.get("sfx_volume", 0.85)), 0.0, 1.0)
	var ui_vol := clampf(float(GameState.settings.get("ui_volume", sfx_vol)), 0.0, 1.0)

	_set_bus("Master", master_vol, muted)
	_set_bus("Music", music_vol, muted)
	_set_bus("SFX", sfx_vol, muted)
	_set_bus("UI", ui_vol, muted)


func set_music_ducked(ducked: bool) -> void:
	if _music_ducked == ducked:
		return
	_music_ducked = ducked
	apply_audio_settings()


func trim_inactive_streams() -> void:
	var active_bgm_path := str(BGM_PATHS.get(_current_bgm_id, ""))
	var keys := _stream_cache.keys()
	for k in keys:
		var path := str(k)
		if path != active_bgm_path and path.find("/bgm/") != -1:
			_stream_cache.erase(path)


func _set_bus(bus_name: String, linear_vol: float, muted: bool) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	AudioServer.set_bus_mute(idx, muted or linear_vol <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(0.001, linear_vol)))


func play_bgm(track_id: String, fade_seconds: float = 0.65) -> void:
	if track_id == _current_bgm_id and _active_bgm_player != null and _active_bgm_player.playing:
		return
	if not BGM_PATHS.has(track_id):
		return
	var stream := _load_stream(BGM_PATHS[track_id])
	if stream == null:
		return
	if stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		var wav := stream as AudioStreamWAV
		wav.loop_begin = 0
		var bytes_per_sample := 2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 1
		var channels := 2 if wav.stereo else 1
		wav.loop_end = int(wav.data.size() / maxi(1, bytes_per_sample * channels))

	_current_bgm_id = track_id
	var incoming := _bgm_player_b if _active_bgm_player == _bgm_player_a else _bgm_player_a
	var outgoing := _active_bgm_player
	_active_bgm_player = incoming

	incoming.stream = stream
	incoming.volume_db = -36.0
	incoming.play()

	if _bgm_tween != null and _bgm_tween.is_valid():
		_bgm_tween.kill()
	_bgm_tween = create_tween()
	_bgm_tween.set_parallel(true)
	_bgm_tween.tween_property(incoming, "volume_db", 0.0, fade_seconds)
	if outgoing != null and outgoing.playing:
		_bgm_tween.tween_property(outgoing, "volume_db", -36.0, fade_seconds)
		_bgm_tween.chain().tween_callback(func() -> void:
			if is_instance_valid(outgoing):
				outgoing.stop()
				outgoing.stream = null
		)


func stop_bgm() -> void:
	_current_bgm_id = ""
	if _bgm_tween != null and _bgm_tween.is_valid():
		_bgm_tween.kill()
	_bgm_tween = null
	if _bgm_player_a != null and is_instance_valid(_bgm_player_a):
		_bgm_player_a.stop()
		_bgm_player_a.stream = null
	if _bgm_player_b != null and is_instance_valid(_bgm_player_b):
		_bgm_player_b.stop()
		_bgm_player_b.stream = null


func play_sfx(sfx_id: String, is_ui: bool = false) -> void:
	if not SFX_PATHS.has(sfx_id) or _sfx_pool.is_empty():
		return
	var stream := _load_stream(SFX_PATHS[sfx_id])
	if stream == null:
		return
	var player := _sfx_pool[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_pool.size()
	player.bus = &"UI" if is_ui else &"SFX"
	player.stream = stream
	player.play()


func _load_stream(path: String) -> AudioStream:
	if _stream_cache.has(path):
		return _stream_cache[path] as AudioStream
	if not ResourceLoader.exists(path):
		return null
	var loaded := ResourceLoader.load(path) as AudioStream
	if loaded != null:
		_stream_cache[path] = loaded
	return loaded
