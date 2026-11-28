class_name EnemyCombatant
extends Combatant
## 敌人：能量与玩家规则一致，由 AI 驱动。


signal energy_changed(current: int, maximum: int)

@export var max_energy: int = 5
var current_energy: int = 0


func reset_energy_for_new_turn() -> void:
	current_energy = max_energy
	energy_changed.emit(current_energy, max_energy)


func spend_energy(amount: int) -> bool:
	if current_energy < amount:
		return false
	current_energy -= amount
	add_energy_spent(amount)
	energy_changed.emit(current_energy, max_energy)
	return true


func gain_energy_temp(amount: int) -> void:
	current_energy = mini(max_energy, current_energy + amount)
	energy_changed.emit(current_energy, max_energy)


func increase_max_energy(delta: int) -> void:
	max_energy += delta
	energy_changed.emit(current_energy, max_energy)
