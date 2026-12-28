class_name CinematicDirector
extends Control
## Orchestrates real-time hybrid 3D + 2D anime cinematics:
## - Original 3-Stage Meridian Ascension Transformation Sequence (3D-lit 2D card + camera dolly + lightning + burst)
## - Kinetic Diagonal Anime Cut-Ins & Ultimate Attacks
## - Synchronized 3-Vanguard Team Link Meridian Overdrive Sequence
## - Boss Phase Rift Lightning Storms & Real-Time Orb/Crit Screen Impacts

var is_playing: bool = false
var _shock_mat: ShaderMaterial = null
var _backdrop_ref: LayeredBackdrop = null
var _banner_tween: Tween = null

@onready var cinematic_dim: ColorRect = %CinematicDim
@onready var stage_3d: CinematicStage3D = %Stage3D
@onready var fx_overlay: ColorRect = %FxOverlay
@onready var cutin_strip: PanelContainer = %CutInStrip
@onready var cutin_portraits: HBoxContainer = %CutInPortraits
@onready var cutin_title: Label = %CutInTitle
@onready var cutin_subtitle: Label = %CutInSubtitle
@onready var cutin_quote: Label = %CutInQuote


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	cutin_strip.visible = false
	if ResourceLoader.exists("res://assets/shaders/shockwave_2d.gdshader"):
		_shock_mat = ShaderMaterial.new()
		_shock_mat.shader = ResourceLoader.load("res://assets/shaders/shockwave_2d.gdshader") as Shader
		_shock_mat.set_shader_parameter("fx_color", Color(1.0, 0.85, 0.35))
		_shock_mat.set_shader_parameter("shock_progress", 0.0)
		_shock_mat.set_shader_parameter("shock_strength", 0.0)
		_shock_mat.set_shader_parameter("speedlines_alpha", 0.0)
		_shock_mat.set_shader_parameter("flash_alpha", 0.0)
		fx_overlay.material = _shock_mat


func bind_backdrop(backdrop: LayeredBackdrop) -> void:
	_backdrop_ref = backdrop


func apply_quality_tier(tier: int) -> void:
	if stage_3d != null:
		stage_3d.apply_quality_tier(tier)


# ==================== NON-BLOCKING REAL-TIME SCREEN IMPACTS ====================

func play_screen_impact(col: Color, intensity: float = 0.75, center_y_norm: float = 0.45, with_lightning: bool = false) -> void:
	var y_3d := lerpf(1.6, -1.6, clampf(center_y_norm, 0.0, 1.0))
	stage_3d.trigger_3d_impact_burst(col, y_3d, intensity * 0.65)
	if with_lightning and not PlatformManager.is_reduced_motion():
		stage_3d.trigger_lightning_burst(col, 0.34, intensity * 1.2)
	PlatformManager.trigger_haptic("impact" if intensity >= 0.65 else "tap")
	_trigger_2d_shockwave(col, Vector2(0.5, center_y_norm), intensity, 0.42, intensity > 0.75 and not PlatformManager.is_reduced_motion())


func _trigger_2d_shockwave(col: Color, center: Vector2, strength: float, duration: float, include_flash: bool = false) -> void:
	if _shock_mat == null:
		return
	_shock_mat.set_shader_parameter("fx_color", col)
	_shock_mat.set_shader_parameter("shock_center", center)
	_shock_mat.set_shader_parameter("shock_strength", clampf(strength, 0.0, 1.0))
	_shock_mat.set_shader_parameter("shock_progress", 0.0)
	if include_flash:
		_shock_mat.set_shader_parameter("flash_alpha", minf(0.55, strength * 0.55))

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_method(func(v: float) -> void:
		if _shock_mat != null:
			_shock_mat.set_shader_parameter("shock_progress", v)
	, 0.0, 1.15, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void:
		if _shock_mat != null:
			_shock_mat.set_shader_parameter("shock_strength", v)
	, clampf(strength, 0.0, 1.0), 0.0, duration)
	if include_flash:
		tw.tween_method(func(v: float) -> void:
			if _shock_mat != null:
				_shock_mat.set_shader_parameter("flash_alpha", v)
		, minf(0.55, strength * 0.55), 0.0, duration * 0.45)


func _set_speedlines(col: Color, alpha: float, duration: float = 0.2) -> void:
	if _shock_mat == null:
		return
	var eff_alpha := 0.0 if PlatformManager.is_reduced_motion() else clampf(alpha, 0.0, 1.0)
	_shock_mat.set_shader_parameter("fx_color", col)
	var cur_v: Variant = _shock_mat.get_shader_parameter("speedlines_alpha")
	var cur: float = float(cur_v) if cur_v != null else 0.0
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void:
		if _shock_mat != null:
			_shock_mat.set_shader_parameter("speedlines_alpha", v)
	, cur, eff_alpha, duration)


func _set_stage_dim(active: bool, duration: float = 0.2) -> void:
	if cinematic_dim == null:
		return
	var target_a := 0.68 if active else 0.0
	var tw := create_tween()
	tw.tween_property(cinematic_dim, "color:a", target_a, duration)


# ==================== 1. ORIGINAL MERIDIAN ASCENSION TRANSFORMATION ====================

func play_transformation_sequence(hero_data: HeroData, bonus_subtitle: String = "+20% ATK • +15% CRIT • PERMANENT MERIDIAN AURA", speed_scale: float = 1.0) -> void:
	if hero_data == null or not is_inside_tree():
		return
	is_playing = true
	var col := RpgTypes.element_color(hero_data.element)
	var sp := maxf(0.5, speed_scale)

	_set_stage_dim(true, 0.18 / sp)
	if _backdrop_ref != null:
		_backdrop_ref.set_cinematic_dim(true, 0.18 / sp)
		_backdrop_ref.shift_atmosphere(col, 0.55, 0.30 / sp)

	# Stage 1: Ignition — 3D-lit high-res 2D character card rises into 3D vortex + camera dollies in
	stage_3d.show_hero_in_3d(hero_data.get_best_card_art(), col)
	var hero_root := stage_3d.get_hero_stage_root()
	var sprite_3d := stage_3d.get_hero_sprite_3d()
	var aura_light := stage_3d.get_aura_light()
	_set_speedlines(col, 0.58, 0.22 / sp)

	var tw1 := create_tween()
	tw1.set_parallel(true)
	tw1.tween_property(hero_root, "scale", Vector3(1.0, 1.0, 1.0), 0.38 / sp).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw1.tween_property(sprite_3d, "modulate:a", 1.0, 0.28 / sp)
	tw1.tween_property(aura_light, "light_energy", 2.4, 0.38 / sp)
	stage_3d.animate_camera_dolly(Vector3(0.0, 0.30, 4.95), 48.0, -4.0, 0.42 / sp)
	await tw1.finished
	if not is_inside_tree():
		return

	# Stage 2: Lightning Surge & Seal Shatter
	if not PlatformManager.is_reduced_motion():
		stage_3d.trigger_lightning_burst(col, 0.52 / sp, 1.65)
	stage_3d.add_camera_trauma(0.55)
	PlatformManager.trigger_haptic("ultimate")
	AudioManager.set_music_ducked(true)
	AudioManager.play_sfx("ultimate")
	await get_tree().create_timer(0.36 / sp).timeout
	if not is_inside_tree():
		return

	# Stage 3: Ascension Climax — Impact Flash + Radial Shockwave + 3D Particle Supernova + Cut-In Banner
	stage_3d.trigger_3d_impact_burst(col, 0.45, 0.85)
	_trigger_2d_shockwave(col, Vector2(0.5, 0.40), 1.0, 0.55 / sp, true)
	stage_3d.animate_camera_dolly(Vector3(0.0, 0.25, 4.55), 50.0, 2.2, 0.26 / sp)

	_show_kinetic_banner(
		[hero_data.portrait_path],
		"✦ MERIDIAN ASCENSION: %s ✦" % hero_data.display_name.to_upper(),
		bonus_subtitle,
		"\"%s\"" % (hero_data.recruitment_quote if not hero_data.recruitment_quote.is_empty() else "Awaken beyond the stars!"),
		col,
		0.72 / sp
	)
	await get_tree().create_timer(0.88 / sp).timeout
	if not is_inside_tree():
		return

	_finish_cinematic_cleanup(sp)


# ==================== 2. ANIMATED ULTIMATE ATTACK SEQUENCE ====================

func play_ultimate_sequence(actor: BattleUnit, skill: SkillData, speed_scale: float = 1.0) -> void:
	if actor == null or skill == null or not is_inside_tree():
		return
	if not bool(GameState.settings.get("cut_in_enabled", true)):
		play_screen_impact(RpgTypes.element_color(skill.element), 0.9, 0.32, true)
		return

	is_playing = true
	var col := RpgTypes.element_color(skill.element)
	var sp := maxf(0.5, speed_scale)
	var bp := DataRegistry.get_hero(actor.source_id)
	var art_path := bp.get_best_card_art() if bp != null else actor.portrait_path

	_set_stage_dim(true, 0.14 / sp)
	if _backdrop_ref != null:
		_backdrop_ref.set_cinematic_dim(true, 0.14 / sp)
		_backdrop_ref.shift_atmosphere(col, 0.48, 0.24 / sp)

	# 3D Character Projector + Sweeping Camera Punch + Lightning
	stage_3d.show_hero_in_3d(art_path, col)
	var hero_root := stage_3d.get_hero_stage_root()
	var sprite_3d := stage_3d.get_hero_sprite_3d()
	var aura_light := stage_3d.get_aura_light()
	_set_speedlines(col, 0.72, 0.16 / sp)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(hero_root, "scale", Vector3(1.02, 1.02, 1.02), 0.26 / sp).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(sprite_3d, "modulate:a", 1.0, 0.18 / sp)
	tw.tween_property(aura_light, "light_energy", 2.6, 0.26 / sp)
	stage_3d.animate_camera_dolly(Vector3(0.0, 0.25, 4.75), 48.0, 3.5 if actor.is_player else -3.5, 0.30 / sp)
	stage_3d.trigger_lightning_burst(col, 0.45 / sp, 1.45)

	_show_kinetic_banner(
		[actor.portrait_path],
		"✦ AWAKENING: %s" % skill.display_name.to_upper(),
		"%s  •  %s ELEMENT" % [actor.display_name, RpgTypes.element_name(skill.element).to_upper()],
		"\"%s\"" % (skill.cut_in_quote if not skill.cut_in_quote.is_empty() else "Witness the Meridian!"),
		col,
		0.65 / sp
	)

	await get_tree().create_timer(0.56 / sp).timeout
	if not is_inside_tree():
		return

	# Impact Detonation Frame
	stage_3d.trigger_3d_impact_burst(col, 0.85 if actor.is_player else -0.45, 0.90)
	_trigger_2d_shockwave(col, Vector2(0.5, 0.24 if actor.is_player else 0.44), 1.0, 0.46 / sp, true)
	await get_tree().create_timer(0.28 / sp).timeout
	if not is_inside_tree():
		return

	_finish_cinematic_cleanup(sp)


# ==================== 3. 3-VANGUARD TEAM LINK MERIDIAN OVERDRIVE ====================

func play_team_overdrive_sequence(squad: Array[BattleUnit], speed_scale: float = 1.0) -> void:
	if squad.is_empty() or not is_inside_tree():
		return
	is_playing = true
	var sp := maxf(0.5, speed_scale)
	var gold := UiFactory.COL_GOLD
	var lead := squad[0]
	var bp := DataRegistry.get_hero(lead.source_id)
	var art_path := bp.get_best_card_art() if bp != null else lead.portrait_path

	_set_stage_dim(true, 0.14 / sp)
	if _backdrop_ref != null:
		_backdrop_ref.set_cinematic_dim(true, 0.14 / sp)
		_backdrop_ref.shift_atmosphere(gold, 0.60, 0.24 / sp)

	stage_3d.show_hero_in_3d(art_path, gold)
	stage_3d.get_hero_stage_root().scale = Vector3(0.95, 0.95, 0.95)
	stage_3d.get_hero_sprite_3d().modulate = Color.WHITE
	stage_3d.get_aura_light().light_energy = 2.8
	stage_3d.animate_camera_dolly(Vector3(0.0, 0.28, 4.65), 48.0, -3.2, 0.34 / sp)
	stage_3d.trigger_lightning_burst(gold, 0.65 / sp, 1.8)
	_set_speedlines(gold, 0.92, 0.16 / sp)

	var ports: Array[String] = []
	for u in squad:
		ports.append(u.portrait_path)

	_show_kinetic_banner(
		ports,
		"✦ TEAM LINK: MERIDIAN OVERDRIVE ✦",
		"ALL VANGUARDS ATK+ • +25 ENERGY • ALL RIFT HAZARDS PURIFIED",
		"\"Three legends resonate as one—shatter the Eclipse!\"",
		gold,
		0.78 / sp
	)

	await get_tree().create_timer(0.60 / sp).timeout
	if not is_inside_tree():
		return

	stage_3d.trigger_3d_impact_burst(gold, 0.75, 1.0)
	_trigger_2d_shockwave(gold, Vector2(0.5, 0.26), 1.0, 0.55 / sp, true)
	await get_tree().create_timer(0.34 / sp).timeout
	if not is_inside_tree():
		return

	_finish_cinematic_cleanup(sp)


# ==================== 4. BOSS PHASE RIFT STORM ====================

func play_boss_phase_sequence(boss: BattleUnit, phase_num: int, banner_text: String, speed_scale: float = 1.0) -> void:
	if boss == null or not is_inside_tree():
		return
	is_playing = true
	var sp := maxf(0.5, speed_scale)
	var rift_col := Color(0.90, 0.26, 1.0) if phase_num >= 3 else Color(1.0, 0.42, 0.24)

	if _backdrop_ref != null:
		_backdrop_ref.shift_atmosphere(rift_col, 0.52, 0.35 / sp)

	stage_3d.trigger_lightning_burst(rift_col, 0.65 / sp, 1.75)
	stage_3d.trigger_3d_impact_burst(rift_col, 0.65, 0.85)
	_trigger_2d_shockwave(rift_col, Vector2(0.5, 0.25), 0.95, 0.52 / sp, true)
	_set_speedlines(rift_col, 0.72, 0.14 / sp)

	_show_kinetic_banner(
		[boss.portrait_path],
		banner_text,
		"BOSS POWER SURGES • CORRUPTED RIFT ORBS DEPLOYED!",
		"\"The Meridian fractures beneath my dominion!\"",
		rift_col,
		0.68 / sp
	)

	await get_tree().create_timer(0.74 / sp).timeout
	if not is_inside_tree():
		return

	_set_speedlines(rift_col, 0.0, 0.22 / sp)
	cutin_strip.visible = false
	is_playing = false


# ==================== KINETIC 2D ANIME CUT-IN BANNER ====================

func _show_kinetic_banner(portrait_paths: Array, title_txt: String, sub_txt: String, quote_txt: String, accent: Color, hold_sec: float) -> void:
	cutin_strip.add_theme_stylebox_override("panel", UiFactory.make_panel_style(Color(0.04, 0.06, 0.14, 0.95), accent, 4, 18, 18, 14))
	cutin_title.text = title_txt
	cutin_title.add_theme_color_override("font_color", accent)
	cutin_subtitle.text = sub_txt
	cutin_quote.text = quote_txt

	for c in cutin_portraits.get_children():
		c.queue_free()
	var sz := Vector2(124, 124) if portrait_paths.size() >= 3 else Vector2(158, 158)
	for p in portrait_paths:
		cutin_portraits.add_child(UiFactory.make_portrait_frame(str(p), accent, sz, true))

	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	cutin_strip.visible = true
	cutin_strip.modulate.a = 0.0
	cutin_strip.offset_left = -132.0
	cutin_strip.offset_right = -188.0
	_banner_tween = create_tween()
	_banner_tween.set_parallel(true)
	_banner_tween.tween_property(cutin_strip, "offset_left", 28.0, 0.18).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_banner_tween.tween_property(cutin_strip, "offset_right", -28.0, 0.18).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_banner_tween.tween_property(cutin_strip, "modulate:a", 1.0, 0.14)
	_banner_tween.chain().tween_interval(hold_sec)
	_banner_tween.chain().tween_property(cutin_strip, "modulate:a", 0.0, 0.16)
	_banner_tween.tween_callback(func() -> void: cutin_strip.visible = false)


func _finish_cinematic_cleanup(sp: float) -> void:
	AudioManager.set_music_ducked(false)
	_set_speedlines(Color.WHITE, 0.0, 0.20 / sp)
	_set_stage_dim(false, 0.20 / sp)
	stage_3d.hide_hero_3d()
	cutin_strip.visible = false
	if _backdrop_ref != null:
		_backdrop_ref.set_cinematic_dim(false, 0.20 / sp)
	is_playing = false
