class_name QuestData
extends Resource
## Defines a trackable Daily Mission, Story Milestone, or Permanent Achievement with claimable rewards.

@export var id: String = ""
@export var category: String = "daily" # daily, milestone, or achievement
@export var title: String = ""
@export_multiline var description: String = ""
@export var trigger_type: int = RpgTypes.QuestTrigger.CLEAR_STAGE
@export var target_count: int = 1
@export var achievement_tier: String = "" # bronze, silver, gold, legend
@export var achievement_points: int = 0
@export var daily_points: int = 20
@export var reward_gems: int = 60
@export var reward_gold: int = 500
@export var reward_exp_tomes: int = 2
@export var reward_relic_dust: int = 0
@export var reward_awakening_orbs: int = 0
@export var reward_meridian_cores: int = 0
@export var reward_tickets: int = 0
@export var reward_essence_element: int = -1
@export var reward_essence_count: int = 0
@export var reward_stamina: int = 0
@export var reward_hero_id: String = ""
@export var reward_hero_shards: int = 0
