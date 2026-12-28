class_name OrbBattleEngine
extends RefCounted
## Complete Original Orb-Matching Tactical Anime RPG Combat Engine ("Meridian Resonance Combat").
## Unifies:
## - Interactive 6x5 Energy-Orb Board (matching, special Resonance Cores, cascades, Rift Hazards)
## - Vanguard Attack Calculations (Elemental orb scaling, Chain Multiplier, Elemental Convergence,
##   Elemental Affinity Wheel, Defense mitigation, Critical Hits, Vanguard Passives)
## - Free-Action Vanguard Active Skills & Awakening Ultimates (with Elemental Orb Conversion)
## - Shared Team Ability: MERIDIAN OVERDRIVE (Team Link Gauge 0..100%)
## - 3-Phase Boss Transitions (Phase 1 -> Phase 2 Resonance Surge -> Phase 3 Eclipse Overdrive)
##   corrupting board orbs into Rift-Locked Hazards that players purify for bonus shatter damage
## - Enemy Countdown Turns (CD timers, Stun freeze, Chill delay, Taunt enforcement, Burn DoT)
## - Multi-wave progression, Victory/Defeat & 3-Star Rating, and Smart Auto-Battle Tactical AI

const TEAM_LINK_MAX: int = 100

var stage: StageData = null
var board: OrbBoard = OrbBoard.new()
var player_units: Array[BattleUnit] = []
var enemy_units: Array[BattleUnit] = []
var current_wave_index: int = 0
var total_waves: int = 1
var player_turns_taken: int = 0
var enemies_defeated_count: int = 0
var team_link_gauge: int = 0
var max_chain_achieved: int = 0
var total_hazards_purified: int = 0
var transformations_triggered: int = 0
var overdrives_triggered: int = 0
var squad_synergy: Dictionary = {}
var active_mutator_id: String = ""
var total_raid_damage: int = 0
var is_finished: bool = false
var player_won: bool = false
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func setup_encounter(stage_data: StageData, squad_ids: PackedStringArray, custom_rng: RandomNumberGenerator = null) -> bool:
	if stage_data == null or squad_ids.is_empty():
		return false
	stage = stage_data
	rng = custom_rng if custom_rng != null else RandomNumberGenerator.new()
	if custom_rng == null:
		rng.randomize()

	player_units.clear()
	enemy_units.clear()
	current_wave_index = 0
	total_waves = maxi(1, stage.waves.size())
	player_turns_taken = 0
	enemies_defeated_count = 0
	team_link_gauge = 25
	max_chain_achieved = 0
	total_hazards_purified = 0
	transformations_triggered = 0
	overdrives_triggered = 0
	active_mutator_id = stage.mutator_id
	total_raid_damage = 0
	squad_synergy = EndgameSystem.compute_squad_synergy(squad_ids)
	is_finished = false
	player_won = false

	var hp_mult := float(squad_synergy.get("hp_mult", 1.0))
	var atk_mult := float(squad_synergy.get("atk_mult", 1.0))
	var def_mult := float(squad_synergy.get("def_mult", 1.0))
	var crit_bonus := float(squad_synergy.get("crit_bonus", 0.0))
	var start_energy_syn := int(squad_synergy.get("start_energy_bonus", 0))

	var squad_elements: Array[int] = []
	for i in range(squad_ids.size()):
		var hid := squad_ids[i]
		var bp := DataRegistry.get_hero(hid)
		if bp == null:
			continue
		var inst := GameState.get_hero_instance(hid)
		var stats := GameState.get_hero_stats(hid)
		var u := BattleUnit.new()
		u.uid = "p_%d_%s" % [i, hid]
		u.source_id = hid
		u.display_name = bp.display_name
		u.title = bp.title
		u.is_player = true
		u.is_boss = false
		u.slot_index = i
		u.element = bp.element
		u.portrait_path = bp.portrait_path
		u.accent_color = bp.accent_color
		u.level = int(inst.get("level", 1))
		u.stars = int(inst.get("stars", bp.base_stars))
		u.transcendence_rank = clampi(int(inst.get("transcendence", 0)), 0, GameState.MAX_TRANSCENDENCE)
		u.max_hp = maxi(100, int(round(float(stats["hp"]) * hp_mult)))
		u.current_hp = u.max_hp
		u.base_atk = maxi(15, int(round(float(stats["atk"]) * atk_mult)))
		u.base_def = maxi(10, int(round(float(stats["def"]) * def_mult)))
		u.base_spd = int(stats["spd"])
		u.crit_rate = clampf(float(stats["crit_rate"]) + crit_bonus, 0.05, 0.95)
		u.crit_dmg = float(stats["crit_dmg"])
		# T1 Transcendence Perk: +35 Starting Awakening Energy
		u.energy = mini(u.max_energy, 35 + start_energy_syn + (35 if u.transcendence_rank >= 1 else 0))
		# T5 Apex Transcendence Perk: Permanent 20% Max HP Battle-Start Barrier Shield
		if u.transcendence_rank >= 5:
			u.shield_hp = maxi(100, int(round(float(u.max_hp) * 0.20)))
			u.add_or_refresh_status(RpgTypes.StatusEffectType.SHIELD, 99, 0.0)
		u.basic_skill = DataRegistry.get_skill(bp.basic_skill_id)
		u.active_skill = DataRegistry.get_skill(bp.active_skill_id)
		u.ultimate_skill = DataRegistry.get_skill(bp.ultimate_skill_id)
		var slv: Array = inst.get("skill_levels", [1, 1, 1])
		u.skill_levels = [int(slv[0]), int(slv[1]), int(slv[2])]
		player_units.append(u)
		if not squad_elements.has(bp.element):
			squad_elements.append(bp.element)

	if player_units.is_empty():
		return false

	board.initialize(rng, squad_elements)
	_spawn_wave(0)
	return not enemy_units.is_empty()


func get_squad_elements() -> Array[int]:
	var out: Array[int] = []
	for p in get_alive_players():
		if not out.has(p.element):
			out.append(p.element)
	return out


func _spawn_wave(wave_idx: int) -> void:
	enemy_units.clear()
	current_wave_index = wave_idx
	if stage == null or wave_idx < 0 or wave_idx >= stage.waves.size():
		return
	var wave_ids: Array = stage.waves[wave_idx]
	for i in range(wave_ids.size()):
		var eid := str(wave_ids[i])
		var bp := DataRegistry.get_enemy(eid)
		if bp == null:
			continue
		var stats := bp.compute_scaled_stats(stage.enemy_level, stage.difficulty_multiplier)
		var u := BattleUnit.new()
		u.uid = "e_%d_%d_%s" % [wave_idx, i, eid]
		u.source_id = eid
		u.display_name = bp.display_name
		u.title = bp.title
		u.is_player = false
		u.is_boss = bp.is_boss
		u.slot_index = i
		u.element = bp.element
		u.portrait_path = bp.portrait_path
		u.accent_color = bp.tint_color
		u.ai_profile = bp.ai_profile
		u.level = stage.enemy_level
		u.max_hp = int(stats["hp"])
		u.current_hp = u.max_hp
		u.base_atk = int(stats["atk"])
		u.base_def = int(stats["def"])
		u.base_spd = int(stats["spd"])
		u.crit_rate = float(stats["crit_rate"])
		u.crit_dmg = float(stats["crit_dmg"])
		u.energy = 25 if bp.is_boss else 0
		u.boss_phase = 1
		u.max_countdown = 3 if bp.is_boss else (2 if u.base_spd >= 100 else 3)
		if active_mutator_id == "fast_cd":
			u.max_countdown = 2
		u.turn_countdown = maxi(1, u.max_countdown - (i % 2))
		if active_mutator_id == "shielded_foes":
			u.shield_hp = maxi(120, int(round(float(u.max_hp) * 0.25)))
			u.add_or_refresh_status(RpgTypes.StatusEffectType.SHIELD, 5, 0.0)
		u.basic_skill = DataRegistry.get_skill(bp.basic_skill_id)
		u.active_skill = DataRegistry.get_skill(bp.active_skill_id)
		u.ultimate_skill = DataRegistry.get_skill(bp.ultimate_skill_id)
		u.enrage_hp_threshold = bp.enrage_hp_threshold
		u.enrage_atk_bonus = bp.enrage_atk_bonus
		enemy_units.append(u)
	if active_mutator_id == "rift_corruption":
		board.corrupt_random_orbs(2)


func get_alive_players() -> Array[BattleUnit]:
	var out: Array[BattleUnit] = []
	for u in player_units:
		if u.is_alive():
			out.append(u)
	return out


func get_alive_enemies() -> Array[BattleUnit]:
	var out: Array[BattleUnit] = []
	for u in enemy_units:
		if u.is_alive():
			out.append(u)
	return out


func can_trigger_team_overdrive() -> bool:
	return not is_finished and team_link_gauge >= TEAM_LINK_MAX and not get_alive_players().is_empty() and not get_alive_enemies().is_empty()


# ==================== 1. PLAYER ORB MOVE & CASCADE ATTACK RESOLUTION ====================

func execute_orb_move(pos_a: Vector2i, pos_b: Vector2i, primary_target: BattleUnit = null) -> Dictionary:
	## Executes one tactical orb swap -> cascades -> Vanguard elemental attacks + Aether healing
	## -> Boss phase transitions -> Enemy countdown turns -> Wave/End evaluation.
	if is_finished:
		return {"ok": false, "reason": "Battle is already finished."}

	var swap_res := board.execute_swap(pos_a, pos_b, get_squad_elements())
	if not bool(swap_res.get("ok", false)):
		return swap_res

	player_turns_taken += 1
	var total_chains := int(swap_res["total_chains"])
	max_chain_achieved = maxi(max_chain_achieved, total_chains)
	var purified := int(swap_res["purified_hazards"])
	total_hazards_purified += purified
	var color_totals: Dictionary = swap_res["color_totals"]
	var convergence := bool(swap_res["elemental_convergence"])
	var specials_trig := int(swap_res["specials_triggered"])

	# Charge shared Team Link Gauge (Meridian Overdrive)
	var raw_link := total_chains * 11 + specials_trig * 9 + purified * 14 + (12 if convergence else 0)
	var link_gain := int(round(float(raw_link) * float(squad_synergy.get("link_charge_mult", 1.0))))
	team_link_gauge = mini(TEAM_LINK_MAX, team_link_gauge + link_gain)

	var chain_step := 0.40 if active_mutator_id == "chain_overload" else 0.25
	var chain_mult := 1.0 + float(maxi(0, total_chains - 1)) * chain_step * float(squad_synergy.get("chain_bonus_mult", 1.0))
	var convergence_mult := 1.20 if convergence else 1.0
	var hazard_bonus_mult := 1.0 + float(purified) * 0.15

	# Tick player start-of-turn cooldowns & Burn DoT cleanly
	var player_burn_events: Array[Dictionary] = []
	for p in get_alive_players():
		if p.active_cooldown > 0:
			p.active_cooldown -= 1
		if p.has_status(RpgTypes.StatusEffectType.SPD_UP):
			p.energy = mini(p.max_energy, p.energy + 8)
		if p.has_status(RpgTypes.StatusEffectType.BURN):
			var b_dmg := maxi(12, int(round(float(p.max_hp) * p.get_status_potency(RpgTypes.StatusEffectType.BURN))))
			p.current_hp = maxi(0, p.current_hp - b_dmg)
			player_burn_events.append({"unit": p, "damage": b_dmg})

	# Aether Orb Healing (OrbColor.AETHER == 5)
	var aether_orbs := int(color_totals.get(OrbBoard.OrbColor.AETHER, 0))
	var heal_events: Array[Dictionary] = []
	if aether_orbs >= 3:
		var alive_p := get_alive_players()
		var avg_atk := 0.0
		for p in alive_p:
			avg_atk += p.get_effective_atk()
		avg_atk = avg_atk / float(maxi(1, alive_p.size()))
		var heal_power := (0.48 + float(aether_orbs - 3) * 0.12) * chain_mult * float(squad_synergy.get("aether_heal_mult", 1.0))
		for p in alive_p:
			var raw_heal := maxi(35, int(round(avg_atk * heal_power * rng.randf_range(0.96, 1.04))))
			p.current_hp = mini(p.max_hp, p.current_hp + raw_heal)
			p.energy = mini(p.max_energy, p.energy + 10)
			heal_events.append({"target": p, "heal": raw_heal})

	# Offensive Vanguard Attacks from matched elemental orbs
	var total_offensive_orbs := 0
	for el in range(5):
		total_offensive_orbs += int(color_totals.get(el, 0))

	var attack_events: Array[Dictionary] = []
	var boss_phase_events: Array[Dictionary] = []
	var chosen_target := _resolve_enemy_target(primary_target)

	for hero in get_alive_players():
		var same_orbs := int(color_totals.get(hero.element, 0))
		var other_orbs := total_offensive_orbs - same_orbs

		# Charge Awakening Energy from orbs (matching element charges rapidly!)
		var raw_energy := same_orbs * 7 + other_orbs * 2 + aether_orbs * 2
		var energy_gain := int(round(float(raw_energy) * (1.15 if active_mutator_id == "fast_cd" else 1.0)))
		hero.energy = mini(hero.max_energy, hero.energy + energy_gain)

		if same_orbs <= 0 and other_orbs < 3:
			continue
		if chosen_target == null or not chosen_target.is_alive():
			chosen_target = _resolve_enemy_target(null)
		if chosen_target == null:
			break

		var orb_power := 0.0
		var match_syn_mult := 1.0
		if same_orbs >= 3:
			orb_power = 0.85 + float(same_orbs - 3) * 0.18 + float(other_orbs) * 0.05
			match_syn_mult = float(squad_synergy.get("matching_orb_mult", 1.0))
		elif same_orbs > 0:
			orb_power = 0.52 + float(same_orbs) * 0.10 + float(other_orbs) * 0.05
		else:
			# Off-element Synergy Strike so every cascade contributes damage!
			orb_power = 0.42 + float(maxi(0, other_orbs - 3)) * 0.06

		var hit := _apply_damage_calculation(
			hero,
			chosen_target,
			hero.element,
			orb_power * chain_mult * convergence_mult * hazard_bonus_mult * match_syn_mult,
			0.05 if same_orbs >= 4 else 0.0
		)
		hit["actor"] = hero
		hit["same_orbs"] = same_orbs
		hit["is_synergy"] = (same_orbs == 0)
		attack_events.append(hit)

		var phase_ev := _check_boss_phase_transition(chosen_target)
		if not phase_ev.is_empty():
			boss_phase_events.append(phase_ev)

	# Tick player buff/debuff durations at end of player phase
	for p in get_alive_players():
		p.tick_status_durations()

	# Check if wave cleared / battle won BEFORE enemy turns
	var wave_check := _check_wave_or_end()
	var enemy_turn_events: Array[Dictionary] = []

	if not bool(wave_check["battle_over"]) and not bool(wave_check["wave_advanced"]):
		enemy_turn_events = _resolve_enemy_phase()
		wave_check = _check_wave_or_end()

	return {
		"ok": true,
		"swap": swap_res,
		"total_chains": total_chains,
		"chain_mult": chain_mult,
		"elemental_convergence": convergence,
		"purified_hazards": purified,
		"link_gain": link_gain,
		"team_link_gauge": team_link_gauge,
		"player_burn_events": player_burn_events,
		"heal_events": heal_events,
		"attack_events": attack_events,
		"boss_phase_events": boss_phase_events,
		"enemy_turn_events": enemy_turn_events,
		"wave_advanced": bool(wave_check["wave_advanced"]),
		"battle_over": bool(wave_check["battle_over"]),
		"player_won": player_won,
	}


# ==================== 2. FREE-ACTION VANGUARD SKILLS & AWAKENING ULTIMATES ====================

func execute_vanguard_skill(actor: BattleUnit, skill: SkillData, primary_target: BattleUnit = null) -> Dictionary:
	## Executes a Vanguard's Active Skill or Awakening Ultimate WITHOUT consuming the turn's orb swap!
	if is_finished or actor == null or skill == null or not actor.is_player or not actor.can_use_skill(skill):
		return {"ok": false, "reason": "Skill not ready."}

	if skill.kind == RpgTypes.SkillKind.ACTIVE and skill.cooldown_turns > 0:
		actor.active_cooldown = skill.cooldown_turns
	if skill.kind == RpgTypes.SkillKind.ULTIMATE:
		actor.energy = maxi(0, actor.energy - skill.energy_cost)
		team_link_gauge = mini(TEAM_LINK_MAX, team_link_gauge + 15)
	else:
		actor.energy = mini(actor.max_energy, actor.energy + skill.energy_gain)
		team_link_gauge = mini(TEAM_LINK_MAX, team_link_gauge + 8)

	var targets := _resolve_skill_targets(actor, skill, primary_target)
	if targets.is_empty():
		return {"ok": false, "reason": "No valid targets."}

	var skill_lvl := actor.get_skill_level(skill)
	var scaled_power := skill.get_scaled_power(skill_lvl)
	var scaled_heal := skill.get_scaled_heal(skill_lvl)
	var scaled_shield := skill.get_scaled_shield(skill_lvl)

	var events: Array[Dictionary] = []
	var boss_phase_events: Array[Dictionary] = []
	var total_dmg := 0

	for tgt in targets:
		var ev: Dictionary = {
			"target": tgt,
			"damage": 0,
			"heal": 0,
			"shield_granted": 0,
			"is_crit": false,
			"elem_mult": 1.0,
			"status_applied": RpgTypes.StatusEffectType.NONE,
			"cleansed": 0,
			"killed": false,
		}

		if scaled_power > 0.0 and not tgt.is_player:
			var hit := _apply_damage_calculation(actor, tgt, skill.element, scaled_power, skill.bonus_crit_chance)
			ev["damage"] = hit["damage"]
			ev["is_crit"] = hit["is_crit"]
			ev["elem_mult"] = hit["elem_mult"]
			ev["killed"] = hit["killed"]
			total_dmg += int(hit["damage"])
			var p_ev := _check_boss_phase_transition(tgt)
			if not p_ev.is_empty():
				boss_phase_events.append(p_ev)

		if skill.cleanse_debuffs and tgt.is_player and tgt.is_alive():
			ev["cleansed"] = tgt.cleanse_debuffs()

		if scaled_heal > 0.0 and tgt.is_player and tgt.is_alive():
			var heal_amt := maxi(30, int(round(actor.get_effective_atk() * scaled_heal * rng.randf_range(0.96, 1.04))))
			tgt.current_hp = mini(tgt.max_hp, tgt.current_hp + heal_amt)
			ev["heal"] = heal_amt

		if scaled_shield > 0.0 and tgt.is_player and tgt.is_alive():
			var sh := maxi(50, int(round(actor.get_effective_atk() * scaled_shield)))
			tgt.shield_hp = maxi(tgt.shield_hp, sh)
			tgt.add_or_refresh_status(RpgTypes.StatusEffectType.SHIELD, maxi(2, skill.status_duration), 0.0)
			ev["shield_granted"] = sh

		if skill.status_effect != RpgTypes.StatusEffectType.NONE and tgt.is_alive():
			var is_buff := RpgTypes.status_is_buff(skill.status_effect)
			if (is_buff and tgt.is_player) or (not is_buff and not tgt.is_player):
				if rng.randf() <= skill.status_chance:
					tgt.add_or_refresh_status(skill.status_effect, skill.status_duration, skill.status_potency)
					ev["status_applied"] = skill.status_effect
					# Strategic Chill effect delays enemy attack countdown by +1 turn!
					if skill.status_effect == RpgTypes.StatusEffectType.CHILL and not tgt.is_player:
						tgt.turn_countdown += 1

		if skill.ally_energy_grant > 0 and tgt.is_player and tgt.is_alive():
			tgt.energy = mini(tgt.max_energy, tgt.energy + skill.ally_energy_grant)

		events.append(ev)

	# Life steal
	var ls_heal := 0
	if skill.life_steal_ratio > 0.0 and total_dmg > 0 and actor.is_alive():
		ls_heal = maxi(20, int(round(float(total_dmg) * skill.life_steal_ratio)))
		actor.current_hp = mini(actor.max_hp, actor.current_hp + ls_heal)

	# Ultimate Bonus: First Ultimate triggers permanent MERIDIAN ASCENSION TRANSFORMATION (+20% ATK, +15% Crit)!
	var transformed_now := false
	var converted_orbs: Array[Vector2i] = []
	if skill.kind == RpgTypes.SkillKind.ULTIMATE:
		if not actor.is_awakened_form:
			actor.is_awakened_form = true
			transformed_now = true
			transformations_triggered += 1
			converted_orbs = board.convert_random_orbs_to_color(actor.element, 3)
		else:
			converted_orbs = board.convert_random_orbs_to_color(actor.element, 2)
		if skill.ally_energy_grant > 0 and skill.target_scope == RpgTypes.TargetScope.ALL_ENEMIES:
			for al in get_alive_players():
				al.energy = mini(al.max_energy, al.energy + skill.ally_energy_grant)

	var wave_check := _check_wave_or_end()
	return {
		"ok": true,
		"actor": actor,
		"skill": skill,
		"events": events,
		"life_steal_heal": ls_heal,
		"transformed_now": transformed_now,
		"converted_orbs": converted_orbs,
		"boss_phase_events": boss_phase_events,
		"wave_advanced": bool(wave_check["wave_advanced"]),
		"battle_over": bool(wave_check["battle_over"]),
		"player_won": player_won,
	}


# ==================== 3. SHARED TEAM ABILITY: MERIDIAN OVERDRIVE ====================

func execute_team_overdrive() -> Dictionary:
	## Synchronized 3-Vanguard Team Ability unlocked at 100% Team Link Gauge:
	## - Grants squad ATK+ (2 turns) & +25 Energy
	## - Purifies all Rift-Locked hazards on the board & converts 3 orbs to Lead Vanguard's element
	## - Deals synchronized multi-element combo damage across ALL enemies!
	if not can_trigger_team_overdrive():
		return {"ok": false, "reason": "Meridian Link Gauge must be 100%."}

	team_link_gauge = 0
	overdrives_triggered += 1
	var alive_p := get_alive_players()
	var alive_e := get_alive_enemies()

	var combined_atk := 0.0
	for p in alive_p:
		p.add_or_refresh_status(RpgTypes.StatusEffectType.ATK_UP, 2, 0.30)
		p.energy = mini(p.max_energy, p.energy + 25)
		combined_atk += p.get_effective_atk()

	var purified_count := board.clear_all_hazards()
	total_hazards_purified += purified_count
	var lead := alive_p[0]
	var converted := board.convert_random_orbs_to_color(lead.element, 3)

	var hit_events: Array[Dictionary] = []
	var boss_phase_events: Array[Dictionary] = []
	for e in alive_e:
		var def_mit := 100.0 / (100.0 + e.get_effective_def())
		var elem_mult := RpgTypes.get_element_multiplier(lead.element, e.element)
		var dmg := maxi(40, int(round(combined_atk * 0.92 * def_mit * elem_mult * rng.randf_range(0.96, 1.06))))
		var absorbed := mini(e.shield_hp, dmg)
		e.shield_hp -= absorbed
		e.current_hp = maxi(0, e.current_hp - (dmg - absorbed))
		if stage != null and stage.is_raid:
			total_raid_damage += dmg
		var killed := not e.is_alive()
		if killed:
			enemies_defeated_count += 1
		else:
			var p_ev := _check_boss_phase_transition(e)
			if not p_ev.is_empty():
				boss_phase_events.append(p_ev)
		hit_events.append({
			"target": e,
			"damage": dmg,
			"elem_mult": elem_mult,
			"is_crit": true,
			"killed": killed,
		})

	var wave_check := _check_wave_or_end()
	return {
		"ok": true,
		"lead_unit": lead,
		"purified_count": purified_count,
		"converted_orbs": converted,
		"hit_events": hit_events,
		"boss_phase_events": boss_phase_events,
		"wave_advanced": bool(wave_check["wave_advanced"]),
		"battle_over": bool(wave_check["battle_over"]),
		"player_won": player_won,
	}


# ==================== 4. BOSS PHASES & ENEMY COUNTDOWN TURNS ====================

func _check_boss_phase_transition(unit: BattleUnit) -> Dictionary:
	if unit == null or not unit.is_boss or not unit.is_alive():
		return {}
	var ratio := unit.get_hp_ratio()
	var new_phase := unit.boss_phase
	var banner := ""
	var corrupt_count := 0

	if unit.boss_phase < 3 and ratio <= 0.35:
		new_phase = 3
		unit.is_enraged = true
		unit.max_countdown = 2
		unit.turn_countdown = mini(unit.turn_countdown, 1)
		unit.energy = mini(unit.max_energy, unit.energy + 50)
		corrupt_count = 3
		banner = "⚠ PHASE 3: %s — ECLIPSE OVERDRIVE! (3 Rift Hazards!)" % unit.display_name.to_upper()
	elif unit.boss_phase < 2 and ratio <= 0.65:
		new_phase = 2
		unit.is_enraged = true
		unit.energy = mini(unit.max_energy, unit.energy + 35)
		corrupt_count = 2
		banner = "⚠ PHASE 2: %s — RESONANCE SURGE! (2 Rift Hazards!)" % unit.display_name.to_upper()

	if new_phase != unit.boss_phase:
		unit.boss_phase = new_phase
		var corrupted_cells := board.corrupt_random_orbs(corrupt_count)
		return {
			"boss": unit,
			"phase": new_phase,
			"banner": banner,
			"corrupted_cells": corrupted_cells,
		}
	return {}


func _resolve_enemy_phase() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for enemy in get_alive_enemies():
		if get_alive_players().is_empty():
			break

		# Burn DoT ticks on enemies
		if enemy.has_status(RpgTypes.StatusEffectType.BURN):
			var burn_dmg := maxi(15, int(round(float(enemy.max_hp) * enemy.get_status_potency(RpgTypes.StatusEffectType.BURN))))
			enemy.current_hp = maxi(0, enemy.current_hp - burn_dmg)
			if stage != null and stage.is_raid:
				total_raid_damage += burn_dmg
			events.append({"actor": enemy, "kind": "burn", "damage": burn_dmg, "killed": not enemy.is_alive()})
			if not enemy.is_alive():
				enemies_defeated_count += 1
				continue

		# Stun freezes countdown & skips turn
		if enemy.has_status(RpgTypes.StatusEffectType.STUN):
			enemy.tick_status_durations()
			events.append({"actor": enemy, "kind": "stunned"})
			continue

		if enemy.active_cooldown > 0:
			enemy.active_cooldown -= 1

		enemy.turn_countdown -= 1
		if enemy.turn_countdown > 0:
			enemy.tick_status_durations()
			continue

		# Countdown reached 0 -> Enemy Acts!
		enemy.turn_countdown = enemy.max_countdown
		var sk := _pick_enemy_skill(enemy)
		if sk.kind == RpgTypes.SkillKind.ACTIVE and sk.cooldown_turns > 0:
			enemy.active_cooldown = sk.cooldown_turns
		if sk.kind == RpgTypes.SkillKind.ULTIMATE:
			enemy.energy = maxi(0, enemy.energy - sk.energy_cost)
		else:
			enemy.energy = mini(enemy.max_energy, enemy.energy + sk.energy_gain)

		var targets := _resolve_skill_targets(enemy, sk, null)
		var hazard_amp := 1.0 + float(board.count_rift_hazards()) * 0.10 if sk.kind == RpgTypes.SkillKind.ULTIMATE else 1.0
		var sub_hits: Array[Dictionary] = []

		for tgt in targets:
			if sk.power_multiplier > 0.0 and tgt.is_player:
				var hit := _apply_damage_calculation(enemy, tgt, sk.element, sk.power_multiplier * hazard_amp, sk.bonus_crit_chance)
				if sk.status_effect != RpgTypes.StatusEffectType.NONE and not RpgTypes.status_is_buff(sk.status_effect) and tgt.is_alive():
					if rng.randf() <= sk.status_chance:
						tgt.add_or_refresh_status(sk.status_effect, sk.status_duration, sk.status_potency)
						hit["status_applied"] = sk.status_effect
				sub_hits.append(hit)
			elif sk.heal_multiplier > 0.0 and not tgt.is_player and tgt.is_alive():
				var h_amt := maxi(30, int(round(enemy.get_effective_atk() * sk.heal_multiplier)))
				tgt.current_hp = mini(tgt.max_hp, tgt.current_hp + h_amt)
				sub_hits.append({"target": tgt, "heal": h_amt})

		# Bosses in Phase 2/3 can corrupt 1 orb on Ultimate!
		var boss_corrupted: Array[Vector2i] = []
		if enemy.is_boss and sk.kind == RpgTypes.SkillKind.ULTIMATE:
			boss_corrupted = board.corrupt_random_orbs(1)

		enemy.tick_status_durations()
		events.append({
			"actor": enemy,
			"kind": "skill",
			"skill": sk,
			"hits": sub_hits,
			"corrupted_cells": boss_corrupted,
		})
	return events


func _pick_enemy_skill(enemy: BattleUnit) -> SkillData:
	if enemy.can_use_skill(enemy.ultimate_skill):
		return enemy.ultimate_skill
	if enemy.can_use_skill(enemy.active_skill):
		if enemy.active_skill.heal_multiplier > 0.0 and enemy.active_skill.power_multiplier <= 0.0:
			var needs_heal := false
			for e in get_alive_enemies():
				if e.get_hp_ratio() < 0.72:
					needs_heal = true
					break
			if needs_heal:
				return enemy.active_skill
		else:
			return enemy.active_skill
	return enemy.basic_skill


# ==================== 5. SHARED DAMAGE MATH, TARGETING & AUTO-BATTLE AI ====================

func _apply_damage_calculation(attacker: BattleUnit, defender: BattleUnit, attack_element: int, power_mult: float, bonus_crit: float) -> Dictionary:
	var elem_mult := RpgTypes.get_element_multiplier(attack_element, defender.element)
	var crit_chance := attacker.get_effective_crit_rate(bonus_crit)
	var is_crit := rng.randf() < crit_chance
	var crit_mult := attacker.crit_dmg if is_crit else 1.0
	var def_mit := 100.0 / (100.0 + defender.get_effective_def())
	var passive_bonus := 1.15 if (attacker.source_id == "kaelen_voss" and defender.has_status(RpgTypes.StatusEffectType.ARMOR_BREAK)) else 1.0
	var mutator_mult := 1.25 if (active_mutator_id == "solar_surge" and attacker.is_player and (attack_element == RpgTypes.Element.SOLAR or attack_element == RpgTypes.Element.PYRO)) else 1.0
	var phase_mult := 1.18 if (attacker.is_boss and attacker.boss_phase == 3) else (1.08 if (attacker.is_boss and attacker.boss_phase == 2) else 1.0)
	var variance := rng.randf_range(0.95, 1.05)

	var raw_dmg := attacker.get_effective_atk() * power_mult * def_mit * elem_mult * crit_mult * passive_bonus * mutator_mult * phase_mult * variance
	var final_dmg := maxi(10, int(round(raw_dmg)))

	var absorbed := mini(defender.shield_hp, final_dmg)
	defender.shield_hp -= absorbed
	var hp_dmg := final_dmg - absorbed
	defender.current_hp = maxi(0, defender.current_hp - hp_dmg)
	defender.energy = mini(defender.max_energy, defender.energy + 10)
	if stage != null and stage.is_raid and not defender.is_player:
		total_raid_damage += final_dmg

	var killed := not defender.is_alive()
	if killed and not defender.is_player:
		enemies_defeated_count += 1

	return {
		"target": defender,
		"damage": final_dmg,
		"shield_absorbed": absorbed,
		"is_crit": is_crit,
		"elem_mult": elem_mult,
		"killed": killed,
	}


func _resolve_enemy_target(preferred: BattleUnit) -> BattleUnit:
	var alive := get_alive_enemies()
	if alive.is_empty():
		return null
	if preferred != null and preferred.is_alive() and alive.has(preferred):
		return preferred
	return alive[0]


func _resolve_skill_targets(actor: BattleUnit, skill: SkillData, preferred: BattleUnit) -> Array[BattleUnit]:
	var allies := get_alive_players() if actor.is_player else get_alive_enemies()
	var foes := get_alive_enemies() if actor.is_player else get_alive_players()
	var result: Array[BattleUnit] = []
	match skill.target_scope:
		RpgTypes.TargetScope.ALL_ENEMIES:
			return foes
		RpgTypes.TargetScope.ALL_ALLIES:
			return allies
		RpgTypes.TargetScope.SELF_ONLY:
			result.append(actor)
			return result
		RpgTypes.TargetScope.SINGLE_ALLY:
			if preferred != null and preferred.is_alive() and preferred.is_player == actor.is_player:
				result.append(preferred)
				return result
			if allies.is_empty():
				result.append(actor)
				return result
			allies.sort_custom(func(a: BattleUnit, b: BattleUnit) -> bool: return a.get_hp_ratio() < b.get_hp_ratio())
			result.append(allies[0])
			return result
		_:
			var taunters: Array[BattleUnit] = []
			for f in foes:
				if f.has_status(RpgTypes.StatusEffectType.TAUNT):
					taunters.append(f)
			if not taunters.is_empty():
				result.append(taunters[0])
				return result
			if preferred != null and preferred.is_alive() and preferred.is_player != actor.is_player:
				result.append(preferred)
				return result
			if not foes.is_empty():
				result.append(foes[0])
			return result


func _check_wave_or_end() -> Dictionary:
	var alive_p := get_alive_players()
	if alive_p.is_empty():
		is_finished = true
		player_won = (stage != null and stage.is_raid and total_raid_damage > 0)
		return {"wave_advanced": false, "battle_over": true}

	var alive_e := get_alive_enemies()
	if alive_e.is_empty():
		if current_wave_index + 1 < total_waves:
			_spawn_wave(current_wave_index + 1)
			board.clear_all_hazards()
			if active_mutator_id == "rift_corruption":
				board.corrupt_random_orbs(2)
			for p in alive_p:
				p.current_hp = mini(p.max_hp, p.current_hp + int(round(float(p.max_hp) * 0.12)))
				p.energy = mini(p.max_energy, p.energy + 15)
			return {"wave_advanced": true, "battle_over": false}
		else:
			is_finished = true
			player_won = true
			return {"wave_advanced": false, "battle_over": true}

	if stage != null and stage.is_raid and player_turns_taken >= stage.raid_turn_limit:
		is_finished = true
		player_won = true
		return {"wave_advanced": false, "battle_over": true}

	return {"wave_advanced": false, "battle_over": false}


func evaluate_stars() -> int:
	if not player_won or stage == null:
		return 0
	var stars := 1
	var fallen := 0
	for p in player_units:
		if not p.is_alive():
			fallen += 1
	if fallen == 0:
		stars += 1
	if player_turns_taken <= stage.turn_limit_3star:
		stars += 1
	return stars


func choose_auto_action(preferred_enemy: BattleUnit = null) -> Dictionary:
	## Smart Auto-Battle Tactical AI deciding Team Overdrive -> Vanguard Skills/Ultimates -> Optimal Orb Swap.
	if can_trigger_team_overdrive():
		return {"action": "overdrive"}

	var alive_p := get_alive_players()
	var lowest_hp := 1.0
	for p in alive_p:
		lowest_hp = minf(lowest_hp, p.get_hp_ratio())

	for p in alive_p:
		if p.can_use_skill(p.ultimate_skill):
			if p.ultimate_skill.heal_multiplier > 0.0 and p.ultimate_skill.power_multiplier <= 0.0:
				if lowest_hp < 0.72:
					return {"action": "skill", "unit": p, "skill": p.ultimate_skill, "target": preferred_enemy}
			else:
				return {"action": "skill", "unit": p, "skill": p.ultimate_skill, "target": preferred_enemy}
		if p.can_use_skill(p.active_skill):
			if p.active_skill.heal_multiplier > 0.0 and p.active_skill.power_multiplier <= 0.0:
				if lowest_hp < 0.68:
					return {"action": "skill", "unit": p, "skill": p.active_skill, "target": preferred_enemy}
			else:
				return {"action": "skill", "unit": p, "skill": p.active_skill, "target": preferred_enemy}

	var mv := board.evaluate_best_ai_move(get_squad_elements(), lowest_hp < 0.65)
	return {"action": "orb_swap", "move": mv, "target": preferred_enemy}
