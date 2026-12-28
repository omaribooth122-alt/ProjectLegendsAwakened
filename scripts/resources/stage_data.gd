class_name StageData
extends Resource
## Defines a Story Campaign Stage or Astral Trial encounter with waves, rewards, and dialogue.

@export var id: String = ""
@export var is_trial: bool = false
@export var is_challenge: bool = false
@export var is_tower: bool = false
@export var tower_floor: int = 0
@export var is_raid: bool = false
@export var raid_turn_limit: int = 10
@export var mutator_id: String = "" # solar_surge, rift_corruption, fast_cd, shielded_foes, chain_overload
@export var daily_bonus_runs: int = 0
@export var chapter: int = 1
@export var stage_number: int = 1
@export var code: String = "1-1"
@export var display_name: String = ""
@export_multiline var synopsis: String = ""
@export var backdrop_path: String = "res://assets/art/backgrounds/bg_sky_citadel.png"
@export var bgm_id: String = "battle_standard"
@export var stamina_cost: int = 8
@export var recommended_power: int = 1400
@export var enemy_level: int = 1
@export var difficulty_multiplier: float = 1.0
@export var turn_limit_3star: int = 12
@export var prerequisite_stage_id: String = ""
@export var pre_dialogue_id: String = ""
@export var post_dialogue_id: String = ""

## Each wave entry is an Array of enemy IDs (e.g. [["hollow_wisp", "rift_stalker"], ["valkor_boss"]])
@export var waves: Array = []

@export_group("Rewards")
@export var commander_exp: int = 25
@export var hero_exp: int = 90
@export var reward_gold: int = 450
@export var first_clear_gems: int = 120
@export var drop_exp_tomes: int = 2
@export var drop_relic_dust: int = 4
@export var drop_skill_scrolls: int = 1
@export var drop_awakening_orbs: int = 0
@export var drop_essence_element: int = -1
@export var drop_essence_count: int = 0
@export var drop_meridian_cores: int = 0
@export var drop_astral_crowns: int = 0
@export var drop_mythic_fragments: int = 0
@export var drop_rift_tokens: int = 15
@export var first_clear_tickets: int = 0
@export var first_clear_hero_id: String = ""
@export var first_clear_hero_shards: int = 0
@export var guaranteed_first_relic_id: String = ""
@export var bonus_relic_pool: PackedStringArray = PackedStringArray()
@export var bonus_relic_chance: float = 0.35
