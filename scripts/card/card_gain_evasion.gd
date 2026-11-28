class_name GainEvasionCard
extends CardBase
## 获得闪避：下一次受到伤害时 50% 几率完全闪避，成功则消耗。


func play(battle: Node) -> void:
	if battle.has_method("apply_evasion_to_player"):
		battle.call("apply_evasion_to_player")


func get_card_color() -> Color:
	return Color(0.35, 0.72, 0.55)


static func create_nimble_step(p_cost: int = 1) -> GainEvasionCard:
	var c := GainEvasionCard.new()
	c.id = "nimble_step"
	c.display_name = "灵巧步法"
	c.description = "获得闪避：下次受伤时 50% 几率躲避整次攻击，成功后失效。"
	c.cost = p_cost
	return c


static func create_mist_form(p_cost: int = 2) -> GainEvasionCard:
	var c := GainEvasionCard.new()
	c.id = "mist_form"
	c.display_name = "雾影迷踪"
	c.description = "获得闪避（同上）。"
	c.cost = p_cost
	return c
