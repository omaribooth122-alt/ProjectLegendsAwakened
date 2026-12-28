extends Node
## Global typed event bus decoupling core systems, battle engine, UI, and persistence.

signal currencies_changed()
signal stamina_changed(current: int, max_stamina: int, seconds_to_next: int)
signal commander_leveled_up(new_level: int)
signal hero_updated(hero_id: String)
signal hero_unlocked(hero_id: String)
signal squad_changed(squad_ids: PackedStringArray)
signal relic_inventory_changed()
signal inventory_changed()
signal stage_cleared(stage_id: String, stars: int, first_clear: bool)
signal quest_progress_updated(quest_id: String)
signal quest_claimed(quest_id: String)
signal daily_reset_occurred(day_key: String)
signal chapter_chest_claimed(chapter: int, threshold: int)
signal tower_floor_cleared(floor_num: int, first_clear: bool)
signal raid_score_recorded(raid_id: String, total_damage: int, rank_tier: String)
signal hero_transcended(hero_id: String, new_rank: int)
signal mythic_relic_crafted(relic_id: String)
signal shop_purchased(item_id: String)
signal summon_completed(results: Array)
signal settings_changed()
signal save_completed(success: bool)
signal toast_requested(message: String, accent_color: Color)
signal navigation_changed(route_name: String)


func emit_toast(message: String, accent_color: Color = Color(0.98, 0.78, 0.28)) -> void:
	toast_requested.emit(message, accent_color)
