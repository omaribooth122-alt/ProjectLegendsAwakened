extends Control
## Transparent Recruitment Probabilities, Pity Protection & Fair-Play Disclosure Modal.
## Shows live effective next-pull rates, per-character exact percentages, duplicate conversion
## rules, and confirms zero paid gambling / 100% gameplay-earned recruitment.

var banner_id: String = ""

@onready var title_label: Label = %TitleLabel
@onready var close_btn: Button = %CloseBtn
@onready var fairplay_label: Label = %FairPlayLabel
@onready var pity_summary_label: Label = %PitySummaryLabel
@onready var duplicate_rules_label: Label = %DuplicateRulesLabel
@onready var odds_list_box: VBoxContainer = %OddsListBox


func _ready() -> void:
	close_btn.pressed.connect(request_close)


func setup(params: Dictionary) -> void:
	banner_id = str(params.get("banner_id", ""))
	refresh()


func request_close() -> void:
	SceneRouter.close_modal(self)


func refresh() -> void:
	var banner := DataRegistry.get_banner(banner_id)
	if banner == null:
		return

	var ps := GameState.get_banner_pity_state(banner.id)
	var ssr_pity := int(ps["ssr_pity"])
	var sr_pity := int(ps["sr_pity"])
	var feat_guar := bool(ps["featured_guaranteed"])
	var live := SummonSystem.compute_live_rates(banner, ssr_pity, sr_pity)

	title_label.text = "TRANSPARENT ODDS — %s" % banner.display_name.to_upper()
	fairplay_label.text = "FAIR PLAY PLEDGE: 100% gameplay-earned currencies (Resonance Tickets & Campaign/Quest Astral Gems). Zero real-money purchases, zero paid loot boxes, and full open probability math."

	var feat_status := "ACTIVE (Next SSR is 100% Featured!)" if feat_guar else ("Armed (%d%% Featured share; non-featured SSR arms 100%% guarantee)" % int(round(banner.featured_ssr_share * 100.0)) if banner.enable_featured_guarantee and not banner.featured_ssr_ids.is_empty() else "Equal-weight standard archive")

	pity_summary_label.text = (
		"BASE RATES:  SSR %.2f%%  •  SR %.2f%%  •  R %.2f%%  (Total: 100.00%%)\n"
		+ "LIVE NEXT-PULL RATES:  SSR %.2f%%  •  SR %.2f%%  •  R %.2f%%\n"
		+ "SSR HARD PITY: %d / %d (Guaranteed in %d pull%s)  •  SOFT PITY: Pull %d+ (+%d%%/pull)\n"
		+ "SR+ PITY: %d / %d (Guaranteed SR+ in %d pull%s)\n"
		+ "FEATURED PROTECTION: %s"
	) % [
		banner.ssr_rate * 100.0, banner.sr_rate * 100.0, banner.r_rate * 100.0,
		float(live["ssr"]) * 100.0, float(live["sr"]) * 100.0, float(live["r"]) * 100.0,
		ssr_pity, banner.hard_pity_pulls, int(live["pulls_to_hard_pity"]), "" if int(live["pulls_to_hard_pity"]) == 1 else "s",
		banner.soft_pity_start, int(round(banner.soft_pity_step * 100.0)),
		sr_pity, banner.sr_pity_pulls, int(live["pulls_to_sr_pity"]), "" if int(live["pulls_to_sr_pity"]) == 1 else "s",
		feat_status,
	]

	duplicate_rules_label.text = (
		"DUPLICATE CONVERSION (BELOW 6★):\n"
		+ "  • SSR Duplicate -> +40 Astral Shards & +15 Starlight Echoes\n"
		+ "  • SR Duplicate  -> +25 Astral Shards & +5 Starlight Echoes\n"
		+ "  • R Duplicate   -> +15 Astral Shards & +2 Starlight Echoes\n"
		+ "MAX 6★ OVERFLOW PROTECTION:\n"
		+ "  • SSR Overflow  -> +40 Starlight Echoes + 1 Awakening Orb\n"
		+ "  • SR / R Overflow -> +15 / +6 Starlight Echoes (redeem directly in Shop)"
	)

	for c in odds_list_box.get_children():
		c.queue_free()

	var per_hero := SummonSystem.get_per_character_odds(banner, ssr_pity, sr_pity, feat_guar)
	for row in per_hero:
		var hid := str(row["hero_id"])
		var bp := DataRegistry.get_hero(hid)
		if bp == null:
			continue
		var rar := int(row["rarity"])
		var prob_pct := float(row["probability"]) * 100.0
		var is_feat := bool(row["is_featured"])
		var owned := GameState.is_hero_owned(hid)
		var col := RpgTypes.rarity_color(rar)

		var line := PanelContainer.new()
		line.add_theme_stylebox_override("panel", UiFactory.make_panel_style(UiFactory.COL_BG_ELEVATED, col if is_feat else Color(0.24, 0.30, 0.46), 2 if is_feat else 1, 12, 14, 8))
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		hb.add_child(UiFactory.make_badge(RpgTypes.rarity_name(rar), col, Color(0.05, 0.06, 0.12), 18))
		var name_txt := bp.display_name + ("  [RATE UP]" if is_feat else "") + ("  (Owned)" if owned else "")
		var nm := UiFactory.make_label(name_txt, 21, col if is_feat else Color.WHITE)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(nm)
		hb.add_child(UiFactory.make_label("%.2f%%" % prob_pct, 22, UiFactory.COL_GOLD if prob_pct >= 5.0 else UiFactory.COL_CYAN))
		line.add_child(hb)
		odds_list_box.add_child(line)
