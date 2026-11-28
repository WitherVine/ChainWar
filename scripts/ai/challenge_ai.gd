class_name ChallengeAI
extends RefCounted
## 挑战模式智能AI：比普通AI更积极、更策略化。


class Action:
	var kind: String = ""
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
	var used_indices: Array[int] = []

	# 阶段1：优先完成即将结算的列（差1~2张牌即完成的高价值列）
	var near_complete_cols := _near_complete_columns(board)
	for col_entry in near_complete_cols:
		if e_left <= 0:
			break
		var col_i: int = col_entry.column
		var idx := _best_card_for_column(hand_copy, board.columns[col_i], e_left, false)
		if idx >= 0:
			var a := Action.new()
			a.kind = "play"
			a.hand_index = idx
			a.column_index = col_i
			actions.append(a)
			e_left -= hand_copy[idx].get_cost()
			used_indices.append(idx)
			hand_copy.remove_at(idx)

	# 阶段2：高价值效果牌（高伤害/高护盾/高DEBUFF）
	if e_left > 0:
		var high_val_idx := _pick_highest_value_card(hand_copy, board, e_left)
		if high_val_idx >= 0:
			var col_i := _find_column_for(hand_copy, high_val_idx, board)
			if col_i >= 0:
				var a := Action.new()
				a.kind = "play"
				a.hand_index = high_val_idx
				a.column_index = col_i
				actions.append(a)
				e_left -= hand_copy[high_val_idx].get_cost()
				hand_copy.remove_at(high_val_idx)

	# 阶段3：鬼牌 — 用于完成即将结算的列
	if e_left > 0:
		for i in range(hand_copy.size()):
			var c: PlayingCard = hand_copy[i]
			if not c.is_joker or c.get_cost() > e_left:
				continue
			var best_col := _best_joker_column(board)
			if best_col >= 0:
				_assign_joker_smart(c, board.columns[best_col])
				var a := Action.new()
				a.kind = "play"
				a.hand_index = i
				a.column_index = best_col
				actions.append(a)
				e_left -= c.get_cost()
				hand_copy.remove_at(i)
				break

	# 阶段4：常规出牌 — 按价值排序填充剩余列
	var remaining_indices := _sort_by_settle_value(hand_copy)
	for entry in remaining_indices:
		if e_left <= 0:
			break
		var c: PlayingCard = hand_copy[entry.idx]
		if c.is_counter():
			continue
		if c.get_cost() > e_left:
			continue
		var col_i := _find_column_for_at(hand_copy, entry.idx, board)
		if col_i >= 0:
			var a := Action.new()
			a.kind = "play"
			a.hand_index = entry.idx
			a.column_index = col_i
			actions.append(a)
			e_left -= c.get_cost()

	# 阶段5：如果还有能量，尝试打出反制牌作为普通攻击（有价值时）
	if e_left > 0:
		for i in range(hand_copy.size()):
			var c: PlayingCard = hand_copy[i]
			if not c.is_counter() or c.get_cost() > e_left:
				continue
			var col_i := _find_column_for_at(hand_copy, i, board)
			if col_i >= 0:
				var a := Action.new()
				a.kind = "play"
				a.hand_index = i
				a.column_index = col_i
				actions.append(a)
				e_left -= c.get_cost()
				break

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
			score = 30
		if c.is_counter():
			score = 25
		if c.has_settlement():
			var settle_val := _settle_value(c)
			score -= settle_val * 2
		if c.is_instant() and not c.is_counter():
			score -= int(float(c.instant_damage) * 1.5) + c.instant_shield + c.instant_heal * 2
		scored.append({"i": i, "s": score})
	scored.sort_custom(func(a, b): return a.s < b.s)
	var out: Array[int] = []
	for j in range(min(must_discard, scored.size())):
		out.append(int(scored[j]["i"]))
	return out


## ──── 辅助：列评估 ────

class ColumnScore:
	var column: int = -1
	var cards_to_complete: int = 99
	var settle_value: int = 0


static func _near_complete_columns(board: SolitaireBoard) -> Array:
	var result: Array = []
	for col_i in board.columns.size():
		var col: SolitaireColumn = board.columns[col_i]
		if col.is_complete():
			continue
		var needed: int = 14 - col.top_rank()
		if needed <= 0:
			needed = 14
		var settle_val := _column_settle_value(col)
		result.append({"column": col_i, "needed": needed, "value": settle_val})
	result.sort_custom(func(a, b):
		if a.needed != b.needed:
			return a.needed < b.needed
		return a.value > b.value
	)
	return result


static func _column_settle_value(col: SolitaireColumn) -> int:
	var val := 0
	for c in col.cards:
		if c.has_settlement():
			val += _settle_value(c)
	return val


static func _settle_value(card: PlayingCard) -> int:
	var val := 0
	if card.settlement_kind == CardConstants.SettlementKind.DAMAGE:
		val += card.settle_damage_a * card.settle_damage_b
	elif card.settlement_kind == CardConstants.SettlementKind.DEFENSE:
		val += card.settle_shield_a * card.settle_shield_b
	elif card.settlement_kind == CardConstants.SettlementKind.BUFF:
		val += max(card.settle_buff_stacks, card.settle_debuff_stacks) * 3
	for eid in card.effect_id_list:
		var e: Dictionary = EffectCatalog.get_effect_by_id(eid)
		var cat: String = str(e.get("category", ""))
		if cat == "settle_damage":
			val += int(e.get("damage_a", 0)) * int(e.get("damage_b", 1))
		elif cat == "settle_defense":
			val += int(e.get("shield_a", 0)) * int(e.get("shield_b", 1))
		elif cat == "settle_buff":
			val += max(int(e.get("buff_stacks", 1)), int(e.get("debuff_stacks", 1))) * 3
	return val


## ──── 辅助：选牌 ────

static func _pick_highest_value_card(hand: Array, board: SolitaireBoard, energy: int) -> int:
	var best_idx := -1
	var best_score := -1
	for i in range(hand.size()):
		var c: PlayingCard = hand[i]
		if c.is_counter() or c.is_joker:
			continue
		if c.get_cost() > energy:
			continue
		if _find_column_for(hand, i, board) < 0:
			continue
		var score := _card_play_score(c)
		if score > best_score:
			best_score = score
			best_idx = i
	return best_idx


static func _card_play_score(card: PlayingCard) -> int:
	var s := 0
	s += card.instant_damage * 3
	s += card.instant_shield * 2
	s += card.instant_heal * 2
	if card.instant_buff_type >= 0:
		s += card.instant_buff_stacks * 4
	if card.instant_debuff_type >= 0:
		s += card.instant_debuff_stacks * 5
	if card.settlement_kind == CardConstants.SettlementKind.DAMAGE:
		s += card.settle_damage_a * card.settle_damage_b * 2
	elif card.settlement_kind == CardConstants.SettlementKind.DEFENSE:
		s += card.settle_shield_a * card.settle_shield_b
	elif card.settlement_kind == CardConstants.SettlementKind.BUFF:
		s += max(card.settle_buff_stacks, card.settle_debuff_stacks) * 4
	for eid in card.effect_id_list:
		var e: Dictionary = EffectCatalog.get_effect_by_id(eid)
		var cat: String = str(e.get("category", ""))
		if cat == "settle_damage":
			s += int(e.get("damage_a", 0)) * int(e.get("damage_b", 1)) * 2
		elif cat == "settle_defense":
			s += int(e.get("shield_a", 0)) * int(e.get("shield_b", 1))
		elif cat == "settle_buff":
			s += max(int(e.get("buff_stacks", 1)), int(e.get("debuff_stacks", 1))) * 3
	return s


static func _sort_by_settle_value(hand: Array) -> Array:
	var entries: Array = []
	for i in range(hand.size()):
		var c: PlayingCard = hand[i]
		var score := _card_play_score(c)
		entries.append({"idx": i, "score": score})
	entries.sort_custom(func(a, b): return a.score > b.score)
	return entries


static func _best_card_for_column(hand: Array, col: SolitaireColumn, energy: int, prefer_high: bool) -> int:
	var best := -1
	var best_score := -1
	for i in range(hand.size()):
		var c: PlayingCard = hand[i]
		if c.is_counter() or c.is_joker:
			continue
		if c.get_cost() > energy:
			continue
		if not col.can_accept(c):
			continue
		var score := _card_play_score(c)
		if score > best_score:
			best_score = score
			best = i
	return best


static func _find_column_for(hand: Array, idx: int, board: SolitaireBoard) -> int:
	return _find_column_for_at(hand, idx, board)


static func _find_column_for_at(hand: Array, idx: int, board: SolitaireBoard) -> int:
	var c: PlayingCard = hand[idx]
	for i in range(board.columns.size()):
		if board.columns[i].can_accept(c):
			return i
	return -1


## ──── 鬼牌智能 ────

static func _best_joker_column(board: SolitaireBoard) -> int:
	var best_col := -1
	var best_score := -1
	for i in range(board.columns.size()):
		var col: SolitaireColumn = board.columns[i]
		if col.is_complete():
			continue
		var settle_val := _column_settle_value(col)
		var remaining := 14 - col.top_rank()
		if remaining <= 0:
			remaining = 1
		var score := settle_val * 3 - remaining
		if score > best_score:
			best_score = score
			best_col = i
	return best_col


static func _assign_joker_smart(c: PlayingCard, col: SolitaireColumn) -> void:
	if col.is_complete():
		c.joker_as_suit = col.column_suit
		c.joker_as_rank = col.top_rank() + 1
		return
	c.joker_as_suit = col.column_suit
	c.joker_as_rank = col.top_rank() + 1
