class_name EffectCatalog
extends RefCounted
## 效果库：管理所有效果的注册、查询、应用到卡牌。
## 分类：instant_normal / instant_counter / settle_damage / settle_defense / settle_buff


static func all_effects() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	result.append_array(_instant_normal())
	result.append_array(_instant_counter())
	result.append_array(_settle_damage())
	result.append_array(_settle_defense())
	result.append_array(_settle_buff())
	return result


static func get_effects_for_category(category_id: String) -> Array[Dictionary]:
	match category_id:
		"instant_normal": return _instant_normal()
		"instant_counter": return _instant_counter()
		"settle_damage": return _settle_damage()
		"settle_defense": return _settle_defense()
		"settle_buff": return _settle_buff()
	return []


static func get_effect_by_id(effect_id: String) -> Dictionary:
	for e in all_effects():
		if e.get("id", "") == effect_id:
			return e
	return {}


static func apply_effect_to_card(card: PlayingCard, effect: Dictionary) -> void:
	var cat: String = str(effect.get("category", ""))
	var eid: String = str(effect.get("id", ""))

	if cat.begins_with("instant") and card.instant_kind != CardConstants.InstantKind.NONE:
		if not card.effect_id_list.has(eid):
			card.effect_id_list.append(eid)
		return
	if cat.begins_with("settle") and card.settlement_kind != CardConstants.SettlementKind.NONE:
		if not card.effect_id_list.has(eid):
			card.effect_id_list.append(eid)
		return

	match cat:
		"instant_normal":
			card.instant_kind = CardConstants.InstantKind.NORMAL
			_apply_instant_common(card, effect)
		"instant_counter":
			card.instant_kind = CardConstants.InstantKind.COUNTER
			_apply_instant_common(card, effect)
		"settle_damage":
			card.settlement_kind = CardConstants.SettlementKind.DAMAGE
			card.settle_damage_a = int(effect.get("damage_a", 0))
			card.settle_damage_b = int(effect.get("damage_b", 1))
		"settle_defense":
			card.settlement_kind = CardConstants.SettlementKind.DEFENSE
			card.settle_shield_a = int(effect.get("shield_a", 0))
			card.settle_shield_b = int(effect.get("shield_b", 1))
		"settle_buff":
			card.settlement_kind = CardConstants.SettlementKind.BUFF
			var bt: int = int(effect.get("buff_type", -1))
			var dt: int = int(effect.get("debuff_type", -1))
			if bt >= 0:
				card.settle_buff_type = bt
				card.settle_buff_stacks = int(effect.get("buff_stacks", 1))
			if dt >= 0:
				card.settle_debuff_type = dt
				card.settle_debuff_stacks = int(effect.get("debuff_stacks", 1))


static func _apply_instant_common(card: PlayingCard, effect: Dictionary) -> void:
	card.instant_damage = int(effect.get("damage", 0))
	card.instant_shield = int(effect.get("shield", 0))
	card.instant_heal = int(effect.get("heal", 0))
	var bt: int = int(effect.get("buff_type", -1))
	var dt: int = int(effect.get("debuff_type", -1))
	if bt >= 0:
		card.instant_buff_type = bt
		card.instant_buff_stacks = int(effect.get("buff_stacks", 1))
	if dt >= 0:
		card.instant_debuff_type = dt
		card.instant_debuff_stacks = int(effect.get("debuff_stacks", 1))


static func _make_concise_label(effect: Dictionary) -> String:
	var cat: String = str(effect.get("category", ""))
	match cat:
		"instant_normal", "instant_counter":
			var parts: Array[String] = []
			var dmg: int = int(effect.get("damage", 0))
			var shield: int = int(effect.get("shield", 0))
			var heal: int = int(effect.get("heal", 0))
			if dmg > 0: parts.append("%d伤" % dmg)
			if shield > 0: parts.append("+%d盾" % shield)
			if heal > 0: parts.append("+%d命" % heal)
			var bt: int = int(effect.get("buff_type", -1))
			var bts: int = int(effect.get("buff_stacks", 1))
			if bt >= 0:
				parts.append("%s+%d" % [BuffTypes.NAMES.get(bt, "?"), bts])
			var dt: int = int(effect.get("debuff_type", -1))
			var dts: int = int(effect.get("debuff_stacks", 1))
			if dt >= 0:
				parts.append("%s+%d" % [BuffTypes.NAMES.get(dt, "?"), dts])
			return " ".join(parts) if parts.size() else "—"
		"settle_damage":
			return "%d×%d 伤害" % [int(effect.get("damage_a", 0)), int(effect.get("damage_b", 1))]
		"settle_defense":
			return "%d×%d 护盾" % [int(effect.get("shield_a", 0)), int(effect.get("shield_b", 1))]
		"settle_buff":
			var lb: Array[String] = []
			var bt: int = int(effect.get("buff_type", -1))
			var bts: int = int(effect.get("buff_stacks", 1))
			if bt >= 0:
				lb.append("%s +%d" % [BuffTypes.NAMES.get(bt, "?"), bts])
			var dt: int = int(effect.get("debuff_type", -1))
			var dts: int = int(effect.get("debuff_stacks", 1))
			if dt >= 0:
				lb.append("%s +%d" % [BuffTypes.NAMES.get(dt, "?"), dts])
			return " ".join(lb) if lb.size() else "—"
	return "—"


static func format_description(effect: Dictionary) -> String:
	var cat: String = str(effect.get("category", ""))
	match cat:
		"instant_normal":
			return _desc_instant_normal(effect)
		"instant_counter":
			return _desc_instant_counter(effect)
		"settle_damage":
			return _desc_settle_damage(effect)
		"settle_defense":
			return _desc_settle_defense(effect)
		"settle_buff":
			return _desc_settle_buff(effect)
	return ""


static func get_buff_debuff_detail(effect: Dictionary) -> String:
	var parts: Array[String] = []
	var bt: int = int(effect.get("buff_type", -1))
	var dt: int = int(effect.get("debuff_type", -1))
	if bt >= 0:
		var name: String = BuffTypes.NAMES.get(bt, "?")
		var desc: String = BuffTypes.DESCRIPTIONS.get(bt, "")
		var line := "%s：%s" % [name, desc]
		parts.append(line)
	if dt >= 0:
		var name: String = BuffTypes.NAMES.get(dt, "?")
		var desc: String = BuffTypes.DESCRIPTIONS.get(dt, "")
		var line := "%s：%s" % [name, desc]
		parts.append(line)
	return "\n".join(parts)


static func get_settle_type_name(kind: int) -> String:
	match kind:
		CardConstants.SettlementKind.DAMAGE: return "结算伤害"
		CardConstants.SettlementKind.DEFENSE: return "结算防御"
		CardConstants.SettlementKind.BUFF: return "结算BUFF"
		CardConstants.SettlementKind.SPECIAL: return "特殊"
	return ""


static func get_effect_cost(effect_id: String) -> int:
	var e := get_effect_by_id(effect_id)
	return int(e.get("cost", 0))


static func get_type_group(effect_id: String) -> String:
	return str(get_effect_by_id(effect_id).get("category", ""))

## 流派组：输出/防御/控制
const OFFENSE_GROUPS: Array[String] = ["settle_damage", "settle_buff"]
const OFFENSE_BUFFS: Array[int] = [BuffTypes.Type.POWER, BuffTypes.Type.PIERCE, BuffTypes.Type.BERSERK]
const DEFENSE_GROUPS: Array[String] = ["settle_defense", "settle_buff"]
const DEFENSE_BUFFS: Array[int] = [BuffTypes.Type.REGEN, BuffTypes.Type.FORTIFY, BuffTypes.Type.IMMUNE]
const CONTROL_GROUPS: Array[String] = ["instant_counter", "settle_buff"]
const CONTROL_DEBUFFS: Array[int] = [BuffTypes.Type.VULNERABLE, BuffTypes.Type.WEAK, BuffTypes.Type.WOUNDED, BuffTypes.Type.POISON, BuffTypes.Type.BLEED, BuffTypes.Type.RADIATION, BuffTypes.Type.SEAL]

## 强力效果（每张牌最多1个）
const POWER_EFFECTS: Array[String] = ["set_pierce_1", "set_power_1", "set_berserk_1", "set_immune_1", "set_rad_2", "set_seal_1", "cnt_seal_1", "cnt_rad_1"]
## 核心BUFF（最多1个共存）
const CORE_BUFFS: Array[String] = ["set_power_1", "set_pierce_1", "set_berserk_1", "set_immune_1"]

static func get_effect_archetype(effect_id: String) -> String:
	var e := get_effect_by_id(effect_id)
	var cat: String = str(e.get("category", ""))
	var bt: int = int(e.get("buff_type", -1))
	var dt: int = int(e.get("debuff_type", -1))

	if cat == "settle_damage":
		return "offense"
	if cat == "settle_defense":
		return "defense"
	if cat == "instant_counter":
		return "control"
	if cat == "settle_buff":
		if bt in OFFENSE_BUFFS:
			return "offense"
		if bt in DEFENSE_BUFFS:
			return "defense"
		if dt >= 0:
			return "control"
	if cat == "instant_normal":
		if bt == BuffTypes.Type.OVERFLOW:
			return "offense"
		if int(e.get("heal", 0)) > 0:
			return "defense"
		return "offense"
	return "offense"


static func is_power_effect(effect_id: String) -> bool:
	return effect_id in POWER_EFFECTS


static func is_core_buff(effect_id: String) -> bool:
	return effect_id in CORE_BUFFS


static func can_combine(existing_effects: Array[String], new_id: String, card_rank: int) -> String:
	if existing_effects.size() >= 2:
		return "每张牌最多2个效果"
	var new_cost := get_effect_cost(new_id)
	if new_cost > card_rank:
		return "效果费用(%d) 超过牌点数(%d)" % [new_cost, card_rank]
	var new_group := get_type_group(new_id)
	var total_cost := new_cost
	var archetypes: Dictionary = {}
	var power_count := 0
	var core_count := 0

	for eid in existing_effects:
		total_cost += get_effect_cost(eid)
		var g := get_type_group(eid)
		if g == new_group:
			return "已有同类型效果，不可重复"
		var arch := get_effect_archetype(eid)
		archetypes[arch] = true
		if is_power_effect(eid):
			power_count += 1
		if is_core_buff(eid):
			core_count += 1

	if total_cost > card_rank:
		return "总费用(%d) 超过牌点数(%d)" % [total_cost, card_rank]

	var new_arch := get_effect_archetype(new_id)
	archetypes[new_arch] = true
	if archetypes.keys().size() > 2:
		return "流派限制：最多选择两个流派"

	if is_power_effect(new_id):
		power_count += 1
	if power_count > 1:
		return "强力效果最多1个"

	if is_core_buff(new_id):
		core_count += 1
	if core_count > 1:
		return "核心BUFF最多1个"

	for eid in existing_effects:
		if get_effect_cost(eid) == new_cost:
			return "同费用效果不可重复"

	return ""


# ──── 普通即时 ────

static func _instant_normal() -> Array[Dictionary]:
	return [
		{"id": "ins_shield_2",  "name": "即时护盾+2",  "category": "instant_normal", "cost": 1, "shield": 2},
		{"id": "ins_shield_4",  "name": "即时护盾+4",  "category": "instant_normal", "cost": 2, "shield": 4},
		{"id": "ins_shield_6",  "name": "即时护盾+6",  "category": "instant_normal", "cost": 3, "shield": 6},
		{"id": "ins_heal_1",    "name": "即时自愈+1",  "category": "instant_normal", "cost": 1, "heal": 1},
		{"id": "ins_heal_2",    "name": "即时自愈+2",  "category": "instant_normal", "cost": 2, "heal": 2},
		{"id": "ins_heal_3",    "name": "即时自愈+3",  "category": "instant_normal", "cost": 3, "heal": 3},
		{"id": "ins_over_1",    "name": "即时溢流+1",  "category": "instant_normal", "cost": 2, "buff_type": BuffTypes.Type.OVERFLOW, "buff_stacks": 1},
		{"id": "ins_over_2",    "name": "即时溢流+2",  "category": "instant_normal", "cost": 3, "buff_type": BuffTypes.Type.OVERFLOW, "buff_stacks": 2},
	]


static func _desc_instant_normal(e: Dictionary) -> String:
	var parts: Array[String] = []
	if int(e.get("shield", 0)) > 0:
		parts.append("获得 %d 护盾" % int(e.shield))
	if int(e.get("heal", 0)) > 0:
		parts.append("回复 %d 生命" % int(e.heal))
	if int(e.get("buff_type", -1)) >= 0:
		var bt: int = int(e.get("buff_type", -1))
		if bt == BuffTypes.Type.OVERFLOW:
			var s: int = int(e.get("buff_stacks", 1))
			parts.append("立即获得 %d 能量" % (s * 6))
		else:
			parts.append("获得 %d 层 [%s]" % [int(e.get("buff_stacks", 1)), BuffTypes.NAMES.get(bt, "?")])
	return " ".join(parts) if parts.size() else "—"


# ──── 反制即时 ────

static func _instant_counter() -> Array[Dictionary]:
	return [
		{"id": "cnt_dmg_3",      "name": "反制伤害+3",    "category": "instant_counter", "cost": 1, "damage": 3},
		{"id": "cnt_dmg_5",      "name": "反制伤害+5",    "category": "instant_counter", "cost": 2, "damage": 5},
		{"id": "cnt_dmg_7",      "name": "反制伤害+7",    "category": "instant_counter", "cost": 3, "damage": 7},
		{"id": "cnt_weak_1",     "name": "反制无力+1",    "category": "instant_counter", "cost": 2, "debuff_type": BuffTypes.Type.WEAK, "debuff_stacks": 1},
		{"id": "cnt_wounded_1",  "name": "反制重伤+1",    "category": "instant_counter", "cost": 2, "debuff_type": BuffTypes.Type.WOUNDED, "debuff_stacks": 1},
		{"id": "cnt_rad_1",      "name": "反制辐射+1",    "category": "instant_counter", "cost": 2, "debuff_type": BuffTypes.Type.RADIATION, "debuff_stacks": 1},
		{"id": "cnt_seal_1",     "name": "反制封印+1",    "category": "instant_counter", "cost": 2, "debuff_type": BuffTypes.Type.SEAL, "debuff_stacks": 1},
	]


static func _desc_instant_counter(e: Dictionary) -> String:
	if int(e.get("damage", 0)) > 0:
		return "造成 %d 反制伤害" % int(e.damage)
	if int(e.get("debuff_type", -1)) >= 0:
		var dt: int = int(e.get("debuff_type", -1))
		if dt == BuffTypes.Type.SEAL:
			return "立即扣除 20% 能量上限的能量"
		var s: int = int(e.get("debuff_stacks", 1))
		return "施加 %d 层 [%s]" % [s, BuffTypes.NAMES.get(dt, "?")]
	return "—"


# ──── 结算伤害 ────

static func _settle_damage() -> Array[Dictionary]:
	return [
		{"id": "set_dmg_3x1",  "name": "伤害 3×1",   "category": "settle_damage", "cost": 1, "damage_a": 3, "damage_b": 1},
		{"id": "set_dmg_3x2",  "name": "伤害 3×2",   "category": "settle_damage", "cost": 2, "damage_a": 3, "damage_b": 2},
		{"id": "set_dmg_4x2",  "name": "伤害 4×2",   "category": "settle_damage", "cost": 3, "damage_a": 4, "damage_b": 2},
		{"id": "set_dmg_5x2",  "name": "伤害 5×2",   "category": "settle_damage", "cost": 4, "damage_a": 5, "damage_b": 2},
		{"id": "set_dmg_4x3",  "name": "伤害 4×3",   "category": "settle_damage", "cost": 5, "damage_a": 4, "damage_b": 3},
	]


static func _desc_settle_damage(e: Dictionary) -> String:
	return "结算时造成 %d×%d 点伤害" % [int(e.get("damage_a", 0)), int(e.get("damage_b", 1))]


# ──── 结算防御 ────

static func _settle_defense() -> Array[Dictionary]:
	return [
		{"id": "set_shd_4x1",  "name": "护盾 4×1",   "category": "settle_defense", "cost": 1, "shield_a": 4, "shield_b": 1},
		{"id": "set_shd_5x1",  "name": "护盾 5×1",   "category": "settle_defense", "cost": 2, "shield_a": 5, "shield_b": 1},
		{"id": "set_shd_4x2",  "name": "护盾 4×2",   "category": "settle_defense", "cost": 3, "shield_a": 4, "shield_b": 2},
		{"id": "set_shd_5x2",  "name": "护盾 5×2",   "category": "settle_defense", "cost": 4, "shield_a": 5, "shield_b": 2},
		{"id": "set_shd_5x3",  "name": "护盾 5×3",   "category": "settle_defense", "cost": 5, "shield_a": 5, "shield_b": 3},
	]


static func _desc_settle_defense(e: Dictionary) -> String:
	return "结算时获得 %d×%d 护盾" % [int(e.get("shield_a", 0)), int(e.get("shield_b", 1))]


# ──── 结算 BUFF/DEBUFF ────

static func _settle_buff() -> Array[Dictionary]:
	return [
		{"id": "set_pierce_1",    "name": "穿刺 +1",   "category": "settle_buff", "cost": 3, "buff_type": BuffTypes.Type.PIERCE, "buff_stacks": 1},
		{"id": "set_regen_3",     "name": "自愈 +3",   "category": "settle_buff", "cost": 2, "buff_type": BuffTypes.Type.REGEN, "buff_stacks": 3},
		{"id": "set_immune_1",    "name": "免疫 +1",   "category": "settle_buff", "cost": 4, "buff_type": BuffTypes.Type.IMMUNE, "buff_stacks": 1},
		{"id": "set_power_1",     "name": "力量 +1",   "category": "settle_buff", "cost": 3, "buff_type": BuffTypes.Type.POWER, "buff_stacks": 1},
		{"id": "set_fortify_1",   "name": "坚壁 +1",   "category": "settle_buff", "cost": 2, "buff_type": BuffTypes.Type.FORTIFY, "buff_stacks": 1},
		{"id": "set_berserk_1",   "name": "狂暴 +1",   "category": "settle_buff", "cost": 4, "buff_type": BuffTypes.Type.BERSERK, "buff_stacks": 1},
		{"id": "set_vuln_1",      "name": "易伤 +1",   "category": "settle_buff", "cost": 2, "debuff_type": BuffTypes.Type.VULNERABLE, "debuff_stacks": 1},
		{"id": "set_weak_1",      "name": "无力 +1",   "category": "settle_buff", "cost": 2, "debuff_type": BuffTypes.Type.WEAK, "debuff_stacks": 1},
		{"id": "set_wounded_1",   "name": "重伤 +1",   "category": "settle_buff", "cost": 2, "debuff_type": BuffTypes.Type.WOUNDED, "debuff_stacks": 1},
		{"id": "set_poison_4",    "name": "中毒 +4",   "category": "settle_buff", "cost": 3, "debuff_type": BuffTypes.Type.POISON, "debuff_stacks": 4},
		{"id": "set_bleed_1",     "name": "流血 +1",   "category": "settle_buff", "cost": 3, "debuff_type": BuffTypes.Type.BLEED, "debuff_stacks": 1},
		{"id": "set_rad_2",       "name": "辐射 +2",   "category": "settle_buff", "cost": 4, "debuff_type": BuffTypes.Type.RADIATION, "debuff_stacks": 2},
		{"id": "set_seal_1",      "name": "封印 +1",   "category": "settle_buff", "cost": 3, "debuff_type": BuffTypes.Type.SEAL, "debuff_stacks": 1},
	]


static func _desc_settle_buff(e: Dictionary) -> String:
	var parts: Array[String] = []
	if int(e.get("buff_type", -1)) >= 0:
		parts.append("己方获得 %d 层 [%s]" % [int(e.get("buff_stacks", 1)), BuffTypes.NAMES.get(int(e.buff_type), "?")])
	if int(e.get("debuff_type", -1)) >= 0:
		var dt: int = int(e.get("debuff_type", -1))
		if dt == BuffTypes.Type.SEAL:
			parts.append("立即扣除敌方 20% 能量上限的能量")
		else:
			parts.append("敌方获得 %d 层 [%s]" % [int(e.get("debuff_stacks", 1)), BuffTypes.NAMES.get(dt, "?")])
	return " ".join(parts) if parts.size() else "—"
