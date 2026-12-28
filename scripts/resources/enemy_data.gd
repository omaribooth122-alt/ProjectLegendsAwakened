class_name EnemyData
extends Resource
## Static blueprint for an enemy unit or chapter boss.

@export var id: String = ""
@export var display_name: String = ""
@export var title: String = ""
@export var element: int = RpgTypes.Element.UMBRA
@export var is_boss: bool = false
@export var portrait_path: String = ""
@export var tint_color: Color = Color(0.85, 0.35, 0.55)
@export var ai_profile: String = "aggressive" # aggressive, tactician, support, boss_enrage

@export_group("Base Combat Stats")
@export var base_hp: int = 800
@export var base_atk: int = 110
@export var base_def: int = 60
@export var base_spd: int = 96
@export var base_crit_rate: float = 0.08
@export var base_crit_dmg: float = 1.40

@export_group("Skills")
@export var basic_skill_id: String = ""
@export var active_skill_id: String = ""
@export var ultimate_skill_id: String = ""
@export var enrage_hp_threshold: float = 0.50
@export var enrage_atk_bonus: float = 0.25


func compute_scaled_stats(level: int, difficulty_mult: float = 1.0) -> Dictionary:
	var lvl: int = maxi(1, level)
	var scale: float = (1.0 + float(lvl - 1) * 0.14) * difficulty_mult
	return {
		"hp": int(round(float(base_hp) * scale)),
		"atk": int(round(float(base_atk) * scale)),
		"def": int(round(float(base_def) * (1.0 + float(lvl - 1) * 0.10) * difficulty_mult)),
		"spd": int(round(float(base_spd) + float(lvl - 1) * 0.7)),
		"crit_rate": base_crit_rate,
		"crit_dmg": base_crit_dmg,
	}
