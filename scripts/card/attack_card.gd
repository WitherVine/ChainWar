class_name AttackCard
extends CardBase
## 攻击牌：对敌人造成固定伤害。


@export var damage: int = 6


func _init() -> void:
	if id.is_empty():
		id = "attack_default"


func play(battle: Node) -> void:
	# 不引用 BattleController 类型名，避免与战斗场景脚本的解析顺序/循环依赖冲突。
	if battle.has_method("deal_damage_to_enemy"):
		battle.call("deal_damage_to_enemy", damage)


func get_card_color() -> Color:
	return Color(0.75, 0.25, 0.22)


func triggers_player_attack_animation() -> bool:
	return true


static func create_strike(p_damage: int = 6, p_cost: int = 1) -> AttackCard:
	var c := AttackCard.new()
	c.id = "strike"
	c.display_name = "打击"
	c.description = "造成 %d 点伤害。" % p_damage
	c.cost = p_cost
	c.damage = p_damage
	return c


static func create_heavy_swing(p_damage: int = 12, p_cost: int = 2) -> AttackCard:
	var c := AttackCard.new()
	c.id = "heavy_swing"
	c.display_name = "重击"
	c.description = "造成 %d 点伤害。" % p_damage
	c.cost = p_cost
	c.damage = p_damage
	return c
