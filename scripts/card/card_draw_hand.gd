class_name ExtraDrawCard
extends CardBase
## 额外抽牌（受手牌上限约束）。


@export var draw_count: int = 2


func play(battle: Node) -> void:
	if battle.has_method("draw_cards_extra"):
		battle.call("draw_cards_extra", draw_count)


func get_card_color() -> Color:
	return Color(0.85, 0.65, 0.25)


static func create_scout(p_draw: int = 2, p_cost: int = 1) -> ExtraDrawCard:
	var c := ExtraDrawCard.new()
	c.id = "scout"
	c.display_name = "战术侦察"
	c.description = "额外抽取 %d 张牌（不超过手牌上限）。" % p_draw
	c.cost = p_cost
	c.draw_count = p_draw
	return c


static func create_bulk_draw(p_draw: int = 3, p_cost: int = 2) -> ExtraDrawCard:
	var c := ExtraDrawCard.new()
	c.id = "bulk_draw"
	c.display_name = "紧急补给"
	c.description = "额外抽取 %d 张牌。" % p_draw
	c.cost = p_cost
	c.draw_count = p_draw
	return c
