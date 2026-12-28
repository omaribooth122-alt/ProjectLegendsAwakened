extends Node
## Loads, indexes, and validates all custom .tres game data resources.
## Handles Godot 4 mobile PCK .remap suffixes seamlessly on Android & iOS.

var heroes: Dictionary = {}
var skills: Dictionary = {}
var enemies: Dictionary = {}
var stages: Dictionary = {}
var trials: Dictionary = {}
var tower_floors: Dictionary = {}
var raids: Dictionary = {}
var relics: Dictionary = {}
var shop_items: Dictionary = {}
var quests: Dictionary = {}
var banners: Dictionary = {}
var dialogues: Dictionary = {}

var hero_list: Array[HeroData] = []
var stage_list: Array[StageData] = []
var trial_list: Array[StageData] = []
var tower_list: Array[StageData] = []
var raid_list: Array[StageData] = []
var relic_list: Array[RelicData] = []
var shop_item_list: Array[ShopItemData] = []
var quest_list: Array[QuestData] = []
var banner_list: Array[BannerData] = []

var is_loaded: bool = false


func _ready() -> void:
	reload_all()


func reload_all() -> void:
	heroes.clear()
	skills.clear()
	enemies.clear()
	stages.clear()
	trials.clear()
	tower_floors.clear()
	raids.clear()
	relics.clear()
	shop_items.clear()
	quests.clear()
	banners.clear()
	dialogues.clear()

	hero_list.clear()
	stage_list.clear()
	trial_list.clear()
	tower_list.clear()
	raid_list.clear()
	relic_list.clear()
	shop_item_list.clear()
	quest_list.clear()
	banner_list.clear()

	for res in _load_resources_in_dir("res://data/skills"):
		if res is SkillData and not res.id.is_empty():
			skills[res.id] = res

	for res in _load_resources_in_dir("res://data/heroes"):
		if res is HeroData and not res.id.is_empty():
			heroes[res.id] = res
			hero_list.append(res)
	hero_list.sort_custom(func(a: HeroData, b: HeroData) -> bool:
		if a.rarity != b.rarity:
			return a.rarity > b.rarity
		return a.display_name < b.display_name
	)

	for res in _load_resources_in_dir("res://data/enemies"):
		if res is EnemyData and not res.id.is_empty():
			enemies[res.id] = res

	for res in _load_resources_in_dir("res://data/stages"):
		if res is StageData and not res.id.is_empty():
			stages[res.id] = res
			stage_list.append(res)
	stage_list.sort_custom(func(a: StageData, b: StageData) -> bool:
		if a.chapter != b.chapter:
			return a.chapter < b.chapter
		return a.stage_number < b.stage_number
	)

	for res in _load_resources_in_dir("res://data/trials"):
		if res is StageData and not res.id.is_empty():
			trials[res.id] = res
			trial_list.append(res)
	trial_list.sort_custom(func(a: StageData, b: StageData) -> bool:
		return a.stage_number < b.stage_number
	)

	for res in _load_resources_in_dir("res://data/tower"):
		if res is StageData and not res.id.is_empty():
			tower_floors[res.id] = res
			tower_list.append(res)
	tower_list.sort_custom(func(a: StageData, b: StageData) -> bool:
		return a.tower_floor < b.tower_floor
	)

	for res in _load_resources_in_dir("res://data/raids"):
		if res is StageData and not res.id.is_empty():
			raids[res.id] = res
			raid_list.append(res)
	raid_list.sort_custom(func(a: StageData, b: StageData) -> bool:
		return a.stage_number < b.stage_number
	)

	for res in _load_resources_in_dir("res://data/relics"):
		if res is RelicData and not res.id.is_empty():
			relics[res.id] = res
			relic_list.append(res)
	relic_list.sort_custom(func(a: RelicData, b: RelicData) -> bool:
		if a.rarity != b.rarity:
			return a.rarity > b.rarity
		return a.display_name < b.display_name
	)

	for res in _load_resources_in_dir("res://data/shop"):
		if res is ShopItemData and not res.id.is_empty():
			shop_items[res.id] = res
			shop_item_list.append(res)
	shop_item_list.sort_custom(func(a: ShopItemData, b: ShopItemData) -> bool:
		return a.id < b.id
	)

	for res in _load_resources_in_dir("res://data/quests"):
		if res is QuestData and not res.id.is_empty():
			quests[res.id] = res
			quest_list.append(res)
	quest_list.sort_custom(func(a: QuestData, b: QuestData) -> bool:
		if a.category != b.category:
			return a.category < b.category
		return a.id < b.id
	)

	for res in _load_resources_in_dir("res://data/banners"):
		if res is BannerData and not res.id.is_empty():
			banners[res.id] = res
			banner_list.append(res)
	banner_list.sort_custom(func(a: BannerData, b: BannerData) -> bool:
		return a.id < b.id
	)

	for res in _load_resources_in_dir("res://data/dialogues"):
		if res is DialogueSequenceData and not res.id.is_empty():
			dialogues[res.id] = res

	is_loaded = true


func _load_resources_in_dir(dir_path: String) -> Array[Resource]:
	var result: Array[Resource] = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return result
	var seen: Dictionary = {}
	dir.list_dir_begin()
	var fname := dir.get_next()
	while not fname.is_empty():
		if not dir.current_is_dir():
			var clean_name := fname
			if clean_name.ends_with(".remap"):
				clean_name = clean_name.trim_suffix(".remap")
			if clean_name.ends_with(".tres") and not seen.has(clean_name):
				seen[clean_name] = true
				var full_path := dir_path.path_join(clean_name)
				var loaded := ResourceLoader.load(full_path)
				if loaded != null:
					result.append(loaded)
		fname = dir.get_next()
	dir.list_dir_end()
	return result


func get_hero(id: String) -> HeroData:
	return heroes.get(id, null) as HeroData


func get_skill(id: String) -> SkillData:
	return skills.get(id, null) as SkillData


func get_enemy(id: String) -> EnemyData:
	return enemies.get(id, null) as EnemyData


func get_stage(id: String) -> StageData:
	if stages.has(id):
		return stages[id] as StageData
	if trials.has(id):
		return trials[id] as StageData
	if tower_floors.has(id):
		return tower_floors[id] as StageData
	if raids.has(id):
		return raids[id] as StageData
	return null


func get_tower_floor(floor_num: int) -> StageData:
	for tf in tower_list:
		if tf.tower_floor == floor_num:
			return tf
	return null


func get_stages_by_chapter(chapter_num: int) -> Array[StageData]:
	var out: Array[StageData] = []
	for st in stage_list:
		if st.chapter == chapter_num:
			out.append(st)
	return out


func get_relic(id: String) -> RelicData:
	return relics.get(id, null) as RelicData


func get_shop_item(id: String) -> ShopItemData:
	return shop_items.get(id, null) as ShopItemData


func get_quest(id: String) -> QuestData:
	return quests.get(id, null) as QuestData


func get_banner(id: String) -> BannerData:
	return banners.get(id, null) as BannerData


func get_dialogue(id: String) -> DialogueSequenceData:
	return dialogues.get(id, null) as DialogueSequenceData


const TOTAL_CHAPTERS: int = 20


func get_chapter_title(chapter_num: int) -> String:
	match chapter_num:
		1:
			return "Chapter I: Fractured Sky Citadel"
		2:
			return "Chapter II: The Sunken Astral Vault"
		3:
			return "Chapter III: Ashen Forge Stronghold"
		4:
			return "Chapter IV: Emerald Canopy Isles"
		5:
			return "Chapter V: Northreach Glacier Bastion"
		6:
			return "Chapter VI: Cloudsea Armada Graveyard"
		7:
			return "Chapter VII: Clockwork Spire of Solis"
		8:
			return "Chapter VIII: Obsidian Observatory"
		9:
			return "Chapter IX: Abyssal Maelstrom Trench"
		10:
			return "Chapter X: Crimson Crucible of Cinders"
		11:
			return "Chapter XI: Shattered Meridian Bridge"
		12:
			return "Chapter XII: Throne of the Sovereign Eclipse"
		13:
			return "Chapter XIII: Starlight Archipelago"
		14:
			return "Chapter XIV: Mirror-Tide Conservatory"
		15:
			return "Chapter XV: World-Root Sanctum"
		16:
			return "Chapter XVI: Star-Forge Caldera"
		17:
			return "Chapter XVII: Citadel of Shattered Time"
		18:
			return "Chapter XVIII: Astral Vault of Mirrors"
		19:
			return "Chapter XIX: Spire of Twelve Constellations"
		20:
			return "Chapter XX: The Eternal Meridian (Finale)"
		_:
			return "Chapter %d" % chapter_num


func get_chapter_act_name(chapter_num: int) -> String:
	if chapter_num <= 3:
		return "ACT I — THE AWAKENING"
	elif chapter_num <= 6:
		return "ACT II — SHARDS OF AETHELGARD"
	elif chapter_num <= 9:
		return "ACT III — THE ECLIPSE WAR"
	elif chapter_num <= 12:
		return "ACT IV — MERIDIAN CONVERGENCE"
	elif chapter_num <= 16:
		return "ACT V — THE CELESTIAL HORIZON"
	return "ACT VI — THE ETERNAL MERIDIAN (THE END)"


func get_chapter_element(chapter_num: int) -> int:
	match chapter_num:
		1, 7, 11, 13, 19:
			return RpgTypes.Element.SOLAR
		2, 5, 9, 14, 17:
			return RpgTypes.Element.AZURE
		3, 10, 16:
			return RpgTypes.Element.PYRO
		4, 6, 15:
			return RpgTypes.Element.VERDANT
		_:
			return RpgTypes.Element.UMBRA


func get_trials_by_type(challenges_only: bool) -> Array[StageData]:
	var out: Array[StageData] = []
	for tr in trial_list:
		if tr.is_challenge == challenges_only:
			out.append(tr)
	return out


func validate_integrity() -> PackedStringArray:
	var errors: PackedStringArray = PackedStringArray()
	if hero_list.is_empty():
		errors.append("No heroes loaded.")
	if stage_list.is_empty():
		errors.append("No campaign stages loaded.")
	if trial_list.is_empty():
		errors.append("No trial stages loaded.")
	if relic_list.is_empty():
		errors.append("No relics loaded.")
	if banner_list.is_empty():
		errors.append("No summon banners loaded.")

	for hero in hero_list:
		for sk_id in [hero.basic_skill_id, hero.active_skill_id, hero.ultimate_skill_id]:
			if not skills.has(sk_id):
				errors.append("Hero '%s' missing skill '%s'" % [hero.id, sk_id])
		if not hero.portrait_path.is_empty() and not ResourceLoader.exists(hero.portrait_path):
			errors.append("Hero '%s' missing portrait '%s'" % [hero.id, hero.portrait_path])
		if hero.card_art_path.is_empty() or not ResourceLoader.exists(hero.card_art_path):
			errors.append("Hero '%s' missing high-res card art '%s'" % [hero.id, hero.card_art_path])

	for enemy_id in enemies.keys():
		var enemy: EnemyData = enemies[enemy_id]
		for sk_id in [enemy.basic_skill_id, enemy.active_skill_id, enemy.ultimate_skill_id]:
			if not sk_id.is_empty() and not skills.has(sk_id):
				errors.append("Enemy '%s' missing skill '%s'" % [enemy.id, sk_id])
		if not enemy.portrait_path.is_empty() and not ResourceLoader.exists(enemy.portrait_path):
			errors.append("Enemy '%s' missing portrait '%s'" % [enemy.id, enemy.portrait_path])

	var all_encounters: Array[StageData] = []
	all_encounters.append_array(stage_list)
	all_encounters.append_array(trial_list)
	all_encounters.append_array(tower_list)
	all_encounters.append_array(raid_list)
	for st in all_encounters:
		if st.waves.is_empty():
			errors.append("Stage '%s' has no waves." % st.id)
		for wave in st.waves:
			for enemy_id in wave:
				if not enemies.has(enemy_id):
					errors.append("Stage '%s' references unknown enemy '%s'" % [st.id, enemy_id])
		if not st.prerequisite_stage_id.is_empty() and get_stage(st.prerequisite_stage_id) == null:
			errors.append("Stage '%s' has unknown prerequisite '%s'" % [st.id, st.prerequisite_stage_id])
		if not st.pre_dialogue_id.is_empty() and not dialogues.has(st.pre_dialogue_id):
			errors.append("Stage '%s' missing pre_dialogue '%s'" % [st.id, st.pre_dialogue_id])
		if not st.post_dialogue_id.is_empty() and not dialogues.has(st.post_dialogue_id):
			errors.append("Stage '%s' missing post_dialogue '%s'" % [st.id, st.post_dialogue_id])
		if not st.guaranteed_first_relic_id.is_empty() and not relics.has(st.guaranteed_first_relic_id):
			errors.append("Stage '%s' missing guaranteed relic '%s'" % [st.id, st.guaranteed_first_relic_id])
		if not st.first_clear_hero_id.is_empty() and not heroes.has(st.first_clear_hero_id):
			errors.append("Stage '%s' references unknown first_clear_hero_id '%s'" % [st.id, st.first_clear_hero_id])
		for rel_id in st.bonus_relic_pool:
			if not relics.has(rel_id):
				errors.append("Stage '%s' missing pool relic '%s'" % [st.id, rel_id])
		if not ResourceLoader.exists(st.backdrop_path):
			errors.append("Stage '%s' missing backdrop '%s'" % [st.id, st.backdrop_path])

	for rel in relic_list:
		if not rel.icon_path.is_empty() and not ResourceLoader.exists(rel.icon_path):
			errors.append("Relic '%s' missing icon '%s'" % [rel.id, rel.icon_path])

	for item in shop_item_list:
		if item.grant_type == "relic" and not relics.has(item.grant_id):
			errors.append("Shop item '%s' references unknown relic '%s'" % [item.id, item.grant_id])

	for banner in banner_list:
		for b_err in banner.validate_probabilities():
			errors.append(b_err)
		for hid in banner.featured_ssr_ids:
			if not heroes.has(hid):
				errors.append("Banner '%s' references unknown featured SSR '%s'" % [banner.id, hid])
		for hid in banner.featured_sr_ids:
			if not heroes.has(hid):
				errors.append("Banner '%s' references unknown featured SR '%s'" % [banner.id, hid])
		for hid in banner.pool_ssr_ids:
			if not heroes.has(hid):
				errors.append("Banner '%s' references unknown SSR hero '%s'" % [banner.id, hid])
		for hid in banner.pool_sr_ids:
			if not heroes.has(hid):
				errors.append("Banner '%s' references unknown SR hero '%s'" % [banner.id, hid])
		for hid in banner.pool_r_ids:
			if not heroes.has(hid):
				errors.append("Banner '%s' references unknown R hero '%s'" % [banner.id, hid])

	return errors
