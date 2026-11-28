class_name AIDeckBuilder
extends RefCounted
## AI 自动配卡：基于费用体系与平衡规则。


# 效果池（带费用过滤）
const INSTANT_SHIELD_IDS: Array[String] = ["ins_shield_2", "ins_shield_4", "ins_shield_6"]
const INSTANT_HEAL_IDS: Array[String] = ["ins_heal_1", "ins_heal_2", "ins_heal_3"]
const INSTANT_OVERFLOW_IDS: Array[String] = ["ins_over_1", "ins_over_2"]
const COUNTER_IDS: Array[String] = [
	"cnt_dmg_3", "cnt_dmg_5", "cnt_dmg_7",
	"cnt_weak_1", "cnt_wounded_1", "cnt_rad_1", "cnt_seal_1",
]
const SETTLE_DAMAGE_IDS: Array[String] = [
	"set_dmg_3x1", "set_dmg_3x2", "set_dmg_4x2", "set_dmg_5x2", "set_dmg_4x3"
]
const SETTLE_SHIELD_IDS: Array[String] = [
	"set_shd_4x1", "set_shd_5x1", "set_shd_4x2", "set_shd_5x2", "set_shd_5x3"
]
const SETTLE_BUFF_IDS: Array[String] = [
	"set_pierce_1", "set_regen_3", "set_immune_1",
	"set_power_1", "set_fortify_1", "set_berserk_1",
]
const SETTLE_DEBUFF_IDS: Array[String] = [
	"set_vuln_1", "set_weak_1", "set_wounded_1",
	"set_poison_4", "set_bleed_1", "set_rad_2", "set_seal_1",
]


static func build_enemy_config() -> DeckConfig:
	var config := DeckConfig.new()
	var suits: Array[int] = []
	suits.assign([CardConstants.Suit.SPADE, CardConstants.Suit.CLUB])
	var slots: Array[Array] = []
	for s in suits:
		for r in range(1, 14):
			slots.append([s, r])
	slots.shuffle()
	_assign_cost_aware(config, slots)
	return config


static func _assign_cost_aware(config: DeckConfig, slots: Array[Array]) -> void:
	var idx := 0
	var n: int = slots.size()

	# 即时护盾：前半部分（点数较高）
	var shield_n := mini(4, n / 4)
	for _i in range(shield_n):
		if idx >= n:
			break
		var r: int = slots[idx][1]
		var valid := _filter_by_budget(INSTANT_SHIELD_IDS, r)
		if valid.size() > 0:
			config.add_entry(slots[idx][0], slots[idx][1], _pick_random(valid))
		idx += 1

	# 即时自愈
	var heal_n := mini(3, n / 6)
	for _i in range(heal_n):
		if idx >= n:
			break
		var r: int = slots[idx][1]
		var valid := _filter_by_budget(INSTANT_HEAL_IDS, r)
		if valid.size() > 0:
			config.add_entry(slots[idx][0], slots[idx][1], _pick_random(valid))
		idx += 1

	# 即时溢流
	var over_n := mini(2, n / 6)
	for _i in range(over_n):
		if idx >= n:
			break
		var r: int = slots[idx][1]
		var valid := _filter_by_budget(INSTANT_OVERFLOW_IDS, r)
		if valid.size() > 0:
			config.add_entry(slots[idx][0], slots[idx][1], _pick_random(valid))
		idx += 1

	# 反制即时
	var counter_n := mini(4, n / 4)
	for _i in range(counter_n):
		if idx >= n:
			break
		var r: int = slots[idx][1]
		var valid := _filter_by_budget(COUNTER_IDS, r)
		if valid.size() > 0:
			config.add_entry(slots[idx][0], slots[idx][1], _pick_random(valid))
		idx += 1

	# 剩余槽位：结算效果单/双
	for remaining_idx in range(idx, n):
		var s: int = slots[remaining_idx][0]
		var r: int = slots[remaining_idx][1]
		_assign_settle_slot(config, s, r)


static func _assign_settle_slot(config: DeckConfig, suit: int, rank: int) -> void:
	var budget: int = rank
	var pool: Array[String] = []
	pool.append_array(SETTLE_DAMAGE_IDS)
	pool.append_array(SETTLE_SHIELD_IDS)
	pool.append_array(SETTLE_BUFF_IDS)
	pool.append_array(SETTLE_DEBUFF_IDS)
	pool.shuffle()

	var valid_single := _filter_by_budget(pool, budget)
	if valid_single.is_empty():
		return
	var first_id: String = _pick_random(valid_single)
	config.add_entry(suit, rank, first_id)

	if budget < 2:
		return
	var pool2: Array[String] = []
	pool2.append_array(SETTLE_DAMAGE_IDS)
	pool2.append_array(SETTLE_SHIELD_IDS)
	pool2.append_array(SETTLE_BUFF_IDS)
	pool2.append_array(SETTLE_DEBUFF_IDS)
	var second_id := ""
	for attempt in range(20):
		second_id = _pick_random(pool2)
		if EffectCatalog.get_type_group(second_id) == EffectCatalog.get_type_group(first_id):
			continue
		var err := EffectCatalog.can_combine([first_id], second_id, budget)
		if err.is_empty():
			config.add_entry(suit, rank, second_id)
			break


static func _filter_by_budget(ids: Array[String], budget: int) -> Array[String]:
	var out: Array[String] = []
	for eid in ids:
		if EffectCatalog.get_effect_cost(eid) <= budget:
			out.append(eid)
	return out


static func _pick_random(arr: Array[String]) -> String:
	if arr.is_empty():
		return ""
	return arr[randi() % arr.size()]


static func _shuffle_and_pick(ids: Array[String], budget: int) -> String:
	var valid := _filter_by_budget(ids, budget)
	if valid.is_empty():
		return ids[randi() % ids.size()]
	return _pick_random(valid)
