class_name BattleUnit
extends RefCounted
## Live combatant state for both player Vanguards and enemies during tactical encounters.

var uid: String = ""
var source_id: String = ""
var display_name: String = ""
var title: String = ""
var is_player: bool = true
var is_boss: bool = false
var slot_index: int = 0
var element: int = RpgTypes.Element.SOLAR
var portrait_path: String = ""
var accent_color: Color = Color.WHITE
var ai_profile: String = "aggressive"
var level: int = 1
var stars: int = 3
var transcendence_rank: int = 0

var max_hp: int = 1000
var current_hp: int = 1000
var shield_hp: int = 0
var base_atk: int = 120
var base_def: int = 80
var base_spd: int = 100
var crit_rate: float = 0.12
var crit_dmg: float = 1.50

var energy: int = 20
var max_energy: int = 100
var action_gauge: float = 0.0
var active_cooldown: int = 0

var basic_skill: SkillData = null
var active_skill: SkillData = null
var ultimate_skill: SkillData = null
var skill_levels: Array[int] = [1, 1, 1]

var enrage_hp_threshold: float = 0.50
var enrage_atk_bonus: float = 0.25
var is_enraged: bool = false
var is_awakened_form: bool = false # Permanent Meridian Ascension battle transformation (+20% ATK, +15% Crit)
var boss_phase: int = 1 # 1 = Standard, 2 = Resonance Surge (<=65% HP), 3 = Eclipse Overdrive (<=35% HP)
var turn_countdown: int = 2
var max_countdown: int = 2

## Array of Dictionaries: { "type": int, "turns": int, "potency": float }
var statuses: Array[Dictionary] = []


func is_alive() -> bool:
	return current_hp > 0


func get_hp_ratio() -> float:
	return clampf(float(current_hp) / float(maxi(1, max_hp)), 0.0, 1.0)


func has_status(status_type: int) -> bool:
	for st in statuses:
		if int(st["type"]) == status_type and int(st["turns"]) > 0:
			return true
	return false


func get_status_potency(status_type: int) -> float:
	var total := 0.0
	for st in statuses:
		if int(st["type"]) == status_type and int(st["turns"]) > 0:
			total = maxf(total, float(st["potency"]))
	return total


func add_or_refresh_status(status_type: int, turns: int, potency: float) -> void:
	if status_type == RpgTypes.StatusEffectType.NONE or turns <= 0:
		return
	for st in statuses:
		if int(st["type"]) == status_type:
			st["turns"] = maxi(int(st["turns"]), turns)
			st["potency"] = maxf(float(st["potency"]), potency)
			return
	statuses.append({
		"type": status_type,
		"turns": turns,
		"potency": potency,
	})


func cleanse_debuffs() -> int:
	var removed := 0
	var kept: Array[Dictionary] = []
	for st in statuses:
		if RpgTypes.status_is_buff(int(st["type"])):
			kept.append(st)
		else:
			removed += 1
	statuses = kept
	return removed


func tick_status_durations() -> void:
	var kept: Array[Dictionary] = []
	for st in statuses:
		st["turns"] = int(st["turns"]) - 1
		if int(st["turns"]) > 0:
			kept.append(st)
		elif int(st["type"]) == RpgTypes.StatusEffectType.SHIELD:
			shield_hp = 0
	statuses = kept


func get_effective_atk() -> float:
	var mult := 1.0
	if is_enraged:
		mult += enrage_atk_bonus
	if is_awakened_form:
		mult += 0.30 if transcendence_rank >= 3 else 0.20
	if has_status(RpgTypes.StatusEffectType.ATK_UP):
		mult += get_status_potency(RpgTypes.StatusEffectType.ATK_UP)
	if has_status(RpgTypes.StatusEffectType.ATK_DOWN):
		mult -= get_status_potency(RpgTypes.StatusEffectType.ATK_DOWN)
	return maxf(10.0, float(base_atk) * maxf(0.45, mult))


func get_effective_crit_rate(bonus: float = 0.0) -> float:
	var awakened_crit := (0.22 if transcendence_rank >= 3 else 0.15) if is_awakened_form else 0.0
	var base := crit_rate + awakened_crit + bonus
	return clampf(base, 0.0, 0.95)


func get_effective_def() -> float:
	var mult := 1.0
	if has_status(RpgTypes.StatusEffectType.DEF_UP):
		mult += get_status_potency(RpgTypes.StatusEffectType.DEF_UP)
	if has_status(RpgTypes.StatusEffectType.ARMOR_BREAK):
		mult -= get_status_potency(RpgTypes.StatusEffectType.ARMOR_BREAK)
	return maxf(0.0, float(base_def) * maxf(0.30, mult))


func get_effective_spd() -> float:
	var mult := 1.0
	if has_status(RpgTypes.StatusEffectType.SPD_UP):
		mult += get_status_potency(RpgTypes.StatusEffectType.SPD_UP)
	if has_status(RpgTypes.StatusEffectType.CHILL):
		mult -= get_status_potency(RpgTypes.StatusEffectType.CHILL)
	return maxf(40.0, float(base_spd) * maxf(0.45, mult))


func can_use_skill(skill: SkillData) -> bool:
	if skill == null or not is_alive():
		return false
	if skill.kind == RpgTypes.SkillKind.ACTIVE and active_cooldown > 0:
		return false
	if skill.kind == RpgTypes.SkillKind.ULTIMATE and energy < skill.energy_cost:
		return false
	return true


func get_skill_level(skill: SkillData) -> int:
	if skill == null:
		return 1
	match skill.kind:
		RpgTypes.SkillKind.BASIC:
			return skill_levels[0] if skill_levels.size() > 0 else 1
		RpgTypes.SkillKind.ACTIVE:
			return skill_levels[1] if skill_levels.size() > 1 else 1
		RpgTypes.SkillKind.ULTIMATE:
			return skill_levels[2] if skill_levels.size() > 2 else 1
		_:
			return 1
