class_name HeroData
extends Resource
## Static blueprint for an original playable Vanguard in PROJECT: LEGENDS AWAKENED.

@export var id: String = ""
@export var display_name: String = ""
@export var title: String = ""
@export var faction: String = "Dawnbreaker Order"
@export_multiline var lore: String = ""
@export var recruitment_quote: String = ""
@export var element: int = RpgTypes.Element.SOLAR
@export var role: int = RpgTypes.HeroRole.STRIKER
@export var rarity: int = RpgTypes.Rarity.SSR
@export var base_stars: int = 3
@export var portrait_path: String = ""
@export var card_art_path: String = ""
@export var accent_color: Color = Color(1.0, 0.82, 0.28)

@export_group("Base Stats (Lv.1)")
@export var base_hp: int = 1100
@export var base_atk: int = 160
@export var base_def: int = 90
@export var base_spd: int = 105
@export var base_crit_rate: float = 0.12
@export var base_crit_dmg: float = 1.55

@export_group("Growth Per Level")
@export var hp_growth: float = 78.0
@export var atk_growth: float = 12.5
@export var def_growth: float = 6.8
@export var spd_growth: float = 0.6

@export_group("Skills")
@export var basic_skill_id: String = ""
@export var active_skill_id: String = ""
@export var ultimate_skill_id: String = ""
@export var passive_name: String = ""
@export_multiline var passive_description: String = ""


func compute_base_stats(level: int, stars: int) -> Dictionary:
	var lvl: int = clampi(level, 1, 60)
	var st: int = clampi(stars, 1, 6)
	var star_mult: float = 1.0 + float(maxi(0, st - base_stars)) * 0.14
	var rarity_mult: float = 1.0 + float(rarity - 1) * 0.05
	var total_mult: float = star_mult * rarity_mult
	var hp: int = int(round((float(base_hp) + float(lvl - 1) * hp_growth) * total_mult))
	var atk: int = int(round((float(base_atk) + float(lvl - 1) * atk_growth) * total_mult))
	var def_val: int = int(round((float(base_def) + float(lvl - 1) * def_growth) * total_mult))
	var spd: int = int(round(float(base_spd) + float(lvl - 1) * spd_growth + float(maxi(0, st - base_stars)) * 2.0))
	var crit_rate: float = clampf(base_crit_rate + float(maxi(0, st - base_stars)) * 0.02, 0.05, 0.95)
	var crit_dmg: float = base_crit_dmg + float(maxi(0, st - base_stars)) * 0.05
	return {
		"hp": hp,
		"atk": atk,
		"def": def_val,
		"spd": spd,
		"crit_rate": crit_rate,
		"crit_dmg": crit_dmg,
	}


func get_best_card_art() -> String:
	if not card_art_path.is_empty() and ResourceLoader.exists(card_art_path):
		return card_art_path
	return portrait_path
