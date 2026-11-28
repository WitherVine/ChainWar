class_name CardBase
extends PlayingCard
## 兼容旧框架：CardBase 即 PlayingCard。


func triggers_player_attack_animation() -> bool:
	return settlement_kind == CardConstants.SettlementKind.DAMAGE and settle_damage_a > 0


static func from_duplicate(source: CardBase) -> CardBase:
	return source.duplicate(true) as CardBase
