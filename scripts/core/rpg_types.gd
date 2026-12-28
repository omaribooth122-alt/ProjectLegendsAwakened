class_name RpgTypes
extends RefCounted
## Central type definitions, elemental affinity math, and visual palette helpers
## for PROJECT: LEGENDS AWAKENED.

enum Element {
	SOLAR = 0,
	UMBRA = 1,
	PYRO = 2,
	VERDANT = 3,
	AZURE = 4,
}

enum HeroRole {
	STRIKER = 0,
	GUARDIAN = 1,
	ORACLE = 2,
	RANGER = 3,
	ARCANIST = 4,
	SPECIALIST = 5,
}

enum Rarity {
	R = 1,
	SR = 2,
	SSR = 3,
}

enum RelicRarity {
	COMMON = 1,
	RARE = 2,
	EPIC = 3,
	LEGENDARY = 4,
	MYTHIC = 5,
}

enum RelicSlot {
	WEAPON = 0,
	ARMOR = 1,
	CHARM = 2,
}

enum SkillKind {
	BASIC = 0,
	ACTIVE = 1,
	ULTIMATE = 2,
}

enum TargetScope {
	SINGLE_ENEMY = 0,
	ALL_ENEMIES = 1,
	SINGLE_ALLY = 2,
	ALL_ALLIES = 3,
	SELF_ONLY = 4,
}

enum StatusEffectType {
	NONE = 0,
	ATK_UP = 1,
	DEF_UP = 2,
	SPD_UP = 3,
	SHIELD = 4,
	BURN = 5,
	CHILL = 6,
	STUN = 7,
	TAUNT = 8,
	ARMOR_BREAK = 9,
	ATK_DOWN = 10,
}

enum QuestTrigger {
	CLEAR_STAGE = 0,
	CLEAR_TRIAL = 1,
	DEFEAT_ENEMY = 2,
	SUMMON_HERO = 3,
	LEVEL_UP_HERO = 4,
	ENHANCE_RELIC = 5,
	AWAKEN_HERO = 6,
	SHOP_PURCHASE = 7,
	CLEAR_CHAPTER_BOSS = 8,
	EARN_CAMPAIGN_STARS = 9,
	COLLECT_HEROES = 10,
	ACHIEVE_ORB_CHAIN = 11,
	PURIFY_HAZARDS = 12,
	TRIGGER_TRANSFORMATION = 13,
	TRIGGER_OVERDRIVE = 14,
	CLEAR_CHALLENGE = 15,
	UPGRADE_SKILL = 16,
	COMPLETE_DAILY_MISSION = 17,
	CLEAR_TOWER_FLOOR = 18,
	COMPLETE_RAID = 19,
	TRANSCEND_HERO = 20,
	CRAFT_MYTHIC_RELIC = 21,
}


static func get_element_multiplier(attacker: int, defender: int) -> float:
	# Triangle: Pyro > Verdant > Azure > Pyro (1.30x / 0.80x)
	if attacker == Element.PYRO and defender == Element.VERDANT:
		return 1.30
	if attacker == Element.VERDANT and defender == Element.AZURE:
		return 1.30
	if attacker == Element.AZURE and defender == Element.PYRO:
		return 1.30
	if attacker == Element.VERDANT and defender == Element.PYRO:
		return 0.80
	if attacker == Element.AZURE and defender == Element.VERDANT:
		return 0.80
	if attacker == Element.PYRO and defender == Element.AZURE:
		return 0.80
	# Dual opposition: Solar <-> Umbra (1.25x mutual bonus)
	if (attacker == Element.SOLAR and defender == Element.UMBRA) or (attacker == Element.UMBRA and defender == Element.SOLAR):
		return 1.25
	return 1.0


static func element_name(el: int) -> String:
	match el:
		Element.SOLAR:
			return "Solar"
		Element.UMBRA:
			return "Umbra"
		Element.PYRO:
			return "Pyro"
		Element.VERDANT:
			return "Verdant"
		Element.AZURE:
			return "Azure"
		_:
			return "Neutral"


static func element_color(el: int) -> Color:
	match el:
		Element.SOLAR:
			return Color(0.98, 0.78, 0.24)
		Element.UMBRA:
			return Color(0.71, 0.38, 0.96)
		Element.PYRO:
			return Color(0.96, 0.33, 0.25)
		Element.VERDANT:
			return Color(0.24, 0.84, 0.52)
		Element.AZURE:
			return Color(0.25, 0.72, 0.98)
		_:
			return Color(0.85, 0.88, 0.94)


static func element_icon_path(el: int) -> String:
	match el:
		Element.SOLAR:
			return "res://assets/art/icons/elements/el_solar.png"
		Element.UMBRA:
			return "res://assets/art/icons/elements/el_umbra.png"
		Element.PYRO:
			return "res://assets/art/icons/elements/el_pyro.png"
		Element.VERDANT:
			return "res://assets/art/icons/elements/el_verdant.png"
		Element.AZURE:
			return "res://assets/art/icons/elements/el_azure.png"
		_:
			return "res://assets/art/icons/elements/el_solar.png"


static func essence_item_id(el: int) -> String:
	match el:
		Element.SOLAR:
			return "essence_solar"
		Element.UMBRA:
			return "essence_umbra"
		Element.PYRO:
			return "essence_pyro"
		Element.VERDANT:
			return "essence_verdant"
		Element.AZURE:
			return "essence_azure"
		_:
			return "essence_solar"


static func essence_display_name(el: int) -> String:
	match el:
		Element.SOLAR:
			return "Solar Essence"
		Element.UMBRA:
			return "Umbra Essence"
		Element.PYRO:
			return "Pyro Essence"
		Element.VERDANT:
			return "Verdant Essence"
		Element.AZURE:
			return "Azure Essence"
		_:
			return "Elemental Essence"


static func essence_icon_path(el: int) -> String:
	match el:
		Element.SOLAR:
			return "res://assets/art/icons/currencies/cur_essence_solar.png"
		Element.UMBRA:
			return "res://assets/art/icons/currencies/cur_essence_umbra.png"
		Element.PYRO:
			return "res://assets/art/icons/currencies/cur_essence_pyro.png"
		Element.VERDANT:
			return "res://assets/art/icons/currencies/cur_essence_verdant.png"
		Element.AZURE:
			return "res://assets/art/icons/currencies/cur_essence_azure.png"
		_:
			return "res://assets/art/icons/currencies/cur_orb.png"


static func role_name(role: int) -> String:
	match role:
		HeroRole.STRIKER:
			return "Striker"
		HeroRole.GUARDIAN:
			return "Guardian"
		HeroRole.ORACLE:
			return "Oracle"
		HeroRole.RANGER:
			return "Ranger"
		HeroRole.ARCANIST:
			return "Arcanist"
		HeroRole.SPECIALIST:
			return "Specialist"
		_:
			return "Vanguard"


static func rarity_name(rarity: int) -> String:
	match rarity:
		Rarity.SSR:
			return "SSR"
		Rarity.SR:
			return "SR"
		_:
			return "R"


static func rarity_color(rarity: int) -> Color:
	match rarity:
		Rarity.SSR:
			return Color(1.0, 0.78, 0.22)
		Rarity.SR:
			return Color(0.74, 0.45, 0.98)
		_:
			return Color(0.35, 0.72, 0.96)


static func relic_rarity_name(rarity: int) -> String:
	match rarity:
		RelicRarity.MYTHIC:
			return "Mythic"
		RelicRarity.LEGENDARY:
			return "Legendary"
		RelicRarity.EPIC:
			return "Epic"
		RelicRarity.RARE:
			return "Rare"
		_:
			return "Common"


static func relic_rarity_color(rarity: int) -> Color:
	match rarity:
		RelicRarity.MYTHIC:
			return Color(1.0, 0.34, 0.56)
		RelicRarity.LEGENDARY:
			return Color(1.0, 0.76, 0.20)
		RelicRarity.EPIC:
			return Color(0.74, 0.44, 0.98)
		RelicRarity.RARE:
			return Color(0.28, 0.70, 0.98)
		_:
			return Color(0.68, 0.74, 0.82)


static func relic_slot_name(slot: int) -> String:
	match slot:
		RelicSlot.WEAPON:
			return "Weapon"
		RelicSlot.ARMOR:
			return "Armor"
		RelicSlot.CHARM:
			return "Charm"
		_:
			return "Relic"


static func status_short_name(status_type: int) -> String:
	match status_type:
		StatusEffectType.ATK_UP:
			return "ATK+"
		StatusEffectType.DEF_UP:
			return "DEF+"
		StatusEffectType.SPD_UP:
			return "SPD+"
		StatusEffectType.SHIELD:
			return "SHLD"
		StatusEffectType.BURN:
			return "BURN"
		StatusEffectType.CHILL:
			return "SLOW"
		StatusEffectType.STUN:
			return "STUN"
		StatusEffectType.TAUNT:
			return "TAUNT"
		StatusEffectType.ARMOR_BREAK:
			return "DEF-"
		StatusEffectType.ATK_DOWN:
			return "ATK-"
		_:
			return ""


static func status_is_buff(status_type: int) -> bool:
	return status_type in [
		StatusEffectType.ATK_UP,
		StatusEffectType.DEF_UP,
		StatusEffectType.SPD_UP,
		StatusEffectType.SHIELD,
		StatusEffectType.TAUNT,
	]


static func status_color(status_type: int) -> Color:
	if status_is_buff(status_type):
		return Color(0.24, 0.86, 0.62)
	return Color(0.96, 0.36, 0.42)
