class_name CardConstants
extends RefCounted


enum Suit { SPADE, HEART, CLUB, DIAMOND, JOKER }
enum CardColor { RED, BLACK }
enum InstantKind { NONE, NORMAL, COUNTER, DELAYED }

## 结算效果类型映射:
##   DAMAGE  = 结算伤害 (deal_damage)
##   DEFENSE = 结算防御 (gain_shield)
##   BUFF    = 结算BUFF/DEBUFF (apply_buff / apply_debuff)
##   SPECIAL = 特殊效果 (抽牌/能量等)
enum SettlementKind { NONE, DAMAGE, BUFF, DEFENSE, SPECIAL }


const SUIT_SYMBOL := {
	Suit.SPADE: "♠",
	Suit.HEART: "♥",
	Suit.CLUB: "♣",
	Suit.DIAMOND: "♦",
	Suit.JOKER: "★",
}


const RANK_LABEL := {
	1: "A", 2: "2", 3: "3", 4: "4", 5: "5", 6: "6", 7: "7", 8: "8",
	9: "9", 10: "10", 11: "J", 12: "Q", 13: "K",
}


static func suit_color(suit: int) -> int:
	match suit:
		Suit.HEART, Suit.DIAMOND:
			return CardColor.RED
		_:
			return CardColor.BLACK


static func rank_label(rank: int) -> String:
	if rank <= 0:
		return "鬼"
	return RANK_LABEL.get(rank, str(rank))


static func column_suits_alternating() -> Array[int]:
	# 从左到右：黑红梅方（红黑交替）
	var suits: Array[int] = []
	suits.assign([Suit.SPADE, Suit.HEART, Suit.CLUB, Suit.DIAMOND])
	return suits
