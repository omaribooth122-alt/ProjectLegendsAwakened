class_name SummonSystem
extends RefCounted
## Deterministic-capable, transparent Astral Resonance recruitment probability & pity engine.
## Features:
## - Configurable base rates (SSR / SR / R) verified to sum to 100%
## - Soft Pity escalation starting at banner.soft_pity_start
## - Hard Pity 100% SSR guarantee at banner.hard_pity_pulls
## - SR+ Pity 100% guarantee every banner.sr_pity_pulls
## - Featured SSR 50/50 Guarantee Protection (losing a featured roll guarantees the next SSR is Featured)
## - Full duplicate conversion (Astral Shards + Starlight Echoes, plus Max-6★ Overflow double Echoes + Awakening Orb)
## - Strictly gameplay-earned currencies (Resonance Tickets & Earned Astral Gems — zero paid gambling mechanics)

const DUPLICATE_SHARDS := {
	RpgTypes.Rarity.SSR: 40,
	RpgTypes.Rarity.SR: 25,
	RpgTypes.Rarity.R: 15,
}

const DUPLICATE_ECHOES := {
	RpgTypes.Rarity.SSR: 15,
	RpgTypes.Rarity.SR: 5,
	RpgTypes.Rarity.R: 2,
}

const OVERFLOW_ECHOES := {
	RpgTypes.Rarity.SSR: 40,
	RpgTypes.Rarity.SR: 15,
	RpgTypes.Rarity.R: 6,
}


static func compute_live_rates(banner: BannerData, ssr_pity: int, sr_pity: int) -> Dictionary:
	## Computes the exact transparent probabilities for the VERY NEXT pull (pull # = ssr_pity + 1).
	var next_ssr_pull := ssr_pity + 1
	var next_sr_pull := sr_pity + 1

	var eff_ssr := banner.ssr_rate
	var soft_pity_active := false
	var hard_pity_next := false
	var sr_pity_next := false

	if next_ssr_pull >= banner.hard_pity_pulls:
		eff_ssr = 1.0
		hard_pity_next = true
	elif next_ssr_pull >= banner.soft_pity_start:
		var steps := next_ssr_pull - banner.soft_pity_start + 1
		eff_ssr = clampf(banner.ssr_rate + float(steps) * banner.soft_pity_step, banner.ssr_rate, 1.0)
		soft_pity_active = true

	var rem := maxf(0.0, 1.0 - eff_ssr)
	var eff_sr := 0.0
	var eff_r := 0.0

	if hard_pity_next:
		eff_sr = 0.0
		eff_r = 0.0
	elif next_sr_pull >= banner.sr_pity_pulls:
		eff_sr = rem
		eff_r = 0.0
		sr_pity_next = true
	else:
		var non_ssr_base := maxf(0.0001, banner.sr_rate + banner.r_rate)
		eff_sr = rem * (banner.sr_rate / non_ssr_base)
		eff_r = maxf(0.0, rem - eff_sr)

	return {
		"ssr": eff_ssr,
		"sr": eff_sr,
		"r": eff_r,
		"soft_pity_active": soft_pity_active,
		"hard_pity_next": hard_pity_next,
		"sr_pity_next": sr_pity_next,
		"pulls_to_hard_pity": maxi(1, banner.hard_pity_pulls - ssr_pity),
		"pulls_to_sr_pity": maxi(1, banner.sr_pity_pulls - sr_pity),
	}


static func get_per_character_odds(banner: BannerData, ssr_pity: int, sr_pity: int, featured_guaranteed: bool) -> Array[Dictionary]:
	## Returns exact per-character transparent drop rates for display in the Rates Inspector Modal.
	var live := compute_live_rates(banner, ssr_pity, sr_pity)
	var out: Array[Dictionary] = []

	# SSR distribution
	var ssr_rate_live: float = float(live["ssr"])
	var has_feat_ssr := not banner.featured_ssr_ids.is_empty()
	var non_feat_ssr: PackedStringArray = PackedStringArray()
	for hid in banner.pool_ssr_ids:
		if not banner.featured_ssr_ids.has(hid):
			non_feat_ssr.append(hid)

	var feat_share := 1.0 if (has_feat_ssr and (featured_guaranteed or non_feat_ssr.is_empty())) else (banner.featured_ssr_share if has_feat_ssr else 0.0)
	var non_feat_share := maxf(0.0, 1.0 - feat_share)

	for hid in banner.pool_ssr_ids:
		var is_feat := banner.featured_ssr_ids.has(hid)
		var prob := 0.0
		if is_feat:
			prob = ssr_rate_live * (feat_share / float(maxi(1, banner.featured_ssr_ids.size())))
		else:
			prob = ssr_rate_live * (non_feat_share / float(maxi(1, non_feat_ssr.size())))
		out.append({
			"hero_id": hid,
			"rarity": RpgTypes.Rarity.SSR,
			"is_featured": is_feat,
			"probability": prob,
		})

	# SR distribution
	var sr_rate_live: float = float(live["sr"])
	var has_feat_sr := not banner.featured_sr_ids.is_empty()
	var non_feat_sr: PackedStringArray = PackedStringArray()
	for hid in banner.pool_sr_ids:
		if not banner.featured_sr_ids.has(hid):
			non_feat_sr.append(hid)
	var sr_feat_share := 1.0 if (has_feat_sr and non_feat_sr.is_empty()) else (banner.featured_sr_share if has_feat_sr else 0.0)
	var sr_non_feat_share := maxf(0.0, 1.0 - sr_feat_share)

	for hid in banner.pool_sr_ids:
		var is_feat := banner.featured_sr_ids.has(hid)
		var prob := 0.0
		if is_feat:
			prob = sr_rate_live * (sr_feat_share / float(maxi(1, banner.featured_sr_ids.size())))
		else:
			prob = sr_rate_live * (sr_non_feat_share / float(maxi(1, non_feat_sr.size())))
		out.append({
			"hero_id": hid,
			"rarity": RpgTypes.Rarity.SR,
			"is_featured": is_feat,
			"probability": prob,
		})

	# R distribution (uniform across pool)
	var r_rate_live: float = float(live["r"])
	for hid in banner.pool_r_ids:
		out.append({
			"hero_id": hid,
			"rarity": RpgTypes.Rarity.R,
			"is_featured": false,
			"probability": r_rate_live / float(maxi(1, banner.pool_r_ids.size())),
		})

	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["rarity"]) != int(b["rarity"]):
			return int(a["rarity"]) > int(b["rarity"])
		if bool(a["is_featured"]) != bool(b["is_featured"]):
			return bool(a["is_featured"])
		return float(a["probability"]) > float(b["probability"])
	)
	return out


static func roll_single(banner: BannerData, pity_state: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	## Executes one pull, mutating `pity_state` ({ssr_pity, sr_pity, featured_guaranteed}) cleanly.
	var ssr_pity := int(pity_state.get("ssr_pity", 0))
	var sr_pity := int(pity_state.get("sr_pity", 0))
	var feat_guar := bool(pity_state.get("featured_guaranteed", false))

	var live := compute_live_rates(banner, ssr_pity, sr_pity)
	var roll := rng.randf()

	var rarity := RpgTypes.Rarity.R
	var pity_reason := ""

	if bool(live["hard_pity_next"]):
		rarity = RpgTypes.Rarity.SSR
		pity_reason = "HARD PITY (10/10)"
	elif roll < float(live["ssr"]):
		rarity = RpgTypes.Rarity.SSR
		if bool(live["soft_pity_active"]):
			pity_reason = "SOFT PITY BOOST"
	elif bool(live["sr_pity_next"]):
		rarity = RpgTypes.Rarity.SR
		pity_reason = "SR+ PITY (5/5)"
	elif roll < float(live["ssr"]) + float(live["sr"]):
		rarity = RpgTypes.Rarity.SR
	else:
		rarity = RpgTypes.Rarity.R

	var picked_id := ""
	var is_featured := false
	var used_featured_guarantee := false

	if rarity == RpgTypes.Rarity.SSR:
		ssr_pity = 0
		sr_pity = 0
		var has_feat := not banner.featured_ssr_ids.is_empty()
		var non_feat: PackedStringArray = PackedStringArray()
		for hid in banner.pool_ssr_ids:
			if not banner.featured_ssr_ids.has(hid):
				non_feat.append(hid)

		var pick_featured := false
		if has_feat:
			if feat_guar or non_feat.is_empty():
				pick_featured = true
				used_featured_guarantee = feat_guar
			else:
				pick_featured = rng.randf() < banner.featured_ssr_share

		if pick_featured:
			picked_id = banner.featured_ssr_ids[rng.randi_range(0, banner.featured_ssr_ids.size() - 1)]
			is_featured = true
			feat_guar = false
			if used_featured_guarantee:
				pity_reason = (pity_reason + " • " if not pity_reason.is_empty() else "") + "FEATURED GUARANTEE"
		else:
			picked_id = non_feat[rng.randi_range(0, non_feat.size() - 1)] if not non_feat.is_empty() else banner.pool_ssr_ids[rng.randi_range(0, banner.pool_ssr_ids.size() - 1)]
			is_featured = banner.featured_ssr_ids.has(picked_id)
			if banner.enable_featured_guarantee and has_feat and not is_featured:
				feat_guar = true
	elif rarity == RpgTypes.Rarity.SR:
		ssr_pity += 1
		sr_pity = 0
		var has_feat_sr := not banner.featured_sr_ids.is_empty()
		var non_feat_sr: PackedStringArray = PackedStringArray()
		for hid in banner.pool_sr_ids:
			if not banner.featured_sr_ids.has(hid):
				non_feat_sr.append(hid)
		if has_feat_sr and (non_feat_sr.is_empty() or rng.randf() < banner.featured_sr_share):
			picked_id = banner.featured_sr_ids[rng.randi_range(0, banner.featured_sr_ids.size() - 1)]
			is_featured = true
		else:
			picked_id = non_feat_sr[rng.randi_range(0, non_feat_sr.size() - 1)] if not non_feat_sr.is_empty() else banner.pool_sr_ids[rng.randi_range(0, banner.pool_sr_ids.size() - 1)]
			is_featured = banner.featured_sr_ids.has(picked_id)
	else:
		ssr_pity += 1
		sr_pity += 1
		picked_id = banner.pool_r_ids[rng.randi_range(0, banner.pool_r_ids.size() - 1)]

	pity_state["ssr_pity"] = ssr_pity
	pity_state["sr_pity"] = sr_pity
	pity_state["featured_guaranteed"] = feat_guar

	return {
		"hero_id": picked_id,
		"rarity": rarity,
		"is_featured": is_featured,
		"pity_triggered": not pity_reason.is_empty(),
		"pity_reason": pity_reason,
		"used_featured_guarantee": used_featured_guarantee,
	}


static func compute_duplicate_conversion(rarity: int, already_max_awakened: bool) -> Dictionary:
	if already_max_awakened:
		return {
			"is_overflow": true,
			"shards": 0,
			"echoes": int(OVERFLOW_ECHOES.get(rarity, 6)),
			"awakening_orbs": 1 if rarity == RpgTypes.Rarity.SSR else 0,
		}
	return {
		"is_overflow": false,
		"shards": int(DUPLICATE_SHARDS.get(rarity, 15)),
		"echoes": int(DUPLICATE_ECHOES.get(rarity, 2)),
		"awakening_orbs": 0,
	}
