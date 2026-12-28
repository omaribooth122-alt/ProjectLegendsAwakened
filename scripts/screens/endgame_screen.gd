extends Control
## Phase 21 Ultimate Endgame Citadel Screen:
## - Tab 0: 30-Floor Astral Tower of Ascension with 5 live Combat Mutators & 6 Milestone Chests (F5..F30)
## - Tab 1: Sovereign Rift Raids (4 Rotating 10-Turn Solo-Squad Score-Attack Bosses + C..SSS Damage Tiers)
## - Tab 2: Deterministic Mythic Relic Forge (3 Mythic Astral Relics) & Vanguard Transcendence (T1-T5)

const COL_MYTHIC := Color(1.0, 0.34, 0.56)

var active_tab: int = 0 # 0 = Tower, 1 = Raids, 2 = Mythic Forge & Transcendence

@onready var back_home_btn: Button = %BackHomeBtn
@onready var trials_link_btn: Button = %TrialsLinkBtn
@onready var tower_tab_btn: Button = %TowerTabBtn
@onready var raid_tab_btn: Button = %RaidTabBtn
@onready var forge_tab_btn: Button = %ForgeTabBtn
@onready var stock_bar_label: Label = %StockBarLabel
@onready var synergy_bar_label: Label = %SynergyBarLabel
@onready var content_box: VBoxContainer = %ContentBox


func _ready() -> void:
	back_home_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_back", true)
		SceneRouter.navigate_to("home", {}, true)
	)
	trials_link_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_tap", true)
		SceneRouter.navigate_to("trials")
	)
	tower_tab_btn.pressed.connect(_select_tab.bind(0))
	raid_tab_btn.pressed.connect(_select_tab.bind(1))
	forge_tab_btn.pressed.connect(_select_tab.bind(2))

	GameEvents.inventory_changed.connect(refresh)
	GameEvents.currencies_changed.connect(refresh)
	GameEvents.hero_updated.connect(func(_h: String) -> void: refresh())
	GameEvents.squad_changed.connect(func(_s: PackedStringArray) -> void: refresh())
	GameEvents.tower_floor_cleared.connect(func(_f: int, _fc: bool) -> void: refresh())
	GameEvents.raid_score_recorded.connect(func(_id: String, _d: int, _r: String) -> void: refresh())
	GameEvents.mythic_relic_crafted.connect(func(_id: String, _u: String) -> void: refresh())
	refresh()


func setup(params: Dictionary) -> void:
	var tab_param := str(params.get("tab", ""))
	if tab_param == "raids":
		active_tab = 1
	elif tab_param == "forge":
		active_tab = 2
	elif tab_param == "tower":
		active_tab = 0
	refresh()


func _select_tab(idx: int) -> void:
	active_tab = idx
	AudioManager.play_sfx("ui_tap", true)
	refresh()


func refresh() -> void:
	UiFactory.style_action_button(tower_tab_btn, Color(0.70, 0.42, 1.0) if active_tab == 0 else Color(0.14, 0.19, 0.34), false)
	UiFactory.style_action_button(raid_tab_btn, COL_MYTHIC if active_tab == 1 else Color(0.14, 0.19, 0.34), false)
	UiFactory.style_action_button(forge_tab_btn, UiFactory.COL_GOLD if active_tab == 2 else Color(0.14, 0.19, 0.34), active_tab == 2)

	stock_bar_label.text = "ASTRAL CROWNS: %d  •  MYTHIC FRAGS: %d  •  CORES: %d  •  DUST: %d  •  GOLD: %s" % [
		GameState.get_item_count("astral_crown"),
		GameState.get_item_count("mythic_fragment"),
		GameState.get_item_count("meridian_core"),
		GameState.get_item_count("relic_dust"),
		UiFactory.format_number(GameState.gold),
	]
	var syn := EndgameSystem.compute_squad_synergy(GameState.active_squad)
	synergy_bar_label.text = "%s  •  SQUAD CP: %d" % [str(syn["summary"]), GameState.get_squad_power()]

	for c in content_box.get_children():
		c.queue_free()

	match active_tab:
		0:
			_build_tower_tab()
		1:
			_build_raids_tab()
		_:
			_build_forge_tab()


# ==================== TAB 0: 30-FLOOR ASTRAL TOWER ====================

func _build_tower_tab() -> void:
	var highest := GameState.tower_highest_floor
	var next_floor := mini(EndgameSystem.TOWER_TOTAL_FLOORS, highest + 1)

	# Tower Progress & Milestone Chests Panel
	var header_panel := PanelContainer.new()
	header_panel.add_theme_stylebox_override("panel", UiFactory.make_panel_style(UiFactory.COL_BG_CARD, Color(0.70, 0.42, 1.0), 3, 18, 16, 14))
	var hvb := VBoxContainer.new()
	hvb.add_theme_constant_override("separation", 10)
	hvb.add_child(UiFactory.make_label("ASTRAL TOWER OF ASCENSION  •  CLEARED: %d / %d FLOORS" % [highest, EndgameSystem.TOWER_TOTAL_FLOORS], 24, UiFactory.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	hvb.add_child(UiFactory.make_label("Conquer 30 mutator-infused floors culminating in Floor 30: Ascended Malakor.", 19, UiFactory.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, true))

	# 6 Milestone Chests (F5..F30)
	var chest_grid := GridContainer.new()
	chest_grid.columns = 3
	chest_grid.add_theme_constant_override("h_separation", 8)
	chest_grid.add_theme_constant_override("v_separation", 8)
	for m in EndgameSystem.TOWER_MILESTONE_FLOORS:
		var milestone: int = int(m)
		var claimed := GameState.is_tower_chest_claimed(milestone)
		var ready := GameState.can_claim_tower_chest(milestone)
		var rew := GameState.get_tower_chest_rewards(milestone)
		var cbtn := Button.new()
		cbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cbtn.custom_minimum_size = Vector2(0, 68)
		cbtn.add_theme_font_size_override("font_size", 17)
		if claimed:
			cbtn.text = "F%d CHEST\nCLAIMED ✓" % milestone
			cbtn.disabled = true
			UiFactory.style_action_button(cbtn, Color(0.14, 0.24, 0.22), false)
		elif ready:
			cbtn.text = "CLAIM F%d ✦\n+%d👑 +%d💎" % [milestone, int(rew["astral_crowns"]), int(rew["gems"])]
			UiFactory.style_action_button(cbtn, UiFactory.COL_GOLD, true)
			cbtn.pressed.connect(_on_claim_tower_chest.bind(milestone))
		else:
			cbtn.text = "F%d MILESTONE\n+%d👑 +%d Frags" % [milestone, int(rew["astral_crowns"]), int(rew["mythic_fragments"])]
			cbtn.disabled = true
			UiFactory.style_action_button(cbtn, Color(0.12, 0.15, 0.26), false)
		chest_grid.add_child(cbtn)
	hvb.add_child(chest_grid)

	# Quick-Launch Next Frontier Floor button
	var frontier := DataRegistry.get_tower_floor(next_floor)
	if frontier != null:
		var qbtn := Button.new()
		qbtn.custom_minimum_size = Vector2(0, 74)
		qbtn.add_theme_font_size_override("font_size", 24)
		qbtn.text = "✦ ASCEND NEXT FRONTIER: FLOOR %d — %s (%d ⚡) ▶" % [frontier.tower_floor, frontier.display_name, frontier.stamina_cost]
		UiFactory.style_action_button(qbtn, COL_MYTHIC if frontier.tower_floor % 5 == 0 else UiFactory.COL_CYAN, true)
		qbtn.pressed.connect(_on_enter_stage.bind(frontier))
		hvb.add_child(qbtn)

	header_panel.add_child(hvb)
	content_box.add_child(header_panel)

	# All 30 Tower Floor Cards
	for fl in DataRegistry.tower_list:
		content_box.add_child(_create_tower_floor_card(fl))


func _create_tower_floor_card(fl: StageData) -> PanelContainer:
	var unlocked := GameState.is_tower_floor_unlocked(fl.tower_floor)
	var cleared := fl.tower_floor <= GameState.tower_highest_floor
	var is_apex := (fl.tower_floor % 5 == 0)
	var border := COL_MYTHIC if is_apex else (UiFactory.COL_EMERALD if cleared else (UiFactory.COL_CYAN if unlocked else Color(0.24, 0.28, 0.40)))

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiFactory.make_panel_style(UiFactory.COL_BG_CARD if unlocked else Color(0.06, 0.08, 0.14, 0.72), border, 3 if is_apex else 2, 16, 14, 12))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.add_child(UiFactory.make_badge(fl.code, border, Color(0.05, 0.06, 0.12), 20))
	var title := UiFactory.make_label(fl.display_name, 23, Color.WHITE if unlocked else UiFactory.COL_MUTED)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	if is_apex:
		top.add_child(UiFactory.make_badge("APEX BOSS", COL_MYTHIC, Color.WHITE, 16))
	var stars := GameState.get_stage_stars(fl.id)
	top.add_child(UiFactory.make_label(UiFactory.make_stars_string(stars, 3) if cleared else ("NEXT" if unlocked else "LOCKED"), 20, UiFactory.COL_GOLD if cleared else border))
	vb.add_child(top)

	var m_info := EndgameSystem.get_mutator_info(fl.mutator_id)
	if not m_info.is_empty():
		vb.add_child(UiFactory.make_label("MUTATOR: %s — %s" % [str(m_info["name"]), str(m_info["desc"])], 18, m_info["color"], HORIZONTAL_ALIGNMENT_LEFT, true))

	var rew_txt := "Rec.CP %d • Enemy Lv.%d • Drops: +%d Crowns, +%d Mythic Frags, +%dG" % [
		fl.recommended_power, fl.enemy_level, fl.drop_astral_crowns, fl.drop_mythic_fragments, fl.reward_gold
	]
	if not cleared and fl.first_clear_gems > 0:
		rew_txt += " • 1st Clear +%d Gems" % fl.first_clear_gems
	vb.add_child(UiFactory.make_label(rew_txt, 18, UiFactory.COL_EMERALD if unlocked else UiFactory.COL_MUTED, HORIZONTAL_ALIGNMENT_LEFT, true))

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0, 58)
	btn.add_theme_font_size_override("font_size", 21)
	if unlocked:
		btn.text = "%s (%d ⚡) ▶" % ["REPLAY FLOOR %d" % fl.tower_floor if cleared else "ASCEND FLOOR %d" % fl.tower_floor, fl.stamina_cost]
		UiFactory.style_action_button(btn, border, not is_apex)
		btn.pressed.connect(_on_enter_stage.bind(fl))
	else:
		btn.text = "CLEAR FLOOR %d TO UNLOCK" % (fl.tower_floor - 1)
		btn.disabled = true
	vb.add_child(btn)

	card.add_child(vb)
	return card


# ==================== TAB 1: SOVEREIGN RIFT RAIDS ====================

func _build_raids_tab() -> void:
	var note := PanelContainer.new()
	note.add_theme_stylebox_override("panel", UiFactory.make_panel_style(UiFactory.COL_BG_CARD, COL_MYTHIC, 2, 16, 14, 12))
	var nvb := VBoxContainer.new()
	nvb.add_theme_constant_override("separation", 6)
	nvb.add_child(UiFactory.make_label("SOVEREIGN RIFT RAIDS — 10-TURN SCORE ATTACK", 24, COL_MYTHIC, HORIZONTAL_ALIGNMENT_CENTER))
	nvb.add_child(UiFactory.make_label("Offline-first solo-squad score attack. Deal maximum damage in 10 turns to unlock C → SSS Personal Best Milestone Rewards (Astral Crowns, Mythic Fragments, Meridian Cores & Tickets).", 18, UiFactory.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, true))
	note.add_child(nvb)
	content_box.add_child(note)

	for rd in DataRegistry.raid_list:
		content_box.add_child(_create_raid_card(rd))


func _create_raid_card(rd: StageData) -> PanelContainer:
	var best_dmg := GameState.get_raid_best_damage(rd.id)
	var best_rank := GameState.get_raid_best_rank(rd.id)
	var border := COL_MYTHIC if best_rank in ["S", "SS", "SSS"] else UiFactory.COL_GOLD

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiFactory.make_panel_style(UiFactory.COL_BG_CARD, border, 3, 18, 16, 14))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)

	# Top row with Boss Portrait + Title + Personal Best
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	var boss_id := str((rd.waves[0] as Array)[0]) if not rd.waves.is_empty() and not (rd.waves[0] as Array).is_empty() else ""
	var boss_bp := DataRegistry.get_enemy(boss_id)
	if boss_bp != null and not boss_bp.portrait_path.is_empty():
		top.add_child(UiFactory.make_portrait_frame(boss_bp.portrait_path, RpgTypes.element_color(boss_bp.element), Vector2(104, 104), true))

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 4)
	info.add_child(UiFactory.make_label("%s  •  %s" % [rd.code, rd.display_name], 24, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, true))
	var m_info := EndgameSystem.get_mutator_info(rd.mutator_id)
	if not m_info.is_empty():
		info.add_child(UiFactory.make_label("MUTATOR: %s (%s)" % [str(m_info["name"]), str(m_info["short"])], 18, m_info["color"], HORIZONTAL_ALIGNMENT_LEFT, true))
	info.add_child(UiFactory.make_label("PERSONAL BEST: %d DMG   •   RANK: %s" % [best_dmg, best_rank], 20, UiFactory.COL_CYAN))
	top.add_child(info)
	vb.add_child(top)

	vb.add_child(UiFactory.make_label(rd.synopsis, 18, UiFactory.COL_MUTED, HORIZONTAL_ALIGNMENT_LEFT, true))

	# 6 Damage Milestone Tiers (C -> SSS)
	var tier_grid := GridContainer.new()
	tier_grid.columns = 3
	tier_grid.add_theme_constant_override("h_separation", 8)
	tier_grid.add_theme_constant_override("v_separation", 8)
	for t in EndgameSystem.RAID_TIERS:
		var t_key := str(t["key"])
		var min_d := int(t["min_dmg"])
		var claimed := GameState.is_raid_tier_claimed(rd.id, t_key)
		var ready := GameState.can_claim_raid_tier(rd.id, t_key)
		var tbtn := Button.new()
		tbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tbtn.custom_minimum_size = Vector2(0, 62)
		tbtn.add_theme_font_size_override("font_size", 16)
		if claimed:
			tbtn.text = "RANK %s ✓\nCLAIMED" % t_key
			tbtn.disabled = true
			UiFactory.style_action_button(tbtn, Color(0.14, 0.24, 0.22), false)
		elif ready:
			tbtn.text = "CLAIM %s ✦\n+%d👑 +%d Frags" % [t_key, int(t["crowns"]), int(t["frags"])]
			UiFactory.style_action_button(tbtn, UiFactory.COL_GOLD, true)
			tbtn.pressed.connect(_on_claim_raid_tier.bind(rd.id, t_key))
		else:
			tbtn.text = "RANK %s (%dK)\n+%d💎 +%d👑" % [t_key, int(min_d / 1000), int(t["gems"]), int(t["crowns"])]
			tbtn.disabled = true
			UiFactory.style_action_button(tbtn, Color(0.12, 0.15, 0.26), false)
		tier_grid.add_child(tbtn)
	vb.add_child(tier_grid)

	var fight_btn := Button.new()
	fight_btn.custom_minimum_size = Vector2(0, 68)
	fight_btn.add_theme_font_size_override("font_size", 23)
	fight_btn.text = "✦ ENTER %d-TURN RAID (%d ⚡) ▶" % [rd.raid_turn_limit, rd.stamina_cost]
	UiFactory.style_action_button(fight_btn, COL_MYTHIC, false)
	fight_btn.pressed.connect(_on_enter_stage.bind(rd))
	vb.add_child(fight_btn)

	card.add_child(vb)
	return card


# ==================== TAB 2: MYTHIC RELIC FORGE & TRANSCENDENCE ====================

func _build_forge_tab() -> void:
	content_box.add_child(UiFactory.make_label("✦ MYTHIC ASTRAL RELIC FORGE (DETERMINISTIC TRANSMUTATION)", 23, COL_MYTHIC, HORIZONTAL_ALIGNMENT_CENTER))

	for rec in EndgameSystem.MYTHIC_RECIPES:
		var rel_id := str(rec["relic_id"])
		var rel := DataRegistry.get_relic(rel_id)
		if rel == null:
			continue
		var chk := GameState.can_craft_mythic_relic(rel_id)
		var ok := bool(chk["ok"])
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UiFactory.make_panel_style(UiFactory.COL_BG_CARD, COL_MYTHIC if ok else Color(0.55, 0.26, 0.42), 3, 18, 16, 14))
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 8)

		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 12)
		top.add_child(UiFactory.make_portrait_frame(rel.icon_path, COL_MYTHIC, Vector2(90, 90), true))
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 4)
		info.add_child(UiFactory.make_label("[MYTHIC] %s" % rel.display_name, 24, COL_MYTHIC))
		var base_b := rel.compute_bonuses(0)
		var max_b := rel.compute_bonuses(10)
		info.add_child(UiFactory.make_label("Lv.0: HP+%d ATK+%d DEF+%d SPD+%d CRIT+%d%%" % [
			int(base_b["hp"]), int(base_b["atk"]), int(base_b["def"]), int(base_b["spd"]), int(round(float(base_b["crit_rate"]) * 100.0))
		], 18, UiFactory.COL_CYAN))
		info.add_child(UiFactory.make_label("+10 MAX: HP+%d ATK+%d DEF+%d SPD+%d CRIT+%d%% CDMG+%d%%" % [
			int(max_b["hp"]), int(max_b["atk"]), int(max_b["def"]), int(max_b["spd"]),
			int(round(float(max_b["crit_rate"]) * 100.0)), int(round(float(max_b["crit_dmg"]) * 100.0))
		], 17, UiFactory.COL_GOLD))
		top.add_child(info)
		vb.add_child(top)

		var cost_txt := "RECIPE: Mythic Frags %d/%d  •  Cores %d/%d  •  Dust %d/%d  •  Gold %d/%d" % [
			GameState.get_item_count("mythic_fragment"), int(rec["mythic_fragment"]),
			GameState.get_item_count("meridian_core"), int(rec["meridian_core"]),
			GameState.get_item_count("relic_dust"), int(rec["relic_dust"]),
			GameState.gold, int(rec["gold"]),
		]
		vb.add_child(UiFactory.make_label(cost_txt, 18, UiFactory.COL_EMERALD if ok else UiFactory.COL_MUTED, HORIZONTAL_ALIGNMENT_LEFT, true))

		var craft_btn := Button.new()
		craft_btn.custom_minimum_size = Vector2(0, 62)
		craft_btn.add_theme_font_size_override("font_size", 21)
		craft_btn.text = "✦ FORGE %s ✦" % rel.display_name.to_upper()
		UiFactory.style_action_button(craft_btn, COL_MYTHIC if ok else Color(0.18, 0.20, 0.30), false)
		craft_btn.pressed.connect(_on_craft_mythic.bind(rel_id))
		vb.add_child(craft_btn)

		card.add_child(vb)
		content_box.add_child(card)

	# Section B: Mythic Transcendence (T1-T5) Roster Quick Access
	content_box.add_child(UiFactory.make_label("✦ MYTHIC TRANSCENDENCE (T1 – T5 BEYOND 6★)", 23, UiFactory.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	content_box.add_child(UiFactory.make_label("T1: +35 Start Energy  •  T3: Ascended Meridian Form (+30% ATK/+22% Crit)  •  T5: 20% Max HP Start Shield", 17, UiFactory.COL_CYAN, HORIZONTAL_ALIGNMENT_CENTER, true))

	var owned_ids: Array[String] = []
	for hid in GameState.owned_heroes.keys():
		owned_ids.append(str(hid))
	owned_ids.sort_custom(func(a: String, b: String) -> bool:
		var sa := int(GameState.owned_heroes[a].get("stars", 1))
		var sb := int(GameState.owned_heroes[b].get("stars", 1))
		if sa != sb:
			return sa > sb
		var ta := GameState.get_hero_transcendence(a)
		var tb := GameState.get_hero_transcendence(b)
		if ta != tb:
			return ta > tb
		return GameState.get_hero_power(a) > GameState.get_hero_power(b)
	)

	for hid in owned_ids:
		var bp := DataRegistry.get_hero(hid)
		if bp == null:
			continue
		var inst := GameState.get_hero_instance(hid)
		var stars := int(inst.get("stars", 1))
		var t_rank := GameState.get_hero_transcendence(hid)
		var hcard := PanelContainer.new()
		hcard.add_theme_stylebox_override("panel", UiFactory.make_panel_style(UiFactory.COL_BG_ELEVATED, COL_MYTHIC if t_rank > 0 else (UiFactory.COL_GOLD if stars >= 6 else Color(0.24, 0.30, 0.44)), 2, 14, 12, 10))
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		hb.add_child(UiFactory.make_portrait_frame(bp.portrait_path, RpgTypes.element_color(bp.element), Vector2(72, 72), t_rank > 0))
		var hinfo := VBoxContainer.new()
		hinfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var t_tag := "  [T%d]" % t_rank if t_rank > 0 else ""
		hinfo.add_child(UiFactory.make_label("%s%s  (%d★ • Lv.%d)" % [bp.display_name, t_tag, stars, int(inst.get("level", 1))], 21, COL_MYTHIC if t_rank > 0 else Color.WHITE))
		var sub := "6★ Ready for Mythic Transcendence! (CP %d)" % GameState.get_hero_power(hid) if stars >= 6 else "Awaken to 6★ first to unlock Transcendence (CP %d)" % GameState.get_hero_power(hid)
		if t_rank >= GameState.MAX_TRANSCENDENCE:
			sub = "APEX TRANSCENDED T5 MAX • CP %d" % GameState.get_hero_power(hid)
		hinfo.add_child(UiFactory.make_label(sub, 17, UiFactory.COL_GOLD if stars >= 6 else UiFactory.COL_MUTED))
		hb.add_child(hinfo)

		var open_btn := Button.new()
		open_btn.custom_minimum_size = Vector2(170, 58)
		open_btn.text = "TRANSCEND ▶" if stars >= 6 else "AWAKEN ▶"
		open_btn.add_theme_font_size_override("font_size", 18)
		UiFactory.style_action_button(open_btn, COL_MYTHIC if stars >= 6 else UiFactory.COL_CYAN, stars < 6)
		open_btn.pressed.connect(func() -> void: SceneRouter.open_modal("hero_detail", {"hero_id": hid}))
		hb.add_child(open_btn)
		hcard.add_child(hb)
		content_box.add_child(hcard)


# ==================== ACTIONS ====================

func _on_enter_stage(st: StageData) -> void:
	if not GameState.consume_stamina(st.stamina_cost):
		AudioManager.play_sfx("ui_error", true)
		GameEvents.emit_toast("Need %d Stamina!" % st.stamina_cost, UiFactory.COL_CRIMSON)
		return
	AudioManager.play_sfx("ui_confirm", true)
	SceneRouter.navigate_to("battle", {"stage_id": st.id})


func _on_claim_tower_chest(milestone: int) -> void:
	var res := GameState.claim_tower_chest(milestone)
	if bool(res.get("ok", false)):
		AudioManager.play_sfx("victory", true)
		GameEvents.emit_toast("Floor %d Chest Claimed! +%d Crowns, +%d Frags, +%d Gems!" % [
			milestone, int(res["astral_crowns"]), int(res["mythic_fragments"]), int(res["gems"])
		], UiFactory.COL_GOLD)
		refresh()
	else:
		AudioManager.play_sfx("ui_error", true)
		GameEvents.emit_toast(str(res.get("reason", "Cannot claim.")), UiFactory.COL_CRIMSON)


func _on_claim_raid_tier(raid_id: String, tier_key: String) -> void:
	var res := GameState.claim_raid_tier(raid_id, tier_key)
	if bool(res.get("ok", false)):
		AudioManager.play_sfx("victory", true)
		GameEvents.emit_toast("Raid Rank %s Claimed! +%d Crowns, +%d Frags, +%d Gems!" % [
			tier_key, int(res["crowns"]), int(res["frags"]), int(res["gems"])
		], UiFactory.COL_GOLD)
		refresh()
	else:
		AudioManager.play_sfx("ui_error", true)
		GameEvents.emit_toast(str(res.get("reason", "Cannot claim.")), UiFactory.COL_CRIMSON)


func _on_craft_mythic(relic_id: String) -> void:
	var res := GameState.craft_mythic_relic(relic_id)
	if bool(res.get("ok", false)):
		AudioManager.play_sfx("summon_ssr", true)
		var rel := DataRegistry.get_relic(relic_id)
		GameEvents.emit_toast("✦ MYTHIC RELIC FORGED: %s! Equip it in Heroes!" % (rel.display_name if rel != null else relic_id), COL_MYTHIC)
		refresh()
	else:
		AudioManager.play_sfx("ui_error", true)
		GameEvents.emit_toast(str(res.get("reason", "Insufficient materials.")), UiFactory.COL_CRIMSON)
