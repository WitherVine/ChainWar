class_name HealCard
extends CardBase
## 辅助牌（回血）：恢复玩家生命，不超过上限。


@export var heal_amount: int = 5


func _init() -> void:
	if id.is_empty():
		id = "heal_default"


func play(battle: Node) -> void:
	if battle.has_method("heal_player"):
		battle.call("heal_player", heal_amount)


func get_card_color() -> Color:
	return Color(0.22, 0.65, 0.35)


static func create_bandage(p_heal: int = 5, p_cost: int = 1) -> HealCard:
	var c := HealCard.new()
	c.id = "bandage"
	c.display_name = "包扎"
	c.description = "回复 %d 点生命。" % p_heal
	c.cost = p_cost
	c.heal_amount = p_heal
	return c
