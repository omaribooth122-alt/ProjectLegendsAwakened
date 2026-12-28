class_name CinematicStage3D
extends SubViewportContainer
## Mobile-optimized 3D VFX Stage integrated seamlessly over 2D anime gameplay & character artwork.
## Features:
## - Real 3D Camera with dolly, zoom, Dutch-tilt, and trauma camera shake
## - Dynamic 3D Lighting (DirectionalLight3D + AuraOmniLight + ImpactFlashLight) + HDR Glow
## - 3D-lit 2D Character Artwork Projector (Sprite3D shaded by live 3D elemental lighting!)
## - Procedural 3D Swirling Energy Pillar & Dual Rotating Meridian Rings (energy_vortex_3d.gdshader)
## - 6 Articulated 3D Procedural Lightning Arcs (lightning_bolt_3d.gdshader)
## - 3 GPU-accelerated GPUParticles3D Emitters (Ambient Motes, Aura Spiral, Radial Impact Burst)
## - Scalable Mobile Hardware Quality Tiers (LOW / MEDIUM / HIGH)

enum QualityTier {
	LOW = 0,
	MEDIUM = 1,
	HIGH = 2,
}

var current_quality: int = QualityTier.MEDIUM

var _viewport: SubViewport
var _world_env: WorldEnvironment
var _camera: Camera3D
var _dir_light: DirectionalLight3D
var _aura_light: OmniLight3D
var _impact_light: OmniLight3D

var _hero_stage_root: Node3D
var _hero_sprite_3d: Sprite3D
var _energy_pillar: MeshInstance3D
var _ring_outer: MeshInstance3D
var _ring_inner: MeshInstance3D
var _lightning_group: Node3D
var _lightning_bolts: Array[MeshInstance3D] = []

var _ambient_particles: GPUParticles3D
var _aura_particles: GPUParticles3D
var _burst_particles: GPUParticles3D

var _pillar_mat: ShaderMaterial
var _ring_mat: ShaderMaterial
var _lightning_mats: Array[ShaderMaterial] = []

var _camera_base_pos: Vector3 = Vector3(0.0, 0.2, 6.2)
var _camera_base_rot: Vector3 = Vector3.ZERO
var _camera_shake_trauma: float = 0.0
var _cinematic_active: bool = false
var _spin_speed: float = 1.6


func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_3d_scene()
	GameEvents.settings_changed.connect(apply_quality_from_settings)
	apply_quality_from_settings()


func _build_3d_scene() -> void:
	for c in get_children():
		c.queue_free()

	_viewport = SubViewport.new()
	_viewport.transparent_bg = true
	_viewport.own_world_3d = true
	_viewport.handle_input_locally = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)

	var root_3d := Node3D.new()
	root_3d.name = "VfxWorld3D"
	_viewport.add_child(root_3d)

	# Environment & HDR Glow (scaled by mobile quality)
	_world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.50, 0.56, 0.72)
	env.ambient_light_energy = 0.85
	env.glow_enabled = true
	env.glow_intensity = 0.65
	env.glow_strength = 0.95
	env.glow_bloom = 0.14
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	_world_env.environment = env
	root_3d.add_child(_world_env)

	# Dynamic 3D Camera
	_camera = Camera3D.new()
	_camera.position = _camera_base_pos
	_camera.fov = 52.0
	_camera.current = true
	root_3d.add_child(_camera)

	# Dynamic 3D Lights
	_dir_light = DirectionalLight3D.new()
	_dir_light.rotation_degrees = Vector3(-24.0, 20.0, 0.0)
	_dir_light.light_energy = 1.15
	_dir_light.light_color = Color(0.95, 0.97, 1.0)
	root_3d.add_child(_dir_light)

	_aura_light = OmniLight3D.new()
	_aura_light.position = Vector3(-1.45, 0.95, 1.95)
	_aura_light.omni_range = 12.0
	_aura_light.light_energy = 0.0
	_aura_light.light_color = Color(1.0, 0.82, 0.30)
	root_3d.add_child(_aura_light)

	_impact_light = OmniLight3D.new()
	_impact_light.position = Vector3(1.35, 0.85, 2.35)
	_impact_light.omni_range = 14.0
	_impact_light.light_energy = 0.0
	_impact_light.light_color = Color(1.0, 0.96, 0.85)
	root_3d.add_child(_impact_light)

	# Hero 3D Cinematic Focal Rig (hidden during normal idle, animated during Transformations & Ultimates)
	_hero_stage_root = Node3D.new()
	_hero_stage_root.position = Vector3(0.0, 0.55, 0.0)
	_hero_stage_root.visible = false
	root_3d.add_child(_hero_stage_root)

	# 2D Anime Character Card integrated into 3D space with real 3D dynamic lighting!
	_hero_sprite_3d = Sprite3D.new()
	_hero_sprite_3d.pixel_size = 0.0023
	_hero_sprite_3d.shaded = true # Receives live OmniLight3D + DirectionalLight3D elemental rim light!
	_hero_sprite_3d.double_sided = true
	_hero_sprite_3d.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	_hero_sprite_3d.position = Vector3(0.0, 0.05, 0.35)
	_hero_stage_root.add_child(_hero_sprite_3d)

	# Swirling 3D Energy Pillar Cylinder (open caps)
	var vortex_shader := ResourceLoader.load("res://assets/shaders/energy_vortex_3d.gdshader") as Shader
	_pillar_mat = ShaderMaterial.new()
	_pillar_mat.shader = vortex_shader
	_pillar_mat.set_shader_parameter("intensity", 1.8)
	_pillar_mat.set_shader_parameter("opacity", 0.85)

	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.75
	cyl.bottom_radius = 1.45
	cyl.height = 6.2
	cyl.radial_segments = 24
	cyl.rings = 4
	cyl.cap_top = false
	cyl.cap_bottom = false
	_energy_pillar = MeshInstance3D.new()
	_energy_pillar.mesh = cyl
	_energy_pillar.material_override = _pillar_mat
	_hero_stage_root.add_child(_energy_pillar)

	# Dual Rotating 3D Meridian Energy Rings (TorusMesh)
	_ring_mat = ShaderMaterial.new()
	_ring_mat.shader = vortex_shader
	_ring_mat.set_shader_parameter("twist_amount", 6.0)
	_ring_mat.set_shader_parameter("scroll_speed", 3.4)
	_ring_mat.set_shader_parameter("intensity", 2.2)

	var torus_outer := TorusMesh.new()
	torus_outer.inner_radius = 1.85
	torus_outer.outer_radius = 2.12
	torus_outer.rings = 28
	torus_outer.ring_segments = 12
	_ring_outer = MeshInstance3D.new()
	_ring_outer.mesh = torus_outer
	_ring_outer.material_override = _ring_mat
	_ring_outer.rotation_degrees = Vector3(68.0, 0.0, 18.0)
	_hero_stage_root.add_child(_ring_outer)

	var torus_inner := TorusMesh.new()
	torus_inner.inner_radius = 1.28
	torus_inner.outer_radius = 1.48
	torus_inner.rings = 24
	torus_inner.ring_segments = 10
	_ring_inner = MeshInstance3D.new()
	_ring_inner.mesh = torus_inner
	_ring_inner.material_override = _ring_mat
	_ring_inner.rotation_degrees = Vector3(-54.0, 22.0, -24.0)
	_hero_stage_root.add_child(_ring_inner)

	# 6 Procedural 3D Jagged Lightning Arc Ribbons
	_lightning_group = Node3D.new()
	_lightning_group.visible = false
	root_3d.add_child(_lightning_group)

	var bolt_shader := ResourceLoader.load("res://assets/shaders/lightning_bolt_3d.gdshader") as Shader
	var bolt_quad := QuadMesh.new()
	bolt_quad.size = Vector2(0.95, 5.4)
	_lightning_bolts.clear()
	_lightning_mats.clear()
	for i in range(6):
		var b_mat := ShaderMaterial.new()
		b_mat.shader = bolt_shader
		b_mat.set_shader_parameter("bolt_seed", float(i + 1) * 3.7)
		_lightning_mats.append(b_mat)

		var bolt := MeshInstance3D.new()
		bolt.mesh = bolt_quad
		bolt.material_override = b_mat
		var ang := float(i) * (TAU / 6.0)
		bolt.position = Vector3(cos(ang) * 1.45, 0.25, sin(ang) * 0.95)
		bolt.rotation = Vector3(0.0, -ang * 0.35, (float(i) - 2.5) * 0.24)
		_lightning_group.add_child(bolt)
		_lightning_bolts.append(bolt)

	# 3 GPU Particle Systems (lightweight unshaded emissive crystal shards & sparks)
	_ambient_particles = _create_gpu_particles(24, 3.6, Vector3(0.0, -2.5, -0.8), false, Color(0.55, 0.80, 1.0), 0.7, 1.6, 2.8)
	_ambient_particles.emitting = true
	root_3d.add_child(_ambient_particles)

	_aura_particles = _create_gpu_particles(68, 1.3, Vector3(0.0, -1.6, 0.2), false, Color(1.0, 0.84, 0.32), 2.8, 5.2, 1.7)
	_aura_particles.emitting = false
	root_3d.add_child(_aura_particles)

	_burst_particles = _create_gpu_particles(72, 0.95, Vector3(0.0, 0.25, 0.5), true, Color(1.0, 0.86, 0.36), 4.5, 9.5, 0.45)
	_burst_particles.explosiveness = 0.92
	_burst_particles.emitting = false
	root_3d.add_child(_burst_particles)


func _create_gpu_particles(amount_n: int, lifetime_s: float, pos: Vector3, one_shot_flag: bool, tint: Color, vel_min: float, vel_max: float, radius: float) -> GPUParticles3D:
	var gp := GPUParticles3D.new()
	gp.amount = amount_n
	gp.lifetime = lifetime_s
	gp.one_shot = one_shot_flag
	gp.position = pos

	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	proc.emission_sphere_radius = radius
	if one_shot_flag:
		proc.direction = Vector3(0.0, 0.0, 1.0)
		proc.spread = 180.0
		proc.gravity = Vector3(0.0, -1.5, 0.0)
	else:
		proc.direction = Vector3(0.0, 1.0, 0.0)
		proc.spread = 28.0
		proc.gravity = Vector3(0.0, 1.4, 0.0)
		proc.orbit_velocity_min = 0.35
		proc.orbit_velocity_max = 0.85
	proc.initial_velocity_min = vel_min
	proc.initial_velocity_max = vel_max
	proc.scale_min = 0.05
	proc.scale_max = 0.13
	proc.color = tint
	gp.process_material = proc

	var shard := SphereMesh.new()
	shard.radius = 0.24
	shard.height = 0.68
	shard.radial_segments = 12
	shard.rings = 6
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(1.0, 1.0, 1.0, 0.95)
	shard.material = m
	gp.draw_pass_1 = shard
	return gp


# ==================== SCALABLE MOBILE HARDWARE QUALITY ====================

func apply_quality_from_settings() -> void:
	if bool(GameState.settings.get("battery_saver", false)):
		apply_quality_tier(QualityTier.LOW)
		return
	var q_str := str(GameState.settings.get("graphics_quality", "medium")).to_lower()
	match q_str:
		"low":
			apply_quality_tier(QualityTier.LOW)
		"high":
			apply_quality_tier(QualityTier.HIGH)
		_:
			apply_quality_tier(QualityTier.MEDIUM)


func apply_quality_tier(tier: int) -> void:
	current_quality = clampi(tier, QualityTier.LOW, QualityTier.HIGH)
	if _viewport == null:
		return
	match current_quality:
		QualityTier.LOW:
			stretch_shrink = 2 # Half-res SubViewport for battery & older mobile GPUs
			_viewport.msaa_3d = Viewport.MSAA_DISABLED
			_world_env.environment.glow_enabled = false
			_ambient_particles.amount_ratio = 0.35
			_aura_particles.amount_ratio = 0.40
			_burst_particles.amount_ratio = 0.45
			_aura_light.visible = false
			_impact_light.visible = false
		QualityTier.MEDIUM:
			stretch_shrink = 1
			_viewport.msaa_3d = Viewport.MSAA_DISABLED
			_world_env.environment.glow_enabled = true
			_world_env.environment.glow_intensity = 0.72
			_ambient_particles.amount_ratio = 0.70
			_aura_particles.amount_ratio = 0.75
			_burst_particles.amount_ratio = 0.75
			_aura_light.visible = true
			_impact_light.visible = true
		QualityTier.HIGH:
			stretch_shrink = 1
			_viewport.msaa_3d = Viewport.MSAA_2X
			_world_env.environment.glow_enabled = true
			_world_env.environment.glow_intensity = 0.78
			_ambient_particles.amount_ratio = 1.0
			_aura_particles.amount_ratio = 1.0
			_burst_particles.amount_ratio = 1.0
			_aura_light.visible = true
			_impact_light.visible = true


# ==================== LIVE 3D FX TRIGGERS ====================

func set_element_palette(col: Color) -> void:
	var bright := col.lightened(0.45)
	if _pillar_mat != null:
		_pillar_mat.set_shader_parameter("primary_color", col)
		_pillar_mat.set_shader_parameter("core_color", bright)
	if _ring_mat != null:
		_ring_mat.set_shader_parameter("primary_color", col)
		_ring_mat.set_shader_parameter("core_color", bright)
	for bm in _lightning_mats:
		bm.set_shader_parameter("bolt_color", col)
	if _aura_light != null:
		_aura_light.light_color = col
	if _impact_light != null:
		_impact_light.light_color = bright
	if _aura_particles != null and _aura_particles.process_material is ParticleProcessMaterial:
		(_aura_particles.process_material as ParticleProcessMaterial).color = col
	if _burst_particles != null and _burst_particles.process_material is ParticleProcessMaterial:
		(_burst_particles.process_material as ParticleProcessMaterial).color = bright


func show_hero_in_3d(texture_path: String, col: Color) -> void:
	set_element_palette(col)
	if not texture_path.is_empty() and ResourceLoader.exists(texture_path):
		_hero_sprite_3d.texture = ResourceLoader.load(texture_path) as Texture2D
	_hero_stage_root.visible = true
	_hero_stage_root.scale = Vector3(0.72, 0.72, 0.72)
	_hero_sprite_3d.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_aura_particles.emitting = true
	_cinematic_active = true
	_spin_speed = 2.6


func hide_hero_3d() -> void:
	_cinematic_active = false
	_hero_stage_root.visible = false
	_lightning_group.visible = false
	_aura_particles.emitting = false
	_aura_light.light_energy = 0.0
	_camera.position = _camera_base_pos
	_camera.rotation = _camera_base_rot
	_camera.fov = 52.0


func trigger_lightning_burst(col: Color, duration: float = 0.45, intensity: float = 1.2) -> void:
	set_element_palette(col)
	_lightning_group.visible = true
	_lightning_group.rotation.y = randf_range(0.0, TAU)
	for bm in _lightning_mats:
		bm.set_shader_parameter("alpha_boost", intensity)
	_impact_light.light_energy = 3.2
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_impact_light, "light_energy", 0.0, duration)
	tw.tween_property(_lightning_group, "rotation:y", _lightning_group.rotation.y + 0.8, duration)
	tw.chain().tween_callback(func() -> void:
		if not _cinematic_active:
			_lightning_group.visible = false
	)


func trigger_3d_impact_burst(col: Color, screen_y_offset: float = 0.25, trauma: float = 0.45) -> void:
	set_element_palette(col)
	_burst_particles.position = Vector3(0.0, screen_y_offset, 0.6)
	_burst_particles.restart()
	_burst_particles.emitting = true
	_impact_light.light_energy = 2.8
	add_camera_trauma(trauma)
	var tw := create_tween()
	tw.tween_property(_impact_light, "light_energy", 0.0, 0.32)


func add_camera_trauma(amount: float) -> void:
	if not bool(GameState.settings.get("screen_shake_enabled", true)) or PlatformManager.is_reduced_motion():
		return
	_camera_shake_trauma = clampf(_camera_shake_trauma + amount, 0.0, 1.0)


func animate_camera_dolly(target_pos: Vector3, target_fov: float, target_tilt_deg: float, duration: float) -> Tween:
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_camera, "position", target_pos, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_camera, "fov", target_fov, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_camera, "rotation_degrees:z", target_tilt_deg, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return tw


func get_hero_stage_root() -> Node3D:
	return _hero_stage_root


func get_hero_sprite_3d() -> Sprite3D:
	return _hero_sprite_3d


func get_aura_light() -> OmniLight3D:
	return _aura_light


func get_lightning_group() -> Node3D:
	return _lightning_group


func _process(delta: float) -> void:
	if _cinematic_active:
		_ring_outer.rotate_y(delta * _spin_speed)
		_ring_outer.rotate_x(delta * _spin_speed * 0.45)
		_ring_inner.rotate_y(-delta * _spin_speed * 1.35)
		_ring_inner.rotate_z(delta * _spin_speed * 0.65)
		_energy_pillar.rotate_y(delta * _spin_speed * 0.8)
		if _lightning_group.visible:
			_lightning_group.rotate_y(delta * 1.4)

	if _camera_shake_trauma > 0.001:
		_camera_shake_trauma = maxf(0.0, _camera_shake_trauma - delta * 2.4)
		var shake := _camera_shake_trauma * _camera_shake_trauma
		_camera.h_offset = randf_range(-0.28, 0.28) * shake
		_camera.v_offset = randf_range(-0.28, 0.28) * shake
	else:
		_camera.h_offset = 0.0
		_camera.v_offset = 0.0
