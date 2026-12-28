extends Node
## Mobile Memory Management & Resource Lifecycle Autoload.
## Maintains a bounded LRU Texture2D cache scaled to device graphics tier, purges transient
## battle assets on navigation, monitors RAM/VRAM budgets, and responds to OS background/low-memory signals.

var max_cached_textures: int = 48
var memory_warning_mb: float = 420.0
var trim_count: int = 0
var cache_hits: int = 0
var cache_misses: int = 0

var _tex_cache: Dictionary = {} # path -> Texture2D
var _tex_lru_order: Array[String] = [] # oldest at index 0, newest at back
var _monitor_accum: float = 0.0


func _ready() -> void:
	GameEvents.settings_changed.connect(_apply_budget_from_settings)
	GameEvents.navigation_changed.connect(_on_route_changed)
	_apply_budget_from_settings()


func _exit_tree() -> void:
	clear_all_caches()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		trim_caches(true)


func _process(delta: float) -> void:
	_monitor_accum += delta
	if _monitor_accum >= 5.0:
		_monitor_accum = 0.0
		var static_mb := get_static_memory_mb()
		if static_mb > memory_warning_mb:
			CrashHandler.add_breadcrumb("memory", "Memory %.1f MB exceeded %.0f MB threshold; trimming caches." % [static_mb, memory_warning_mb])
			trim_caches(true)


func _apply_budget_from_settings() -> void:
	var q := str(GameState.settings.get("graphics_quality", "medium")).to_lower()
	var saver := bool(GameState.settings.get("battery_saver", false))
	if saver or q == "low":
		max_cached_textures = 28
		memory_warning_mb = 300.0
	elif q == "high":
		max_cached_textures = 72
		memory_warning_mb = 550.0
	else:
		max_cached_textures = 48
		memory_warning_mb = 420.0
	_evict_to_budget()


func get_texture(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if _tex_cache.has(path):
		cache_hits += 1
		_tex_lru_order.erase(path)
		_tex_lru_order.append(path)
		return _tex_cache[path] as Texture2D

	if not ResourceLoader.exists(path):
		return null
	cache_misses += 1
	var tex := ResourceLoader.load(path) as Texture2D
	if tex != null:
		_tex_cache[path] = tex
		_tex_lru_order.append(path)
		_evict_to_budget()
	return tex


func _evict_to_budget() -> void:
	while _tex_lru_order.size() > max_cached_textures:
		var oldest: String = _tex_lru_order.pop_front()
		_tex_cache.erase(oldest)


func trim_caches(aggressive: bool = false) -> void:
	trim_count += 1
	var keep := 8 if aggressive else maxi(12, int(max_cached_textures / 2))
	while _tex_lru_order.size() > keep:
		var oldest: String = _tex_lru_order.pop_front()
		_tex_cache.erase(oldest)
	if AudioManager != null and AudioManager.has_method("trim_inactive_streams"):
		AudioManager.trim_inactive_streams()


func clear_all_caches() -> void:
	_tex_cache.clear()
	_tex_lru_order.clear()


func _on_route_changed(route_name: String) -> void:
	if route_name == "home" or route_name == "title":
		trim_caches(false)


func get_cached_texture_count() -> int:
	return _tex_cache.size()


func get_static_memory_mb() -> float:
	return float(Performance.get_monitor(Performance.MEMORY_STATIC)) / (1024.0 * 1024.0)


func get_video_memory_mb() -> float:
	return float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)) / (1024.0 * 1024.0)


func get_memory_snapshot() -> Dictionary:
	return {
		"static_mb": snappedf(get_static_memory_mb(), 0.01),
		"vram_mb": snappedf(get_video_memory_mb(), 0.01),
		"cached_textures": _tex_cache.size(),
		"max_cached_textures": max_cached_textures,
		"cache_hits": cache_hits,
		"cache_misses": cache_misses,
		"trim_count": trim_count,
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
	}
