class_name OrbBoardView
extends PanelContainer
## Interactive 6x5 Touch/Swipe & Tap-to-Swap Energy-Orb Board Widget.
## Renders glowing elemental orbs, Special Resonance Core overlays, Boss Rift-Locked hazards,
## smooth swap/bounce/cascade burst animations, and hint highlights.

signal swap_requested(pos_a: Vector2i, pos_b: Vector2i)

const DRAG_THRESHOLD_PX: float = 34.0

var board: OrbBoard = null
var input_locked: bool = false

var _grid_box: GridContainer = null
var _cells: Array = [] # [row][col] -> Dictionary { panel, base_tex, special_tex, hazard_tex, select_ring }
var _selected_pos: Vector2i = Vector2i(-1, -1)
var _drag_origin: Vector2i = Vector2i(-1, -1)
var _drag_start_px: Vector2 = Vector2.ZERO
var _is_dragging: bool = false
var _active_touch_index: int = -1
var _hint_cells: Array[Vector2i] = []


func _ready() -> void:
	add_theme_stylebox_override("panel", UiFactory.make_panel_style(Color(0.04, 0.06, 0.13, 0.94), Color(0.36, 0.50, 0.82, 0.92), 3, 20, 14, 14))
	_build_grid_nodes()
	GameEvents.settings_changed.connect(_on_settings_changed)


func _on_settings_changed() -> void:
	if board != null:
		render_snapshot(board.snapshot_grid())


func _load_tex(path: String) -> Texture2D:
	if path.is_empty():
		return null
	return MemoryManager.get_texture(path)


func _build_grid_nodes() -> void:
	for c in get_children():
		c.queue_free()
	_grid_box = GridContainer.new()
	_grid_box.columns = OrbBoard.COLS
	_grid_box.add_theme_constant_override("h_separation", 8)
	_grid_box.add_theme_constant_override("v_separation", 8)
	_grid_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_grid_box)

	_cells.clear()
	for r in range(OrbBoard.ROWS):
		var row_arr: Array = []
		for c in range(OrbBoard.COLS):
			var cell := PanelContainer.new()
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cell.size_flags_vertical = Control.SIZE_EXPAND_FILL
			cell.custom_minimum_size = Vector2(124, 114)
			cell.mouse_filter = Control.MOUSE_FILTER_STOP
			cell.add_theme_stylebox_override("panel", UiFactory.make_panel_style(Color(0.08, 0.11, 0.22, 0.88), Color(0.20, 0.28, 0.48, 0.72), 2, 14, 6, 6))

			var stack := Control.new()
			stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cell.add_child(stack)

			var base_tex := TextureRect.new()
			base_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			base_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			base_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			base_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
			stack.add_child(base_tex)

			var special_tex := TextureRect.new()
			special_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			special_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			special_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			special_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
			stack.add_child(special_tex)

			var hazard_tex := TextureRect.new()
			hazard_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			hazard_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			hazard_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			hazard_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hazard_tex.texture = _load_tex("res://assets/art/orbs/orb_hazard_rift.png")
			hazard_tex.visible = false
			stack.add_child(hazard_tex)

			# Accessibility Colorblind Symbol Badge (S / U / P / V / A / +)
			var cb_lbl := Label.new()
			cb_lbl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
			cb_lbl.offset_left = -36.0
			cb_lbl.offset_top = -32.0
			cb_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			cb_lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			cb_lbl.add_theme_font_size_override("font_size", 22)
			cb_lbl.add_theme_color_override("font_color", Color.WHITE)
			cb_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.08, 1.0))
			cb_lbl.add_theme_constant_override("outline_size", 5)
			cb_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cb_lbl.visible = false
			stack.add_child(cb_lbl)

			var pos := Vector2i(c, r)
			cell.gui_input.connect(func(ev: InputEvent) -> void: _on_cell_gui_input(pos, ev))
			_grid_box.add_child(cell)
			row_arr.append({
				"panel": cell,
				"base_tex": base_tex,
				"special_tex": special_tex,
				"hazard_tex": hazard_tex,
				"cb_lbl": cb_lbl,
			})
		_cells.append(row_arr)


func bind_board(orb_board: OrbBoard) -> void:
	board = orb_board
	_selected_pos = Vector2i(-1, -1)
	_hint_cells.clear()
	render_snapshot(board.snapshot_grid())


func render_snapshot(snapshot: Array) -> void:
	if _cells.is_empty() or snapshot.is_empty():
		return
	for r in range(mini(OrbBoard.ROWS, snapshot.size())):
		for c in range(mini(OrbBoard.COLS, snapshot[r].size())):
			var info: Dictionary = snapshot[r][c]
			var cell_ui: Dictionary = _cells[r][c]
			var panel: PanelContainer = cell_ui["panel"]
			var base_tex: TextureRect = cell_ui["base_tex"]
			var special_tex: TextureRect = cell_ui["special_tex"]
			var hazard_tex: TextureRect = cell_ui["hazard_tex"]
			var cb_lbl: Label = cell_ui["cb_lbl"]

			panel.modulate = Color.WHITE
			panel.scale = Vector2.ONE
			if info.is_empty():
				base_tex.texture = null
				special_tex.texture = null
				hazard_tex.visible = false
				cb_lbl.visible = false
				continue

			var col_val := int(info.get("color", 0))
			var sp_val := int(info.get("special", 0))
			var locked := bool(info.get("rift_locked", false))

			if sp_val == OrbBoard.SpecialKind.MERIDIAN_PRISM:
				base_tex.texture = _load_tex(OrbBoard.special_texture_path(sp_val))
				special_tex.texture = null
			else:
				base_tex.texture = _load_tex(OrbBoard.orb_texture_path(col_val))
				special_tex.texture = _load_tex(OrbBoard.special_texture_path(sp_val))
			hazard_tex.visible = locked

			var show_cb := PlatformManager.is_colorblind_symbols_enabled()
			cb_lbl.visible = show_cb
			if show_cb:
				cb_lbl.text = "★" if sp_val == OrbBoard.SpecialKind.MERIDIAN_PRISM else _orb_accessibility_symbol(col_val)

			var pos := Vector2i(c, r)
			var is_sel := (pos == _selected_pos)
			var is_hint := _hint_cells.has(pos)
			var border := UiFactory.COL_GOLD if is_sel else (UiFactory.COL_EMERALD if is_hint else (Color(0.86, 0.30, 1.0) if locked else Color(0.20, 0.28, 0.48, 0.72)))
			var bg := Color(0.18, 0.22, 0.38, 0.96) if is_sel else (Color(0.10, 0.24, 0.22, 0.94) if is_hint else Color(0.08, 0.11, 0.22, 0.88))
			panel.add_theme_stylebox_override("panel", UiFactory.make_panel_style(bg, border, 4 if (is_sel or is_hint) else 2, 14, 6, 6))


func show_hint() -> void:
	if board == null or input_locked:
		return
	var moves := board.find_valid_moves()
	if moves.is_empty():
		return
	var mv: Dictionary = moves[0]
	_hint_cells = [mv["a"], mv["b"]]
	render_snapshot(board.snapshot_grid())
	for p in _hint_cells:
		var panel: PanelContainer = _cells[p.y][p.x]["panel"]
		panel.pivot_offset = panel.size * 0.5
		var tw := create_tween()
		tw.tween_property(panel, "scale", Vector2(1.10, 1.10), 0.14)
		tw.tween_property(panel, "scale", Vector2.ONE, 0.14)


func play_invalid_swap(a: Vector2i, b: Vector2i) -> void:
	if not board.in_bounds(a) or not board.in_bounds(b):
		return
	var pa: PanelContainer = _cells[a.y][a.x]["panel"]
	var pb: PanelContainer = _cells[b.y][b.x]["panel"]
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(pa, "modulate", Color(1.0, 0.45, 0.45), 0.08)
	tw.tween_property(pb, "modulate", Color(1.0, 0.45, 0.45), 0.08)
	tw.chain().set_parallel(true)
	tw.tween_property(pa, "modulate", Color.WHITE, 0.12)
	tw.tween_property(pb, "modulate", Color.WHITE, 0.12)


func animate_cascade_step(step: Dictionary, speed_scale: float = 1.0) -> void:
	var cleared: Array = step.get("cleared_cells", [])
	var tw := create_tween()
	tw.set_parallel(true)
	for p_var in cleared:
		var p: Vector2i = p_var
		if p.y >= 0 and p.y < _cells.size() and p.x >= 0 and p.x < _cells[p.y].size():
			var panel: PanelContainer = _cells[p.y][p.x]["panel"]
			panel.pivot_offset = panel.size * 0.5
			tw.tween_property(panel, "scale", Vector2(1.20, 1.20), 0.10 / speed_scale)
			tw.tween_property(panel, "modulate", Color(1.4, 1.35, 1.2, 0.15), 0.16 / speed_scale)
	await tw.finished
	render_snapshot(step.get("board_snapshot", board.snapshot_grid()))
	await get_tree().create_timer(0.12 / speed_scale).timeout


func highlight_cells(positions: Array[Vector2i], glow_col: Color) -> void:
	for p in positions:
		if p.y >= 0 and p.y < _cells.size() and p.x >= 0 and p.x < _cells[p.y].size():
			var panel: PanelContainer = _cells[p.y][p.x]["panel"]
			panel.pivot_offset = panel.size * 0.5
			var tw := create_tween()
			tw.tween_property(panel, "modulate", glow_col, 0.12)
			tw.tween_property(panel, "modulate", Color.WHITE, 0.24)


func _orb_accessibility_symbol(col_val: int) -> String:
	match col_val:
		OrbBoard.OrbColor.SOLAR:
			return "S"
		OrbBoard.OrbColor.UMBRA:
			return "U"
		OrbBoard.OrbColor.PYRO:
			return "P"
		OrbBoard.OrbColor.VERDANT:
			return "V"
		OrbBoard.OrbColor.AZURE:
			return "A"
		OrbBoard.OrbColor.AETHER:
			return "+"
		_:
			return "?"


func _on_cell_gui_input(pos: Vector2i, event: InputEvent) -> void:
	if input_locked or board == null:
		return

	var cell_panel: Control = _cells[pos.y][pos.x]["panel"]

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		var g_pos := cell_panel.get_global_transform_with_canvas() * st.position
		if st.pressed:
			if _active_touch_index == -1:
				_active_touch_index = st.index
				_handle_press_start(pos, g_pos)
		elif st.index == _active_touch_index:
			_active_touch_index = -1
			_is_dragging = false
		return
	if event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if _is_dragging and sd.index == _active_touch_index:
			var g_pos := cell_panel.get_global_transform_with_canvas() * sd.position
			_check_drag_swap(g_pos)
		return

	# Deduplicate emulated mouse events generated by mobile touch drivers
	if event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseMotion and event.device == InputEvent.DEVICE_ID_EMULATION:
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			_handle_press_start(pos, mb.global_position)
		else:
			_is_dragging = false
	elif event is InputEventMouseMotion and _is_dragging:
		var mm := event as InputEventMouseMotion
		_check_drag_swap(mm.global_position)


func _handle_press_start(pos: Vector2i, global_pos: Vector2) -> void:
	_hint_cells.clear()
	_drag_origin = pos
	_drag_start_px = global_pos
	_is_dragging = true

	if _selected_pos == Vector2i(-1, -1):
		_selected_pos = pos
		AudioManager.play_sfx("ui_tap", true)
		PlatformManager.trigger_haptic("tap")
		render_snapshot(board.snapshot_grid())
	elif _selected_pos == pos:
		_selected_pos = Vector2i(-1, -1)
		render_snapshot(board.snapshot_grid())
	elif board.are_adjacent(_selected_pos, pos):
		var a := _selected_pos
		_selected_pos = Vector2i(-1, -1)
		_is_dragging = false
		_active_touch_index = -1
		PlatformManager.trigger_haptic("confirm")
		render_snapshot(board.snapshot_grid())
		swap_requested.emit(a, pos)
	else:
		_selected_pos = pos
		AudioManager.play_sfx("ui_tap", true)
		PlatformManager.trigger_haptic("tap")
		render_snapshot(board.snapshot_grid())


func _check_drag_swap(current_pos: Vector2) -> void:
	if not _is_dragging or _drag_origin == Vector2i(-1, -1):
		return
	var delta := current_pos - _drag_start_px
	var thresh := PlatformManager.get_touch_drag_threshold_px()
	if delta.length() < thresh:
		return
	var dir := Vector2i.ZERO
	if absf(delta.x) > absf(delta.y):
		dir = Vector2i(1, 0) if delta.x > 0.0 else Vector2i(-1, 0)
	else:
		dir = Vector2i(0, 1) if delta.y > 0.0 else Vector2i(0, -1)
	var target := _drag_origin + dir
	_is_dragging = false
	_active_touch_index = -1
	_selected_pos = Vector2i(-1, -1)
	if board.in_bounds(target):
		PlatformManager.trigger_haptic("confirm")
		render_snapshot(board.snapshot_grid())
		swap_requested.emit(_drag_origin, target)
