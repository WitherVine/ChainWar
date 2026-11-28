class_name LevelConfig
extends RefCounted


static func get_level(level_id: int) -> Dictionary:
	match level_id:
		1:
			return {"id": 1, "title": "关卡 1 · 入门", "hint": "熟悉接龙与结算", "player_max_hp": 45, "enemy_max_hp": 28}
		2:
			return {"id": 2, "title": "关卡 2 · 练习", "hint": "敌人生命提升", "player_max_hp": 45, "enemy_max_hp": 36}
		3:
			return {"id": 3, "title": "关卡 3 · 挑战", "hint": "注意 DEBUFF 与封印", "player_max_hp": 48, "enemy_max_hp": 44}
		4:
			return {"id": 4, "title": "关卡 4 · 精英", "hint": "AI 更积极完成接龙", "player_max_hp": 50, "enemy_max_hp": 52}
		5:
			return {"id": 5, "title": "关卡 5 · 首领", "hint": "高强度结算伤害", "player_max_hp": 52, "enemy_max_hp": 60}
		_:
			return {
				"id": level_id,
				"title": "关卡 %d" % level_id,
				"hint": "自定义",
				"player_max_hp": 45,
				"enemy_max_hp": 30 + level_id * 5,
			}


static func level_count() -> int:
	return 5
