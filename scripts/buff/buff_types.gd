class_name BuffTypes
extends RefCounted
## BUFF / DEBUFF 类型与图标（UI 飘字用）。


enum Type {
	PIERCE,       # 穿刺
	REGEN,        # 自愈
	IMMUNE,       # 免疫
	POWER,        # 力量
	FORTIFY,      # 坚壁
	BERSERK,      # 狂暴
	OVERFLOW,     # 溢流
	VULNERABLE,   # 易伤
	WEAK,         # 无力
	WOUNDED,      # 重伤
	POISON,       # 中毒
	BLEED,        # 流血
	RADIATION,    # 辐射
	SEAL,         # 封印
}


const ICONS: Dictionary = {
	Type.PIERCE: "⚔️",
	Type.REGEN: "❤️",
	Type.IMMUNE: "🛡️",
	Type.POWER: "🔥",
	Type.FORTIFY: "🛡️",
	Type.BERSERK: "💢",
	Type.OVERFLOW: "⚡",
	Type.VULNERABLE: "⚠️",
	Type.WEAK: "💔",
	Type.WOUNDED: "🚫",
	Type.POISON: "☠️",
	Type.BLEED: "🩸",
	Type.RADIATION: "☢️",
	Type.SEAL: "🔒",
}


const NAMES: Dictionary = {
	Type.PIERCE: "穿刺",
	Type.REGEN: "自愈",
	Type.IMMUNE: "免疫",
	Type.POWER: "力量",
	Type.FORTIFY: "坚壁",
	Type.BERSERK: "狂暴",
	Type.OVERFLOW: "溢流",
	Type.VULNERABLE: "易伤",
	Type.WEAK: "无力",
	Type.WOUNDED: "重伤",
	Type.POISON: "中毒",
	Type.BLEED: "流血",
	Type.RADIATION: "辐射",
	Type.SEAL: "封印",
}


static func is_positive(t: int) -> bool:
	return t <= Type.OVERFLOW


const DESCRIPTIONS: Dictionary = {
	Type.PIERCE: "对护盾造成两倍伤害",
	Type.REGEN: "回合开始时回复 2×层数 生命",
	Type.IMMUNE: "每层抵挡 2 层负面效果",
	Type.POWER: "对敌方造成 2倍 伤害",
	Type.FORTIFY: "获得护盾量 ×2^层数",
	Type.BERSERK: "扣 10%×层数 生命，伤害 +25%×层数",
	Type.OVERFLOW: "打出时立即获得 6×层数 能量",
	Type.VULNERABLE: "受到伤害 +20%×层数",
	Type.WEAK: "获得护盾 -50%×层数",
	Type.WOUNDED: "回复的生命值 -50%×层数",
	Type.POISON: "回合开始时受 层数 伤害",
	Type.BLEED: "回合结束伤害 = 层数×本回合耗能量",
	Type.RADIATION: "回合开始时受层数伤害（可被护盾抵挡）；命中附加 50%层数 中毒",
	Type.SEAL: "生效时立即扣除 20% 能量上限的能量",
}


static func display(t: int, stacks: int) -> String:
	return "%s%s×%d" % [ICONS.get(t, "?"), NAMES.get(t, "?"), stacks]
