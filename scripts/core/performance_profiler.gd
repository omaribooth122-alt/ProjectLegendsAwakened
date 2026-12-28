extends Node
## Real-Time Mobile Performance Profiler & Telemetry Recorder.
## Measures FPS, frame time (avg / p95 / max), static RAM, VRAM, draw calls, active nodes,
## and orphan nodes. Drives the optional on-screen HUD overlay and automated benchmark tests.

var enabled_overlay: bool = false
var _frame_times_ms: Array[float] = []
const SAMPLE_WINDOW: int = 120

var current_fps: float = 60.0
var avg_frame_ms: float = 16.67
var p95_frame_ms: float = 16.67
var one_percent_low_fps: float = 60.0
var peak_static_mb: float = 0.0
var peak_vram_mb: float = 0.0


func _ready() -> void:
	GameEvents.settings_changed.connect(_on_settings_changed)
	_on_settings_changed()


func _on_settings_changed() -> void:
	enabled_overlay = bool(GameState.settings.get("show_perf_overlay", false))


func _process(delta: float) -> void:
	var ms := maxf(0.1, delta * 1000.0)
	_frame_times_ms.append(ms)
	while _frame_times_ms.size() > SAMPLE_WINDOW:
		_frame_times_ms.pop_front()

	current_fps = Engine.get_frames_per_second()
	var sum := 0.0
	for t in _frame_times_ms:
		sum += t
	avg_frame_ms = sum / float(maxi(1, _frame_times_ms.size()))

	var sorted := _frame_times_ms.duplicate()
	sorted.sort()
	var p95_idx := clampi(int(float(sorted.size()) * 0.95), 0, maxi(0, sorted.size() - 1))
	p95_frame_ms = sorted[p95_idx] if not sorted.is_empty() else ms
	var p99_idx := clampi(int(float(sorted.size()) * 0.99), 0, maxi(0, sorted.size() - 1))
	var p99_ms: float = sorted[p99_idx] if not sorted.is_empty() else ms
	one_percent_low_fps = 1000.0 / maxf(1.0, p99_ms)

	var ram := MemoryManager.get_static_memory_mb()
	var vram := MemoryManager.get_video_memory_mb()
	if ram > peak_static_mb:
		peak_static_mb = ram
	if vram > peak_vram_mb:
		peak_vram_mb = vram


func get_live_metrics() -> Dictionary:
	return {
		"fps": int(round(current_fps)),
		"target_fps": Engine.max_fps,
		"avg_frame_ms": snappedf(avg_frame_ms, 0.01),
		"p95_frame_ms": snappedf(p95_frame_ms, 0.01),
		"one_pct_low_fps": int(round(one_percent_low_fps)),
		"static_mb": snappedf(MemoryManager.get_static_memory_mb(), 0.01),
		"peak_static_mb": snappedf(peak_static_mb, 0.01),
		"vram_mb": snappedf(MemoryManager.get_video_memory_mb(), 0.01),
		"peak_vram_mb": snappedf(peak_vram_mb, 0.01),
		"draw_calls": int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)),
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"cached_textures": MemoryManager.get_cached_texture_count(),
		"quality": str(GameState.settings.get("graphics_quality", "medium")).to_upper(),
	}


func format_hud_summary() -> String:
	var m := get_live_metrics()
	return "FPS %d (1%%L %d) | %.1fms (p95 %.1fms) | %s\nRAM %.1fMB | VRAM %.1fMB | DC %d | Nodes %d | Tex %d" % [
		int(m["fps"]), int(m["one_pct_low_fps"]), float(m["avg_frame_ms"]), float(m["p95_frame_ms"]), str(m["quality"]),
		float(m["static_mb"]), float(m["vram_mb"]), int(m["draw_calls"]), int(m["nodes"]), int(m["cached_textures"])
	]
