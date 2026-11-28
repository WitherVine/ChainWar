class_name BerserkPriceCard
extends CardBase
## 高爆发 + 本回合剩余时间禁止出牌（打完这张后不能再打）。


@export var damage: int = 14


func play(battle: Node) -> void:
	if battle.has_method("deal_damage_to_enemy"):
		battle.call("deal_damage_to_enemy", damage)
	if battle.has_method("apply_player_cannot_play_rest_of_turn"):
		battle.call("apply_player_cannot_play_rest_of_turn")


func get_card_color() -> Color:
	return Color(0.6, 0.15, 0.2)


func triggers_player_attack_animation() -> bool:
	return true


static func create_overheat(p_damage: int = 14, p_cost: int = 2) -> BerserkPriceCard:
	var c := BerserkPriceCard.new()
	c.id = "overheat"
	c.display_name = "过载斩击"
	c.description = "造成 %d 点伤害；本回合无法再打出其它卡牌。" % p_damage
	c.cost = p_cost
	c.damage = p_damage
	return c


static func create_reckless(p_damage: int = 10, p_cost: int = 1) -> BerserkPriceCard:
	var c := BerserkPriceCard.new()
	c.id = "reckless"
	c.display_name = "鲁莽挥击"
	c.description = "造成 %d 点伤害；本回合无法再打出其它卡牌。" % p_damage
	c.cost = p_cost
	c.damage = p_damage
	return c
