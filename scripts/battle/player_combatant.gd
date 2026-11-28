class_name PlayerCombatant
extends Combatant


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


func refund_energy(amount: int) -> void:
	current_energy = mini(max_energy, current_energy + amount)
	energy_changed.emit(current_energy, max_energy)


func gain_energy_temp(amount: int) -> void:
	current_energy = mini(max_energy, current_energy + amount)
	energy_changed.emit(current_energy, max_energy)


func increase_max_energy(delta: int) -> void:
	max_energy += delta
	energy_changed.emit(current_energy, max_energy)
