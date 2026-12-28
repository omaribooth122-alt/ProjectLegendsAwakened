class_name LoadingOverlay
extends Control
## Branded mobile loading screen with animated emblem ring, threaded load progress bar,
## destination label, and rotating original Aethelgard tactical & lore tips.

const TIPS: PackedStringArray = [
	"Match 4 orbs in a line to forge a Line Core that blasts an entire row or column!",
	"Form an L- or T-shaped match to forge a Nova Core that detonates a 3×3 burst!",
	"Match 5 in a line for a Meridian Prism—swap it with any color to clear every matching orb!",
	"Swapping two Meridian Prisms triggers a Dual-Prism Supernova that purifies ALL Rift Hazards!",
	"A Vanguard's first Awakening Ultimate triggers Meridian Ascension Form (+20% ATK, +15% CRIT permanently)!",
	"Match Aether (pink) orbs to heal your entire squad and charge the Team Link Gauge!",
	"Pyro beats Verdant, Verdant beats Azure, Azure beats Pyro (1.30× DMG). Solar & Umbra deal 1.25× mutually!",
	"Clearing Story Chapter Bosses unlocks 9 original Vanguards directly into your Dawnbreaker roster!",
	"Every Story Chapter has 3 Star Milestone Chests (4★, 8★, 12★) packed with Gems and Awakening Essences!",
	"Achieve 3★ on any Story mission or Boss Challenge to unlock instant Quick-Sweep farming!",
	"Enable Colorblind Orb Symbols and Daltonization filters anytime inside Settings → Accessibility!",
	"Turn on Battery Saver Mode in Settings to cap 30 FPS and halve 3D VFX buffer load on long sessions!",
]

var _spin_angle: float = 0.0

@onready var emblem_rect: TextureRect = %EmblemRect
@onready var title_label: Label = %LoadTitleLabel
@onready var progress_bar: ProgressBar = %LoadProgressBar
@onready var pct_label: Label = %LoadPctLabel
@onready var tip_label: Label = %LoadTipLabel


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	if ResourceLoader.exists("res://assets/art/app_icons/icon.png"):
		emblem_rect.texture = ResourceLoader.load("res://assets/art/app_icons/icon.png") as Texture2D


func show_loading(destination_label: String = "ENTERING AETHELGARD...") -> void:
	title_label.text = destination_label.to_upper()
	tip_label.text = "TIP: " + TIPS[randi() % TIPS.size()]
	set_progress(0.08)
	visible = true
	modulate.a = 1.0


func set_progress(ratio: float) -> void:
	var c := clampf(ratio, 0.0, 1.0)
	if progress_bar != null:
		progress_bar.value = c * 100.0
	if pct_label != null:
		pct_label.text = "%d%%" % int(round(c * 100.0))


func hide_loading(instant: bool = false) -> void:
	if instant or not is_inside_tree() or PlatformManager.is_reduced_motion():
		visible = false
		modulate.a = 0.0
		return
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.16)
	tw.tween_callback(func() -> void:
		visible = false
		modulate.a = 1.0
	)


func _process(delta: float) -> void:
	if not visible or emblem_rect == null or PlatformManager.is_reduced_motion():
		return
	_spin_angle += delta * 2.2
	emblem_rect.scale = Vector2.ONE * (1.0 + sin(_spin_angle) * 0.04)
	emblem_rect.pivot_offset = emblem_rect.size * 0.5
