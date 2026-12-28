class_name BannerData
extends Resource
## Configurable, transparent Astral Resonance Recruitment Banner.
## Uses strictly gameplay-earned Astral Gems or Resonance Tickets — zero paid gambling mechanics.

@export var id: String = ""
@export var display_name: String = ""
@export var subtitle: String = ""
@export_multiline var description: String = ""
@export var backdrop_path: String = "res://assets/art/backgrounds/bg_sky_citadel.png"
@export var accent_color: Color = Color(0.98, 0.78, 0.26)
@export var allows_tickets: bool = true

@export_group("Gameplay-Earned Recruitment Costs")
@export var single_cost_gems: int = 160
@export var multi_cost_gems: int = 1600
@export var single_cost_tickets: int = 1
@export var multi_cost_tickets: int = 10

@export_group("Configurable Base Probabilities (Must sum <= 1.0)")
@export var ssr_rate: float = 0.06
@export var sr_rate: float = 0.28
@export var r_rate: float = 0.66
@export var featured_ssr_share: float = 0.60
@export var featured_sr_share: float = 0.50

@export_group("Transparent Pity Protection")
@export var soft_pity_start: int = 7
@export var soft_pity_step: float = 0.14
@export var hard_pity_pulls: int = 10
@export var sr_pity_pulls: int = 5
@export var enable_featured_guarantee: bool = true

@export_group("Character Pools")
@export var featured_ssr_ids: PackedStringArray = PackedStringArray()
@export var featured_sr_ids: PackedStringArray = PackedStringArray()
@export var pool_ssr_ids: PackedStringArray = PackedStringArray()
@export var pool_sr_ids: PackedStringArray = PackedStringArray()
@export var pool_r_ids: PackedStringArray = PackedStringArray()


func validate_probabilities() -> PackedStringArray:
	var errs: PackedStringArray = PackedStringArray()
	if ssr_rate < 0.0 or sr_rate < 0.0 or r_rate < 0.0:
		errs.append("Banner '%s' has negative probability rate." % id)
	var total := ssr_rate + sr_rate + r_rate
	if absf(total - 1.0) > 0.001:
		errs.append("Banner '%s' base probabilities sum to %.4f instead of 1.0." % [id, total])
	if hard_pity_pulls < 1:
		errs.append("Banner '%s' hard_pity_pulls must be >= 1." % id)
	if soft_pity_start < 1 or soft_pity_start > hard_pity_pulls:
		errs.append("Banner '%s' soft_pity_start out of bounds." % id)
	if sr_pity_pulls < 1:
		errs.append("Banner '%s' sr_pity_pulls must be >= 1." % id)
	if pool_ssr_ids.is_empty() or pool_sr_ids.is_empty() or pool_r_ids.is_empty():
		errs.append("Banner '%s' must have non-empty SSR, SR, and R pools." % id)
	return errs
