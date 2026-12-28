class_name RelicData
extends Resource
## Static blueprint for an equippable Astral Relic (Weapon, Armor, or Charm).

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var slot: int = RpgTypes.RelicSlot.WEAPON
@export var rarity: int = RpgTypes.RelicRarity.RARE
@export var icon_path: String = ""

@export_group("Base Bonuses (+0)")
@export var bonus_hp: int = 0
@export var bonus_atk: int = 0
@export var bonus_def: int = 0
@export var bonus_spd: int = 0
@export var bonus_crit_rate: float = 0.0
@export var bonus_crit_dmg: float = 0.0

@export_group("Per Enhancement Level (+1 to +10)")
@export var hp_per_level: int = 0
@export var atk_per_level: int = 0
@export var def_per_level: int = 0
@export var spd_per_level: int = 0
@export var crit_rate_per_level: float = 0.0
@export var crit_dmg_per_level: float = 0.0


func compute_bonuses(enhance_level: int) -> Dictionary:
	var lvl: int = clampi(enhance_level, 0, 10)
	return {
		"hp": bonus_hp + hp_per_level * lvl,
		"atk": bonus_atk + atk_per_level * lvl,
		"def": bonus_def + def_per_level * lvl,
		"spd": bonus_spd + spd_per_level * lvl,
		"crit_rate": bonus_crit_rate + crit_rate_per_level * float(lvl),
		"crit_dmg": bonus_crit_dmg + crit_dmg_per_level * float(lvl),
	}


func get_enhance_cost(current_level: int) -> Dictionary:
	var next_lvl: int = current_level + 1
	var rarity_mult: float = 1.0 + float(rarity - 1) * 0.45
	return {
		"gold": int(round(320.0 * float(next_lvl) * rarity_mult)),
		"relic_dust": int(round(3.0 * float(next_lvl) * (1.0 + float(rarity - 1) * 0.3))),
	}
