class_name ChallengeAIDeckBuilder
extends RefCounted
## 挑战模式智能配卡：分析玩家卡组流派，生成克制型AI卡组。


# ──── 效果池分组 ────
const SETTLE_DAMAGE: Array[String] = ["set_dmg_3x1", "set_dmg_3x2", "set_dmg_4x2", "set_dmg_5x2", "set_dmg_4x3"]
const SETTLE_SHIELD: Array[String] = ["set_shd_4x1", "set_shd_5x1", "set_shd_4x2", "set_shd_5x2", "set_shd_5x3"]
const SETTLE_BUFF: Array[String] = ["set_pierce_1", "set_power_1", "set_berserk_1", "set_regen_3", "set_immune_1", "set_fortify_1"]
const SETTLE_DEBUFF: Array[String] = ["set_vuln_1", "set_weak_1", "set_wounded_1", "set_poison_4", "set_bleed_1", "set_rad_2", "set_seal_1"]
const INSTANT_SHIELD: Array[String] = ["ins_shield_2", "ins_shield_4", "ins_shield_6"]
const INSTANT_HEAL: Array[String] = ["ins_heal_1", "ins_heal_2", "ins_heal_3"]
const INSTANT_OVERFLOW: Array[String] = ["ins_over_1", "ins_over_2"]
const COUNTER: Array[String] = ["cnt_dmg_3", "cnt_dmg_5", "cnt_dmg_7", "cnt_weak_1", "cnt_wounded_1", "cnt_rad_1", "cnt_seal_1"]

enum Archetype { OFFENSE, DEFENSE, CONTROL }


static func build_counter_config(player_config: DeckConfig) -> DeckConfig:
	var arch: int = _analyze_archetype(player_config)
	var config := DeckConfig.new()
	var suits: Array[int] = [CardConstants.Suit.SPADE, CardConstants.Suit.CLUB]
	var slots: Array[Array] = []
	for s in suits:
		for r in range(1, 14):
			slots.append([s, r])
	slots.shuffle()

	match arch:
		Archetype.OFFENSE:
			_assign_vs_offense(config, slots)
		Archetype.DEFENSE:
			_assign_vs_defense(config, slots)
		Archetype.CONTROL:
			_assign_vs_control(config, slots)
		_:
			_assign_vs_offense(config, slots)

	return config


## ──── 玩家流派分析 ────

static func _analyze_archetype(config: DeckConfig) -> int:
	var offense_count: int = 0
	var defense_count: int = 0
	var control_count: int = 0

	var suits: Array[int] = [CardConstants.Suit.HEART, CardConstants.Suit.DIAMOND]
	for s in suits:
		for r in range(1, 14):
			var ids := config.get_entries(s, r)
			for eid in ids:
				var arch: String = EffectCatalog.get_effect_archetype(eid)
				match arch:
					"offense": offense_count += 1
					"defense": defense_count += 1
					"control": control_count += 1

	var total: int = offense_count + defense_count + control_count
	if total == 0:
		return Archetype.OFFENSE

	var off_pct: float = float(offense_count) / float(total)
	var def_pct: float = float(defense_count) / float(total)
	var ctrl_pct: float = float(control_count) / float(total)

	if off_pct >= 0.45:
		return Archetype.OFFENSE
	if def_pct >= 0.40:
		return Archetype.DEFENSE
	if ctrl_pct >= 0.30:
		return Archetype.CONTROL

	if offense_count >= defense_count and offense_count >= control_count:
		return Archetype.OFFENSE
	if defense_count >= offense_count and defense_count >= control_count:
		return Archetype.DEFENSE
	return Archetype.CONTROL


## ──── vs 攻击流派：防御 + 反制 + DEBUFF ────

static func _assign_vs_offense(config: DeckConfig, slots: Array[Array]) -> void:
	for i in range(slots.size()):
		var s: int = slots[i][0]
		var r: int = slots[i][1]
		if r >= 11:
			_assign_dual_strat(config, s, r, SETTLE_SHIELD, COUNTER)
		elif r >= 8:
			_assign_dual_strat(config, s, r, SETTLE_SHIELD, SETTLE_DEBUFF)
		elif r >= 5:
			if (i % 3) == 0:
				_assign_dual_strat(config, s, r, SETTLE_SHIELD, SETTLE_SHIELD)
			else:
				_assign_single_from_pool(config, s, r, SETTLE_SHIELD + SETTLE_DEBUFF)
		else:
			var pools: Array[Array] = [COUNTER, INSTANT_SHIELD, INSTANT_HEAL]
			_assign_single_from_pool(config, s, r, pools[i % pools.size()])


## ──── vs 防御流派：强输出 + 破甲 + 易伤 ────

static func _assign_vs_defense(config: DeckConfig, slots: Array[Array]) -> void:
	for i in range(slots.size()):
		var s: int = slots[i][0]
		var r: int = slots[i][1]
		if r >= 11:
			if (i % 2) == 0:
				_assign_dual_strat(config, s, r, SETTLE_DAMAGE, INSTANT_OVERFLOW)
			else:
				_assign_dual_strat(config, s, r, SETTLE_DAMAGE, ["set_pierce_1", "set_power_1", "set_berserk_1"])
		elif r >= 8:
			if (i % 3) == 0:
				_assign_dual_strat(config, s, r, SETTLE_DAMAGE, SETTLE_DEBUFF)
			else:
				_assign_dual_strat(config, s, r, SETTLE_DAMAGE, SETTLE_DAMAGE)
		elif r >= 5:
			var pools: Array[Array] = [SETTLE_DAMAGE, SETTLE_DEBUFF, INSTANT_OVERFLOW]
			_assign_single_from_pool(config, s, r, pools[i % pools.size()])
		else:
			var pools: Array[Array] = [INSTANT_OVERFLOW, INSTANT_SHIELD, SETTLE_DAMAGE]
			_assign_single_from_pool(config, s, r, pools[i % pools.size()])


## ──── vs 控制流派：免疫 + 回复 + 高爆发 ────

static func _assign_vs_control(config: DeckConfig, slots: Array[Array]) -> void:
	for i in range(slots.size()):
		var s: int = slots[i][0]
		var r: int = slots[i][1]
		if r >= 11:
			if (i % 2) == 0:
				_assign_dual_strat(config, s, r, SETTLE_DAMAGE, ["set_immune_1", "set_regen_3"])
			else:
				_assign_dual_strat(config, s, r, SETTLE_DAMAGE, COUNTER)
		elif r >= 8:
			if (i % 3) == 0:
				_assign_dual_strat(config, s, r, SETTLE_DAMAGE, INSTANT_HEAL)
			else:
				_assign_dual_strat(config, s, r, SETTLE_DAMAGE, SETTLE_DAMAGE)
		elif r >= 5:
			var pools: Array[Array] = [SETTLE_DAMAGE, ["set_regen_3", "set_immune_1", "set_fortify_1"], SETTLE_DEBUFF]
			_assign_single_from_pool(config, s, r, pools[i % pools.size()])
		else:
			var pools: Array[Array] = [COUNTER, INSTANT_HEAL, INSTANT_SHIELD]
			_assign_single_from_pool(config, s, r, pools[i % pools.size()])


## ──── 分配辅助 ────

static func _assign_single_from_pool(config: DeckConfig, suit: int, rank: int, pool: Array[String]) -> void:
	var valid := _filter_by_budget(pool, rank)
	if valid.is_empty():
		return
	var picked: String = _pick_random(valid)
	config.add_entry(suit, rank, picked)


static func _assign_dual_strat(config: DeckConfig, suit: int, rank: int, pool1: Array[String], pool2: Array[String]) -> void:
	var budget: int = rank
	if budget < 2:
		var combined: Array[String] = []
		combined.append_array(pool1)
		combined.append_array(pool2)
		_assign_single_from_pool(config, suit, rank, combined)
		return

	var valid1 := _filter_by_budget(pool1, budget)
	if valid1.is_empty():
		var combined: Array[String] = []
		combined.append_array(pool1)
		combined.append_array(pool2)
		_assign_single_from_pool(config, suit, rank, combined)
		return

	var first_id: String = _pick_random(valid1)
	config.add_entry(suit, rank, first_id)

	var budget_left := budget - EffectCatalog.get_effect_cost(first_id)
	if budget_left <= 0:
		return

	var combined2: Array[String] = []
	combined2.append_array(pool2)
	combined2.shuffle()

	for attempt in range(30):
		var second_id: String = combined2[attempt % combined2.size()]
		var scost := EffectCatalog.get_effect_cost(second_id)
		if scost > budget_left:
			continue
		if EffectCatalog.get_type_group(second_id) == EffectCatalog.get_type_group(first_id):
			continue
		var err := EffectCatalog.can_combine([first_id], second_id, rank)
		if err.is_empty():
			config.add_entry(suit, rank, second_id)
			return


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