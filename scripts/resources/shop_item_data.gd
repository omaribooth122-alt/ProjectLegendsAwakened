class_name ShopItemData
extends Resource
## Defines an item available in the Quartermaster Supply Shop.

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var icon_path: String = ""
@export var currency: String = "gold" # gold, rift_tokens, gems
@export var price: int = 500
@export var stock_limit: int = 5 # 0 = unlimited
@export var grant_type: String = "item" # item, relic, stamina, hero_shards
@export var grant_id: String = "exp_tome"
@export var grant_amount: int = 3
