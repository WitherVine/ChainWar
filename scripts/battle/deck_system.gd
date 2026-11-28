class_name DeckSystem
extends RefCounted
## 牌库 / 手牌 / 弃牌；空库时洗入弃牌堆。


signal hand_changed

const HAND_LIMIT := 10

var draw_pile: Array[PlayingCard] = []
var hand: Array[PlayingCard] = []
var discard_pile: Array[PlayingCard] = []

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.randomize()


func set_seed(s: int) -> void:
	_rng.seed = s


func setup(initial: Array[PlayingCard]) -> void:
	draw_pile.clear()
	hand.clear()
	discard_pile.clear()
	for c in initial:
		draw_pile.append(c.duplicate_card())
	shuffle_draw()
	hand_changed.emit()


func shuffle_draw() -> void:
	for i in range(draw_pile.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var t := draw_pile[i]
		draw_pile[i] = draw_pile[j]
		draw_pile[j] = t


func draw_pile_count() -> int:
	return draw_pile.size()


func discard_count() -> int:
	return discard_pile.size()


func total_remaining_in_cycle() -> int:
	return draw_pile_count() + hand.size() + discard_count()


func _recycle_discard() -> void:
	if discard_pile.is_empty():
		return
	draw_pile.append_array(discard_pile)
	discard_pile.clear()
	shuffle_draw()


func draw_one() -> PlayingCard:
	if draw_pile.is_empty():
		_recycle_discard()
	if draw_pile.is_empty():
		return null
	var c: PlayingCard = draw_pile.pop_back()
	hand.append(c)
	return c


func draw_cards(count: int) -> int:
	var n := 0
	for i in count:
		if draw_one() == null:
			break
		n += 1
	if n > 0:
		hand_changed.emit()
	return n


func pop_from_draw() -> PlayingCard:
	if draw_pile.is_empty():
		_recycle_discard()
	if draw_pile.is_empty():
		return null
	return draw_pile.pop_back()


func discard_card(card: PlayingCard) -> void:
	discard_pile.append(card)


func discard_cards(cards: Array[PlayingCard]) -> void:
	for c in cards:
		discard_pile.append(c)


func discard_entire_hand() -> void:
	for c in hand:
		discard_pile.append(c)
	hand.clear()
	hand_changed.emit()


func discard_hand_indices(indices: Array[int]) -> void:
	indices.sort()
	indices.reverse()
	for idx in indices:
		if idx >= 0 and idx < hand.size():
			discard_pile.append(hand[idx])
			hand.remove_at(idx)
	hand_changed.emit()


func remove_from_hand_index(idx: int) -> PlayingCard:
	if idx < 0 or idx >= hand.size():
		return null
	var c: PlayingCard = hand[idx]
	hand.remove_at(idx)
	hand_changed.emit()
	return c


func peek(idx: int) -> PlayingCard:
	if idx < 0 or idx >= hand.size():
		return null
	return hand[idx]
