extends Node
## Authoritative runtime RPG state manager: player profile, gameplay-earned currencies,
## wall-clock stamina regeneration, 12-Vanguard collection & squad formation, relic forge,
## campaign progression, transparent Astral Resonance summoning with full pity protection,
## duplicate & overflow conversion, quests, deterministic supply shop, and settings.

const STAMINA_REGEN_INTERVAL_SEC: int = 300
const MAX_HERO_LEVEL: int = 60
const MAX_HERO_STARS: int = 6
const MAX_TRANSCENDENCE: int = 5
const MAX_SKILL_LEVEL: int = 5
const MAX_RELIC_LEVEL: int = 10
const SQUAD_SIZE: int = 3

var commander_name: String = "Commander"
var commander_level: int = 1
var commander_exp: int = 0
var stamina: int = 60
var stamina_updated_unix: int = 0
var created_unix: int = 0

## All currencies are 100% gameplay-earned (no real-money/paid gambling mechanics)
var gold: int = 3500
var gems: int = 1920
var rift_tokens: int = 120
var starlight_echoes: int = 0

var items: Dictionary = {
	"exp_tome": 10,
	"relic_dust": 24,
	"skill_scroll": 6,
	"awakening_orb": 3,
	"stamina_potion": 2,
	"summon_ticket": 5,
	"astral_crown": 0,
	"mythic_fragment": 0,
}

## hero_id -> { id, level, exp, stars, transcendence, shards, skill_levels, equipped_relics, acquired_unix, copies_obtained }
var owned_heroes: Dictionary = {}
var active_squad: PackedStringArray = PackedStringArray()

## uid -> { uid, relic_id, level, equipped_by }
var owned_relics: Dictionary = {}
var next_relic_uid: int = 1

## stage_id -> best star rating (1..3)
var stage_stars: Dictionary = {}
var seen_dialogues: Dictionary = {}
## "ch{chapter}_{4|8|12}" -> true
var chapter_chests_claimed: Dictionary = {}

## Phase 21 Ultimate Endgame Expansion state
var tower_highest_floor: int = 0
var tower_chests_claimed: Dictionary = {}
var raid_best_damage: Dictionary = {}
var raid_tiers_claimed: Dictionary = {}

## Daily Missions calendar-day reset & activity chests
var daily_reset_day_key: String = ""
var daily_activity_points: int = 0
var daily_chests_claimed: Dictionary = {}

## Repeatable Endgame Challenges records & daily bonus counter
var challenge_best_turns: Dictionary = {}
var challenge_daily_runs: Dictionary = {}

## banner_id -> { ssr_pity: int, sr_pity: int, featured_guaranteed: bool }
var banner_pity_states: Dictionary = {}
var summon_history: Array = []

## quest_id -> progress / claimed
var quest_progress: Dictionary = {}
var quest_claimed: Dictionary = {}

## shop_item_id -> purchased count
var shop_purchases: Dictionary = {}

var stats_counters: Dictionary = {
	"battles_won": 0,
	"enemies_defeated": 0,
	"total_summons": 0,
	"relics_enhanced": 0,
	"duplicates_converted": 0,
	"overflow_conversions": 0,
	"chapter_bosses_cleared": 0,
	"challenges_cleared": 0,
	"transformations_triggered": 0,
	"overdrives_triggered": 0,
	"hazards_purified": 0,
	"max_orb_chain": 0,
	"skills_upgraded": 0,
	"daily_missions_claimed": 0,
	"tower_floors_cleared": 0,
	"raids_completed": 0,
	"heroes_transcended": 0,
	"mythic_relics_crafted": 0,
}

var settings: Dictionary = {
	"master_volume": 0.85,
	"music_volume": 0.70,
	"sfx_volume": 0.85,
	"ui_volume": 0.85,
	"muted": false,
	"battle_speed": 1,
	"auto_battle_default": false,
	"screen_shake_enabled": true,
	"cut_in_enabled": true,
	"graphics_quality": "medium", # low, medium, high
	"target_fps": 60, # 30, 60, 120
	"render_scale": 1.0, # 0.75, 0.85, 1.0
	"battery_saver": false,
	"haptics_enabled": true,
	"touch_sensitivity": 1.0, # 0.75, 1.0, 1.35
	"colorblind_mode": "off", # off, deuteranopia, protanopia, tritanopia
	"colorblind_symbols": false,
	"text_scale": 1.0, # 1.0, 1.15, 1.25
	"reduced_motion": false,
	"high_contrast": false,
	"show_perf_overlay": false,
}

var auto_save_enabled: bool = true
var _stamina_tick_accum: float = 0.0
var _is_initialized: bool = false


func _ready() -> void:
	if not DataRegistry.is_loaded:
		DataRegistry.reload_all()
	load_or_initialize()


func _process(delta: float) -> void:
	if not _is_initialized:
		return
	_stamina_tick_accum += delta
	if _stamina_tick_accum >= 1.0:
		_stamina_tick_accum = 0.0
		refresh_stamina(int(Time.get_unix_time_from_system()), true)


func load_or_initialize() -> void:
	var loaded := SaveManager.load_payload()
	if not loaded.is_empty():
		apply_save_dict(loaded)
		check_daily_reset()
	else:
		initialize_new_game("Commander", false)
	refresh_stamina(int(Time.get_unix_time_from_system()), false)
	_is_initialized = true


func initialize_new_game(p_name: String = "Commander", persist: bool = true) -> void:
	var now_unix := int(Time.get_unix_time_from_system())
	commander_name = p_name.strip_edges() if not p_name.strip_edges().is_empty() else "Commander"
	commander_level = 1
	commander_exp = 0
	stamina = get_max_stamina()
	stamina_updated_unix = now_unix
	created_unix = now_unix

	gold = 3500
	gems = 1920
	rift_tokens = 120
	starlight_echoes = 0

	items = {
		"exp_tome": 10,
		"relic_dust": 24,
		"skill_scroll": 6,
		"awakening_orb": 3,
		"stamina_potion": 2,
		"summon_ticket": 5,
		"essence_solar": 6,
		"essence_azure": 6,
		"essence_pyro": 6,
		"essence_verdant": 6,
		"essence_umbra": 6,
		"meridian_core": 1,
		"astral_crown": 0,
		"mythic_fragment": 0,
	}

	owned_heroes.clear()
	owned_relics.clear()
	next_relic_uid = 1
	stage_stars.clear()
	seen_dialogues.clear()
	chapter_chests_claimed.clear()
	tower_highest_floor = 0
	tower_chests_claimed.clear()
	raid_best_damage.clear()
	raid_tiers_claimed.clear()
	daily_reset_day_key = get_current_utc_day_key()
	daily_activity_points = 0
	daily_chests_claimed.clear()
	challenge_best_turns.clear()
	challenge_daily_runs.clear()
	banner_pity_states.clear()
	summon_history.clear()
	quest_progress.clear()
	quest_claimed.clear()
	shop_purchases.clear()
	stats_counters = {
		"battles_won": 0,
		"enemies_defeated": 0,
		"total_summons": 0,
		"relics_enhanced": 0,
		"duplicates_converted": 0,
		"overflow_conversions": 0,
		"chapter_bosses_cleared": 0,
		"challenges_cleared": 0,
		"transformations_triggered": 0,
		"overdrives_triggered": 0,
		"hazards_purified": 0,
		"max_orb_chain": 0,
		"skills_upgraded": 0,
		"daily_missions_claimed": 0,
		"tower_floors_cleared": 0,
		"raids_completed": 0,
		"heroes_transcended": 0,
		"mythic_relics_crafted": 0,
	}

	# Grant starter Dawnbreaker squad (3 distinct original Vanguards)
	_grant_hero_internal("kaelen_voss", 0, now_unix)
	_grant_hero_internal("seraphina_lin", 0, now_unix + 1)
	_grant_hero_internal("talen_frostveil", 0, now_unix + 2)
	active_squad = PackedStringArray(["kaelen_voss", "seraphina_lin", "talen_frostveil"])
	_sync_stateful_quests()

	# Grant starter Astral Relics
	var r1 := _add_relic_internal("relic_dawnbreaker_blade")
	var r2 := _add_relic_internal("relic_citadel_plate")
	var r3 := _add_relic_internal("relic_moonwell_pendant")
	if not r1.is_empty():
		equip_relic("kaelen_voss", str(r1["uid"]), false)
	if not r2.is_empty():
		equip_relic("talen_frostveil", str(r2["uid"]), false)
	if not r3.is_empty():
		equip_relic("seraphina_lin", str(r3["uid"]), false)

	_is_initialized = true
	if persist:
		save_now()
	_emit_full_refresh()


func to_save_dict() -> Dictionary:
	return {
		"commander_name": commander_name,
		"commander_level": commander_level,
		"commander_exp": commander_exp,
		"stamina": stamina,
		"stamina_updated_unix": stamina_updated_unix,
		"created_unix": created_unix,
		"gold": gold,
		"gems": gems,
		"rift_tokens": rift_tokens,
		"starlight_echoes": starlight_echoes,
		"items": items.duplicate(true),
		"owned_heroes": owned_heroes.duplicate(true),
		"active_squad": Array(active_squad),
		"owned_relics": owned_relics.duplicate(true),
		"next_relic_uid": next_relic_uid,
		"stage_stars": stage_stars.duplicate(true),
		"seen_dialogues": seen_dialogues.duplicate(true),
		"chapter_chests_claimed": chapter_chests_claimed.duplicate(true),
		"tower_highest_floor": tower_highest_floor,
		"tower_chests_claimed": tower_chests_claimed.duplicate(true),
		"raid_best_damage": raid_best_damage.duplicate(true),
		"raid_tiers_claimed": raid_tiers_claimed.duplicate(true),
		"daily_reset_day_key": daily_reset_day_key,
		"daily_activity_points": daily_activity_points,
		"daily_chests_claimed": daily_chests_claimed.duplicate(true),
		"challenge_best_turns": challenge_best_turns.duplicate(true),
		"challenge_daily_runs": challenge_daily_runs.duplicate(true),
		"banner_pity_states": banner_pity_states.duplicate(true),
		"summon_history": summon_history.duplicate(true),
		"quest_progress": quest_progress.duplicate(true),
		"quest_claimed": quest_claimed.duplicate(true),
		"shop_purchases": shop_purchases.duplicate(true),
		"stats_counters": stats_counters.duplicate(true),
		"settings": settings.duplicate(true),
	}


func apply_save_dict(data: Dictionary) -> void:
	commander_name = str(data.get("commander_name", "Commander"))
	commander_level = maxi(1, int(data.get("commander_level", 1)))
	commander_exp = maxi(0, int(data.get("commander_exp", 0)))
	stamina = maxi(0, int(data.get("stamina", get_max_stamina())))
	stamina_updated_unix = int(data.get("stamina_updated_unix", int(Time.get_unix_time_from_system())))
	created_unix = int(data.get("created_unix", int(Time.get_unix_time_from_system())))
	gold = maxi(0, int(data.get("gold", 0)))
	gems = maxi(0, int(data.get("gems", 0)))
	rift_tokens = maxi(0, int(data.get("rift_tokens", 0)))
	starlight_echoes = maxi(0, int(data.get("starlight_echoes", 0)))

	items = {
		"exp_tome": 0,
		"relic_dust": 0,
		"skill_scroll": 0,
		"awakening_orb": 0,
		"stamina_potion": 0,
		"summon_ticket": 0,
		"essence_solar": 0,
		"essence_azure": 0,
		"essence_pyro": 0,
		"essence_verdant": 0,
		"essence_umbra": 0,
		"meridian_core": 0,
		"astral_crown": 0,
		"mythic_fragment": 0,
	}
	var saved_items: Dictionary = data.get("items", {})
	for k in saved_items.keys():
		items[str(k)] = maxi(0, int(saved_items[k]))

	owned_heroes = {}
	var saved_heroes: Dictionary = data.get("owned_heroes", {})
	for hid in saved_heroes.keys():
		if DataRegistry.get_hero(str(hid)) != null:
			owned_heroes[str(hid)] = _normalize_hero_instance(str(hid), saved_heroes[hid])

	active_squad = PackedStringArray()
	for hid in data.get("active_squad", []):
		var id_str := str(hid)
		if owned_heroes.has(id_str) and not active_squad.has(id_str) and active_squad.size() < SQUAD_SIZE:
			active_squad.append(id_str)
	if active_squad.is_empty():
		for hid in owned_heroes.keys():
			active_squad.append(str(hid))
			if active_squad.size() >= SQUAD_SIZE:
				break

	owned_relics = {}
	var saved_relics: Dictionary = data.get("owned_relics", {})
	for uid in saved_relics.keys():
		var inst: Dictionary = saved_relics[uid]
		if DataRegistry.get_relic(str(inst.get("relic_id", ""))) != null:
			owned_relics[str(uid)] = {
				"uid": str(uid),
				"relic_id": str(inst.get("relic_id", "")),
				"level": clampi(int(inst.get("level", 0)), 0, MAX_RELIC_LEVEL),
				"equipped_by": str(inst.get("equipped_by", "")),
			}
	next_relic_uid = maxi(1, int(data.get("next_relic_uid", owned_relics.size() + 1)))

	stage_stars = {}
	var saved_stars: Dictionary = data.get("stage_stars", {})
	for sid in saved_stars.keys():
		stage_stars[str(sid)] = clampi(int(saved_stars[sid]), 1, 3)

	seen_dialogues = data.get("seen_dialogues", {}).duplicate(true)
	chapter_chests_claimed = data.get("chapter_chests_claimed", {}).duplicate(true)
	tower_highest_floor = clampi(int(data.get("tower_highest_floor", 0)), 0, EndgameSystem.TOWER_TOTAL_FLOORS)
	tower_chests_claimed = data.get("tower_chests_claimed", {}).duplicate(true)
	raid_best_damage = {}
	var saved_raids: Dictionary = data.get("raid_best_damage", {})
	for rid in saved_raids.keys():
		raid_best_damage[str(rid)] = maxi(0, int(saved_raids[rid]))
	raid_tiers_claimed = data.get("raid_tiers_claimed", {}).duplicate(true)
	daily_reset_day_key = str(data.get("daily_reset_day_key", get_current_utc_day_key()))
	daily_activity_points = maxi(0, int(data.get("daily_activity_points", 0)))
	daily_chests_claimed = data.get("daily_chests_claimed", {}).duplicate(true)
	challenge_best_turns = data.get("challenge_best_turns", {}).duplicate(true)
	challenge_daily_runs = data.get("challenge_daily_runs", {}).duplicate(true)

	# Load structured pity states (supporting legacy v1 banner_pity fallback cleanly)
	banner_pity_states = {}
	var saved_pity_states: Dictionary = data.get("banner_pity_states", {})
	for bid in saved_pity_states.keys():
		var ps: Dictionary = saved_pity_states[bid]
		banner_pity_states[str(bid)] = {
			"ssr_pity": maxi(0, int(ps.get("ssr_pity", 0))),
			"sr_pity": maxi(0, int(ps.get("sr_pity", 0))),
			"featured_guaranteed": bool(ps.get("featured_guaranteed", false)),
		}
	var legacy_pity: Dictionary = data.get("banner_pity", {})
	for bid in legacy_pity.keys():
		if not banner_pity_states.has(str(bid)):
			banner_pity_states[str(bid)] = {
				"ssr_pity": maxi(0, int(legacy_pity[bid])),
				"sr_pity": 0,
				"featured_guaranteed": false,
			}

	summon_history = data.get("summon_history", []).duplicate(true)
	quest_progress = data.get("quest_progress", {}).duplicate(true)
	quest_claimed = data.get("quest_claimed", {}).duplicate(true)
	shop_purchases = data.get("shop_purchases", {}).duplicate(true)

	var saved_counters: Dictionary = data.get("stats_counters", {})
	for k in stats_counters.keys():
		stats_counters[k] = int(saved_counters.get(k, 0))

	var saved_settings: Dictionary = data.get("settings", {})
	for k in settings.keys():
		if saved_settings.has(k):
			settings[k] = saved_settings[k]

	_emit_full_refresh()


func save_now() -> bool:
	if not auto_save_enabled:
		return true
	return SaveManager.save_payload(to_save_dict())


# ---------------- STAMINA & COMMANDER LEVEL ----------------

func get_max_stamina() -> int:
	return mini(160, 60 + (commander_level - 1) * 4)


func get_commander_exp_needed(level: int = -1) -> int:
	var lvl := commander_level if level < 0 else level
	return 80 + (lvl - 1) * 55


func refresh_stamina(now_unix: int = -1, emit_signal: bool = true) -> int:
	var ts := int(Time.get_unix_time_from_system()) if now_unix < 0 else now_unix
	var max_stam := get_max_stamina()
	if stamina >= max_stam:
		stamina_updated_unix = ts
		if emit_signal:
			GameEvents.stamina_changed.emit(stamina, max_stam, 0)
		return 0

	if stamina_updated_unix <= 0:
		stamina_updated_unix = ts

	var elapsed := maxi(0, ts - stamina_updated_unix)
	var gained := int(elapsed / STAMINA_REGEN_INTERVAL_SEC)
	if gained > 0:
		stamina = mini(max_stam, stamina + gained)
		stamina_updated_unix += gained * STAMINA_REGEN_INTERVAL_SEC
		if stamina >= max_stam:
			stamina_updated_unix = ts

	var secs_left := 0
	if stamina < max_stam:
		var rem := maxi(0, ts - stamina_updated_unix)
		secs_left = maxi(1, STAMINA_REGEN_INTERVAL_SEC - rem)

	if emit_signal:
		GameEvents.stamina_changed.emit(stamina, max_stam, secs_left)
	return secs_left


func consume_stamina(amount: int) -> bool:
	refresh_stamina(int(Time.get_unix_time_from_system()), false)
	if stamina < amount:
		return false
	var was_full := stamina >= get_max_stamina()
	stamina -= amount
	if was_full and stamina < get_max_stamina():
		stamina_updated_unix = int(Time.get_unix_time_from_system())
	GameEvents.stamina_changed.emit(stamina, get_max_stamina(), refresh_stamina(-1, false))
	save_now()
	return true


func use_stamina_potion() -> bool:
	if get_item_count("stamina_potion") <= 0:
		return false
	items["stamina_potion"] = get_item_count("stamina_potion") - 1
	stamina += 40
	GameEvents.inventory_changed.emit()
	GameEvents.stamina_changed.emit(stamina, get_max_stamina(), refresh_stamina(-1, false))
	save_now()
	return true


func grant_commander_exp(amount: int) -> bool:
	commander_exp += maxi(0, amount)
	var leveled := false
	while commander_exp >= get_commander_exp_needed():
		commander_exp -= get_commander_exp_needed()
		commander_level += 1
		stamina += 30
		leveled = true
		GameEvents.commander_leveled_up.emit(commander_level)
	GameEvents.stamina_changed.emit(stamina, get_max_stamina(), refresh_stamina(-1, false))
	return leveled


# ---------------- ITEMS & CURRENCIES ----------------

func get_item_count(item_id: String) -> int:
	return int(items.get(item_id, 0))


func add_item(item_id: String, amount: int) -> void:
	if amount <= 0:
		return
	items[item_id] = get_item_count(item_id) + amount
	GameEvents.inventory_changed.emit()


func set_commander_name(new_name: String) -> bool:
	var cleaned := new_name.strip_edges()
	if cleaned.length() < 2 or cleaned.length() > 18:
		return false
	commander_name = cleaned
	save_now()
	GameEvents.currencies_changed.emit()
	return true


# ---------------- HEROES, COLLECTION STATS & PROGRESSION ----------------

func is_hero_owned(hero_id: String) -> bool:
	return owned_heroes.has(hero_id)


func get_hero_instance(hero_id: String) -> Dictionary:
	return owned_heroes.get(hero_id, {})


func get_hero_exp_needed(level: int) -> int:
	return 100 + (level - 1) * 65


func get_collection_stats() -> Dictionary:
	var total := DataRegistry.hero_list.size()
	var owned := owned_heroes.size()
	var ssr_owned := 0
	var ssr_total := 0
	var sr_owned := 0
	var sr_total := 0
	var r_owned := 0
	var r_total := 0
	for bp in DataRegistry.hero_list:
		var has_h := owned_heroes.has(bp.id)
		match bp.rarity:
			RpgTypes.Rarity.SSR:
				ssr_total += 1
				if has_h:
					ssr_owned += 1
			RpgTypes.Rarity.SR:
				sr_total += 1
				if has_h:
					sr_owned += 1
			_:
				r_total += 1
				if has_h:
					r_owned += 1
	return {
		"owned": owned,
		"total": total,
		"percent": int(round(float(owned) / float(maxi(1, total)) * 100.0)),
		"ssr_owned": ssr_owned,
		"ssr_total": ssr_total,
		"sr_owned": sr_owned,
		"sr_total": sr_total,
		"r_owned": r_owned,
		"r_total": r_total,
	}


func get_banners_for_hero(hero_id: String) -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for b in DataRegistry.banner_list:
		var featured := b.featured_ssr_ids.has(hero_id) or b.featured_sr_ids.has(hero_id)
		var in_pool := b.pool_ssr_ids.has(hero_id) or b.pool_sr_ids.has(hero_id) or b.pool_r_ids.has(hero_id)
		if featured:
			names.append("%s (RATE UP!)" % b.display_name)
		elif in_pool:
			names.append(b.display_name)
	return names


func get_hero_stats(hero_id: String) -> Dictionary:
	var blueprint := DataRegistry.get_hero(hero_id)
	if blueprint == null:
		return {"hp": 100, "atk": 10, "def": 10, "spd": 90, "crit_rate": 0.1, "crit_dmg": 1.5}
	var inst := get_hero_instance(hero_id)
	var lvl := int(inst.get("level", 1))
	var stars := int(inst.get("stars", blueprint.base_stars))
	var stats := blueprint.compute_base_stats(lvl, stars)
	var transcend_rank := clampi(int(inst.get("transcendence", 0)), 0, MAX_TRANSCENDENCE)
	if transcend_rank > 0:
		var mult := 1.0 + 0.08 * float(transcend_rank)
		stats["hp"] = int(round(float(stats["hp"]) * mult))
		stats["atk"] = int(round(float(stats["atk"]) * mult))
		stats["def"] = int(round(float(stats["def"]) * mult))
		stats["spd"] = int(stats["spd"]) + 2 * transcend_rank
		stats["crit_rate"] = clampf(float(stats["crit_rate"]) + 0.02 * float(transcend_rank), 0.05, 0.95)
		stats["crit_dmg"] = float(stats["crit_dmg"]) + 0.06 * float(transcend_rank)
	var eq: Dictionary = inst.get("equipped_relics", {})
	for slot_key in ["weapon", "armor", "charm"]:
		var uid := str(eq.get(slot_key, ""))
		if not uid.is_empty() and owned_relics.has(uid):
			var r_inst: Dictionary = owned_relics[uid]
			var r_data := DataRegistry.get_relic(str(r_inst["relic_id"]))
			if r_data != null:
				var bonus := r_data.compute_bonuses(int(r_inst["level"]))
				stats["hp"] = int(stats["hp"]) + int(bonus["hp"])
				stats["atk"] = int(stats["atk"]) + int(bonus["atk"])
				stats["def"] = int(stats["def"]) + int(bonus["def"])
				stats["spd"] = int(stats["spd"]) + int(bonus["spd"])
				stats["crit_rate"] = clampf(float(stats["crit_rate"]) + float(bonus["crit_rate"]), 0.05, 0.95)
				stats["crit_dmg"] = float(stats["crit_dmg"]) + float(bonus["crit_dmg"])
	return stats


func get_hero_transcendence(hero_id: String) -> int:
	if not owned_heroes.has(hero_id):
		return 0
	return clampi(int(owned_heroes[hero_id].get("transcendence", 0)), 0, MAX_TRANSCENDENCE)


func get_hero_power(hero_id: String) -> int:
	if not owned_heroes.has(hero_id):
		return 0
	var s := get_hero_stats(hero_id)
	var inst: Dictionary = owned_heroes[hero_id]
	var skill_sum: int = 0
	for sl in inst.get("skill_levels", [1, 1, 1]):
		skill_sum += int(sl)
	var t_rank := clampi(int(inst.get("transcendence", 0)), 0, MAX_TRANSCENDENCE)
	var cp: float = float(s["hp"]) * 0.22 + float(s["atk"]) * 3.1 + float(s["def"]) * 2.1 + float(s["spd"]) * 2.5
	cp += float(s["crit_rate"]) * 650.0 + float(s["crit_dmg"]) * 120.0 + float(skill_sum) * 35.0 + float(t_rank) * 140.0
	return int(round(cp))


func get_squad_power() -> int:
	var total := 0
	for hid in active_squad:
		total += get_hero_power(hid)
	return total


func set_squad(new_squad: PackedStringArray) -> bool:
	var validated := PackedStringArray()
	for hid in new_squad:
		if owned_heroes.has(hid) and not validated.has(hid) and validated.size() < SQUAD_SIZE:
			validated.append(hid)
	if validated.is_empty():
		return false
	active_squad = validated
	GameEvents.squad_changed.emit(active_squad)
	save_now()
	return true


func toggle_hero_in_squad(hero_id: String) -> Dictionary:
	if not owned_heroes.has(hero_id):
		return {"ok": false, "reason": "Hero not owned."}
	var arr := Array(active_squad)
	if arr.has(hero_id):
		if arr.size() <= 1:
			return {"ok": false, "reason": "Squad must have at least 1 Vanguard."}
		arr.erase(hero_id)
	else:
		if arr.size() >= SQUAD_SIZE:
			return {"ok": false, "reason": "Active squad is full (max 3). Remove a member first."}
		arr.append(hero_id)
	set_squad(PackedStringArray(arr))
	return {"ok": true, "in_squad": active_squad.has(hero_id)}


func level_up_hero_with_tomes(hero_id: String, tome_count: int = 1) -> Dictionary:
	if not owned_heroes.has(hero_id):
		return {"ok": false, "reason": "Hero not owned."}
	var inst: Dictionary = owned_heroes[hero_id]
	if int(inst["level"]) >= MAX_HERO_LEVEL:
		return {"ok": false, "reason": "Hero is already at max level."}
	var count := maxi(1, tome_count)
	var gold_cost := count * 120
	if get_item_count("exp_tome") < count:
		return {"ok": false, "reason": "Not enough EXP Tomes."}
	if gold < gold_cost:
		return {"ok": false, "reason": "Not enough Gold (%d required)." % gold_cost}

	items["exp_tome"] = get_item_count("exp_tome") - count
	gold -= gold_cost
	var levels_gained := _apply_hero_exp(hero_id, count * 160)
	if levels_gained > 0:
		record_quest_trigger(RpgTypes.QuestTrigger.LEVEL_UP_HERO, levels_gained)
	GameEvents.inventory_changed.emit()
	GameEvents.currencies_changed.emit()
	GameEvents.hero_updated.emit(hero_id)
	save_now()
	return {"ok": true, "levels_gained": levels_gained, "new_level": int(owned_heroes[hero_id]["level"])}


func get_awaken_requirements(hero_id: String) -> Dictionary:
	var inst := get_hero_instance(hero_id)
	var bp := DataRegistry.get_hero(hero_id)
	if inst.is_empty() or bp == null:
		return {}
	var stars := int(inst.get("stars", 1))
	var shards_needed := 20 + stars * 15
	var orbs_needed := maxi(1, stars - 1)
	var essence_id := RpgTypes.essence_item_id(bp.element)
	var essence_needed := stars * 2
	var meridian_cores_needed := 1 if stars >= 5 else 0
	var gold_needed := 900 * stars
	return {
		"current_stars": stars,
		"max_stars": MAX_HERO_STARS,
		"shards_needed": shards_needed,
		"orbs_needed": orbs_needed,
		"essence_element": bp.element,
		"essence_id": essence_id,
		"essence_name": RpgTypes.essence_display_name(bp.element),
		"essence_needed": essence_needed,
		"meridian_cores_needed": meridian_cores_needed,
		"gold_needed": gold_needed,
	}


func awaken_hero(hero_id: String) -> Dictionary:
	if not owned_heroes.has(hero_id):
		return {"ok": false, "reason": "Hero not owned."}
	var inst: Dictionary = owned_heroes[hero_id]
	var req := get_awaken_requirements(hero_id)
	if int(inst["stars"]) >= MAX_HERO_STARS:
		return {"ok": false, "reason": "Already fully Awakened (6★)."}
	if int(inst["shards"]) < int(req["shards_needed"]):
		return {"ok": false, "reason": "Need %d Astral Shards." % int(req["shards_needed"])}
	if get_item_count("awakening_orb") < int(req["orbs_needed"]):
		return {"ok": false, "reason": "Need %d Awakening Orbs." % int(req["orbs_needed"])}
	var ess_id := str(req["essence_id"])
	if get_item_count(ess_id) < int(req["essence_needed"]):
		return {"ok": false, "reason": "Need %d %s." % [int(req["essence_needed"]), str(req["essence_name"])]}
	var cores_need := int(req["meridian_cores_needed"])
	if cores_need > 0 and get_item_count("meridian_core") < cores_need:
		return {"ok": false, "reason": "Need %d Meridian Core(s) for 6★ Legend Ascension." % cores_need}
	if gold < int(req["gold_needed"]):
		return {"ok": false, "reason": "Need %d Gold." % int(req["gold_needed"])}

	inst["shards"] = int(inst["shards"]) - int(req["shards_needed"])
	items["awakening_orb"] = get_item_count("awakening_orb") - int(req["orbs_needed"])
	items[ess_id] = get_item_count(ess_id) - int(req["essence_needed"])
	if cores_need > 0:
		items["meridian_core"] = get_item_count("meridian_core") - cores_need
	gold -= int(req["gold_needed"])
	inst["stars"] = int(inst["stars"]) + 1
	owned_heroes[hero_id] = inst

	record_quest_trigger(RpgTypes.QuestTrigger.AWAKEN_HERO, 1)
	GameEvents.inventory_changed.emit()
	GameEvents.currencies_changed.emit()
	GameEvents.hero_updated.emit(hero_id)
	save_now()
	return {"ok": true, "new_stars": int(inst["stars"])}


func get_transcendence_requirements(hero_id: String) -> Dictionary:
	var inst := get_hero_instance(hero_id)
	var bp := DataRegistry.get_hero(hero_id)
	if inst.is_empty() or bp == null:
		return {}
	var stars := int(inst.get("stars", 1))
	var t_rank := clampi(int(inst.get("transcendence", 0)), 0, MAX_TRANSCENDENCE)
	var next_rank := mini(MAX_TRANSCENDENCE, t_rank + 1)
	var essence_id := RpgTypes.essence_item_id(bp.element)
	var perk_desc := "+8% HP/ATK/DEF, +2% Crit, +6% Crit DMG, +2 SPD"
	if next_rank == 1:
		perk_desc = "T1 Perk: +35 Battle-Start Awakening Energy +8% Core Stats"
	elif next_rank == 3:
		perk_desc = "T3 Perk: Ascended Meridian Form (+30% ATK, +22% Crit Rate)"
	elif next_rank == 5:
		perk_desc = "T5 Apex Perk: Permanent 20% Max HP Battle-Start Barrier Shield"
	return {
		"current_stars": stars,
		"requires_six_star": stars < MAX_HERO_STARS,
		"current_rank": t_rank,
		"max_rank": MAX_TRANSCENDENCE,
		"next_rank": next_rank,
		"shards_needed": 40 + t_rank * 20,
		"crowns_needed": 2 + t_rank,
		"meridian_cores_needed": 1 + int(t_rank / 2),
		"essence_element": bp.element,
		"essence_id": essence_id,
		"essence_name": RpgTypes.essence_display_name(bp.element),
		"essence_needed": 8 + t_rank * 2,
		"gold_needed": 6000 * (t_rank + 1),
		"perk_desc": perk_desc,
	}


func transcend_hero(hero_id: String) -> Dictionary:
	if not owned_heroes.has(hero_id):
		return {"ok": false, "reason": "Hero not owned."}
	var inst: Dictionary = owned_heroes[hero_id]
	if int(inst.get("stars", 1)) < MAX_HERO_STARS:
		return {"ok": false, "reason": "Awaken Vanguard to 6★ before Mythic Transcendence."}
	var cur_rank := clampi(int(inst.get("transcendence", 0)), 0, MAX_TRANSCENDENCE)
	if cur_rank >= MAX_TRANSCENDENCE:
		return {"ok": false, "reason": "Already at Apex Transcendence (T5 MAX)."}
	var req := get_transcendence_requirements(hero_id)
	if int(inst.get("shards", 0)) < int(req["shards_needed"]):
		return {"ok": false, "reason": "Need %d Astral Shards." % int(req["shards_needed"])}
	if get_item_count("astral_crown") < int(req["crowns_needed"]):
		return {"ok": false, "reason": "Need %d Astral Crown(s)." % int(req["crowns_needed"])}
	if get_item_count("meridian_core") < int(req["meridian_cores_needed"]):
		return {"ok": false, "reason": "Need %d Meridian Core(s)." % int(req["meridian_cores_needed"])}
	var ess_id := str(req["essence_id"])
	if get_item_count(ess_id) < int(req["essence_needed"]):
		return {"ok": false, "reason": "Need %d %s." % [int(req["essence_needed"]), str(req["essence_name"])]}
	if gold < int(req["gold_needed"]):
		return {"ok": false, "reason": "Need %d Gold." % int(req["gold_needed"])}

	inst["shards"] = int(inst["shards"]) - int(req["shards_needed"])
	items["astral_crown"] = get_item_count("astral_crown") - int(req["crowns_needed"])
	items["meridian_core"] = get_item_count("meridian_core") - int(req["meridian_cores_needed"])
	items[ess_id] = get_item_count(ess_id) - int(req["essence_needed"])
	gold -= int(req["gold_needed"])
	inst["transcendence"] = cur_rank + 1
	owned_heroes[hero_id] = inst

	stats_counters["heroes_transcended"] = int(stats_counters.get("heroes_transcended", 0)) + 1
	record_quest_trigger(RpgTypes.QuestTrigger.TRANSCEND_HERO, 1)
	_sync_stateful_quests()
	GameEvents.inventory_changed.emit()
	GameEvents.currencies_changed.emit()
	GameEvents.hero_updated.emit(hero_id)
	GameEvents.hero_transcended.emit(hero_id, cur_rank + 1)
	save_now()
	return {"ok": true, "new_rank": cur_rank + 1, "perk_desc": str(req["perk_desc"])}


func get_skill_upgrade_cost(current_level: int) -> Dictionary:
	return {
		"scrolls": current_level * 2,
		"gold": current_level * 450,
	}


func upgrade_hero_skill(hero_id: String, skill_index: int) -> Dictionary:
	if not owned_heroes.has(hero_id) or skill_index < 0 or skill_index > 2:
		return {"ok": false, "reason": "Invalid hero or skill."}
	var inst: Dictionary = owned_heroes[hero_id]
	var levels: Array = inst["skill_levels"]
	var cur := int(levels[skill_index])
	if cur >= MAX_SKILL_LEVEL:
		return {"ok": false, "reason": "Skill is already Lv.%d (MAX)." % MAX_SKILL_LEVEL}
	var cost := get_skill_upgrade_cost(cur)
	if get_item_count("skill_scroll") < int(cost["scrolls"]):
		return {"ok": false, "reason": "Need %d Skill Scrolls." % int(cost["scrolls"])}
	if gold < int(cost["gold"]):
		return {"ok": false, "reason": "Need %d Gold." % int(cost["gold"])}

	items["skill_scroll"] = get_item_count("skill_scroll") - int(cost["scrolls"])
	gold -= int(cost["gold"])
	levels[skill_index] = cur + 1
	inst["skill_levels"] = levels
	owned_heroes[hero_id] = inst
	stats_counters["skills_upgraded"] = int(stats_counters.get("skills_upgraded", 0)) + 1
	record_quest_trigger(RpgTypes.QuestTrigger.UPGRADE_SKILL, 1)

	GameEvents.inventory_changed.emit()
	GameEvents.currencies_changed.emit()
	GameEvents.hero_updated.emit(hero_id)
	save_now()
	return {"ok": true, "new_level": cur + 1}


# ---------------- RELICS ----------------

func add_relic(relic_id: String, persist: bool = true) -> Dictionary:
	var inst := _add_relic_internal(relic_id)
	if inst.is_empty():
		return {}
	GameEvents.relic_inventory_changed.emit()
	if persist:
		save_now()
	return inst


func equip_relic(hero_id: String, relic_uid: String, persist: bool = true) -> bool:
	if not owned_heroes.has(hero_id) or not owned_relics.has(relic_uid):
		return false
	var r_inst: Dictionary = owned_relics[relic_uid]
	var r_data := DataRegistry.get_relic(str(r_inst["relic_id"]))
	if r_data == null:
		return false
	var slot_key := _slot_key_from_enum(r_data.slot)

	var prev_holder := str(r_inst.get("equipped_by", ""))
	if not prev_holder.is_empty() and owned_heroes.has(prev_holder):
		var prev_eq: Dictionary = owned_heroes[prev_holder]["equipped_relics"]
		if str(prev_eq.get(slot_key, "")) == relic_uid:
			prev_eq[slot_key] = ""
			owned_heroes[prev_holder]["equipped_relics"] = prev_eq
			GameEvents.hero_updated.emit(prev_holder)

	var hero_eq: Dictionary = owned_heroes[hero_id]["equipped_relics"]
	var old_uid := str(hero_eq.get(slot_key, ""))
	if not old_uid.is_empty() and owned_relics.has(old_uid):
		owned_relics[old_uid]["equipped_by"] = ""

	hero_eq[slot_key] = relic_uid
	owned_heroes[hero_id]["equipped_relics"] = hero_eq
	r_inst["equipped_by"] = hero_id
	owned_relics[relic_uid] = r_inst

	GameEvents.relic_inventory_changed.emit()
	GameEvents.hero_updated.emit(hero_id)
	if persist:
		save_now()
	return true


func unequip_relic(hero_id: String, slot_enum: int) -> bool:
	if not owned_heroes.has(hero_id):
		return false
	var slot_key := _slot_key_from_enum(slot_enum)
	var eq: Dictionary = owned_heroes[hero_id]["equipped_relics"]
	var uid := str(eq.get(slot_key, ""))
	if uid.is_empty():
		return false
	eq[slot_key] = ""
	owned_heroes[hero_id]["equipped_relics"] = eq
	if owned_relics.has(uid):
		owned_relics[uid]["equipped_by"] = ""
	GameEvents.relic_inventory_changed.emit()
	GameEvents.hero_updated.emit(hero_id)
	save_now()
	return true


func enhance_relic(relic_uid: String) -> Dictionary:
	if not owned_relics.has(relic_uid):
		return {"ok": false, "reason": "Relic not found."}
	var r_inst: Dictionary = owned_relics[relic_uid]
	var cur_lvl := int(r_inst["level"])
	if cur_lvl >= MAX_RELIC_LEVEL:
		return {"ok": false, "reason": "Relic is already +%d (MAX)." % MAX_RELIC_LEVEL}
	var r_data := DataRegistry.get_relic(str(r_inst["relic_id"]))
	var cost := r_data.get_enhance_cost(cur_lvl)
	if gold < int(cost["gold"]):
		return {"ok": false, "reason": "Need %d Gold." % int(cost["gold"])}
	if get_item_count("relic_dust") < int(cost["relic_dust"]):
		return {"ok": false, "reason": "Need %d Relic Dust." % int(cost["relic_dust"])}

	gold -= int(cost["gold"])
	items["relic_dust"] = get_item_count("relic_dust") - int(cost["relic_dust"])
	r_inst["level"] = cur_lvl + 1
	owned_relics[relic_uid] = r_inst
	stats_counters["relics_enhanced"] = int(stats_counters.get("relics_enhanced", 0)) + 1

	record_quest_trigger(RpgTypes.QuestTrigger.ENHANCE_RELIC, 1)
	GameEvents.inventory_changed.emit()
	GameEvents.currencies_changed.emit()
	GameEvents.relic_inventory_changed.emit()
	var holder := str(r_inst.get("equipped_by", ""))
	if not holder.is_empty():
		GameEvents.hero_updated.emit(holder)
	save_now()
	return {"ok": true, "new_level": cur_lvl + 1}


func get_relics_for_slot(slot_enum: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for uid in owned_relics.keys():
		var inst: Dictionary = owned_relics[uid]
		var r_data := DataRegistry.get_relic(str(inst["relic_id"]))
		if r_data != null and r_data.slot == slot_enum:
			out.append(inst)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ra := DataRegistry.get_relic(str(a["relic_id"]))
		var rb := DataRegistry.get_relic(str(b["relic_id"]))
		if ra.rarity != rb.rarity:
			return ra.rarity > rb.rarity
		return int(a["level"]) > int(b["level"])
	)
	return out


# ---------------- CAMPAIGN & TRIAL PROGRESSION ----------------

func is_stage_unlocked(stage_id: String) -> bool:
	var st := DataRegistry.get_stage(stage_id)
	if st == null:
		return false
	if st.is_tower:
		return is_tower_floor_unlocked(st.tower_floor)
	if st.is_raid:
		return true
	if st.prerequisite_stage_id.is_empty():
		return true
	return int(stage_stars.get(st.prerequisite_stage_id, 0)) > 0


# ---------------- PHASE 21: ASTRAL TOWER, SOVEREIGN RAIDS & MYTHIC FORGE ----------------

func is_tower_floor_unlocked(floor_num: int) -> bool:
	return floor_num >= 1 and floor_num <= EndgameSystem.TOWER_TOTAL_FLOORS and floor_num <= tower_highest_floor + 1


func get_tower_chest_rewards(floor_milestone: int) -> Dictionary:
	match floor_milestone:
		5:
			return {"gems": 120, "gold": 3000, "astral_crowns": 2, "mythic_fragments": 6, "meridian_cores": 1, "tickets": 1}
		10:
			return {"gems": 180, "gold": 4500, "astral_crowns": 3, "mythic_fragments": 8, "meridian_cores": 1, "tickets": 2}
		15:
			return {"gems": 240, "gold": 6000, "astral_crowns": 4, "mythic_fragments": 10, "meridian_cores": 2, "tickets": 2}
		20:
			return {"gems": 320, "gold": 8000, "astral_crowns": 5, "mythic_fragments": 14, "meridian_cores": 2, "tickets": 3}
		25:
			return {"gems": 420, "gold": 10000, "astral_crowns": 6, "mythic_fragments": 18, "meridian_cores": 3, "tickets": 4}
		_:
			return {"gems": 600, "gold": 15000, "astral_crowns": 8, "mythic_fragments": 24, "meridian_cores": 4, "tickets": 6}


func is_tower_chest_claimed(floor_milestone: int) -> bool:
	return bool(tower_chests_claimed.get("f%d" % floor_milestone, false))


func can_claim_tower_chest(floor_milestone: int) -> bool:
	if not EndgameSystem.TOWER_MILESTONE_FLOORS.has(floor_milestone):
		return false
	return tower_highest_floor >= floor_milestone and not is_tower_chest_claimed(floor_milestone)


func claim_tower_chest(floor_milestone: int) -> Dictionary:
	if not can_claim_tower_chest(floor_milestone):
		return {"ok": false, "reason": "Clear Tower Floor %d first or chest already claimed." % floor_milestone}
	var rew := get_tower_chest_rewards(floor_milestone)
	tower_chests_claimed["f%d" % floor_milestone] = true
	gems += int(rew["gems"])
	gold += int(rew["gold"])
	add_item("astral_crown", int(rew["astral_crowns"]))
	add_item("mythic_fragment", int(rew["mythic_fragments"]))
	add_item("meridian_core", int(rew["meridian_cores"]))
	add_item("summon_ticket", int(rew["tickets"]))
	GameEvents.currencies_changed.emit()
	GameEvents.inventory_changed.emit()
	save_now()
	rew["ok"] = true
	return rew


func get_raid_best_damage(raid_id: String) -> int:
	return maxi(0, int(raid_best_damage.get(raid_id, 0)))


func get_highest_raid_damage() -> int:
	var best := 0
	for rid in raid_best_damage.keys():
		best = maxi(best, int(raid_best_damage[rid]))
	return best


func get_raid_best_rank(raid_id: String) -> String:
	return EndgameSystem.get_raid_rank_for_damage(get_raid_best_damage(raid_id))


func is_raid_tier_claimed(raid_id: String, tier_key: String) -> bool:
	return bool(raid_tiers_claimed.get("%s_%s" % [raid_id, tier_key], false))


func can_claim_raid_tier(raid_id: String, tier_key: String) -> bool:
	var tdef := EndgameSystem.get_raid_tier_def(tier_key)
	if tdef.is_empty() or is_raid_tier_claimed(raid_id, tier_key):
		return false
	return get_raid_best_damage(raid_id) >= int(tdef["min_dmg"])


func claim_raid_tier(raid_id: String, tier_key: String) -> Dictionary:
	if not can_claim_raid_tier(raid_id, tier_key):
		return {"ok": false, "reason": "Reach higher Raid Damage or tier already claimed."}
	var tdef := EndgameSystem.get_raid_tier_def(tier_key)
	raid_tiers_claimed["%s_%s" % [raid_id, tier_key]] = true
	gems += int(tdef["gems"])
	add_item("astral_crown", int(tdef["crowns"]))
	add_item("mythic_fragment", int(tdef["frags"]))
	if int(tdef["cores"]) > 0:
		add_item("meridian_core", int(tdef["cores"]))
	if int(tdef["tickets"]) > 0:
		add_item("summon_ticket", int(tdef["tickets"]))
	GameEvents.currencies_changed.emit()
	GameEvents.inventory_changed.emit()
	save_now()
	var out := tdef.duplicate(true)
	out["ok"] = true
	return out


func record_raid_result(stage: StageData, total_damage: int, enemies_defeated: int, rng: RandomNumberGenerator = null, battle_metrics: Dictionary = {}) -> Dictionary:
	var dmg := maxi(0, total_damage)
	var prev_best := get_raid_best_damage(stage.id)
	var is_new_record := dmg > prev_best
	if is_new_record:
		raid_best_damage[stage.id] = dmg
	var rank := EndgameSystem.get_raid_rank_for_damage(dmg)

	var rank_scale := 1.0
	match rank:
		"C": rank_scale = 1.15
		"B": rank_scale = 1.30
		"A": rank_scale = 1.50
		"S": rank_scale = 1.75
		"SS": rank_scale = 2.05
		"SSS": rank_scale = 2.40

	var gold_gained := int(round(float(maxi(1200, stage.reward_gold)) * rank_scale))
	var rift_gained := int(round(float(maxi(40, stage.drop_rift_tokens)) * rank_scale))
	gold += gold_gained
	rift_tokens += rift_gained

	var gained_items: Dictionary = {}
	var frags := maxi(2, int(round(float(maxi(3, stage.drop_mythic_fragments)) * rank_scale)))
	add_item("mythic_fragment", frags)
	gained_items["mythic_fragment"] = frags

	var crowns := maxi(1, stage.drop_astral_crowns + (1 if rank in ["S", "SS", "SSS"] else 0))
	add_item("astral_crown", crowns)
	gained_items["astral_crown"] = crowns

	if stage.drop_relic_dust > 0:
		add_item("relic_dust", stage.drop_relic_dust)
		gained_items["relic_dust"] = stage.drop_relic_dust
	if stage.drop_essence_element >= 0 and stage.drop_essence_count > 0:
		var ess_id := RpgTypes.essence_item_id(stage.drop_essence_element)
		add_item(ess_id, stage.drop_essence_count)
		gained_items[ess_id] = stage.drop_essence_count

	var commander_leveled := grant_commander_exp(stage.commander_exp)
	var hero_levelups: Dictionary = {}
	for hid in active_squad:
		var lv_gain := _apply_hero_exp(hid, stage.hero_exp)
		if lv_gain > 0:
			hero_levelups[hid] = lv_gain
			GameEvents.hero_updated.emit(hid)

	stats_counters["raids_completed"] = int(stats_counters.get("raids_completed", 0)) + 1
	stats_counters["enemies_defeated"] = int(stats_counters.get("enemies_defeated", 0)) + enemies_defeated
	var max_chain := int(battle_metrics.get("max_chain", 0))
	if max_chain > int(stats_counters.get("max_orb_chain", 0)):
		stats_counters["max_orb_chain"] = max_chain
	var hazards_p := int(battle_metrics.get("hazards_purified", 0))
	if hazards_p > 0:
		stats_counters["hazards_purified"] = int(stats_counters.get("hazards_purified", 0)) + hazards_p
		record_quest_trigger(RpgTypes.QuestTrigger.PURIFY_HAZARDS, hazards_p)
	var tf_cnt := int(battle_metrics.get("transformations", 0))
	if tf_cnt > 0:
		stats_counters["transformations_triggered"] = int(stats_counters.get("transformations_triggered", 0)) + tf_cnt
		record_quest_trigger(RpgTypes.QuestTrigger.TRIGGER_TRANSFORMATION, tf_cnt)
	var od_cnt := int(battle_metrics.get("overdrives", 0))
	if od_cnt > 0:
		stats_counters["overdrives_triggered"] = int(stats_counters.get("overdrives_triggered", 0)) + od_cnt
		record_quest_trigger(RpgTypes.QuestTrigger.TRIGGER_OVERDRIVE, od_cnt)

	record_quest_trigger(RpgTypes.QuestTrigger.COMPLETE_RAID, 1)
	_sync_stateful_quests()

	GameEvents.currencies_changed.emit()
	GameEvents.inventory_changed.emit()
	GameEvents.raid_score_recorded.emit(stage.id, dmg, rank)
	save_now()

	return {
		"stage_id": stage.id,
		"is_raid": true,
		"total_damage": dmg,
		"best_damage": get_raid_best_damage(stage.id),
		"is_new_record": is_new_record,
		"raid_rank": rank,
		"stars": 3 if rank in ["S", "SS", "SSS"] else (2 if rank in ["A", "B"] else 1),
		"first_clear": prev_best == 0,
		"gold": gold_gained,
		"gems": 0,
		"rift_tokens": rift_gained,
		"commander_exp": stage.commander_exp,
		"commander_leveled": commander_leveled,
		"hero_exp": stage.hero_exp,
		"hero_levelups": hero_levelups,
		"items": gained_items,
		"relics": [],
		"unlocked_hero_id": "",
		"bonus_hero_id": "",
		"bonus_hero_shards": 0,
	}


func can_craft_mythic_relic(relic_id: String) -> Dictionary:
	var recipe := EndgameSystem.get_mythic_recipe(relic_id)
	var rel := DataRegistry.get_relic(relic_id)
	if recipe.is_empty() or rel == null:
		return {"ok": false, "reason": "Mythic recipe not found.", "recipe": {}}
	if get_item_count("mythic_fragment") < int(recipe["mythic_fragment"]):
		return {"ok": false, "reason": "Need %d Mythic Fragments." % int(recipe["mythic_fragment"]), "recipe": recipe}
	if get_item_count("meridian_core") < int(recipe["meridian_core"]):
		return {"ok": false, "reason": "Need %d Meridian Core(s)." % int(recipe["meridian_core"]), "recipe": recipe}
	if get_item_count("relic_dust") < int(recipe["relic_dust"]):
		return {"ok": false, "reason": "Need %d Relic Dust." % int(recipe["relic_dust"]), "recipe": recipe}
	if gold < int(recipe["gold"]):
		return {"ok": false, "reason": "Need %d Gold." % int(recipe["gold"]), "recipe": recipe}
	return {"ok": true, "reason": "", "recipe": recipe}


func craft_mythic_relic(relic_id: String) -> Dictionary:
	var chk := can_craft_mythic_relic(relic_id)
	if not bool(chk["ok"]):
		return chk
	var recipe: Dictionary = chk["recipe"]
	items["mythic_fragment"] = get_item_count("mythic_fragment") - int(recipe["mythic_fragment"])
	items["meridian_core"] = get_item_count("meridian_core") - int(recipe["meridian_core"])
	items["relic_dust"] = get_item_count("relic_dust") - int(recipe["relic_dust"])
	gold -= int(recipe["gold"])

	var inst := _add_relic_internal(relic_id)
	stats_counters["mythic_relics_crafted"] = int(stats_counters.get("mythic_relics_crafted", 0)) + 1
	record_quest_trigger(RpgTypes.QuestTrigger.CRAFT_MYTHIC_RELIC, 1)
	_sync_stateful_quests()
	GameEvents.inventory_changed.emit()
	GameEvents.currencies_changed.emit()
	GameEvents.relic_inventory_changed.emit()
	GameEvents.mythic_relic_crafted.emit(relic_id, str(inst.get("uid", "")))
	save_now()
	return {"ok": true, "relic": inst}


func get_stage_stars(stage_id: String) -> int:
	return int(stage_stars.get(stage_id, 0))


func get_chapter_stars(chapter_num: int) -> Dictionary:
	var earned := 0
	var total := 0
	for st in DataRegistry.get_stages_by_chapter(chapter_num):
		total += 3
		earned += get_stage_stars(st.id)
	return {"earned": earned, "total": total}


func get_total_campaign_stars() -> int:
	var total := 0
	for st in DataRegistry.stage_list:
		total += get_stage_stars(st.id)
	return total


func get_max_campaign_stars() -> int:
	return DataRegistry.stage_list.size() * 3


func get_chapter_bosses_cleared_count() -> int:
	var count := 0
	for st in DataRegistry.stage_list:
		if st.stage_number == 4 and get_stage_stars(st.id) > 0:
			count += 1
	return count


func is_chapter_unlocked(chapter_num: int) -> bool:
	if chapter_num <= 1:
		return true
	var stages := DataRegistry.get_stages_by_chapter(chapter_num)
	if stages.is_empty():
		return false
	return is_stage_unlocked(stages[0].id)


func get_chapter_chest_rewards(chapter_num: int, threshold: int) -> Dictionary:
	var el := DataRegistry.get_chapter_element(chapter_num)
	var scale := 1.0 + float(chapter_num - 1) * 0.16
	var is_finale_saga := chapter_num >= 13
	match threshold:
		4:
			return {
				"gold": int(round(800.0 * scale)),
				"gems": 120 if is_finale_saga else 80,
				"exp_tomes": 3 + int(chapter_num / 3),
				"essence_element": el,
				"essence_count": 5 if is_finale_saga else 3,
				"awakening_orbs": 1 if is_finale_saga else 0,
				"tickets": 1 if is_finale_saga else 0,
				"meridian_cores": 0,
				"astral_crowns": 1 if is_finale_saga else 0,
				"mythic_fragments": 3 if is_finale_saga else 0,
			}
		8:
			return {
				"gold": int(round(1400.0 * scale)),
				"gems": 220 if is_finale_saga else 160,
				"exp_tomes": 4 + int(chapter_num / 2),
				"essence_element": el,
				"essence_count": 6 if is_finale_saga else 4,
				"awakening_orbs": 2 if is_finale_saga else (1 + (1 if chapter_num >= 7 else 0)),
				"tickets": 2 if is_finale_saga else 1,
				"meridian_cores": 1 if is_finale_saga else 0,
				"astral_crowns": 1 if is_finale_saga else 0,
				"mythic_fragments": 5 if is_finale_saga else 0,
			}
		_:
			return {
				"gold": int(round(2200.0 * scale)),
				"gems": (360 + (chapter_num - 12) * 30) if is_finale_saga else (260 + chapter_num * 10),
				"exp_tomes": 6 + chapter_num,
				"essence_element": el,
				"essence_count": 8 if is_finale_saga else 6,
				"awakening_orbs": 4 if is_finale_saga else (2 + (1 if chapter_num >= 8 else 0)),
				"tickets": (4 if chapter_num == 20 else 3) if is_finale_saga else 2,
				"meridian_cores": (3 if chapter_num == 20 else 2) if is_finale_saga else (1 if chapter_num >= 6 else 0),
				"astral_crowns": (4 if chapter_num == 20 else 2) if is_finale_saga else 0,
				"mythic_fragments": (14 if chapter_num == 20 else 8) if is_finale_saga else 0,
			}


func is_chapter_chest_claimed(chapter_num: int, threshold: int) -> bool:
	return bool(chapter_chests_claimed.get("ch%d_%d" % [chapter_num, threshold], false))


func can_claim_chapter_chest(chapter_num: int, threshold: int) -> bool:
	if is_chapter_chest_claimed(chapter_num, threshold):
		return false
	var st_info := get_chapter_stars(chapter_num)
	return int(st_info["earned"]) >= threshold


func claim_chapter_chest(chapter_num: int, threshold: int) -> Dictionary:
	if not can_claim_chapter_chest(chapter_num, threshold):
		return {"ok": false, "reason": "Need %d★ in Chapter %d or already claimed." % [threshold, chapter_num]}
	var rew := get_chapter_chest_rewards(chapter_num, threshold)
	chapter_chests_claimed["ch%d_%d" % [chapter_num, threshold]] = true
	gold += int(rew["gold"])
	gems += int(rew["gems"])
	if int(rew["exp_tomes"]) > 0:
		add_item("exp_tome", int(rew["exp_tomes"]))
	if int(rew["awakening_orbs"]) > 0:
		add_item("awakening_orb", int(rew["awakening_orbs"]))
	if int(rew["tickets"]) > 0:
		add_item("summon_ticket", int(rew["tickets"]))
	if int(rew["meridian_cores"]) > 0:
		add_item("meridian_core", int(rew["meridian_cores"]))
	if int(rew.get("astral_crowns", 0)) > 0:
		add_item("astral_crown", int(rew["astral_crowns"]))
	if int(rew.get("mythic_fragments", 0)) > 0:
		add_item("mythic_fragment", int(rew["mythic_fragments"]))
	if int(rew["essence_count"]) > 0:
		add_item(RpgTypes.essence_item_id(int(rew["essence_element"])), int(rew["essence_count"]))

	GameEvents.currencies_changed.emit()
	GameEvents.inventory_changed.emit()
	GameEvents.chapter_chest_claimed.emit(chapter_num, threshold)
	save_now()
	rew["ok"] = true
	return rew


func get_challenge_remaining_bonus_runs(stage_id: String) -> int:
	var st := DataRegistry.get_stage(stage_id)
	if st == null or not st.is_challenge or st.daily_bonus_runs <= 0:
		return 0
	return maxi(0, st.daily_bonus_runs - int(challenge_daily_runs.get(stage_id, 0)))


func get_challenge_best_turns(stage_id: String) -> int:
	return int(challenge_best_turns.get(stage_id, 0))


func record_stage_victory(stage: StageData, stars: int, enemies_defeated: int, rng: RandomNumberGenerator = null, battle_metrics: Dictionary = {}) -> Dictionary:
	var clamped_stars := clampi(stars, 1, 3)
	var prev_stars := get_stage_stars(stage.id)
	var first_clear := prev_stars == 0
	if clamped_stars > prev_stars:
		stage_stars[stage.id] = clamped_stars

	var generator := rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		generator.randomize()

	var daily_bonus_applied := false
	var drop_mult := 1.0
	if stage.is_challenge and get_challenge_remaining_bonus_runs(stage.id) > 0:
		daily_bonus_applied = true
		drop_mult = 1.5
		challenge_daily_runs[stage.id] = int(challenge_daily_runs.get(stage.id, 0)) + 1

	var turns_taken := int(battle_metrics.get("turns_taken", 0))
	if stage.is_challenge and turns_taken > 0:
		var prev_best := get_challenge_best_turns(stage.id)
		if prev_best == 0 or turns_taken < prev_best:
			challenge_best_turns[stage.id] = turns_taken

	var gold_gained := int(round(float(stage.reward_gold) * drop_mult))
	var rift_gained := int(round(float(stage.drop_rift_tokens) * drop_mult))
	var gems_gained := stage.first_clear_gems if first_clear else 0
	gold += gold_gained
	gems += gems_gained
	rift_tokens += rift_gained

	var gained_items: Dictionary = {}
	if stage.drop_exp_tomes > 0:
		var n := int(round(float(stage.drop_exp_tomes) * drop_mult))
		add_item("exp_tome", n)
		gained_items["exp_tome"] = n
	if stage.drop_relic_dust > 0:
		var n := int(round(float(stage.drop_relic_dust) * drop_mult))
		add_item("relic_dust", n)
		gained_items["relic_dust"] = n
	if stage.drop_skill_scrolls > 0:
		var n := int(round(float(stage.drop_skill_scrolls) * drop_mult))
		add_item("skill_scroll", n)
		gained_items["skill_scroll"] = n
	if stage.drop_awakening_orbs > 0:
		var n := int(round(float(stage.drop_awakening_orbs) * drop_mult))
		add_item("awakening_orb", n)
		gained_items["awakening_orb"] = n
	if stage.drop_essence_element >= 0 and stage.drop_essence_count > 0:
		var ess_id := RpgTypes.essence_item_id(stage.drop_essence_element)
		var n := int(round(float(stage.drop_essence_count) * drop_mult))
		add_item(ess_id, n)
		gained_items[ess_id] = n
	if stage.drop_meridian_cores > 0:
		add_item("meridian_core", stage.drop_meridian_cores)
		gained_items["meridian_core"] = stage.drop_meridian_cores
	if stage.drop_astral_crowns > 0:
		var n_crowns := stage.drop_astral_crowns if first_clear or not stage.is_tower else maxi(1, int(stage.drop_astral_crowns / 2))
		add_item("astral_crown", n_crowns)
		gained_items["astral_crown"] = n_crowns
	if stage.drop_mythic_fragments > 0:
		var n_frags := stage.drop_mythic_fragments if first_clear or not stage.is_tower else maxi(1, int(stage.drop_mythic_fragments / 2))
		add_item("mythic_fragment", n_frags)
		gained_items["mythic_fragment"] = n_frags

	# First-clear Resonance Tickets on Chapter Boss stages
	var tickets_awarded := stage.first_clear_tickets if first_clear else 0
	if tickets_awarded <= 0 and first_clear and not stage.is_trial and stage.stage_number == 4:
		tickets_awarded = 2
	if tickets_awarded > 0:
		add_item("summon_ticket", tickets_awarded)
		gained_items["summon_ticket"] = tickets_awarded

	# Story-Unlockable Character (or Astral Shards + Echoes if already recruited!)
	var unlocked_hero_id := ""
	var bonus_hero_shards := 0
	var bonus_hero_id := ""
	if first_clear and not stage.first_clear_hero_id.is_empty() and DataRegistry.get_hero(stage.first_clear_hero_id) != null:
		var hid := stage.first_clear_hero_id
		if not is_hero_owned(hid):
			_grant_hero_internal(hid, stage.first_clear_hero_shards, int(Time.get_unix_time_from_system()))
			unlocked_hero_id = hid
			GameEvents.hero_unlocked.emit(hid)
		else:
			var bp := DataRegistry.get_hero(hid)
			var shards_grant := stage.first_clear_hero_shards if stage.first_clear_hero_shards > 0 else (40 if bp.rarity == RpgTypes.Rarity.SSR else 30)
			owned_heroes[hid]["shards"] = int(owned_heroes[hid]["shards"]) + shards_grant
			starlight_echoes += 15
			bonus_hero_id = hid
			bonus_hero_shards = shards_grant
			GameEvents.hero_updated.emit(hid)

	var dropped_relics: Array[Dictionary] = []
	if first_clear and not stage.guaranteed_first_relic_id.is_empty():
		var rel := _add_relic_internal(stage.guaranteed_first_relic_id)
		if not rel.is_empty():
			dropped_relics.append(rel)
	elif not stage.bonus_relic_pool.is_empty() and generator.randf() <= stage.bonus_relic_chance:
		var pick_idx := generator.randi_range(0, stage.bonus_relic_pool.size() - 1)
		var rel := _add_relic_internal(stage.bonus_relic_pool[pick_idx])
		if not rel.is_empty():
			dropped_relics.append(rel)

	var commander_leveled := grant_commander_exp(stage.commander_exp)
	var hero_levelups: Dictionary = {}
	for hid in active_squad:
		var lv_gain := _apply_hero_exp(hid, stage.hero_exp)
		if lv_gain > 0:
			hero_levelups[hid] = lv_gain
			GameEvents.hero_updated.emit(hid)

	stats_counters["battles_won"] = int(stats_counters.get("battles_won", 0)) + 1
	stats_counters["enemies_defeated"] = int(stats_counters.get("enemies_defeated", 0)) + enemies_defeated
	stats_counters["chapter_bosses_cleared"] = get_chapter_bosses_cleared_count()

	if stage.is_tower:
		if stage.tower_floor > tower_highest_floor:
			tower_highest_floor = mini(EndgameSystem.TOWER_TOTAL_FLOORS, stage.tower_floor)
		stats_counters["tower_floors_cleared"] = int(stats_counters.get("tower_floors_cleared", 0)) + 1
		record_quest_trigger(RpgTypes.QuestTrigger.CLEAR_TOWER_FLOOR, 1)
		GameEvents.tower_floor_cleared.emit(stage.tower_floor, first_clear)
	elif stage.is_challenge:
		stats_counters["challenges_cleared"] = int(stats_counters.get("challenges_cleared", 0)) + 1
		record_quest_trigger(RpgTypes.QuestTrigger.CLEAR_CHALLENGE, 1)
		record_quest_trigger(RpgTypes.QuestTrigger.CLEAR_TRIAL, 1)
	elif stage.is_trial:
		record_quest_trigger(RpgTypes.QuestTrigger.CLEAR_TRIAL, 1)
	else:
		record_quest_trigger(RpgTypes.QuestTrigger.CLEAR_STAGE, 1)

	if enemies_defeated > 0:
		record_quest_trigger(RpgTypes.QuestTrigger.DEFEAT_ENEMY, enemies_defeated)

	var max_chain := int(battle_metrics.get("max_chain", 0))
	if max_chain > int(stats_counters.get("max_orb_chain", 0)):
		stats_counters["max_orb_chain"] = max_chain
	var hazards_p := int(battle_metrics.get("hazards_purified", 0))
	if hazards_p > 0:
		stats_counters["hazards_purified"] = int(stats_counters.get("hazards_purified", 0)) + hazards_p
		record_quest_trigger(RpgTypes.QuestTrigger.PURIFY_HAZARDS, hazards_p)
	var tf_cnt := int(battle_metrics.get("transformations", 0))
	if tf_cnt > 0:
		stats_counters["transformations_triggered"] = int(stats_counters.get("transformations_triggered", 0)) + tf_cnt
		record_quest_trigger(RpgTypes.QuestTrigger.TRIGGER_TRANSFORMATION, tf_cnt)
	var od_cnt := int(battle_metrics.get("overdrives", 0))
	if od_cnt > 0:
		stats_counters["overdrives_triggered"] = int(stats_counters.get("overdrives_triggered", 0)) + od_cnt
		record_quest_trigger(RpgTypes.QuestTrigger.TRIGGER_OVERDRIVE, od_cnt)

	_sync_stateful_quests()

	GameEvents.currencies_changed.emit()
	GameEvents.inventory_changed.emit()
	GameEvents.relic_inventory_changed.emit()
	GameEvents.stage_cleared.emit(stage.id, clamped_stars, first_clear)
	save_now()

	return {
		"stage_id": stage.id,
		"stars": clamped_stars,
		"first_clear": first_clear,
		"daily_bonus": daily_bonus_applied,
		"gold": gold_gained,
		"gems": gems_gained,
		"rift_tokens": rift_gained,
		"commander_exp": stage.commander_exp,
		"commander_leveled": commander_leveled,
		"hero_exp": stage.hero_exp,
		"hero_levelups": hero_levelups,
		"items": gained_items,
		"relics": dropped_relics,
		"unlocked_hero_id": unlocked_hero_id,
		"bonus_hero_id": bonus_hero_id,
		"bonus_hero_shards": bonus_hero_shards,
	}


func sweep_stage(stage_id: String, count: int = 1, rng: RandomNumberGenerator = null) -> Dictionary:
	## 3★ Quick-Sweep for any already 3★-cleared Campaign mission, Trial, or Repeatable Challenge.
	var st := DataRegistry.get_stage(stage_id)
	if st == null:
		return {"ok": false, "reason": "Stage not found."}
	if get_stage_stars(stage_id) < 3:
		return {"ok": false, "reason": "Achieve 3★ on %s first to unlock Quick-Sweep!" % st.code}
	var runs := clampi(count, 1, 5)
	var total_stam := st.stamina_cost * runs
	if not consume_stamina(total_stam):
		return {"ok": false, "reason": "Need %d Stamina for %dx Quick-Sweep." % [total_stam, runs]}

	var total_gold := 0
	var total_rift := 0
	var total_items: Dictionary = {}
	var total_relics: Array[Dictionary] = []
	var enemy_count := 0
	for w in st.waves:
		enemy_count += (w as Array).size()

	for _i in range(runs):
		var r := record_stage_victory(st, 3, enemy_count, rng, {})
		total_gold += int(r["gold"])
		total_rift += int(r["rift_tokens"])
		var it: Dictionary = r.get("items", {})
		for k in it.keys():
			total_items[k] = int(total_items.get(k, 0)) + int(it[k])
		for rel in r.get("relics", []):
			total_relics.append(rel)

	return {
		"ok": true,
		"runs": runs,
		"gold": total_gold,
		"rift_tokens": total_rift,
		"items": total_items,
		"relics": total_relics,
	}


# ---------------- ASTRAL RESONANCE RECRUITMENT & PITY PROTECTION ----------------

func get_banner_pity_state(banner_id: String) -> Dictionary:
	if not banner_pity_states.has(banner_id):
		return {"ssr_pity": 0, "sr_pity": 0, "featured_guaranteed": false}
	var ps: Dictionary = banner_pity_states[banner_id]
	return {
		"ssr_pity": maxi(0, int(ps.get("ssr_pity", 0))),
		"sr_pity": maxi(0, int(ps.get("sr_pity", 0))),
		"featured_guaranteed": bool(ps.get("featured_guaranteed", false)),
	}


func get_banner_pity(banner_id: String) -> int:
	return int(get_banner_pity_state(banner_id)["ssr_pity"])


func set_banner_pity_state(banner_id: String, ssr_pity: int, sr_pity: int = 0, featured_guaranteed: bool = false) -> void:
	banner_pity_states[banner_id] = {
		"ssr_pity": maxi(0, ssr_pity),
		"sr_pity": maxi(0, sr_pity),
		"featured_guaranteed": featured_guaranteed,
	}


func perform_summon(banner_id: String, count: int, rng: RandomNumberGenerator = null, payment_mode: String = "auto") -> Dictionary:
	## Executes 1x or 10x transparent Astral Resonance recruitment using gameplay-earned
	## Resonance Tickets or Astral Gems. Updates full pity protection & persists immediately.
	var banner := DataRegistry.get_banner(banner_id)
	if banner == null:
		return {"ok": false, "reason": "Recruitment banner not found."}

	var pull_count := 10 if count >= 10 else 1
	var ticket_cost := banner.multi_cost_tickets if pull_count == 10 else banner.single_cost_tickets
	var gem_cost := banner.multi_cost_gems if pull_count == 10 else banner.single_cost_gems

	var use_tickets := false
	if payment_mode == "tickets":
		if not banner.allows_tickets or get_item_count("summon_ticket") < ticket_cost:
			return {"ok": false, "reason": "Need %d Resonance Ticket(s) (have %d)." % [ticket_cost, get_item_count("summon_ticket")]}
		use_tickets = true
	elif payment_mode == "gems":
		if gems < gem_cost:
			return {"ok": false, "reason": "Need %d earned Astral Gems (have %d)." % [gem_cost, gems]}
		use_tickets = false
	else:
		# "auto": prioritize gameplay-earned Tickets when sufficient, otherwise earned Gems
		if banner.allows_tickets and get_item_count("summon_ticket") >= ticket_cost:
			use_tickets = true
		elif gems >= gem_cost:
			use_tickets = false
		else:
			return {"ok": false, "reason": "Need %d Resonance Ticket(s) or %d earned Astral Gems." % [ticket_cost, gem_cost]}

	var generator := rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		generator.randomize()

	if use_tickets:
		items["summon_ticket"] = get_item_count("summon_ticket") - ticket_cost
	else:
		gems -= gem_cost

	var pity_state := get_banner_pity_state(banner_id)
	var results: Array[Dictionary] = []
	var now_ts := int(Time.get_unix_time_from_system())
	var total_shards_gained := 0
	var total_echoes_gained := 0
	var total_orbs_gained := 0
	var highest_rarity := RpgTypes.Rarity.R

	for i in range(pull_count):
		var roll := SummonSystem.roll_single(banner, pity_state, generator)
		var picked_id := str(roll["hero_id"])
		var rarity := int(roll["rarity"])
		highest_rarity = maxi(highest_rarity, rarity)

		var was_owned := is_hero_owned(picked_id)
		var shards_awarded := 0
		var echoes_awarded := 0
		var orbs_awarded := 0
		var is_overflow := false

		if was_owned:
			var h_inst: Dictionary = owned_heroes[picked_id]
			h_inst["copies_obtained"] = int(h_inst.get("copies_obtained", 1)) + 1
			var is_max_stars := int(h_inst.get("stars", 1)) >= MAX_HERO_STARS
			var conv := SummonSystem.compute_duplicate_conversion(rarity, is_max_stars)
			is_overflow = bool(conv["is_overflow"])
			shards_awarded = int(conv["shards"])
			echoes_awarded = int(conv["echoes"])
			orbs_awarded = int(conv["awakening_orbs"])

			h_inst["shards"] = int(h_inst["shards"]) + shards_awarded
			owned_heroes[picked_id] = h_inst
			starlight_echoes += echoes_awarded
			if orbs_awarded > 0:
				items["awakening_orb"] = get_item_count("awakening_orb") + orbs_awarded

			stats_counters["duplicates_converted"] = int(stats_counters.get("duplicates_converted", 0)) + 1
			if is_overflow:
				stats_counters["overflow_conversions"] = int(stats_counters.get("overflow_conversions", 0)) + 1
			GameEvents.hero_updated.emit(picked_id)
		else:
			_grant_hero_internal(picked_id, 0, now_ts + i)
			GameEvents.hero_unlocked.emit(picked_id)

		total_shards_gained += shards_awarded
		total_echoes_gained += echoes_awarded
		total_orbs_gained += orbs_awarded

		var entry := {
			"banner_id": banner_id,
			"hero_id": picked_id,
			"rarity": rarity,
			"is_new": not was_owned,
			"is_featured": bool(roll["is_featured"]),
			"is_overflow": is_overflow,
			"shards": shards_awarded,
			"echoes": echoes_awarded,
			"awakening_orbs": orbs_awarded,
			"pity_triggered": bool(roll["pity_triggered"]),
			"pity_reason": str(roll["pity_reason"]),
			"used_featured_guarantee": bool(roll["used_featured_guarantee"]),
			"timestamp": now_ts + i,
		}
		results.append(entry)
		summon_history.push_front(entry)

	while summon_history.size() > 100:
		summon_history.pop_back()

	banner_pity_states[banner_id] = pity_state
	stats_counters["total_summons"] = int(stats_counters.get("total_summons", 0)) + pull_count
	record_quest_trigger(RpgTypes.QuestTrigger.SUMMON_HERO, pull_count)
	_sync_stateful_quests()

	GameEvents.inventory_changed.emit()
	GameEvents.currencies_changed.emit()
	GameEvents.summon_completed.emit(results)
	save_now()

	return {
		"ok": true,
		"banner_id": banner_id,
		"paid_with": "tickets" if use_tickets else "gems",
		"results": results,
		"highest_rarity": highest_rarity,
		"total_shards": total_shards_gained,
		"total_echoes": total_echoes_gained,
		"total_orbs": total_orbs_gained,
		"pity_state": pity_state.duplicate(true),
		"pity": int(pity_state["ssr_pity"]),
		"hard_pity": banner.hard_pity_pulls,
	}


# ---------------- DAILY RESET, QUESTS, MILESTONES & ACHIEVEMENTS ----------------

func get_current_utc_day_key() -> String:
	return Time.get_date_string_from_system(true)


func check_daily_reset(override_day_key: String = "") -> bool:
	var day_key := override_day_key if not override_day_key.is_empty() else get_current_utc_day_key()
	if daily_reset_day_key.is_empty():
		daily_reset_day_key = day_key
		return false
	if day_key == daily_reset_day_key:
		return false

	# New UTC day detected: reset ONLY Daily Missions, Daily Activity Chests & Daily Challenge Bonuses!
	for q in DataRegistry.quest_list:
		if q.category == "daily":
			quest_progress[q.id] = 0
			quest_claimed.erase(q.id)
	daily_activity_points = 0
	daily_chests_claimed.clear()
	challenge_daily_runs.clear()
	daily_reset_day_key = day_key
	GameEvents.daily_reset_occurred.emit(day_key)
	save_now()
	return true


func get_daily_chest_rewards(threshold: int) -> Dictionary:
	match threshold:
		25:
			return {"gold": 800, "gems": 40, "stamina": 20, "awakening_orbs": 0, "tickets": 0}
		50:
			return {"gold": 1200, "gems": 60, "stamina": 25, "awakening_orbs": 1, "tickets": 0}
		75:
			return {"gold": 1600, "gems": 80, "stamina": 0, "awakening_orbs": 1, "tickets": 1}
		_:
			return {"gold": 2500, "gems": 140, "stamina": 30, "awakening_orbs": 2, "tickets": 1}


func is_daily_chest_claimed(threshold: int) -> bool:
	return bool(daily_chests_claimed.get(str(threshold), false))


func can_claim_daily_chest(threshold: int) -> bool:
	return not is_daily_chest_claimed(threshold) and daily_activity_points >= threshold


func claim_daily_chest(threshold: int) -> Dictionary:
	if not can_claim_daily_chest(threshold):
		return {"ok": false, "reason": "Need %d Daily Activity Points or already claimed." % threshold}
	var rew := get_daily_chest_rewards(threshold)
	daily_chests_claimed[str(threshold)] = true
	gold += int(rew["gold"])
	gems += int(rew["gems"])
	if int(rew["awakening_orbs"]) > 0:
		add_item("awakening_orb", int(rew["awakening_orbs"]))
	if int(rew["tickets"]) > 0:
		add_item("summon_ticket", int(rew["tickets"]))
	if int(rew["stamina"]) > 0:
		stamina += int(rew["stamina"])
		GameEvents.stamina_changed.emit(stamina, get_max_stamina(), refresh_stamina(-1, false))
	GameEvents.currencies_changed.emit()
	GameEvents.inventory_changed.emit()
	GameEvents.quest_claimed.emit("daily_chest_%d" % threshold)
	save_now()
	rew["ok"] = true
	return rew


func _sync_stateful_quests() -> void:
	var boss_cnt := get_chapter_bosses_cleared_count()
	var star_cnt := get_total_campaign_stars()
	var hero_cnt := owned_heroes.size()
	var max_chain := int(stats_counters.get("max_orb_chain", 0))
	var best_raid := get_highest_raid_damage()
	var total_t := 0
	for hid in owned_heroes.keys():
		total_t += int(owned_heroes[hid].get("transcendence", 0))
	var mythic_cnt := 0
	for uid in owned_relics.keys():
		var rd := DataRegistry.get_relic(str(owned_relics[uid].get("relic_id", "")))
		if rd != null and rd.rarity == RpgTypes.RelicRarity.MYTHIC:
			mythic_cnt += 1
	for q in DataRegistry.quest_list:
		var val := -1
		match q.trigger_type:
			RpgTypes.QuestTrigger.CLEAR_CHAPTER_BOSS:
				val = boss_cnt
			RpgTypes.QuestTrigger.EARN_CAMPAIGN_STARS:
				val = star_cnt
			RpgTypes.QuestTrigger.COLLECT_HEROES:
				val = hero_cnt
			RpgTypes.QuestTrigger.ACHIEVE_ORB_CHAIN:
				val = max_chain
			RpgTypes.QuestTrigger.CLEAR_TOWER_FLOOR:
				val = tower_highest_floor
			RpgTypes.QuestTrigger.COMPLETE_RAID:
				if q.target_count >= 1000:
					val = best_raid
			RpgTypes.QuestTrigger.TRANSCEND_HERO:
				val = maxi(total_t, int(stats_counters.get("heroes_transcended", 0)))
			RpgTypes.QuestTrigger.CRAFT_MYTHIC_RELIC:
				val = maxi(mythic_cnt, int(stats_counters.get("mythic_relics_crafted", 0)))
		if val >= 0:
			var cur := int(quest_progress.get(q.id, 0))
			var updated := mini(q.target_count, maxi(cur, val))
			if updated != cur:
				quest_progress[q.id] = updated
				GameEvents.quest_progress_updated.emit(q.id)


func record_quest_trigger(trigger_type: int, amount: int = 1) -> void:
	if amount <= 0:
		return
	for q in DataRegistry.quest_list:
		if q.trigger_type == trigger_type:
			var cur := int(quest_progress.get(q.id, 0))
			var updated := mini(q.target_count, cur + amount)
			if updated != cur:
				quest_progress[q.id] = updated
				GameEvents.quest_progress_updated.emit(q.id)


func get_quest_progress(quest_id: String) -> int:
	return int(quest_progress.get(quest_id, 0))


func is_quest_claimed(quest_id: String) -> bool:
	return bool(quest_claimed.get(quest_id, false))


func can_claim_quest(quest_id: String) -> bool:
	var q := DataRegistry.get_quest(quest_id)
	if q == null or is_quest_claimed(quest_id):
		return false
	return get_quest_progress(quest_id) >= q.target_count


func get_claimable_quest_count(category_filter: String = "") -> int:
	var count := 0
	for q in DataRegistry.quest_list:
		if not category_filter.is_empty() and q.category != category_filter:
			continue
		if can_claim_quest(q.id):
			count += 1
	if category_filter.is_empty() or category_filter == "daily":
		for th in [25, 50, 75, 100]:
			if can_claim_daily_chest(th):
				count += 1
	return count


func get_achievement_points_summary() -> Dictionary:
	var earned_pts := 0
	var total_pts := 0
	var claimed_cnt := 0
	var total_cnt := 0
	for q in DataRegistry.quest_list:
		if q.category == "achievement":
			total_cnt += 1
			total_pts += q.achievement_points
			if is_quest_claimed(q.id):
				claimed_cnt += 1
				earned_pts += q.achievement_points
	return {
		"earned_points": earned_pts,
		"total_points": total_pts,
		"claimed_count": claimed_cnt,
		"total_count": total_cnt,
	}


func claim_quest(quest_id: String) -> Dictionary:
	if not can_claim_quest(quest_id):
		return {"ok": false, "reason": "Quest not ready or already claimed."}
	var q := DataRegistry.get_quest(quest_id)
	quest_claimed[quest_id] = true
	gems += q.reward_gems
	gold += q.reward_gold
	if q.reward_exp_tomes > 0:
		add_item("exp_tome", q.reward_exp_tomes)
	if q.reward_relic_dust > 0:
		add_item("relic_dust", q.reward_relic_dust)
	if q.reward_awakening_orbs > 0:
		add_item("awakening_orb", q.reward_awakening_orbs)
	if q.reward_meridian_cores > 0:
		add_item("meridian_core", q.reward_meridian_cores)
	if q.reward_tickets > 0:
		add_item("summon_ticket", q.reward_tickets)
	if q.reward_essence_element >= 0 and q.reward_essence_count > 0:
		add_item(RpgTypes.essence_item_id(q.reward_essence_element), q.reward_essence_count)
	if q.reward_stamina > 0:
		stamina += q.reward_stamina
		GameEvents.stamina_changed.emit(stamina, get_max_stamina(), refresh_stamina(-1, false))
	if not q.reward_hero_id.is_empty() and DataRegistry.get_hero(q.reward_hero_id) != null:
		if not is_hero_owned(q.reward_hero_id):
			_grant_hero_internal(q.reward_hero_id, q.reward_hero_shards, int(Time.get_unix_time_from_system()))
			GameEvents.hero_unlocked.emit(q.reward_hero_id)
		else:
			owned_heroes[q.reward_hero_id]["shards"] = int(owned_heroes[q.reward_hero_id]["shards"]) + maxi(20, q.reward_hero_shards)
			GameEvents.hero_updated.emit(q.reward_hero_id)

	if q.category == "daily":
		daily_activity_points += maxi(10, q.daily_points)
		stats_counters["daily_missions_claimed"] = int(stats_counters.get("daily_missions_claimed", 0)) + 1
		record_quest_trigger(RpgTypes.QuestTrigger.COMPLETE_DAILY_MISSION, 1)

	_sync_stateful_quests()
	GameEvents.currencies_changed.emit()
	GameEvents.inventory_changed.emit()
	GameEvents.quest_claimed.emit(quest_id)
	save_now()
	return {
		"ok": true,
		"gems": q.reward_gems,
		"gold": q.reward_gold,
		"exp_tomes": q.reward_exp_tomes,
		"relic_dust": q.reward_relic_dust,
		"awakening_orbs": q.reward_awakening_orbs,
		"meridian_cores": q.reward_meridian_cores,
		"tickets": q.reward_tickets,
		"stamina": q.reward_stamina,
		"daily_points": q.daily_points if q.category == "daily" else 0,
	}


# ---------------- SUPPLY SHOP (DETERMINISTIC GAMEPLAY EXCHANGE) ----------------

func get_shop_remaining_stock(item_id: String) -> int:
	var item := DataRegistry.get_shop_item(item_id)
	if item == null:
		return 0
	if item.stock_limit <= 0:
		return 999
	return maxi(0, item.stock_limit - int(shop_purchases.get(item_id, 0)))


func buy_shop_item(item_id: String) -> Dictionary:
	var item := DataRegistry.get_shop_item(item_id)
	if item == null:
		return {"ok": false, "reason": "Item not found."}
	if item.stock_limit > 0 and get_shop_remaining_stock(item_id) <= 0:
		return {"ok": false, "reason": "Out of stock."}

	match item.currency:
		"gold":
			if gold < item.price:
				return {"ok": false, "reason": "Need %d Gold." % item.price}
			gold -= item.price
		"rift_tokens":
			if rift_tokens < item.price:
				return {"ok": false, "reason": "Need %d Rift Tokens." % item.price}
			rift_tokens -= item.price
		"echoes":
			if starlight_echoes < item.price:
				return {"ok": false, "reason": "Need %d Starlight Echoes." % item.price}
			starlight_echoes -= item.price
		"gems":
			if gems < item.price:
				return {"ok": false, "reason": "Need %d earned Astral Gems." % item.price}
			gems -= item.price
		_:
			return {"ok": false, "reason": "Invalid currency."}

	shop_purchases[item_id] = int(shop_purchases.get(item_id, 0)) + 1

	match item.grant_type:
		"item":
			add_item(item.grant_id, item.grant_amount)
		"stamina":
			stamina += item.grant_amount
			GameEvents.stamina_changed.emit(stamina, get_max_stamina(), refresh_stamina(-1, false))
		"relic":
			for _i in range(maxi(1, item.grant_amount)):
				_add_relic_internal(item.grant_id)
			GameEvents.relic_inventory_changed.emit()
		"hero_shards":
			if owned_heroes.has(item.grant_id):
				owned_heroes[item.grant_id]["shards"] = int(owned_heroes[item.grant_id]["shards"]) + item.grant_amount
				GameEvents.hero_updated.emit(item.grant_id)
			else:
				_grant_hero_internal(item.grant_id, item.grant_amount, int(Time.get_unix_time_from_system()))
				GameEvents.hero_unlocked.emit(item.grant_id)

	record_quest_trigger(RpgTypes.QuestTrigger.SHOP_PURCHASE, 1)
	GameEvents.currencies_changed.emit()
	GameEvents.shop_purchased.emit(item_id)
	save_now()
	return {"ok": true, "item_name": item.display_name}


# ---------------- SETTINGS ----------------

func update_setting(key: String, value: Variant) -> void:
	settings[key] = value
	GameEvents.settings_changed.emit()
	save_now()


# ---------------- INTERNAL HELPERS ----------------

func _grant_hero_internal(hero_id: String, bonus_shards: int, acquired_ts: int = -1) -> void:
	var bp := DataRegistry.get_hero(hero_id)
	if bp == null:
		return
	var ts := int(Time.get_unix_time_from_system()) if acquired_ts < 0 else acquired_ts
	owned_heroes[hero_id] = {
		"id": hero_id,
		"level": 1,
		"exp": 0,
		"stars": bp.base_stars,
		"transcendence": 0,
		"shards": bonus_shards,
		"acquired_unix": ts,
		"copies_obtained": 1,
		"skill_levels": [1, 1, 1],
		"equipped_relics": {
			"weapon": "",
			"armor": "",
			"charm": "",
		},
	}


func _normalize_hero_instance(hero_id: String, raw: Dictionary) -> Dictionary:
	var bp := DataRegistry.get_hero(hero_id)
	var base_stars := bp.base_stars if bp != null else 2
	var s_levels: Array = raw.get("skill_levels", [1, 1, 1])
	while s_levels.size() < 3:
		s_levels.append(1)
	var eq_raw: Dictionary = raw.get("equipped_relics", {})
	return {
		"id": hero_id,
		"level": clampi(int(raw.get("level", 1)), 1, MAX_HERO_LEVEL),
		"exp": maxi(0, int(raw.get("exp", 0))),
		"stars": clampi(int(raw.get("stars", base_stars)), 1, MAX_HERO_STARS),
		"transcendence": clampi(int(raw.get("transcendence", 0)), 0, MAX_TRANSCENDENCE),
		"shards": maxi(0, int(raw.get("shards", 0))),
		"acquired_unix": int(raw.get("acquired_unix", created_unix)),
		"copies_obtained": maxi(1, int(raw.get("copies_obtained", 1))),
		"skill_levels": [
			clampi(int(s_levels[0]), 1, MAX_SKILL_LEVEL),
			clampi(int(s_levels[1]), 1, MAX_SKILL_LEVEL),
			clampi(int(s_levels[2]), 1, MAX_SKILL_LEVEL),
		],
		"equipped_relics": {
			"weapon": str(eq_raw.get("weapon", "")),
			"armor": str(eq_raw.get("armor", "")),
			"charm": str(eq_raw.get("charm", "")),
		},
	}


func _add_relic_internal(relic_id: String) -> Dictionary:
	if DataRegistry.get_relic(relic_id) == null:
		return {}
	var uid := "rel_%d" % next_relic_uid
	next_relic_uid += 1
	var inst := {
		"uid": uid,
		"relic_id": relic_id,
		"level": 0,
		"equipped_by": "",
	}
	owned_relics[uid] = inst
	return inst


func _apply_hero_exp(hero_id: String, exp_amount: int) -> int:
	if not owned_heroes.has(hero_id) or exp_amount <= 0:
		return 0
	var inst: Dictionary = owned_heroes[hero_id]
	var lvl := int(inst["level"])
	var cur_exp := int(inst["exp"]) + exp_amount
	var gained := 0
	while lvl < MAX_HERO_LEVEL and cur_exp >= get_hero_exp_needed(lvl):
		cur_exp -= get_hero_exp_needed(lvl)
		lvl += 1
		gained += 1
	if lvl >= MAX_HERO_LEVEL:
		cur_exp = 0
	inst["level"] = lvl
	inst["exp"] = cur_exp
	owned_heroes[hero_id] = inst
	return gained


func _slot_key_from_enum(slot_enum: int) -> String:
	match slot_enum:
		RpgTypes.RelicSlot.WEAPON:
			return "weapon"
		RpgTypes.RelicSlot.ARMOR:
			return "armor"
		_:
			return "charm"


func _emit_full_refresh() -> void:
	GameEvents.currencies_changed.emit()
	GameEvents.inventory_changed.emit()
	GameEvents.relic_inventory_changed.emit()
	GameEvents.squad_changed.emit(active_squad)
	GameEvents.settings_changed.emit()
	GameEvents.stamina_changed.emit(stamina, get_max_stamina(), refresh_stamina(-1, false))
