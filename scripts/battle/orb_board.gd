class_name OrbBoard
extends RefCounted
## Complete 6x5 Interactive Energy-Orb Board Engine for PROJECT: LEGENDS AWAKENED.
## Features:
## - 6 Orb Colors: Solar, Umbra, Pyro, Verdant, Azure, and Aether (Healing/Harmony)
## - Match-3+, L/T-shape, and 5-in-a-row detection with Special Resonance Orb creation:
##     * LINE_H / LINE_V (4-in-a-row): clears full row or column
##     * NOVA_CORE (L/T-shape 5+): detonates 3x3 blast
##     * MERIDIAN_PRISM (5-in-a-row): absorbs all orbs of swapped color (or entire board with Prism+Prism!)
## - Boss Hazard Orbs (`rift_locked`): immovable corrupted orbs purified by adjacent matches or blasts
## - Full cascading chain reactions with detailed step-by-step animation data
## - Deadlock detection & automatic valid-board Meridian Realignment shuffle
## - Deterministic RNG support for unit testing & tactical AI move evaluation

const COLS: int = 6
const ROWS: int = 5

enum OrbColor {
	SOLAR = 0,
	UMBRA = 1,
	PYRO = 2,
	VERDANT = 3,
	AZURE = 4,
	AETHER = 5, # Healing & Harmony orb
}

enum SpecialKind {
	NONE = 0,
	LINE_H = 1,
	LINE_V = 2,
	NOVA_CORE = 3,
	MERIDIAN_PRISM = 4,
}

## 2D grid indexed grid[row][col] -> Dictionary { "color": int, "special": int, "rift_locked": bool, "id": int }
var grid: Array = []
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _next_orb_id: int = 1


static func orb_color_name(c: int) -> String:
	match c:
		OrbColor.SOLAR:
			return "Solar"
		OrbColor.UMBRA:
			return "Umbra"
		OrbColor.PYRO:
			return "Pyro"
		OrbColor.VERDANT:
			return "Verdant"
		OrbColor.AZURE:
			return "Azure"
		OrbColor.AETHER:
			return "Aether"
		_:
			return "Solar"


static func orb_texture_path(c: int) -> String:
	match c:
		OrbColor.SOLAR:
			return "res://assets/art/orbs/orb_solar.png"
		OrbColor.UMBRA:
			return "res://assets/art/orbs/orb_umbra.png"
		OrbColor.PYRO:
			return "res://assets/art/orbs/orb_pyro.png"
		OrbColor.VERDANT:
			return "res://assets/art/orbs/orb_verdant.png"
		OrbColor.AZURE:
			return "res://assets/art/orbs/orb_azure.png"
		_:
			return "res://assets/art/orbs/orb_aether.png"


static func special_texture_path(sp: int) -> String:
	match sp:
		SpecialKind.LINE_H:
			return "res://assets/art/orbs/orb_special_row.png"
		SpecialKind.LINE_V:
			return "res://assets/art/orbs/orb_special_col.png"
		SpecialKind.NOVA_CORE:
			return "res://assets/art/orbs/orb_special_nova.png"
		SpecialKind.MERIDIAN_PRISM:
			return "res://assets/art/orbs/orb_special_prism.png"
		_:
			return ""


static func orb_visual_color(c: int) -> Color:
	if c == OrbColor.AETHER:
		return Color(0.98, 0.46, 0.72)
	return RpgTypes.element_color(c)


func initialize(custom_rng: RandomNumberGenerator = null, squad_elements: Array[int] = []) -> void:
	rng = custom_rng if custom_rng != null else RandomNumberGenerator.new()
	if custom_rng == null:
		rng.randomize()

	grid.clear()
	for r in range(ROWS):
		var row: Array = []
		for c in range(COLS):
			row.append(null)
		grid.append(row)

	# Fill board with zero initial auto-matches
	for r in range(ROWS):
		for c in range(COLS):
			var col_val := _pick_non_matching_color(r, c, squad_elements)
			grid[r][c] = _make_orb(col_val, SpecialKind.NONE, false)

	ensure_playable_board()


func _make_orb(color_val: int, special_val: int = SpecialKind.NONE, locked: bool = false) -> Dictionary:
	var oid := _next_orb_id
	_next_orb_id += 1
	return {
		"id": oid,
		"color": color_val,
		"special": special_val,
		"rift_locked": locked,
	}


func _pick_random_color(squad_elements: Array[int] = []) -> int:
	# Slightly favor active squad elements & keep healthy Aether healing availability (~15%)
	if rng.randf() < 0.15:
		return OrbColor.AETHER
	if not squad_elements.is_empty() and rng.randf() < 0.45:
		return squad_elements[rng.randi_range(0, squad_elements.size() - 1)]
	return rng.randi_range(0, 4)


func _pick_non_matching_color(r: int, c: int, squad_elements: Array[int] = []) -> int:
	for _attempt in range(18):
		var cand := _pick_random_color(squad_elements)
		if c >= 2 and _color_at(r, c - 1) == cand and _color_at(r, c - 2) == cand:
			continue
		if r >= 2 and _color_at(r - 1, c) == cand and _color_at(r - 2, c) == cand:
			continue
		return cand
	for fallback in range(6):
		if not (c >= 2 and _color_at(r, c - 1) == fallback and _color_at(r, c - 2) == fallback) \
				and not (r >= 2 and _color_at(r - 1, c) == fallback and _color_at(r - 2, c) == fallback):
			return fallback
	return 0


func in_bounds(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.x < COLS and pos.y >= 0 and pos.y < ROWS


func get_orb(pos: Vector2i) -> Dictionary:
	if not in_bounds(pos) or grid.is_empty():
		return {}
	var v: Variant = grid[pos.y][pos.x]
	return v if typeof(v) == TYPE_DICTIONARY else {}


func set_orb(pos: Vector2i, color_val: int, special_val: int = SpecialKind.NONE, locked: bool = false) -> void:
	if not in_bounds(pos):
		return
	grid[pos.y][pos.x] = _make_orb(color_val, special_val, locked)


func _color_at(r: int, c: int) -> int:
	if r < 0 or r >= ROWS or c < 0 or c >= COLS:
		return -1
	var cell: Variant = grid[r][c]
	if typeof(cell) != TYPE_DICTIONARY:
		return -1
	return int(cell["color"])


func are_adjacent(a: Vector2i, b: Vector2i) -> bool:
	return absi(a.x - b.x) + absi(a.y - b.y) == 1


func can_swap(a: Vector2i, b: Vector2i) -> bool:
	if not in_bounds(a) or not in_bounds(b) or not are_adjacent(a, b):
		return false
	var oa := get_orb(a)
	var ob := get_orb(b)
	if oa.is_empty() or ob.is_empty():
		return false
	# Boss Rift-Locked hazard orbs cannot be dragged directly
	if bool(oa.get("rift_locked", false)) or bool(ob.get("rift_locked", false)):
		return false
	# Swapping a Meridian Prism OR swapping two Special Orbs is ALWAYS a valid strategic combo!
	var spa := int(oa["special"])
	var spb := int(ob["special"])
	if spa == SpecialKind.MERIDIAN_PRISM or spb == SpecialKind.MERIDIAN_PRISM:
		return true
	if spa != SpecialKind.NONE and spb != SpecialKind.NONE:
		return true
	# Otherwise check if swapping creates at least one Match-3+
	_raw_swap(a, b)
	var clusters := find_match_clusters()
	_raw_swap(a, b)
	return not clusters.is_empty()


func _raw_swap(a: Vector2i, b: Vector2i) -> void:
	var tmp: Variant = grid[a.y][a.x]
	grid[a.y][a.x] = grid[b.y][b.x]
	grid[b.y][b.x] = tmp


func execute_swap(a: Vector2i, b: Vector2i, squad_elements: Array[int] = []) -> Dictionary:
	## Validates and executes a swap, resolving all special combos, Rift Hazard purifications,
	## and cascading chain reactions until the board stabilizes.
	if not can_swap(a, b):
		return {"ok": false, "reason": "Swap does not create a match or involves a Rift-Locked orb."}

	_raw_swap(a, b)
	var oa := get_orb(a)
	var ob := get_orb(b)
	var spa := int(oa["special"])
	var spb := int(ob["special"])

	var cascade_steps: Array[Dictionary] = []
	var color_totals := {0: 0, 1: 0, 2: 0, 3: 0, 4: 0, 5: 0}
	var total_cleared := 0
	var total_purified := 0
	var total_specials_triggered := 0
	var total_specials_created := 0

	# Handle direct Special-Orb Swap Combos (Meridian Prism or Special+Special) as Chain Step 1
	if spa == SpecialKind.MERIDIAN_PRISM or spb == SpecialKind.MERIDIAN_PRISM or (spa != SpecialKind.NONE and spb != SpecialKind.NONE):
		var initial_cells: Dictionary = {} # Vector2i -> true
		var combo_tag := ""
		if spa == SpecialKind.MERIDIAN_PRISM and spb == SpecialKind.MERIDIAN_PRISM:
			combo_tag = "DUAL PRISM SUPERNOVA!"
			for r in range(ROWS):
				for c in range(COLS):
					initial_cells[Vector2i(c, r)] = true
		elif spa == SpecialKind.MERIDIAN_PRISM or spb == SpecialKind.MERIDIAN_PRISM:
			combo_tag = "MERIDIAN PRISM SURGE!"
			var target_color := int(ob["color"]) if spa == SpecialKind.MERIDIAN_PRISM else int(oa["color"])
			initial_cells[a] = true
			initial_cells[b] = true
			for r in range(ROWS):
				for c in range(COLS):
					var cell := get_orb(Vector2i(c, r))
					if not cell.is_empty() and int(cell["color"]) == target_color:
						initial_cells[Vector2i(c, r)] = true
		else:
			combo_tag = "RESONANCE CORE CROSS-BLAST!"
			initial_cells[a] = true
			initial_cells[b] = true
			# Cross-clear row & column + 3x3 around target
			for c in range(COLS):
				initial_cells[Vector2i(c, b.y)] = true
			for r in range(ROWS):
				initial_cells[Vector2i(b.x, r)] = true
			for dr in range(-1, 2):
				for dc in range(-1, 2):
					var p := Vector2i(b.x + dc, b.y + dr)
					if in_bounds(p):
						initial_cells[p] = true

		var step_data := _resolve_clear_and_refill(initial_cells, [], 1, squad_elements, combo_tag)
		cascade_steps.append(step_data)
		total_cleared += int(step_data["cleared_count"])
		total_purified += int(step_data["purified_count"])
		total_specials_triggered += maxi(1, int(step_data["specials_triggered"]))
		for ck in color_totals.keys():
			color_totals[ck] = int(color_totals[ck]) + int(step_data["colors_cleared"].get(ck, 0))

	# Resolve standard matches and cascading chain reactions
	var chain_idx := cascade_steps.size()
	var safety := 0
	while safety < 24:
		safety += 1
		var clusters := find_match_clusters()
		if clusters.is_empty():
			break
		chain_idx += 1

		var to_clear: Dictionary = {}
		var spawns: Array[Dictionary] = [] # { pos: Vector2i, color: int, special: int }

		for cl in clusters:
			var cells: Array = cl["cells"]
			var c_val := int(cl["color"])
			var sp_kind := _determine_special_spawn(cl)
			var anchor_pos: Vector2i = cells[0]
			if chain_idx == 1:
				if cells.has(b):
					anchor_pos = b
				elif cells.has(a):
					anchor_pos = a
			else:
				anchor_pos = cells[int(cells.size() / 2)]

			for p in cells:
				to_clear[p] = true
			if sp_kind != SpecialKind.NONE:
				spawns.append({"pos": anchor_pos, "color": c_val, "special": sp_kind})
				total_specials_created += 1

		var step := _resolve_clear_and_refill(to_clear, spawns, chain_idx, squad_elements, "")
		cascade_steps.append(step)
		total_cleared += int(step["cleared_count"])
		total_purified += int(step["purified_count"])
		total_specials_triggered += int(step["specials_triggered"])
		for ck in color_totals.keys():
			color_totals[ck] = int(color_totals[ck]) + int(step["colors_cleared"].get(ck, 0))

	var shuffled := ensure_playable_board()

	# Count distinct offensive elemental colors matched (Solar..Azure, >= 3 orbs) for Elemental Convergence
	var distinct_offensive := 0
	for el in range(5):
		if int(color_totals[el]) >= 3:
			distinct_offensive += 1

	return {
		"ok": true,
		"swap_a": a,
		"swap_b": b,
		"total_chains": cascade_steps.size(),
		"cascade_steps": cascade_steps,
		"color_totals": color_totals,
		"total_cleared": total_cleared,
		"purified_hazards": total_purified,
		"specials_triggered": total_specials_triggered,
		"specials_created": total_specials_created,
		"elemental_convergence": distinct_offensive >= 2,
		"distinct_elements_matched": distinct_offensive,
		"reshuffled": shuffled,
		"remaining_hazards": count_rift_hazards(),
	}


func _resolve_clear_and_refill(initial_cells: Dictionary, special_spawns: Array, chain_num: int, squad_elements: Array[int], combo_tag: String) -> Dictionary:
	# Chain-detonate any Special Orbs caught inside the cleared set
	var expanded: Dictionary = initial_cells.duplicate()
	var queue: Array[Vector2i] = []
	for p in initial_cells.keys():
		queue.append(p)
	var specials_triggered := 0
	var detonated_specials: Dictionary = {}

	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front()
		var orb := get_orb(cur)
		if orb.is_empty():
			continue
		var sp := int(orb["special"])
		if sp == SpecialKind.NONE or detonated_specials.has(cur):
			continue
		detonated_specials[cur] = true
		specials_triggered += 1
		var blast_cells := _get_special_blast_cells(cur, sp, int(orb["color"]))
		for bp in blast_cells:
			if not expanded.has(bp):
				expanded[bp] = true
				queue.append(bp)

	# Purify any Rift-Locked Hazard orbs directly adjacent to matched cells OR caught in a blast!
	var purified_positions: Array[Vector2i] = []
	var adj_candidates: Dictionary = {}
	for p in expanded.keys():
		for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var np: Vector2i = p + dir
			if in_bounds(np):
				adj_candidates[np] = true
		adj_candidates[p] = true

	for hp in adj_candidates.keys():
		var h_orb := get_orb(hp)
		if not h_orb.is_empty() and bool(h_orb.get("rift_locked", false)):
			h_orb["rift_locked"] = false
			grid[hp.y][hp.x] = h_orb
			purified_positions.append(hp)
			expanded[hp] = true

	# Tally cleared colors
	var colors_cleared := {0: 0, 1: 0, 2: 0, 3: 0, 4: 0, 5: 0}
	var cleared_list: Array[Vector2i] = []
	for p in expanded.keys():
		var orb := get_orb(p)
		if orb.is_empty():
			continue
		var c_val := int(orb["color"])
		colors_cleared[c_val] = int(colors_cleared.get(c_val, 0)) + 1
		cleared_list.append(p)
		grid[p.y][p.x] = null

	# Place newly forged Special Resonance Orbs
	for sp_info in special_spawns:
		var sp_pos: Vector2i = sp_info["pos"]
		grid[sp_pos.y][sp_pos.x] = _make_orb(int(sp_info["color"]), int(sp_info["special"]), false)

	# Gravity collapse & top refill
	for c in range(COLS):
		var write_r := ROWS - 1
		for r in range(ROWS - 1, -1, -1):
			if grid[r][c] != null:
				if write_r != r:
					grid[write_r][c] = grid[r][c]
					grid[r][c] = null
				write_r -= 1
		for r in range(write_r, -1, -1):
			grid[r][c] = _make_orb(_pick_random_color(squad_elements), SpecialKind.NONE, false)

	return {
		"chain": chain_num,
		"combo_tag": combo_tag,
		"cleared_cells": cleared_list,
		"cleared_count": cleared_list.size(),
		"colors_cleared": colors_cleared,
		"specials_triggered": specials_triggered,
		"special_spawns": special_spawns.duplicate(true),
		"purified_positions": purified_positions,
		"purified_count": purified_positions.size(),
		"board_snapshot": snapshot_grid(),
	}


func _get_special_blast_cells(pos: Vector2i, sp: int, orb_color: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	match sp:
		SpecialKind.LINE_H:
			for c in range(COLS):
				out.append(Vector2i(c, pos.y))
		SpecialKind.LINE_V:
			for r in range(ROWS):
				out.append(Vector2i(pos.x, r))
		SpecialKind.NOVA_CORE:
			for dr in range(-1, 2):
				for dc in range(-1, 2):
					var p := Vector2i(pos.x + dc, pos.y + dr)
					if in_bounds(p):
						out.append(p)
		SpecialKind.MERIDIAN_PRISM:
			for r in range(ROWS):
				for c in range(COLS):
					var o := get_orb(Vector2i(c, r))
					if not o.is_empty() and int(o["color"]) == orb_color:
						out.append(Vector2i(c, r))
	return out


func find_match_clusters() -> Array[Dictionary]:
	## Detects all horizontal & vertical runs >= 3 (excluding Rift-Locked orbs) and merges intersecting
	## same-color runs into connected clusters with shape metadata for Special Orb creation.
	var h_runs: Array[Dictionary] = []
	var v_runs: Array[Dictionary] = []

	# Horizontal runs
	for r in range(ROWS):
		var c := 0
		while c < COLS:
			var o := get_orb(Vector2i(c, r))
			if o.is_empty() or bool(o.get("rift_locked", false)) or int(o["special"]) == SpecialKind.MERIDIAN_PRISM:
				c += 1
				continue
			var col_val := int(o["color"])
			var run: Array[Vector2i] = [Vector2i(c, r)]
			var nc := c + 1
			while nc < COLS:
				var no := get_orb(Vector2i(nc, r))
				if no.is_empty() or bool(no.get("rift_locked", false)) or int(no["special"]) == SpecialKind.MERIDIAN_PRISM or int(no["color"]) != col_val:
					break
				run.append(Vector2i(nc, r))
				nc += 1
			if run.size() >= 3:
				h_runs.append({"color": col_val, "cells": run, "len": run.size(), "dir": "h"})
			c = nc

	# Vertical runs
	for c in range(COLS):
		var r := 0
		while r < ROWS:
			var o := get_orb(Vector2i(c, r))
			if o.is_empty() or bool(o.get("rift_locked", false)) or int(o["special"]) == SpecialKind.MERIDIAN_PRISM:
				r += 1
				continue
			var col_val := int(o["color"])
			var run: Array[Vector2i] = [Vector2i(c, r)]
			var nr := r + 1
			while nr < ROWS:
				var no := get_orb(Vector2i(c, nr))
				if no.is_empty() or bool(no.get("rift_locked", false)) or int(no["special"]) == SpecialKind.MERIDIAN_PRISM or int(no["color"]) != col_val:
					break
				run.append(Vector2i(c, nr))
				nr += 1
			if run.size() >= 3:
				v_runs.append({"color": col_val, "cells": run, "len": run.size(), "dir": "v"})
			r = nr

	var all_runs: Array[Dictionary] = []
	all_runs.append_array(h_runs)
	all_runs.append_array(v_runs)
	if all_runs.is_empty():
		return []

	# Merge overlapping runs of the same color into clusters
	var used: Array[bool] = []
	used.resize(all_runs.size())
	used.fill(false)
	var clusters: Array[Dictionary] = []

	for i in range(all_runs.size()):
		if used[i]:
			continue
		used[i] = true
		var color_val := int(all_runs[i]["color"])
		var merged_set: Dictionary = {}
		var max_h := int(all_runs[i]["len"]) if str(all_runs[i]["dir"]) == "h" else 0
		var max_v := int(all_runs[i]["len"]) if str(all_runs[i]["dir"]) == "v" else 0
		for p in all_runs[i]["cells"]:
			merged_set[p] = true

		var grew := true
		while grew:
			grew = false
			for j in range(all_runs.size()):
				if used[j] or int(all_runs[j]["color"]) != color_val:
					continue
				var overlaps := false
				for p in all_runs[j]["cells"]:
					if merged_set.has(p):
						overlaps = true
						break
				if overlaps:
					used[j] = true
					grew = true
					for p in all_runs[j]["cells"]:
						merged_set[p] = true
					if str(all_runs[j]["dir"]) == "h":
						max_h = maxi(max_h, int(all_runs[j]["len"]))
					else:
						max_v = maxi(max_v, int(all_runs[j]["len"]))

		var cell_arr: Array[Vector2i] = []
		for p in merged_set.keys():
			cell_arr.append(p)
		clusters.append({
			"color": color_val,
			"cells": cell_arr,
			"max_h": max_h,
			"max_v": max_v,
			"is_intersection": max_h >= 3 and max_v >= 3,
		})

	return clusters


func _determine_special_spawn(cluster: Dictionary) -> int:
	var max_h := int(cluster["max_h"])
	var max_v := int(cluster["max_v"])
	if max_h >= 5 or max_v >= 5:
		return SpecialKind.MERIDIAN_PRISM
	if bool(cluster["is_intersection"]):
		return SpecialKind.NOVA_CORE
	if max_h == 4:
		return SpecialKind.LINE_H
	if max_v == 4:
		return SpecialKind.LINE_V
	return SpecialKind.NONE


func find_valid_moves() -> Array[Dictionary]:
	var moves: Array[Dictionary] = []
	for r in range(ROWS):
		for c in range(COLS):
			var p := Vector2i(c, r)
			if c + 1 < COLS:
				var pr := Vector2i(c + 1, r)
				if can_swap(p, pr):
					moves.append({"a": p, "b": pr})
			if r + 1 < ROWS:
				var pd := Vector2i(c, r + 1)
				if can_swap(p, pd):
					moves.append({"a": p, "b": pd})
	return moves


func ensure_playable_board() -> bool:
	if not find_valid_moves().is_empty():
		return false
	# Meridian Realignment: shuffle unlocked non-special colors until a valid move exists without pre-matches
	var unlocked_pos: Array[Vector2i] = []
	for r in range(ROWS):
		for c in range(COLS):
			var o := get_orb(Vector2i(c, r))
			if not o.is_empty() and not bool(o.get("rift_locked", false)):
				unlocked_pos.append(Vector2i(c, r))

	for _attempt in range(25):
		for p in unlocked_pos:
			var cur := get_orb(p)
			cur["color"] = _pick_non_matching_color(p.y, p.x)
			grid[p.y][p.x] = cur
		if not find_valid_moves().is_empty():
			return true

	# Deterministic fallback: guarantee an adjacent playable triple in row 0
	if unlocked_pos.size() >= 4:
		grid[0][0] = _make_orb(OrbColor.SOLAR, SpecialKind.NONE, false)
		grid[0][1] = _make_orb(OrbColor.SOLAR, SpecialKind.NONE, false)
		grid[0][2] = _make_orb(OrbColor.AZURE, SpecialKind.NONE, false)
		grid[0][3] = _make_orb(OrbColor.SOLAR, SpecialKind.NONE, false)
	return true


func corrupt_random_orbs(count: int) -> Array[Vector2i]:
	## Boss Phase Hazard: corrupts `count` normal unlocked orbs into Rift-Locked Hazard orbs.
	var candidates: Array[Vector2i] = []
	for r in range(ROWS):
		for c in range(COLS):
			var o := get_orb(Vector2i(c, r))
			if not o.is_empty() and not bool(o.get("rift_locked", false)) and int(o["special"]) == SpecialKind.NONE:
				candidates.append(Vector2i(c, r))
	var chosen: Array[Vector2i] = []
	for _i in range(mini(count, candidates.size())):
		var idx := rng.randi_range(0, candidates.size() - 1)
		var pos: Vector2i = candidates[idx]
		candidates.remove_at(idx)
		grid[pos.y][pos.x]["rift_locked"] = true
		chosen.append(pos)
	ensure_playable_board()
	return chosen


func clear_all_hazards() -> int:
	var cleared := 0
	for r in range(ROWS):
		for c in range(COLS):
			var o := get_orb(Vector2i(c, r))
			if not o.is_empty() and bool(o.get("rift_locked", false)):
				o["rift_locked"] = false
				grid[r][c] = o
				cleared += 1
	return cleared


func count_rift_hazards() -> int:
	var n := 0
	for r in range(ROWS):
		for c in range(COLS):
			var o := get_orb(Vector2i(c, r))
			if not o.is_empty() and bool(o.get("rift_locked", false)):
				n += 1
	return n


func convert_random_orbs_to_color(target_color: int, count: int) -> Array[Vector2i]:
	## Strategic Team Ability / Awakening Ultimate board conversion!
	var candidates: Array[Vector2i] = []
	for r in range(ROWS):
		for c in range(COLS):
			var o := get_orb(Vector2i(c, r))
			if not o.is_empty() and not bool(o.get("rift_locked", false)) and int(o["special"]) == SpecialKind.NONE and int(o["color"]) != target_color:
				candidates.append(Vector2i(c, r))
	var changed: Array[Vector2i] = []
	for _i in range(mini(count, candidates.size())):
		var idx := rng.randi_range(0, candidates.size() - 1)
		var pos: Vector2i = candidates[idx]
		candidates.remove_at(idx)
		grid[pos.y][pos.x]["color"] = target_color
		changed.append(pos)
	return changed


func evaluate_best_ai_move(preferred_elements: Array[int], need_heal: bool) -> Dictionary:
	## Scores all legal moves for smart Auto-Battle AI (favors Prisms, Specials, Hazards, Healing, and Preferred Elements).
	var moves := find_valid_moves()
	if moves.is_empty():
		return {}
	var best_move: Dictionary = moves[0]
	var best_score := -9999.0

	for mv in moves:
		var a: Vector2i = mv["a"]
		var b: Vector2i = mv["b"]
		var oa := get_orb(a)
		var ob := get_orb(b)
		var score := 10.0

		if int(oa["special"]) == SpecialKind.MERIDIAN_PRISM or int(ob["special"]) == SpecialKind.MERIDIAN_PRISM:
			score += 220.0
		elif int(oa["special"]) != SpecialKind.NONE and int(ob["special"]) != SpecialKind.NONE:
			score += 170.0
		else:
			_raw_swap(a, b)
			var clusters := find_match_clusters()
			for cl in clusters:
				var cl_cells: Array = cl["cells"]
				var cl_col := int(cl["color"])
				score += float(cl_cells.size()) * 16.0
				if cl_cells.size() >= 4:
					score += 45.0
				if bool(cl["is_intersection"]) or int(cl["max_h"]) >= 5 or int(cl["max_v"]) >= 5:
					score += 90.0
				if cl_col == OrbColor.AETHER and need_heal:
					score += 85.0
				elif preferred_elements.has(cl_col):
					score += 36.0
				# Reward purifying adjacent Rift-Locked hazards!
				for p in cl_cells:
					for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						var np: Vector2i = p + dir
						var ho := get_orb(np)
						if not ho.is_empty() and bool(ho.get("rift_locked", false)):
							score += 55.0
			_raw_swap(a, b)

		if score > best_score:
			best_score = score
			best_move = mv

	return best_move


func snapshot_grid() -> Array:
	var snap: Array = []
	for r in range(ROWS):
		var row: Array = []
		for c in range(COLS):
			var o: Variant = grid[r][c]
			row.append(o.duplicate() if typeof(o) == TYPE_DICTIONARY else {})
		snap.append(row)
	return snap
