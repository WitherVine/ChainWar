class_name CardLibrary
extends RefCounted
## 生成 26 张同色 + 1 鬼牌；按点数分配即时/结算效果；支持费用体系与双效果。


static func build_deck_for_side(player_is_red: bool) -> Array[PlayingCard]:
	var cards: Array[PlayingCard] = []
	var suits: Array[int] = []
	if player_is_red:
		suits.assign([CardConstants.Suit.HEART, CardConstants.Suit.DIAMOND])
	else:
		suits.assign([CardConstants.Suit.SPADE, CardConstants.Suit.CLUB])
	for s in suits:
		for r in range(1, 14):
			cards.append(_make_pip_card(r, s))
	cards.append(_make_joker("joker"))
	_assign_default_effects(cards, player_is_red)
	return cards


static func build_deck_with_config(player_is_red: bool, config: DeckConfig) -> Array[PlayingCard]:
	var cards: Array[PlayingCard] = []
	var suits: Array[int] = []
	if player_is_red:
		suits.assign([CardConstants.Suit.HEART, CardConstants.Suit.DIAMOND])
	else:
		suits.assign([CardConstants.Suit.SPADE, CardConstants.Suit.CLUB])
	for s in suits:
		for r in range(1, 14):
			var c := _make_pip_card(r, s)
			var effect_ids := config.get_entries(s, r)
			if effect_ids.size() == 1:
				_apply_catalog_effect(c, effect_ids[0])
			elif effect_ids.size() >= 2:
				var e1 := EffectCatalog.get_effect_by_id(effect_ids[0])
				var e2 := EffectCatalog.get_effect_by_id(effect_ids[1])
				EffectCatalog.apply_effect_to_card(c, e1)
				EffectCatalog.apply_effect_to_card(c, e2)
				c.effect_text = "%s\n%s" % [e1.get("name", ""), e2.get("name", "")]
				c.description = "%s；%s" % [EffectCatalog.format_description(e1), EffectCatalog.format_description(e2)]
			cards.append(c)
	cards.append(_make_joker("joker"))
	return cards


static func validate_deck_config(config: DeckConfig, player_is_red: bool) -> String:
	var suits: Array[int] = []
	if player_is_red:
		suits.assign([CardConstants.Suit.HEART, CardConstants.Suit.DIAMOND])
	else:
		suits.assign([CardConstants.Suit.SPADE, CardConstants.Suit.CLUB])
	for s in suits:
		for r in range(1, 14):
			var ids := config.get_entries(s, r)
			if ids.is_empty():
				return "未完成配卡：%s 缺效果" % DeckConfig.make_label(s, r)
			if ids.size() > 2:
				return "%s：最多2个效果" % DeckConfig.make_label(s, r)
			var total_cost := 0
			for eid in ids:
				total_cost += EffectCatalog.get_effect_cost(eid)
			if total_cost > r:
				return "%s：总费用(%d) > 点数(%d)" % [DeckConfig.make_label(s, r), total_cost, r]

			var archetypes: Dictionary = {}
			var power_count := 0
			var core_count := 0
			for eid in ids:
				var g := EffectCatalog.get_type_group(eid)
				if archetypes.has(g):
					return "%s：重复类型 %s" % [DeckConfig.make_label(s, r), g]
				archetypes[g] = true
				if EffectCatalog.is_power_effect(eid):
					power_count += 1
				if EffectCatalog.is_core_buff(eid):
					core_count += 1

			if power_count > 1:
				return "%s：强力效果最多1个" % DeckConfig.make_label(s, r)
			if core_count > 1:
				return "%s：核心BUFF最多1个" % DeckConfig.make_label(s, r)

			# 流派检查
			var arch_keys: Array[String] = []
			for eid in ids:
				arch_keys.append(EffectCatalog.get_effect_archetype(eid))
			var uniq_arch: Dictionary = {}
			for a in arch_keys:
				uniq_arch[a] = true
			if uniq_arch.keys().size() > 2:
				return "%s：流派最多2个" % DeckConfig.make_label(s, r)

			# 同费用不重复
			var costs_seen: Dictionary = {}
			for eid in ids:
				var cst := EffectCatalog.get_effect_cost(eid)
				if costs_seen.has(cst):
					return "%s：费用%d重复" % [DeckConfig.make_label(s, r), cst]
				costs_seen[cst] = true

	return ""


# ──── 默认效果分配（按点数区间阶梯式，保证可玩性） ────
# 低点数(1-2)：廉价即时效果，开局必有用
# 中低点数(3-5)：反制 / 廉价结算，引入策略
# 中点数(6-9)：单效果结算，战术深度
# 高点数(10-13)：双效果组合，强力终结

static func _assign_default_effects(cards: Array[PlayingCard], player_is_red: bool) -> void:
	var by_rank: Array[Array] = []
	for _i in range(14):
		by_rank.append([])

	for c in cards:
		if c.is_joker:
			continue
		by_rank[c.rank].append(c)

	_assign_rank_batch(by_rank[1], ["ins_shield_2", "ins_heal_1"])
	_assign_rank_batch(by_rank[2], ["ins_shield_4", "ins_heal_2"])
	_assign_rank_batch(by_rank[3], ["cnt_dmg_3", "ins_over_1"])
	_assign_rank_batch(by_rank[4], ["set_dmg_3x1", "set_shd_4x1"])
	_assign_rank_batch(by_rank[5], ["set_regen_3", "set_fortify_1"])
	_assign_rank_batch(by_rank[6], ["set_dmg_3x2", "set_shd_5x1"])
	_assign_rank_batch(by_rank[7], ["set_vuln_1", "set_weak_1"])
	_assign_rank_batch(by_rank[8], ["set_dmg_4x2", "set_shd_4x2"])
	_assign_rank_batch(by_rank[9], ["set_poison_4", "set_bleed_1"])

	_assign_dual_by_ids(by_rank[10], [
		["set_dmg_5x2", "ins_shield_2"],
		["set_shd_5x2", "ins_heal_1"],
	])
	_assign_dual_by_ids(by_rank[11], [
		["set_pierce_1", "ins_over_1"],
		["set_power_1", "ins_shield_2"],
	])
	_assign_dual_by_ids(by_rank[12], [
		["set_berserk_1", "set_dmg_3x2"],
		["set_immune_1", "set_shd_4x2"],
	])
	_assign_dual_by_ids(by_rank[13], [
		["set_dmg_4x3", "ins_over_1"],
		["set_shd_5x3", "ins_heal_2"],
	])


static func _assign_rank_batch(batch: Array, id_pool: Array[String]) -> void:
	var idx := 0
	for c: PlayingCard in batch:
		var eid: String = id_pool[idx % id_pool.size()]
		_apply_catalog_effect(c, eid)
		idx += 1


static func _assign_dual_by_ids(batch: Array, pairs: Array) -> void:
	var idx := 0
	for c: PlayingCard in batch:
		var pair: Array = pairs[idx % pairs.size()]
		var eid1: String = pair[0]
		var eid2: String = pair[1]
		var e1 := EffectCatalog.get_effect_by_id(eid1)
		var e2 := EffectCatalog.get_effect_by_id(eid2)
		EffectCatalog.apply_effect_to_card(c, e1)
		EffectCatalog.apply_effect_to_card(c, e2)
		c.effect_text = "%s\n%s" % [e1.get("name", ""), e2.get("name", "")]
		c.description = "%s；%s" % [EffectCatalog.format_description(e1), EffectCatalog.format_description(e2)]
		idx += 1


# ──── 辅助 ────

static func _apply_catalog_effect(card: PlayingCard, eid: String) -> void:
	var entry := EffectCatalog.get_effect_by_id(eid)
	if entry:
		EffectCatalog.apply_effect_to_card(card, entry)
		card.effect_text = entry.get("name", "")
		card.description = EffectCatalog.format_description(entry)
	elif card.effect_text.is_empty():
		card.effect_text = "—"


static func _make_joker(jid: String) -> PlayingCard:
	var c := PlayingCard.new()
	c.id = jid
	c.is_joker = true
	c.rank = 0
	c.suit = CardConstants.Suit.JOKER
	c.display_name = "鬼牌"
	c.description = "可当任意点数、任意花色打出。"
	c.effect_text = "万能接龙"
	c.instant_kind = CardConstants.InstantKind.NONE
	c.settlement_kind = CardConstants.SettlementKind.SPECIAL
	c.settle_special_id = "energy1"
	return c


static func _make_pip_card(rank: int, suit: int) -> PlayingCard:
	var c := PlayingCard.new()
	c.rank = rank
	c.suit = suit
	c.id = "%s_%d" % [CardConstants.SUIT_SYMBOL[suit], rank]
	c.display_name = "%s%s" % [CardConstants.rank_label(rank), CardConstants.SUIT_SYMBOL[suit]]
	c.effect_text = ""
	c.description = ""
	return c
