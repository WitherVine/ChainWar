class_name ApplyVulnerableCard
extends CardBase
## 对敌人施加易伤（持续若干玩家回合，每回合开始递减）。


@export var vulnerable_duration: int = 2


func play(battle: Node) -> void:
	if battle.has_method("apply_vulnerable_to_enemy"):
		battle.call("apply_vulnerable_to_enemy", vulnerable_duration)


func get_card_color() -> Color:
	return Color(0.55, 0.35, 0.65)


static func create_weakspot(turns: int = 2, p_cost: int = 1) -> ApplyVulnerableCard:
	var c := ApplyVulnerableCard.new()
	c.id = "weak_spot"
	c.display_name = "弱点识破"
	c.description = "敌人获得易伤 %d 回合：期间受到的伤害翻倍。" % turns
	c.cost = p_cost
	c.vulnerable_duration = turns
	return c


static func create_mark_prey(turns: int = 3, p_cost: int = 2) -> ApplyVulnerableCard:
	var c := ApplyVulnerableCard.new()
	c.id = "mark_prey"
	c.display_name = "猎物标记"
	c.description = "敌人获得易伤 %d 回合。" % turns
	c.cost = p_cost
	c.vulnerable_duration = turns
	return c
