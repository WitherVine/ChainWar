class_name Combatant
extends Node
## 战斗单位：生命、护盾、BUFF 管理器。


signal hp_changed(current: int, maximum: int)
signal died
signal block_changed(current_block: int)
signal buffs_changed
signal float_text(text: String, is_debuff: bool)

@export var max_hp: int = 30
var current_hp: int = 0
var block_value: int = 0
var buffs: BuffManager = BuffManager.new()
var energy_spent_this_turn: int = 0


func _ready() -> void:
	current_hp = max_hp
	buffs.buff_changed.connect(_on_buffs_changed)
	buffs.float_text_requested.connect(_on_float_text)
	hp_changed.emit(current_hp, max_hp)
	block_changed.emit(block_value)


func _on_buffs_changed() -> void:
	buffs_changed.emit()


func _on_float_text(text: String, is_debuff: bool) -> void:
	float_text.emit(text, is_debuff)


func reset_turn_spent_energy() -> void:
	energy_spent_this_turn = 0


func add_energy_spent(amount: int) -> void:
	energy_spent_this_turn += amount


func take_damage_raw(amount: int) -> void:
	if amount <= 0:
		return
	current_hp = maxi(0, current_hp - amount)
	hp_changed.emit(current_hp, max_hp)
	if current_hp <= 0:
		died.emit()


func heal(amount: int) -> void:
	if amount <= 0:
		return
	if not buffs.can_heal():
		return
	var modified := buffs.modify_heal(amount)
	if modified <= 0:
		return
	var old_hp := current_hp
	current_hp = mini(max_hp, current_hp + modified)
	var actual := current_hp - old_hp
	if actual > 0:
		float_text.emit("+%d" % actual, false)
	hp_changed.emit(current_hp, max_hp)


func is_alive() -> bool:
	return current_hp > 0


func add_block(amount: int) -> void:
	var v := buffs.modify_shield_gain(amount)
	if v <= 0:
		return
	block_value += v
	float_text.emit("+%d盾" % v, false)
	block_changed.emit(block_value)


func clear_block() -> void:
	block_value = 0
	block_changed.emit(block_value)


## 伤害入口：易伤、护盾；穿刺由攻击方 buff 计算
func receive_incoming_damage(raw_amount: int, attacker: Combatant = null) -> Dictionary:
	var info := {"hp_loss": 0, "blocked": 0}
	if raw_amount <= 0:
		return info
	var dmg := buffs.modify_incoming_damage(raw_amount)
	if attacker:
		dmg = attacker.buffs.modify_damage_vs_block(dmg)
	var absorbed := mini(block_value, dmg)
	block_value -= absorbed
	dmg -= absorbed
	info.blocked = absorbed
	block_changed.emit(block_value)
	if dmg > 0:
		take_damage_raw(dmg)
		info.hp_loss = dmg
	return info


func status_text() -> String:
	var parts := buffs.summary_lines()
	if block_value > 0:
		parts.insert(0, "护盾%d" % block_value)
	return " ".join(parts) if parts.size() else "—"
