extends Node
## Mobile Crash Handling, Unclean-Shutdown Sentinel, Breadcrumb Telemetry & Diagnostic Exporter.
## Detects abnormal termination/OOM kills on Android & iOS, writes structured crash reports,
## verifies local save integrity on boot, and maintains a ring buffer of runtime breadcrumbs.

const MAX_BREADCRUMBS: int = 64

var diag_dir: String = "user://diagnostics"
var session_id: String = ""
var recovered_from_unclean_shutdown: bool = false
var last_crash_report_path: String = ""
var breadcrumbs: Array[Dictionary] = []
var error_log: Array[Dictionary] = []
var _clean_shutdown_done: bool = false


func _ready() -> void:
	session_id = "sess_%d_%d" % [int(Time.get_unix_time_from_system()), randi() % 99999]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(diag_dir))
	_check_previous_session_sentinel()
	_write_session_sentinel("boot")
	add_breadcrumb("system", "Session started (%s, OS=%s)" % [session_id, OS.get_name()])

	GameEvents.navigation_changed.connect(func(route: String) -> void:
		add_breadcrumb("nav", "Route -> %s" % route)
		_write_session_sentinel(route)
	)
	GameEvents.save_completed.connect(func(ok: bool) -> void:
		if not ok:
			record_error("save", "Atomic save reported failure.")
	)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE:
		mark_clean_shutdown()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		add_breadcrumb("lifecycle", "App paused/backgrounded; flushing save.")
		_write_session_sentinel("paused")
		if GameState != null and GameState.has_method("save_now"):
			GameState.save_now()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		add_breadcrumb("lifecycle", "App resumed to foreground.")


func _exit_tree() -> void:
	mark_clean_shutdown()


func get_sentinel_path() -> String:
	return diag_dir.path_join("session_lock.json")


func add_breadcrumb(category: String, message: String) -> void:
	breadcrumbs.append({
		"ts": int(Time.get_unix_time_from_system()),
		"cat": category,
		"msg": message,
	})
	while breadcrumbs.size() > MAX_BREADCRUMBS:
		breadcrumbs.pop_front()


func record_error(source: String, detail: String, write_report: bool = false) -> String:
	var entry := {
		"ts": int(Time.get_unix_time_from_system()),
		"source": source,
		"detail": detail,
	}
	error_log.append(entry)
	while error_log.size() > 32:
		error_log.pop_front()
	add_breadcrumb("error", "[%s] %s" % [source, detail])
	if write_report:
		return write_diagnostic_report("runtime_error_" + source, detail)
	return ""


func safe_call(target: Object, method_name: String, args: Array = []) -> Dictionary:
	if target == null or not is_instance_valid(target):
		record_error("safe_call", "Null or freed target for method '%s'" % method_name, true)
		return {"ok": false, "reason": "Target invalid"}
	if not target.has_method(method_name):
		record_error("safe_call", "Missing method '%s' on %s" % [method_name, target.get_class()], true)
		return {"ok": false, "reason": "Missing method"}
	var res: Variant = target.callv(method_name, args)
	return {"ok": true, "result": res}


func mark_clean_shutdown() -> void:
	if _clean_shutdown_done:
		return
	_clean_shutdown_done = true
	var p := get_sentinel_path()
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _write_session_sentinel(last_route: String) -> void:
	_clean_shutdown_done = false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(diag_dir))
	var data := {
		"session_id": session_id,
		"app_version": SaveManager.APP_VERSION,
		"os": OS.get_name(),
		"last_route": last_route,
		"updated_unix": int(Time.get_unix_time_from_system()),
		"active": true,
	}
	var f := FileAccess.open(get_sentinel_path(), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t", true))
		f.flush()
		f.close()


func _check_previous_session_sentinel() -> void:
	var p := get_sentinel_path()
	if not FileAccess.file_exists(p):
		return
	var raw := FileAccess.get_file_as_string(p)
	var parser := JSON.new()
	if parser.parse(raw) == OK and typeof(parser.data) == TYPE_DICTIONARY:
		var prev: Dictionary = parser.data
		if bool(prev.get("active", false)):
			recovered_from_unclean_shutdown = true
			last_crash_report_path = write_diagnostic_report(
				"unclean_shutdown_recovery",
				"Previous session '%s' terminated abnormally on route '%s'." % [
					str(prev.get("session_id", "unknown")),
					str(prev.get("last_route", "unknown")),
				],
				prev
			)


func write_diagnostic_report(reason: String, summary: String, extra: Dictionary = {}) -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(diag_dir))
	var ts := int(Time.get_unix_time_from_system())
	var file_path := diag_dir.path_join("diag_%d_%s.json" % [ts, reason.replace(" ", "_").to_lower()])
	var report := {
		"app": "PROJECT: LEGENDS AWAKENED",
		"app_version": SaveManager.APP_VERSION,
		"save_version": SaveManager.SAVE_VERSION,
		"reason": reason,
		"summary": summary,
		"timestamp_unix": ts,
		"device": {
			"os": OS.get_name(),
			"model": OS.get_model_name(),
			"processors": OS.get_processor_count(),
			"renderer": RenderingServer.get_video_adapter_name(),
			"viewport_px": [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y],
		},
		"memory": {
			"static_mb": snappedf(float(Performance.get_monitor(Performance.MEMORY_STATIC)) / (1024.0 * 1024.0), 0.01),
			"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
			"orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		},
		"save_source": SaveManager.last_load_source,
		"extra": extra,
		"errors": error_log.duplicate(true),
		"breadcrumbs": breadcrumbs.duplicate(true),
	}
	var f := FileAccess.open(file_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(report, "\t", true))
		f.flush()
		f.close()
	_prune_old_reports(10)
	return file_path


func list_diagnostic_reports() -> PackedStringArray:
	var out := PackedStringArray()
	var dir := DirAccess.open(diag_dir)
	if dir == null:
		return out
	dir.list_dir_begin()
	var fn := dir.get_next()
	while not fn.is_empty():
		if not dir.current_is_dir() and fn.begins_with("diag_") and fn.ends_with(".json"):
			out.append(diag_dir.path_join(fn))
		fn = dir.get_next()
	dir.list_dir_end()
	out.sort()
	return out


func _prune_old_reports(keep_max: int) -> void:
	var reports := list_diagnostic_reports()
	while reports.size() > keep_max:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(reports[0]))
		reports.remove_at(0)
