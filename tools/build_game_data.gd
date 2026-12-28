@tool
extends SceneTree
## Reproducible Godot 4.8 game data & theme generator for PROJECT: LEGENDS AWAKENED.
## Generates the complete beginning-to-end 12-Chapter Original Story Campaign:
## - 12 Playable Vanguards, 62 Skills, 24 Enemies & Bosses (11 Chapter Bosses)
## - 48 Story Campaign Missions (12 Chapters x 4 Stages, 9 Story-Unlockable Heroes)
## - 28 Original Visual-Novel Story Dialogues (Chapters I–XII + Grand Epilogue)
## - 10 Repeatable Trials & Endgame Boss Challenges
## - 12 Astral Relics, 14 Supply Shop Exchanges, 36 Missions (8 Daily / 12 Milestones / 16 Achievements), 3 Banners.

const E = RpgTypes.Element
const ROLE = RpgTypes.HeroRole
const RAR = RpgTypes.Rarity
const RRAR = RpgTypes.RelicRarity
const RSLOT = RpgTypes.RelicSlot
const SK = RpgTypes.SkillKind
const TGT = RpgTypes.TargetScope
const ST = RpgTypes.StatusEffectType
const QT = RpgTypes.QuestTrigger


func _init() -> void:
	_clean_dir("res://data/stages")
	_clean_dir("res://data/trials")
	_clean_dir("res://data/tower")
	_clean_dir("res://data/raids")
	_clean_dir("res://data/dialogues")
	_clean_dir("res://data/quests")
	_clean_dir("res://data/enemies")
	_clean_dir("res://data/skills")
	_clean_dir("res://data/relics")
	_clean_dir("res://data/shop")
	_build_theme()
	_build_skills()
	_build_heroes()
	_build_enemies()
	_build_relics()
	_build_dialogues()
	_build_stages()
	_build_trials_and_challenges()
	_build_tower_floors()
	_build_raids()
	_build_shop()
	_build_quests_and_achievements()
	_build_banners()
	print("[BuildGameData] Generated complete 20-Chapter Grand Finale Campaign + Endgame (80 stages, 57 dialogues, 30 Tower floors, 4 Raids, 33 enemies/bosses, 15 relics, 44 quests/achievements).")
	quit(0)


func _clean_dir(res_dir: String) -> void:
	var abs_dir := ProjectSettings.globalize_path(res_dir)
	var d := DirAccess.open(abs_dir)
	if d == null:
		return
	d.list_dir_begin()
	var fn := d.get_next()
	while not fn.is_empty():
		if not d.current_is_dir() and fn.ends_with(".tres"):
			d.remove(fn)
		fn = d.get_next()
	d.list_dir_end()


func _save_res(path: String, res: Resource) -> void:
	var dir_path := path.get_base_dir()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir_path))
	var err := ResourceSaver.save(res, path)
	if err != OK:
		push_error("Failed to save resource %s (err %d)" % [path, err])


func _make_stylebox(bg: Color, border: Color, border_w: int = 2, radius: int = 16, pad_x: int = 18, pad_y: int = 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = border_w
	sb.border_width_top = border_w
	sb.border_width_right = border_w
	sb.border_width_bottom = border_w
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


func _build_theme() -> void:
	var theme := Theme.new()
	theme.default_font_size = 28

	theme.set_stylebox("panel", "PanelContainer", _make_stylebox(Color(0.08, 0.10, 0.19, 0.94), Color(0.28, 0.36, 0.58, 0.85), 2, 18, 20, 16))
	theme.set_stylebox("panel", "Panel", _make_stylebox(Color(0.08, 0.10, 0.19, 0.94), Color(0.28, 0.36, 0.58, 0.85), 2, 18, 0, 0))

	var btn_norm := _make_stylebox(Color(0.14, 0.20, 0.36, 0.98), Color(0.45, 0.62, 0.92, 0.90), 2, 16, 22, 14)
	var btn_hover := _make_stylebox(Color(0.19, 0.27, 0.47, 1.0), Color(0.98, 0.78, 0.28, 1.0), 3, 16, 22, 14)
	var btn_press := _make_stylebox(Color(0.10, 0.15, 0.28, 1.0), Color(0.98, 0.78, 0.28, 1.0), 3, 16, 22, 14)
	var btn_dis := _make_stylebox(Color(0.12, 0.14, 0.20, 0.75), Color(0.25, 0.28, 0.36, 0.6), 2, 16, 22, 14)
	theme.set_stylebox("normal", "Button", btn_norm)
	theme.set_stylebox("hover", "Button", btn_hover)
	theme.set_stylebox("pressed", "Button", btn_press)
	theme.set_stylebox("focus", "Button", btn_hover)
	theme.set_stylebox("disabled", "Button", btn_dis)
	theme.set_color("font_color", "Button", Color(0.96, 0.97, 1.0))
	theme.set_color("font_hover_color", "Button", Color(1.0, 0.93, 0.72))
	theme.set_color("font_pressed_color", "Button", Color(1.0, 0.86, 0.48))
	theme.set_color("font_disabled_color", "Button", Color(0.55, 0.58, 0.68))
	theme.set_font_size("font_size", "Button", 28)

	theme.set_stylebox("normal", "OptionButton", btn_norm)
	theme.set_stylebox("hover", "OptionButton", btn_hover)
	theme.set_stylebox("pressed", "OptionButton", btn_press)
	theme.set_font_size("font_size", "OptionButton", 22)
	theme.set_stylebox("panel", "PopupMenu", _make_stylebox(Color(0.07, 0.09, 0.18, 0.98), Color(0.98, 0.78, 0.28, 0.9), 2, 12, 10, 10))
	theme.set_font_size("font_size", "PopupMenu", 22)

	theme.set_color("font_color", "Label", Color(0.94, 0.96, 1.0))
	theme.set_font_size("font_size", "Label", 26)
	theme.set_color("default_color", "RichTextLabel", Color(0.92, 0.95, 1.0))
	theme.set_font_size("normal_font_size", "RichTextLabel", 26)

	theme.set_stylebox("background", "ProgressBar", _make_stylebox(Color(0.05, 0.07, 0.13, 0.95), Color(0.24, 0.30, 0.46, 0.8), 2, 10, 0, 0))
	theme.set_stylebox("fill", "ProgressBar", _make_stylebox(Color(0.26, 0.84, 0.58, 1.0), Color(0.65, 0.98, 0.82, 0.8), 1, 8, 0, 0))

	theme.set_stylebox("normal", "LineEdit", _make_stylebox(Color(0.06, 0.08, 0.15, 0.96), Color(0.35, 0.48, 0.74, 0.9), 2, 12, 16, 12))
	theme.set_stylebox("focus", "LineEdit", _make_stylebox(Color(0.08, 0.11, 0.21, 1.0), Color(0.98, 0.78, 0.28, 1.0), 3, 12, 16, 12))
	theme.set_color("font_color", "LineEdit", Color(0.98, 0.98, 1.0))
	theme.set_font_size("font_size", "LineEdit", 26)

	theme.set_stylebox("slider", "HSlider", _make_stylebox(Color(0.10, 0.14, 0.26, 1.0), Color(0.32, 0.44, 0.70, 0.9), 2, 8, 0, 6))
	theme.set_stylebox("grabber_area", "HSlider", _make_stylebox(Color(0.98, 0.78, 0.28, 1.0), Color(1.0, 0.88, 0.52, 1.0), 1, 8, 0, 6))

	_save_res("res://assets/themes/legends_theme.tres", theme)


func _mk_skill(cfg: Dictionary) -> void:
	var s := SkillData.new()
	for k in cfg.keys():
		s.set(k, cfg[k])
	_save_res("res://data/skills/%s.tres" % s.id, s)


func _build_skills() -> void:
	# === 36 Playable Vanguard Skills (12 Heroes x 3) ===
	_mk_skill({"id":"kaelen_basic","display_name":"Sunsplitter Slash","description":"Strikes one enemy with a radiant solar blade.","kind":SK.BASIC,"element":E.SOLAR,"target_scope":TGT.SINGLE_ENEMY,"power_multiplier":1.05,"energy_gain":24,"vfx_color":Color(1.0,0.82,0.28)})
	_mk_skill({"id":"kaelen_active","display_name":"Meridian Breaker","description":"Heavy twin-strike that shatters armor (DEF- for 2 turns).","kind":SK.ACTIVE,"element":E.SOLAR,"target_scope":TGT.SINGLE_ENEMY,"power_multiplier":1.65,"hit_count":2,"cooldown_turns":3,"energy_gain":32,"status_effect":ST.ARMOR_BREAK,"status_chance":0.90,"status_duration":2,"status_potency":0.30,"vfx_color":Color(1.0,0.86,0.36)})
	_mk_skill({"id":"kaelen_ult","display_name":"Helios Dawn: Severance","description":"Unleashes a cataclysmic solar arc across all foes with +25% Crit Rate.","kind":SK.ULTIMATE,"element":E.SOLAR,"target_scope":TGT.ALL_ENEMIES,"power_multiplier":2.15,"hit_count":3,"energy_cost":100,"energy_gain":0,"bonus_crit_chance":0.25,"vfx_color":Color(1.0,0.88,0.40),"cut_in_quote":"Dawn breaks across the shattered sky!"})

	_mk_skill({"id":"seraphina_basic","display_name":"Tideglass Bolt","description":"Sends a luminous shard of compressed water at one enemy.","kind":SK.BASIC,"element":E.AZURE,"target_scope":TGT.SINGLE_ENEMY,"power_multiplier":0.95,"energy_gain":26,"vfx_color":Color(0.28,0.78,1.0)})
	_mk_skill({"id":"seraphina_active","display_name":"Moonwell Blessing","description":"Restores squad HP and cleanses harmful debuffs.","kind":SK.ACTIVE,"element":E.AZURE,"target_scope":TGT.ALL_ALLIES,"power_multiplier":0.0,"heal_multiplier":1.45,"cleanse_debuffs":true,"cooldown_turns":3,"energy_gain":30,"vfx_color":Color(0.32,0.92,0.86)})
	_mk_skill({"id":"seraphina_ult","display_name":"Sanctuary of the Astral Sea","description":"Massive party heal plus a shimmering Barrier Shield for 2 turns.","kind":SK.ULTIMATE,"element":E.AZURE,"target_scope":TGT.ALL_ALLIES,"power_multiplier":0.0,"heal_multiplier":2.10,"shield_multiplier":1.20,"cleanse_debuffs":true,"energy_cost":100,"energy_gain":0,"status_effect":ST.SHIELD,"status_duration":2,"status_potency":0.28,"vfx_color":Color(0.35,0.88,1.0),"cut_in_quote":"May the Moonwell shield your hearts!"})

	_mk_skill({"id":"ryohei_basic","display_name":"Cinder Draw","description":"Fast iaido cut with +10% Crit Rate.","kind":SK.BASIC,"element":E.PYRO,"target_scope":TGT.SINGLE_ENEMY,"power_multiplier":1.08,"bonus_crit_chance":0.10,"energy_gain":24,"vfx_color":Color(0.98,0.38,0.22)})
	_mk_skill({"id":"ryohei_active","display_name":"Ashfang Flurry","description":"Three blazing slashes that ignite the target with Burn for 2 turns.","kind":SK.ACTIVE,"element":E.PYRO,"target_scope":TGT.SINGLE_ENEMY,"power_multiplier":1.75,"hit_count":3,"cooldown_turns":3,"energy_gain":30,"status_effect":ST.BURN,"status_chance":0.95,"status_duration":2,"status_potency":0.10,"vfx_color":Color(1.0,0.42,0.18)})
	_mk_skill({"id":"ryohei_ult","display_name":"Crimson Horizon: Kagu-Tsuchi","description":"Devastating single-target inferno execution with +35% Crit Rate.","kind":SK.ULTIMATE,"element":E.PYRO,"target_scope":TGT.SINGLE_ENEMY,"power_multiplier":3.10,"hit_count":4,"energy_cost":100,"energy_gain":0,"bonus_crit_chance":0.35,"status_effect":ST.BURN,"status_chance":1.0,"status_duration":3,"status_potency":0.12,"vfx_color":Color(1.0,0.32,0.16),"cut_in_quote":"Nothing remains but ember and ash!"})

	_mk_skill({"id":"vespera_basic","display_name":"Rift Needle","description":"Channels shadow resonance and drains 15% of damage dealt as HP.","kind":SK.BASIC,"element":E.UMBRA,"target_scope":TGT.SINGLE_ENEMY,"power_multiplier":1.02,"life_steal_ratio":0.15,"energy_gain":25,"vfx_color":Color(0.76,0.40,1.0)})
	_mk_skill({"id":"vespera_active","display_name":"Astral Withering","description":"Strikes all enemies with eclipse gravity, inflicting ATK- for 2 turns.","kind":SK.ACTIVE,"element":E.UMBRA,"target_scope":TGT.ALL_ENEMIES,"power_multiplier":1.30,"cooldown_turns":3,"energy_gain":30,"status_effect":ST.ATK_DOWN,"status_chance":0.85,"status_duration":2,"status_potency":0.25,"vfx_color":Color(0.72,0.34,0.98)})
	_mk_skill({"id":"vespera_ult","display_name":"Requiem of the Hollow Eclipse","description":"Calls down a void singularity on all foes, breaking Armor and siphoning 25% HP.","kind":SK.ULTIMATE,"element":E.UMBRA,"target_scope":TGT.ALL_ENEMIES,"power_multiplier":2.25,"hit_count":2,"life_steal_ratio":0.25,"energy_cost":100,"energy_gain":0,"status_effect":ST.ARMOR_BREAK,"status_chance":0.95,"status_duration":2,"status_potency":0.30,"vfx_color":Color(0.84,0.36,1.0),"cut_in_quote":"Gaze into the silent eclipse!"})

	_mk_skill({"id":"lyra_basic","display_name":"Gale Arrow","description":"Swift wind-charged arrow piercing a single foe.","kind":SK.BASIC,"element":E.VERDANT,"target_scope":TGT.SINGLE_ENEMY,"power_multiplier":1.02,"energy_gain":25,"vfx_color":Color(0.28,0.90,0.55)})
	_mk_skill({"id":"lyra_active","display_name":"Tailwind Stride","description":"Accelerates the whole squad with SPD+ for 2 turns and restores 15 Energy.","kind":SK.ACTIVE,"element":E.VERDANT,"target_scope":TGT.ALL_ALLIES,"power_multiplier":0.0,"cooldown_turns":3,"energy_gain":25,"ally_energy_grant":15,"status_effect":ST.SPD_UP,"status_duration":2,"status_potency":0.28,"vfx_color":Color(0.32,0.96,0.64)})
	_mk_skill({"id":"lyra_ult","display_name":"Tempest Featherfall","description":"Rains emerald storm arrows across all enemies in a 4-hit barrage.","kind":SK.ULTIMATE,"element":E.VERDANT,"target_scope":TGT.ALL_ENEMIES,"power_multiplier":1.95,"hit_count":4,"energy_cost":100,"energy_gain":0,"bonus_crit_chance":0.18,"vfx_color":Color(0.26,0.94,0.58),"cut_in_quote":"Ride the meridian gale—not one escapes!"})

	_mk_skill({"id":"bram_basic","display_name":"Bastion Bash","description":"Heavy shield slam against one enemy.","kind":SK.BASIC,"element":E.SOLAR,"target_scope":TGT.SINGLE_ENEMY,"power_multiplier":0.98,"energy_gain":25,"vfx_color":Color(0.96,0.82,0.44)})
	_mk_skill({"id":"bram_active","display_name":"Citadel Aegis","description":"Raises Taunt and shields Bram while inspiring self DEF+.","kind":SK.ACTIVE,"element":E.SOLAR,"target_scope":TGT.SELF_ONLY,"power_multiplier":0.0,"shield_multiplier":1.65,"cooldown_turns":3,"energy_gain":34,"status_effect":ST.TAUNT,"status_duration":2,"status_potency":0.30,"vfx_color":Color(1.0,0.84,0.38)})
	_mk_skill({"id":"bram_ult","display_name":"Unbroken Dawnwall","description":"Grants the entire squad DEF+ and a formidable Solar Barrier for 2 turns.","kind":SK.ULTIMATE,"element":E.SOLAR,"target_scope":TGT.ALL_ALLIES,"power_multiplier":0.0,"shield_multiplier":1.45,"energy_cost":100,"energy_gain":0,"status_effect":ST.DEF_UP,"status_duration":2,"status_potency":0.35,"vfx_color":Color(1.0,0.86,0.42),"cut_in_quote":"Behind my shield, no legend falls!"})

	_mk_skill({"id":"mira_basic","display_name":"Spark Vial","description":"Tosses an alchemical flame ampoule at one enemy.","kind":SK.BASIC,"element":E.PYRO,"target_scope":TGT.SINGLE_ENEMY,"power_multiplier":0.98,"energy_gain":26,"vfx_color":Color(1.0,0.56,0.24)})
	_mk_skill({"id":"mira_active","display_name":"Overclock Elixir","description":"Empowers all allies with ATK+ for 2 turns and charges +25 Energy.","kind":SK.ACTIVE,"element":E.PYRO,"target_scope":TGT.ALL_ALLIES,"power_multiplier":0.0,"cooldown_turns":3,"energy_gain":24,"ally_energy_grant":25,"status_effect":ST.ATK_UP,"status_duration":2,"status_potency":0.30,"vfx_color":Color(1.0,0.68,0.22)})
	_mk_skill({"id":"mira_ult","display_name":"Grand Clockwork Supernova","description":"Detonates alchemical cores across all enemies, applying Burn and boosting squad Energy.","kind":SK.ULTIMATE,"element":E.PYRO,"target_scope":TGT.ALL_ENEMIES,"power_multiplier":1.85,"hit_count":2,"energy_cost":100,"energy_gain":0,"ally_energy_grant":20,"status_effect":ST.BURN,"status_chance":0.90,"status_duration":2,"status_potency":0.10,"vfx_color":Color(1.0,0.50,0.18),"cut_in_quote":"Full resonance pressure—detonate!"})

	_mk_skill({"id":"soraia_basic","display_name":"Chime Pulse","description":"Rings a crystalline wind chime that slices one foe with resonant air.","kind":SK.BASIC,"element":E.VERDANT,"target_scope":TGT.SINGLE_ENEMY,"power_multiplier":0.96,"energy_gain":26,"vfx_color":Color(0.38,0.94,0.72)})
	_mk_skill({"id":"soraia_active","display_name":"Zephyr Cadence","description":"Heals all allies and grants DEF+ for 2 turns with harmonic winds.","kind":SK.ACTIVE,"element":E.VERDANT,"target_scope":TGT.ALL_ALLIES,"power_multiplier":0.0,"heal_multiplier":1.15,"cooldown_turns":3,"energy_gain":30,"status_effect":ST.DEF_UP,"status_duration":2,"status_potency":0.28,"vfx_color":Color(0.36,0.96,0.76)})
	_mk_skill({"id":"soraia_ult","display_name":"Symphony of the Cloudsea","description":"Restores squad HP, cleanses debuffs, and accelerates the whole squad with SPD+ & +20 Energy.","kind":SK.ULTIMATE,"element":E.VERDANT,"target_scope":TGT.ALL_ALLIES,"power_multiplier":0.0,"heal_multiplier":1.55,"cleanse_debuffs":true,"ally_energy_grant":20,"energy_cost":100,"energy_gain":0,"status_effect":ST.SPD_UP,"status_duration":2,"status_potency":0.30,"vfx_color":Color(0.40,0.98,0.78),"cut_in_quote":"Hear the sky-fleet winds turn the tide!"})

	_mk_skill({"id":"talen_basic","display_name":"Glacier Thrust","description":"Piercing lance strike with a 45% chance to inflict Slow.","kind":SK.BASIC,"element":E.AZURE,"target_scope":TGT.SINGLE_ENEMY,"power_multiplier":1.00,"energy_gain":24,"status_effect":ST.CHILL,"status_chance":0.45,"status_duration":2,"status_potency":0.22,"vfx_color":Color(0.38,0.82,1.0)})
	_mk_skill({"id":"talen_active","display_name":"Permafrost Skewer","description":"Freezing halberd strike that deals solid damage and can Stun for 1 turn.","kind":SK.ACTIVE,"element":E.AZURE,"target_scope":TGT.SINGLE_ENEMY,"power_multiplier":1.52,"cooldown_turns":3,"energy_gain":30,"status_effect":ST.STUN,"status_chance":0.65,"status_duration":1,"status_potency":1.0,"vfx_color":Color(0.45,0.88,1.0)})
	_mk_skill({"id":"talen_ult","display_name":"Meridian Whiteout","description":"Sweeps all enemies with glacial lances, inflicting Slow across the battlefield.","kind":SK.ULTIMATE,"element":E.AZURE,"target_scope":TGT.ALL_ENEMIES,"power_multiplier":1.80,"hit_count":2,"energy_cost":100,"energy_gain":0,"status_effect":ST.CHILL,"status_chance":0.95,"status_duration":2,"status_potency":0.28,"vfx_color":Color(0.48,0.92,1.0),"cut_in_quote":"Stand still beneath the northern frost!"})

	_mk_skill({"id":"darius_basic","display_name":"Anvil Cleave","description":"Heavy furnace-axe chop slamming a single enemy.","kind":SK.BASIC,"element":E.PYRO,"target_scope":TGT.SINGLE_ENEMY,"power_multiplier":1.02,"energy_gain":24,"vfx_color":Color(0.98,0.48,0.22)})
	_mk_skill({"id":"darius_active","display_name":"Slag Bulwark","description":"Forges a molten barrier around Darius and raises Taunt for 2 turns.","kind":SK.ACTIVE,"element":E.PYRO,"target_scope":TGT.SELF_ONLY,"power_multiplier":0.0,"shield_multiplier":1.45,"cooldown_turns":3,"energy_gain":32,"status_effect":ST.TAUNT,"status_duration":2,"status_potency":0.25,"vfx_color":Color(1.0,0.58,0.20)})
	_mk_skill({"id":"darius_ult","display_name":"Volcanic Sunder","description":"Crushes all foes with a molten shockwave, inflicting Burn for 2 turns.","kind":SK.ULTIMATE,"element":E.PYRO,"target_scope":TGT.ALL_ENEMIES,"power_multiplier":1.78,"hit_count":2,"energy_cost":100,"energy_gain":0,"status_effect":ST.BURN,"status_chance":0.85,"status_duration":2,"status_potency":0.10,"vfx_color":Color(1.0,0.40,0.16),"cut_in_quote":"Tempered in iron—unbroken in flame!"})

	_mk_skill({"id":"elowen_basic","display_name":"Bramble Dart","description":"Launches a glowing botanical dart at one foe.","kind":SK.BASIC,"element":E.VERDANT,"target_scope":TGT.SINGLE_ENEMY,"power_multiplier":0.94,"energy_gain":26,"vfx_color":Color(0.32,0.88,0.46)})
	_mk_skill({"id":"elowen_active","display_name":"Dewdrop Poultice","description":"Strongly heals the most injured ally, cleanses debuffs, and grants DEF+.","kind":SK.ACTIVE,"element":E.VERDANT,"target_scope":TGT.SINGLE_ALLY,"power_multiplier":0.0,"heal_multiplier":1.95,"cleanse_debuffs":true,"cooldown_turns":2,"energy_gain":30,"status_effect":ST.DEF_UP,"status_duration":2,"status_potency":0.25,"vfx_color":Color(0.38,0.96,0.56)})
	_mk_skill({"id":"elowen_ult","display_name":"Bloom of the Elder Canopy","description":"Bathes the entire squad in lantern light, healing all allies and granting a Barrier.","kind":SK.ULTIMATE,"element":E.VERDANT,"target_scope":TGT.ALL_ALLIES,"power_multiplier":0.0,"heal_multiplier":1.65,"shield_multiplier":0.90,"energy_cost":100,"energy_gain":0,"status_effect":ST.SHIELD,"status_duration":2,"status_potency":0.22,"vfx_color":Color(0.42,0.98,0.62),"cut_in_quote":"Even in shattered stone, life blooms anew!"})

	_mk_skill({"id":"noxian_basic","display_name":"Shadow Fang","description":"Quick twin-dagger slash with +12% Crit Rate.","kind":SK.BASIC,"element":E.UMBRA,"target_scope":TGT.SINGLE_ENEMY,"power_multiplier":1.04,"hit_count":2,"bonus_crit_chance":0.12,"energy_gain":25,"vfx_color":Color(0.74,0.42,0.98)})
	_mk_skill({"id":"noxian_active","display_name":"Rift Mark","description":"Exposes an enemy's weak point with Armor Break (DEF- for 2 turns).","kind":SK.ACTIVE,"element":E.UMBRA,"target_scope":TGT.SINGLE_ENEMY,"power_multiplier":1.48,"cooldown_turns":3,"energy_gain":30,"status_effect":ST.ARMOR_BREAK,"status_chance":0.95,"status_duration":2,"status_potency":0.30,"vfx_color":Color(0.80,0.40,1.0)})
	_mk_skill({"id":"noxian_ult","display_name":"Phantom Step: Nightfall","description":"High-speed 3-hit eclipse ambush dealing lethal single-target damage with +25% Crit Rate.","kind":SK.ULTIMATE,"element":E.UMBRA,"target_scope":TGT.SINGLE_ENEMY,"power_multiplier":2.55,"hit_count":3,"energy_cost":100,"energy_gain":0,"bonus_crit_chance":0.25,"status_effect":ST.ATK_DOWN,"status_chance":0.85,"status_duration":2,"status_potency":0.22,"vfx_color":Color(0.76,0.34,1.0),"cut_in_quote":"Too late—I already crossed your shadow."})

	# === 26 Enemy & Chapter Boss Skills ===
	_mk_skill({"id":"enemy_strike","display_name":"Rift Claw","description":"Basic corrupted strike.","kind":SK.BASIC,"element":E.UMBRA,"target_scope":TGT.SINGLE_ENEMY,"power_multiplier":0.92,"energy_gain":25,"vfx_color":Color(0.86,0.34,0.62)})
	_mk_skill({"id":"enemy_flame_bolt","display_name":"Cinder Volley","description":"Molten bolt inflicting Burn.","kind":SK.ACTIVE,"element":E.PYRO,"target_scope":TGT.SINGLE_ENEMY,"power_multiplier":1.28,"cooldown_turns":3,"energy_gain":30,"status_effect":ST.BURN,"status_chance":0.70,"status_duration":2,"status_potency":0.08,"vfx_color":Color(1.0,0.40,0.22)})
	_mk_skill({"id":"enemy_thorn_whip","display_name":"Bramble Lash","description":"Verdant lash slowing its target.","kind":SK.ACTIVE,"element":E.VERDANT,"target_scope":TGT.SINGLE_ENEMY,"power_multiplier":1.24,"cooldown_turns":3,"energy_gain":30,"status_effect":ST.CHILL,"status_chance":0.65,"status_duration":2,"status_potency":0.20,"vfx_color":Color(0.32,0.86,0.48)})
	_mk_skill({"id":"enemy_tide_slam","display_name":"Abyssal Undertow","description":"Crushing wave hitting all Vanguards.","kind":SK.ACTIVE,"element":E.AZURE,"target_scope":TGT.ALL_ENEMIES,"power_multiplier":0.95,"cooldown_turns":3,"energy_gain":30,"vfx_color":Color(0.28,0.72,0.98)})
	_mk_skill({"id":"enemy_dark_mend","display_name":"Hollow Renewal","description":"Restores HP to corrupted allies.","kind":SK.ACTIVE,"element":E.UMBRA,"target_scope":TGT.ALL_ALLIES,"power_multiplier":0.0,"heal_multiplier":1.10,"cooldown_turns":4,"energy_gain":28,"vfx_color":Color(0.78,0.42,0.96)})
	_mk_skill({"id":"enemy_pyro_breath","display_name":"Magma Breath","description":"Searing drake flame hitting all Vanguards with Burn.","kind":SK.ACTIVE,"element":E.PYRO,"target_scope":TGT.ALL_ENEMIES,"power_multiplier":0.98,"cooldown_turns":3,"energy_gain":30,"status_effect":ST.BURN,"status_chance":0.65,"status_duration":2,"status_potency":0.08,"vfx_color":Color(1.0,0.36,0.18)})
	_mk_skill({"id":"enemy_frost_aegis","display_name":"Glacial Bulwark","description":"Shields enemy frontline and chills a Vanguard.","kind":SK.ACTIVE,"element":E.AZURE,"target_scope":TGT.SINGLE_ENEMY,"power_multiplier":1.20,"cooldown_turns":3,"energy_gain":30,"status_effect":ST.CHILL,"status_chance":0.75,"status_duration":2,"status_potency":0.22,"vfx_color":Color(0.36,0.86,1.0)})
	_mk_skill({"id":"enemy_gale_dive","display_name":"Tempest Talon","description":"High-crit wind dive strike.","kind":SK.ACTIVE,"element":E.VERDANT,"target_scope":TGT.SINGLE_ENEMY,"power_multiplier":1.36,"bonus_crit_chance":0.18,"cooldown_turns":3,"energy_gain":32,"vfx_color":Color(0.32,0.96,0.68)})
	_mk_skill({"id":"enemy_solar_smite","display_name":"Sunforge Judgment","description":"Radiant strike breaking Vanguard armor.","kind":SK.ACTIVE,"element":E.SOLAR,"target_scope":TGT.SINGLE_ENEMY,"power_multiplier":1.40,"cooldown_turns":3,"energy_gain":32,"status_effect":ST.ARMOR_BREAK,"status_chance":0.75,"status_duration":2,"status_potency":0.25,"vfx_color":Color(1.0,0.82,0.28)})
	_mk_skill({"id":"enemy_void_siphon","display_name":"Eclipse Reap","description":"Drains HP and reduces target Attack.","kind":SK.ACTIVE,"element":E.UMBRA,"target_scope":TGT.SINGLE_ENEMY,"power_multiplier":1.38,"life_steal_ratio":0.25,"cooldown_turns":3,"energy_gain":32,"status_effect":ST.ATK_DOWN,"status_chance":0.75,"status_duration":2,"status_potency":0.22,"vfx_color":Color(0.78,0.34,1.0)})
	_mk_skill({"id":"enemy_astral_quake","display_name":"Meridian Tremor","description":"Heavy seismic shockwave across the squad.","kind":SK.ACTIVE,"element":E.SOLAR,"target_scope":TGT.ALL_ENEMIES,"power_multiplier":1.12,"cooldown_turns":3,"energy_gain":32,"vfx_color":Color(1.0,0.74,0.32)})

	# Chapter Boss Signature Skills & Ultimates
	_mk_skill({"id":"boss_valkor_cleave","display_name":"Shattered Spire Cleave","description":"Crushes a Vanguard and breaks Armor.","kind":SK.ACTIVE,"element":E.SOLAR,"target_scope":TGT.SINGLE_ENEMY,"power_multiplier":1.55,"cooldown_turns":3,"energy_gain":34,"status_effect":ST.ARMOR_BREAK,"status_chance":0.85,"status_duration":2,"status_potency":0.25,"vfx_color":Color(1.0,0.72,0.22)})
	_mk_skill({"id":"boss_valkor_ult","display_name":"Cataclysm of the Cracked Spire","description":"Unleashes molten solar fissures across the entire squad.","kind":SK.ULTIMATE,"element":E.SOLAR,"target_scope":TGT.ALL_ENEMIES,"power_multiplier":1.55,"hit_count":2,"energy_cost":100,"energy_gain":0,"vfx_color":Color(1.0,0.68,0.20),"cut_in_quote":"None may trespass the fractured throne!"})
	_mk_skill({"id":"boss_nereia_song","display_name":"Abyssal Dirge","description":"Chills all Vanguards and weakens their Attack.","kind":SK.ACTIVE,"element":E.AZURE,"target_scope":TGT.ALL_ENEMIES,"power_multiplier":1.08,"cooldown_turns":3,"energy_gain":32,"status_effect":ST.ATK_DOWN,"status_chance":0.80,"status_duration":2,"status_potency":0.22,"vfx_color":Color(0.24,0.78,1.0)})
	_mk_skill({"id":"boss_nereia_ult","display_name":"Deluge of the Sunken Vault","description":"Calls an overwhelming crystal tsunami across the squad while healing herself.","kind":SK.ULTIMATE,"element":E.AZURE,"target_scope":TGT.ALL_ENEMIES,"power_multiplier":1.62,"life_steal_ratio":0.25,"energy_cost":100,"energy_gain":0,"vfx_color":Color(0.28,0.88,1.0),"cut_in_quote":"Sink forever into the luminous deep!"})
	_mk_skill({"id":"boss_ignivar_ult","display_name":"Crucible Meltdown","description":"Erupts furnace magma across all Vanguards with severe Burn.","kind":SK.ULTIMATE,"element":E.PYRO,"target_scope":TGT.ALL_ENEMIES,"power_multiplier":1.64,"hit_count":2,"energy_cost":100,"energy_gain":0,"status_effect":ST.BURN,"status_chance":0.95,"status_duration":2,"status_potency":0.10,"vfx_color":Color(1.0,0.36,0.14),"cut_in_quote":"Melt into slag within the Ashen Forge!"})
	_mk_skill({"id":"boss_sylvara_ult","display_name":"Blighted Canopy Bloom","description":"Ensnares the squad in venomous thorns while draining life.","kind":SK.ULTIMATE,"element":E.VERDANT,"target_scope":TGT.ALL_ENEMIES,"power_multiplier":1.62,"life_steal_ratio":0.22,"energy_cost":100,"energy_gain":0,"status_effect":ST.CHILL,"status_chance":0.90,"status_duration":2,"status_potency":0.24,"vfx_color":Color(0.26,0.92,0.52),"cut_in_quote":"The Emerald Canopy reclaims every intruder!"})
	_mk_skill({"id":"boss_borealis_ult","display_name":"Permafrost Cataclysm","description":"Freezes the battlefield with glacial storms and Stun chill.","kind":SK.ULTIMATE,"element":E.AZURE,"target_scope":TGT.ALL_ENEMIES,"power_multiplier":1.66,"hit_count":2,"energy_cost":100,"energy_gain":0,"status_effect":ST.CHILL,"status_chance":0.95,"status_duration":2,"status_potency":0.28,"vfx_color":Color(0.38,0.88,1.0),"cut_in_quote":"Endure eternity in Northreach ice!"})
	_mk_skill({"id":"boss_zephyrus_ult","display_name":"Cyclone Armada Barrage","description":"Fires pressurized gale cannons across all Vanguards.","kind":SK.ULTIMATE,"element":E.VERDANT,"target_scope":TGT.ALL_ENEMIES,"power_multiplier":1.68,"hit_count":3,"energy_cost":100,"energy_gain":0,"status_effect":ST.ATK_DOWN,"status_chance":0.85,"status_duration":2,"status_potency":0.22,"vfx_color":Color(0.30,0.96,0.72),"cut_in_quote":"Full turbine overdrive—scatter into the Cloudsea!"})
	_mk_skill({"id":"boss_aurelion_ult","display_name":"Edict of the Clockwork Sun","description":"Blinding solar judgment shattering squad defenses.","kind":SK.ULTIMATE,"element":E.SOLAR,"target_scope":TGT.ALL_ENEMIES,"power_multiplier":1.72,"hit_count":2,"energy_cost":100,"energy_gain":0,"status_effect":ST.ARMOR_BREAK,"status_chance":0.90,"status_duration":2,"status_potency":0.28,"vfx_color":Color(1.0,0.84,0.26),"cut_in_quote":"Kneel before the unyielding Sunforge!"})
	_mk_skill({"id":"boss_nyxaria_ult","display_name":"Astrolabe Singularity","description":"Collapses starlight across all Vanguards, siphoning vitality.","kind":SK.ULTIMATE,"element":E.UMBRA,"target_scope":TGT.ALL_ENEMIES,"power_multiplier":1.74,"life_steal_ratio":0.25,"energy_cost":100,"energy_gain":0,"status_effect":ST.ATK_DOWN,"status_chance":0.90,"status_duration":2,"status_potency":0.26,"vfx_color":Color(0.78,0.34,1.0),"cut_in_quote":"Every constellation ends inside my eclipse!"})
	_mk_skill({"id":"boss_leviathor_ult","display_name":"Maelstrom Trench Devourer","description":"Crushing abyssal vortex ripping across all Vanguards.","kind":SK.ULTIMATE,"element":E.AZURE,"target_scope":TGT.ALL_ENEMIES,"power_multiplier":1.76,"hit_count":3,"energy_cost":100,"energy_gain":0,"status_effect":ST.ARMOR_BREAK,"status_chance":0.85,"status_duration":2,"status_potency":0.26,"vfx_color":Color(0.22,0.76,1.0),"cut_in_quote":"Be swallowed by the fathomless Meridian Trench!"})
	_mk_skill({"id":"boss_kagutsuchi_ult","display_name":"Zero-Point Cinder Slash","description":"Incandescent inferno execution burning all Vanguards.","kind":SK.ULTIMATE,"element":E.PYRO,"target_scope":TGT.ALL_ENEMIES,"power_multiplier":1.80,"hit_count":3,"energy_cost":100,"energy_gain":0,"bonus_crit_chance":0.20,"status_effect":ST.BURN,"status_chance":1.0,"status_duration":3,"status_potency":0.12,"vfx_color":Color(1.0,0.28,0.14),"cut_in_quote":"Ash to ash—let the Crimson Crucible consume you!"})
	_mk_skill({"id":"boss_malakor_ult","display_name":"Sovereign Eclipse: Rift Collapse","description":"Tears open the Umbral Meridian across all Vanguards with Armor Break.","kind":SK.ULTIMATE,"element":E.UMBRA,"target_scope":TGT.ALL_ENEMIES,"power_multiplier":1.86,"hit_count":3,"energy_cost":100,"energy_gain":0,"status_effect":ST.ARMOR_BREAK,"status_chance":0.95,"status_duration":2,"status_potency":0.28,"vfx_color":Color(0.86,0.26,0.98),"cut_in_quote":"Witness the silence beyond the stars!"})
	_mk_skill({"id":"boss_malakor_ascended_ult","display_name":"Shattered Meridian: Sovereign Cataclysm","description":"Unleashes Ascended Eclipse convergence across all Vanguards, shattering armor and siphoning vitality.","kind":SK.ULTIMATE,"element":E.UMBRA,"target_scope":TGT.ALL_ENEMIES,"power_multiplier":2.05,"hit_count":4,"life_steal_ratio":0.18,"energy_cost":100,"energy_gain":0,"status_effect":ST.ARMOR_BREAK,"status_chance":1.0,"status_duration":3,"status_potency":0.30,"vfx_color":Color(1.0,0.34,0.56),"cut_in_quote":"Ascend above the shattered sky—or dissolve into the Meridian!"})

	# Chapters 13-20 Finale Saga Boss Ultimates (Acts V & VI)
	_mk_skill({"id":"boss_solon_ult","display_name":"Celestial Pier: Dawn Decree","description":"Calls down starlight spears across all Vanguards, breaking defenses.","kind":SK.ULTIMATE,"element":E.SOLAR,"target_scope":TGT.ALL_ENEMIES,"power_multiplier":1.88,"hit_count":3,"energy_cost":100,"energy_gain":0,"status_effect":ST.ARMOR_BREAK,"status_chance":0.95,"status_duration":2,"status_potency":0.28,"vfx_color":Color(1.0,0.88,0.36),"cut_in_quote":"No mortal vessel crosses the Starlight Archipelago unjudged!"})
	_mk_skill({"id":"boss_thalassia_ult","display_name":"Mirror-Tide Astral Deluge","description":"Engulfs the squad in celestial tides, inflicting Chill while siphoning HP.","kind":SK.ULTIMATE,"element":E.AZURE,"target_scope":TGT.ALL_ENEMIES,"power_multiplier":1.90,"hit_count":3,"life_steal_ratio":0.20,"energy_cost":100,"energy_gain":0,"status_effect":ST.CHILL,"status_chance":0.95,"status_duration":2,"status_potency":0.28,"vfx_color":Color(0.32,0.86,1.0),"cut_in_quote":"Behold your reflection drowned in starlit water!"})
	_mk_skill({"id":"boss_vyridian_ult","display_name":"World-Root Genesis Pulse","description":"Shakes the celestial canopy with primordial roots, weakening Vanguard ATK.","kind":SK.ULTIMATE,"element":E.VERDANT,"target_scope":TGT.ALL_ENEMIES,"power_multiplier":1.92,"hit_count":3,"life_steal_ratio":0.22,"energy_cost":100,"energy_gain":0,"status_effect":ST.ATK_DOWN,"status_chance":0.95,"status_duration":2,"status_potency":0.28,"vfx_color":Color(0.28,0.96,0.58),"cut_in_quote":"All sky-continents return to the Elder Root!"})
	_mk_skill({"id":"boss_pyraxion_ult","display_name":"Supernova Crucible Detonation","description":"Ignites the Star-Forge Caldera across all Vanguards with relentless Burn.","kind":SK.ULTIMATE,"element":E.PYRO,"target_scope":TGT.ALL_ENEMIES,"power_multiplier":1.96,"hit_count":3,"bonus_crit_chance":0.22,"energy_cost":100,"energy_gain":0,"status_effect":ST.BURN,"status_chance":1.0,"status_duration":3,"status_potency":0.12,"vfx_color":Color(1.0,0.38,0.16),"cut_in_quote":"Stars are born in fire—and you shall end in it!"})
	_mk_skill({"id":"boss_chronovar_ult","display_name":"Hourglass of Shattered Epochs","description":"Rewinds meridian momentum across all Vanguards with heavy Chill and damage.","kind":SK.ULTIMATE,"element":E.AZURE,"target_scope":TGT.ALL_ENEMIES,"power_multiplier":1.98,"hit_count":4,"energy_cost":100,"energy_gain":0,"status_effect":ST.CHILL,"status_chance":1.0,"status_duration":3,"status_potency":0.30,"vfx_color":Color(0.52,0.78,1.0),"cut_in_quote":"Your victory was undone before you even drew breath!"})
	_mk_skill({"id":"boss_umbrathos_ult","display_name":"Primordial Eclipse Mirror","description":"Fractures reality in void glass, shattering Armor and draining squad HP.","kind":SK.ULTIMATE,"element":E.UMBRA,"target_scope":TGT.ALL_ENEMIES,"power_multiplier":2.02,"hit_count":4,"life_steal_ratio":0.22,"energy_cost":100,"energy_gain":0,"status_effect":ST.ARMOR_BREAK,"status_chance":1.0,"status_duration":3,"status_potency":0.30,"vfx_color":Color(0.80,0.30,1.0),"cut_in_quote":"Every dawn casts the First Shadow—behold the Mirror!"})
	_mk_skill({"id":"boss_seraphiel_ult","display_name":"Judgement of Twelve Constellations","description":"Channels twelve astral beams across all Vanguards with high Crit Rate.","kind":SK.ULTIMATE,"element":E.SOLAR,"target_scope":TGT.ALL_ENEMIES,"power_multiplier":2.06,"hit_count":4,"bonus_crit_chance":0.25,"energy_cost":100,"energy_gain":0,"status_effect":ST.ATK_DOWN,"status_chance":0.95,"status_duration":2,"status_potency":0.28,"vfx_color":Color(1.0,0.90,0.44),"cut_in_quote":"Twelve constellations bear witness—prove Aethelgard worthy to endure!"})
	_mk_skill({"id":"boss_aethelon_ult","display_name":"Eternal Meridian: Cosmic Rewriting","description":"THE TRUE FINAL BOSS ULTIMATE: Collapses every ley-line across the squad with Armor Break and cosmic drain.","kind":SK.ULTIMATE,"element":E.UMBRA,"target_scope":TGT.ALL_ENEMIES,"power_multiplier":2.16,"hit_count":5,"life_steal_ratio":0.20,"bonus_crit_chance":0.25,"energy_cost":100,"energy_gain":0,"status_effect":ST.ARMOR_BREAK,"status_chance":1.0,"status_duration":3,"status_potency":0.32,"vfx_color":Color(1.0,0.40,0.68),"cut_in_quote":"I forged the sky and its laws—show me the will that surpasses Eternity!"})


func _mk_hero(cfg: Dictionary) -> void:
	var h := HeroData.new()
	for k in cfg.keys():
		h.set(k, cfg[k])
	_save_res("res://data/heroes/%s.tres" % h.id, h)


func _build_heroes() -> void:
	# 4 SSR Vanguards
	_mk_hero({
		"id":"kaelen_voss","display_name":"Kaelen Voss","title":"Dawnblade Striker","faction":"Dawnbreaker Order",
		"lore":"Bearer of the fractured sun-blade Helios Arc. Sworn to mend the shattered sky-citadels of Aethelgard before the Umbral Rift swallows the clouds.",
		"recruitment_quote":"Helios Arc answers your resonance, Commander. Point me toward the Rift!",
		"element":E.SOLAR,"role":ROLE.STRIKER,"rarity":RAR.SSR,"base_stars":3,
		"portrait_path":"res://assets/art/portraits/hero_kaelen_voss.png",
		"card_art_path":"res://assets/art/cards/card_kaelen_voss.png",
		"accent_color":Color(1.0,0.80,0.28),
		"base_hp":1220,"base_atk":182,"base_def":94,"base_spd":112,"base_crit_rate":0.16,"base_crit_dmg":1.60,
		"hp_growth":86.0,"atk_growth":14.2,"def_growth":7.2,"spd_growth":0.7,
		"basic_skill_id":"kaelen_basic","active_skill_id":"kaelen_active","ultimate_skill_id":"kaelen_ult",
		"passive_name":"Solar Meridian","passive_description":"Deals +10% bonus damage against enemies suffering from Armor Break."
	})
	_mk_hero({
		"id":"seraphina_lin","display_name":"Seraphina Lin","title":"Tideweaver Oracle","faction":"Moonwell Conclave",
		"lore":"Keeper of the luminous Moonwell Loom. Her water-crystal resonance mends both shattered spirits and fractured astral ley-lines.",
		"recruitment_quote":"The tides whispered your name, Commander. My sanctuary stands with your squad.",
		"element":E.AZURE,"role":ROLE.ORACLE,"rarity":RAR.SSR,"base_stars":3,
		"portrait_path":"res://assets/art/portraits/hero_seraphina_lin.png",
		"card_art_path":"res://assets/art/cards/card_seraphina_lin.png",
		"accent_color":Color(0.28,0.78,1.0),
		"base_hp":1340,"base_atk":148,"base_def":106,"base_spd":108,"base_crit_rate":0.10,"base_crit_dmg":1.50,
		"hp_growth":94.0,"atk_growth":11.5,"def_growth":8.0,"spd_growth":0.6,
		"basic_skill_id":"seraphina_basic","active_skill_id":"seraphina_active","ultimate_skill_id":"seraphina_ult",
		"passive_name":"Luminous Flow","passive_description":"Healing skills scale powerfully with ATK and cleanse debilitating Rift curses."
	})
	_mk_hero({
		"id":"ryohei_kurogane","display_name":"Ryohei Kurogane","title":"Cinder Ronin","faction":"Ashen Forge Clan",
		"lore":"A wandering blade-master who tempered his katana in the heart of a fallen star-furnace. Strikes with relentless volcanic precision.",
		"recruitment_quote":"A worthy commander? Good—my blade hungers for stronger adversaries.",
		"element":E.PYRO,"role":ROLE.STRIKER,"rarity":RAR.SSR,"base_stars":3,
		"portrait_path":"res://assets/art/portraits/hero_ryohei_kurogane.png",
		"card_art_path":"res://assets/art/cards/card_ryohei_kurogane.png",
		"accent_color":Color(0.98,0.36,0.22),
		"base_hp":1120,"base_atk":198,"base_def":84,"base_spd":118,"base_crit_rate":0.22,"base_crit_dmg":1.72,
		"hp_growth":78.0,"atk_growth":15.4,"def_growth":6.4,"spd_growth":0.8,
		"basic_skill_id":"ryohei_basic","active_skill_id":"ryohei_active","ultimate_skill_id":"ryohei_ult",
		"passive_name":"Ember Stance","passive_description":"High natural Crit Rate & Crit DMG maximize single-target boss execution."
	})
	_mk_hero({
		"id":"vespera_nyx","display_name":"Vespera Nyx","title":"Eclipse Weaver","faction":"Astral Observatory",
		"lore":"Former archivist of the Umbral Spire who turned forbidden eclipse geometry into a weapon to seal the Rift from within.",
		"recruitment_quote":"You summoned shadow to mend the stars... intriguing choice, Commander.",
		"element":E.UMBRA,"role":ROLE.ARCANIST,"rarity":RAR.SSR,"base_stars":3,
		"portrait_path":"res://assets/art/portraits/hero_vespera_nyx.png",
		"card_art_path":"res://assets/art/cards/card_vespera_nyx.png",
		"accent_color":Color(0.74,0.38,0.98),
		"base_hp":1160,"base_atk":190,"base_def":88,"base_spd":114,"base_crit_rate":0.15,"base_crit_dmg":1.62,
		"hp_growth":82.0,"atk_growth":14.8,"def_growth":6.8,"spd_growth":0.7,
		"basic_skill_id":"vespera_basic","active_skill_id":"vespera_active","ultimate_skill_id":"vespera_ult",
		"passive_name":"Void Siphon","passive_description":"Sustains herself through life-draining eclipse sorcery while weakening enemy offenses."
	})

	# 4 SR Vanguards
	_mk_hero({
		"id":"lyra_sylphwind","display_name":"Lyra Sylphwind","title":"Tempest Archer","faction":"Cloudsea Striders",
		"lore":"Pathfinder of the upper wind-currents who scouts drifting islands ahead of the Dawnbreaker airships.",
		"recruitment_quote":"Winds are clear and my quiver's full—ready to outrun the storm!",
		"element":E.VERDANT,"role":ROLE.RANGER,"rarity":RAR.SR,"base_stars":2,
		"portrait_path":"res://assets/art/portraits/hero_lyra_sylphwind.png",
		"card_art_path":"res://assets/art/cards/card_lyra_sylphwind.png",
		"accent_color":Color(0.24,0.88,0.54),
		"base_hp":1080,"base_atk":164,"base_def":82,"base_spd":124,"base_crit_rate":0.16,"base_crit_dmg":1.58,
		"hp_growth":74.0,"atk_growth":12.8,"def_growth":6.2,"spd_growth":0.85,
		"basic_skill_id":"lyra_basic","active_skill_id":"lyra_active","ultimate_skill_id":"lyra_ult",
		"passive_name":"Jetstream Tempo","passive_description":"Acts first in most encounters, accelerating allies' Action Gauges."
	})
	_mk_hero({
		"id":"bram_ironbastion","display_name":"Bram Ironbastion","title":"Aegis Warden","faction":"Dawnbreaker Order",
		"lore":"Veteran citadel sentinel whose sun-crested tower shield held the Meridian Bridge alone for three days against the first Hollowborn wave.",
		"recruitment_quote":"Bram Ironbastion reporting! Place me on the frontline—nothing gets past.",
		"element":E.SOLAR,"role":ROLE.GUARDIAN,"rarity":RAR.SR,"base_stars":2,
		"portrait_path":"res://assets/art/portraits/hero_bram_ironbastion.png",
		"card_art_path":"res://assets/art/cards/card_bram_ironbastion.png",
		"accent_color":Color(0.95,0.78,0.36),
		"base_hp":1540,"base_atk":132,"base_def":138,"base_spd":96,"base_crit_rate":0.08,"base_crit_dmg":1.45,
		"hp_growth":108.0,"atk_growth":9.8,"def_growth":10.4,"spd_growth":0.45,
		"basic_skill_id":"bram_basic","active_skill_id":"bram_active","ultimate_skill_id":"bram_ult",
		"passive_name":"Bulwark Vow","passive_description":"Draws single-target enemy strikes onto himself while fortifying squad defenses."
	})
	_mk_hero({
		"id":"mira_emberheart","display_name":"Mira Emberheart","title":"Spark Alchemist","faction":"Brasswork Guild",
		"lore":"Brilliant sky-dock inventor who bottles condensed resonance sparks into tactical combat tonics.",
		"recruitment_quote":"Whoa, nice Resonance Spire! Hand me a wrench and watch this squad overclock!",
		"element":E.PYRO,"role":ROLE.SPECIALIST,"rarity":RAR.SR,"base_stars":2,
		"portrait_path":"res://assets/art/portraits/hero_mira_emberheart.png",
		"card_art_path":"res://assets/art/cards/card_mira_emberheart.png",
		"accent_color":Color(1.0,0.58,0.22),
		"base_hp":1140,"base_atk":156,"base_def":92,"base_spd":115,"base_crit_rate":0.12,"base_crit_dmg":1.52,
		"hp_growth":80.0,"atk_growth":12.0,"def_growth":7.0,"spd_growth":0.7,
		"basic_skill_id":"mira_basic","active_skill_id":"mira_active","ultimate_skill_id":"mira_ult",
		"passive_name":"Resonance Catalyst","passive_description":"Supercharges squad Awakening Gauges for rapid back-to-back Ultimates."
	})
	_mk_hero({
		"id":"soraia_windcrest","display_name":"Soraia Windcrest","title":"Cloudsea Tactician","faction":"Cloudsea Striders",
		"lore":"Chief aerial navigator of the Dawnbreaker Sky-Fleet who weaves crystalline wind-chimes to guide airships through Rift tempests.",
		"recruitment_quote":"The meridian currents align in your favor. Let us chart a victory together.",
		"element":E.VERDANT,"role":ROLE.ORACLE,"rarity":RAR.SR,"base_stars":2,
		"portrait_path":"res://assets/art/portraits/hero_soraia_windcrest.png",
		"card_art_path":"res://assets/art/cards/card_soraia_windcrest.png",
		"accent_color":Color(0.36,0.92,0.74),
		"base_hp":1240,"base_atk":144,"base_def":102,"base_spd":116,"base_crit_rate":0.10,"base_crit_dmg":1.48,
		"hp_growth":88.0,"atk_growth":11.2,"def_growth":7.8,"spd_growth":0.72,
		"basic_skill_id":"soraia_basic","active_skill_id":"soraia_active","ultimate_skill_id":"soraia_ult",
		"passive_name":"Harmonic Tailwind","passive_description":"Combines squad healing with DEF+ and SPD+ tempo buffs."
	})

	# 4 R Vanguards
	_mk_hero({
		"id":"talen_frostveil","display_name":"Talen Frostveil","title":"Glacier Lancer","faction":"Northern Watch",
		"lore":"Disciplined meridian spearman trained in the ice-spires of Northreach. Halts enemy advances with freezing precision.",
		"recruitment_quote":"Northreach stands ready. Tell me which formation needs holding.",
		"element":E.AZURE,"role":ROLE.GUARDIAN,"rarity":RAR.R,"base_stars":2,
		"portrait_path":"res://assets/art/portraits/hero_talen_frostveil.png",
		"card_art_path":"res://assets/art/cards/card_talen_frostveil.png",
		"accent_color":Color(0.36,0.78,0.98),
		"base_hp":1320,"base_atk":144,"base_def":114,"base_spd":104,"base_crit_rate":0.10,"base_crit_dmg":1.50,
		"hp_growth":92.0,"atk_growth":11.2,"def_growth":8.6,"spd_growth":0.6,
		"basic_skill_id":"talen_basic","active_skill_id":"talen_active","ultimate_skill_id":"talen_ult",
		"passive_name":"Permafrost Discipline","passive_description":"Disrupts dangerous bosses with Chill slowdowns and Stun strikes."
	})
	_mk_hero({
		"id":"darius_cinderbrand","display_name":"Darius Cinderbrand","title":"Furnace Vanguard","faction":"Ashen Forge Clan",
		"lore":"Stalwart forge-city defender who swings a molten-edged shield-axe forged from fallen sky-iron.",
		"recruitment_quote":"Need a wall that hits back? Darius Cinderbrand's right here!",
		"element":E.PYRO,"role":ROLE.GUARDIAN,"rarity":RAR.R,"base_stars":2,
		"portrait_path":"res://assets/art/portraits/hero_darius_cinderbrand.png",
		"card_art_path":"res://assets/art/cards/card_darius_cinderbrand.png",
		"accent_color":Color(0.96,0.48,0.22),
		"base_hp":1420,"base_atk":138,"base_def":124,"base_spd":95,"base_crit_rate":0.09,"base_crit_dmg":1.48,
		"hp_growth":98.0,"atk_growth":10.4,"def_growth":9.4,"spd_growth":0.5,
		"basic_skill_id":"darius_basic","active_skill_id":"darius_active","ultimate_skill_id":"darius_ult",
		"passive_name":"Smoldering Guard","passive_description":"Draws enemy fire with Taunt while burning frontlines with volcanic shockwaves."
	})
	_mk_hero({
		"id":"elowen_mossveil","display_name":"Elowen Mossveil","title":"Canopy Herbalist","faction":"Verdant Sanctuary",
		"lore":"Gentle wildland botanist who gathers luminous dew-blossoms from floating forest isles to cure Rift blight.",
		"recruitment_quote":"Don't worry about scratches—my lantern herbs will keep everyone standing!",
		"element":E.VERDANT,"role":ROLE.ORACLE,"rarity":RAR.R,"base_stars":2,
		"portrait_path":"res://assets/art/portraits/hero_elowen_mossveil.png",
		"card_art_path":"res://assets/art/cards/card_elowen_mossveil.png",
		"accent_color":Color(0.32,0.88,0.48),
		"base_hp":1180,"base_atk":136,"base_def":98,"base_spd":106,"base_crit_rate":0.08,"base_crit_dmg":1.45,
		"hp_growth":84.0,"atk_growth":10.6,"def_growth":7.4,"spd_growth":0.6,
		"basic_skill_id":"elowen_basic","active_skill_id":"elowen_active","ultimate_skill_id":"elowen_ult",
		"passive_name":"Canopy Remedy","passive_description":"Low-cooldown single-target emergency healing with full debuff cleansing."
	})
	_mk_hero({
		"id":"noxian_drift","display_name":"Noxian Drift","title":"Rift Scout","faction":"Astral Observatory",
		"lore":"Silent shadow-courier who slips between fractured meridian bridges carrying reconnaissance intel ahead of Dawnbreaker strike teams.",
		"recruitment_quote":"Keep quiet and follow my signal—their armor's already exposed.",
		"element":E.UMBRA,"role":ROLE.RANGER,"rarity":RAR.R,"base_stars":2,
		"portrait_path":"res://assets/art/portraits/hero_noxian_drift.png",
		"card_art_path":"res://assets/art/cards/card_noxian_drift.png",
		"accent_color":Color(0.72,0.42,0.96),
		"base_hp":1040,"base_atk":158,"base_def":78,"base_spd":122,"base_crit_rate":0.16,"base_crit_dmg":1.56,
		"hp_growth":72.0,"atk_growth":12.2,"def_growth":5.8,"spd_growth":0.82,
		"basic_skill_id":"noxian_basic","active_skill_id":"noxian_active","ultimate_skill_id":"noxian_ult",
		"passive_name":"Meridian Shadow","passive_description":"Blazing speed lets Noxian apply Armor Break before main Strikers act."
	})


func _mk_enemy(cfg: Dictionary) -> void:
	var e := EnemyData.new()
	for k in cfg.keys():
		e.set(k, cfg[k])
	_save_res("res://data/enemies/%s.tres" % e.id, e)


func _build_enemies() -> void:
	# 13 Regular & Elite Enemies
	_mk_enemy({"id":"hollow_wisp","display_name":"Hollow Wisp","title":"Rift Echo","element":E.UMBRA,"is_boss":false,"portrait_path":"res://assets/art/enemies/enemy_hollow_wisp.png","tint_color":Color(0.75,0.42,0.96),"ai_profile":"aggressive","base_hp":620,"base_atk":104,"base_def":48,"base_spd":96,"basic_skill_id":"enemy_strike","active_skill_id":"enemy_dark_mend"})
	_mk_enemy({"id":"rift_stalker","display_name":"Rift Stalker","title":"Umbral Hound","element":E.UMBRA,"is_boss":false,"portrait_path":"res://assets/art/enemies/enemy_rift_stalker.png","tint_color":Color(0.84,0.34,0.72),"ai_profile":"aggressive","base_hp":760,"base_atk":126,"base_def":56,"base_spd":108,"basic_skill_id":"enemy_strike","active_skill_id":"enemy_flame_bolt"})
	_mk_enemy({"id":"cinder_automaton","display_name":"Cinder Automaton","title":"Rogue Construct","element":E.PYRO,"is_boss":false,"portrait_path":"res://assets/art/enemies/enemy_cinder_automaton.png","tint_color":Color(0.98,0.44,0.24),"ai_profile":"aggressive","base_hp":940,"base_atk":134,"base_def":76,"base_spd":92,"basic_skill_id":"enemy_strike","active_skill_id":"enemy_flame_bolt"})
	_mk_enemy({"id":"bramble_shade","display_name":"Bramble Shade","title":"Corrupted Dryad","element":E.VERDANT,"is_boss":false,"portrait_path":"res://assets/art/enemies/enemy_bramble_shade.png","tint_color":Color(0.28,0.86,0.52),"ai_profile":"tactician","base_hp":820,"base_atk":122,"base_def":64,"base_spd":106,"basic_skill_id":"enemy_strike","active_skill_id":"enemy_thorn_whip"})
	_mk_enemy({"id":"tidebound_golem","display_name":"Tidebound Golem","title":"Vault Sentinel","element":E.AZURE,"is_boss":false,"portrait_path":"res://assets/art/enemies/enemy_tidebound_golem.png","tint_color":Color(0.28,0.72,0.98),"ai_profile":"aggressive","base_hp":1120,"base_atk":128,"base_def":92,"base_spd":86,"basic_skill_id":"enemy_strike","active_skill_id":"enemy_tide_slam"})
	_mk_enemy({"id":"umbral_acolyte","display_name":"Umbral Acolyte","title":"Rift Cantor","element":E.UMBRA,"is_boss":false,"portrait_path":"res://assets/art/enemies/enemy_umbral_acolyte.png","tint_color":Color(0.70,0.38,0.98),"ai_profile":"support","base_hp":780,"base_atk":118,"base_def":60,"base_spd":104,"basic_skill_id":"enemy_strike","active_skill_id":"enemy_dark_mend"})
	_mk_enemy({"id":"obsidian_knight","display_name":"Obsidian Knight","title":"Eclipse Vanguard","element":E.SOLAR,"is_boss":false,"portrait_path":"res://assets/art/enemies/enemy_obsidian_knight.png","tint_color":Color(0.95,0.74,0.32),"ai_profile":"tactician","base_hp":1180,"base_atk":142,"base_def":88,"base_spd":100,"basic_skill_id":"enemy_strike","active_skill_id":"boss_valkor_cleave"})
	_mk_enemy({"id":"pyro_drake","display_name":"Ember Drake","title":"Forge Wyrmling","element":E.PYRO,"is_boss":false,"portrait_path":"res://assets/art/enemies/enemy_pyro_drake.png","tint_color":Color(1.0,0.38,0.20),"ai_profile":"aggressive","base_hp":1060,"base_atk":148,"base_def":74,"base_spd":110,"basic_skill_id":"enemy_strike","active_skill_id":"enemy_pyro_breath"})
	_mk_enemy({"id":"frost_sentinel","display_name":"Northreach Frostguard","title":"Glacier Halberdier","element":E.AZURE,"is_boss":false,"portrait_path":"res://assets/art/enemies/enemy_frost_sentinel.png","tint_color":Color(0.38,0.84,1.0),"ai_profile":"tactician","base_hp":1240,"base_atk":138,"base_def":98,"base_spd":96,"basic_skill_id":"enemy_strike","active_skill_id":"enemy_frost_aegis"})
	_mk_enemy({"id":"storm_harpy","display_name":"Tempest Wyvern","title":"Cloudsea Raider","element":E.VERDANT,"is_boss":false,"portrait_path":"res://assets/art/enemies/enemy_storm_harpy.png","tint_color":Color(0.28,0.92,0.64),"ai_profile":"aggressive","base_hp":980,"base_atk":152,"base_def":68,"base_spd":122,"basic_skill_id":"enemy_strike","active_skill_id":"enemy_gale_dive"})
	_mk_enemy({"id":"solar_zealot","display_name":"Sunforge Templar","title":"Clockwork Zealot","element":E.SOLAR,"is_boss":false,"portrait_path":"res://assets/art/enemies/enemy_solar_zealot.png","tint_color":Color(1.0,0.82,0.28),"ai_profile":"tactician","base_hp":1220,"base_atk":150,"base_def":92,"base_spd":106,"basic_skill_id":"enemy_strike","active_skill_id":"enemy_solar_smite"})
	_mk_enemy({"id":"void_reaper","display_name":"Eclipse Reaver","title":"Shadow Harvester","element":E.UMBRA,"is_boss":false,"portrait_path":"res://assets/art/enemies/enemy_void_reaper.png","tint_color":Color(0.80,0.34,1.0),"ai_profile":"aggressive","base_hp":1160,"base_atk":160,"base_def":82,"base_spd":116,"basic_skill_id":"enemy_strike","active_skill_id":"enemy_void_siphon"})
	_mk_enemy({"id":"astral_behemoth","display_name":"Meridian Behemoth","title":"Sovereign Construct","element":E.SOLAR,"is_boss":false,"portrait_path":"res://assets/art/enemies/enemy_astral_behemoth.png","tint_color":Color(0.96,0.68,0.36),"ai_profile":"tactician","base_hp":1540,"base_atk":164,"base_def":108,"base_spd":94,"basic_skill_id":"enemy_strike","active_skill_id":"enemy_astral_quake"})

	# 11 Unique Chapter Bosses (Ch.1 through Ch.12!)
	_mk_enemy({"id":"boss_valkor","display_name":"Valkor","title":"Warden of the Cracked Spire","element":E.SOLAR,"is_boss":true,"portrait_path":"res://assets/art/enemies/boss_valkor.png","tint_color":Color(1.0,0.76,0.24),"ai_profile":"boss_enrage","base_hp":2450,"base_atk":156,"base_def":92,"base_spd":104,"basic_skill_id":"enemy_strike","active_skill_id":"boss_valkor_cleave","ultimate_skill_id":"boss_valkor_ult","enrage_hp_threshold":0.50,"enrage_atk_bonus":0.22})
	_mk_enemy({"id":"boss_nereia","display_name":"Nereia","title":"Siren of the Sunken Vault","element":E.AZURE,"is_boss":true,"portrait_path":"res://assets/art/enemies/boss_nereia.png","tint_color":Color(0.24,0.82,1.0),"ai_profile":"boss_enrage","base_hp":2950,"base_atk":168,"base_def":100,"base_spd":108,"basic_skill_id":"enemy_strike","active_skill_id":"boss_nereia_song","ultimate_skill_id":"boss_nereia_ult","enrage_hp_threshold":0.50,"enrage_atk_bonus":0.24})
	_mk_enemy({"id":"boss_ignivar","display_name":"Ignivar","title":"Furnace Colossus","element":E.PYRO,"is_boss":true,"portrait_path":"res://assets/art/enemies/boss_ignivar.png","tint_color":Color(1.0,0.38,0.16),"ai_profile":"boss_enrage","base_hp":3200,"base_atk":174,"base_def":106,"base_spd":100,"basic_skill_id":"enemy_strike","active_skill_id":"enemy_pyro_breath","ultimate_skill_id":"boss_ignivar_ult","enrage_hp_threshold":0.50,"enrage_atk_bonus":0.24})
	_mk_enemy({"id":"boss_sylvara","display_name":"Sylvara","title":"Blighted Dryad Matriarch","element":E.VERDANT,"is_boss":true,"portrait_path":"res://assets/art/enemies/boss_sylvara.png","tint_color":Color(0.26,0.92,0.52),"ai_profile":"boss_enrage","base_hp":3350,"base_atk":176,"base_def":102,"base_spd":110,"basic_skill_id":"enemy_strike","active_skill_id":"enemy_thorn_whip","ultimate_skill_id":"boss_sylvara_ult","enrage_hp_threshold":0.50,"enrage_atk_bonus":0.24})
	_mk_enemy({"id":"boss_borealis","display_name":"Borealis","title":"Permafrost Drake","element":E.AZURE,"is_boss":true,"portrait_path":"res://assets/art/enemies/boss_borealis.png","tint_color":Color(0.36,0.88,1.0),"ai_profile":"boss_enrage","base_hp":3550,"base_atk":180,"base_def":112,"base_spd":108,"basic_skill_id":"enemy_strike","active_skill_id":"enemy_frost_aegis","ultimate_skill_id":"boss_borealis_ult","enrage_hp_threshold":0.50,"enrage_atk_bonus":0.25})
	_mk_enemy({"id":"boss_zephyrus","display_name":"Zephyrus","title":"Tempest Dreadnought","element":E.VERDANT,"is_boss":true,"portrait_path":"res://assets/art/enemies/boss_zephyrus.png","tint_color":Color(0.32,0.94,0.72),"ai_profile":"boss_enrage","base_hp":3700,"base_atk":184,"base_def":108,"base_spd":118,"basic_skill_id":"enemy_strike","active_skill_id":"enemy_gale_dive","ultimate_skill_id":"boss_zephyrus_ult","enrage_hp_threshold":0.50,"enrage_atk_bonus":0.25})
	_mk_enemy({"id":"boss_aurelion","display_name":"Aurelion","title":"Sunforge Archon","element":E.SOLAR,"is_boss":true,"portrait_path":"res://assets/art/enemies/boss_aurelion.png","tint_color":Color(1.0,0.84,0.28),"ai_profile":"boss_enrage","base_hp":3950,"base_atk":190,"base_def":118,"base_spd":112,"basic_skill_id":"enemy_strike","active_skill_id":"enemy_solar_smite","ultimate_skill_id":"boss_aurelion_ult","enrage_hp_threshold":0.50,"enrage_atk_bonus":0.26})
	_mk_enemy({"id":"boss_nyxaria","display_name":"Nyxaria","title":"Eclipse Weaver Prime","element":E.UMBRA,"is_boss":true,"portrait_path":"res://assets/art/enemies/boss_nyxaria.png","tint_color":Color(0.76,0.34,1.0),"ai_profile":"boss_enrage","base_hp":4100,"base_atk":196,"base_def":114,"base_spd":118,"basic_skill_id":"enemy_strike","active_skill_id":"enemy_void_siphon","ultimate_skill_id":"boss_nyxaria_ult","enrage_hp_threshold":0.50,"enrage_atk_bonus":0.26})
	_mk_enemy({"id":"boss_leviathor","display_name":"Leviathor","title":"Abyssal Rift Serpent","element":E.AZURE,"is_boss":true,"portrait_path":"res://assets/art/enemies/boss_leviathor.png","tint_color":Color(0.24,0.76,1.0),"ai_profile":"boss_enrage","base_hp":4350,"base_atk":202,"base_def":120,"base_spd":114,"basic_skill_id":"enemy_strike","active_skill_id":"enemy_tide_slam","ultimate_skill_id":"boss_leviathor_ult","enrage_hp_threshold":0.50,"enrage_atk_bonus":0.27})
	_mk_enemy({"id":"boss_kagutsuchi","display_name":"Kagutsuchi-Zero","title":"Ashen Overlord","element":E.PYRO,"is_boss":true,"portrait_path":"res://assets/art/enemies/boss_kagutsuchi.png","tint_color":Color(1.0,0.32,0.16),"ai_profile":"boss_enrage","base_hp":4600,"base_atk":210,"base_def":122,"base_spd":120,"basic_skill_id":"enemy_strike","active_skill_id":"enemy_pyro_breath","ultimate_skill_id":"boss_kagutsuchi_ult","enrage_hp_threshold":0.50,"enrage_atk_bonus":0.28})
	_mk_enemy({"id":"boss_malakor","display_name":"Malakor","title":"Sovereign of the Umbral Rift","element":E.UMBRA,"is_boss":true,"portrait_path":"res://assets/art/enemies/boss_malakor.png","tint_color":Color(0.84,0.30,1.0),"ai_profile":"boss_enrage","base_hp":5200,"base_atk":222,"base_def":130,"base_spd":122,"basic_skill_id":"enemy_strike","active_skill_id":"enemy_void_siphon","ultimate_skill_id":"boss_malakor_ult","enrage_hp_threshold":0.50,"enrage_atk_bonus":0.30})
	_mk_enemy({"id":"boss_malakor_ascended","display_name":"Malakor Ascended","title":"Sovereign of the Shattered Meridian","element":E.UMBRA,"is_boss":true,"portrait_path":"res://assets/art/enemies/boss_malakor_ascended.png","tint_color":Color(1.0,0.34,0.56),"ai_profile":"boss_enrage","base_hp":6800,"base_atk":255,"base_def":148,"base_spd":128,"basic_skill_id":"enemy_strike","active_skill_id":"enemy_void_siphon","ultimate_skill_id":"boss_malakor_ascended_ult","enrage_hp_threshold":0.55,"enrage_atk_bonus":0.35})

	# 8 Finale Saga Chapter Bosses (Chapters XIII–XX — Acts V & VI!)
	_mk_enemy({"id":"boss_solon","display_name":"Heliarch Solon","title":"Sentinel of the Astral Pier","element":E.SOLAR,"is_boss":true,"portrait_path":"res://assets/art/enemies/boss_solon.png","tint_color":Color(1.0,0.84,0.32),"ai_profile":"boss_enrage","base_hp":5550,"base_atk":230,"base_def":134,"base_spd":122,"basic_skill_id":"enemy_strike","active_skill_id":"enemy_solar_smite","ultimate_skill_id":"boss_solon_ult","enrage_hp_threshold":0.52,"enrage_atk_bonus":0.30})
	_mk_enemy({"id":"boss_thalassia","display_name":"Thalassia","title":"Empress of the Astral Tides","element":E.AZURE,"is_boss":true,"portrait_path":"res://assets/art/enemies/boss_thalassia.png","tint_color":Color(0.32,0.84,1.0),"ai_profile":"boss_enrage","base_hp":5850,"base_atk":236,"base_def":138,"base_spd":124,"basic_skill_id":"enemy_strike","active_skill_id":"enemy_tide_slam","ultimate_skill_id":"boss_thalassia_ult","enrage_hp_threshold":0.52,"enrage_atk_bonus":0.30})
	_mk_enemy({"id":"boss_vyridian","display_name":"Vyridian","title":"Elder World-Root Colossus","element":E.VERDANT,"is_boss":true,"portrait_path":"res://assets/art/enemies/boss_vyridian.png","tint_color":Color(0.28,0.94,0.58),"ai_profile":"boss_enrage","base_hp":6200,"base_atk":242,"base_def":144,"base_spd":118,"basic_skill_id":"enemy_strike","active_skill_id":"enemy_thorn_whip","ultimate_skill_id":"boss_vyridian_ult","enrage_hp_threshold":0.52,"enrage_atk_bonus":0.32})
	_mk_enemy({"id":"boss_pyraxion","display_name":"Pyraxion","title":"Supernova Forge Sovereign","element":E.PYRO,"is_boss":true,"portrait_path":"res://assets/art/enemies/boss_pyraxion.png","tint_color":Color(1.0,0.40,0.18),"ai_profile":"boss_enrage","base_hp":6500,"base_atk":252,"base_def":142,"base_spd":126,"basic_skill_id":"enemy_strike","active_skill_id":"enemy_pyro_breath","ultimate_skill_id":"boss_pyraxion_ult","enrage_hp_threshold":0.55,"enrage_atk_bonus":0.32})
	_mk_enemy({"id":"boss_chronovar","display_name":"Chronovar","title":"Warden of Stolen Hours","element":E.AZURE,"is_boss":true,"portrait_path":"res://assets/art/enemies/boss_chronovar.png","tint_color":Color(0.52,0.78,1.0),"ai_profile":"boss_enrage","base_hp":6850,"base_atk":258,"base_def":148,"base_spd":132,"basic_skill_id":"enemy_strike","active_skill_id":"enemy_frost_aegis","ultimate_skill_id":"boss_chronovar_ult","enrage_hp_threshold":0.55,"enrage_atk_bonus":0.34})
	_mk_enemy({"id":"boss_umbrathos","display_name":"Umbrathos","title":"Phantom of the First Eclipse","element":E.UMBRA,"is_boss":true,"portrait_path":"res://assets/art/enemies/boss_umbrathos.png","tint_color":Color(0.80,0.32,1.0),"ai_profile":"boss_enrage","base_hp":7150,"base_atk":266,"base_def":150,"base_spd":130,"basic_skill_id":"enemy_strike","active_skill_id":"enemy_void_siphon","ultimate_skill_id":"boss_umbrathos_ult","enrage_hp_threshold":0.55,"enrage_atk_bonus":0.35})
	_mk_enemy({"id":"boss_seraphiel","display_name":"Seraphiel","title":"Herald of the Primordial Meridian","element":E.SOLAR,"is_boss":true,"portrait_path":"res://assets/art/enemies/boss_seraphiel.png","tint_color":Color(1.0,0.90,0.46),"ai_profile":"boss_enrage","base_hp":7550,"base_atk":274,"base_def":156,"base_spd":134,"basic_skill_id":"enemy_strike","active_skill_id":"enemy_astral_quake","ultimate_skill_id":"boss_seraphiel_ult","enrage_hp_threshold":0.55,"enrage_atk_bonus":0.36})
	_mk_enemy({"id":"boss_aethelon","display_name":"Aethelon","title":"Architect of the Eternal Meridian","element":E.UMBRA,"is_boss":true,"portrait_path":"res://assets/art/enemies/boss_aethelon.png","tint_color":Color(1.0,0.38,0.66),"ai_profile":"boss_enrage","base_hp":8600,"base_atk":292,"base_def":166,"base_spd":138,"basic_skill_id":"enemy_strike","active_skill_id":"enemy_astral_quake","ultimate_skill_id":"boss_aethelon_ult","enrage_hp_threshold":0.60,"enrage_atk_bonus":0.40})


func _mk_relic(cfg: Dictionary) -> void:
	var r := RelicData.new()
	for k in cfg.keys():
		r.set(k, cfg[k])
	_save_res("res://data/relics/%s.tres" % r.id, r)


func _build_relics() -> void:
	_mk_relic({"id":"relic_dawnbreaker_blade","display_name":"Dawnbreaker Edge","description":"Standard-issue meridian resonance blade forged for Dawnbreaker officers.","slot":RSLOT.WEAPON,"rarity":RRAR.RARE,"icon_path":"res://assets/art/icons/relics/relic_weapon_rare.png","bonus_atk":36,"bonus_crit_rate":0.03,"atk_per_level":8,"crit_rate_per_level":0.005})
	_mk_relic({"id":"relic_cinder_katana","display_name":"Ashen Star Katana","description":"Volcanic folded steel humming with high-crit ember resonance.","slot":RSLOT.WEAPON,"rarity":RRAR.EPIC,"icon_path":"res://assets/art/icons/relics/relic_weapon_epic.png","bonus_atk":64,"bonus_crit_rate":0.06,"bonus_crit_dmg":0.10,"atk_per_level":12,"crit_rate_per_level":0.008,"crit_dmg_per_level":0.015})
	_mk_relic({"id":"relic_helios_relic","display_name":"Helios Sovereign Brand","description":"Legendary relic blade infused with unbroken first-dawn sunlight.","slot":RSLOT.WEAPON,"rarity":RRAR.LEGENDARY,"icon_path":"res://assets/art/icons/relics/relic_weapon_legendary.png","bonus_atk":96,"bonus_spd":4,"bonus_crit_rate":0.09,"bonus_crit_dmg":0.18,"atk_per_level":16,"crit_rate_per_level":0.01,"crit_dmg_per_level":0.02})
	_mk_relic({"id":"relic_frost_spear","display_name":"Northreach Lance","description":"Frost-tempered halberd balanced for steady vanguard strikes.","slot":RSLOT.WEAPON,"rarity":RRAR.COMMON,"icon_path":"res://assets/art/icons/relics/relic_weapon_common.png","bonus_atk":24,"bonus_hp":80,"atk_per_level":6,"hp_per_level":25})

	_mk_relic({"id":"relic_citadel_plate","display_name":"Citadel Mail","description":"Reinforced sky-citadel brigandine woven with resonance fibers.","slot":RSLOT.ARMOR,"rarity":RRAR.RARE,"icon_path":"res://assets/art/icons/relics/relic_armor_rare.png","bonus_hp":240,"bonus_def":28,"hp_per_level":55,"def_per_level":6})
	_mk_relic({"id":"relic_sunken_vestment","display_name":"Vault Oracle Vestment","description":"Water-crystal mantle offering high vitality and resilience.","slot":RSLOT.ARMOR,"rarity":RRAR.EPIC,"icon_path":"res://assets/art/icons/relics/relic_armor_epic.png","bonus_hp":410,"bonus_def":44,"bonus_spd":3,"hp_per_level":82,"def_per_level":9})
	_mk_relic({"id":"relic_aegis_radiant","display_name":"Aegis of the First Meridian","description":"Legendary golden-white armor that turns aside eclipse shockwaves.","slot":RSLOT.ARMOR,"rarity":RRAR.LEGENDARY,"icon_path":"res://assets/art/icons/relics/relic_armor_legendary.png","bonus_hp":620,"bonus_def":68,"bonus_spd":4,"hp_per_level":110,"def_per_level":12})
	_mk_relic({"id":"relic_scout_cloak","display_name":"Strider Cloak","description":"Lightweight wind-woven cloak favored by Cloudsea rangers.","slot":RSLOT.ARMOR,"rarity":RRAR.COMMON,"icon_path":"res://assets/art/icons/relics/relic_armor_common.png","bonus_hp":160,"bonus_def":18,"bonus_spd":4,"hp_per_level":40,"def_per_level":4})

	_mk_relic({"id":"relic_moonwell_pendant","display_name":"Moonwell Pendant","description":"Translucent sapphire charm that quickens resonance cadence.","slot":RSLOT.CHARM,"rarity":RRAR.RARE,"icon_path":"res://assets/art/icons/relics/relic_charm_rare.png","bonus_hp":140,"bonus_atk":18,"bonus_spd":6,"hp_per_level":32,"atk_per_level":4,"spd_per_level":1})
	_mk_relic({"id":"relic_gale_compass","display_name":"Cloudsea Astrolabe","description":"Precision meridian compass enhancing tempo and critical accuracy.","slot":RSLOT.CHARM,"rarity":RRAR.EPIC,"icon_path":"res://assets/art/icons/relics/relic_charm_epic.png","bonus_atk":34,"bonus_spd":10,"bonus_crit_rate":0.06,"atk_per_level":7,"spd_per_level":1,"crit_rate_per_level":0.008})
	_mk_relic({"id":"relic_eclipse_prism","display_name":"Sovereign Eclipse Prism","description":"Legendary astral heart crystallized at the edge of the Umbral Rift.","slot":RSLOT.CHARM,"rarity":RRAR.LEGENDARY,"icon_path":"res://assets/art/icons/relics/relic_charm_legendary.png","bonus_hp":300,"bonus_atk":54,"bonus_spd":12,"bonus_crit_rate":0.08,"bonus_crit_dmg":0.16,"hp_per_level":60,"atk_per_level":10,"spd_per_level":1,"crit_dmg_per_level":0.02})
	_mk_relic({"id":"relic_amber_signet","display_name":"Dawn Signet Ring","description":"Simple brass resonance ring worn by recruits.","slot":RSLOT.CHARM,"rarity":RRAR.COMMON,"icon_path":"res://assets/art/icons/relics/relic_charm_common.png","bonus_hp":100,"bonus_atk":14,"bonus_def":10,"hp_per_level":25,"atk_per_level":3,"def_per_level":3})

	# Phase 21: 3 Original Mythic Astral Relics (Crafted Deterministically in the Mythic Forge)
	_mk_relic({"id":"relic_mythic_meridian_edge","display_name":"Meridian's Edge","description":"Mythic transcendent greatsword forged from crystallized Astral Tower cores.","slot":RSLOT.WEAPON,"rarity":RRAR.MYTHIC,"icon_path":"res://assets/art/icons/relics/relic_weapon_mythic.png","bonus_atk":148,"bonus_spd":8,"bonus_crit_rate":0.12,"bonus_crit_dmg":0.26,"atk_per_level":22,"spd_per_level":1,"crit_rate_per_level":0.012,"crit_dmg_per_level":0.025})
	_mk_relic({"id":"relic_mythic_astral_mantle","display_name":"Astral Sovereign Mantle","description":"Mythic starlight bulwark woven from Rift-purified celestial plates.","slot":RSLOT.ARMOR,"rarity":RRAR.MYTHIC,"icon_path":"res://assets/art/icons/relics/relic_armor_mythic.png","bonus_hp":920,"bonus_def":104,"bonus_spd":8,"hp_per_level":150,"def_per_level":16,"spd_per_level":1})
	_mk_relic({"id":"relic_mythic_crown_heart","display_name":"Crown of the Rift Heart","description":"Mythic meridian astrolabe amplifying speed, offense, and critical resonance.","slot":RSLOT.CHARM,"rarity":RRAR.MYTHIC,"icon_path":"res://assets/art/icons/relics/relic_charm_mythic.png","bonus_hp":460,"bonus_atk":82,"bonus_spd":16,"bonus_crit_rate":0.12,"bonus_crit_dmg":0.24,"hp_per_level":85,"atk_per_level":14,"spd_per_level":2,"crit_rate_per_level":0.01,"crit_dmg_per_level":0.025})


func _mk_dialogue(id: String, chapter_label: String, backdrop: String, lines: Array) -> void:
	var d := DialogueSequenceData.new()
	d.id = id
	d.chapter_label = chapter_label
	d.backdrop_path = backdrop
	d.lines = lines
	_save_res("res://data/dialogues/%s.tres" % id, d)


func _build_dialogues() -> void:
	var bg_sky := "res://assets/art/backgrounds/bg_sky_citadel.png"
	var bg_vault := "res://assets/art/backgrounds/bg_sunken_vault.png"
	var bg_forge := "res://assets/art/backgrounds/bg_ashen_forge.png"
	var bg_canopy := "res://assets/art/backgrounds/bg_verdant_canopy.png"
	var bg_frost := "res://assets/art/backgrounds/bg_frost_bastion.png"
	var bg_rift := "res://assets/art/backgrounds/bg_umbral_rift.png"

	var p_kaelen := "res://assets/art/portraits/hero_kaelen_voss.png"
	var p_sera := "res://assets/art/portraits/hero_seraphina_lin.png"
	var p_ryohei := "res://assets/art/portraits/hero_ryohei_kurogane.png"
	var p_vesp := "res://assets/art/portraits/hero_vespera_nyx.png"
	var p_lyra := "res://assets/art/portraits/hero_lyra_sylphwind.png"
	var p_bram := "res://assets/art/portraits/hero_bram_ironbastion.png"
	var p_mira := "res://assets/art/portraits/hero_mira_emberheart.png"
	var p_soraia := "res://assets/art/portraits/hero_soraia_windcrest.png"
	var p_talen := "res://assets/art/portraits/hero_talen_frostveil.png"
	var p_darius := "res://assets/art/portraits/hero_darius_cinderbrand.png"
	var p_elowen := "res://assets/art/portraits/hero_elowen_mossveil.png"
	var p_noxian := "res://assets/art/portraits/hero_noxian_drift.png"

	var b_valkor := "res://assets/art/enemies/boss_valkor.png"
	var b_nereia := "res://assets/art/enemies/boss_nereia.png"
	var b_ignivar := "res://assets/art/enemies/boss_ignivar.png"
	var b_sylvara := "res://assets/art/enemies/boss_sylvara.png"
	var b_borealis := "res://assets/art/enemies/boss_borealis.png"
	var b_zephyrus := "res://assets/art/enemies/boss_zephyrus.png"
	var b_aurelion := "res://assets/art/enemies/boss_aurelion.png"
	var b_nyxaria := "res://assets/art/enemies/boss_nyxaria.png"
	var b_leviathor := "res://assets/art/enemies/boss_leviathor.png"
	var b_kagutsuchi := "res://assets/art/enemies/boss_kagutsuchi.png"
	var b_malakor := "res://assets/art/enemies/boss_malakor.png"

	# CHAPTER I
	_mk_dialogue("dlg_ch1_intro", "CHAPTER I — FRACTURED SKY CITADEL", bg_sky, [
		{"speaker":"Kaelen Voss","title":"Dawnblade Striker","portrait":p_kaelen,"side":"left","text":"Commander! The outer Resonator spires are fracturing—Hollowborn echoes are pouring onto the Sky Citadel plaza!"},
		{"speaker":"Seraphina Lin","title":"Tideweaver Oracle","portrait":p_sera,"side":"right","text":"The Dawn Meridian pulse is destabilizing. If the central monolith falls, our entire sky-continent drops into the Cloudsea."},
		{"speaker":"Talen Frostveil","title":"Glacier Lancer","portrait":p_talen,"side":"left","text":"Formations locked. Channel the Meridian Orbs, Commander—our Dawnbreaker Vanguard will purge the plaza!"}
	])
	_mk_dialogue("dlg_ch1_boss", "CHAPTER I CLIMAX — CRACKED SPIRE", bg_sky, [
		{"speaker":"Valkor","title":"Warden of the Cracked Spire","portrait":b_valkor,"side":"right","text":"You dare ascend the Dawn Spire bearing mortal blades? The Meridian belongs to the Sovereign Eclipse now!"},
		{"speaker":"Kaelen Voss","title":"Dawnblade Striker","portrait":p_kaelen,"side":"left","text":"Valkor was once the Citadel's grand sentinel... the Rift shattered his core. Ready your Awakening Gauges—we break his guard together!"}
	])
	_mk_dialogue("dlg_ch1_outro", "CHAPTER I CLEARED — NEW ALLY!", bg_sky, [
		{"speaker":"Elowen Mossveil","title":"Canopy Herbalist","portrait":p_elowen,"side":"right","text":"Thank the Meridian you arrived in time! My sanctuary herbs can mend your wounded—please let me join the Dawnbreaker Order!"},
		{"speaker":"Seraphina Lin","title":"Tideweaver Oracle","portrait":p_sera,"side":"left","text":"Welcome aboard, Elowen! Look—the restored Citadel Monolith is pulsing downward beneath the Cloudsea toward the Sunken Astral Vault."}
	])

	# CHAPTER II
	_mk_dialogue("dlg_ch2_intro", "CHAPTER II — THE SUNKEN ASTRAL VAULT", bg_vault, [
		{"speaker":"Seraphina Lin","title":"Tideweaver Oracle","portrait":p_sera,"side":"left","text":"This flooded sanctuary was built by the first Moonwell Oracles. Even our Tidebound Golems have turned hostile under the Siren's song."},
		{"speaker":"Elowen Mossveil","title":"Canopy Herbalist","portrait":p_elowen,"side":"right","text":"Verdant resonance cuts right through Azure currents! Keep my lantern herbs ready—we'll purify the aqueducts together."}
	])
	_mk_dialogue("dlg_ch2_boss", "CHAPTER II CLIMAX — SIREN'S SANCTUM", bg_vault, [
		{"speaker":"Nereia","title":"Siren of the Sunken Vault","portrait":b_nereia,"side":"right","text":"So loud... the waking world always breaks what is serene. Sink beneath the sapphire tide and sleep forever."},
		{"speaker":"Seraphina Lin","title":"Tideweaver Oracle","portrait":p_sera,"side":"left","text":"Her abyssal dirge drains our strength—I'll cleanse her curses with Moonwell Blessing while we shatter her Rift Orbs!"}
	])
	_mk_dialogue("dlg_ch2_outro", "CHAPTER II CLEARED — FORGE ALLIANCE!", bg_vault, [
		{"speaker":"Darius Cinderbrand","title":"Furnace Vanguard","portrait":p_darius,"side":"right","text":"Ha! Caught me pinned behind a Tidebound patrol—I owe you one, Commander! The Ashen Forge Stronghold is under siege next. Take my shield-axe!"},
		{"speaker":"Kaelen Voss","title":"Dawnblade Striker","portrait":p_kaelen,"side":"left","text":"With Darius on the frontline, we march for the volcanic sky-docks of the Ashen Forge!"}
	])

	# CHAPTER III
	_mk_dialogue("dlg_ch3_intro", "CHAPTER III — ASHEN FORGE STRONGHOLD", bg_forge, [
		{"speaker":"Darius Cinderbrand","title":"Furnace Vanguard","portrait":p_darius,"side":"left","text":"Smell that sulfur? Rift corruption flooded our sky-smelters—the foundry's guardian automatons and Ember Drakes are running wild!"},
		{"speaker":"Mira Emberheart","title":"Spark Alchemist","portrait":p_mira,"side":"right","text":"Hey! Dawnbreaker squad! My lab's cut off by the Furnace Colossus! Help me vent the pressure valves before the whole spire blows!"}
	])
	_mk_dialogue("dlg_ch3_boss", "CHAPTER III CLIMAX — FURNACE CORE", bg_forge, [
		{"speaker":"Ignivar","title":"Furnace Colossus","portrait":b_ignivar,"side":"right","text":"PRESSURE CRITICAL. ALL UNAUTHORIZED RESONATORS WILL BE REDUCED TO SLAG."},
		{"speaker":"Talen Frostveil","title":"Glacier Lancer","portrait":p_talen,"side":"left","text":"Azure frost beats Pyro flame. Cover my advance, Commander—we'll cool Ignivar's molten core permanently!"}
	])
	_mk_dialogue("dlg_ch3_outro", "ACT I COMPLETE — SPARK OF RESISTANCE", bg_forge, [
		{"speaker":"Mira Emberheart","title":"Spark Alchemist","portrait":p_mira,"side":"right","text":"BOOM—pressure stabilized! Count me in permanently, Commander. My Overclock Elixirs will keep your Ultimates firing nonstop!"},
		{"speaker":"Kaelen Voss","title":"Dawnblade Striker","portrait":p_kaelen,"side":"left","text":"Three Meridian Anchors restored, yet dark spores are drifting in from the Emerald Canopy Isles. Act II begins now."}
	])

	# CHAPTER IV
	_mk_dialogue("dlg_ch4_intro", "CHAPTER IV — EMERALD CANOPY ISLES", bg_canopy, [
		{"speaker":"Lyra Sylphwind","title":"Tempest Archer","portrait":p_lyra,"side":"right","text":"Commander! Over here on the upper canopy! Bramble Shades are choking the Elder World-Tree—our Cloudsea Striders can't launch!"},
		{"speaker":"Mira Emberheart","title":"Spark Alchemist","portrait":p_mira,"side":"left","text":"Verdant blight hates Pyro spark! Good thing Darius and I brought plenty of fireworks."}
	])
	_mk_dialogue("dlg_ch4_boss", "CHAPTER IV CLIMAX — HEART OF THE CANOPY", bg_canopy, [
		{"speaker":"Sylvara","title":"Blighted Dryad Matriarch","portrait":b_sylvara,"side":"right","text":"You harvest the sky's light and leave the roots to wither. Let the Rift's violet thorns claim your steel!"},
		{"speaker":"Lyra Sylphwind","title":"Tempest Archer","portrait":p_lyra,"side":"left","text":"The Sovereign poisoned the World-Tree's roots, Sylvara—we're here to free it! Strike hard, Commander!"}
	])
	_mk_dialogue("dlg_ch4_outro", "CHAPTER IV CLEARED — STRIDER WINGS!", bg_canopy, [
		{"speaker":"Lyra Sylphwind","title":"Tempest Archer","portrait":p_lyra,"side":"right","text":"The canopy winds are singing again! My bow and jetstream tempo are yours, Commander—and my scouts just spotted an SOS beacon over Northreach!"},
		{"speaker":"Talen Frostveil","title":"Glacier Lancer","portrait":p_talen,"side":"left","text":"Northreach Glacier Bastion... my home garrison is freezing under a Rift blizzard. We fly north immediately."}
	])

	# CHAPTER V
	_mk_dialogue("dlg_ch5_intro", "CHAPTER V — NORTHREACH GLACIER BASTION", bg_frost, [
		{"speaker":"Talen Frostveil","title":"Glacier Lancer","portrait":p_talen,"side":"left","text":"The Northern Watch spires have gone silent. Only one man could hold that frozen causeway against an entire glacier siege..."},
		{"speaker":"Bram Ironbastion","title":"Aegis Warden","portrait":p_bram,"side":"right","text":"Ha! Took you long enough, Talen! My tower shield's cracked in three places, but the Bastion gate still stands!"}
	])
	_mk_dialogue("dlg_ch5_boss", "CHAPTER V CLIMAX — AURORA CITADEL", bg_frost, [
		{"speaker":"Borealis","title":"Permafrost Drake","portrait":b_borealis,"side":"right","text":"Mortal embers flicker so briefly beneath the endless aurora. Freeze beside the ancient glaciers!"},
		{"speaker":"Bram Ironbastion","title":"Aegis Warden","portrait":p_bram,"side":"left","text":"Stand behind Unbroken Dawnwall, squad! Together we shatter the Permafrost Drake's crystal scales!"}
	])
	_mk_dialogue("dlg_ch5_outro", "CHAPTER V CLEARED — UNBROKEN SHIELD!", bg_frost, [
		{"speaker":"Bram Ironbastion","title":"Aegis Warden","portrait":p_bram,"side":"right","text":"The Northreach beacon blazes again! I swear my shield to your Vanguard, Commander—now let's salvage the sky-fleet from the Armada Graveyard!"}
	])

	# CHAPTER VI
	_mk_dialogue("dlg_ch6_intro", "CHAPTER VI — CLOUDSEA ARMADA GRAVEYARD", bg_canopy, [
		{"speaker":"Noxian Drift","title":"Rift Scout","portrait":p_noxian,"side":"right","text":"Keep your voices down. The Eclipse hijacked the Dawnbreaker flagship Zephyrus inside this storm-shoal. One false step and its gale cannons shred us."},
		{"speaker":"Kaelen Voss","title":"Dawnblade Striker","portrait":p_kaelen,"side":"left","text":"Noxian from the Astral Observatory? If you've got eyes on the dreadnought's weak points, lead the strike."}
	])
	_mk_dialogue("dlg_ch6_boss", "CHAPTER VI CLIMAX — TEMPEST FLAGSHIP", bg_canopy, [
		{"speaker":"Zephyrus","title":"Tempest Dreadnought","portrait":b_zephyrus,"side":"right","text":"SKY-FLEET PROTOCOL OVERRIDDEN BY SOVEREIGN ECLIPSE. INITIATING CYCLONE ANNIHILATION."},
		{"speaker":"Noxian Drift","title":"Rift Scout","portrait":p_noxian,"side":"left","text":"Armor plating marked! Hit it while its turbines recharge—let's reclaim our flagship!"}
	])
	_mk_dialogue("dlg_ch6_outro", "ACT II COMPLETE — SHADOW INTEL!", bg_canopy, [
		{"speaker":"Noxian Drift","title":"Rift Scout","portrait":p_noxian,"side":"right","text":"Flagship secured—and I pulled Eclipse battle schematics from its core. They're powering a solar superweapon at the Clockwork Spire of Solis. I'm riding with you, Commander."},
		{"speaker":"Seraphina Lin","title":"Tideweaver Oracle","portrait":p_sera,"side":"left","text":"Six Shards reclaimed. Act III—the Eclipse War—starts at the Clockwork Spire!"}
	])

	# CHAPTER VII
	_mk_dialogue("dlg_ch7_intro", "CHAPTER VII — CLOCKWORK SPIRE OF SOLIS", bg_forge, [
		{"speaker":"Soraia Windcrest","title":"Cloudsea Tactician","portrait":p_soraia,"side":"right","text":"All sky-ships holding formation! The Clockwork Spire is amplifying Eclipse beams toward Aethelgard's capital—we must disable its pendulum relays!"},
		{"speaker":"Kaelen Voss","title":"Dawnblade Striker","portrait":p_kaelen,"side":"left","text":"Soraia! With your Cloudsea fleet anchoring our flanks, we'll carve straight to the Archon's chamber!"}
	])
	_mk_dialogue("dlg_ch7_boss", "CHAPTER VII CLIMAX — SUNFORGE SANCTUM", bg_forge, [
		{"speaker":"Aurelion","title":"Sunforge Archon","portrait":b_aurelion,"side":"right","text":"Order demands perfection. The Sovereign promised an eternal sky free from decay—kneel before the Sunforge!"},
		{"speaker":"Soraia Windcrest","title":"Cloudsea Tactician","portrait":p_soraia,"side":"left","text":"A frozen cage isn't peace, Aurelion! Hear the Symphony of the Cloudsea—break his solar edict!"}
	])
	_mk_dialogue("dlg_ch7_outro", "CHAPTER VII CLEARED — SKY-FLEET COMMAND!", bg_forge, [
		{"speaker":"Soraia Windcrest","title":"Cloudsea Tactician","portrait":p_soraia,"side":"right","text":"The Clockwork relays are ours! I'm joining your front-line squad, Commander—our next heading is the Obsidian Observatory where Vespera vanished."}
	])

	# CHAPTER VIII
	_mk_dialogue("dlg_ch8_intro", "CHAPTER VIII — OBSIDIAN OBSERVATORY", bg_rift, [
		{"speaker":"Ryohei Kurogane","title":"Cinder Ronin","portrait":p_ryohei,"side":"right","text":"Step aside if your blades are dull. The Eclipse Weaver Prime turned this observatory into a void forge—and I've been hunting her trail for months."},
		{"speaker":"Kaelen Voss","title":"Dawnblade Striker","portrait":p_kaelen,"side":"left","text":"Ryohei Kurogane of the Ashen Forge Clan! Fight alongside the Dawnbreakers—we need every legend to break Nyxaria's astrolabe!"}
	])
	_mk_dialogue("dlg_ch8_boss", "CHAPTER VIII CLIMAX — ASTROLABE CHAMBER", bg_rift, [
		{"speaker":"Nyxaria","title":"Eclipse Weaver Prime","portrait":b_nyxaria,"side":"right","text":"Vespera betrayed the Observatory, yet you still chase dying stars. Gaze into my singularity and be unmade!"},
		{"speaker":"Ryohei Kurogane","title":"Cinder Ronin","portrait":p_ryohei,"side":"left","text":"Talk less, weave faster. Crimson Horizon cuts right through your shadow math—now, Commander!"}
	])
	_mk_dialogue("dlg_ch8_outro", "CHAPTER VIII CLEARED — THE CINDER RONIN!", bg_rift, [
		{"speaker":"Ryohei Kurogane","title":"Cinder Ronin","portrait":p_ryohei,"side":"right","text":"Hmph. Not bad, Commander—your tactics actually kept up with my blade. Consider me part of your Vanguard until the Sovereign falls."}
	])

	# CHAPTER IX
	_mk_dialogue("dlg_ch9_intro", "CHAPTER IX — ABYSSAL MAELSTROM TRENCH", bg_vault, [
		{"speaker":"Seraphina Lin","title":"Tideweaver Oracle","portrait":p_sera,"side":"left","text":"Beneath the Sunken Vault lies the deepest ley-line fissure in Aethelgard. An ancient Rift Serpent is drinking the Moonwell dry!"},
		{"speaker":"Ryohei Kurogane","title":"Cinder Ronin","portrait":p_ryohei,"side":"right","text":"Then we dive into the maelstrom and sever its coils before the Sovereign completes the Eclipse Convergence."}
	])
	_mk_dialogue("dlg_ch9_boss", "CHAPTER IX CLIMAX — FATHOMLESS ABYSS", bg_vault, [
		{"speaker":"Leviathor","title":"Abyssal Rift Serpent","portrait":b_leviathor,"side":"right","text":"THE TRENCH OPENS! MILLENNIA OF DROWNED STARLIGHT SHALL CRUSH YOUR FRAGILE VESSELS!"},
		{"speaker":"Seraphina Lin","title":"Tideweaver Oracle","portrait":p_sera,"side":"left","text":"The Moonwell belongs to the living! Channel full Meridian Overdrive, Commander—calm the Maelstrom!"}
	])

	# CHAPTER X
	_mk_dialogue("dlg_ch10_intro", "CHAPTER X — CRIMSON CRUCIBLE OF CINDERS", bg_forge, [
		{"speaker":"Vespera Nyx","title":"Eclipse Weaver","portrait":p_vesp,"side":"right","text":"At last you've reached Act IV's threshold. Beyond this volcanic crucible stands the Shattered Bridge to Malakor's throne—and his fiercest warlord."},
		{"speaker":"Ryohei Kurogane","title":"Cinder Ronin","portrait":p_ryohei,"side":"left","text":"Kagutsuchi-Zero... the rogue star-furnace construct that razed my clan's summit. Vespera, lend us your eclipse magic—we end him tonight!"}
	])
	_mk_dialogue("dlg_ch10_boss", "CHAPTER X CLIMAX — ASHEN OVERLORD", bg_forge, [
		{"speaker":"Kagutsuchi-Zero","title":"Ashen Overlord","portrait":b_kagutsuchi,"side":"right","text":"Cinder Ronin... your blade still carries the old forge's spark. Let us test which flame deserves to survive the Eclipse!"},
		{"speaker":"Vespera Nyx","title":"Eclipse Weaver","portrait":p_vesp,"side":"left","text":"His heat shields crack under Armor Break. Strike in unison, Commander—shatter the Overlord!"}
	])
	_mk_dialogue("dlg_ch10_outro", "CHAPTER X CLEARED — ECLIPSE WEAVER JOINS!", bg_forge, [
		{"speaker":"Vespera Nyx","title":"Eclipse Weaver","portrait":p_vesp,"side":"right","text":"All twelve Vanguards finally stand beneath one banner. I pledge my Eclipse resonance to you, Commander—let us cross the Shattered Meridian Bridge."}
	])

	# CHAPTER XI
	_mk_dialogue("dlg_ch11_intro", "CHAPTER XI — SHATTERED MERIDIAN BRIDGE", bg_rift, [
		{"speaker":"Kaelen Voss","title":"Dawnblade Striker","portrait":p_kaelen,"side":"left","text":"The entire Dawnbreaker Sky-Fleet is holding the perimeter behind us. Ahead lies the fractured span straight into Malakor's throne room."},
		{"speaker":"Vespera Nyx","title":"Eclipse Weaver","portrait":p_vesp,"side":"right","text":"Brace yourselves—Malakor resurrected the echoes of his strongest fallen Wardens to guard the bridgehead!"}
	])
	_mk_dialogue("dlg_ch11_boss", "CHAPTER XI CLIMAX — TWIN ECLIPSE WARDENS", bg_rift, [
		{"speaker":"Valkor","title":"Echo of the Cracked Spire","portrait":b_valkor,"side":"right","text":"We return forged in pure Eclipse! None shall cross the Shattered Bridge alive!"},
		{"speaker":"Kaelen Voss","title":"Dawnblade Striker","portrait":p_kaelen,"side":"left","text":"Valkor and Nereia together?! Every lesson we learned across ten chapters leads here—break their convergence!"}
	])

	# CHAPTER XII — GRAND FINALE & EPILOGUE
	_mk_dialogue("dlg_ch12_intro", "CHAPTER XII — THRONE OF THE SOVEREIGN ECLIPSE", bg_rift, [
		{"speaker":"Kaelen Voss","title":"Dawnblade Striker","portrait":p_kaelen,"side":"left","text":"This is it, Commander. The very core of the Umbral Rift—all twelve Meridian ley-lines converge right above that obsidian throne."},
		{"speaker":"Seraphina Lin","title":"Tideweaver Oracle","portrait":p_sera,"side":"right","text":"Every sky-island, every guild, every Vanguard is channeling their resonance to us. We will not falter!"}
	])
	_mk_dialogue("dlg_ch12_boss", "FINAL CLIMAX — SOVEREIGN OF THE UMBRAL RIFT", bg_rift, [
		{"speaker":"Malakor","title":"Sovereign of the Umbral Rift","portrait":b_malakor,"side":"right","text":"Twelve chapters of defiance... remarkable. Yet dawn always fades into night. Come, Resonance Commander—witness the collapse of Aethelgard!"},
		{"speaker":"Kaelen Voss","title":"Dawnblade Striker","portrait":p_kaelen,"side":"left","text":"Not while the Dawnbreaker Order stands! Awaken your Meridian Forms, purify his Rift Hazards, and unleash everything we have!"}
	])
	_mk_dialogue("dlg_ch12_epilogue", "GRAND EPILOGUE — LEGENDS AWAKENED", bg_sky, [
		{"speaker":"Seraphina Lin","title":"Tideweaver Oracle","portrait":p_sera,"side":"left","text":"Look up, everyone! The Umbral Rift has sealed—golden starlight is pouring back across every sky-continent of Aethelgard!"},
		{"speaker":"Vespera Nyx","title":"Eclipse Weaver","portrait":p_vesp,"side":"right","text":"The meridian ley-lines are stable for the first time in a century. Even the Eclipse bends to your command now, Commander."},
		{"speaker":"Ryohei Kurogane","title":"Cinder Ronin","portrait":p_ryohei,"side":"left","text":"Heh. Peace is nice, though the Sovereign's echoes still linger in the Apex Challenges. Keep your blades sharp."},
		{"speaker":"Kaelen Voss","title":"Dawnblade Striker","portrait":p_kaelen,"side":"right","text":"From the Fractured Sky Citadel to the Sovereign's Throne—thank you for leading us, Commander. Wait... what is that golden pillar rising above the Cloudsea?!"}
	])

	# =========================================================================
	# ACTS V & VI — CHAPTERS XIII–XX: THE CELESTIAL HORIZON & THE TRUE ENDING!
	# =========================================================================
	var bg_horizon := "res://assets/art/backgrounds/bg_celestial_horizon.png"
	var bg_eternal := "res://assets/art/backgrounds/bg_eternal_meridian.png"
	var b_solon := "res://assets/art/enemies/boss_solon.png"
	var b_thalassia := "res://assets/art/enemies/boss_thalassia.png"
	var b_vyridian := "res://assets/art/enemies/boss_vyridian.png"
	var b_pyraxion := "res://assets/art/enemies/boss_pyraxion.png"
	var b_chronovar := "res://assets/art/enemies/boss_chronovar.png"
	var b_umbrathos := "res://assets/art/enemies/boss_umbrathos.png"
	var b_seraphiel := "res://assets/art/enemies/boss_seraphiel.png"
	var b_aethelon := "res://assets/art/enemies/boss_aethelon.png"

	# CHAPTER XIII — Starlight Archipelago
	_mk_dialogue("dlg_ch13_intro", "ACT V • CHAPTER XIII — STARLIGHT ARCHIPELAGO", bg_horizon, [
		{"speaker":"Soraia Windcrest","title":"Cloudsea Tactician","portrait":p_soraia,"side":"left","text":"Commander! Sealing Malakor's Rift unlocked an ancient star-bridge above Aethelgard's stratosphere—a floating archipelago older than the Sky Citadel!"},
		{"speaker":"Vespera Nyx","title":"Eclipse Weaver","portrait":p_vesp,"side":"right","text":"The Observatory texts warned of this: the Celestial Horizon. The Primordial Architect Aethelon has initiated a Meridian Reset protocol to erase our fractured sky!"},
		{"speaker":"Kaelen Voss","title":"Dawnblade Striker","portrait":p_kaelen,"side":"left","text":"We didn't fight through twelve chapters just to let a celestial judge wipe Aethelgard clean. Set sails for the Starlight Archipelago!"}
	])
	_mk_dialogue("dlg_ch13_boss", "CHAPTER XIII CLIMAX — ASTRAL PIER", bg_horizon, [
		{"speaker":"Heliarch Solon","title":"Sentinel of the Astral Pier","portrait":b_solon,"side":"right","text":"Mortals bearing shattered Meridian blades dare ascend the Star-Sea? By Aethelon's Decree, your sky-continents are scheduled for renewal!"},
		{"speaker":"Lyra Sylphwind","title":"Tempest Archer","portrait":p_lyra,"side":"left","text":"Renewal means erasing every home below the clouds! Our Tempest arrows say Aethelgard chooses its own future!"}
	])
	_mk_dialogue("dlg_ch13_outro", "CHAPTER XIII CLEARED — HORIZON BREACHED", bg_horizon, [
		{"speaker":"Lyra Sylphwind","title":"Tempest Archer","portrait":p_lyra,"side":"left","text":"The Astral Pier belongs to the Dawnbreaker Fleet! Look ahead—liquid starlight is cascading into the Mirror-Tide Conservatory."}
	])

	# CHAPTER XIV — Mirror-Tide Conservatory
	_mk_dialogue("dlg_ch14_intro", "CHAPTER XIV — MIRROR-TIDE CONSERVATORY", bg_vault, [
		{"speaker":"Seraphina Lin","title":"Tideweaver Oracle","portrait":p_sera,"side":"left","text":"Every drop in this conservatory reflects a forgotten timeline of Aethelgard. The Moonwell was only a sliver of this primordial sea."},
		{"speaker":"Talen Frostveil","title":"Glacier Lancer","portrait":p_talen,"side":"right","text":"Hold steady—tidal constructs are coalescing across the glass causeways. I'll freeze their advance while we break through!"}
	])
	_mk_dialogue("dlg_ch14_boss", "CHAPTER XIV CLIMAX — REFLECTIVE SANCTUM", bg_vault, [
		{"speaker":"Thalassia","title":"Empress of the Astral Tides","portrait":b_thalassia,"side":"right","text":"A thousand worlds rose and sank beneath these mirrors. Why struggle when stillness awaits beneath the Astral Tide?"},
		{"speaker":"Talen Frostveil","title":"Glacier Lancer","portrait":p_talen,"side":"left","text":"Because the living don't trade their tomorrow for silent glass! Break her reflection, Commander!"}
	])
	_mk_dialogue("dlg_ch14_outro", "CHAPTER XIV CLEARED — TIDES CALMED", bg_vault, [
		{"speaker":"Seraphina Lin","title":"Tideweaver Oracle","portrait":p_sera,"side":"left","text":"Thalassia's mirror crown bowed to our resonance. The path climbs straight into the towering World-Root Sanctum!"}
	])

	# CHAPTER XV — World-Root Sanctum
	_mk_dialogue("dlg_ch15_intro", "CHAPTER XV — WORLD-ROOT SANCTUM", bg_canopy, [
		{"speaker":"Elowen Mossveil","title":"Canopy Herbalist","portrait":p_elowen,"side":"left","text":"Look at those luminous roots spanning between entire floating islands... this is the First Seed that grew Aethelgard's biosphere!"},
		{"speaker":"Soraia Windcrest","title":"Cloudsea Tactician","portrait":p_soraia,"side":"right","text":"And its ancient guardian is preparing to uproot every continent below unless we sever the Reset command!"}
	])
	_mk_dialogue("dlg_ch15_boss", "CHAPTER XV CLIMAX — ELDER ROOT THRONE", bg_canopy, [
		{"speaker":"Vyridian","title":"Elder World-Root Colossus","portrait":b_vyridian,"side":"right","text":"THE BRANCHES GREW WILD AND CRACKED THE SKY. RETURN TO SEED AND SOIL!"},
		{"speaker":"Soraia Windcrest","title":"Cloudsea Tactician","portrait":p_soraia,"side":"left","text":"Our sky-continents healed themselves through unity, Vyridian! Let our harmonic winds prove we're worth preserving!"}
	])
	_mk_dialogue("dlg_ch15_outro", "CHAPTER XV CLEARED — ROOTS PRESERVED", bg_canopy, [
		{"speaker":"Elowen Mossveil","title":"Canopy Herbalist","portrait":p_elowen,"side":"right","text":"The World-Root is blooming gold instead of violet! Next lies the blazing Star-Forge Caldera—Act V's final bastion."}
	])

	# CHAPTER XVI — Star-Forge Caldera
	_mk_dialogue("dlg_ch16_intro", "CHAPTER XVI — STAR-FORGE CALDERA", bg_forge, [
		{"speaker":"Ryohei Kurogane","title":"Cinder Ronin","portrait":p_ryohei,"side":"left","text":"This celestial furnace is where the First Sun-Blades—even Helios Arc—were hammered into being. Feel that heat?"},
		{"speaker":"Darius Cinderbrand","title":"Furnace Vanguard","portrait":p_darius,"side":"right","text":"Makes the Ashen Forge feel like a campfire! Mira's tonics are primed—let's show the Forge Sovereign what mortal steel can endure!"}
	])
	_mk_dialogue("dlg_ch16_boss", "CHAPTER XVI CLIMAX — SUPERNOVA ANVIL", bg_forge, [
		{"speaker":"Pyraxion","title":"Supernova Forge Sovereign","portrait":b_pyraxion,"side":"right","text":"IMPERFECT BLADES ARE MELTED DOWN AND RECAST. STEP ONTO THE SUPERNOVA ANVIL!"},
		{"speaker":"Ryohei Kurogane","title":"Cinder Ronin","portrait":p_ryohei,"side":"left","text":"Scars are what make a blade unbreakable. Crimson Horizon versus Supernova—draw!"}
	])
	_mk_dialogue("dlg_ch16_outro", "ACT V COMPLETE — GATES OF ETERNITY OPEN!", bg_horizon, [
		{"speaker":"Ryohei Kurogane","title":"Cinder Ronin","portrait":p_ryohei,"side":"left","text":"Pyraxion's anvil cracked clean in two. Look above the horizon—the Celestial Gate to Act VI and the Eternal Meridian has opened."},
		{"speaker":"Kaelen Voss","title":"Dawnblade Striker","portrait":p_kaelen,"side":"right","text":"Four chapters stand between us and Aethelon himself. Every Vanguard, every Transcendence—Act VI begins now!"}
	])

	# CHAPTER XVII — Citadel of Shattered Time
	_mk_dialogue("dlg_ch17_intro", "ACT VI • CHAPTER XVII — CITADEL OF SHATTERED TIME", bg_frost, [
		{"speaker":"Bram Ironbastion","title":"Aegis Warden","portrait":p_bram,"side":"left","text":"Frozen clocks floating in mid-air... even snowflakes hang motionless here. What kind of fortress is this?"},
		{"speaker":"Vespera Nyx","title":"Eclipse Weaver","portrait":p_vesp,"side":"right","text":"Chronovar's Citadel of Shattered Time. He tries to rewind our victory at the Umbral Rift—don't let his hourglass turn back!"}
	])
	_mk_dialogue("dlg_ch17_boss", "CHAPTER XVII CLIMAX — EPOCH DIAL", bg_frost, [
		{"speaker":"Chronovar","title":"Warden of Stolen Hours","portrait":b_chronovar,"side":"right","text":"Every step you climbed is already erased. Bow before the Hourglass of Shattered Epochs!"},
		{"speaker":"Bram Ironbastion","title":"Aegis Warden","portrait":p_bram,"side":"left","text":"You can rewind iron, Chronovar, but you can't erase the bonds forged in battle! Unbroken Dawnwall—HOLD!"}
	])
	_mk_dialogue("dlg_ch17_outro", "CHAPTER XVII CLEARED — TIME UNCHAINED", bg_frost, [
		{"speaker":"Bram Ironbastion","title":"Aegis Warden","portrait":p_bram,"side":"left","text":"The Epoch Dial shattered! Time flows forward again—straight into the Astral Vault of Mirrors."}
	])

	# CHAPTER XVIII — Astral Vault of Mirrors
	_mk_dialogue("dlg_ch18_intro", "CHAPTER XVIII — ASTRAL VAULT OF MIRRORS", bg_horizon, [
		{"speaker":"Vespera Nyx","title":"Eclipse Weaver","portrait":p_vesp,"side":"left","text":"Here sleeps the prototype of the Eclipse—Umbrathos, the shadow cast when Aethelon first lit the Meridian sun."},
		{"speaker":"Noxian Drift","title":"Rift Scout","portrait":p_noxian,"side":"right","text":"Shadow against shadow? My favorite odds. Stay sharp, Commander—every mirror in this vault hides an ambush!"}
	])
	_mk_dialogue("dlg_ch18_boss", "CHAPTER XVIII CLIMAX — FIRST ECLIPSE HALL", bg_horizon, [
		{"speaker":"Umbrathos","title":"Phantom of the First Eclipse","portrait":b_umbrathos,"side":"right","text":"Malakor was a mere flicker of my void. Gaze into the First Mirror and know absolute silence!"},
		{"speaker":"Vespera Nyx","title":"Eclipse Weaver","portrait":p_vesp,"side":"left","text":"I mastered your darkness to protect the light, Umbrathos. Commander—shatter the First Eclipse forever!"}
	])
	_mk_dialogue("dlg_ch18_outro", "CHAPTER XVIII CLEARED — SHADOW MASTERED", bg_horizon, [
		{"speaker":"Vespera Nyx","title":"Eclipse Weaver","portrait":p_vesp,"side":"right","text":"The First Eclipse has dissolved into pure starlight. Ahead rises the Spire of Twelve Constellations—the doorstep of the Eternal Meridian."}
	])

	# CHAPTER XIX — Spire of Twelve Constellations
	_mk_dialogue("dlg_ch19_intro", "CHAPTER XIX — SPIRE OF TWELVE CONSTELLATIONS", bg_eternal, [
		{"speaker":"Seraphina Lin","title":"Tideweaver Oracle","portrait":p_sera,"side":"left","text":"Twelve radiant pillars—one for each of our twelve Dawnbreaker Vanguards! The Primordial Herald waits at the summit to test our final resolve."},
		{"speaker":"Mira Emberheart","title":"Spark Alchemist","portrait":p_mira,"side":"right","text":"All resonance coils at 200% output! Let's light up all twelve constellations and knock on the Architect's front door!"}
	])
	_mk_dialogue("dlg_ch19_boss", "CHAPTER XIX CLIMAX — CONSTELLATION SUMMIT", bg_eternal, [
		{"speaker":"Seraphiel","title":"Herald of the Primordial Meridian","portrait":b_seraphiel,"side":"right","text":"Impressive, Dawnbreakers. You healed a broken sky and conquered Time and Shadow. Now endure the Judgement of Twelve Constellations!"},
		{"speaker":"Kaelen Voss","title":"Dawnblade Striker","portrait":p_kaelen,"side":"left","text":"Twelve Vanguards standing as one! Answer the Herald with everything we've earned, Commander!"}
	])
	_mk_dialogue("dlg_ch19_outro", "CHAPTER XIX CLEARED — THRESHOLD OF THE END", bg_eternal, [
		{"speaker":"Seraphiel","title":"Herald of the Primordial Meridian","portrait":b_seraphiel,"side":"right","text":"...Well fought, Commander. The Eternal Meridian recognizes your resonance. Ascend Chapter XX—Aethelon awaits at the Origin Throne."}
	])

	# CHAPTER XX — THE ETERNAL MERIDIAN (THE TRUE ENDING!)
	_mk_dialogue("dlg_ch20_intro", "FINAL CHAPTER XX — THE ETERNAL MERIDIAN", bg_eternal, [
		{"speaker":"Kaelen Voss","title":"Dawnblade Striker","portrait":p_kaelen,"side":"left","text":"This is the final chapter, Commander. Beyond this golden nebula stands the Origin Throne where Aethelgard was written into the stars."},
		{"speaker":"Seraphina Lin","title":"Tideweaver Oracle","portrait":p_sera,"side":"right","text":"Every sky-island below is watching our beacon shine. From 1-1 to 20-4—no one is left behind."},
		{"speaker":"Ryohei Kurogane","title":"Cinder Ronin","portrait":p_ryohei,"side":"left","text":"Archons, Sovereigns, and the Architect himself—let's carve our names into eternity!"}
	])
	_mk_dialogue("dlg_ch20_boss", "THE FINAL BATTLE — ARCHITECT OF THE ETERNAL MERIDIAN", bg_eternal, [
		{"speaker":"Aethelon","title":"Architect of the Eternal Meridian","portrait":b_aethelon,"side":"right","text":"So the guardians of a fractured world stand at the Origin Throne. I planned to unwrite Aethelgard and forge a flawless sky—yet your unyielding resonance defies every law I authored."},
		{"speaker":"Vespera Nyx","title":"Eclipse Weaver","portrait":p_vesp,"side":"left","text":"Perfection without free will is a hollow cage, Aethelon. Our flaws, our struggles, our choices—that is what awakened our legends!"},
		{"speaker":"Aethelon","title":"Architect of the Eternal Meridian","portrait":b_aethelon,"side":"right","text":"Then prove it against Eternity itself! Show me the strength of PROJECT: LEGENDS AWAKENED!"},
		{"speaker":"Kaelen Voss","title":"Dawnblade Striker","portrait":p_kaelen,"side":"left","text":"All twelve Vanguards—Meridian Ascension, Team Overdrive, EVERYTHING WE HAVE! FOR AETHELGARD!"}
	])
	_mk_dialogue("dlg_ch20_true_ending", "THE END — LEGENDS ETERNAL (TRUE FINALE)", bg_sky, [
		{"speaker":"Aethelon","title":"Architect of the Eternal Meridian","portrait":b_aethelon,"side":"right","text":"...Remarkable. Your light did not destroy the Meridian—it mended it beyond my own blueprint. The Reset Protocol is terminated forever. The sky belongs to you, Commander."},
		{"speaker":"Seraphina Lin","title":"Tideweaver Oracle","portrait":p_sera,"side":"left","text":"The Celestial Horizon and Aethelgard are merging into one unbroken sky-sea! Look—aurora light is blooming across every continent from Northreach to the Dawn Citadel!"},
		{"speaker":"Bram Ironbastion","title":"Aegis Warden","portrait":p_bram,"side":"right","text":"Ha! Hear those cheers rising from the Sky Citadel docks?! Twenty chapters of battle—and every single home is safe!"},
		{"speaker":"Mira Emberheart","title":"Spark Alchemist","portrait":p_mira,"side":"left","text":"My resonance meters just broke off the scale—in the best way possible! Free sky-festivals for a whole month, right Commander?!"},
		{"speaker":"Vespera Nyx","title":"Eclipse Weaver","portrait":p_vesp,"side":"right","text":"Shadow and Starlight, Dawn and Eclipse—balanced at last. You led twelve strangers to become an eternal family."},
		{"speaker":"Kaelen Voss","title":"Dawnblade Striker","portrait":p_kaelen,"side":"left","text":"From the first skirmish in the Outer Plaza to the Origin Throne at Chapter XX... thank you for standing beside us through every chain, every trial, and every battle, Commander."},
		{"speaker":"Kaelen Voss","title":"Dawnblade Striker","portrait":p_kaelen,"side":"left","text":"Our story has reached its true horizon—and the Astral Tower & Sovereign Raids remain open whenever you wish to test your legend anew. FIN — LEGENDS AWAKENED FOREVER!"}
	])


func _mk_stage(path_dir: String, cfg: Dictionary) -> void:
	var st := StageData.new()
	for k in cfg.keys():
		st.set(k, cfg[k])
	_save_res("%s/%s.tres" % [path_dir, st.id], st)


func _build_stages() -> void:
	var d := "res://data/stages"
	var bg_sky := "res://assets/art/backgrounds/bg_sky_citadel.png"
	var bg_vault := "res://assets/art/backgrounds/bg_sunken_vault.png"
	var bg_forge := "res://assets/art/backgrounds/bg_ashen_forge.png"
	var bg_canopy := "res://assets/art/backgrounds/bg_verdant_canopy.png"
	var bg_frost := "res://assets/art/backgrounds/bg_frost_bastion.png"
	var bg_rift := "res://assets/art/backgrounds/bg_umbral_rift.png"

	var rel_early := PackedStringArray(["relic_frost_spear","relic_scout_cloak","relic_dawnbreaker_blade","relic_citadel_plate"])
	var rel_mid := PackedStringArray(["relic_moonwell_pendant","relic_cinder_katana","relic_sunken_vestment","relic_gale_compass"])
	var rel_late := PackedStringArray(["relic_cinder_katana","relic_sunken_vestment","relic_gale_compass","relic_helios_relic","relic_aegis_radiant"])
	var rel_end := PackedStringArray(["relic_helios_relic","relic_aegis_radiant","relic_eclipse_prism"])

	# === CHAPTER 1: Fractured Sky Citadel (Solar) — Unlocks Elowen Mossveil ===
	_mk_stage(d, {"id":"ch1_s1","chapter":1,"stage_number":1,"code":"1-1","display_name":"Outer Plaza Skirmish","synopsis":"Purge the first wave of Hollowborn echoes breaching the Sky Citadel courtyard.","backdrop_path":bg_sky,"bgm_id":"battle_standard","stamina_cost":6,"recommended_power":1800,"enemy_level":1,"difficulty_multiplier":0.85,"turn_limit_3star":14,"prerequisite_stage_id":"","pre_dialogue_id":"dlg_ch1_intro","waves":[["hollow_wisp","hollow_wisp"],["rift_stalker","hollow_wisp"]],"commander_exp":25,"hero_exp":110,"reward_gold":480,"first_clear_gems":160,"drop_exp_tomes":2,"drop_relic_dust":4,"drop_skill_scrolls":1,"drop_essence_element":E.SOLAR,"drop_essence_count":1,"drop_rift_tokens":15,"guaranteed_first_relic_id":"relic_amber_signet","bonus_relic_pool":rel_early})
	_mk_stage(d, {"id":"ch1_s2","chapter":1,"stage_number":2,"code":"1-2","display_name":"Sunstone Colonnade","synopsis":"Clear rogue Cinder Automatons guarding the eastern resonator arches.","backdrop_path":bg_sky,"bgm_id":"battle_standard","stamina_cost":7,"recommended_power":2100,"enemy_level":2,"difficulty_multiplier":0.92,"turn_limit_3star":14,"prerequisite_stage_id":"ch1_s1","waves":[["cinder_automaton","hollow_wisp"],["cinder_automaton","rift_stalker"]],"commander_exp":30,"hero_exp":135,"reward_gold":560,"first_clear_gems":160,"drop_exp_tomes":2,"drop_relic_dust":5,"drop_skill_scrolls":1,"drop_essence_element":E.SOLAR,"drop_essence_count":1,"drop_rift_tokens":18,"bonus_relic_pool":rel_early})
	_mk_stage(d, {"id":"ch1_s3","chapter":1,"stage_number":3,"code":"1-3","display_name":"Bridge of Whispers","synopsis":"Break through Verdant shades and corrupted sentinels defending the Spire gate.","backdrop_path":bg_sky,"bgm_id":"battle_standard","stamina_cost":8,"recommended_power":2450,"enemy_level":3,"difficulty_multiplier":1.00,"turn_limit_3star":15,"prerequisite_stage_id":"ch1_s2","waves":[["bramble_shade","rift_stalker"],["obsidian_knight","umbral_acolyte"]],"commander_exp":36,"hero_exp":165,"reward_gold":680,"first_clear_gems":180,"drop_exp_tomes":3,"drop_relic_dust":6,"drop_skill_scrolls":2,"drop_essence_element":E.SOLAR,"drop_essence_count":2,"drop_rift_tokens":22,"bonus_relic_pool":rel_mid})
	_mk_stage(d, {"id":"ch1_s4","chapter":1,"stage_number":4,"code":"1-4","display_name":"Throne of the Cracked Spire","synopsis":"BOSS: Defeat Valkor to restore the Citadel Monolith and unlock Elowen Mossveil!","backdrop_path":bg_sky,"bgm_id":"battle_boss","stamina_cost":10,"recommended_power":2900,"enemy_level":4,"difficulty_multiplier":1.05,"turn_limit_3star":18,"prerequisite_stage_id":"ch1_s3","pre_dialogue_id":"dlg_ch1_boss","post_dialogue_id":"dlg_ch1_outro","waves":[["rift_stalker","umbral_acolyte"],["boss_valkor","hollow_wisp"]],"commander_exp":55,"hero_exp":240,"reward_gold":980,"first_clear_gems":320,"drop_exp_tomes":4,"drop_relic_dust":10,"drop_skill_scrolls":2,"drop_awakening_orbs":1,"drop_essence_element":E.SOLAR,"drop_essence_count":3,"drop_rift_tokens":40,"first_clear_tickets":2,"first_clear_hero_id":"elowen_mossveil","guaranteed_first_relic_id":"relic_cinder_katana","bonus_relic_pool":rel_mid})

	# === CHAPTER 2: The Sunken Astral Vault (Azure) — Unlocks Darius Cinderbrand ===
	_mk_stage(d, {"id":"ch2_s1","chapter":2,"stage_number":1,"code":"2-1","display_name":"Submerged Aqueducts","synopsis":"Descend beneath the Cloudsea into flooded sapphire ruins patrolled by Tidebound Golems.","backdrop_path":bg_vault,"bgm_id":"battle_standard","stamina_cost":8,"recommended_power":3300,"enemy_level":5,"difficulty_multiplier":1.08,"turn_limit_3star":15,"prerequisite_stage_id":"ch1_s4","pre_dialogue_id":"dlg_ch2_intro","waves":[["tidebound_golem","bramble_shade"],["tidebound_golem","umbral_acolyte"]],"commander_exp":45,"hero_exp":220,"reward_gold":860,"first_clear_gems":180,"drop_exp_tomes":3,"drop_relic_dust":8,"drop_skill_scrolls":2,"drop_essence_element":E.AZURE,"drop_essence_count":2,"drop_rift_tokens":26,"bonus_relic_pool":rel_mid})
	_mk_stage(d, {"id":"ch2_s2","chapter":2,"stage_number":2,"code":"2-2","display_name":"Coral Resonance Hall","synopsis":"Silence the corrupted cantors amplifying the abyssal tide.","backdrop_path":bg_vault,"bgm_id":"battle_standard","stamina_cost":9,"recommended_power":3650,"enemy_level":6,"difficulty_multiplier":1.12,"turn_limit_3star":16,"prerequisite_stage_id":"ch2_s1","waves":[["bramble_shade","umbral_acolyte","hollow_wisp"],["tidebound_golem","obsidian_knight"]],"commander_exp":52,"hero_exp":260,"reward_gold":960,"first_clear_gems":180,"drop_exp_tomes":4,"drop_relic_dust":9,"drop_skill_scrolls":2,"drop_essence_element":E.AZURE,"drop_essence_count":2,"drop_rift_tokens":30,"bonus_relic_pool":rel_mid})
	_mk_stage(d, {"id":"ch2_s3","chapter":2,"stage_number":3,"code":"2-3","display_name":"Tideglass Reliquary","synopsis":"Breach the twin obsidian sentinels guarding Nereia's inner sanctum.","backdrop_path":bg_vault,"bgm_id":"battle_standard","stamina_cost":9,"recommended_power":4000,"enemy_level":7,"difficulty_multiplier":1.15,"turn_limit_3star":16,"prerequisite_stage_id":"ch2_s2","waves":[["cinder_automaton","tidebound_golem"],["obsidian_knight","frost_sentinel","umbral_acolyte"]],"commander_exp":60,"hero_exp":310,"reward_gold":1120,"first_clear_gems":200,"drop_exp_tomes":4,"drop_relic_dust":11,"drop_skill_scrolls":3,"drop_essence_element":E.AZURE,"drop_essence_count":2,"drop_rift_tokens":34,"bonus_relic_pool":rel_mid})
	_mk_stage(d, {"id":"ch2_s4","chapter":2,"stage_number":4,"code":"2-4","display_name":"Siren's Sanctum","synopsis":"BOSS: Defeat Nereia to sever the abyssal siphon and unlock Darius Cinderbrand!","backdrop_path":bg_vault,"bgm_id":"battle_boss","stamina_cost":11,"recommended_power":4450,"enemy_level":8,"difficulty_multiplier":1.18,"turn_limit_3star":20,"prerequisite_stage_id":"ch2_s3","pre_dialogue_id":"dlg_ch2_boss","post_dialogue_id":"dlg_ch2_outro","waves":[["tidebound_golem","umbral_acolyte"],["boss_nereia","bramble_shade"]],"commander_exp":80,"hero_exp":400,"reward_gold":1500,"first_clear_gems":360,"drop_exp_tomes":5,"drop_relic_dust":14,"drop_skill_scrolls":3,"drop_awakening_orbs":2,"drop_essence_element":E.AZURE,"drop_essence_count":4,"drop_rift_tokens":55,"first_clear_tickets":2,"first_clear_hero_id":"darius_cinderbrand","guaranteed_first_relic_id":"relic_sunken_vestment","bonus_relic_pool":rel_late})

	# === CHAPTER 3: Ashen Forge Stronghold (Pyro) — Unlocks Mira Emberheart (SR) ===
	_mk_stage(d, {"id":"ch3_s1","chapter":3,"stage_number":1,"code":"3-1","display_name":"Slag Causeway","synopsis":"Ascend the magma aqueducts swarming with rogue Cinder Automatons.","backdrop_path":bg_forge,"bgm_id":"battle_standard","stamina_cost":9,"recommended_power":4800,"enemy_level":9,"difficulty_multiplier":1.20,"turn_limit_3star":16,"prerequisite_stage_id":"ch2_s4","pre_dialogue_id":"dlg_ch3_intro","waves":[["cinder_automaton","pyro_drake"],["cinder_automaton","rift_stalker","hollow_wisp"]],"commander_exp":70,"hero_exp":360,"reward_gold":1260,"first_clear_gems":200,"drop_exp_tomes":5,"drop_relic_dust":12,"drop_skill_scrolls":3,"drop_essence_element":E.PYRO,"drop_essence_count":2,"drop_rift_tokens":38,"bonus_relic_pool":rel_mid})
	_mk_stage(d, {"id":"ch3_s2","chapter":3,"stage_number":2,"code":"3-2","display_name":"Bellows Foundry","synopsis":"Vent the superheated meridian turbines guarded by Ember Drakes.","backdrop_path":bg_forge,"bgm_id":"battle_standard","stamina_cost":10,"recommended_power":5200,"enemy_level":10,"difficulty_multiplier":1.24,"turn_limit_3star":16,"prerequisite_stage_id":"ch3_s1","waves":[["pyro_drake","pyro_drake"],["cinder_automaton","solar_zealot"]],"commander_exp":78,"hero_exp":410,"reward_gold":1400,"first_clear_gems":200,"drop_exp_tomes":5,"drop_relic_dust":13,"drop_skill_scrolls":3,"drop_essence_element":E.PYRO,"drop_essence_count":3,"drop_rift_tokens":42,"bonus_relic_pool":rel_late})
	_mk_stage(d, {"id":"ch3_s3","chapter":3,"stage_number":3,"code":"3-3","display_name":"Anvil Bastion","synopsis":"Break the foundry guard barricading Mira's alchemical workshop.","backdrop_path":bg_forge,"bgm_id":"battle_standard","stamina_cost":10,"recommended_power":5600,"enemy_level":11,"difficulty_multiplier":1.28,"turn_limit_3star":17,"prerequisite_stage_id":"ch3_s2","waves":[["obsidian_knight","pyro_drake","umbral_acolyte"],["cinder_automaton","solar_zealot","pyro_drake"]],"commander_exp":86,"hero_exp":460,"reward_gold":1560,"first_clear_gems":220,"drop_exp_tomes":6,"drop_relic_dust":15,"drop_skill_scrolls":3,"drop_essence_element":E.PYRO,"drop_essence_count":3,"drop_rift_tokens":46,"bonus_relic_pool":rel_late})
	_mk_stage(d, {"id":"ch3_s4","chapter":3,"stage_number":4,"code":"3-4","display_name":"Heart of the Furnace","synopsis":"BOSS: Shut down Ignivar, Furnace Colossus, to save the Stronghold and unlock Mira Emberheart (SR)!","backdrop_path":bg_forge,"bgm_id":"battle_boss","stamina_cost":12,"recommended_power":6100,"enemy_level":12,"difficulty_multiplier":1.32,"turn_limit_3star":20,"prerequisite_stage_id":"ch3_s3","pre_dialogue_id":"dlg_ch3_boss","post_dialogue_id":"dlg_ch3_outro","waves":[["cinder_automaton","pyro_drake"],["boss_ignivar","cinder_automaton"]],"commander_exp":105,"hero_exp":540,"reward_gold":1950,"first_clear_gems":400,"drop_exp_tomes":7,"drop_relic_dust":18,"drop_skill_scrolls":4,"drop_awakening_orbs":2,"drop_essence_element":E.PYRO,"drop_essence_count":4,"drop_rift_tokens":65,"first_clear_tickets":2,"first_clear_hero_id":"mira_emberheart","guaranteed_first_relic_id":"relic_gale_compass","bonus_relic_pool":rel_late})

	# === CHAPTER 4: Emerald Canopy Isles (Verdant) — Unlocks Lyra Sylphwind (SR) ===
	_mk_stage(d, {"id":"ch4_s1","chapter":4,"stage_number":1,"code":"4-1","display_name":"Sunbeam Boughs","synopsis":"Clear Bramble Shades tangling the Cloudsea Strider launch perches.","backdrop_path":bg_canopy,"bgm_id":"battle_standard","stamina_cost":10,"recommended_power":6500,"enemy_level":13,"difficulty_multiplier":1.34,"turn_limit_3star":16,"prerequisite_stage_id":"ch3_s4","pre_dialogue_id":"dlg_ch4_intro","waves":[["bramble_shade","storm_harpy"],["bramble_shade","bramble_shade","umbral_acolyte"]],"commander_exp":92,"hero_exp":480,"reward_gold":1620,"first_clear_gems":220,"drop_exp_tomes":6,"drop_relic_dust":15,"drop_skill_scrolls":3,"drop_essence_element":E.VERDANT,"drop_essence_count":3,"drop_rift_tokens":48,"bonus_relic_pool":rel_late})
	_mk_stage(d, {"id":"ch4_s2","chapter":4,"stage_number":2,"code":"4-2","display_name":"Dewdrop Cascades","synopsis":"Purify the glowing forest waterfalls poisoned by Rift spores.","backdrop_path":bg_canopy,"bgm_id":"battle_standard","stamina_cost":10,"recommended_power":6900,"enemy_level":14,"difficulty_multiplier":1.36,"turn_limit_3star":17,"prerequisite_stage_id":"ch4_s1","waves":[["storm_harpy","tidebound_golem"],["bramble_shade","storm_harpy","rift_stalker"]],"commander_exp":98,"hero_exp":520,"reward_gold":1740,"first_clear_gems":220,"drop_exp_tomes":6,"drop_relic_dust":16,"drop_skill_scrolls":3,"drop_essence_element":E.VERDANT,"drop_essence_count":3,"drop_rift_tokens":52,"bonus_relic_pool":rel_late})
	_mk_stage(d, {"id":"ch4_s3","chapter":4,"stage_number":3,"code":"4-3","display_name":"Briar Archway","synopsis":"Cut through corrupted forest guardians surrounding the World-Tree roots.","backdrop_path":bg_canopy,"bgm_id":"battle_standard","stamina_cost":11,"recommended_power":7350,"enemy_level":15,"difficulty_multiplier":1.40,"turn_limit_3star":18,"prerequisite_stage_id":"ch4_s2","waves":[["bramble_shade","obsidian_knight"],["storm_harpy","bramble_shade","umbral_acolyte"]],"commander_exp":106,"hero_exp":560,"reward_gold":1880,"first_clear_gems":240,"drop_exp_tomes":7,"drop_relic_dust":17,"drop_skill_scrolls":4,"drop_essence_element":E.VERDANT,"drop_essence_count":3,"drop_rift_tokens":56,"bonus_relic_pool":rel_late})
	_mk_stage(d, {"id":"ch4_s4","chapter":4,"stage_number":4,"code":"4-4","display_name":"Elder Canopy Sanctum","synopsis":"BOSS: Cleanse Sylvara, Blighted Dryad Matriarch, and unlock Lyra Sylphwind (SR)!","backdrop_path":bg_canopy,"bgm_id":"battle_boss","stamina_cost":12,"recommended_power":7850,"enemy_level":16,"difficulty_multiplier":1.44,"turn_limit_3star":20,"prerequisite_stage_id":"ch4_s3","pre_dialogue_id":"dlg_ch4_boss","post_dialogue_id":"dlg_ch4_outro","waves":[["bramble_shade","storm_harpy"],["boss_sylvara","umbral_acolyte"]],"commander_exp":125,"hero_exp":650,"reward_gold":2250,"first_clear_gems":420,"drop_exp_tomes":8,"drop_relic_dust":20,"drop_skill_scrolls":4,"drop_awakening_orbs":2,"drop_essence_element":E.VERDANT,"drop_essence_count":5,"drop_rift_tokens":72,"first_clear_tickets":2,"first_clear_hero_id":"lyra_sylphwind","bonus_relic_pool":rel_late})

	# === CHAPTER 5: Northreach Glacier Bastion (Azure) — Unlocks Bram Ironbastion (SR) ===
	_mk_stage(d, {"id":"ch5_s1","chapter":5,"stage_number":1,"code":"5-1","display_name":"Rimegate Approach","synopsis":"March across freezing suspension bridges besieged by rogue Frostguards.","backdrop_path":bg_frost,"bgm_id":"battle_standard","stamina_cost":11,"recommended_power":8250,"enemy_level":16,"difficulty_multiplier":1.46,"turn_limit_3star":17,"prerequisite_stage_id":"ch4_s4","pre_dialogue_id":"dlg_ch5_intro","waves":[["frost_sentinel","tidebound_golem"],["frost_sentinel","rift_stalker","umbral_acolyte"]],"commander_exp":112,"hero_exp":600,"reward_gold":1960,"first_clear_gems":220,"drop_exp_tomes":7,"drop_relic_dust":18,"drop_skill_scrolls":4,"drop_essence_element":E.AZURE,"drop_essence_count":3,"drop_rift_tokens":58,"bonus_relic_pool":rel_late})
	_mk_stage(d, {"id":"ch5_s2","chapter":5,"stage_number":2,"code":"5-2","display_name":"Crystalline Ramparts","synopsis":"Relieve the Northern Watch garrison trapped behind glacier walls.","backdrop_path":bg_frost,"bgm_id":"battle_standard","stamina_cost":11,"recommended_power":8650,"enemy_level":17,"difficulty_multiplier":1.48,"turn_limit_3star":18,"prerequisite_stage_id":"ch5_s1","waves":[["frost_sentinel","frost_sentinel"],["obsidian_knight","tidebound_golem","umbral_acolyte"]],"commander_exp":120,"hero_exp":640,"reward_gold":2100,"first_clear_gems":240,"drop_exp_tomes":7,"drop_relic_dust":19,"drop_skill_scrolls":4,"drop_essence_element":E.AZURE,"drop_essence_count":3,"drop_rift_tokens":62,"bonus_relic_pool":rel_late})
	_mk_stage(d, {"id":"ch5_s3","chapter":5,"stage_number":3,"code":"5-3","display_name":"Hall of Frozen Spears","synopsis":"Shatter the glacial vanguard protecting the Aurora Summit.","backdrop_path":bg_frost,"bgm_id":"battle_standard","stamina_cost":12,"recommended_power":9100,"enemy_level":18,"difficulty_multiplier":1.52,"turn_limit_3star":18,"prerequisite_stage_id":"ch5_s2","waves":[["frost_sentinel","storm_harpy","void_reaper"],["astral_behemoth","frost_sentinel"]],"commander_exp":128,"hero_exp":690,"reward_gold":2250,"first_clear_gems":240,"drop_exp_tomes":8,"drop_relic_dust":20,"drop_skill_scrolls":4,"drop_essence_element":E.AZURE,"drop_essence_count":4,"drop_rift_tokens":66,"bonus_relic_pool":rel_late})
	_mk_stage(d, {"id":"ch5_s4","chapter":5,"stage_number":4,"code":"5-4","display_name":"Aurora Citadel Peak","synopsis":"BOSS: Vanquish Borealis, Permafrost Drake, and unlock Bram Ironbastion (SR)!","backdrop_path":bg_frost,"bgm_id":"battle_boss","stamina_cost":13,"recommended_power":9600,"enemy_level":19,"difficulty_multiplier":1.56,"turn_limit_3star":21,"prerequisite_stage_id":"ch5_s3","pre_dialogue_id":"dlg_ch5_boss","post_dialogue_id":"dlg_ch5_outro","waves":[["frost_sentinel","tidebound_golem"],["boss_borealis","frost_sentinel"]],"commander_exp":150,"hero_exp":780,"reward_gold":2650,"first_clear_gems":440,"drop_exp_tomes":9,"drop_relic_dust":24,"drop_skill_scrolls":5,"drop_awakening_orbs":3,"drop_essence_element":E.AZURE,"drop_essence_count":5,"drop_rift_tokens":80,"first_clear_tickets":2,"first_clear_hero_id":"bram_ironbastion","guaranteed_first_relic_id":"relic_aegis_radiant","bonus_relic_pool":rel_end})

	# === CHAPTER 6: Cloudsea Armada Graveyard (Verdant) — Unlocks Noxian Drift (R) ===
	_mk_stage(d, {"id":"ch6_s1","chapter":6,"stage_number":1,"code":"6-1","display_name":"Drifting Hulls","synopsis":"Board wrecked Dawnbreaker cruisers crawling with Tempest Wyverns.","backdrop_path":bg_canopy,"bgm_id":"battle_standard","stamina_cost":11,"recommended_power":10000,"enemy_level":19,"difficulty_multiplier":1.58,"turn_limit_3star":18,"prerequisite_stage_id":"ch5_s4","pre_dialogue_id":"dlg_ch6_intro","waves":[["storm_harpy","storm_harpy"],["void_reaper","bramble_shade","storm_harpy"]],"commander_exp":132,"hero_exp":710,"reward_gold":2300,"first_clear_gems":240,"drop_exp_tomes":8,"drop_relic_dust":20,"drop_skill_scrolls":4,"drop_essence_element":E.VERDANT,"drop_essence_count":4,"drop_rift_tokens":68,"bonus_relic_pool":rel_late})
	_mk_stage(d, {"id":"ch6_s2","chapter":6,"stage_number":2,"code":"6-2","display_name":"Storm-Shoal Deck","synopsis":"Intercept Eclipse salvage raiders plundering sky-ship cores.","backdrop_path":bg_canopy,"bgm_id":"battle_standard","stamina_cost":12,"recommended_power":10450,"enemy_level":20,"difficulty_multiplier":1.62,"turn_limit_3star":18,"prerequisite_stage_id":"ch6_s1","waves":[["void_reaper","cinder_automaton","storm_harpy"],["solar_zealot","storm_harpy"]],"commander_exp":140,"hero_exp":760,"reward_gold":2440,"first_clear_gems":240,"drop_exp_tomes":8,"drop_relic_dust":22,"drop_skill_scrolls":4,"drop_essence_element":E.VERDANT,"drop_essence_count":4,"drop_rift_tokens":72,"bonus_relic_pool":rel_late})
	_mk_stage(d, {"id":"ch6_s3","chapter":6,"stage_number":3,"code":"6-3","display_name":"Gale Turbine Spire","synopsis":"Disable the flagship's storm-shield projectors.","backdrop_path":bg_canopy,"bgm_id":"battle_standard","stamina_cost":12,"recommended_power":10900,"enemy_level":21,"difficulty_multiplier":1.66,"turn_limit_3star":19,"prerequisite_stage_id":"ch6_s2","waves":[["astral_behemoth","storm_harpy"],["storm_harpy","void_reaper","umbral_acolyte"]],"commander_exp":148,"hero_exp":810,"reward_gold":2600,"first_clear_gems":260,"drop_exp_tomes":9,"drop_relic_dust":23,"drop_skill_scrolls":5,"drop_essence_element":E.VERDANT,"drop_essence_count":4,"drop_rift_tokens":76,"bonus_relic_pool":rel_end})
	_mk_stage(d, {"id":"ch6_s4","chapter":6,"stage_number":4,"code":"6-4","display_name":"Bridge of the Zephyrus","synopsis":"BOSS: Reclaim Zephyrus, Tempest Dreadnought, and unlock Noxian Drift!","backdrop_path":bg_canopy,"bgm_id":"battle_boss","stamina_cost":13,"recommended_power":11450,"enemy_level":22,"difficulty_multiplier":1.70,"turn_limit_3star":21,"prerequisite_stage_id":"ch6_s3","pre_dialogue_id":"dlg_ch6_boss","post_dialogue_id":"dlg_ch6_outro","waves":[["storm_harpy","void_reaper"],["boss_zephyrus","storm_harpy"]],"commander_exp":170,"hero_exp":900,"reward_gold":3000,"first_clear_gems":460,"drop_exp_tomes":10,"drop_relic_dust":26,"drop_skill_scrolls":5,"drop_awakening_orbs":3,"drop_essence_element":E.VERDANT,"drop_essence_count":5,"drop_rift_tokens":88,"first_clear_tickets":3,"first_clear_hero_id":"noxian_drift","bonus_relic_pool":rel_end})

	# === CHAPTER 7: Clockwork Spire of Solis (Solar) — Unlocks Soraia Windcrest (SR) ===
	_mk_stage(d, {"id":"ch7_s1","chapter":7,"stage_number":1,"code":"7-1","display_name":"Pendulum Viaduct","synopsis":"Storm the golden gearwork bridges defended by Sunforge Templars.","backdrop_path":bg_forge,"bgm_id":"battle_standard","stamina_cost":12,"recommended_power":11850,"enemy_level":22,"difficulty_multiplier":1.72,"turn_limit_3star":18,"prerequisite_stage_id":"ch6_s4","pre_dialogue_id":"dlg_ch7_intro","waves":[["solar_zealot","cinder_automaton"],["solar_zealot","obsidian_knight","umbral_acolyte"]],"commander_exp":155,"hero_exp":840,"reward_gold":2720,"first_clear_gems":260,"drop_exp_tomes":9,"drop_relic_dust":24,"drop_skill_scrolls":5,"drop_essence_element":E.SOLAR,"drop_essence_count":4,"drop_rift_tokens":80,"bonus_relic_pool":rel_end})
	_mk_stage(d, {"id":"ch7_s2","chapter":7,"stage_number":2,"code":"7-2","display_name":"Heliostat Gallery","synopsis":"Shatter the mirror arrays focusing Eclipse beams onto Aethelgard.","backdrop_path":bg_forge,"bgm_id":"battle_standard","stamina_cost":12,"recommended_power":12250,"enemy_level":23,"difficulty_multiplier":1.76,"turn_limit_3star":19,"prerequisite_stage_id":"ch7_s1","waves":[["solar_zealot","pyro_drake","solar_zealot"],["astral_behemoth","umbral_acolyte"]],"commander_exp":164,"hero_exp":890,"reward_gold":2880,"first_clear_gems":260,"drop_exp_tomes":9,"drop_relic_dust":25,"drop_skill_scrolls":5,"drop_essence_element":E.SOLAR,"drop_essence_count":4,"drop_rift_tokens":84,"bonus_relic_pool":rel_end})
	_mk_stage(d, {"id":"ch7_s3","chapter":7,"stage_number":3,"code":"7-3","display_name":"Chronometer Shaft","synopsis":"Ascend the rotating meridian elevator under heavy templar fire.","backdrop_path":bg_forge,"bgm_id":"battle_standard","stamina_cost":13,"recommended_power":12700,"enemy_level":24,"difficulty_multiplier":1.80,"turn_limit_3star":19,"prerequisite_stage_id":"ch7_s2","waves":[["obsidian_knight","solar_zealot","void_reaper"],["astral_behemoth","solar_zealot"]],"commander_exp":172,"hero_exp":940,"reward_gold":3050,"first_clear_gems":280,"drop_exp_tomes":10,"drop_relic_dust":26,"drop_skill_scrolls":5,"drop_essence_element":E.SOLAR,"drop_essence_count":5,"drop_rift_tokens":88,"bonus_relic_pool":rel_end})
	_mk_stage(d, {"id":"ch7_s4","chapter":7,"stage_number":4,"code":"7-4","display_name":"Belfry of the Sunforge","synopsis":"BOSS: Topple Aurelion, Sunforge Archon, and unlock Soraia Windcrest (SR)!","backdrop_path":bg_forge,"bgm_id":"battle_boss","stamina_cost":14,"recommended_power":13200,"enemy_level":24,"difficulty_multiplier":1.84,"turn_limit_3star":22,"prerequisite_stage_id":"ch7_s3","pre_dialogue_id":"dlg_ch7_boss","post_dialogue_id":"dlg_ch7_outro","waves":[["solar_zealot","astral_behemoth"],["boss_aurelion","solar_zealot"]],"commander_exp":195,"hero_exp":1040,"reward_gold":3450,"first_clear_gems":480,"drop_exp_tomes":11,"drop_relic_dust":30,"drop_skill_scrolls":6,"drop_awakening_orbs":3,"drop_essence_element":E.SOLAR,"drop_essence_count":6,"drop_rift_tokens":96,"first_clear_tickets":3,"first_clear_hero_id":"soraia_windcrest","guaranteed_first_relic_id":"relic_helios_relic","bonus_relic_pool":rel_end})

	# === CHAPTER 8: Obsidian Observatory (Umbra) — Unlocks Ryohei Kurogane (SSR!) ===
	_mk_stage(d, {"id":"ch8_s1","chapter":8,"stage_number":1,"code":"8-1","display_name":"Star-Chart Cloister","synopsis":"Infiltrate the gravity-warped halls of the Astral Observatory.","backdrop_path":bg_rift,"bgm_id":"battle_standard","stamina_cost":13,"recommended_power":13500,"enemy_level":25,"difficulty_multiplier":1.86,"turn_limit_3star":19,"prerequisite_stage_id":"ch7_s4","pre_dialogue_id":"dlg_ch8_intro","waves":[["void_reaper","umbral_acolyte","rift_stalker"],["void_reaper","obsidian_knight"]],"commander_exp":178,"hero_exp":980,"reward_gold":3180,"first_clear_gems":280,"drop_exp_tomes":10,"drop_relic_dust":27,"drop_skill_scrolls":5,"drop_essence_element":E.UMBRA,"drop_essence_count":4,"drop_rift_tokens":90,"bonus_relic_pool":rel_end})
	_mk_stage(d, {"id":"ch8_s2","chapter":8,"stage_number":2,"code":"8-2","display_name":"Lens of Shadows","synopsis":"Disrupt the eclipse prisms bending starlight into void fissures.","backdrop_path":bg_rift,"bgm_id":"battle_standard","stamina_cost":13,"recommended_power":13900,"enemy_level":25,"difficulty_multiplier":1.90,"turn_limit_3star":19,"prerequisite_stage_id":"ch8_s1","waves":[["void_reaper","void_reaper"],["astral_behemoth","umbral_acolyte","void_reaper"]],"commander_exp":186,"hero_exp":1030,"reward_gold":3320,"first_clear_gems":280,"drop_exp_tomes":10,"drop_relic_dust":28,"drop_skill_scrolls":6,"drop_essence_element":E.UMBRA,"drop_essence_count":5,"drop_rift_tokens":94,"bonus_relic_pool":rel_end})
	_mk_stage(d, {"id":"ch8_s3","chapter":8,"stage_number":3,"code":"8-3","display_name":"Eclipse Orrery","synopsis":"Battle Nyxaria's inner coven amidst suspended planets.","backdrop_path":bg_rift,"bgm_id":"battle_standard","stamina_cost":14,"recommended_power":14300,"enemy_level":26,"difficulty_multiplier":1.94,"turn_limit_3star":20,"prerequisite_stage_id":"ch8_s2","waves":[["solar_zealot","void_reaper","umbral_acolyte"],["astral_behemoth","void_reaper","umbral_acolyte"]],"commander_exp":194,"hero_exp":1080,"reward_gold":3480,"first_clear_gems":300,"drop_exp_tomes":11,"drop_relic_dust":30,"drop_skill_scrolls":6,"drop_essence_element":E.UMBRA,"drop_essence_count":5,"drop_rift_tokens":98,"bonus_relic_pool":rel_end})
	_mk_stage(d, {"id":"ch8_s4","chapter":8,"stage_number":4,"code":"8-4","display_name":"Dome of Broken Stars","synopsis":"BOSS: Defeat Nyxaria, Eclipse Weaver Prime, and unlock Ryohei Kurogane (SSR)!","backdrop_path":bg_rift,"bgm_id":"battle_boss","stamina_cost":15,"recommended_power":14750,"enemy_level":26,"difficulty_multiplier":1.98,"turn_limit_3star":22,"prerequisite_stage_id":"ch8_s3","pre_dialogue_id":"dlg_ch8_boss","post_dialogue_id":"dlg_ch8_outro","waves":[["void_reaper","umbral_acolyte"],["boss_nyxaria","void_reaper"]],"commander_exp":220,"hero_exp":1180,"reward_gold":3950,"first_clear_gems":520,"drop_exp_tomes":12,"drop_relic_dust":34,"drop_skill_scrolls":6,"drop_awakening_orbs":4,"drop_essence_element":E.UMBRA,"drop_essence_count":6,"drop_meridian_cores":1,"drop_rift_tokens":110,"first_clear_tickets":3,"first_clear_hero_id":"ryohei_kurogane","bonus_relic_pool":rel_end})

	# === CHAPTER 9: Abyssal Maelstrom Trench (Azure) — Grants +35 Seraphina Shards ===
	_mk_stage(d, {"id":"ch9_s1","chapter":9,"stage_number":1,"code":"9-1","display_name":"Sunken Rift Rim","synopsis":"Dive past the Vault floor into glowing deep-sea meridian currents.","backdrop_path":bg_vault,"bgm_id":"battle_standard","stamina_cost":13,"recommended_power":15000,"enemy_level":26,"difficulty_multiplier":2.00,"turn_limit_3star":20,"prerequisite_stage_id":"ch8_s4","pre_dialogue_id":"dlg_ch9_intro","waves":[["tidebound_golem","frost_sentinel","umbral_acolyte"],["frost_sentinel","void_reaper"]],"commander_exp":200,"hero_exp":1120,"reward_gold":3560,"first_clear_gems":300,"drop_exp_tomes":11,"drop_relic_dust":30,"drop_skill_scrolls":6,"drop_essence_element":E.AZURE,"drop_essence_count":5,"drop_rift_tokens":102,"bonus_relic_pool":rel_end})
	_mk_stage(d, {"id":"ch9_s2","chapter":9,"stage_number":2,"code":"9-2","display_name":"Bioluminescent Chasm","synopsis":"Clear corrupted deep-vault constructs draining the Moonwell.","backdrop_path":bg_vault,"bgm_id":"battle_standard","stamina_cost":14,"recommended_power":15300,"enemy_level":27,"difficulty_multiplier":2.04,"turn_limit_3star":20,"prerequisite_stage_id":"ch9_s1","waves":[["frost_sentinel","bramble_shade","tidebound_golem"],["astral_behemoth","frost_sentinel"]],"commander_exp":208,"hero_exp":1160,"reward_gold":3720,"first_clear_gems":300,"drop_exp_tomes":11,"drop_relic_dust":32,"drop_skill_scrolls":6,"drop_essence_element":E.AZURE,"drop_essence_count":5,"drop_rift_tokens":106,"bonus_relic_pool":rel_end})
	_mk_stage(d, {"id":"ch9_s3","chapter":9,"stage_number":3,"code":"9-3","display_name":"Whirlpool Altar","synopsis":"Break the tidal seal imprisoning the ancient Moonwell spring.","backdrop_path":bg_vault,"bgm_id":"battle_standard","stamina_cost":14,"recommended_power":15600,"enemy_level":27,"difficulty_multiplier":2.08,"turn_limit_3star":21,"prerequisite_stage_id":"ch9_s2","waves":[["frost_sentinel","void_reaper","tidebound_golem"],["astral_behemoth","frost_sentinel","umbral_acolyte"]],"commander_exp":216,"hero_exp":1220,"reward_gold":3880,"first_clear_gems":320,"drop_exp_tomes":12,"drop_relic_dust":34,"drop_skill_scrolls":7,"drop_essence_element":E.AZURE,"drop_essence_count":6,"drop_rift_tokens":110,"bonus_relic_pool":rel_end})
	_mk_stage(d, {"id":"ch9_s4","chapter":9,"stage_number":4,"code":"9-4","display_name":"Fathomless Maelstrom","synopsis":"BOSS: Slay Leviathor, Abyssal Rift Serpent, for +35 Seraphina Shards & Meridian Core!","backdrop_path":bg_vault,"bgm_id":"battle_boss","stamina_cost":15,"recommended_power":15950,"enemy_level":28,"difficulty_multiplier":2.12,"turn_limit_3star":23,"prerequisite_stage_id":"ch9_s3","pre_dialogue_id":"dlg_ch9_boss","waves":[["frost_sentinel","astral_behemoth"],["boss_leviathor","tidebound_golem"]],"commander_exp":245,"hero_exp":1320,"reward_gold":4350,"first_clear_gems":540,"drop_exp_tomes":13,"drop_relic_dust":38,"drop_skill_scrolls":7,"drop_awakening_orbs":4,"drop_essence_element":E.AZURE,"drop_essence_count":6,"drop_meridian_cores":1,"drop_rift_tokens":125,"first_clear_tickets":3,"first_clear_hero_id":"seraphina_lin","first_clear_hero_shards":35,"bonus_relic_pool":rel_end})

	# === CHAPTER 10: Crimson Crucible of Cinders (Pyro) — Unlocks Vespera Nyx (SSR!) ===
	_mk_stage(d, {"id":"ch10_s1","chapter":10,"stage_number":1,"code":"10-1","display_name":"Obsidian Caldera","synopsis":"Cross the volcanic perimeter guarding the bridge to the Umbral Rift.","backdrop_path":bg_forge,"bgm_id":"battle_standard","stamina_cost":14,"recommended_power":16200,"enemy_level":28,"difficulty_multiplier":2.15,"turn_limit_3star":20,"prerequisite_stage_id":"ch9_s4","pre_dialogue_id":"dlg_ch10_intro","waves":[["pyro_drake","cinder_automaton","void_reaper"],["pyro_drake","solar_zealot"]],"commander_exp":224,"hero_exp":1260,"reward_gold":4020,"first_clear_gems":320,"drop_exp_tomes":12,"drop_relic_dust":35,"drop_skill_scrolls":7,"drop_essence_element":E.PYRO,"drop_essence_count":6,"drop_rift_tokens":116,"bonus_relic_pool":rel_end})
	_mk_stage(d, {"id":"ch10_s2","chapter":10,"stage_number":2,"code":"10-2","display_name":"Star-Furnace Rampart","synopsis":"Push through molten shock-troops forged in fallen star-fire.","backdrop_path":bg_forge,"bgm_id":"battle_standard","stamina_cost":14,"recommended_power":16450,"enemy_level":28,"difficulty_multiplier":2.18,"turn_limit_3star":21,"prerequisite_stage_id":"ch10_s1","waves":[["pyro_drake","astral_behemoth"],["pyro_drake","solar_zealot","void_reaper"]],"commander_exp":232,"hero_exp":1320,"reward_gold":4180,"first_clear_gems":320,"drop_exp_tomes":12,"drop_relic_dust":36,"drop_skill_scrolls":7,"drop_essence_element":E.PYRO,"drop_essence_count":6,"drop_rift_tokens":120,"bonus_relic_pool":rel_end})
	_mk_stage(d, {"id":"ch10_s3","chapter":10,"stage_number":3,"code":"10-3","display_name":"Cinder Shogun's Gate","synopsis":"Duel the elite forge guard outside Kagutsuchi-Zero's arena.","backdrop_path":bg_forge,"bgm_id":"battle_standard","stamina_cost":15,"recommended_power":16700,"enemy_level":29,"difficulty_multiplier":2.22,"turn_limit_3star":21,"prerequisite_stage_id":"ch10_s2","waves":[["solar_zealot","pyro_drake","astral_behemoth"],["void_reaper","astral_behemoth","pyro_drake"]],"commander_exp":242,"hero_exp":1380,"reward_gold":4360,"first_clear_gems":340,"drop_exp_tomes":13,"drop_relic_dust":38,"drop_skill_scrolls":7,"drop_essence_element":E.PYRO,"drop_essence_count":6,"drop_rift_tokens":126,"bonus_relic_pool":rel_end})
	_mk_stage(d, {"id":"ch10_s4","chapter":10,"stage_number":4,"code":"10-4","display_name":"Crucible of Zero-Point Flame","synopsis":"BOSS: Defeat Kagutsuchi-Zero, Ashen Overlord, and unlock Vespera Nyx (SSR)!","backdrop_path":bg_forge,"bgm_id":"battle_boss","stamina_cost":15,"recommended_power":17100,"enemy_level":29,"difficulty_multiplier":2.26,"turn_limit_3star":23,"prerequisite_stage_id":"ch10_s3","pre_dialogue_id":"dlg_ch10_boss","post_dialogue_id":"dlg_ch10_outro","waves":[["pyro_drake","astral_behemoth"],["boss_kagutsuchi","solar_zealot"]],"commander_exp":270,"hero_exp":1480,"reward_gold":4850,"first_clear_gems":580,"drop_exp_tomes":14,"drop_relic_dust":42,"drop_skill_scrolls":8,"drop_awakening_orbs":4,"drop_essence_element":E.PYRO,"drop_essence_count":7,"drop_meridian_cores":1,"drop_rift_tokens":140,"first_clear_tickets":4,"first_clear_hero_id":"vespera_nyx","bonus_relic_pool":rel_end})

	# === CHAPTER 11: Shattered Meridian Bridge (Solar) — Grants +40 Kaelen Shards ===
	_mk_stage(d, {"id":"ch11_s1","chapter":11,"stage_number":1,"code":"11-1","display_name":"Fractured Basalt Span","synopsis":"Charge across the suspended obsidian bridge into the heart of the Eclipse.","backdrop_path":bg_rift,"bgm_id":"battle_standard","stamina_cost":15,"recommended_power":17350,"enemy_level":29,"difficulty_multiplier":2.28,"turn_limit_3star":21,"prerequisite_stage_id":"ch10_s4","pre_dialogue_id":"dlg_ch11_intro","waves":[["obsidian_knight","void_reaper","storm_harpy"],["astral_behemoth","solar_zealot","umbral_acolyte"]],"commander_exp":250,"hero_exp":1420,"reward_gold":4520,"first_clear_gems":340,"drop_exp_tomes":13,"drop_relic_dust":40,"drop_skill_scrolls":8,"drop_essence_element":E.SOLAR,"drop_essence_count":6,"drop_rift_tokens":132,"bonus_relic_pool":rel_end})
	_mk_stage(d, {"id":"ch11_s2","chapter":11,"stage_number":2,"code":"11-2","display_name":"Arch of Fallen Stars","synopsis":"Withstand synchronized elemental assaults from the Sovereign's royal legion.","backdrop_path":bg_rift,"bgm_id":"battle_standard","stamina_cost":15,"recommended_power":17650,"enemy_level":29,"difficulty_multiplier":2.32,"turn_limit_3star":22,"prerequisite_stage_id":"ch11_s1","waves":[["frost_sentinel","pyro_drake","storm_harpy"],["astral_behemoth","void_reaper","solar_zealot"]],"commander_exp":260,"hero_exp":1480,"reward_gold":4700,"first_clear_gems":340,"drop_exp_tomes":14,"drop_relic_dust":42,"drop_skill_scrolls":8,"drop_essence_element":E.SOLAR,"drop_essence_count":7,"drop_rift_tokens":138,"bonus_relic_pool":rel_end})
	_mk_stage(d, {"id":"ch11_s3","chapter":11,"stage_number":3,"code":"11-3","display_name":"Threshold of Convergence","synopsis":"Breach the twin behemoth bastion guarding the inner Throne Gate.","backdrop_path":bg_rift,"bgm_id":"battle_boss","stamina_cost":15,"recommended_power":18000,"enemy_level":30,"difficulty_multiplier":2.36,"turn_limit_3star":22,"prerequisite_stage_id":"ch11_s2","waves":[["astral_behemoth","void_reaper","umbral_acolyte"],["astral_behemoth","astral_behemoth"]],"commander_exp":275,"hero_exp":1560,"reward_gold":4950,"first_clear_gems":380,"drop_exp_tomes":15,"drop_relic_dust":44,"drop_skill_scrolls":8,"drop_awakening_orbs":2,"drop_essence_element":E.SOLAR,"drop_essence_count":7,"drop_rift_tokens":145,"bonus_relic_pool":rel_end})
	_mk_stage(d, {"id":"ch11_s4","chapter":11,"stage_number":4,"code":"11-4","display_name":"Citadel Bridgehead","synopsis":"BOSS: Overcome the resurrected Twin Eclipse Wardens (Valkor & Nereia) for +40 Kaelen Shards!","backdrop_path":bg_rift,"bgm_id":"battle_boss","stamina_cost":16,"recommended_power":18400,"enemy_level":30,"difficulty_multiplier":2.40,"turn_limit_3star":24,"prerequisite_stage_id":"ch11_s3","pre_dialogue_id":"dlg_ch11_boss","waves":[["solar_zealot","void_reaper","umbral_acolyte"],["boss_valkor","boss_nereia"]],"commander_exp":300,"hero_exp":1680,"reward_gold":5400,"first_clear_gems":640,"drop_exp_tomes":16,"drop_relic_dust":48,"drop_skill_scrolls":9,"drop_awakening_orbs":5,"drop_essence_element":E.SOLAR,"drop_essence_count":8,"drop_meridian_cores":2,"drop_rift_tokens":160,"first_clear_tickets":5,"first_clear_hero_id":"kaelen_voss","first_clear_hero_shards":40,"bonus_relic_pool":rel_end})

	# === CHAPTER 12: Throne of the Sovereign Eclipse (Umbra Finale!) ===
	_mk_stage(d, {"id":"ch12_s1","chapter":12,"stage_number":1,"code":"12-1","display_name":"Hall of Shattered Crowns","synopsis":"Enter the Sovereign's celestial cathedral where all twelve ley-lines converge.","backdrop_path":bg_rift,"bgm_id":"battle_standard","stamina_cost":15,"recommended_power":18700,"enemy_level":30,"difficulty_multiplier":2.42,"turn_limit_3star":22,"prerequisite_stage_id":"ch11_s4","pre_dialogue_id":"dlg_ch12_intro","waves":[["void_reaper","astral_behemoth","umbral_acolyte"],["solar_zealot","void_reaper","frost_sentinel"]],"commander_exp":285,"hero_exp":1620,"reward_gold":5100,"first_clear_gems":380,"drop_exp_tomes":15,"drop_relic_dust":46,"drop_skill_scrolls":9,"drop_essence_element":E.UMBRA,"drop_essence_count":7,"drop_rift_tokens":150,"bonus_relic_pool":rel_end})
	_mk_stage(d, {"id":"ch12_s2","chapter":12,"stage_number":2,"code":"12-2","display_name":"Vortex of Twelve Stars","synopsis":"Fight past the Sovereign's elemental echoes defending the Eclipse Heart.","backdrop_path":bg_rift,"bgm_id":"battle_boss","stamina_cost":15,"recommended_power":19100,"enemy_level":30,"difficulty_multiplier":2.46,"turn_limit_3star":23,"prerequisite_stage_id":"ch12_s1","waves":[["boss_ignivar","void_reaper"],["boss_borealis","umbral_acolyte"]],"commander_exp":305,"hero_exp":1720,"reward_gold":5450,"first_clear_gems":400,"drop_exp_tomes":16,"drop_relic_dust":50,"drop_skill_scrolls":9,"drop_awakening_orbs":2,"drop_essence_element":E.UMBRA,"drop_essence_count":8,"drop_rift_tokens":160,"bonus_relic_pool":rel_end})
	_mk_stage(d, {"id":"ch12_s3","chapter":12,"stage_number":3,"code":"12-3","display_name":"Sanctum of Eternal Night","synopsis":"Defeat Aurelion & Nyxaria's final Eclipse barrier before Malakor awakens.","backdrop_path":bg_rift,"bgm_id":"battle_boss","stamina_cost":16,"recommended_power":19500,"enemy_level":30,"difficulty_multiplier":2.50,"turn_limit_3star":24,"prerequisite_stage_id":"ch12_s2","waves":[["astral_behemoth","void_reaper","solar_zealot"],["boss_nyxaria","astral_behemoth"]],"commander_exp":330,"hero_exp":1840,"reward_gold":5850,"first_clear_gems":440,"drop_exp_tomes":17,"drop_relic_dust":54,"drop_skill_scrolls":10,"drop_awakening_orbs":3,"drop_essence_element":E.UMBRA,"drop_essence_count":8,"drop_meridian_cores":1,"drop_rift_tokens":175,"bonus_relic_pool":rel_end})
	_mk_stage(d, {"id":"ch12_s4","chapter":12,"stage_number":4,"code":"12-4","display_name":"Eclipse Sovereign's Throne","synopsis":"ACT IV BOSS: Vanquish Malakor, Sovereign of the Umbral Rift, to unlock Act V: The Celestial Horizon!","backdrop_path":bg_rift,"bgm_id":"battle_boss","stamina_cost":18,"recommended_power":20200,"enemy_level":30,"difficulty_multiplier":2.58,"turn_limit_3star":26,"prerequisite_stage_id":"ch12_s3","pre_dialogue_id":"dlg_ch12_boss","post_dialogue_id":"dlg_ch12_epilogue","waves":[["astral_behemoth","void_reaper","umbral_acolyte"],["boss_malakor","void_reaper"]],"commander_exp":450,"hero_exp":2400,"reward_gold":8000,"first_clear_gems":1200,"drop_exp_tomes":25,"drop_relic_dust":70,"drop_skill_scrolls":14,"drop_awakening_orbs":6,"drop_essence_element":E.UMBRA,"drop_essence_count":10,"drop_meridian_cores":3,"drop_rift_tokens":250,"first_clear_tickets":10,"first_clear_hero_id":"kaelen_voss","first_clear_hero_shards":50,"guaranteed_first_relic_id":"relic_eclipse_prism","bonus_relic_pool":rel_end,"bonus_relic_chance":1.0})

	# =========================================================================
	# ACTS V & VI — CHAPTERS 13–20 (32 STAGES TO THE TRUE GRAND FINALE!)
	# =========================================================================
	var bg_horizon := "res://assets/art/backgrounds/bg_celestial_horizon.png"
	var bg_eternal := "res://assets/art/backgrounds/bg_eternal_meridian.png"
	var rel_mythic_pool := PackedStringArray(["relic_helios_relic","relic_aegis_radiant","relic_eclipse_prism"])

	# === CHAPTER 13: Starlight Archipelago (Solar — Act V Opens!) ===
	_mk_stage(d, {"id":"ch13_s1","chapter":13,"stage_number":1,"code":"13-1","display_name":"Stratosphere Star-Bridge","synopsis":"Ascend the golden meridian bridge above the Cloudsea into the Starlight Archipelago.","backdrop_path":bg_horizon,"bgm_id":"battle_standard","stamina_cost":16,"recommended_power":20800,"enemy_level":31,"difficulty_multiplier":2.62,"turn_limit_3star":22,"prerequisite_stage_id":"ch12_s4","pre_dialogue_id":"dlg_ch13_intro","waves":[["solar_zealot","astral_behemoth","storm_harpy"],["solar_zealot","astral_behemoth","void_reaper"]],"commander_exp":340,"hero_exp":1900,"reward_gold":6000,"first_clear_gems":400,"drop_exp_tomes":16,"drop_relic_dust":52,"drop_skill_scrolls":10,"drop_essence_element":E.SOLAR,"drop_essence_count":8,"drop_mythic_fragments":2,"drop_rift_tokens":180,"bonus_relic_pool":rel_mythic_pool})
	_mk_stage(d, {"id":"ch13_s2","chapter":13,"stage_number":2,"code":"13-2","display_name":"Luminous Moorings","synopsis":"Clear celestial dock guardians trying to sever the Dawnbreaker sky-fleet.","backdrop_path":bg_horizon,"bgm_id":"battle_standard","stamina_cost":16,"recommended_power":21200,"enemy_level":31,"difficulty_multiplier":2.66,"turn_limit_3star":22,"prerequisite_stage_id":"ch13_s1","waves":[["solar_zealot","obsidian_knight","pyro_drake"],["astral_behemoth","solar_zealot","umbral_acolyte"]],"commander_exp":355,"hero_exp":1980,"reward_gold":6250,"first_clear_gems":400,"drop_exp_tomes":17,"drop_relic_dust":54,"drop_skill_scrolls":10,"drop_essence_element":E.SOLAR,"drop_essence_count":8,"drop_mythic_fragments":2,"drop_rift_tokens":188,"bonus_relic_pool":rel_mythic_pool})
	_mk_stage(d, {"id":"ch13_s3","chapter":13,"stage_number":3,"code":"13-3","display_name":"Beacon Promenade","synopsis":"Overwhelm twin Solar constructs guarding Heliarch Solon's astral pier.","backdrop_path":bg_horizon,"bgm_id":"battle_boss","stamina_cost":17,"recommended_power":21600,"enemy_level":32,"difficulty_multiplier":2.70,"turn_limit_3star":23,"prerequisite_stage_id":"ch13_s2","waves":[["astral_behemoth","solar_zealot","storm_harpy"],["boss_aurelion","astral_behemoth"]],"commander_exp":375,"hero_exp":2080,"reward_gold":6500,"first_clear_gems":440,"drop_exp_tomes":18,"drop_relic_dust":56,"drop_skill_scrolls":11,"drop_awakening_orbs":3,"drop_essence_element":E.SOLAR,"drop_essence_count":9,"drop_mythic_fragments":3,"drop_rift_tokens":196,"bonus_relic_pool":rel_mythic_pool})
	_mk_stage(d, {"id":"ch13_s4","chapter":13,"stage_number":4,"code":"13-4","display_name":"Pier of the Dawn Decree","synopsis":"BOSS: Defeat Heliarch Solon for Astral Crowns, Mythic Fragments & +35 Lyra Shards!","backdrop_path":bg_horizon,"bgm_id":"battle_boss","stamina_cost":18,"recommended_power":22200,"enemy_level":32,"difficulty_multiplier":2.76,"turn_limit_3star":25,"prerequisite_stage_id":"ch13_s3","pre_dialogue_id":"dlg_ch13_boss","post_dialogue_id":"dlg_ch13_outro","waves":[["solar_zealot","astral_behemoth","storm_harpy"],["boss_solon","solar_zealot"]],"commander_exp":420,"hero_exp":2300,"reward_gold":7400,"first_clear_gems":680,"drop_exp_tomes":20,"drop_relic_dust":64,"drop_skill_scrolls":12,"drop_awakening_orbs":5,"drop_essence_element":E.SOLAR,"drop_essence_count":10,"drop_meridian_cores":2,"drop_astral_crowns":2,"drop_mythic_fragments":6,"drop_rift_tokens":220,"first_clear_tickets":4,"first_clear_hero_id":"lyra_sylphwind","first_clear_hero_shards":35,"bonus_relic_pool":rel_mythic_pool})

	# === CHAPTER 14: Mirror-Tide Conservatory (Azure) ===
	_mk_stage(d, {"id":"ch14_s1","chapter":14,"stage_number":1,"code":"14-1","display_name":"Glass Tidewalks","synopsis":"Traverse flooded starlight gardens reflecting alternate eras of Aethelgard.","backdrop_path":bg_vault,"bgm_id":"battle_standard","stamina_cost":16,"recommended_power":22600,"enemy_level":33,"difficulty_multiplier":2.80,"turn_limit_3star":22,"prerequisite_stage_id":"ch13_s4","pre_dialogue_id":"dlg_ch14_intro","waves":[["frost_sentinel","tidebound_golem","umbral_acolyte"],["frost_sentinel","astral_behemoth","void_reaper"]],"commander_exp":385,"hero_exp":2150,"reward_gold":6700,"first_clear_gems":420,"drop_exp_tomes":18,"drop_relic_dust":58,"drop_skill_scrolls":11,"drop_essence_element":E.AZURE,"drop_essence_count":9,"drop_mythic_fragments":2,"drop_rift_tokens":205,"bonus_relic_pool":rel_mythic_pool})
	_mk_stage(d, {"id":"ch14_s2","chapter":14,"stage_number":2,"code":"14-2","display_name":"Prism Basin","synopsis":"Break crystal siphon barriers channeling tidal pressure.","backdrop_path":bg_vault,"bgm_id":"battle_standard","stamina_cost":17,"recommended_power":23000,"enemy_level":33,"difficulty_multiplier":2.84,"turn_limit_3star":23,"prerequisite_stage_id":"ch14_s1","waves":[["frost_sentinel","frost_sentinel","storm_harpy"],["astral_behemoth","tidebound_golem","frost_sentinel"]],"commander_exp":400,"hero_exp":2240,"reward_gold":6950,"first_clear_gems":420,"drop_exp_tomes":19,"drop_relic_dust":60,"drop_skill_scrolls":11,"drop_essence_element":E.AZURE,"drop_essence_count":9,"drop_mythic_fragments":3,"drop_rift_tokens":212,"bonus_relic_pool":rel_mythic_pool})
	_mk_stage(d, {"id":"ch14_s3","chapter":14,"stage_number":3,"code":"14-3","display_name":"Hall of Drowned Reflections","synopsis":"Overcome mirrored Abyssal Wardens before Thalassia's sanctum.","backdrop_path":bg_vault,"bgm_id":"battle_boss","stamina_cost":17,"recommended_power":23500,"enemy_level":34,"difficulty_multiplier":2.88,"turn_limit_3star":24,"prerequisite_stage_id":"ch14_s2","waves":[["frost_sentinel","void_reaper","astral_behemoth"],["boss_leviathor","frost_sentinel"]],"commander_exp":420,"hero_exp":2340,"reward_gold":7250,"first_clear_gems":460,"drop_exp_tomes":20,"drop_relic_dust":62,"drop_skill_scrolls":12,"drop_awakening_orbs":3,"drop_essence_element":E.AZURE,"drop_essence_count":10,"drop_mythic_fragments":3,"drop_rift_tokens":220,"bonus_relic_pool":rel_mythic_pool})
	_mk_stage(d, {"id":"ch14_s4","chapter":14,"stage_number":4,"code":"14-4","display_name":"Reflective Sanctum","synopsis":"BOSS: Defeat Thalassia, Empress of the Astral Tides, for Astral Crowns & +35 Talen Shards!","backdrop_path":bg_vault,"bgm_id":"battle_boss","stamina_cost":18,"recommended_power":24100,"enemy_level":34,"difficulty_multiplier":2.94,"turn_limit_3star":25,"prerequisite_stage_id":"ch14_s3","pre_dialogue_id":"dlg_ch14_boss","post_dialogue_id":"dlg_ch14_outro","waves":[["frost_sentinel","astral_behemoth","umbral_acolyte"],["boss_thalassia","frost_sentinel"]],"commander_exp":460,"hero_exp":2550,"reward_gold":8000,"first_clear_gems":700,"drop_exp_tomes":22,"drop_relic_dust":70,"drop_skill_scrolls":13,"drop_awakening_orbs":5,"drop_essence_element":E.AZURE,"drop_essence_count":10,"drop_meridian_cores":2,"drop_astral_crowns":2,"drop_mythic_fragments":6,"drop_rift_tokens":240,"first_clear_tickets":4,"first_clear_hero_id":"talen_frostveil","first_clear_hero_shards":35,"bonus_relic_pool":rel_mythic_pool})

	# === CHAPTER 15: World-Root Sanctum (Verdant) ===
	_mk_stage(d, {"id":"ch15_s1","chapter":15,"stage_number":1,"code":"15-1","display_name":"Sky-Bough Bridges","synopsis":"Cross living emerald roots weaving together the upper Celestial Horizon.","backdrop_path":bg_canopy,"bgm_id":"battle_standard","stamina_cost":17,"recommended_power":24500,"enemy_level":35,"difficulty_multiplier":2.98,"turn_limit_3star":23,"prerequisite_stage_id":"ch14_s4","pre_dialogue_id":"dlg_ch15_intro","waves":[["storm_harpy","bramble_shade","astral_behemoth"],["storm_harpy","void_reaper","solar_zealot"]],"commander_exp":430,"hero_exp":2400,"reward_gold":7400,"first_clear_gems":440,"drop_exp_tomes":20,"drop_relic_dust":64,"drop_skill_scrolls":12,"drop_essence_element":E.VERDANT,"drop_essence_count":9,"drop_mythic_fragments":3,"drop_rift_tokens":228,"bonus_relic_pool":rel_mythic_pool})
	_mk_stage(d, {"id":"ch15_s2","chapter":15,"stage_number":2,"code":"15-2","display_name":"Dewlight Atrium","synopsis":"Purify ancient sap-spires pulsing with Reset commands.","backdrop_path":bg_canopy,"bgm_id":"battle_standard","stamina_cost":17,"recommended_power":25000,"enemy_level":35,"difficulty_multiplier":3.02,"turn_limit_3star":23,"prerequisite_stage_id":"ch15_s1","waves":[["storm_harpy","storm_harpy","frost_sentinel"],["astral_behemoth","bramble_shade","umbral_acolyte"]],"commander_exp":445,"hero_exp":2500,"reward_gold":7700,"first_clear_gems":440,"drop_exp_tomes":21,"drop_relic_dust":66,"drop_skill_scrolls":12,"drop_essence_element":E.VERDANT,"drop_essence_count":10,"drop_mythic_fragments":3,"drop_rift_tokens":236,"bonus_relic_pool":rel_mythic_pool})
	_mk_stage(d, {"id":"ch15_s3","chapter":15,"stage_number":3,"code":"15-3","display_name":"Canopy Crown","synopsis":"Best the resurgent guardians of the Elder Canopy.","backdrop_path":bg_canopy,"bgm_id":"battle_boss","stamina_cost":18,"recommended_power":25500,"enemy_level":36,"difficulty_multiplier":3.08,"turn_limit_3star":24,"prerequisite_stage_id":"ch15_s2","waves":[["storm_harpy","astral_behemoth","solar_zealot"],["boss_sylvara","boss_zephyrus"]],"commander_exp":470,"hero_exp":2620,"reward_gold":8050,"first_clear_gems":480,"drop_exp_tomes":22,"drop_relic_dust":68,"drop_skill_scrolls":13,"drop_awakening_orbs":4,"drop_essence_element":E.VERDANT,"drop_essence_count":10,"drop_mythic_fragments":4,"drop_rift_tokens":245,"bonus_relic_pool":rel_mythic_pool})
	_mk_stage(d, {"id":"ch15_s4","chapter":15,"stage_number":4,"code":"15-4","display_name":"Elder Root Throne","synopsis":"BOSS: Defeat Vyridian, World-Root Colossus, for Astral Crowns & +35 Soraia Shards!","backdrop_path":bg_canopy,"bgm_id":"battle_boss","stamina_cost":19,"recommended_power":26100,"enemy_level":36,"difficulty_multiplier":3.14,"turn_limit_3star":26,"prerequisite_stage_id":"ch15_s3","pre_dialogue_id":"dlg_ch15_boss","post_dialogue_id":"dlg_ch15_outro","waves":[["storm_harpy","astral_behemoth","bramble_shade"],["boss_vyridian","storm_harpy"]],"commander_exp":510,"hero_exp":2850,"reward_gold":8800,"first_clear_gems":740,"drop_exp_tomes":24,"drop_relic_dust":76,"drop_skill_scrolls":14,"drop_awakening_orbs":6,"drop_essence_element":E.VERDANT,"drop_essence_count":11,"drop_meridian_cores":2,"drop_astral_crowns":2,"drop_mythic_fragments":7,"drop_rift_tokens":265,"first_clear_tickets":5,"first_clear_hero_id":"soraia_windcrest","first_clear_hero_shards":35,"bonus_relic_pool":rel_mythic_pool})

	# === CHAPTER 16: Star-Forge Caldera (Pyro — Act V Finale!) ===
	_mk_stage(d, {"id":"ch16_s1","chapter":16,"stage_number":1,"code":"16-1","display_name":"Solar Crucible Rim","synopsis":"March into the stellar foundry where Aethelgard's mythic blades were born.","backdrop_path":bg_forge,"bgm_id":"battle_standard","stamina_cost":18,"recommended_power":26500,"enemy_level":37,"difficulty_multiplier":3.18,"turn_limit_3star":23,"prerequisite_stage_id":"ch15_s4","pre_dialogue_id":"dlg_ch16_intro","waves":[["pyro_drake","solar_zealot","astral_behemoth"],["pyro_drake","void_reaper","cinder_automaton"]],"commander_exp":480,"hero_exp":2700,"reward_gold":8200,"first_clear_gems":460,"drop_exp_tomes":22,"drop_relic_dust":72,"drop_skill_scrolls":13,"drop_essence_element":E.PYRO,"drop_essence_count":10,"drop_mythic_fragments":3,"drop_rift_tokens":255,"bonus_relic_pool":rel_mythic_pool})
	_mk_stage(d, {"id":"ch16_s2","chapter":16,"stage_number":2,"code":"16-2","display_name":"Star-Iron Smelters","synopsis":"Break molten sentinels fueling Pyraxion's supernova reactors.","backdrop_path":bg_forge,"bgm_id":"battle_standard","stamina_cost":18,"recommended_power":27000,"enemy_level":37,"difficulty_multiplier":3.24,"turn_limit_3star":24,"prerequisite_stage_id":"ch16_s1","waves":[["pyro_drake","pyro_drake","astral_behemoth"],["astral_behemoth","solar_zealot","pyro_drake"]],"commander_exp":500,"hero_exp":2820,"reward_gold":8550,"first_clear_gems":460,"drop_exp_tomes":23,"drop_relic_dust":74,"drop_skill_scrolls":13,"drop_essence_element":E.PYRO,"drop_essence_count":10,"drop_mythic_fragments":4,"drop_rift_tokens":264,"bonus_relic_pool":rel_mythic_pool})
	_mk_stage(d, {"id":"ch16_s3","chapter":16,"stage_number":3,"code":"16-3","display_name":"Anvil Approach","synopsis":"Duel forged echoes of Ignivar & Kagutsuchi before the Supernova Anvil.","backdrop_path":bg_forge,"bgm_id":"battle_boss","stamina_cost":19,"recommended_power":27600,"enemy_level":38,"difficulty_multiplier":3.30,"turn_limit_3star":25,"prerequisite_stage_id":"ch16_s2","waves":[["pyro_drake","astral_behemoth","solar_zealot"],["boss_ignivar","boss_kagutsuchi"]],"commander_exp":525,"hero_exp":2960,"reward_gold":8950,"first_clear_gems":500,"drop_exp_tomes":24,"drop_relic_dust":78,"drop_skill_scrolls":14,"drop_awakening_orbs":4,"drop_essence_element":E.PYRO,"drop_essence_count":11,"drop_mythic_fragments":4,"drop_rift_tokens":275,"bonus_relic_pool":rel_mythic_pool})
	_mk_stage(d, {"id":"ch16_s4","chapter":16,"stage_number":4,"code":"16-4","display_name":"Supernova Anvil","synopsis":"ACT V FINALE BOSS: Defeat Pyraxion to breach Act VI & earn +40 Ryohei Shards, 3 Crowns & 8 Mythic Frags!","backdrop_path":bg_forge,"bgm_id":"battle_boss","stamina_cost":20,"recommended_power":28300,"enemy_level":38,"difficulty_multiplier":3.36,"turn_limit_3star":26,"prerequisite_stage_id":"ch16_s3","pre_dialogue_id":"dlg_ch16_boss","post_dialogue_id":"dlg_ch16_outro","waves":[["pyro_drake","astral_behemoth","solar_zealot"],["boss_pyraxion","pyro_drake"]],"commander_exp":580,"hero_exp":3200,"reward_gold":9800,"first_clear_gems":850,"drop_exp_tomes":26,"drop_relic_dust":86,"drop_skill_scrolls":15,"drop_awakening_orbs":6,"drop_essence_element":E.PYRO,"drop_essence_count":12,"drop_meridian_cores":3,"drop_astral_crowns":3,"drop_mythic_fragments":8,"drop_rift_tokens":300,"first_clear_tickets":6,"first_clear_hero_id":"ryohei_kurogane","first_clear_hero_shards":40,"bonus_relic_pool":rel_mythic_pool})

	# === CHAPTER 17: Citadel of Shattered Time (Azure — Act VI Opens!) ===
	_mk_stage(d, {"id":"ch17_s1","chapter":17,"stage_number":1,"code":"17-1","display_name":"Motionless Ramparts","synopsis":"Enter Act VI: push past time-locked Frostguards across suspended ice arches.","backdrop_path":bg_frost,"bgm_id":"battle_standard","stamina_cost":18,"recommended_power":28800,"enemy_level":39,"difficulty_multiplier":3.42,"turn_limit_3star":24,"prerequisite_stage_id":"ch16_s4","pre_dialogue_id":"dlg_ch17_intro","waves":[["frost_sentinel","astral_behemoth","void_reaper"],["frost_sentinel","solar_zealot","umbral_acolyte"]],"commander_exp":540,"hero_exp":3050,"reward_gold":9200,"first_clear_gems":500,"drop_exp_tomes":25,"drop_relic_dust":80,"drop_skill_scrolls":14,"drop_essence_element":E.AZURE,"drop_essence_count":11,"drop_mythic_fragments":4,"drop_rift_tokens":285,"bonus_relic_pool":rel_mythic_pool})
	_mk_stage(d, {"id":"ch17_s2","chapter":17,"stage_number":2,"code":"17-2","display_name":"Chronometer Nave","synopsis":"Smash temporal pendulums slowing your Vanguard's resonance cadence.","backdrop_path":bg_frost,"bgm_id":"battle_standard","stamina_cost":19,"recommended_power":29300,"enemy_level":39,"difficulty_multiplier":3.48,"turn_limit_3star":24,"prerequisite_stage_id":"ch17_s1","waves":[["frost_sentinel","storm_harpy","astral_behemoth"],["astral_behemoth","astral_behemoth","frost_sentinel"]],"commander_exp":560,"hero_exp":3180,"reward_gold":9550,"first_clear_gems":500,"drop_exp_tomes":26,"drop_relic_dust":84,"drop_skill_scrolls":15,"drop_essence_element":E.AZURE,"drop_essence_count":11,"drop_mythic_fragments":4,"drop_rift_tokens":295,"bonus_relic_pool":rel_mythic_pool})
	_mk_stage(d, {"id":"ch17_s3","chapter":17,"stage_number":3,"code":"17-3","display_name":"Frozen Epoch Hall","synopsis":"Defeat temporal echoes of Borealis & Thalassia guarding the Epoch Dial.","backdrop_path":bg_frost,"bgm_id":"battle_boss","stamina_cost":19,"recommended_power":29800,"enemy_level":39,"difficulty_multiplier":3.54,"turn_limit_3star":25,"prerequisite_stage_id":"ch17_s2","waves":[["frost_sentinel","astral_behemoth","void_reaper"],["boss_borealis","boss_thalassia"]],"commander_exp":585,"hero_exp":3320,"reward_gold":10000,"first_clear_gems":540,"drop_exp_tomes":27,"drop_relic_dust":88,"drop_skill_scrolls":15,"drop_awakening_orbs":4,"drop_essence_element":E.AZURE,"drop_essence_count":12,"drop_mythic_fragments":5,"drop_rift_tokens":308,"bonus_relic_pool":rel_mythic_pool})
	_mk_stage(d, {"id":"ch17_s4","chapter":17,"stage_number":4,"code":"17-4","display_name":"Epoch Dial Summit","synopsis":"BOSS: Shatter Chronovar, Warden of Stolen Hours, for 3 Astral Crowns & +40 Bram Shards!","backdrop_path":bg_frost,"bgm_id":"battle_boss","stamina_cost":20,"recommended_power":30400,"enemy_level":40,"difficulty_multiplier":3.60,"turn_limit_3star":26,"prerequisite_stage_id":"ch17_s3","pre_dialogue_id":"dlg_ch17_boss","post_dialogue_id":"dlg_ch17_outro","waves":[["frost_sentinel","astral_behemoth","solar_zealot"],["boss_chronovar","astral_behemoth"]],"commander_exp":630,"hero_exp":3550,"reward_gold":10800,"first_clear_gems":880,"drop_exp_tomes":29,"drop_relic_dust":94,"drop_skill_scrolls":16,"drop_awakening_orbs":6,"drop_essence_element":E.AZURE,"drop_essence_count":12,"drop_meridian_cores":3,"drop_astral_crowns":3,"drop_mythic_fragments":9,"drop_rift_tokens":330,"first_clear_tickets":6,"first_clear_hero_id":"bram_ironbastion","first_clear_hero_shards":40,"bonus_relic_pool":rel_mythic_pool})

	# === CHAPTER 18: Astral Vault of Mirrors (Umbra) ===
	_mk_stage(d, {"id":"ch18_s1","chapter":18,"stage_number":1,"code":"18-1","display_name":"Hall of Dark Reflections","synopsis":"Infiltrate the Eclipse mirror-labyrinth where the First Shadow was sealed.","backdrop_path":bg_horizon,"bgm_id":"battle_standard","stamina_cost":19,"recommended_power":30800,"enemy_level":40,"difficulty_multiplier":3.66,"turn_limit_3star":24,"prerequisite_stage_id":"ch17_s4","pre_dialogue_id":"dlg_ch18_intro","waves":[["void_reaper","void_reaper","astral_behemoth"],["void_reaper","umbral_acolyte","solar_zealot"]],"commander_exp":600,"hero_exp":3400,"reward_gold":10200,"first_clear_gems":520,"drop_exp_tomes":28,"drop_relic_dust":90,"drop_skill_scrolls":16,"drop_essence_element":E.UMBRA,"drop_essence_count":12,"drop_mythic_fragments":4,"drop_rift_tokens":315,"bonus_relic_pool":rel_mythic_pool})
	_mk_stage(d, {"id":"ch18_s2","chapter":18,"stage_number":2,"code":"18-2","display_name":"Obsidian Prism Gallery","synopsis":"Shatter void lenses amplifying Umbrathos's shadow projections.","backdrop_path":bg_horizon,"bgm_id":"battle_standard","stamina_cost":19,"recommended_power":31200,"enemy_level":40,"difficulty_multiplier":3.72,"turn_limit_3star":25,"prerequisite_stage_id":"ch18_s1","waves":[["void_reaper","astral_behemoth","pyro_drake"],["astral_behemoth","void_reaper","umbral_acolyte"]],"commander_exp":620,"hero_exp":3520,"reward_gold":10600,"first_clear_gems":520,"drop_exp_tomes":29,"drop_relic_dust":94,"drop_skill_scrolls":16,"drop_essence_element":E.UMBRA,"drop_essence_count":12,"drop_mythic_fragments":5,"drop_rift_tokens":325,"bonus_relic_pool":rel_mythic_pool})
	_mk_stage(d, {"id":"ch18_s3","chapter":18,"stage_number":3,"code":"18-3","display_name":"Mirror of the Eclipse","synopsis":"Overcome Nyxaria & Malakor's mirrored phantoms before Umbrathos awakens.","backdrop_path":bg_horizon,"bgm_id":"battle_boss","stamina_cost":20,"recommended_power":31700,"enemy_level":41,"difficulty_multiplier":3.78,"turn_limit_3star":25,"prerequisite_stage_id":"ch18_s2","waves":[["void_reaper","astral_behemoth","umbral_acolyte"],["boss_nyxaria","boss_malakor"]],"commander_exp":645,"hero_exp":3680,"reward_gold":11100,"first_clear_gems":580,"drop_exp_tomes":30,"drop_relic_dust":98,"drop_skill_scrolls":17,"drop_awakening_orbs":5,"drop_essence_element":E.UMBRA,"drop_essence_count":13,"drop_mythic_fragments":5,"drop_rift_tokens":340,"bonus_relic_pool":rel_mythic_pool})
	_mk_stage(d, {"id":"ch18_s4","chapter":18,"stage_number":4,"code":"18-4","display_name":"First Eclipse Hall","synopsis":"BOSS: Vanquish Umbrathos, Phantom of the First Eclipse, for 3 Crowns & +40 Vespera Shards!","backdrop_path":bg_horizon,"bgm_id":"battle_boss","stamina_cost":20,"recommended_power":32200,"enemy_level":41,"difficulty_multiplier":3.84,"turn_limit_3star":26,"prerequisite_stage_id":"ch18_s3","pre_dialogue_id":"dlg_ch18_boss","post_dialogue_id":"dlg_ch18_outro","waves":[["void_reaper","astral_behemoth","solar_zealot"],["boss_umbrathos","void_reaper"]],"commander_exp":690,"hero_exp":3900,"reward_gold":12000,"first_clear_gems":920,"drop_exp_tomes":32,"drop_relic_dust":106,"drop_skill_scrolls":18,"drop_awakening_orbs":7,"drop_essence_element":E.UMBRA,"drop_essence_count":14,"drop_meridian_cores":3,"drop_astral_crowns":3,"drop_mythic_fragments":10,"drop_rift_tokens":360,"first_clear_tickets":7,"first_clear_hero_id":"vespera_nyx","first_clear_hero_shards":40,"bonus_relic_pool":rel_mythic_pool})

	# === CHAPTER 19: Spire of Twelve Constellations (Solar) ===
	_mk_stage(d, {"id":"ch19_s1","chapter":19,"stage_number":1,"code":"19-1","display_name":"Constellation Stairway","synopsis":"Ascend the twelve luminous pillars leading to the Eternal Meridian.","backdrop_path":bg_eternal,"bgm_id":"battle_standard","stamina_cost":19,"recommended_power":32500,"enemy_level":41,"difficulty_multiplier":3.88,"turn_limit_3star":25,"prerequisite_stage_id":"ch18_s4","pre_dialogue_id":"dlg_ch19_intro","waves":[["solar_zealot","astral_behemoth","void_reaper"],["astral_behemoth","astral_behemoth","solar_zealot"]],"commander_exp":660,"hero_exp":3750,"reward_gold":11400,"first_clear_gems":560,"drop_exp_tomes":31,"drop_relic_dust":102,"drop_skill_scrolls":17,"drop_essence_element":E.SOLAR,"drop_essence_count":13,"drop_mythic_fragments":5,"drop_rift_tokens":345,"bonus_relic_pool":rel_mythic_pool})
	_mk_stage(d, {"id":"ch19_s2","chapter":19,"stage_number":2,"code":"19-2","display_name":"Starlight Tribunal","synopsis":"Withstand the synchronized trials of the Celestial Horizon guardians.","backdrop_path":bg_eternal,"bgm_id":"battle_boss","stamina_cost":20,"recommended_power":32800,"enemy_level":41,"difficulty_multiplier":3.92,"turn_limit_3star":25,"prerequisite_stage_id":"ch19_s1","waves":[["boss_solon","solar_zealot"],["boss_vyridian","storm_harpy"]],"commander_exp":685,"hero_exp":3900,"reward_gold":11800,"first_clear_gems":580,"drop_exp_tomes":32,"drop_relic_dust":106,"drop_skill_scrolls":18,"drop_essence_element":E.SOLAR,"drop_essence_count":13,"drop_mythic_fragments":6,"drop_rift_tokens":360,"bonus_relic_pool":rel_mythic_pool})
	_mk_stage(d, {"id":"ch19_s3","chapter":19,"stage_number":3,"code":"19-3","display_name":"Crown of the Twelve","synopsis":"Break the double celestial bastion of Pyraxion & Chronovar.","backdrop_path":bg_eternal,"bgm_id":"battle_boss","stamina_cost":20,"recommended_power":33100,"enemy_level":42,"difficulty_multiplier":3.96,"turn_limit_3star":26,"prerequisite_stage_id":"ch19_s2","waves":[["astral_behemoth","solar_zealot","void_reaper"],["boss_pyraxion","boss_chronovar"]],"commander_exp":710,"hero_exp":4050,"reward_gold":12300,"first_clear_gems":620,"drop_exp_tomes":34,"drop_relic_dust":112,"drop_skill_scrolls":19,"drop_awakening_orbs":5,"drop_essence_element":E.SOLAR,"drop_essence_count":14,"drop_mythic_fragments":6,"drop_rift_tokens":375,"bonus_relic_pool":rel_mythic_pool})
	_mk_stage(d, {"id":"ch19_s4","chapter":19,"stage_number":4,"code":"19-4","display_name":"Constellation Summit","synopsis":"BOSS: Pass the test of Seraphiel, Primordial Herald, for 4 Crowns, 12 Mythic Frags & +45 Seraphina Shards!","backdrop_path":bg_eternal,"bgm_id":"battle_boss","stamina_cost":20,"recommended_power":33400,"enemy_level":42,"difficulty_multiplier":4.02,"turn_limit_3star":26,"prerequisite_stage_id":"ch19_s3","pre_dialogue_id":"dlg_ch19_boss","post_dialogue_id":"dlg_ch19_outro","waves":[["solar_zealot","astral_behemoth","void_reaper"],["boss_seraphiel","astral_behemoth"]],"commander_exp":760,"hero_exp":4300,"reward_gold":13200,"first_clear_gems":1000,"drop_exp_tomes":36,"drop_relic_dust":120,"drop_skill_scrolls":20,"drop_awakening_orbs":8,"drop_essence_element":E.SOLAR,"drop_essence_count":15,"drop_meridian_cores":4,"drop_astral_crowns":4,"drop_mythic_fragments":12,"drop_rift_tokens":400,"first_clear_tickets":8,"first_clear_hero_id":"seraphina_lin","first_clear_hero_shards":45,"bonus_relic_pool":rel_mythic_pool})

	# === CHAPTER 20: THE ETERNAL MERIDIAN — GRAND FINALE (THE END!) ===
	_mk_stage(d, {"id":"ch20_s1","chapter":20,"stage_number":1,"code":"20-1","display_name":"Hall of the First Dawn","synopsis":"FINAL CHAPTER: March through the Primordial Meridian's royal vanguard toward the Origin Throne.","backdrop_path":bg_eternal,"bgm_id":"battle_boss","stamina_cost":20,"recommended_power":33600,"enemy_level":42,"difficulty_multiplier":4.06,"turn_limit_3star":26,"prerequisite_stage_id":"ch19_s4","pre_dialogue_id":"dlg_ch20_intro","waves":[["astral_behemoth","solar_zealot","void_reaper"],["boss_solon","boss_thalassia"]],"commander_exp":740,"hero_exp":4200,"reward_gold":12800,"first_clear_gems":640,"drop_exp_tomes":35,"drop_relic_dust":118,"drop_skill_scrolls":20,"drop_essence_element":E.UMBRA,"drop_essence_count":14,"drop_astral_crowns":2,"drop_mythic_fragments":7,"drop_rift_tokens":390,"bonus_relic_pool":rel_mythic_pool})
	_mk_stage(d, {"id":"ch20_s2","chapter":20,"stage_number":2,"code":"20-2","display_name":"Echoes of the Archons","synopsis":"Conquer the united celestial echoes of Vyridian, Pyraxion, Chronovar & Umbrathos.","backdrop_path":bg_eternal,"bgm_id":"battle_boss","stamina_cost":20,"recommended_power":33800,"enemy_level":42,"difficulty_multiplier":4.10,"turn_limit_3star":26,"prerequisite_stage_id":"ch20_s1","waves":[["boss_vyridian","boss_pyraxion"],["boss_chronovar","boss_umbrathos"]],"commander_exp":780,"hero_exp":4450,"reward_gold":13500,"first_clear_gems":700,"drop_exp_tomes":37,"drop_relic_dust":124,"drop_skill_scrolls":21,"drop_awakening_orbs":6,"drop_essence_element":E.UMBRA,"drop_essence_count":15,"drop_astral_crowns":2,"drop_mythic_fragments":8,"drop_rift_tokens":410,"bonus_relic_pool":rel_mythic_pool})
	_mk_stage(d, {"id":"ch20_s3","chapter":20,"stage_number":3,"code":"20-3","display_name":"Threshold of Eternity","synopsis":"Defeat Seraphiel & Malakor Ascended guarding the final stairs to Aethelon's Origin Throne.","backdrop_path":bg_eternal,"bgm_id":"battle_boss","stamina_cost":20,"recommended_power":34000,"enemy_level":42,"difficulty_multiplier":4.15,"turn_limit_3star":27,"prerequisite_stage_id":"ch20_s2","waves":[["astral_behemoth","void_reaper","solar_zealot"],["boss_seraphiel","boss_malakor_ascended"]],"commander_exp":820,"hero_exp":4700,"reward_gold":14200,"first_clear_gems":800,"drop_exp_tomes":40,"drop_relic_dust":132,"drop_skill_scrolls":22,"drop_awakening_orbs":7,"drop_essence_element":E.UMBRA,"drop_essence_count":16,"drop_meridian_cores":2,"drop_astral_crowns":3,"drop_mythic_fragments":10,"drop_rift_tokens":440,"bonus_relic_pool":rel_mythic_pool})
	_mk_stage(d, {"id":"ch20_s4","chapter":20,"stage_number":4,"code":"20-4","display_name":"Origin Throne of Aethelon","synopsis":"THE TRUE FINAL BOSS: Vanquish Aethelon, Architect of the Eternal Meridian, to complete PROJECT: LEGENDS AWAKENED!","backdrop_path":bg_eternal,"bgm_id":"battle_boss","stamina_cost":22,"recommended_power":34500,"enemy_level":42,"difficulty_multiplier":4.25,"turn_limit_3star":28,"prerequisite_stage_id":"ch20_s3","pre_dialogue_id":"dlg_ch20_boss","post_dialogue_id":"dlg_ch20_true_ending","waves":[["astral_behemoth","solar_zealot","void_reaper"],["boss_aethelon","boss_seraphiel"]],"commander_exp":1000,"hero_exp":6000,"reward_gold":15000,"first_clear_gems":2000,"drop_exp_tomes":50,"drop_relic_dust":160,"drop_skill_scrolls":28,"drop_awakening_orbs":10,"drop_essence_element":E.SOLAR,"drop_essence_count":20,"drop_meridian_cores":5,"drop_astral_crowns":5,"drop_mythic_fragments":20,"drop_rift_tokens":600,"first_clear_tickets":15,"first_clear_hero_id":"kaelen_voss","first_clear_hero_shards":60,"guaranteed_first_relic_id":"relic_mythic_crown_heart","bonus_relic_pool":rel_mythic_pool,"bonus_relic_chance":1.0})


func _build_trials_and_challenges() -> void:
	var d := "res://data/trials"
	var bg_sky := "res://assets/art/backgrounds/bg_sky_citadel.png"
	var bg_vault := "res://assets/art/backgrounds/bg_sunken_vault.png"
	var bg_forge := "res://assets/art/backgrounds/bg_ashen_forge.png"
	var bg_canopy := "res://assets/art/backgrounds/bg_verdant_canopy.png"
	var bg_frost := "res://assets/art/backgrounds/bg_frost_bastion.png"
	var bg_rift := "res://assets/art/backgrounds/bg_umbral_rift.png"
	var rel_end := PackedStringArray(["relic_helios_relic","relic_aegis_radiant","relic_eclipse_prism"])

	# === 6 Repeatable Resource & Awakening Material Trials ===
	_mk_stage(d, {"id":"trial_gold_vault","is_trial":true,"is_challenge":false,"chapter":0,"stage_number":1,"code":"T-1","display_name":"Meridian Gold Vault","synopsis":"Resource Trial: Defeat gilded automatons for a massive haul of Gold.","backdrop_path":bg_sky,"bgm_id":"battle_standard","stamina_cost":10,"recommended_power":2000,"enemy_level":2,"difficulty_multiplier":0.95,"turn_limit_3star":14,"waves":[["cinder_automaton","hollow_wisp"],["cinder_automaton","cinder_automaton"]],"commander_exp":30,"hero_exp":100,"reward_gold":2800,"first_clear_gems":100,"drop_exp_tomes":1,"drop_relic_dust":2,"drop_skill_scrolls":0,"drop_rift_tokens":20})
	_mk_stage(d, {"id":"trial_exp_spire","is_trial":true,"is_challenge":false,"chapter":0,"stage_number":2,"code":"T-2","display_name":"Astral EXP Spire","synopsis":"Resource Trial: Harvest dense stacks of EXP Tomes to level up your Vanguards.","backdrop_path":bg_canopy,"bgm_id":"battle_standard","stamina_cost":10,"recommended_power":2600,"enemy_level":4,"difficulty_multiplier":1.05,"turn_limit_3star":14,"waves":[["bramble_shade","rift_stalker"],["bramble_shade","umbral_acolyte"]],"commander_exp":35,"hero_exp":240,"reward_gold":650,"first_clear_gems":100,"drop_exp_tomes":9,"drop_relic_dust":2,"drop_skill_scrolls":1,"drop_rift_tokens":25})
	_mk_stage(d, {"id":"trial_relic_forge","is_trial":true,"is_challenge":false,"chapter":0,"stage_number":3,"code":"T-3","display_name":"Sunken Relic Forge","synopsis":"Resource Trial: Farm Relic Dust and Epic/Legendary Astral Relics.","backdrop_path":bg_vault,"bgm_id":"battle_standard","stamina_cost":12,"recommended_power":3800,"enemy_level":7,"difficulty_multiplier":1.18,"turn_limit_3star":16,"waves":[["tidebound_golem","cinder_automaton"],["obsidian_knight","tidebound_golem"]],"commander_exp":45,"hero_exp":220,"reward_gold":950,"first_clear_gems":120,"drop_exp_tomes":2,"drop_relic_dust":20,"drop_skill_scrolls":2,"drop_rift_tokens":35,"bonus_relic_pool":PackedStringArray(["relic_cinder_katana","relic_sunken_vestment","relic_gale_compass","relic_helios_relic"]),"bonus_relic_chance":0.85})
	_mk_stage(d, {"id":"trial_awakening_sanctum","is_trial":true,"is_challenge":false,"chapter":0,"stage_number":4,"code":"T-4","display_name":"Solar & Pyro Awakening Crucible","synopsis":"Awakening Trial: Farm Awakening Orbs, Skill Scrolls, and Solar Awakening Essence.","backdrop_path":bg_forge,"bgm_id":"battle_boss","stamina_cost":13,"recommended_power":5200,"enemy_level":10,"difficulty_multiplier":1.28,"turn_limit_3star":18,"waves":[["solar_zealot","pyro_drake"],["boss_valkor","pyro_drake"]],"commander_exp":65,"hero_exp":340,"reward_gold":1250,"first_clear_gems":160,"drop_exp_tomes":3,"drop_relic_dust":10,"drop_skill_scrolls":6,"drop_awakening_orbs":3,"drop_essence_element":E.SOLAR,"drop_essence_count":5,"drop_rift_tokens":50})
	_mk_stage(d, {"id":"trial_azure_verdant_sanctum","is_trial":true,"is_challenge":false,"chapter":0,"stage_number":5,"code":"T-5","display_name":"Azure & Verdant Sanctum","synopsis":"Awakening Trial: Farm Awakening Orbs and Azure/Verdant Awakening Essences.","backdrop_path":bg_frost,"bgm_id":"battle_boss","stamina_cost":13,"recommended_power":6400,"enemy_level":13,"difficulty_multiplier":1.36,"turn_limit_3star":19,"waves":[["frost_sentinel","storm_harpy"],["boss_sylvara","frost_sentinel"]],"commander_exp":75,"hero_exp":400,"reward_gold":1450,"first_clear_gems":180,"drop_exp_tomes":4,"drop_relic_dust":12,"drop_skill_scrolls":6,"drop_awakening_orbs":3,"drop_essence_element":E.AZURE,"drop_essence_count":5,"drop_rift_tokens":58})
	_mk_stage(d, {"id":"trial_umbral_vault","is_trial":true,"is_challenge":false,"chapter":0,"stage_number":6,"code":"T-6","display_name":"Umbral Eclipse Vault","synopsis":"Awakening Trial: Farm Umbra Awakening Essence, Skill Scrolls & Meridian Cores.","backdrop_path":bg_rift,"bgm_id":"battle_boss","stamina_cost":14,"recommended_power":8000,"enemy_level":17,"difficulty_multiplier":1.48,"turn_limit_3star":20,"waves":[["void_reaper","umbral_acolyte"],["boss_nyxaria","umbral_acolyte"]],"commander_exp":90,"hero_exp":480,"reward_gold":1750,"first_clear_gems":220,"drop_exp_tomes":5,"drop_relic_dust":16,"drop_skill_scrolls":8,"drop_awakening_orbs":4,"drop_essence_element":E.UMBRA,"drop_essence_count":6,"drop_meridian_cores":1,"drop_rift_tokens":70})

	# === 4 Repeatable Endgame Boss Rush Challenges (Daily 2x Bonus Runs + Personal Turn Records!) ===
	_mk_stage(d, {"id":"challenge_01_spire_rematch","is_trial":true,"is_challenge":true,"daily_bonus_runs":2,"chapter":0,"stage_number":7,"code":"C-1","display_name":"Spire & Forge Boss Rush","synopsis":"Repeatable Challenge (2x Daily Bonus): Back-to-back showdown against Valkor & Ignivar for Pyro Essence & Orbs.","backdrop_path":bg_forge,"bgm_id":"battle_boss","stamina_cost":14,"recommended_power":7200,"enemy_level":14,"difficulty_multiplier":1.42,"turn_limit_3star":20,"waves":[["boss_valkor","cinder_automaton"],["boss_ignivar","pyro_drake"]],"commander_exp":110,"hero_exp":560,"reward_gold":2400,"first_clear_gems":260,"drop_exp_tomes":6,"drop_relic_dust":20,"drop_skill_scrolls":5,"drop_awakening_orbs":4,"drop_essence_element":E.PYRO,"drop_essence_count":6,"drop_rift_tokens":90,"bonus_relic_pool":rel_end,"bonus_relic_chance":0.65})
	_mk_stage(d, {"id":"challenge_02_canopy_abyss","is_trial":true,"is_challenge":true,"daily_bonus_runs":2,"chapter":0,"stage_number":8,"code":"C-2","display_name":"Canopy & Glacier Convergence","synopsis":"Repeatable Challenge (2x Daily Bonus): Defeat Sylvara, Borealis & Nereia for Verdant Essence & Meridian Cores.","backdrop_path":bg_canopy,"bgm_id":"battle_boss","stamina_cost":15,"recommended_power":10500,"enemy_level":20,"difficulty_multiplier":1.65,"turn_limit_3star":22,"waves":[["boss_sylvara","storm_harpy"],["boss_borealis","boss_nereia"]],"commander_exp":145,"hero_exp":740,"reward_gold":3200,"first_clear_gems":300,"drop_exp_tomes":8,"drop_relic_dust":26,"drop_skill_scrolls":7,"drop_awakening_orbs":4,"drop_essence_element":E.VERDANT,"drop_essence_count":7,"drop_meridian_cores":1,"drop_rift_tokens":115,"bonus_relic_pool":rel_end,"bonus_relic_chance":0.85})
	_mk_stage(d, {"id":"challenge_03_eclipse_gauntlet","is_trial":true,"is_challenge":true,"daily_bonus_runs":2,"chapter":0,"stage_number":9,"code":"C-3","display_name":"Eclipse Citadel Gauntlet","synopsis":"Repeatable Challenge (2x Daily Bonus): Conquer Aurelion, Nyxaria & Kagutsuchi-Zero for Legendary Relics!","backdrop_path":bg_rift,"bgm_id":"battle_boss","stamina_cost":16,"recommended_power":14500,"enemy_level":25,"difficulty_multiplier":1.95,"turn_limit_3star":24,"waves":[["boss_aurelion","solar_zealot"],["boss_nyxaria","boss_kagutsuchi"]],"commander_exp":190,"hero_exp":980,"reward_gold":4200,"first_clear_gems":360,"drop_exp_tomes":10,"drop_relic_dust":34,"drop_skill_scrolls":8,"drop_awakening_orbs":5,"drop_essence_element":E.SOLAR,"drop_essence_count":8,"drop_meridian_cores":2,"drop_rift_tokens":145,"bonus_relic_pool":rel_end,"bonus_relic_chance":1.0})
	_mk_stage(d, {"id":"trial_rift_apex","is_trial":true,"is_challenge":true,"daily_bonus_runs":2,"chapter":0,"stage_number":10,"code":"C-4","display_name":"Sovereign Apex Infinity","synopsis":"Ultimate Repeatable Challenge: Face Leviathor & Sovereign Malakor for Guaranteed Legendary Relics, Meridian Cores & 180 Rift Tokens!","backdrop_path":bg_rift,"bgm_id":"battle_boss","stamina_cost":18,"recommended_power":18500,"enemy_level":29,"difficulty_multiplier":2.25,"turn_limit_3star":26,"waves":[["boss_leviathor","astral_behemoth"],["boss_malakor","boss_nyxaria"]],"commander_exp":260,"hero_exp":1350,"reward_gold":5600,"first_clear_gems":500,"drop_exp_tomes":14,"drop_relic_dust":44,"drop_skill_scrolls":10,"drop_awakening_orbs":6,"drop_essence_element":E.UMBRA,"drop_essence_count":10,"drop_meridian_cores":2,"drop_rift_tokens":180,"bonus_relic_pool":rel_end,"bonus_relic_chance":1.0})


func _build_tower_floors() -> void:
	var d := "res://data/tower"
	var bgs := [
		"res://assets/art/backgrounds/bg_sky_citadel.png",
		"res://assets/art/backgrounds/bg_sunken_vault.png",
		"res://assets/art/backgrounds/bg_ashen_forge.png",
		"res://assets/art/backgrounds/bg_verdant_canopy.png",
		"res://assets/art/backgrounds/bg_frost_bastion.png",
		"res://assets/art/backgrounds/bg_umbral_rift.png",
	]
	var mutators := ["solar_surge", "rift_corruption", "fast_cd", "shielded_foes", "chain_overload"]
	var ess_cycle := [E.SOLAR, E.AZURE, E.PYRO, E.VERDANT, E.UMBRA]
	var mob_waves := [
		[["cinder_automaton", "rift_stalker"], ["obsidian_knight", "umbral_acolyte"]],
		[["tidebound_golem", "frost_sentinel"], ["bramble_shade", "storm_harpy", "umbral_acolyte"]],
		[["pyro_drake", "solar_zealot"], ["astral_behemoth", "void_reaper"]],
		[["frost_sentinel", "void_reaper", "storm_harpy"], ["astral_behemoth", "solar_zealot"]],
		[["void_reaper", "pyro_drake", "umbral_acolyte"], ["astral_behemoth", "astral_behemoth"]],
	]
	var apex_bosses := {
		5: {"name": "Apex Bastion: Valkor & Ignivar", "waves": [["solar_zealot", "pyro_drake"], ["boss_valkor", "boss_ignivar"]]},
		10: {"name": "Apex Spire: Sylvara & Borealis", "waves": [["storm_harpy", "frost_sentinel"], ["boss_sylvara", "boss_borealis"]]},
		15: {"name": "Apex Sky-Dock: Zephyrus & Aurelion", "waves": [["astral_behemoth", "solar_zealot"], ["boss_zephyrus", "boss_aurelion"]]},
		20: {"name": "Apex Abyss: Nyxaria & Leviathor", "waves": [["void_reaper", "frost_sentinel"], ["boss_nyxaria", "boss_leviathor"]]},
		25: {"name": "Apex Crucible: Kagutsuchi & Malakor", "waves": [["astral_behemoth", "void_reaper"], ["boss_kagutsuchi", "boss_malakor"]]},
		30: {"name": "Shattered Meridian Apex: Malakor Ascended", "waves": [["boss_aurelion", "boss_nyxaria"], ["boss_malakor_ascended", "astral_behemoth"]]},
	}

	for f in range(1, 31):
		var is_apex := (f % 5 == 0)
		var mut := str(mutators[(f - 1) % mutators.size()])
		var bg := str(bgs[mini(bgs.size() - 1, int((f - 1) / 5))])
		var e_lvl := 10 + f
		var diff := 1.22 + float(f - 1) * 0.062
		var rec_cp := 4800 + (f - 1) * 820
		var title := "Astral Spire Tier %d" % f
		var waves: Array = mob_waves[(f - 1) % mob_waves.size()]
		if is_apex and apex_bosses.has(f):
			title = str(apex_bosses[f]["name"])
			waves = apex_bosses[f]["waves"]

		var fid := "tower_f%02d" % f
		var prereq := "" if f == 1 else "tower_f%02d" % (f - 1)
		_mk_stage(d, {
			"id": fid,
			"is_tower": true,
			"tower_floor": f,
			"chapter": 0,
			"stage_number": f,
			"code": "F%02d" % f,
			"display_name": title,
			"synopsis": "Astral Tower Floor %d (%s Mutator) — Ascend for Astral Crowns & Mythic Relic Fragments!" % [f, str(EndgameSystem.get_mutator_info(mut).get("name", mut))],
			"backdrop_path": bg,
			"bgm_id": "battle_boss" if is_apex else "battle_standard",
			"stamina_cost": 12 if is_apex else 10,
			"recommended_power": rec_cp,
			"enemy_level": e_lvl,
			"difficulty_multiplier": diff,
			"turn_limit_3star": 22 if is_apex else 18,
			"prerequisite_stage_id": prereq,
			"mutator_id": mut,
			"waves": waves,
			"commander_exp": 80 + f * 10,
			"hero_exp": 420 + f * 55,
			"reward_gold": 1800 + f * 220,
			"first_clear_gems": (240 + f * 10) if is_apex else (80 + int(f * 3)),
			"drop_exp_tomes": 4 + int(f / 5),
			"drop_relic_dust": 12 + f,
			"drop_skill_scrolls": 3 + int(f / 6),
			"drop_awakening_orbs": 2 if is_apex else 1,
			"drop_essence_element": int(ess_cycle[(f - 1) % ess_cycle.size()]),
			"drop_essence_count": 4 + int(f / 6),
			"drop_meridian_cores": (2 if f == 30 else 1) if is_apex else 0,
			"drop_astral_crowns": (4 if f == 30 else 2) if is_apex else 1,
			"drop_mythic_fragments": (10 if f == 30 else 5) if is_apex else (2 + int(f / 10)),
			"drop_rift_tokens": 60 + f * 5,
		})


func _build_raids() -> void:
	var d := "res://data/raids"
	var bg_forge := "res://assets/art/backgrounds/bg_ashen_forge.png"
	var bg_vault := "res://assets/art/backgrounds/bg_sunken_vault.png"
	var bg_rift := "res://assets/art/backgrounds/bg_umbral_rift.png"

	_mk_stage(d, {
		"id": "raid_01_solar",
		"is_raid": true,
		"raid_turn_limit": 10,
		"chapter": 0,
		"stage_number": 1,
		"code": "RAID-I",
		"display_name": "Sunforge Archon Raid: Aurelion",
		"synopsis": "10-Turn Score-Attack Raid: Unleash Solar Flare cascades against an amplified Aurelion to climb C → SSS damage tiers!",
		"backdrop_path": bg_forge,
		"bgm_id": "battle_boss",
		"stamina_cost": 14,
		"recommended_power": 12000,
		"enemy_level": 28,
		"difficulty_multiplier": 12.5,
		"mutator_id": "solar_surge",
		"waves": [["boss_aurelion"]],
		"commander_exp": 160,
		"hero_exp": 850,
		"reward_gold": 3200,
		"drop_relic_dust": 25,
		"drop_essence_element": E.SOLAR,
		"drop_essence_count": 6,
		"drop_astral_crowns": 1,
		"drop_mythic_fragments": 4,
		"drop_rift_tokens": 90,
	})
	_mk_stage(d, {
		"id": "raid_02_azure",
		"is_raid": true,
		"raid_turn_limit": 10,
		"chapter": 0,
		"stage_number": 2,
		"code": "RAID-II",
		"display_name": "Maelstrom Sovereign Raid: Leviathor",
		"synopsis": "10-Turn Score-Attack Raid: Chrono Surge accelerates Awakening Energy (+15%) for nonstop Ultimates against Leviathor!",
		"backdrop_path": bg_vault,
		"bgm_id": "battle_boss",
		"stamina_cost": 14,
		"recommended_power": 14500,
		"enemy_level": 30,
		"difficulty_multiplier": 13.5,
		"mutator_id": "fast_cd",
		"waves": [["boss_leviathor"]],
		"commander_exp": 180,
		"hero_exp": 950,
		"reward_gold": 3600,
		"drop_relic_dust": 28,
		"drop_essence_element": E.AZURE,
		"drop_essence_count": 6,
		"drop_astral_crowns": 1,
		"drop_mythic_fragments": 5,
		"drop_rift_tokens": 105,
	})
	_mk_stage(d, {
		"id": "raid_03_pyro",
		"is_raid": true,
		"raid_turn_limit": 10,
		"chapter": 0,
		"stage_number": 3,
		"code": "RAID-III",
		"display_name": "Ashen Overlord Raid: Kagutsuchi-Zero",
		"synopsis": "10-Turn Score-Attack Raid: Meridian Convergence doubles Cascade Chain bonuses against Kagutsuchi-Zero!",
		"backdrop_path": bg_forge,
		"bgm_id": "battle_boss",
		"stamina_cost": 15,
		"recommended_power": 16500,
		"enemy_level": 32,
		"difficulty_multiplier": 14.5,
		"mutator_id": "chain_overload",
		"waves": [["boss_kagutsuchi"]],
		"commander_exp": 200,
		"hero_exp": 1100,
		"reward_gold": 4000,
		"drop_relic_dust": 32,
		"drop_essence_element": E.PYRO,
		"drop_essence_count": 7,
		"drop_astral_crowns": 2,
		"drop_mythic_fragments": 5,
		"drop_rift_tokens": 120,
	})
	_mk_stage(d, {
		"id": "raid_04_eclipse",
		"is_raid": true,
		"raid_turn_limit": 10,
		"chapter": 0,
		"stage_number": 4,
		"code": "RAID-IV",
		"display_name": "Shattered Meridian Raid: Malakor Ascended",
		"synopsis": "Ultimate 10-Turn Score-Attack Raid: Purify Abyssal Pressure hazards and shatter Ascended Malakor for maximum Mythic spoils!",
		"backdrop_path": bg_rift,
		"bgm_id": "battle_boss",
		"stamina_cost": 16,
		"recommended_power": 19500,
		"enemy_level": 35,
		"difficulty_multiplier": 16.0,
		"mutator_id": "rift_corruption",
		"waves": [["boss_malakor_ascended"]],
		"commander_exp": 240,
		"hero_exp": 1300,
		"reward_gold": 4800,
		"drop_relic_dust": 40,
		"drop_essence_element": E.UMBRA,
		"drop_essence_count": 8,
		"drop_astral_crowns": 2,
		"drop_mythic_fragments": 6,
		"drop_rift_tokens": 140,
	})


func _mk_shop(cfg: Dictionary) -> void:
	var s := ShopItemData.new()
	for k in cfg.keys():
		s.set(k, cfg[k])
	_save_res("res://data/shop/%s.tres" % s.id, s)


func _build_shop() -> void:
	_mk_shop({"id":"shop_01_tomes","display_name":"EXP Tome Bundle (x5)","description":"Five Astral Chronicles granting +800 total Hero EXP.","icon_path":"res://assets/art/icons/currencies/cur_tome.png","currency":"gold","price":800,"stock_limit":10,"grant_type":"item","grant_id":"exp_tome","grant_amount":5})
	_mk_shop({"id":"shop_02_dust","display_name":"Relic Dust Crate (x15)","description":"Refined crystal dust for enhancing Astral Relics.","icon_path":"res://assets/art/icons/currencies/cur_dust.png","currency":"gold","price":950,"stock_limit":10,"grant_type":"item","grant_id":"relic_dust","grant_amount":15})
	_mk_shop({"id":"shop_03_scrolls","display_name":"Skill Scroll Folio (x4)","description":"Combat treatises used to upgrade Vanguard Skill levels.","icon_path":"res://assets/art/icons/currencies/cur_scroll.png","currency":"gold","price":1200,"stock_limit":8,"grant_type":"item","grant_id":"skill_scroll","grant_amount":4})
	_mk_shop({"id":"shop_04_stamina","display_name":"Aether Tonic (+40 Stamina)","description":"Immediately restores +40 Stamina to keep campaigning.","icon_path":"res://assets/art/icons/currencies/cur_stamina.png","currency":"gold","price":600,"stock_limit":5,"grant_type":"stamina","grant_id":"stamina","grant_amount":40})
	_mk_shop({"id":"shop_05_orbs","display_name":"Awakening Orbs (x2)","description":"Condensed astral spheres required to ascend Vanguards.","icon_path":"res://assets/art/icons/currencies/cur_orb.png","currency":"rift_tokens","price":60,"stock_limit":8,"grant_type":"item","grant_id":"awakening_orb","grant_amount":2})
	_mk_shop({"id":"shop_06_relic_epic","display_name":"Cloudsea Astrolabe (Epic)","description":"High-speed Epic Charm granting +10 SPD and +6% Crit Rate.","icon_path":"res://assets/art/icons/relics/relic_charm_epic.png","currency":"rift_tokens","price":120,"stock_limit":2,"grant_type":"relic","grant_id":"relic_gale_compass","grant_amount":1})
	_mk_shop({"id":"shop_07_relic_leg","display_name":"Helios Sovereign Brand (Leg.)","description":"Legendary Solar Weapon granting +96 ATK and +18% Crit DMG.","icon_path":"res://assets/art/icons/relics/relic_weapon_legendary.png","currency":"rift_tokens","price":260,"stock_limit":1,"grant_type":"relic","grant_id":"relic_helios_relic","grant_amount":1})
	_mk_shop({"id":"shop_08_kaelen_shards","display_name":"Kaelen Astral Shards (x25)","description":"Deterministic exchange: Shards used to Awaken Kaelen Voss.","icon_path":"res://assets/art/portraits/hero_kaelen_voss.png","currency":"rift_tokens","price":100,"stock_limit":4,"grant_type":"hero_shards","grant_id":"kaelen_voss","grant_amount":25})
	_mk_shop({"id":"shop_09_echo_tickets","display_name":"Resonance Ticket (x2)","description":"Redeem duplicate Starlight Echoes for 2 guaranteed Resonance Tickets.","icon_path":"res://assets/art/icons/currencies/cur_ticket.png","currency":"echoes","price":10,"stock_limit":15,"grant_type":"item","grant_id":"summon_ticket","grant_amount":2})
	_mk_shop({"id":"shop_10_echo_vespera","display_name":"Vespera Astral Shards (x40)","description":"Deterministic Starlight Echo exchange: Unlock or Awaken Vespera Nyx directly!","icon_path":"res://assets/art/portraits/hero_vespera_nyx.png","currency":"echoes","price":35,"stock_limit":3,"grant_type":"hero_shards","grant_id":"vespera_nyx","grant_amount":40})
	_mk_shop({"id":"shop_11_solar_essence","display_name":"Solar Awakening Essence (x6)","description":"Elemental Ascension catalyst for Solar Vanguards.","icon_path":"res://assets/art/icons/currencies/cur_essence_solar.png","currency":"rift_tokens","price":45,"stock_limit":10,"grant_type":"item","grant_id":"essence_solar","grant_amount":6})
	_mk_shop({"id":"shop_12_azure_essence","display_name":"Azure Awakening Essence (x6)","description":"Elemental Ascension catalyst for Azure Vanguards.","icon_path":"res://assets/art/icons/currencies/cur_essence_azure.png","currency":"rift_tokens","price":45,"stock_limit":10,"grant_type":"item","grant_id":"essence_azure","grant_amount":6})
	_mk_shop({"id":"shop_13_pyro_essence","display_name":"Pyro Awakening Essence (x6)","description":"Elemental Ascension catalyst for Pyro Vanguards.","icon_path":"res://assets/art/icons/currencies/cur_essence_pyro.png","currency":"rift_tokens","price":45,"stock_limit":10,"grant_type":"item","grant_id":"essence_pyro","grant_amount":6})
	_mk_shop({"id":"shop_14_meridian_core","display_name":"Meridian Ascension Core (x1)","description":"Rare 6★ Legend Ascension Catalyst earned from Rift Tokens.","icon_path":"res://assets/art/icons/currencies/cur_meridian_core.png","currency":"rift_tokens","price":140,"stock_limit":6,"grant_type":"item","grant_id":"meridian_core","grant_amount":1})


func _mk_quest(cfg: Dictionary) -> void:
	var q := QuestData.new()
	for k in cfg.keys():
		q.set(k, cfg[k])
	_save_res("res://data/quests/%s.tres" % q.id, q)


func _build_quests_and_achievements() -> void:
	# === 8 DAILY MISSIONS (Reset daily, grant Daily Activity Points toward 25/50/75/100 Chests!) ===
	_mk_quest({"id":"q_daily_01_stage","category":"daily","title":"First Sortie","description":"Clear any 1 Story Campaign mission.","trigger_type":QT.CLEAR_STAGE,"target_count":1,"daily_points":20,"reward_gems":80,"reward_gold":600,"reward_exp_tomes":2,"reward_stamina":15})
	_mk_quest({"id":"q_daily_02_trial","category":"daily","title":"Meridian Drills","description":"Complete 1 Resource or Awakening Trial.","trigger_type":QT.CLEAR_TRIAL,"target_count":1,"daily_points":20,"reward_gems":80,"reward_gold":800,"reward_relic_dust":8})
	_mk_quest({"id":"q_daily_03_level","category":"daily","title":"Vanguard Training","description":"Level up any Vanguard 2 times.","trigger_type":QT.LEVEL_UP_HERO,"target_count":2,"daily_points":15,"reward_gems":60,"reward_gold":500,"reward_exp_tomes":3})
	_mk_quest({"id":"q_daily_04_relic","category":"daily","title":"Relic Tempering","description":"Enhance any Astral Relic 1 time.","trigger_type":QT.ENHANCE_RELIC,"target_count":1,"daily_points":15,"reward_gems":60,"reward_gold":500,"reward_relic_dust":6})
	_mk_quest({"id":"q_daily_05_shop","category":"daily","title":"Supply Requisition","description":"Purchase 1 item from the Quartermaster Shop.","trigger_type":QT.SHOP_PURCHASE,"target_count":1,"daily_points":15,"reward_gems":50,"reward_gold":400})
	_mk_quest({"id":"q_daily_06_enemies","category":"daily","title":"Rift Patrol","description":"Defeat 6 enemies in any battle mode.","trigger_type":QT.DEFEAT_ENEMY,"target_count":6,"daily_points":15,"reward_gems":60,"reward_gold":700,"reward_essence_element":E.SOLAR,"reward_essence_count":2})
	_mk_quest({"id":"q_daily_07_challenge","category":"daily","title":"Boss Rush Vanguard","description":"Complete 1 Repeatable Boss Challenge.","trigger_type":QT.CLEAR_CHALLENGE,"target_count":1,"daily_points":25,"reward_gems":100,"reward_gold":1200,"reward_awakening_orbs":1})
	_mk_quest({"id":"q_daily_08_skill","category":"daily","title":"Tactical Mastery","description":"Upgrade any Vanguard Skill 1 time.","trigger_type":QT.UPGRADE_SKILL,"target_count":1,"daily_points":15,"reward_gems":60,"reward_gold":600,"reward_exp_tomes":2})

	# === 12 STORY & PROGRESSION MILESTONES ===
	_mk_quest({"id":"q_mile_01_summon","category":"milestone","title":"Call of the Meridian","description":"Perform 10 Astral Resonance Recruitments.","trigger_type":QT.SUMMON_HERO,"target_count":10,"reward_gems":320,"reward_gold":1500,"reward_awakening_orbs":2})
	_mk_quest({"id":"q_mile_02_enemies","category":"milestone","title":"Rift Purger","description":"Defeat 12 Hollowborn or corrupted foes in battle.","trigger_type":QT.DEFEAT_ENEMY,"target_count":12,"reward_gems":200,"reward_gold":1200,"reward_exp_tomes":5})
	_mk_quest({"id":"q_mile_03_stages","category":"milestone","title":"Dawnbreaker Campaign","description":"Clear 4 Story Campaign stages.","trigger_type":QT.CLEAR_STAGE,"target_count":4,"reward_gems":320,"reward_gold":2000,"reward_awakening_orbs":2})
	_mk_quest({"id":"q_mile_04_awaken","category":"milestone","title":"Awakened Legend","description":"Awaken any Vanguard to a higher star rank.","trigger_type":QT.AWAKEN_HERO,"target_count":1,"reward_gems":240,"reward_gold":1600,"reward_relic_dust":15})
	_mk_quest({"id":"q_mile_05_forge","category":"milestone","title":"Master Artificer","description":"Enhance Astral Relics 5 times.","trigger_type":QT.ENHANCE_RELIC,"target_count":5,"reward_gems":200,"reward_gold":1500,"reward_relic_dust":20})
	_mk_quest({"id":"q_mile_06_act1","category":"milestone","title":"Act I Conqueror","description":"Defeat 3 Chapter Bosses (Chapters I–III).","trigger_type":QT.CLEAR_CHAPTER_BOSS,"target_count":3,"reward_gems":360,"reward_gold":2500,"reward_tickets":2,"reward_essence_element":E.PYRO,"reward_essence_count":5})
	_mk_quest({"id":"q_mile_07_act2","category":"milestone","title":"Act II Conqueror","description":"Defeat 6 Chapter Bosses (Chapters I–VI).","trigger_type":QT.CLEAR_CHAPTER_BOSS,"target_count":6,"reward_gems":480,"reward_gold":4000,"reward_tickets":3,"reward_awakening_orbs":3,"reward_essence_element":E.VERDANT,"reward_essence_count":6})
	_mk_quest({"id":"q_mile_08_act3","category":"milestone","title":"Act III Conqueror","description":"Defeat 9 Chapter Bosses (Chapters I–IX).","trigger_type":QT.CLEAR_CHAPTER_BOSS,"target_count":9,"reward_gems":640,"reward_gold":6000,"reward_tickets":5,"reward_awakening_orbs":4,"reward_meridian_cores":1})
	_mk_quest({"id":"q_mile_09_finale","category":"milestone","title":"Savior of Aethelgard","description":"Conquer all 12 Chapter Bosses and finish the Story Campaign!","trigger_type":QT.CLEAR_CHAPTER_BOSS,"target_count":12,"reward_gems":1200,"reward_gold":12000,"reward_tickets":10,"reward_awakening_orbs":6,"reward_meridian_cores":3})
	_mk_quest({"id":"q_mile_10_stars36","category":"milestone","title":"Starlight Pathfinder","description":"Earn 36 total Story Campaign Stars.","trigger_type":QT.EARN_CAMPAIGN_STARS,"target_count":36,"reward_gems":320,"reward_gold":2500,"reward_exp_tomes":8})
	_mk_quest({"id":"q_mile_11_stars96","category":"milestone","title":"Meridian Tactician","description":"Earn 96 total Story Campaign Stars.","trigger_type":QT.EARN_CAMPAIGN_STARS,"target_count":96,"reward_gems":640,"reward_gold":5500,"reward_awakening_orbs":4,"reward_meridian_cores":1})
	_mk_quest({"id":"q_mile_12_stars144","category":"milestone","title":"Perfect Legend (144★)","description":"Earn 144 Stars across the Story Campaign.","trigger_type":QT.EARN_CAMPAIGN_STARS,"target_count":144,"reward_gems":1600,"reward_gold":15000,"reward_tickets":10,"reward_meridian_cores":4})
	_mk_quest({"id":"q_mile_13_act5","category":"milestone","title":"Act V Celestial Conqueror","description":"Defeat 16 Chapter Bosses (Chapters I–XVI).","trigger_type":QT.CLEAR_CHAPTER_BOSS,"target_count":16,"reward_gems":1200,"reward_gold":12000,"reward_tickets":8,"reward_meridian_cores":3})
	_mk_quest({"id":"q_mile_14_act6_end","category":"milestone","title":"Legends Eternal (The True End)","description":"Conquer all 20 Chapters and defeat Aethelon at the Origin Throne!","trigger_type":QT.CLEAR_CHAPTER_BOSS,"target_count":20,"reward_gems":2400,"reward_gold":25000,"reward_tickets":15,"reward_meridian_cores":5})
	_mk_quest({"id":"q_mile_15_stars240","category":"milestone","title":"Eternal Sovereign (240★)","description":"Earn all 240 Stars across all 20 Story Chapters!","trigger_type":QT.EARN_CAMPAIGN_STARS,"target_count":240,"reward_gems":3000,"reward_gold":30000,"reward_tickets":20,"reward_meridian_cores":6})

	# === 16 PERMANENT COMMANDER ACHIEVEMENTS (Bronze / Silver / Gold / Legend Badges) ===
	_mk_quest({"id":"ach_01_first_boss","category":"achievement","achievement_tier":"bronze","achievement_points":15,"title":"Spire Breaker","description":"Defeat your first Story Chapter Boss.","trigger_type":QT.CLEAR_CHAPTER_BOSS,"target_count":1,"reward_gems":160,"reward_gold":1000,"reward_awakening_orbs":1})
	_mk_quest({"id":"ach_02_six_bosses","category":"achievement","achievement_tier":"silver","achievement_points":30,"title":"Sky-Continent Liberator","description":"Vanquish 6 Chapter Bosses across Acts I & II.","trigger_type":QT.CLEAR_CHAPTER_BOSS,"target_count":6,"reward_gems":320,"reward_gold":3000,"reward_tickets":2})
	_mk_quest({"id":"ach_03_sovereign_bane","category":"achievement","achievement_tier":"legend","achievement_points":100,"title":"Sovereign Vanquisher","description":"Complete all 12 Chapters and vanquish Malakor.","trigger_type":QT.CLEAR_CHAPTER_BOSS,"target_count":12,"reward_gems":1000,"reward_gold":10000,"reward_tickets":5,"reward_meridian_cores":2})
	_mk_quest({"id":"ach_04_roster_6","category":"achievement","achievement_tier":"silver","achievement_points":25,"title":"Order of Six","description":"Collect or unlock 6 unique Vanguards.","trigger_type":QT.COLLECT_HEROES,"target_count":6,"reward_gems":240,"reward_gold":2000,"reward_tickets":2})
	_mk_quest({"id":"ach_05_roster_12","category":"achievement","achievement_tier":"legend","achievement_points":100,"title":"Twelve Legends Assembled","description":"Recruit or unlock all 12 original Vanguards of Aethelgard!","trigger_type":QT.COLLECT_HEROES,"target_count":12,"reward_gems":960,"reward_gold":8000,"reward_tickets":5,"reward_awakening_orbs":5})
	_mk_quest({"id":"ach_06_chain_master","category":"achievement","achievement_tier":"silver","achievement_points":25,"title":"Cascade Virtuoso","description":"Trigger an Orb-Matching Cascade Chain of x4 or higher.","trigger_type":QT.ACHIEVE_ORB_CHAIN,"target_count":4,"reward_gems":200,"reward_gold":1500,"reward_exp_tomes":5})
	_mk_quest({"id":"ach_07_rift_purifier","category":"achievement","achievement_tier":"silver","achievement_points":25,"title":"Rift Purifier","description":"Purify 10 Corrupted Boss Rift Hazards on the Orb Board.","trigger_type":QT.PURIFY_HAZARDS,"target_count":10,"reward_gems":240,"reward_gold":2000,"reward_essence_element":E.UMBRA,"reward_essence_count":5})
	_mk_quest({"id":"ach_08_ascension_form","category":"achievement","achievement_tier":"bronze","achievement_points":20,"title":"Meridian Ascendant","description":"Trigger Meridian Ascension Transformation 3 times in battle.","trigger_type":QT.TRIGGER_TRANSFORMATION,"target_count":3,"reward_gems":200,"reward_gold":1500,"reward_awakening_orbs":2})
	_mk_quest({"id":"ach_09_team_overdrive","category":"achievement","achievement_tier":"silver","achievement_points":25,"title":"Synchronized Hearts","description":"Unleash Team Link: Meridian Overdrive 5 times.","trigger_type":QT.TRIGGER_OVERDRIVE,"target_count":5,"reward_gems":240,"reward_gold":2000,"reward_tickets":2})
	_mk_quest({"id":"ach_10_challenge_3","category":"achievement","achievement_tier":"silver","achievement_points":30,"title":"Gauntlet Challenger","description":"Clear 3 Repeatable Boss Challenges.","trigger_type":QT.CLEAR_CHALLENGE,"target_count":3,"reward_gems":300,"reward_gold":3000,"reward_awakening_orbs":2})
	_mk_quest({"id":"ach_11_challenge_12","category":"achievement","achievement_tier":"gold","achievement_points":60,"title":"Apex Boss Slayer","description":"Clear 12 Repeatable Boss Challenges.","trigger_type":QT.CLEAR_CHALLENGE,"target_count":12,"reward_gems":640,"reward_gold":6000,"reward_meridian_cores":2})
	_mk_quest({"id":"ach_12_awaken_4","category":"achievement","achievement_tier":"gold","achievement_points":50,"title":"Starlight Ascender","description":"Perform 4 Star Awakenings on your Vanguards.","trigger_type":QT.AWAKEN_HERO,"target_count":4,"reward_gems":480,"reward_gold":4000,"reward_awakening_orbs":3,"reward_meridian_cores":1})
	_mk_quest({"id":"ach_13_relic_15","category":"achievement","achievement_tier":"gold","achievement_points":50,"title":"Grand Relic Smith","description":"Enhance Astral Relics 15 times.","trigger_type":QT.ENHANCE_RELIC,"target_count":15,"reward_gems":400,"reward_gold":4000,"reward_relic_dust":40})
	_mk_quest({"id":"ach_14_skill_10","category":"achievement","achievement_tier":"silver","achievement_points":30,"title":"Tactical Savant","description":"Upgrade Vanguard Skills 10 times.","trigger_type":QT.UPGRADE_SKILL,"target_count":10,"reward_gems":280,"reward_gold":2500,"reward_exp_tomes":6})
	_mk_quest({"id":"ach_15_daily_15","category":"achievement","achievement_tier":"gold","achievement_points":50,"title":"Dawnbreaker Discipline","description":"Claim 15 Daily Missions.","trigger_type":QT.COMPLETE_DAILY_MISSION,"target_count":15,"reward_gems":480,"reward_gold":4500,"reward_tickets":3})
	_mk_quest({"id":"ach_16_stars_120","category":"achievement","achievement_tier":"legend","achievement_points":100,"title":"Constellation Sovereign","description":"Earn 120 Total Story Campaign Stars.","trigger_type":QT.EARN_CAMPAIGN_STARS,"target_count":120,"reward_gems":1000,"reward_gold":10000,"reward_tickets":6,"reward_meridian_cores":3})

	# === Phase 21 Ultimate Endgame Achievements (4 Permanent Legend Achievements) ===
	_mk_quest({"id":"ach_17_tower_15","category":"achievement","achievement_tier":"gold","achievement_points":60,"title":"Spire Ascendant","description":"Conquer Floor 15 of the Astral Tower of Ascension.","trigger_type":QT.CLEAR_TOWER_FLOOR,"target_count":15,"reward_gems":480,"reward_gold":6000,"reward_tickets":3,"reward_meridian_cores":2})
	_mk_quest({"id":"ach_18_tower_30","category":"achievement","achievement_tier":"legend","achievement_points":120,"title":"Apex of the Astral Tower","description":"Conquer all 30 Floors and defeat Malakor Ascended!","trigger_type":QT.CLEAR_TOWER_FLOOR,"target_count":30,"reward_gems":1200,"reward_gold":15000,"reward_tickets":8,"reward_meridian_cores":4})
	_mk_quest({"id":"ach_19_raid_s_rank","category":"achievement","achievement_tier":"gold","achievement_points":75,"title":"Sovereign Raid Destroyer","description":"Deal 160,000+ total damage (Rank S) in any Sovereign Rift Raid.","trigger_type":QT.COMPLETE_RAID,"target_count":160000,"reward_gems":640,"reward_gold":8000,"reward_tickets":4,"reward_meridian_cores":2})
	_mk_quest({"id":"ach_20_transcend_mythic","category":"achievement","achievement_tier":"legend","achievement_points":100,"title":"Mythic Artificer","description":"Forge a Mythic Astral Relic in the Endgame Citadel Forge.","trigger_type":QT.CRAFT_MYTHIC_RELIC,"target_count":1,"reward_gems":800,"reward_gold":10000,"reward_tickets":5,"reward_meridian_cores":2})
	_mk_quest({"id":"ach_21_eternal_architect","category":"achievement","achievement_tier":"legend","achievement_points":150,"title":"Architect's Equal (THE END)","description":"Complete all 20 Story Chapters and vanquish Aethelon at the Origin Throne!","trigger_type":QT.CLEAR_CHAPTER_BOSS,"target_count":20,"reward_gems":2000,"reward_gold":20000,"reward_tickets":12,"reward_meridian_cores":5})


func _mk_banner(cfg: Dictionary) -> void:
	var b := BannerData.new()
	for k in cfg.keys():
		b.set(k, cfg[k])
	_save_res("res://data/banners/%s.tres" % b.id, b)


func _build_banners() -> void:
	var all_ssr := PackedStringArray(["kaelen_voss","seraphina_lin","ryohei_kurogane","vespera_nyx"])
	var all_sr := PackedStringArray(["lyra_sylphwind","bram_ironbastion","mira_emberheart","soraia_windcrest"])
	var all_r := PackedStringArray(["talen_frostveil","darius_cinderbrand","elowen_mossveil","noxian_drift"])

	_mk_banner({
		"id":"banner_dawnbreaker",
		"display_name":"Dawnbreaker Ascension",
		"subtitle":"RATE UP: Kaelen Voss & Seraphina Lin",
		"description":"100% Gameplay-Earned Recruitment! Soft pity escalates from Pull 7 (+14%/pull), Hard Pity guarantees SSR by Pull 10, SR+ guaranteed every 5 pulls, and Featured 50/50 Guarantee protects your next SSR.",
		"backdrop_path":"res://assets/art/backgrounds/bg_sky_citadel.png",
		"accent_color":Color(1.0,0.80,0.28),
		"allows_tickets":true,
		"single_cost_gems":160,"multi_cost_gems":1600,
		"single_cost_tickets":1,"multi_cost_tickets":10,
		"ssr_rate":0.06,"sr_rate":0.28,"r_rate":0.66,
		"featured_ssr_share":0.60,"featured_sr_share":0.70,
		"soft_pity_start":7,"soft_pity_step":0.14,"hard_pity_pulls":10,"sr_pity_pulls":5,
		"enable_featured_guarantee":true,
		"featured_ssr_ids":PackedStringArray(["kaelen_voss","seraphina_lin"]),
		"featured_sr_ids":PackedStringArray(["bram_ironbastion","soraia_windcrest"]),
		"pool_ssr_ids":all_ssr,"pool_sr_ids":all_sr,"pool_r_ids":all_r
	})
	_mk_banner({
		"id":"banner_eclipse",
		"display_name":"Eclipse & Ember",
		"subtitle":"RATE UP: Ryohei Kurogane & Vespera Nyx",
		"description":"100% Gameplay-Earned Recruitment! High-burst Cinder Ronin & Eclipse Weaver rate-up with transparent Soft Pity (Pull 7+), Hard Pity (Pull 10), SR+ Pity (5), and Featured SSR Guarantee.",
		"backdrop_path":"res://assets/art/backgrounds/bg_umbral_rift.png",
		"accent_color":Color(0.80,0.40,1.0),
		"allows_tickets":true,
		"single_cost_gems":160,"multi_cost_gems":1600,
		"single_cost_tickets":1,"multi_cost_tickets":10,
		"ssr_rate":0.06,"sr_rate":0.28,"r_rate":0.66,
		"featured_ssr_share":0.60,"featured_sr_share":0.70,
		"soft_pity_start":7,"soft_pity_step":0.14,"hard_pity_pulls":10,"sr_pity_pulls":5,
		"enable_featured_guarantee":true,
		"featured_ssr_ids":PackedStringArray(["ryohei_kurogane","vespera_nyx"]),
		"featured_sr_ids":PackedStringArray(["mira_emberheart","lyra_sylphwind"]),
		"pool_ssr_ids":all_ssr,"pool_sr_ids":all_sr,"pool_r_ids":all_r
	})
	_mk_banner({
		"id":"banner_standard_chronicle",
		"display_name":"Meridian Chronicle",
		"subtitle":"EQUAL-ODDS STANDARD POOL (ALL 12 VANGUARDS)",
		"description":"Permanent fair-play archive recruiting all 12 Vanguards with equal weights per rarity tier, Soft Pity at Pull 7+, Hard Pity at Pull 10, and SR+ guarantee every 5 pulls.",
		"backdrop_path":"res://assets/art/backgrounds/bg_sunken_vault.png",
		"accent_color":Color(0.32,0.82,1.0),
		"allows_tickets":true,
		"single_cost_gems":160,"multi_cost_gems":1600,
		"single_cost_tickets":1,"multi_cost_tickets":10,
		"ssr_rate":0.08,"sr_rate":0.30,"r_rate":0.62,
		"featured_ssr_share":0.0,"featured_sr_share":0.0,
		"soft_pity_start":7,"soft_pity_step":0.15,"hard_pity_pulls":10,"sr_pity_pulls":5,
		"enable_featured_guarantee":false,
		"featured_ssr_ids":PackedStringArray(),
		"featured_sr_ids":PackedStringArray(),
		"pool_ssr_ids":all_ssr,"pool_sr_ids":all_sr,"pool_r_ids":all_r
	})
