class_name SolitaireColumn
extends RefCounted
## 单列接龙：固定花色，任意点数起手，点数递增叠至 K 完成结算，追踪每张牌的出牌方。


var column_suit: int = CardConstants.Suit.SPADE
var cards: Array[PlayingCard] = []
## true=玩家出牌, false=敌方出牌
var _card_owners: Array[bool] = []


func _init(p_suit: int) -> void:
	column_suit = p_suit


func top_rank() -> int:
	if cards.is_empty():
		return 0
	return cards[cards.size() - 1].get_rank_for_play()


func can_accept(card: PlayingCard) -> bool:
	return card.can_play_on_column(column_suit, top_rank())


func push_card(card: PlayingCard, is_player: bool) -> void:
	cards.append(card)
	_card_owners.append(is_player)


func pop_last_added() -> PlayingCard:
	if cards.is_empty():
		return null
	_card_owners.pop_back()
	return cards.pop_back()


func is_complete() -> bool:
	if cards.is_empty():
		return false
	return cards[cards.size() - 1].get_rank_for_play() >= 13


func last_owner_is_player() -> bool:
	if _card_owners.is_empty():
		return false
	return _card_owners[_card_owners.size() - 1]


func card_owner_at(index: int) -> bool:
	if index < 0 or index >= _card_owners.size():
		return false
	return _card_owners[index]


func pop_all_to_discard(discard: Array[PlayingCard]) -> void:
	for c in cards:
		discard.append(c)
	cards.clear()
	_card_owners.clear()


func get_settlement_with_owners() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in range(cards.size()):
		out.append({"card": cards[i], "is_player": _card_owners[i]})
	return out


func get_settlement_order() -> Array[PlayingCard]:
	var out: Array[PlayingCard] = []
	out.assign(cards)
	return out