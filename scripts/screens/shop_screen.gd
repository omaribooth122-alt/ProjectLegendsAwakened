extends Control
## Quartermaster Supply Shop allowing real Gold & Rift Token exchanges for materials, tonics, relics, and shards.

@onready var wallet_label: Label = %WalletLabel
@onready var inventory_label: Label = %InventoryLabel
@onready var shop_list_box: VBoxContainer = %ShopListBox


func _ready() -> void:
	GameEvents.currencies_changed.connect(refresh)
	GameEvents.inventory_changed.connect(refresh)
	GameEvents.shop_purchased.connect(func(_id: String) -> void: refresh())
	refresh()


func setup(_params: Dictionary) -> void:
	refresh()


func refresh() -> void:
	wallet_label.text = "GOLD: %d  •  RIFT: %d  •  ECHOES: %d  •  TICKETS: %d" % [
		GameState.gold, GameState.rift_tokens, GameState.starlight_echoes, GameState.get_item_count("summon_ticket")
	]
	inventory_label.text = "BAG:  Tomes %d  |  Dust %d  |  Scrolls %d  |  Orbs %d  |  Tonics %d" % [
		GameState.get_item_count("exp_tome"),
		GameState.get_item_count("relic_dust"),
		GameState.get_item_count("skill_scroll"),
		GameState.get_item_count("awakening_orb"),
		GameState.get_item_count("stamina_potion"),
	]

	for c in shop_list_box.get_children():
		c.queue_free()

	for item in DataRegistry.shop_item_list:
		var rem := GameState.get_shop_remaining_stock(item.id)
		var sold_out := item.stock_limit > 0 and rem <= 0
		var cur_col := UiFactory.COL_GOLD if item.currency == "gold" else (Color(0.95, 0.56, 1.0) if item.currency == "echoes" else Color(0.76, 0.44, 0.98))

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UiFactory.make_panel_style(UiFactory.COL_BG_CARD, cur_col if not sold_out else Color(0.24, 0.28, 0.36), 2, 16, 16, 14))

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 16)
		hb.add_child(UiFactory.make_portrait_frame(item.icon_path, cur_col, Vector2(104, 104), false))

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.alignment = BoxContainer.ALIGNMENT_CENTER
		info.add_theme_constant_override("separation", 4)
		info.add_child(UiFactory.make_label(item.display_name, 25, Color.WHITE))
		info.add_child(UiFactory.make_label(item.description, 20, UiFactory.COL_MUTED, HORIZONTAL_ALIGNMENT_LEFT, true))
		var stock_txt := "Stock: %d / %d" % [rem, item.stock_limit] if item.stock_limit > 0 else "Unlimited Stock"
		info.add_child(UiFactory.make_label(stock_txt, 19, UiFactory.COL_CYAN))
		hb.add_child(info)

		var buy_btn := Button.new()
		buy_btn.custom_minimum_size = Vector2(220, 84)
		buy_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		buy_btn.add_theme_font_size_override("font_size", 21)
		var cur_tag := "Gold" if item.currency == "gold" else ("Echoes" if item.currency == "echoes" else ("Rift" if item.currency == "rift_tokens" else "Gems"))
		if sold_out:
			buy_btn.text = "SOLD OUT"
			buy_btn.disabled = true
		else:
			buy_btn.text = "EXCHANGE\n%d %s" % [item.price, cur_tag]
			UiFactory.style_action_button(buy_btn, cur_col, item.currency == "gold" or item.currency == "echoes")
			buy_btn.pressed.connect(func() -> void:
				var res := GameState.buy_shop_item(item.id)
				if bool(res["ok"]):
					AudioManager.play_sfx("ui_confirm", true)
					GameEvents.emit_toast("Purchased %s!" % item.display_name, UiFactory.COL_EMERALD)
				else:
					AudioManager.play_sfx("ui_error", true)
					GameEvents.emit_toast(str(res["reason"]), UiFactory.COL_CRIMSON)
			)
		hb.add_child(buy_btn)
		card.add_child(hb)
		shop_list_box.add_child(card)
