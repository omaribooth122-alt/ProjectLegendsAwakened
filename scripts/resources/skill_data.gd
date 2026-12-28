class_name SkillData
extends Resource
## Defines a playable or enemy combat skill (Basic, Active Resonance, or Awakening Ultimate).

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var kind: int = RpgTypes.SkillKind.BASIC
@export var element: int = RpgTypes.Element.SOLAR
@export var target_scope: int = RpgTypes.TargetScope.SINGLE_ENEMY
@export var power_multiplier: float = 1.0
@export var level_scaling_bonus: float = 0.08
@export var hit_count: int = 1
@export var cooldown_turns: int = 0
@export var energy_cost: int = 0
@export var energy_gain: int = 20
@export var heal_multiplier: float = 0.0
@export var shield_multiplier: float = 0.0
@export var life_steal_ratio: float = 0.0
@export var bonus_crit_chance: float = 0.0
@export var cleanse_debuffs: bool = false
@export var ally_energy_grant: int = 0
@export var status_effect: int = RpgTypes.StatusEffectType.NONE
@export var status_chance: float = 1.0
@export var status_duration: int = 2
@export var status_potency: float = 0.25
@export var vfx_color: Color = Color(1.0, 0.82, 0.35)
@export var cut_in_quote: String = ""


func get_scaled_power(skill_level: int) -> float:
	var lvl: int = maxi(1, skill_level)
	return power_multiplier + (lvl - 1) * level_scaling_bonus


func get_scaled_heal(skill_level: int) -> float:
	if heal_multiplier <= 0.0:
		return 0.0
	var lvl: int = maxi(1, skill_level)
	return heal_multiplier + (lvl - 1) * (level_scaling_bonus * 0.85)


func get_scaled_shield(skill_level: int) -> float:
	if shield_multiplier <= 0.0:
		return 0.0
	var lvl: int = maxi(1, skill_level)
	return shield_multiplier + (lvl - 1) * (level_scaling_bonus * 0.8)
