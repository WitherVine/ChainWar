class_name TurnPhases
extends RefCounted


enum Phase {
	PREPARE,
	DRAW,
	PLAY,
	DISCARD,
	END,
}


const LABELS: Dictionary = {
	Phase.PREPARE: "① 准备阶段",
	Phase.DRAW: "② 摸牌阶段",
	Phase.PLAY: "③ 出牌阶段",
	Phase.DISCARD: "④ 弃牌阶段",
	Phase.END: "⑤ 结束阶段",
}


static func label(p: int) -> String:
	return LABELS.get(p, "?")
