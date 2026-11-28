class_name GainBlockCard
extends CardBase
## 获得防御（护盾）。


@export var block_amount: int = 8


func play(battle: Node) -> void:
	if battle.has_method("apply_block_to_player"):
		battle.call("apply_block_to_player", block_amount)


func get_card_color() -> Color:
	return Color(0.3, 0.5, 0.75)


static func create_guard(p_block: int = 8, p_cost: int = 1) -> GainBlockCard:
	var c := GainBlockCard.new()
	c.id = "guard"
	c.display_name = "防御姿态"
	c.description = "获得 %d 点护盾；护盾优先抵挡伤害，回合结束时清空。" % p_block
	c.cost = p_cost
	c.block_amount = p_block
	return c


static func create_barrier(p_block: int = 14, p_cost: int = 2) -> GainBlockCard:
	var c := GainBlockCard.new()
	c.id = "barrier"
	c.display_name = "坚固壁垒"
	c.description = "获得 %d 点护盾。" % p_block
	c.cost = p_cost
	c.block_amount = p_block
	return c
