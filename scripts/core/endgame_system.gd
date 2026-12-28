class_name EndgameSystem
extends RefCounted
## Phase 21 Ultimate Endgame Expansion Rules Engine:
## - 5 Astral Tower Combat Mutators (Solar Flare, Abyssal Pressure, Chrono Surge, Iron Bastion, Meridian Convergence)
## - Team Leader Aura & Elemental Squad Synergy Calculator (wired directly into OrbBattleEngine)
## - Sovereign Rift Raid 6-Tier Score-Attack Rewards (C -> SSS)
## - Deterministic Mythic Relic Transmutation Recipes (zero paid RNG)

const TOWER_TOTAL_FLOORS: int = 30
const TOWER_MILESTONE_FLOORS: Array = [5, 10, 15, 20, 25, 30]

const MUTATORS: Dictionary = {
	"solar_surge": {
		"name": "Solar Flare",
		"short": "SOLAR/PYRO +25% DMG",
		"desc": "Solar & Pyro orb attacks deal +25% bonus damage across this floor.",
		"color": Color(1.0, 0.72, 0.24),
	},
	"rift_corruption": {
		"name": "Abyssal Pressure",
		"short": "2 START RIFT HAZARDS",
		"desc": "Each wave begins with 2 corrupted Rift-Locked orbs on the board.",
		"color": Color(0.84, 0.34, 1.0),
	},
	"fast_cd": {
		"name": "Chrono Surge",
		"short": "FOE CD 2 • +15% ENERGY",
		"desc": "Enemies strike faster (CD=2), while Vanguards gain +15% Awakening Energy.",
		"color": Color(0.36, 0.88, 1.0),
	},
	"shielded_foes": {
		"name": "Iron Bastion",
		"short": "FOES +25% SHIELD",
		"desc": "Every enemy enters battle protected by a 25% Max HP Barrier Shield.",
		"color": Color(0.95, 0.84, 0.44),
	},
	"chain_overload": {
		"name": "Meridian Convergence",
		"short": "2x CASCADE CHAIN DMG",
		"desc": "Cascade Chains x2+ gain double chain scaling (+40% per cascade step).",
		"color": Color(0.28, 0.94, 0.62),
	},
}

const RAID_TIERS: Array = [
	{"key": "C", "min_dmg": 15000, "gems": 60, "crowns": 1, "frags": 3, "cores": 0, "tickets": 0},
	{"key": "B", "min_dmg": 40000, "gems": 100, "crowns": 1, "frags": 4, "cores": 0, "tickets": 1},
	{"key": "A", "min_dmg": 85000, "gems": 140, "crowns": 2, "frags": 6, "cores": 1, "tickets": 1},
	{"key": "S", "min_dmg": 160000, "gems": 200, "crowns": 2, "frags": 8, "cores": 1, "tickets": 2},
	{"key": "SS", "min_dmg": 300000, "gems": 280, "crowns": 3, "frags": 12, "cores": 2, "tickets": 2},
	{"key": "SSS", "min_dmg": 500000, "gems": 400, "crowns": 4, "frags": 16, "cores": 3, "tickets": 4},
]

const MYTHIC_RECIPES: Array = [
	{
		"relic_id": "relic_mythic_meridian_edge",
		"mythic_fragment": 20,
		"meridian_core": 2,
		"relic_dust": 60,
		"gold": 12000,
	},
	{
		"relic_id": "relic_mythic_astral_mantle",
		"mythic_fragment": 20,
		"meridian_core": 2,
		"relic_dust": 60,
		"gold": 12000,
	},
	{
		"relic_id": "relic_mythic_crown_heart",
		"mythic_fragment": 24,
		"meridian_core": 3,
		"relic_dust": 75,
		"gold": 15000,
	},
]


static func get_mutator_info(mutator_id: String) -> Dictionary:
	return MUTATORS.get(mutator_id, {})


static func get_raid_rank_for_damage(dmg: int) -> String:
	var best := "D"
	for t in RAID_TIERS:
		if dmg >= int(t["min_dmg"]):
			best = str(t["key"])
	return best


static func get_raid_tier_def(tier_key: String) -> Dictionary:
	for t in RAID_TIERS:
		if str(t["key"]) == tier_key:
			return t
	return {}


static func get_mythic_recipe(relic_id: String) -> Dictionary:
	for r in MYTHIC_RECIPES:
		if str(r["relic_id"]) == relic_id:
			return r
	return {}


static func _lookup_hero(hero_id: String) -> HeroData:
	var loop := Engine.get_main_loop()
	if loop is SceneTree:
		var reg := (loop as SceneTree).root.get_node_or_null("DataRegistry")
		if reg != null and reg.has_method("get_hero"):
			return reg.call("get_hero", hero_id) as HeroData
	return null


static func compute_squad_synergy(squad_ids: PackedStringArray) -> Dictionary:
	var out := {
		"leader_name": "",
		"leader_title": "No Leader",
		"synergy_title": "Balanced Squad",
		"atk_mult": 1.0,
		"hp_mult": 1.0,
		"def_mult": 1.0,
		"crit_bonus": 0.0,
		"aether_heal_mult": 1.0,
		"chain_bonus_mult": 1.0,
		"link_charge_mult": 1.0,
		"start_energy_bonus": 0,
		"matching_orb_mult": 1.0,
		"summary": "Standard Formation",
	}
	if squad_ids.is_empty():
		return out

	# Slot 1 Leader Aura
	var lead_bp := _lookup_hero(squad_ids[0])
	if lead_bp != null:
		out["leader_name"] = lead_bp.display_name
		match lead_bp.role:
			RpgTypes.HeroRole.STRIKER:
				out["leader_title"] = "Vanguard Assault (+12% ATK)"
				out["atk_mult"] = float(out["atk_mult"]) + 0.12
			RpgTypes.HeroRole.GUARDIAN:
				out["leader_title"] = "Iron Citadel (+15% HP, +12% DEF)"
				out["hp_mult"] = float(out["hp_mult"]) + 0.15
				out["def_mult"] = float(out["def_mult"]) + 0.12
			RpgTypes.HeroRole.ORACLE:
				out["leader_title"] = "Moonwell Grace (+20% Heal, +10 Energy)"
				out["aether_heal_mult"] = float(out["aether_heal_mult"]) + 0.20
				out["start_energy_bonus"] = int(out["start_energy_bonus"]) + 10
			_:
				out["leader_title"] = "Meridian Tempo (+10% Crit, +15% Link)"
				out["crit_bonus"] = float(out["crit_bonus"]) + 0.10
				out["link_charge_mult"] = float(out["link_charge_mult"]) + 0.15

	# Elemental Formation Resonance
	var el_counts: Dictionary = {}
	for hid in squad_ids:
		var bp := _lookup_hero(hid)
		if bp != null:
			el_counts[bp.element] = int(el_counts.get(bp.element, 0)) + 1

	var unique_els := el_counts.size()
	var max_same := 0
	for k in el_counts.keys():
		max_same = maxi(max_same, int(el_counts[k]))

	if squad_ids.size() >= 3 and unique_els >= 3:
		out["synergy_title"] = "Tri-Meridian Convergence (+12% Chains, +8% ATK/HP)"
		out["chain_bonus_mult"] = float(out["chain_bonus_mult"]) + 0.12
		out["atk_mult"] = float(out["atk_mult"]) + 0.08
		out["hp_mult"] = float(out["hp_mult"]) + 0.08
	elif max_same >= 2:
		out["synergy_title"] = "Elemental Harmony (+12% Matching Orb DMG)"
		out["matching_orb_mult"] = float(out["matching_orb_mult"]) + 0.12

	out["summary"] = "LEADER: %s  •  SYNERGY: %s" % [str(out["leader_title"]), str(out["synergy_title"])]
	return out
