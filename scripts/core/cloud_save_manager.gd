extends Node
## Offline-First Cloud-Save Architecture with Pluggable Backends & Deterministic Conflict Resolution.
## Backends:
## - LOCAL_VAULT: Offline/local simulated cloud vault (user://cloud_vault/) for deterministic verification & offline staging.
## - REST_HTTPS: Standard REST JSON sync endpoint (configurable URL & token) via Godot HTTPRequest with offline retry queue.
## - PLATFORM_BRIDGE: Extension hook for Google Play Games Saved Games (Android) / Apple iCloud CloudKit (iOS).
## Always keeps local offline saves authoritative during disconnected play and creates a pre-sync rollback backup.

signal cloud_sync_completed(status: String, details: Dictionary)

enum BackendMode {
	LOCAL_VAULT = 0,
	REST_HTTPS = 1,
	PLATFORM_BRIDGE = 2,
}

enum SyncState {
	IN_SYNC = 0,
	LOCAL_NEWER = 1,
	CLOUD_NEWER = 2,
	CONFLICT = 3,
	CLOUD_EMPTY = 4,
	OFFLINE_QUEUED = 5,
}

var backend_mode: int = BackendMode.LOCAL_VAULT
var cloud_vault_dir: String = "user://cloud_vault"
var rest_endpoint_url: String = ""
var rest_auth_token: String = ""
var device_id: String = ""
var local_revision: int = 0
var last_sync_unix: int = 0
var last_sync_status: String = "Offline Ready"
var pending_offline_queue: Array[Dictionary] = []

var _http: HTTPRequest = null


func _ready() -> void:
	device_id = "%s_%s" % [OS.get_name().to_lower(), OS.get_unique_id().sha256_text().substr(0, 12)]
	_http = HTTPRequest.new()
	_http.timeout = 8.0
	add_child(_http)
	_load_offline_queue()
	GameEvents.save_completed.connect(_on_local_save_completed)


func _on_local_save_completed(ok: bool) -> void:
	if not ok:
		return
	local_revision += 1
	enqueue_offline_sync("autosave")


func get_vault_slot_path(account_slot: String = "default") -> String:
	return cloud_vault_dir.path_join("cloud_%s.json" % account_slot)


func get_queue_path() -> String:
	return SaveManager.save_dir.path_join("cloud_sync_queue.json")


func enqueue_offline_sync(reason: String = "manual") -> void:
	var payload := GameState.to_save_dict()
	var entry := {
		"revision": local_revision,
		"device_id": device_id,
		"queued_unix": int(Time.get_unix_time_from_system()),
		"reason": reason,
		"checksum": SaveManager.compute_checksum(payload),
		"commander_level": GameState.commander_level,
		"total_stars": GameState.get_total_campaign_stars(),
	}
	pending_offline_queue.append(entry)
	while pending_offline_queue.size() > 16:
		pending_offline_queue.pop_front()
	_persist_offline_queue()


func _persist_offline_queue() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SaveManager.save_dir))
	var f := FileAccess.open(get_queue_path(), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"queue": pending_offline_queue, "local_revision": local_revision, "last_sync_unix": last_sync_unix}, "\t", true))
		f.flush()
		f.close()


func _load_offline_queue() -> void:
	var p := get_queue_path()
	if not FileAccess.file_exists(p):
		return
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(p)) == OK and typeof(parser.data) == TYPE_DICTIONARY:
		var d: Dictionary = parser.data
		local_revision = maxi(0, int(d.get("local_revision", 0)))
		last_sync_unix = maxi(0, int(d.get("last_sync_unix", 0)))
		pending_offline_queue.clear()
		for item in d.get("queue", []):
			if typeof(item) == TYPE_DICTIONARY:
				pending_offline_queue.append(item)


func clear_vault(account_slot: String = "default") -> void:
	var p := get_vault_slot_path(account_slot)
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func build_cloud_envelope(payload: Dictionary, rev_override: int = -1, dev_override: String = "", ts_override: int = -1) -> Dictionary:
	var rev := local_revision if rev_override < 0 else rev_override
	var dev := device_id if dev_override.is_empty() else dev_override
	var ts := int(Time.get_unix_time_from_system()) if ts_override < 0 else ts_override
	return {
		"cloud_schema": 1,
		"save_version": SaveManager.SAVE_VERSION,
		"app_version": SaveManager.APP_VERSION,
		"revision": rev,
		"device_id": dev,
		"saved_at_unix": ts,
		"checksum": SaveManager.compute_checksum(payload),
		"summary": _summarize_payload(payload),
		"payload": payload.duplicate(true),
	}


func _summarize_payload(payload: Dictionary) -> Dictionary:
	var stars := 0
	var st_dict: Dictionary = payload.get("stage_stars", {})
	for k in st_dict.keys():
		if not str(k).begins_with("trial_") and not str(k).begins_with("challenge_"):
			stars += int(st_dict[k])
	return {
		"commander_name": str(payload.get("commander_name", "Commander")),
		"commander_level": int(payload.get("commander_level", 1)),
		"total_stars": stars,
		"heroes_owned": (payload.get("owned_heroes", {}) as Dictionary).size(),
		"gold": int(payload.get("gold", 0)),
		"gems": int(payload.get("gems", 0)),
	}


func upload_to_cloud(account_slot: String = "default", payload_override: Dictionary = {}) -> Dictionary:
	var payload := GameState.to_save_dict() if payload_override.is_empty() else payload_override
	var envelope := build_cloud_envelope(payload)

	if backend_mode == BackendMode.LOCAL_VAULT:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(cloud_vault_dir))
		var p := get_vault_slot_path(account_slot)
		var f := FileAccess.open(p, FileAccess.WRITE)
		if f == null:
			last_sync_status = "Upload Failed (IO)"
			return {"ok": false, "reason": "Unable to write cloud vault slot."}
		f.store_string(JSON.stringify(envelope, "\t", true))
		f.flush()
		f.close()
		last_sync_unix = int(envelope["saved_at_unix"])
		pending_offline_queue.clear()
		_persist_offline_queue()
		last_sync_status = "Synced (Rev %d)" % int(envelope["revision"])
		cloud_sync_completed.emit("uploaded", envelope["summary"])
		return {"ok": true, "envelope": envelope}

	if backend_mode == BackendMode.REST_HTTPS:
		if rest_endpoint_url.is_empty():
			enqueue_offline_sync("rest_unconfigured")
			last_sync_status = "Offline Queued (No Cloud URL)"
			return {"ok": false, "offline_queued": true, "reason": "Cloud REST URL not configured; queued offline."}
		var headers := PackedStringArray(["Content-Type: application/json"])
		if not rest_auth_token.is_empty():
			headers.append("Authorization: Bearer " + rest_auth_token)
		var err := _http.request(rest_endpoint_url, headers, HTTPClient.METHOD_PUT, JSON.stringify(envelope))
		if err != OK:
			enqueue_offline_sync("rest_offline")
			last_sync_status = "Offline Queued"
			return {"ok": false, "offline_queued": true, "reason": "Network unavailable; queued offline."}
		last_sync_status = "Uploading..."
		return {"ok": true, "async": true}

	# PLATFORM_BRIDGE: Google Play Games / Apple iCloud CloudKit native plugin hook
	enqueue_offline_sync("platform_bridge_pending")
	last_sync_status = "Offline Local (Platform SDK Bridge Ready)"
	return {"ok": false, "offline_queued": true, "reason": "Native GPGS / CloudKit bridge requires platform SDK export."}


func fetch_cloud_envelope(account_slot: String = "default") -> Dictionary:
	if backend_mode != BackendMode.LOCAL_VAULT:
		return {}
	var p := get_vault_slot_path(account_slot)
	if not FileAccess.file_exists(p):
		return {}
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(p)) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return {}
	var env: Dictionary = parser.data
	if not env.has("payload") or not env.has("checksum"):
		return {}
	var expected := SaveManager.compute_checksum(env["payload"])
	if str(env["checksum"]) != expected:
		CrashHandler.record_error("cloud_save", "Cloud envelope checksum mismatch on slot '%s'." % account_slot, true)
		return {}
	return env


func inspect_sync_state(account_slot: String = "default") -> Dictionary:
	var local_payload := GameState.to_save_dict()
	var local_chk := SaveManager.compute_checksum(local_payload)
	var local_sum := _summarize_payload(local_payload)
	var cloud_env := fetch_cloud_envelope(account_slot)
	if cloud_env.is_empty():
		return {
			"state": SyncState.CLOUD_EMPTY,
			"local_summary": local_sum,
			"cloud_summary": {},
		}
	var cloud_chk := str(cloud_env.get("checksum", ""))
	if cloud_chk == local_chk:
		return {
			"state": SyncState.IN_SYNC,
			"local_summary": local_sum,
			"cloud_summary": cloud_env.get("summary", {}),
		}
	var cloud_dev := str(cloud_env.get("device_id", ""))
	var cloud_rev := int(cloud_env.get("revision", 0))
	var state := SyncState.CONFLICT
	if cloud_dev == device_id:
		state = SyncState.LOCAL_NEWER if local_revision >= cloud_rev else SyncState.CLOUD_NEWER
	else:
		# Divergent device edited save -> flag explicit Conflict so user/merge policy decides safely!
		state = SyncState.CONFLICT
	return {
		"state": state,
		"local_summary": local_sum,
		"cloud_summary": cloud_env.get("summary", {}),
		"cloud_envelope": cloud_env,
	}


func resolve_conflict(strategy: String, account_slot: String = "default") -> Dictionary:
	## Strategies: "keep_local", "use_cloud", "smart_merge"
	var cloud_env := fetch_cloud_envelope(account_slot)
	if cloud_env.is_empty():
		return upload_to_cloud(account_slot)

	# Always save a pre-conflict local rollback snapshot before mutating state
	_write_pre_sync_backup(GameState.to_save_dict())

	match strategy:
		"keep_local":
			local_revision = maxi(local_revision + 1, int(cloud_env.get("revision", 0)) + 1)
			return upload_to_cloud(account_slot)
		"use_cloud":
			var migrated := SaveManager._migrate_envelope({
				"save_version": int(cloud_env.get("save_version", SaveManager.SAVE_VERSION)),
				"payload": cloud_env["payload"],
			})
			GameState.apply_save_dict(migrated["payload"])
			local_revision = int(cloud_env.get("revision", local_revision))
			GameState.save_now()
			last_sync_unix = int(Time.get_unix_time_from_system())
			pending_offline_queue.clear()
			_persist_offline_queue()
			last_sync_status = "Restored From Cloud"
			cloud_sync_completed.emit("restored", cloud_env.get("summary", {}))
			return {"ok": true, "strategy": "use_cloud"}
		"smart_merge":
			var merged := smart_merge_payloads(GameState.to_save_dict(), cloud_env["payload"])
			GameState.apply_save_dict(merged)
			local_revision = maxi(local_revision, int(cloud_env.get("revision", 0))) + 1
			GameState.save_now()
			var up := upload_to_cloud(account_slot, merged)
			last_sync_status = "Smart-Merged & Synced"
			return {"ok": bool(up.get("ok", false)), "strategy": "smart_merge", "summary": _summarize_payload(merged)}
		_:
			return {"ok": false, "reason": "Unknown conflict strategy: %s" % strategy}


func smart_merge_payloads(local_p: Dictionary, cloud_p: Dictionary) -> Dictionary:
	## Deterministic monotonic merge preserving highest campaign progress, all unlocked Vanguards,
	## max star/level per hero, highest currencies, and union of claimed chests & achievements.
	var merged := local_p.duplicate(true)
	merged["commander_level"] = maxi(int(local_p.get("commander_level", 1)), int(cloud_p.get("commander_level", 1)))
	merged["commander_exp"] = maxi(int(local_p.get("commander_exp", 0)), int(cloud_p.get("commander_exp", 0)))
	merged["gold"] = maxi(int(local_p.get("gold", 0)), int(cloud_p.get("gold", 0)))
	merged["gems"] = maxi(int(local_p.get("gems", 0)), int(cloud_p.get("gems", 0)))
	merged["rift_tokens"] = maxi(int(local_p.get("rift_tokens", 0)), int(cloud_p.get("rift_tokens", 0)))
	merged["starlight_echoes"] = maxi(int(local_p.get("starlight_echoes", 0)), int(cloud_p.get("starlight_echoes", 0)))

	# Union stage stars (keep max star per stage)
	var m_stars: Dictionary = merged.get("stage_stars", {}).duplicate(true)
	var c_stars: Dictionary = cloud_p.get("stage_stars", {})
	for sid in c_stars.keys():
		m_stars[sid] = maxi(int(m_stars.get(sid, 0)), int(c_stars[sid]))
	merged["stage_stars"] = m_stars

	# Union owned heroes (keep higher level/stars/shards per hero)
	var m_heroes: Dictionary = merged.get("owned_heroes", {}).duplicate(true)
	var c_heroes: Dictionary = cloud_p.get("owned_heroes", {})
	for hid in c_heroes.keys():
		if not m_heroes.has(hid):
			m_heroes[hid] = (c_heroes[hid] as Dictionary).duplicate(true)
		else:
			var lh: Dictionary = m_heroes[hid]
			var ch: Dictionary = c_heroes[hid]
			lh["level"] = maxi(int(lh.get("level", 1)), int(ch.get("level", 1)))
			lh["stars"] = maxi(int(lh.get("stars", 1)), int(ch.get("stars", 1)))
			lh["transcendence"] = maxi(int(lh.get("transcendence", 0)), int(ch.get("transcendence", 0)))
			lh["shards"] = maxi(int(lh.get("shards", 0)), int(ch.get("shards", 0)))
			lh["copies_obtained"] = maxi(int(lh.get("copies_obtained", 1)), int(ch.get("copies_obtained", 1)))
			m_heroes[hid] = lh
	merged["owned_heroes"] = m_heroes

	# Phase 21: Union Astral Tower & Sovereign Raid records
	merged["tower_highest_floor"] = maxi(int(local_p.get("tower_highest_floor", 0)), int(cloud_p.get("tower_highest_floor", 0)))
	var m_tchests: Dictionary = merged.get("tower_chests_claimed", {}).duplicate(true)
	for tk in (cloud_p.get("tower_chests_claimed", {}) as Dictionary).keys():
		m_tchests[tk] = true
	merged["tower_chests_claimed"] = m_tchests

	var m_raids: Dictionary = merged.get("raid_best_damage", {}).duplicate(true)
	var c_raids: Dictionary = cloud_p.get("raid_best_damage", {})
	for rid in c_raids.keys():
		m_raids[rid] = maxi(int(m_raids.get(rid, 0)), int(c_raids[rid]))
	merged["raid_best_damage"] = m_raids

	var m_rtiers: Dictionary = merged.get("raid_tiers_claimed", {}).duplicate(true)
	for rtk in (cloud_p.get("raid_tiers_claimed", {}) as Dictionary).keys():
		m_rtiers[rtk] = true
	merged["raid_tiers_claimed"] = m_rtiers

	# Union claimed chapter chests & quest progress
	var m_chests: Dictionary = merged.get("chapter_chests_claimed", {}).duplicate(true)
	for ck in (cloud_p.get("chapter_chests_claimed", {}) as Dictionary).keys():
		m_chests[ck] = true
	merged["chapter_chests_claimed"] = m_chests

	var m_qprog: Dictionary = merged.get("quest_progress", {}).duplicate(true)
	var c_qprog: Dictionary = cloud_p.get("quest_progress", {})
	for qk in c_qprog.keys():
		m_qprog[qk] = maxi(int(m_qprog.get(qk, 0)), int(c_qprog[qk]))
	merged["quest_progress"] = m_qprog

	return merged


func _write_pre_sync_backup(payload: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SaveManager.save_dir))
	var p := SaveManager.save_dir.path_join("pre_cloud_sync_backup.json")
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(SaveManager._build_envelope(payload), "\t", true))
		f.flush()
		f.close()
