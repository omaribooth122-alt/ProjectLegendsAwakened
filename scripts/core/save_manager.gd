extends Node
## Atomic, checksummed, versioned JSON persistence layer with automatic backup recovery
## and portable save-code export/import.

const SAVE_VERSION: int = 4
const APP_VERSION: String = "1.4.0"
const SAVE_FILENAME: String = "legends_save.json"
const BACKUP_FILENAME: String = "legends_save.json.bak"
const TEMP_FILENAME: String = "legends_save.json.tmp"
const INTEGRITY_SALT: String = "PLA_AETHELGARD_MERIDIAN_V1"

var save_dir: String = "user://saves"
var last_load_source: String = "none" # primary, backup, none


func get_primary_path() -> String:
	return save_dir.path_join(SAVE_FILENAME)


func get_backup_path() -> String:
	return save_dir.path_join(BACKUP_FILENAME)


func get_temp_path() -> String:
	return save_dir.path_join(TEMP_FILENAME)


func has_save() -> bool:
	return FileAccess.file_exists(get_primary_path()) or FileAccess.file_exists(get_backup_path())


func save_payload(payload: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(save_dir))
	var envelope := _build_envelope(payload)
	var serialized := JSON.stringify(envelope, "\t", true)

	# Step 1: Write atomically to temporary file
	var tmp_path := get_temp_path()
	var tmp_file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if tmp_file == null:
		push_error("SaveManager: Unable to open temp save path: %s" % tmp_path)
		GameEvents.save_completed.emit(false)
		return false
	tmp_file.store_string(serialized)
	tmp_file.flush()
	tmp_file.close()

	# Step 2: Verify written temp file before swapping
	var verify_text := FileAccess.get_file_as_string(tmp_path)
	if _parse_and_verify(verify_text).is_empty():
		push_error("SaveManager: Written temp file failed verification.")
		GameEvents.save_completed.emit(false)
		return false

	# Step 3: Roll current primary to backup, then promote temp -> primary
	var primary_abs := ProjectSettings.globalize_path(get_primary_path())
	var backup_abs := ProjectSettings.globalize_path(get_backup_path())
	var temp_abs := ProjectSettings.globalize_path(tmp_path)

	if FileAccess.file_exists(get_primary_path()):
		var prev_bytes := FileAccess.get_file_as_bytes(get_primary_path())
		var bak_file := FileAccess.open(get_backup_path(), FileAccess.WRITE)
		if bak_file != null:
			bak_file.store_buffer(prev_bytes)
			bak_file.flush()
			bak_file.close()
		DirAccess.remove_absolute(primary_abs)

	var rename_err := DirAccess.rename_absolute(temp_abs, primary_abs)
	if rename_err != OK:
		# Fallback copy if filesystem rename is restricted
		var copy_err := DirAccess.copy_absolute(temp_abs, primary_abs)
		if copy_err != OK:
			push_error("SaveManager: Failed to promote temp save file (%d)." % copy_err)
			GameEvents.save_completed.emit(false)
			return false
		DirAccess.remove_absolute(temp_abs)

	if not FileAccess.file_exists(get_backup_path()) and FileAccess.file_exists(get_primary_path()):
		DirAccess.copy_absolute(primary_abs, backup_abs)

	GameEvents.save_completed.emit(true)
	return true


func load_payload() -> Dictionary:
	last_load_source = "none"
	if FileAccess.file_exists(get_primary_path()):
		var text := FileAccess.get_file_as_string(get_primary_path())
		var envelope := _parse_and_verify(text)
		if not envelope.is_empty():
			last_load_source = "primary"
			return _migrate_envelope(envelope).get("payload", {})

	if FileAccess.file_exists(get_backup_path()):
		var bak_text := FileAccess.get_file_as_string(get_backup_path())
		var bak_envelope := _parse_and_verify(bak_text)
		if not bak_envelope.is_empty():
			last_load_source = "backup"
			push_warning("SaveManager: Primary save invalid; recovered from rolling backup.")
			return _migrate_envelope(bak_envelope).get("payload", {})

	return {}


func delete_save() -> void:
	for p in [get_primary_path(), get_backup_path(), get_temp_path()]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	last_load_source = "none"


func export_save_code(payload: Dictionary) -> String:
	var envelope := _build_envelope(payload)
	var raw_json := JSON.stringify(envelope, "", true)
	return Marshalls.utf8_to_base64(raw_json)


func import_save_code(encoded: String) -> Dictionary:
	var trimmed := encoded.strip_edges()
	if trimmed.is_empty():
		return {}
	var raw_json := Marshalls.base64_to_utf8(trimmed)
	if raw_json.is_empty():
		return {}
	var envelope := _parse_and_verify(raw_json)
	if envelope.is_empty():
		return {}
	return _migrate_envelope(envelope).get("payload", {})


func compute_checksum(payload: Dictionary) -> String:
	var normalized: Variant = _normalize_for_checksum(payload)
	var canonical := JSON.stringify(normalized, "", true)
	return (INTEGRITY_SALT + "::" + canonical).sha256_text()


func _normalize_for_checksum(value: Variant) -> Variant:
	match typeof(value):
		TYPE_DICTIONARY:
			var out := {}
			var keys: Array = (value as Dictionary).keys()
			keys.sort()
			for k in keys:
				out[str(k)] = _normalize_for_checksum(value[k])
			return out
		TYPE_ARRAY:
			var arr_out: Array = []
			for item in value:
				arr_out.append(_normalize_for_checksum(item))
			return arr_out
		TYPE_FLOAT:
			var f: float = float(value)
			if is_equal_approx(f, round(f)):
				return int(round(f))
			return snappedf(f, 0.0001)
		_:
			return value


func _build_envelope(payload: Dictionary) -> Dictionary:
	return {
		"save_version": SAVE_VERSION,
		"app_version": APP_VERSION,
		"saved_at_unix": int(Time.get_unix_time_from_system()),
		"checksum": compute_checksum(payload),
		"payload": payload,
	}


func _parse_and_verify(json_text: String) -> Dictionary:
	if json_text.is_empty():
		return {}
	var parser := JSON.new()
	if parser.parse(json_text) != OK:
		return {}
	var parsed: Variant = parser.data
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var envelope: Dictionary = parsed
	if not envelope.has("payload") or not envelope.has("checksum") or not envelope.has("save_version"):
		return {}
	if typeof(envelope["payload"]) != TYPE_DICTIONARY:
		return {}
	var expected := compute_checksum(envelope["payload"])
	if str(envelope["checksum"]) != expected:
		return {}
	return envelope


func _migrate_envelope(envelope: Dictionary) -> Dictionary:
	var version := int(envelope.get("save_version", 1))
	var payload: Dictionary = envelope.get("payload", {}).duplicate(true)
	if version < 1:
		payload["migrated_from"] = version
		version = 1
	if version < 2:
		# Migrate v1 integer banner_pity -> v2 structured pity protection states
		var legacy_pity: Dictionary = payload.get("banner_pity", {})
		var pity_states: Dictionary = payload.get("banner_pity_states", {})
		for bid in legacy_pity.keys():
			if not pity_states.has(bid):
				pity_states[str(bid)] = {
					"ssr_pity": int(legacy_pity[bid]),
					"sr_pity": 0,
					"featured_guaranteed": false,
				}
		payload["banner_pity_states"] = pity_states
		if not payload.has("starlight_echoes"):
			payload["starlight_echoes"] = 0
		var items_dict: Dictionary = payload.get("items", {})
		if not items_dict.has("summon_ticket"):
			items_dict["summon_ticket"] = 3
		payload["items"] = items_dict
		var heroes_dict: Dictionary = payload.get("owned_heroes", {})
		var now_ts := int(payload.get("created_unix", Time.get_unix_time_from_system()))
		for hid in heroes_dict.keys():
			var h_inst: Dictionary = heroes_dict[hid]
			if not h_inst.has("acquired_unix"):
				h_inst["acquired_unix"] = now_ts
			if not h_inst.has("copies_obtained"):
				h_inst["copies_obtained"] = 1
		payload["owned_heroes"] = heroes_dict
		version = 2
	if version < 3:
		# Migrate v2 -> v3: 12-Chapter Campaign Chests, Elemental Awakening Materials, Daily Reset & Repeatable Challenges
		var items_v3: Dictionary = payload.get("items", {})
		for ess_key in ["essence_solar", "essence_azure", "essence_pyro", "essence_verdant", "essence_umbra"]:
			if not items_v3.has(ess_key):
				items_v3[ess_key] = 6
		if not items_v3.has("meridian_core"):
			items_v3["meridian_core"] = 1
		payload["items"] = items_v3
		if not payload.has("chapter_chests_claimed"):
			payload["chapter_chests_claimed"] = {}
		if not payload.has("daily_reset_day_key"):
			payload["daily_reset_day_key"] = ""
		if not payload.has("daily_activity_points"):
			payload["daily_activity_points"] = 0
		if not payload.has("daily_chests_claimed"):
			payload["daily_chests_claimed"] = {}
		if not payload.has("challenge_best_turns"):
			payload["challenge_best_turns"] = {}
		if not payload.has("challenge_daily_runs"):
			payload["challenge_daily_runs"] = {}
		version = 3
	if version < 4:
		# Migrate v3 -> v4: Phase 21 Ultimate Endgame (Astral Tower, Sovereign Raids, Transcendence, Mythic Forge)
		var items_v4: Dictionary = payload.get("items", {})
		if not items_v4.has("astral_crown"):
			items_v4["astral_crown"] = 0
		if not items_v4.has("mythic_fragment"):
			items_v4["mythic_fragment"] = 0
		payload["items"] = items_v4
		if not payload.has("tower_highest_floor"):
			payload["tower_highest_floor"] = 0
		if not payload.has("tower_chests_claimed"):
			payload["tower_chests_claimed"] = {}
		if not payload.has("raid_best_damage"):
			payload["raid_best_damage"] = {}
		if not payload.has("raid_tiers_claimed"):
			payload["raid_tiers_claimed"] = {}
		var h_dict: Dictionary = payload.get("owned_heroes", {})
		for hid in h_dict.keys():
			var h_inst: Dictionary = h_dict[hid]
			if not h_inst.has("transcendence"):
				h_inst["transcendence"] = 0
		payload["owned_heroes"] = h_dict
		version = 4
	envelope["save_version"] = version
	envelope["payload"] = payload
	return envelope
