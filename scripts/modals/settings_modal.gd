extends Control
## Complete Mobile Settings, Graphics, Touch/Accessibility, Offline & Cloud Save, and Diagnostics Modal.

var _reset_armed: bool = false
var _active_tab: String = "general"

@onready var close_btn: Button = %CloseBtn
@onready var tab_general_btn: Button = %TabGeneralBtn
@onready var tab_access_btn: Button = %TabAccessBtn
@onready var tab_save_btn: Button = %TabSaveBtn
@onready var general_section: VBoxContainer = %GeneralSection
@onready var access_section: VBoxContainer = %AccessSection
@onready var save_section: VBoxContainer = %SaveSection

# General: Profile, 4-Bus Audio, Mobile Graphics & Perf
@onready var name_edit: LineEdit = %NameEdit
@onready var rename_btn: Button = %RenameBtn
@onready var master_slider: HSlider = %MasterSlider
@onready var music_slider: HSlider = %MusicSlider
@onready var sfx_slider: HSlider = %SfxSlider
@onready var ui_audio_slider: HSlider = %UiAudioSlider
@onready var mute_check: CheckButton = %MuteCheck
@onready var device_profile_label: Label = %DeviceProfileLabel
@onready var quality_low_btn: Button = %QualityLowBtn
@onready var quality_med_btn: Button = %QualityMedBtn
@onready var quality_high_btn: Button = %QualityHighBtn
@onready var quality_desc_label: Label = %QualityDescLabel
@onready var fps_30_btn: Button = %Fps30Btn
@onready var fps_60_btn: Button = %Fps60Btn
@onready var fps_120_btn: Button = %Fps120Btn
@onready var scale_75_btn: Button = %Scale75Btn
@onready var scale_85_btn: Button = %Scale85Btn
@onready var scale_100_btn: Button = %Scale100Btn
@onready var battery_saver_check: CheckButton = %BatterySaverCheck
@onready var perf_hud_check: CheckButton = %PerfHudCheck

# Touch & Accessibility
@onready var haptics_check: CheckButton = %HapticsCheck
@onready var sens_slow_btn: Button = %SensSlowBtn
@onready var sens_norm_btn: Button = %SensNormBtn
@onready var sens_fast_btn: Button = %SensFastBtn
@onready var cb_off_btn: Button = %CbOffBtn
@onready var cb_deut_btn: Button = %CbDeutBtn
@onready var cb_prot_btn: Button = %CbProtBtn
@onready var cb_trit_btn: Button = %CbTritBtn
@onready var cb_symbols_check: CheckButton = %CbSymbolsCheck
@onready var text_100_btn: Button = %Text100Btn
@onready var text_115_btn: Button = %Text115Btn
@onready var text_125_btn: Button = %Text125Btn
@onready var reduced_motion_check: CheckButton = %ReducedMotionCheck
@onready var high_contrast_check: CheckButton = %HighContrastCheck
@onready var shake_check: CheckButton = %ShakeCheck
@onready var cutin_check: CheckButton = %CutInCheck

# Offline Save, Cloud Sync & Diagnostics
@onready var save_status_label: Label = %SaveStatusLabel
@onready var cloud_status_label: Label = %CloudStatusLabel
@onready var save_now_btn: Button = %SaveNowBtn
@onready var cloud_upload_btn: Button = %CloudUploadBtn
@onready var cloud_merge_btn: Button = %CloudMergeBtn
@onready var cloud_restore_btn: Button = %CloudRestoreBtn
@onready var transfer_edit: LineEdit = %TransferEdit
@onready var export_code_btn: Button = %ExportCodeBtn
@onready var import_code_btn: Button = %ImportCodeBtn
@onready var mem_status_label: Label = %MemStatusLabel
@onready var trim_mem_btn: Button = %TrimMemBtn
@onready var export_diag_btn: Button = %ExportDiagBtn
@onready var reset_btn: Button = %ResetBtn


func _ready() -> void:
	close_btn.pressed.connect(request_close)
	tab_general_btn.pressed.connect(func() -> void: _switch_tab("general"))
	tab_access_btn.pressed.connect(func() -> void: _switch_tab("access"))
	tab_save_btn.pressed.connect(func() -> void: _switch_tab("save"))

	rename_btn.pressed.connect(_on_rename)
	master_slider.value_changed.connect(func(v: float) -> void: GameState.update_setting("master_volume", v))
	music_slider.value_changed.connect(func(v: float) -> void: GameState.update_setting("music_volume", v))
	sfx_slider.value_changed.connect(func(v: float) -> void: GameState.update_setting("sfx_volume", v))
	ui_audio_slider.value_changed.connect(func(v: float) -> void: GameState.update_setting("ui_volume", v))
	mute_check.toggled.connect(func(b: bool) -> void: GameState.update_setting("muted", b))

	quality_low_btn.pressed.connect(func() -> void: _set_opt("graphics_quality", "low"))
	quality_med_btn.pressed.connect(func() -> void: _set_opt("graphics_quality", "medium"))
	quality_high_btn.pressed.connect(func() -> void: _set_opt("graphics_quality", "high"))
	fps_30_btn.pressed.connect(func() -> void: _set_opt("target_fps", 30))
	fps_60_btn.pressed.connect(func() -> void: _set_opt("target_fps", 60))
	fps_120_btn.pressed.connect(func() -> void: _set_opt("target_fps", 120))
	scale_75_btn.pressed.connect(func() -> void: _set_opt("render_scale", 0.75))
	scale_85_btn.pressed.connect(func() -> void: _set_opt("render_scale", 0.85))
	scale_100_btn.pressed.connect(func() -> void: _set_opt("render_scale", 1.0))
	battery_saver_check.toggled.connect(func(b: bool) -> void: _set_opt("battery_saver", b))
	perf_hud_check.toggled.connect(func(b: bool) -> void: _set_opt("show_perf_overlay", b))

	haptics_check.toggled.connect(func(b: bool) -> void: _set_opt("haptics_enabled", b))
	sens_slow_btn.pressed.connect(func() -> void: _set_opt("touch_sensitivity", 0.75))
	sens_norm_btn.pressed.connect(func() -> void: _set_opt("touch_sensitivity", 1.0))
	sens_fast_btn.pressed.connect(func() -> void: _set_opt("touch_sensitivity", 1.35))
	cb_off_btn.pressed.connect(func() -> void: _set_opt("colorblind_mode", "off"))
	cb_deut_btn.pressed.connect(func() -> void: _set_opt("colorblind_mode", "deuteranopia"))
	cb_prot_btn.pressed.connect(func() -> void: _set_opt("colorblind_mode", "protanopia"))
	cb_trit_btn.pressed.connect(func() -> void: _set_opt("colorblind_mode", "tritanopia"))
	cb_symbols_check.toggled.connect(func(b: bool) -> void: _set_opt("colorblind_symbols", b))
	text_100_btn.pressed.connect(func() -> void: _set_opt("text_scale", 1.0))
	text_115_btn.pressed.connect(func() -> void: _set_opt("text_scale", 1.15))
	text_125_btn.pressed.connect(func() -> void: _set_opt("text_scale", 1.25))
	reduced_motion_check.toggled.connect(func(b: bool) -> void: _set_opt("reduced_motion", b))
	high_contrast_check.toggled.connect(func(b: bool) -> void: _set_opt("high_contrast", b))
	shake_check.toggled.connect(func(b: bool) -> void: _set_opt("screen_shake_enabled", b))
	cutin_check.toggled.connect(func(b: bool) -> void: _set_opt("cut_in_enabled", b))

	save_now_btn.pressed.connect(_on_save_now)
	cloud_upload_btn.pressed.connect(_on_cloud_upload)
	cloud_merge_btn.pressed.connect(_on_cloud_merge)
	cloud_restore_btn.pressed.connect(_on_cloud_restore)
	export_code_btn.pressed.connect(_on_export_code)
	import_code_btn.pressed.connect(_on_import_code)
	trim_mem_btn.pressed.connect(_on_trim_memory)
	export_diag_btn.pressed.connect(_on_export_diagnostics)
	reset_btn.pressed.connect(_on_reset_save)

	UiFactory.style_action_button(save_now_btn, UiFactory.COL_EMERALD, true)
	UiFactory.style_action_button(cloud_upload_btn, UiFactory.COL_CYAN, true)
	UiFactory.style_action_button(cloud_merge_btn, UiFactory.COL_GOLD, true)
	UiFactory.style_action_button(cloud_restore_btn, Color(0.24, 0.30, 0.52), false)
	UiFactory.style_action_button(reset_btn, UiFactory.COL_CRIMSON, false)
	refresh()


func setup(params: Dictionary) -> void:
	_reset_armed = false
	if params.has("tab"):
		_active_tab = str(params["tab"])
	refresh()


func request_close() -> void:
	SceneRouter.close_modal(self)


func _switch_tab(tab_name: String) -> void:
	_active_tab = tab_name
	AudioManager.play_sfx("ui_tap", true)
	PlatformManager.trigger_haptic("tap")
	refresh()


func _set_opt(key: String, val: Variant) -> void:
	GameState.update_setting(key, val)
	AudioManager.play_sfx("ui_tap", true)
	PlatformManager.trigger_haptic("tap")
	refresh()


func refresh() -> void:
	general_section.visible = (_active_tab == "general")
	access_section.visible = (_active_tab == "access")
	save_section.visible = (_active_tab == "save")
	UiFactory.style_action_button(tab_general_btn, UiFactory.COL_GOLD if _active_tab == "general" else Color(0.14, 0.19, 0.34), _active_tab == "general")
	UiFactory.style_action_button(tab_access_btn, UiFactory.COL_GOLD if _active_tab == "access" else Color(0.14, 0.19, 0.34), _active_tab == "access")
	UiFactory.style_action_button(tab_save_btn, UiFactory.COL_GOLD if _active_tab == "save" else Color(0.14, 0.19, 0.34), _active_tab == "save")

	name_edit.text = GameState.commander_name
	master_slider.set_value_no_signal(float(GameState.settings.get("master_volume", 0.85)))
	music_slider.set_value_no_signal(float(GameState.settings.get("music_volume", 0.70)))
	sfx_slider.set_value_no_signal(float(GameState.settings.get("sfx_volume", 0.85)))
	ui_audio_slider.set_value_no_signal(float(GameState.settings.get("ui_volume", 0.85)))
	mute_check.set_pressed_no_signal(bool(GameState.settings.get("muted", false)))

	device_profile_label.text = "DEVICE: " + PlatformManager.get_device_profile_summary()
	battery_saver_check.set_pressed_no_signal(bool(GameState.settings.get("battery_saver", false)))
	perf_hud_check.set_pressed_no_signal(bool(GameState.settings.get("show_perf_overlay", false)))
	haptics_check.set_pressed_no_signal(bool(GameState.settings.get("haptics_enabled", true)))
	cb_symbols_check.set_pressed_no_signal(bool(GameState.settings.get("colorblind_symbols", false)))
	reduced_motion_check.set_pressed_no_signal(bool(GameState.settings.get("reduced_motion", false)))
	high_contrast_check.set_pressed_no_signal(bool(GameState.settings.get("high_contrast", false)))
	shake_check.set_pressed_no_signal(bool(GameState.settings.get("screen_shake_enabled", true)))
	cutin_check.set_pressed_no_signal(bool(GameState.settings.get("cut_in_enabled", true)))

	_refresh_pill_groups()

	save_status_label.text = "OFFLINE SAVE v%d: SHA-256 VERIFIED • SOURCE: %s" % [SaveManager.SAVE_VERSION, SaveManager.last_load_source.to_upper()]
	cloud_status_label.text = "CLOUD SYNC: %s • OFFLINE QUEUE: %d • DEV: %s" % [
		CloudSaveManager.last_sync_status, CloudSaveManager.pending_offline_queue.size(), CloudSaveManager.device_id
	]
	var mem := MemoryManager.get_memory_snapshot()
	mem_status_label.text = "RAM: %.1f MB • VRAM: %.1f MB • Textures: %d/%d • Nodes: %d • Reports: %d" % [
		float(mem["static_mb"]), float(mem["vram_mb"]), int(mem["cached_textures"]), int(mem["max_cached_textures"]),
		int(mem["nodes"]), CrashHandler.list_diagnostic_reports().size()
	]
	reset_btn.text = "TAP AGAIN TO CONFIRM FULL RESET" if _reset_armed else "RESET SAVE DATA (NEW GAME)"


func _refresh_pill_groups() -> void:
	var q := str(GameState.settings.get("graphics_quality", "medium")).to_lower()
	_style_pill(quality_low_btn, q == "low")
	_style_pill(quality_med_btn, q == "medium")
	_style_pill(quality_high_btn, q == "high")
	match q:
		"low":
			quality_desc_label.text = "LOW (Battery Saver): 0.5x 3D VFX buffer, 35% particles, baked aura lighting."
		"high":
			quality_desc_label.text = "HIGH (Flagship Android/iOS): 1.0x 3D VFX, 2x MSAA, HDR Bloom, 100% GPU particles."
		_:
			quality_desc_label.text = "MEDIUM (Balanced Mobile): Full 3D VFX, 75% GPU particles, dynamic elemental lighting."

	var fps := int(GameState.settings.get("target_fps", 60))
	_style_pill(fps_30_btn, fps <= 30)
	_style_pill(fps_60_btn, fps > 30 and fps <= 60)
	_style_pill(fps_120_btn, fps > 60)

	var sc := float(GameState.settings.get("render_scale", 1.0))
	_style_pill(scale_75_btn, sc <= 0.78)
	_style_pill(scale_85_btn, sc > 0.78 and sc < 0.95)
	_style_pill(scale_100_btn, sc >= 0.95)

	var sens := float(GameState.settings.get("touch_sensitivity", 1.0))
	_style_pill(sens_slow_btn, sens < 0.9)
	_style_pill(sens_norm_btn, sens >= 0.9 and sens <= 1.15)
	_style_pill(sens_fast_btn, sens > 1.15)

	var cb := str(GameState.settings.get("colorblind_mode", "off")).to_lower()
	_style_pill(cb_off_btn, cb == "off")
	_style_pill(cb_deut_btn, cb == "deuteranopia")
	_style_pill(cb_prot_btn, cb == "protanopia")
	_style_pill(cb_trit_btn, cb == "tritanopia")

	var ts := float(GameState.settings.get("text_scale", 1.0))
	_style_pill(text_100_btn, ts < 1.08)
	_style_pill(text_115_btn, ts >= 1.08 and ts < 1.20)
	_style_pill(text_125_btn, ts >= 1.20)


func _style_pill(btn: Button, active: bool) -> void:
	UiFactory.style_action_button(btn, UiFactory.COL_GOLD if active else Color(0.14, 0.19, 0.34), active)


func _on_rename() -> void:
	if GameState.set_commander_name(name_edit.text):
		AudioManager.play_sfx("ui_confirm", true)
		GameEvents.emit_toast("Callsign updated to %s!" % GameState.commander_name, UiFactory.COL_EMERALD)
	else:
		AudioManager.play_sfx("ui_error", true)
		GameEvents.emit_toast("Callsign must be 2–18 characters.", UiFactory.COL_CRIMSON)


func _on_save_now() -> void:
	if GameState.save_now():
		AudioManager.play_sfx("ui_confirm", true)
		GameEvents.emit_toast("Offline save written atomically with rolling backup!", UiFactory.COL_EMERALD)
	else:
		AudioManager.play_sfx("ui_error", true)
		GameEvents.emit_toast("Save failed! Check storage permissions.", UiFactory.COL_CRIMSON)
	refresh()


func _on_cloud_upload() -> void:
	var r := CloudSaveManager.upload_to_cloud()
	if bool(r.get("ok", false)):
		AudioManager.play_sfx("ui_confirm", true)
		GameEvents.emit_toast("Cloud Vault synchronized (%s)!" % CloudSaveManager.last_sync_status, UiFactory.COL_CYAN)
	else:
		AudioManager.play_sfx("ui_error", true)
		GameEvents.emit_toast(str(r.get("reason", "Cloud upload queued offline.")), UiFactory.COL_GOLD)
	refresh()


func _on_cloud_merge() -> void:
	var r := CloudSaveManager.resolve_conflict("smart_merge")
	if bool(r.get("ok", false)):
		AudioManager.play_sfx("level_up", true)
		GameEvents.emit_toast("Smart-Merged local & cloud progress safely!", UiFactory.COL_EMERALD)
	else:
		AudioManager.play_sfx("ui_error", true)
		GameEvents.emit_toast(str(r.get("reason", "Cloud merge failed.")), UiFactory.COL_CRIMSON)
	refresh()


func _on_cloud_restore() -> void:
	var r := CloudSaveManager.resolve_conflict("use_cloud")
	if bool(r.get("ok", false)):
		AudioManager.play_sfx("ui_confirm", true)
		GameEvents.emit_toast("Restored save from Cloud Vault (local rollback saved)!", UiFactory.COL_CYAN)
	else:
		AudioManager.play_sfx("ui_error", true)
		GameEvents.emit_toast(str(r.get("reason", "No cloud save available.")), UiFactory.COL_CRIMSON)
	refresh()


func _on_trim_memory() -> void:
	MemoryManager.trim_caches(true)
	AudioManager.play_sfx("ui_tap", true)
	GameEvents.emit_toast("Trimmed transient texture & audio caches!", UiFactory.COL_EMERALD)
	refresh()


func _on_export_diagnostics() -> void:
	var path := CrashHandler.write_diagnostic_report("manual_export", "User-triggered mobile diagnostics snapshot.")
	AudioManager.play_sfx("ui_confirm", true)
	GameEvents.emit_toast("Diagnostics saved: %s" % path.get_file(), UiFactory.COL_CYAN)
	refresh()


func _on_export_code() -> void:
	var code := SaveManager.export_save_code(GameState.to_save_dict())
	transfer_edit.text = code
	DisplayServer.clipboard_set(code)
	AudioManager.play_sfx("ui_confirm", true)
	GameEvents.emit_toast("Transfer code copied to clipboard!", UiFactory.COL_CYAN)


func _on_import_code() -> void:
	var payload := SaveManager.import_save_code(transfer_edit.text)
	if payload.is_empty():
		AudioManager.play_sfx("ui_error", true)
		GameEvents.emit_toast("Invalid or tampered transfer code!", UiFactory.COL_CRIMSON)
		return
	GameState.apply_save_dict(payload)
	GameState.save_now()
	AudioManager.play_sfx("level_up", true)
	GameEvents.emit_toast("Save imported cleanly! Welcome back, %s." % GameState.commander_name, UiFactory.COL_EMERALD)
	refresh()


func _on_reset_save() -> void:
	if not _reset_armed:
		_reset_armed = true
		AudioManager.play_sfx("ui_error", true)
		refresh()
		return
	_reset_armed = false
	SaveManager.delete_save()
	GameState.initialize_new_game("Commander", true)
	AudioManager.play_sfx("ui_confirm", true)
	GameEvents.emit_toast("Save reset! Starting fresh Dawnbreaker campaign.", UiFactory.COL_GOLD)
	request_close()
	SceneRouter.navigate_to("home", {}, true)
