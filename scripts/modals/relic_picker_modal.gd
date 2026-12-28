extends Control
## Astral Relic Armory & Forge Modal: equip/unequip relics for a slot and enhance (+0 -> +10).

var hero_id: String = ""
var slot_enum: int = RpgTypes.RelicSlot.WEAPON

@onready var title_label: Label = %TitleLabel
@onready var resource_label: Label = %ResourceLabel
@onready var close_btn: Button = %CloseBtn
@onready var unequip_btn: Button = %UnequipBtn
@onready var relic_list_box: VBoxContainer = %RelicListBox


func _ready() -> void:
	close_btn.pressed.connect(request_close)
	unequip_btn.pressed.connect(_on_unequip)
	GameEvents.relic_inventory_changed.connect(refresh)
	GameEvents.currencies_changed.connect(refresh)


func setup(params: Dictionary) -> void:
	hero_id = str(params.get("hero_id", ""))
	slot_enum = int(params.get("slot", RpgTypes.RelicSlot.WEAPON))
	refresh()


func request_close() -> void:
	SceneRouter.close_modal(self)


func refresh() -> void:
	title_label.text = "ASTRAL RELIC FORGE — %s" % RpgTypes.relic_slot_name(slot_enum).to_upper()
	resource_label.text = "GOLD: %d   •   RELIC DUST: %d" % [GameState.gold, GameState.get_item_count("relic_dust")]

	for c in relic_list_box.get_children():
		c.queue_free()

	var relics := GameState.get_relics_for_slot(slot_enum)
	if relics.is_empty():
		relic_list_box.add_child(UiFactory.make_label("No %s Relics owned yet. Earn relics in Campaign Stages, Astral Trials, or the Supply Shop!" % RpgTypes.relic_slot_name(slot_enum), 23, UiFactory.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, true))
		return

	for r_inst in relics:
		var uid := str(r_inst["uid"])
		var r_data := DataRegistry.get_relic(str(r_inst["relic_id"]))
		var lvl := int(r_inst["level"])
		var holder := str(r_inst.get("equipped_by", ""))
		var col := RpgTypes.relic_rarity_color(r_data.rarity)
		var is_here := (holder == hero_id)

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UiFactory.make_panel_style(UiFactory.COL_BG_ELEVATED, UiFactory.COL_EMERALD if is_here else col, 3 if is_here else 2, 16, 14, 12))

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 8)

		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 12)
		top.add_child(UiFactory.make_portrait_frame(r_data.icon_path, col, Vector2(88, 88), false))

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_child(UiFactory.make_label("[%s] %s +%d" % [RpgTypes.relic_rarity_name(r_data.rarity), r_data.display_name, lvl], 24, col))
		var bon := r_data.compute_bonuses(lvl)
		info.add_child(UiFactory.make_label(_fmt_bonuses(bon), 20, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, true))
		if not holder.is_empty():
			var h_bp := DataRegistry.get_hero(holder)
			var h_name := h_bp.display_name if h_bp != null else holder
			info.add_child(UiFactory.make_label("Equipped by: %s" % h_name, 19, UiFactory.COL_EMERALD if is_here else UiFactory.COL_GOLD))
		top.add_child(info)
		vb.add_child(top)

		var btns := HBoxContainer.new()
		btns.add_theme_constant_override("separation", 12)

		var eq_btn := Button.new()
		eq_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		eq_btn.custom_minimum_size = Vector2(0, 66)
		eq_btn.add_theme_font_size_override("font_size", 21)
		if is_here:
			eq_btn.text = "EQUIPPED ✓"
			eq_btn.disabled = true
		else:
			eq_btn.text = "EQUIP" if holder.is_empty() else "SWAP & EQUIP"
			UiFactory.style_action_button(eq_btn, UiFactory.COL_EMERALD, true)
			eq_btn.pressed.connect(func() -> void:
				if GameState.equip_relic(hero_id, uid):
					AudioManager.play_sfx("ui_confirm", true)
					GameEvents.emit_toast("Equipped %s +%d!" % [r_data.display_name, lvl], UiFactory.COL_EMERALD)
			)
		btns.add_child(eq_btn)

		var enh_btn := Button.new()
		enh_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		enh_btn.custom_minimum_size = Vector2(0, 66)
		enh_btn.add_theme_font_size_override("font_size", 20)
		if lvl >= GameState.MAX_RELIC_LEVEL:
			enh_btn.text = "MAX (+%d)" % GameState.MAX_RELIC_LEVEL
			enh_btn.disabled = true
		else:
			var cost := r_data.get_enhance_cost(lvl)
			enh_btn.text = "ENHANCE +%d (%dG • %d Dust)" % [lvl + 1, int(cost["gold"]), int(cost["relic_dust"])]
			UiFactory.style_action_button(enh_btn, UiFactory.COL_GOLD, true)
			enh_btn.pressed.connect(func() -> void:
				var r := GameState.enhance_relic(uid)
				if bool(r["ok"]):
					AudioManager.play_sfx("level_up", true)
					GameEvents.emit_toast("Enhanced %s to +%d!" % [r_data.display_name, int(r["new_level"])], UiFactory.COL_GOLD)
				else:
					AudioManager.play_sfx("ui_error", true)
					GameEvents.emit_toast(str(r["reason"]), UiFactory.COL_CRIMSON)
			)
		btns.add_child(enh_btn)
		vb.add_child(btns)

		card.add_child(vb)
		relic_list_box.add_child(card)


func _on_unequip() -> void:
	if GameState.unequip_relic(hero_id, slot_enum):
		AudioManager.play_sfx("ui_back", true)
		GameEvents.emit_toast("Relic unequipped.", UiFactory.COL_CYAN)
		refresh()


func _fmt_bonuses(bon: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if int(bon["hp"]) > 0:
		parts.append("HP +%d" % int(bon["hp"]))
	if int(bon["atk"]) > 0:
		parts.append("ATK +%d" % int(bon["atk"]))
	if int(bon["def"]) > 0:
		parts.append("DEF +%d" % int(bon["def"]))
	if int(bon["spd"]) > 0:
		parts.append("SPD +%d" % int(bon["spd"]))
	if float(bon["crit_rate"]) > 0.001:
		parts.append("CRIT +%d%%" % int(round(float(bon["crit_rate"]) * 100.0)))
	if float(bon["crit_dmg"]) > 0.001:
		parts.append("CDMG +%d%%" % int(round(float(bon["crit_dmg"]) * 100.0)))
	return "  •  ".join(parts)
