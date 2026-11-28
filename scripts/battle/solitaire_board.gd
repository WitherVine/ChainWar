class_name SolitaireBoard
extends RefCounted
## 共用接龙区：4列花色交替；完成 A-K 的列可结算，归属以最后出牌方判定。


var columns: Array[SolitaireColumn] = []


func setup_column_suits(suits: Array[int]) -> void:
	columns.clear()
	for s in suits:
		columns.append(SolitaireColumn.new(s))


func try_play(hand_index: int, hand: Array[PlayingCard], col_index: int, is_player: bool) -> PlayingCard:
	if col_index < 0 or col_index >= columns.size():
		return null
	if hand_index < 0 or hand_index >= hand.size():
		return null
	var card := hand[hand_index]
	if not columns[col_index].can_accept(card):
		return null
	hand.remove_at(hand_index)
	columns[col_index].push_card(card, is_player)
	return card


func get_complete_column_indices() -> Array[int]:
	var out: Array[int] = []
	for i in columns.size():
		if columns[i].is_complete():
			out.append(i)
	return out


func settle_columns_left_to_right() -> Array[Dictionary]:
	var ordered: Array[Dictionary] = []
	for i in columns.size():
		if not columns[i].is_complete():
			continue
		var entries := columns[i].get_settlement_with_owners()
		ordered.append({"entries": entries, "col_index": i})
		columns[i].cards.clear()
		columns[i]._card_owners.clear()
	return ordered
