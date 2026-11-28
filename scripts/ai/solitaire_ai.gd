class_name SolitaireAI
extends RefCounted
## 扑克接龙 AI：中等偏上；完成接龙 / 高威胁 / DEBUFF / 反制 / 鬼牌 / 控手牌。
## 适配共用接龙区，可接续我方打出的牌，优先补全可结算的接龙链。


class Action:
	var kind: String = ""  # play, discard, counter, skip_counter
	var hand_index: int = -1
	var column_index: int = -1
	var discard_indices: Array[int] = []


static func pick_one_play(hand: Array[PlayingCard], board: SolitaireBoard, energy: int) -> Action:
	var batch := decide_play_phase(hand, board, energy)
	if batch.is_empty():
		return null
	return batch[0]


static func decide_play_phase(
	hand: Array[PlayingCard],
	board: SolitaireBoard,
	energy: int,
) -> Array[Action]:
	var actions: Array[Action] = []
	var e_left := energy
	var hand_copy: Array = hand.duplicate()

	for col_i in board.columns.size():
		var col: SolitaireColumn = board.columns[col_i]
		if col.is_complete():
			continue
		var idx := _best_card_for_column(hand_copy, col, e_left, true)
		if idx >= 0:
			var a := Action.new()
			a.kind = "play"
			a.hand_index = idx
			a.column_index = col_i
			actions.append(a)
			e_left -= hand_copy[idx].get_cost()
			hand_copy.remove_at(idx)

	for i in range(hand_copy.size()):
		var c: PlayingCard = hand_copy[i]
		if c.get_cost() > e_left:
			continue
		if c.is_counter():
			continue
		if c.instant_debuff_type >= 0 or c.instant_damage >= 4:
			if _find_column_for(hand_copy, i, board) >= 0:
				var a := Action.new()
				a.kind = "play"
				a.hand_index = i
				a.column_index = _find_column_for(hand_copy, i, board)
				actions.append(a)
				e_left -= c.get_cost()
				hand_copy.remove_at(i)
				break

	for i in range(hand_copy.size()):
		var c: PlayingCard = hand_copy[i]
		if not c.is_joker or c.get_cost() > e_left:
			continue
		var col_i := _best_joker_column(board)
		if col_i >= 0:
			_assign_joker_smart(c, board.columns[col_i])
			var a := Action.new()
			a.kind = "play"
			a.hand_index = i
			a.column_index = col_i
			actions.append(a)
			e_left -= c.get_cost()
			hand_copy.remove_at(i)
			break

	var i := 0
	while i < hand_copy.size():
		var c: PlayingCard = hand_copy[i]
		if c.get_cost() > e_left:
			i += 1
			continue
		var col_i := _find_column_for(hand_copy, i, board)
		if col_i >= 0:
			var a := Action.new()
			a.kind = "play"
			a.hand_index = i
			a.column_index = col_i
			actions.append(a)
			e_left -= c.get_cost()
			hand_copy.remove_at(i)
		else:
			i += 1
	return actions


static func should_counter(hand: Array[PlayingCard], energy: int) -> int:
	for i in range(hand.size()):
		var c: PlayingCard = hand[i]
		if c.is_counter() and c.get_cost() <= energy:
			return i
	return -1


static func decide_discard(hand: Array[PlayingCard], must_discard: int) -> Array[int]:
	var scored: Array = []
	for i in range(hand.size()):
		var c: PlayingCard = hand[i]
		var score := c.rank
		if c.is_joker:
			score = 20
		if c.is_counter():
			score = 15
		if c.has_settlement() and c.settle_damage_a > 0:
			score -= 3
		scored.append({"i": i, "s": score})
	scored.sort_custom(func(a, b): return a.s < b.s)
	var out: Array[int] = []
	for j in range(min(must_discard, scored.size())):
		out.append(int(scored[j]["i"]))
	return out


static func _best_card_for_column(hand: Array, col: SolitaireColumn, energy: int, prefer_high: bool) -> int:
	var best := -1
	var best_rank := -1
	for i in range(hand.size()):
		var c: PlayingCard = hand[i]
		if c.get_cost() > energy:
			continue
		if not col.can_accept(c):
			continue
		var r := c.get_rank_for_play()
		if prefer_high and r >= best_rank:
			best_rank = r
			best = i
		elif not prefer_high and (best < 0 or r < best_rank):
			best_rank = r
			best = i
	return best


static func _find_column_for(hand: Array, idx: int, board: SolitaireBoard) -> int:
	var c: PlayingCard = hand[idx]
	for i in range(board.columns.size()):
		if board.columns[i].can_accept(c):
			return i
	return -1


static func _best_joker_column(board: SolitaireBoard) -> int:
	var best_col := -1
	var best_need := 99
	for i in range(board.columns.size()):
		var col: SolitaireColumn = board.columns[i]
		if col.is_complete():
			continue
		var need := 1 if col.top_rank() <= 0 else col.top_rank() + 1
		if need < best_need:
			best_need = need
			best_col = i
	return best_col


static func _assign_joker_smart(c: PlayingCard, col: SolitaireColumn) -> void:
	c.joker_as_suit = col.column_suit
	c.joker_as_rank = 1 if col.top_rank() <= 0 else col.top_rank() + 1
