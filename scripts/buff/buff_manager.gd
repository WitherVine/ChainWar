class_name BuffManager
extends RefCounted
## 层数型 BUFF / DEBUFF；与 Combatant 配合在回合各阶段结算。


signal buff_changed
signal float_text_requested(text: String, is_debuff: bool)

var _stacks: Dictionary = {}
var _berserk_damage_mult: float = 1.0
var _energy_spent_this_turn: int = 0


func _init() -> void:
	for t in BuffTypes.Type.values():
		_stacks[t] = 0


func get_stacks(t: int) -> int:
	return int(_stacks.get(t, 0))


func add_stacks(t: int, amount: int) -> void:
	if amount <= 0:
		return
	_stacks[t] = get_stacks(t) + amount
	buff_changed.emit()
	float_text_requested.emit(BuffTypes.display(t, amount), not BuffTypes.is_positive(t))


## 尝试施加负面；受免疫抵挡（每层免疫抵挡 2 层负面）。
func try_add_debuff(t: int, amount: int) -> int:
	if amount <= 0:
		return 0
	var immune := get_stacks(BuffTypes.Type.IMMUNE)
	if immune > 0:
		var blocked := mini(immune * 2, amount)
		_stacks[BuffTypes.Type.IMMUNE] = maxi(0, immune - ((blocked + 1) / 2))
		amount -= blocked
		if blocked > 0:
			float_text_requested.emit("免疫抵挡 %d 层" % blocked, false)
	if amount <= 0:
		buff_changed.emit()
		return 0
	add_stacks(t, amount)
	return amount


func add_buff(t: int, amount: int) -> void:
	add_stacks(t, amount)


func clear_type(t: int) -> void:
	_stacks[t] = 0


func clear_all() -> void:
	for t in BuffTypes.Type.values():
		_stacks[t] = 0
	_berserk_damage_mult = 1.0
	_energy_spent_this_turn = 0
	buff_changed.emit()


## 回合准备阶段（封印已改为立即生效，无延后逻辑）
func on_turn_prepare_start(_combatant: Combatant) -> void:
	pass


## 回合开始时（自愈、狂暴扣血增伤、中毒直伤、辐射直伤）
func on_turn_start(combatant: Combatant) -> void:
	_berserk_damage_mult = 1.0
	_energy_spent_this_turn = 0

	var regen := get_stacks(BuffTypes.Type.REGEN)
	if regen > 0:
		combatant.heal(regen * 2)

	var berserk := get_stacks(BuffTypes.Type.BERSERK)
	if berserk > 0:
		var loss := int(float(combatant.max_hp) * 0.1 * float(berserk))
		if loss > 0:
			combatant.take_damage_raw(loss)
			float_text_requested.emit("狂暴 -%d❤️" % loss, true)
		_berserk_damage_mult = 1.0 + 0.25 * float(berserk)

	var poison := get_stacks(BuffTypes.Type.POISON)
	if poison > 0:
		combatant.take_damage_raw(poison)
		float_text_requested.emit("中毒 -%d" % poison, true)

	var rad := get_stacks(BuffTypes.Type.RADIATION)
	if rad > 0:
		var res := combatant.receive_incoming_damage(rad)
		if res.hp_loss > 0:
			float_text_requested.emit("辐射 -%d" % res.hp_loss, true)

	buff_changed.emit()


## 回合结束时（流血伤害、全部 BUFF/DEBUFF 层数-1）
func on_turn_end(combatant: Combatant, energy_spent: int) -> void:
	_energy_spent_this_turn = energy_spent

	var bleed := get_stacks(BuffTypes.Type.BLEED)
	if bleed > 0:
		var dmg := bleed * maxi(0, energy_spent)
		if dmg > 0:
			combatant.take_damage_raw(dmg)
			float_text_requested.emit("流血 -%d" % dmg, true)

	for t in BuffTypes.Type.values():
		if get_stacks(t) > 0:
			_stacks[t] = get_stacks(t) - 1

	buff_changed.emit()


## 伤害加成（力量 2倍/层、狂暴 +25%/层）
func modify_outgoing_damage(base: int) -> int:
	var power := get_stacks(BuffTypes.Type.POWER)
	var dmg: float = float(base)
	if power > 0:
		dmg *= pow(2.0, float(power))
	dmg *= _berserk_damage_mult
	return maxi(0, int(dmg))


## 受到伤害加成（易伤 +20%/层）
func modify_incoming_damage(base: int) -> int:
	var vuln := get_stacks(BuffTypes.Type.VULNERABLE)
	if vuln > 0:
		return int(float(base) * (1.0 + 0.2 * float(vuln)))
	return base


## 护盾获得（坚壁 ×2^层数、无力 -50%/层）
func modify_shield_gain(base: int) -> int:
	var fort := get_stacks(BuffTypes.Type.FORTIFY)
	var weak := get_stacks(BuffTypes.Type.WEAK)
	var v: float = float(base)
	if fort > 0:
		v *= pow(2.0, float(fort))
	if weak > 0:
		v /= pow(2.0, float(weak))
	return maxi(0, int(v))


## 治疗量（重伤 -50%/层）
func modify_heal(amount: int) -> int:
	var wounded := get_stacks(BuffTypes.Type.WOUNDED)
	if wounded > 0:
		return maxi(0, int(float(amount) / pow(2.0, float(wounded))))
	return amount


## 重伤不再完全阻止治疗
func can_heal() -> bool:
	return true


## 对护盾伤害（穿刺 2倍）
func modify_damage_vs_block(damage: int) -> int:
	var pierce := get_stacks(BuffTypes.Type.PIERCE)
	if pierce > 0:
		return int(float(damage) * 2.0)
	return damage


## 造成生命伤害后：辐射附加中毒（50% 辐射层数）
func on_dealt_hp_damage(target: Combatant, hp_damage: int) -> void:
	if hp_damage <= 0:
		return
	var rad := get_stacks(BuffTypes.Type.RADIATION)
	if rad > 0:
		var poison_add := int(float(rad) * 0.5)
		if poison_add > 0:
			target.buffs.try_add_debuff(BuffTypes.Type.POISON, poison_add)


func summary_lines() -> PackedStringArray:
	var lines: PackedStringArray = []
	for t in BuffTypes.Type.values():
		var s := get_stacks(t)
		if s > 0:
			lines.append(BuffTypes.display(t, s))
	return lines
