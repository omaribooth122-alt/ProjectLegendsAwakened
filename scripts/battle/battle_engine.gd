class_name BattleEngine
extends RefCounted
## Core tactical turn-based / ATB anime RPG battle simulation engine.
## Pure logic controller supporting live UI animation AND deterministic headless testing.

var stage: StageData = null
var player_units: Array[BattleUnit] = []
var enemy_units: Array[BattleUnit] = []
var current_wave_index: int = 0
var total_waves: int = 1
var player_turns_taken: int = 0
var total_turns_taken: int = 0
var enemies_defeated_count: int = 0
var is_finished: bool = false
var player_won: bool = false
var active_unit: BattleUnit = null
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
	total_turns_taken = 0
	enemies_defeated_count = 0
	is_finished = false
	player_won = false
	active_unit = null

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
		u.max_hp = int(stats["hp"])
		u.current_hp = u.max_hp
		u.base_atk = int(stats["atk"])
		u.base_def = int(stats["def"])
		u.base_spd = int(stats["spd"])
		u.crit_rate = float(stats["crit_rate"])
		u.crit_dmg = float(stats["crit_dmg"])
		u.energy = 30
		u.action_gauge = float(u.base_spd) * 0.25
		u.basic_skill = DataRegistry.get_skill(bp.basic_skill_id)
		u.active_skill = DataRegistry.get_skill(bp.active_skill_id)
		u.ultimate_skill = DataRegistry.get_skill(bp.ultimate_skill_id)
		var slv: Array = inst.get("skill_levels", [1, 1, 1])
		u.skill_levels = [int(slv[0]), int(slv[1]), int(slv[2])]
		player_units.append(u)

	if player_units.is_empty():
		return false

	_spawn_wave(0)
	return not enemy_units.is_empty()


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
		u.energy = 20 if bp.is_boss else 0
		u.action_gauge = float(u.base_spd) * 0.12
		u.basic_skill = DataRegistry.get_skill(bp.basic_skill_id)
		u.active_skill = DataRegistry.get_skill(bp.active_skill_id)
		u.ultimate_skill = DataRegistry.get_skill(bp.ultimate_skill_id)
		u.enrage_hp_threshold = bp.enrage_hp_threshold
		u.enrage_atk_bonus = bp.enrage_atk_bonus
		enemy_units.append(u)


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


func get_all_alive_units() -> Array[BattleUnit]:
	var out: Array[BattleUnit] = []
	out.append_array(get_alive_players())
	out.append_array(get_alive_enemies())
	return out


func advance_to_next_turn() -> Dictionary:
	## Advances ATB gauges until the next alive unit reaches >= 100.0, processes start-of-turn
	## Burn DoT & Stun, and returns { "unit", "skipped_stun", "burn_damage", "died_to_burn", "wave_advanced", "battle_over" }.
	if is_finished:
		return {"battle_over": true}

	var wave_event := _check_wave_or_end()
	if wave_event["battle_over"] or wave_event["wave_advanced"]:
		return wave_event

	var alive := get_all_alive_units()
	if alive.is_empty():
		is_finished = true
		player_won = false
		return {"battle_over": true}

	# Advance ATB mathematically in one clean jump (no busy-looping)
	var min_ticks := 999999.0
	for u in alive:
		var remain := maxf(0.0, 100.0 - u.action_gauge)
		var ticks := remain / maxf(1.0, u.get_effective_spd())
		if ticks < min_ticks:
			min_ticks = ticks

	for u in alive:
		u.action_gauge += u.get_effective_spd() * min_ticks

	alive.sort_custom(func(a: BattleUnit, b: BattleUnit) -> bool:
		if not is_equal_approx(a.action_gauge, b.action_gauge):
			return a.action_gauge > b.action_gauge
		if a.get_effective_spd() != b.get_effective_spd():
			return a.get_effective_spd() > b.get_effective_spd()
		return a.is_player and not b.is_player
	)

	var actor: BattleUnit = alive[0]
	actor.action_gauge = maxf(0.0, actor.action_gauge - 100.0)
	active_unit = actor
	total_turns_taken += 1
	if actor.is_player:
		player_turns_taken += 1

	if actor.active_cooldown > 0:
		actor.active_cooldown -= 1

	var burn_dmg := 0
	var died_to_burn := false
	if actor.has_status(RpgTypes.StatusEffectType.BURN):
		var pot := actor.get_status_potency(RpgTypes.StatusEffectType.BURN)
		burn_dmg = maxi(12, int(round(float(actor.max_hp) * pot)))
		actor.current_hp = maxi(0, actor.current_hp - burn_dmg)
		if not actor.is_alive():
			died_to_burn = true
			if not actor.is_player:
				enemies_defeated_count += 1

	var skipped_stun := false
	if not died_to_burn and actor.has_status(RpgTypes.StatusEffectType.STUN):
		skipped_stun = true

	if died_to_burn or skipped_stun:
		actor.tick_status_durations()

	var post_check := _check_wave_or_end()
	return {
		"unit": actor,
		"burn_damage": burn_dmg,
		"died_to_burn": died_to_burn,
		"skipped_stun": skipped_stun,
		"wave_advanced": post_check["wave_advanced"],
		"battle_over": post_check["battle_over"],
	}


func predict_turn_order(count: int = 6) -> Array[BattleUnit]:
	var alive := get_all_alive_units()
	if alive.is_empty():
		return []
	var sim_gauges: Dictionary = {}
	for u in alive:
		sim_gauges[u.uid] = u.action_gauge
	var order: Array[BattleUnit] = []
	for _step in range(count):
		var min_t := 999999.0
		for u in alive:
			var rem := maxf(0.0, 100.0 - float(sim_gauges[u.uid]))
			var t := rem / maxf(1.0, u.get_effective_spd())
			if t < min_t:
				min_t = t
		for u in alive:
			sim_gauges[u.uid] = float(sim_gauges[u.uid]) + u.get_effective_spd() * min_t
		var best: BattleUnit = alive[0]
		for u in alive:
			if float(sim_gauges[u.uid]) > float(sim_gauges[best.uid]):
				best = u
		sim_gauges[best.uid] = maxf(0.0, float(sim_gauges[best.uid]) - 100.0)
		order.append(best)
	return order


func resolve_valid_targets(actor: BattleUnit, skill: SkillData, preferred_target: BattleUnit = null) -> Array[BattleUnit]:
	var allies := get_alive_players() if actor.is_player else get_alive_enemies()
	var foes := get_alive_enemies() if actor.is_player else get_alive_players()
	match skill.target_scope:
		RpgTypes.TargetScope.ALL_ENEMIES:
			return foes
		RpgTypes.TargetScope.ALL_ALLIES:
			return allies
		RpgTypes.TargetScope.SELF_ONLY:
			return [actor]
		RpgTypes.TargetScope.SINGLE_ALLY:
			if preferred_target != null and preferred_target.is_alive() and preferred_target.is_player == actor.is_player:
				return [preferred_target]
			if allies.is_empty():
				return [actor]
			allies.sort_custom(func(a: BattleUnit, b: BattleUnit) -> bool: return a.get_hp_ratio() < b.get_hp_ratio())
			return [allies[0]]
		_:
			# SINGLE_ENEMY — enforce Taunt if any foe has Taunt active
			var taunters: Array[BattleUnit] = []
			for f in foes:
				if f.has_status(RpgTypes.StatusEffectType.TAUNT):
					taunters.append(f)
			if not taunters.is_empty():
				if preferred_target != null and taunters.has(preferred_target):
					return [preferred_target]
				return [taunters[0]]
			if preferred_target != null and preferred_target.is_alive() and preferred_target.is_player != actor.is_player:
				return [preferred_target]
			if foes.is_empty():
				return []
			return [foes[0]]


func execute_skill(actor: BattleUnit, skill: SkillData, preferred_target: BattleUnit = null) -> Dictionary:
	if actor == null or skill == null or not actor.is_alive() or not actor.can_use_skill(skill):
		return {"ok": false}

	var targets := resolve_valid_targets(actor, skill, preferred_target)
	if targets.is_empty():
		return {"ok": false}

	# Consume cooldown / energy
	if skill.kind == RpgTypes.SkillKind.ACTIVE and skill.cooldown_turns > 0:
		actor.active_cooldown = skill.cooldown_turns
	if skill.kind == RpgTypes.SkillKind.ULTIMATE:
		actor.energy = maxi(0, actor.energy - skill.energy_cost)
	else:
		actor.energy = mini(actor.max_energy, actor.energy + skill.energy_gain)

	var skill_lvl := actor.get_skill_level(skill)
	var scaled_power := skill.get_scaled_power(skill_lvl)
	var scaled_heal := skill.get_scaled_heal(skill_lvl)
	var scaled_shield := skill.get_scaled_shield(skill_lvl)

	var events: Array[Dictionary] = []
	var total_damage_dealt := 0
	var boss_enraged_unit: BattleUnit = null

	for tgt in targets:
		var ev: Dictionary = {
			"target": tgt,
			"damage": 0,
			"shield_absorbed": 0,
			"heal": 0,
			"shield_granted": 0,
			"is_crit": false,
			"elem_mult": 1.0,
			"status_applied": RpgTypes.StatusEffectType.NONE,
			"cleansed": 0,
			"killed": false,
		}

		# Offensive Damage Resolution
		if scaled_power > 0.0 and tgt.is_player != actor.is_player:
			var elem_mult := RpgTypes.get_element_multiplier(skill.element, tgt.element)
			var crit_chance := clampf(actor.crit_rate + skill.bonus_crit_chance, 0.0, 0.95)
			var is_crit := rng.randf() < crit_chance
			var crit_mult := actor.crit_dmg if is_crit else 1.0
			var variance := rng.randf_range(0.94, 1.06)
			var def_mit := 100.0 / (100.0 + tgt.get_effective_def())
			var passive_bonus := 1.10 if (actor.source_id == "kaelen_voss" and tgt.has_status(RpgTypes.StatusEffectType.ARMOR_BREAK)) else 1.0

			var raw_dmg := actor.get_effective_atk() * scaled_power * def_mit * elem_mult * crit_mult * passive_bonus * variance
			var final_dmg := maxi(10, int(round(raw_dmg)))

			# Shield absorbs first
			var absorbed := mini(tgt.shield_hp, final_dmg)
			tgt.shield_hp -= absorbed
			var hp_dmg := final_dmg - absorbed
			tgt.current_hp = maxi(0, tgt.current_hp - hp_dmg)
			tgt.energy = mini(tgt.max_energy, tgt.energy + 12)

			ev["damage"] = final_dmg
			ev["shield_absorbed"] = absorbed
			ev["is_crit"] = is_crit
			ev["elem_mult"] = elem_mult
			total_damage_dealt += final_dmg

			if not tgt.is_alive():
				ev["killed"] = true
				if not tgt.is_player:
					enemies_defeated_count += 1
			elif tgt.is_boss and not tgt.is_enraged and tgt.get_hp_ratio() <= tgt.enrage_hp_threshold:
				tgt.is_enraged = true
				tgt.energy = mini(tgt.max_energy, tgt.energy + 40)
				boss_enraged_unit = tgt

		# Cleanse debuffs (Allies)
		if skill.cleanse_debuffs and tgt.is_player == actor.is_player and tgt.is_alive():
			ev["cleansed"] = tgt.cleanse_debuffs()

		# Healing (Allies)
		if scaled_heal > 0.0 and tgt.is_player == actor.is_player and tgt.is_alive():
			var heal_amt := maxi(25, int(round(actor.get_effective_atk() * scaled_heal * rng.randf_range(0.96, 1.05))))
			var actual_heal := mini(tgt.max_hp - tgt.current_hp, heal_amt)
			tgt.current_hp += actual_heal
			ev["heal"] = heal_amt

		# Barrier Shielding (Allies / Self)
		if scaled_shield > 0.0 and tgt.is_player == actor.is_player and tgt.is_alive():
			var shield_amt := maxi(40, int(round(actor.get_effective_atk() * scaled_shield)))
			tgt.shield_hp = maxi(tgt.shield_hp, shield_amt)
			tgt.add_or_refresh_status(RpgTypes.StatusEffectType.SHIELD, maxi(2, skill.status_duration), 0.0)
			ev["shield_granted"] = shield_amt

		# Status Effects
		if skill.status_effect != RpgTypes.StatusEffectType.NONE and tgt.is_alive():
			var is_buff := RpgTypes.status_is_buff(skill.status_effect)
			if (is_buff and tgt.is_player == actor.is_player) or (not is_buff and tgt.is_player != actor.is_player):
				if rng.randf() <= skill.status_chance:
					tgt.add_or_refresh_status(skill.status_effect, skill.status_duration, skill.status_potency)
					ev["status_applied"] = skill.status_effect

		# Ally Energy Battery
		if skill.ally_energy_grant > 0 and tgt.is_player == actor.is_player and tgt.is_alive():
			tgt.energy = mini(tgt.max_energy, tgt.energy + skill.ally_energy_grant)

		events.append(ev)

	# Life Steal for actor
	var life_steal_heal := 0
	if skill.life_steal_ratio > 0.0 and total_damage_dealt > 0 and actor.is_alive():
		life_steal_heal = maxi(15, int(round(float(total_damage_dealt) * skill.life_steal_ratio)))
		actor.current_hp = mini(actor.max_hp, actor.current_hp + life_steal_heal)

	# If an AoE ultimate also grants ally energy (e.g. Mira)
	if skill.ally_energy_grant > 0 and skill.target_scope == RpgTypes.TargetScope.ALL_ENEMIES:
		var allies := get_alive_players() if actor.is_player else get_alive_enemies()
		for al in allies:
			al.energy = mini(al.max_energy, al.energy + skill.ally_energy_grant)

	actor.tick_status_durations()
	var post := _check_wave_or_end()

	return {
		"ok": true,
		"actor": actor,
		"skill": skill,
		"events": events,
		"life_steal_heal": life_steal_heal,
		"boss_enraged": boss_enraged_unit,
		"wave_advanced": post["wave_advanced"],
		"battle_over": post["battle_over"],
		"player_won": player_won,
	}


func choose_ai_action(unit: BattleUnit) -> Dictionary:
	## Smart tactical AI for both Enemies and Auto-Battle Player Vanguards.
	var allies := get_alive_players() if unit.is_player else get_alive_enemies()
	var foes := get_alive_enemies() if unit.is_player else get_alive_players()
	if foes.is_empty():
		return {"skill": unit.basic_skill, "target": null}

	var lowest_ally_ratio := 1.0
	for a in allies:
		lowest_ally_ratio = minf(lowest_ally_ratio, a.get_hp_ratio())

	var chosen_skill: SkillData = unit.basic_skill

	# Priority 1: Ultimate if ready (healer ultimates wait until someone < 80% HP)
	if unit.can_use_skill(unit.ultimate_skill):
		if unit.ultimate_skill.heal_multiplier > 0.0 and unit.ultimate_skill.power_multiplier <= 0.0:
			if lowest_ally_ratio < 0.78:
				chosen_skill = unit.ultimate_skill
		else:
			chosen_skill = unit.ultimate_skill

	# Priority 2: Active Skill if ready
	if chosen_skill == unit.basic_skill and unit.can_use_skill(unit.active_skill):
		if unit.active_skill.heal_multiplier > 0.0 and unit.active_skill.power_multiplier <= 0.0:
			if lowest_ally_ratio < 0.72:
				chosen_skill = unit.active_skill
		else:
			chosen_skill = unit.active_skill

	# Pick optimal target (respecting Taunt, elemental advantage, and finishing blows)
	var valid_targets := resolve_valid_targets(unit, chosen_skill, null)
	var best_target: BattleUnit = valid_targets[0] if not valid_targets.is_empty() else null
	if chosen_skill.target_scope == RpgTypes.TargetScope.SINGLE_ENEMY and valid_targets.size() > 1:
		var best_score := -9999.0
		for f in valid_targets:
			var score := RpgTypes.get_element_multiplier(chosen_skill.element, f.element) * 100.0
			score += (1.0 - f.get_hp_ratio()) * 65.0
			if f.is_boss:
				score += 20.0
			if score > best_score:
				best_score = score
				best_target = f

	return {"skill": chosen_skill, "target": best_target}


func _check_wave_or_end() -> Dictionary:
	var alive_players := get_alive_players()
	if alive_players.is_empty():
		is_finished = true
		player_won = false
		return {"wave_advanced": false, "battle_over": true}

	var alive_enemies := get_alive_enemies()
	if alive_enemies.is_empty():
		if current_wave_index + 1 < total_waves:
			_spawn_wave(current_wave_index + 1)
			# Small tactical wave-transition recovery (+10% HP & +15 Energy for surviving Vanguards)
			for p in alive_players:
				p.current_hp = mini(p.max_hp, p.current_hp + int(round(float(p.max_hp) * 0.10)))
				p.energy = mini(p.max_energy, p.energy + 15)
				p.action_gauge = minf(90.0, p.action_gauge + 15.0)
			return {"wave_advanced": true, "battle_over": false}
		else:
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
