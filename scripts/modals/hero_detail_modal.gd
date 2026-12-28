extends Control
## Dual-mode Vanguard Workshop & Unowned Codex Preview Modal.
## Displays high-resolution 2D anime card artwork (768x1080), stats, lore, all 3 skills,
## and (when owned) full Level-Up, Star Awakening, Skill Upgrade, and Astral Relic Forge controls.

var hero_id: String = ""

@onready var close_btn: Button = %CloseBtn
@onready var portrait_rect: TextureRect = %PortraitRect
@onready var name_label: Label = %NameLabel
@onready var subtitle_label: Label = %SubtitleLabel
@onready var stars_label: Label = %StarsLabel
@onready var lore_label: Label = %LoreLabel
@onready var stats_label: Label = %StatsLabel
@onready var squad_btn: Button = %SquadBtn
@onready var lv_one_btn: Button = %LvOneBtn
@onready var lv_five_btn: Button = %LvFiveBtn
@onready var awaken_btn: Button = %AwakenBtn
@onready var awaken_info_label: Label = %AwakenInfoLabel
@onready var relics_box: VBoxContainer = %RelicsBox
@onready var skills_box: VBoxContainer = %SkillsBox


func _ready() -> void:
	close_btn.pressed.connect(request_close)
	squad_btn.pressed.connect(_on_toggle_squad)
	lv_one_btn.pressed.connect(func() -> void: _on_level_up(1))
	lv_five_btn.pressed.connect(func() -> void: _on_level_up(5))
	awaken_btn.pressed.connect(_on_awaken)

	GameEvents.hero_updated.connect(_on_hero_changed)
	GameEvents.squad_changed.connect(func(_s: PackedStringArray) -> void: refresh())
	GameEvents.relic_inventory_changed.connect(refresh)


func setup(params: Dictionary) -> void:
	hero_id = str(params.get("hero_id", ""))
	refresh()


func request_close() -> void:
	SceneRouter.close_modal(self)


func _on_hero_changed(hid: String) -> void:
	if hid == hero_id:
		refresh()


func refresh() -> void:
	var bp := DataRegistry.get_hero(hero_id)
	if bp == null:
		return
	var owned := GameState.is_hero_owned(hero_id)
	var inst := GameState.get_hero_instance(hero_id)

	var card_art := bp.get_best_card_art()
	if ResourceLoader.exists(card_art):
		portrait_rect.texture = ResourceLoader.load(card_art) as Texture2D
		portrait_rect.custom_minimum_size = Vector2(240, 336)

	name_label.text = "[%s] %s" % [RpgTypes.rarity_name(bp.rarity), bp.display_name]
	name_label.add_theme_color_override("font_color", RpgTypes.rarity_color(bp.rarity))

	if owned:
		var lvl := int(inst["level"])
		var stars := int(inst["stars"])
		var t_rank := GameState.get_hero_transcendence(hero_id)
		var shards := int(inst["shards"])
		var copies := int(inst.get("copies_obtained", 1))
		var exp_cur := int(inst["exp"])
		var exp_need := GameState.get_hero_exp_needed(lvl)

		subtitle_label.text = "%s  •  %s %s  •  Lv.%d/%d (EXP %d/%d)" % [
			bp.title, RpgTypes.element_name(bp.element), RpgTypes.role_name(bp.role), lvl, GameState.MAX_HERO_LEVEL, exp_cur, exp_need
		]
		var t_badge := ("  [T%d MYTHIC]" % t_rank) if t_rank > 0 else ""
		stars_label.text = "%s%s   |   CP %d   |   Shards: %d  (Copies: %d)" % [UiFactory.make_stars_string(stars, 6), t_badge, GameState.get_hero_power(hero_id), shards, copies]
		lore_label.text = "%s\nFaction: %s\nPassive — %s: %s" % [bp.lore, bp.faction, bp.passive_name, bp.passive_description]

		var st := GameState.get_hero_stats(hero_id)
		stats_label.text = "HP: %d   •   ATK: %d   •   DEF: %d   •   SPD: %d\nCRIT RATE: %d%%   •   CRIT DMG: %d%%" % [
			int(st["hp"]), int(st["atk"]), int(st["def"]), int(st["spd"]),
			int(round(float(st["crit_rate"]) * 100.0)),
			int(round(float(st["crit_dmg"]) * 100.0)),
		]

		var in_squad := GameState.active_squad.has(hero_id)
		squad_btn.text = "REMOVE FROM ACTIVE SQUAD" if in_squad else "DEPLOY TO ACTIVE SQUAD"
		UiFactory.style_action_button(squad_btn, Color(0.28, 0.24, 0.40) if in_squad else UiFactory.COL_EMERALD, not in_squad)

		lv_one_btn.visible = true
		lv_five_btn.visible = true
		awaken_btn.visible = true
		var tomes := GameState.get_item_count("exp_tome")
		lv_one_btn.text = "LEVEL UP (+1 Tome)\n120 Gold  (Have %d)" % tomes
		lv_five_btn.text = "LEVEL UP (+5 Tomes)\n600 Gold"
		UiFactory.style_action_button(lv_one_btn, UiFactory.COL_CYAN, true)
		UiFactory.style_action_button(lv_five_btn, UiFactory.COL_GOLD, true)

		var req := GameState.get_awaken_requirements(hero_id)
		if stars >= GameState.MAX_HERO_STARS:
			var t_req := GameState.get_transcendence_requirements(hero_id)
			if t_rank >= GameState.MAX_TRANSCENDENCE:
				awaken_info_label.text = "APEX MYTHIC TRANSCENDENCE (6★ • T5 MAX)! T1 +35 Energy • T3 +30% ATK/+22% Crit Form • T5 20% Start Shield."
				awaken_btn.text = "APEX TRANSCENDED T5 ★"
				awaken_btn.disabled = true
				UiFactory.style_action_button(awaken_btn, Color(0.36, 0.16, 0.28), false)
			else:
				var ess_id_t := str(t_req.get("essence_id", "essence_solar"))
				awaken_info_label.text = "TRANSCEND T%d -> T%d: Shards %d/%d • Crowns %d/%d • Cores %d/%d • %s %d/%d • Gold %d\n%s" % [
					t_rank, t_rank + 1, shards, int(t_req["shards_needed"]),
					GameState.get_item_count("astral_crown"), int(t_req["crowns_needed"]),
					GameState.get_item_count("meridian_core"), int(t_req["meridian_cores_needed"]),
					str(t_req["essence_name"]), GameState.get_item_count(ess_id_t), int(t_req["essence_needed"]),
					int(t_req["gold_needed"]), str(t_req["perk_desc"])
				]
				awaken_btn.text = "✦ TRANSCEND TO T%d ✦" % (t_rank + 1)
				awaken_btn.disabled = false
				UiFactory.style_action_button(awaken_btn, Color(1.0, 0.34, 0.56), false)
		else:
			var ess_id := str(req.get("essence_id", "essence_solar"))
			var ess_name := str(req.get("essence_name", "Essence"))
			var ess_need := int(req.get("essence_needed", 0))
			var core_need := int(req.get("meridian_cores_needed", 0))
			var core_txt := ("  •  Meridian Core %d/%d" % [GameState.get_item_count("meridian_core"), core_need]) if core_need > 0 else ""
			awaken_info_label.text = "Next (%d★): Shards %d/%d • Orbs %d/%d • %s %d/%d%s • Gold %d" % [
				stars + 1, shards, int(req["shards_needed"]), GameState.get_item_count("awakening_orb"), int(req["orbs_needed"]),
				ess_name, GameState.get_item_count(ess_id), ess_need, core_txt, int(req["gold_needed"])
			]
			awaken_btn.text = "AWAKEN TO %d★ ✦" % (stars + 1)
			awaken_btn.disabled = false
			UiFactory.style_action_button(awaken_btn, Color(0.84, 0.44, 1.0), false)

		_rebuild_relics(inst)
		_rebuild_skills(bp, inst, true)
	else:
		# Unowned Codex Preview Mode
		subtitle_label.text = "%s  •  %s %s  •  CODEX PREVIEW (UNOWNED)" % [
			bp.title, RpgTypes.element_name(bp.element), RpgTypes.role_name(bp.role)
		]
		stars_label.text = "Base Rank: %s   •   Faction: %s" % [UiFactory.make_stars_string(bp.base_stars, 6), bp.faction]
		lore_label.text = "\"%s\"\n\n%s\nPassive — %s: %s" % [bp.recruitment_quote, bp.lore, bp.passive_name, bp.passive_description]

		var base_st := bp.compute_base_stats(1, bp.base_stars)
		var max_st := bp.compute_base_stats(60, 6)
		stats_label.text = "LV.1 BASE:  HP %d • ATK %d • DEF %d • SPD %d • CRIT %d%%\nLV.60 (6★): HP %d • ATK %d • DEF %d • SPD %d • CRIT %d%%" % [
			int(base_st["hp"]), int(base_st["atk"]), int(base_st["def"]), int(base_st["spd"]), int(round(float(base_st["crit_rate"]) * 100.0)),
			int(max_st["hp"]), int(max_st["atk"]), int(max_st["def"]), int(max_st["spd"]), int(round(float(max_st["crit_rate"]) * 100.0)),
		]

		squad_btn.text = "GO TO RECRUITMENT ALTAR ▶"
		UiFactory.style_action_button(squad_btn, UiFactory.COL_GOLD, true)
		lv_one_btn.visible = false
		lv_five_btn.visible = false
		awaken_btn.visible = false
		var banners := GameState.get_banners_for_hero(hero_id)
		awaken_info_label.text = "Available In: " + (", ".join(banners) if not banners.is_empty() else "Astral Resonance Altar")

		for c in relics_box.get_children():
			c.queue_free()
		relics_box.add_child(UiFactory.make_label("Recruit %s to unlock Astral Relic equipment & Star Awakening." % bp.display_name, 21, UiFactory.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, true))
		_rebuild_skills(bp, {"skill_levels": [1, 1, 1]}, false)


func _rebuild_relics(inst: Dictionary) -> void:
	for c in relics_box.get_children():
		c.queue_free()
	var eq: Dictionary = inst.get("equipped_relics", {})
	var slots := [
		{"key": "weapon", "enum": RpgTypes.RelicSlot.WEAPON, "name": "WEAPON"},
		{"key": "armor", "enum": RpgTypes.RelicSlot.ARMOR, "name": "ARMOR"},
		{"key": "charm", "enum": RpgTypes.RelicSlot.CHARM, "name": "CHARM"},
	]
	for s in slots:
		var uid := str(eq.get(s["key"], ""))
		var card := PanelContainer.new()
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		if not uid.is_empty() and GameState.owned_relics.has(uid):
			var r_inst: Dictionary = GameState.owned_relics[uid]
			var r_data := DataRegistry.get_relic(str(r_inst["relic_id"]))
			var col := RpgTypes.relic_rarity_color(r_data.rarity)
			card.add_theme_stylebox_override("panel", UiFactory.make_panel_style(UiFactory.COL_BG_ELEVATED, col, 2, 14, 12, 10))
			hb.add_child(UiFactory.make_portrait_frame(r_data.icon_path, col, Vector2(78, 78), false))
			var info := VBoxContainer.new()
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.add_child(UiFactory.make_label("[%s] %s +%d" % [s["name"], r_data.display_name, int(r_inst["level"])], 22, col))
			var bon := r_data.compute_bonuses(int(r_inst["level"]))
			info.add_child(UiFactory.make_label(_format_relic_bonus(bon), 19, UiFactory.COL_MUTED))
			hb.add_child(info)
		else:
			card.add_theme_stylebox_override("panel", UiFactory.make_panel_style(Color(0.06, 0.08, 0.16, 0.9), Color(0.24, 0.30, 0.44), 2, 14, 12, 10))
			var lbl := UiFactory.make_label("[%s] Empty Slot — Tap to Equip Astral Relic" % s["name"], 21, UiFactory.COL_MUTED)
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hb.add_child(lbl)

		var pick_btn := Button.new()
		pick_btn.custom_minimum_size = Vector2(168, 66)
		pick_btn.text = "EQUIP / FORGE"
		pick_btn.add_theme_font_size_override("font_size", 19)
		var slot_enum: int = s["enum"]
		pick_btn.pressed.connect(func() -> void:
			SceneRouter.open_modal("relic_picker", {"hero_id": hero_id, "slot": slot_enum})
		)
		hb.add_child(pick_btn)
		card.add_child(hb)
		relics_box.add_child(card)


func _rebuild_skills(bp: HeroData, inst: Dictionary, allow_upgrade: bool) -> void:
	for c in skills_box.get_children():
		c.queue_free()
	var ids := [bp.basic_skill_id, bp.active_skill_id, bp.ultimate_skill_id]
	var tags := ["BASIC", "ACTIVE SKILL", "AWAKENING ULTIMATE"]
	var levels: Array = inst.get("skill_levels", [1, 1, 1])

	for i in range(3):
		var sk := DataRegistry.get_skill(ids[i])
		if sk == null:
			continue
		var slv := int(levels[i])
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UiFactory.make_panel_style(UiFactory.COL_BG_ELEVATED, RpgTypes.element_color(sk.element), 2, 14, 14, 12))
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 4)
		info.add_child(UiFactory.make_label("[%s] %s  (Lv.%d/%d)" % [tags[i], sk.display_name, slv, GameState.MAX_SKILL_LEVEL], 22, UiFactory.COL_GOLD))
		info.add_child(UiFactory.make_label(sk.description, 19, UiFactory.COL_MUTED, HORIZONTAL_ALIGNMENT_LEFT, true))
		var mult_txt := ""
		if sk.power_multiplier > 0.0:
			mult_txt += "Power: %d%%" % int(round(sk.get_scaled_power(slv) * 100.0))
		if sk.heal_multiplier > 0.0:
			if not mult_txt.is_empty():
				mult_txt += "  •  "
			mult_txt += "Heal: %d%% ATK" % int(round(sk.get_scaled_heal(slv) * 100.0))
		if sk.shield_multiplier > 0.0:
			if not mult_txt.is_empty():
				mult_txt += "  •  "
			mult_txt += "Shield: %d%% ATK" % int(round(sk.get_scaled_shield(slv) * 100.0))
		info.add_child(UiFactory.make_label(mult_txt, 19, UiFactory.COL_CYAN))
		hb.add_child(info)

		if allow_upgrade:
			var up_btn := Button.new()
			up_btn.custom_minimum_size = Vector2(180, 74)
			up_btn.add_theme_font_size_override("font_size", 18)
			if slv >= GameState.MAX_SKILL_LEVEL:
				up_btn.text = "MAX LV."
				up_btn.disabled = true
			else:
				var cost := GameState.get_skill_upgrade_cost(slv)
				up_btn.text = "UPGRADE\n%d Scrolls • %dG" % [int(cost["scrolls"]), int(cost["gold"])]
				var idx := i
				up_btn.pressed.connect(func() -> void:
					var r := GameState.upgrade_hero_skill(hero_id, idx)
					if bool(r["ok"]):
						AudioManager.play_sfx("level_up", true)
						GameEvents.emit_toast("%s upgraded to Lv.%d!" % [sk.display_name, int(r["new_level"])], UiFactory.COL_EMERALD)
					else:
						AudioManager.play_sfx("ui_error", true)
						GameEvents.emit_toast(str(r["reason"]), UiFactory.COL_CRIMSON)
				)
			hb.add_child(up_btn)
		card.add_child(hb)
		skills_box.add_child(card)


func _on_toggle_squad() -> void:
	if not GameState.is_hero_owned(hero_id):
		SceneRouter.close_all_modals()
		SceneRouter.navigate_to("summon", {}, true)
		return
	var r := GameState.toggle_hero_in_squad(hero_id)
	if bool(r["ok"]):
		AudioManager.play_sfx("ui_confirm", true)
	else:
		AudioManager.play_sfx("ui_error", true)
		GameEvents.emit_toast(str(r["reason"]), UiFactory.COL_CRIMSON)


func _on_level_up(tomes: int) -> void:
	var r := GameState.level_up_hero_with_tomes(hero_id, tomes)
	if bool(r["ok"]):
		AudioManager.play_sfx("level_up", true)
		GameEvents.emit_toast("Level Up! Now Lv.%d" % int(r["new_level"]), UiFactory.COL_EMERALD)
	else:
		AudioManager.play_sfx("ui_error", true)
		GameEvents.emit_toast(str(r["reason"]), UiFactory.COL_CRIMSON)


func _on_awaken() -> void:
	var inst := GameState.get_hero_instance(hero_id)
	if int(inst.get("stars", 1)) >= GameState.MAX_HERO_STARS:
		var tr := GameState.transcend_hero(hero_id)
		if bool(tr["ok"]):
			AudioManager.play_sfx("summon_ssr", true)
			var nr := int(tr["new_rank"])
			GameEvents.emit_toast("✦ MYTHIC TRANSCENDENCE T%d UNLOCKED! ✦" % nr, Color(1.0, 0.34, 0.56))
			var bp_t := DataRegistry.get_hero(hero_id)
			if bp_t != null and ResourceLoader.exists("res://scenes/vfx/cinematic_director.tscn"):
				var cin_packed_t := ResourceLoader.load("res://scenes/vfx/cinematic_director.tscn") as PackedScene
				if cin_packed_t != null:
					var cin_t := cin_packed_t.instantiate() as CinematicDirector
					add_child(cin_t)
					await cin_t.play_transformation_sequence(bp_t, "MYTHIC TRANSCENDENCE T%d — %s" % [nr, str(tr.get("perk_desc", ""))], 1.1)
					if is_instance_valid(cin_t):
						cin_t.queue_free()
		else:
			AudioManager.play_sfx("ui_error", true)
			GameEvents.emit_toast(str(tr["reason"]), UiFactory.COL_CRIMSON)
		return

	var r := GameState.awaken_hero(hero_id)
	if bool(r["ok"]):
		AudioManager.play_sfx("summon_ssr", true)
		GameEvents.emit_toast("AWAKENED TO %d★!" % int(r["new_stars"]), UiFactory.COL_GOLD)
		var bp := DataRegistry.get_hero(hero_id)
		if bp != null and ResourceLoader.exists("res://scenes/vfx/cinematic_director.tscn"):
			var cin_packed := ResourceLoader.load("res://scenes/vfx/cinematic_director.tscn") as PackedScene
			if cin_packed != null:
				var cin := cin_packed.instantiate() as CinematicDirector
				add_child(cin)
				await cin.play_transformation_sequence(bp, "STAR AWAKENING COMPLETE — NOW %d★ LEGEND!" % int(r["new_stars"]), 1.1)
				if is_instance_valid(cin):
					cin.queue_free()
	else:
		AudioManager.play_sfx("ui_error", true)
		GameEvents.emit_toast(str(r["reason"]), UiFactory.COL_CRIMSON)


func _format_relic_bonus(bon: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if int(bon["hp"]) > 0:
		parts.append("HP +%d" % int(bon["hp"]))
	if int(bon["atk"]) > 0:
		parts.append("ATK +%d" % int(bon["atk"]))
	if int(bon["def"]) > 0:
		parts.append("DEF +%d" % int(bon["def"]))
	if int(bon["spd"]) > 0:
		parts.append("SPD +%d" % int(bon["spd"]))
	if float(bon["crit_rate"]) > 0.001:
		parts.append("CRIT +%d%%" % int(round(float(bon["crit_rate"]) * 100.0)))
	if float(bon["crit_dmg"]) > 0.001:
		parts.append("CDMG +%d%%" % int(round(float(bon["crit_dmg"]) * 100.0)))
	return "  •  ".join(parts)
