class_name DeckConfig
extends RefCounted
## 花色→效果绑定配置，支持最多2效果/每张牌，支持序列化。


static func make_key(suit: int, rank: int) -> String:
	return "%d_%d" % [suit, rank]

static func make_label(suit: int, rank: int) -> String:
	return "%s%s" % [CardConstants.rank_label(rank), CardConstants.SUIT_SYMBOL[suit]]

var _entries: Dictionary = {}

func add_entry(suit: int, rank: int, effect_id: String) -> void:
	if effect_id.is_empty():
		return
	var key: String = make_key(suit, rank)
	if not _entries.has(key):
		_entries[key] = [effect_id]
		return
	var existing: Array = _entries[key]
	var arr: Array[String] = []
	arr.assign(existing)
	if arr.size() >= 2:
		return
	if effect_id not in arr:
		arr.append(effect_id)
	_entries[key] = arr

func get_entries(suit: int, rank: int) -> Array[String]:
	var key: String = make_key(suit, rank)
	if not _entries.has(key):
		return []
	var existing: Array = _entries[key]
	var arr: Array[String] = []
	arr.assign(existing)
	return arr

func set_entries(suit: int, rank: int, ids: Array[String]) -> void:
	var key := make_key(suit, rank)
	if ids.is_empty():
		_entries.erase(key)
		return
	var arr: Array[String] = []
	for v in ids:
		var s := str(v)
		if not s.is_empty():
			arr.append(s)
	if arr.is_empty():
		_entries.erase(key)
	else:
		_entries[key] = arr

func get_entry(suit: int, rank: int) -> String:
	var arr := get_entries(suit, rank)
	return arr[0] if arr.size() > 0 else ""

func has_entry(suit: int, rank: int) -> bool:
	return get_entries(suit, rank).size() > 0

func remove_entry(suit: int, rank: int, effect_id: String) -> void:
	var arr := get_entries(suit, rank)
	var idx := arr.find(effect_id)
	if idx >= 0:
		arr.remove_at(idx)
	set_entries(suit, rank, arr)

func clear_entries(suit: int, rank: int) -> void:
	var key := make_key(suit, rank)
	_entries.erase(key)

func get_all_entries() -> Dictionary:
	return _entries.duplicate()

func get_total_cost(suit: int, rank: int) -> int:
	var total := 0
	for eid in get_entries(suit, rank):
		total += EffectCatalog.get_effect_cost(eid)
	return total

func is_complete_for_side(player_is_red: bool) -> bool:
	var suits: Array[int] = []
	if player_is_red:
		suits.assign([CardConstants.Suit.HEART, CardConstants.Suit.DIAMOND])
	else:
		suits.assign([CardConstants.Suit.SPADE, CardConstants.Suit.CLUB])
	for s in suits:
		for r in range(1, 14):
			if get_entries(s, r).is_empty():
				return false
	return true

func to_dict() -> Dictionary:
	var ser: Dictionary = {}
	for key in _entries:
		var arr = _entries[key]
		if arr is Array:
			var parts: Array[String]
			parts.assign(arr)
			ser[key] = ",".join(parts)
		else:
			ser[key] = str(arr)
	return {"entries": ser}

func from_dict(d: Dictionary) -> void:
	_entries.clear()
	if d.has("entries"):
		var ser: Dictionary = d.entries
		for key in ser:
			var val := str(ser[key])
			if val.contains(","):
				var ids: Array[String] = []
				for part in val.split(","):
					var s := part.strip_edges()
					if not s.is_empty():
						ids.append(s)
				if ids.size() > 0:
					_entries[key] = ids
			elif not val.is_empty():
				_entries[key] = [val]

## 新手默认卡组：即时为主、无DEBUFF、盾奶充足、渐进学习
static func default_config() -> DeckConfig:
	var cfg := DeckConfig.new()
	var suit_ids := [CardConstants.Suit.HEART, CardConstants.Suit.DIAMOND]

	var single_map: Dictionary = {}
	single_map[1] = ["ins_shield_2", "ins_heal_1"]
	single_map[2] = ["ins_shield_4", "ins_heal_2"]
	single_map[3] = ["cnt_dmg_3", "ins_over_1"]
	single_map[4] = ["set_dmg_3x1", "set_shd_4x1"]
	single_map[5] = ["set_regen_3", "set_fortify_1"]
	single_map[6] = ["set_dmg_3x2", "set_shd_5x1"]
	single_map[7] = ["set_vuln_1", "set_weak_1"]
	single_map[8] = ["set_dmg_4x2", "set_shd_4x2"]
	single_map[9] = ["set_poison_4", "set_bleed_1"]

	var dual_map: Dictionary = {}
	dual_map[10] = [["set_dmg_5x2", "ins_shield_2"], ["set_shd_5x2", "ins_heal_1"]]
	dual_map[11] = [["set_pierce_1", "ins_over_1"], ["set_power_1", "ins_shield_2"]]
	dual_map[12] = [["set_berserk_1", "set_dmg_3x2"], ["set_immune_1", "set_shd_4x2"]]
	dual_map[13] = [["set_dmg_4x3", "ins_over_1"], ["set_shd_5x3", "ins_heal_2"]]

	for sid in suit_ids:
		for r in range(1, 14):
			if dual_map.has(r):
				var pair: Array = dual_map[r][sid % 2]
				cfg.add_entry(sid, r, pair[0])
				cfg.add_entry(sid, r, pair[1])
			elif single_map.has(r):
				cfg.add_entry(sid, r, single_map[r][sid % 2])
	return cfg
