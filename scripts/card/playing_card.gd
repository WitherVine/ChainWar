class_name PlayingCard
extends Resource
## 扑克牌：点数=费用，花色=接龙列；即时/结算效果。


@export var id: String = ""
@export var rank: int = 1          # 1=A … 13=K；鬼牌=0
@export var suit: int = CardConstants.Suit.SPADE
@export var is_joker: bool = false

@export var display_name: String = ""
@export var description: String = ""
@export var effect_text: String = ""

@export var instant_kind: int = CardConstants.InstantKind.NONE
@export var settlement_kind: int = CardConstants.SettlementKind.NONE

# 即时
@export var instant_damage: int = 0
@export var instant_shield: int = 0
@export var instant_heal: int = 0
@export var instant_buff_type: int = -1
@export var instant_buff_stacks: int = 0
@export var instant_debuff_type: int = -1
@export var instant_debuff_stacks: int = 0
@export var delayed_turns: int = 0

# 结算 A×B
@export var settle_damage_a: int = 0
@export var settle_damage_b: int = 0
@export var settle_shield_a: int = 0
@export var settle_shield_b: int = 0
@export var settle_buff_type: int = -1
@export var settle_buff_stacks: int = 0
@export var settle_debuff_type: int = -1
@export var settle_debuff_stacks: int = 0
@export var settle_special_id: String = ""

@export var effect_id_list: Array[String] = []

# 鬼牌打出时由玩家/AI 指定
var joker_as_rank: int = 0
var joker_as_suit: int = -1


func _init() -> void:
	pass


func get_cost() -> int:
	if is_joker:
		return 1
	return rank


## 兼容旧代码中的 .cost 访问
var cost: int:
	get:
		return get_cost()


func get_rank_for_play() -> int:
	if is_joker and joker_as_rank > 0:
		return joker_as_rank
	return rank


func get_suit_for_play() -> int:
	if is_joker and joker_as_suit >= 0:
		return joker_as_suit
	return suit


func get_card_color() -> Color:
	if is_joker:
		return Color(0.45, 0.2, 0.65)
	var c := CardConstants.suit_color(suit)
	if c == CardConstants.CardColor.RED:
		return Color(0.92, 0.25, 0.22)
	return Color(0.15, 0.15, 0.18)


func get_suit_symbol() -> String:
	return CardConstants.SUIT_SYMBOL.get(get_suit_for_play(), "?")


func get_rank_text() -> String:
	return CardConstants.rank_label(get_rank_for_play())


func can_play_on_column(column_suit: int, top_rank: int) -> bool:
	if is_joker:
		return true
	if get_suit_for_play() != column_suit:
		return false
	if top_rank <= 0:
		return true
	return get_rank_for_play() > top_rank


func is_counter() -> bool:
	return instant_kind == CardConstants.InstantKind.COUNTER


func is_instant() -> bool:
	if instant_kind != CardConstants.InstantKind.NONE:
		return true
	for eid in effect_id_list:
		var e: Dictionary = EffectCatalog.get_effect_by_id(eid)
		if str(e.get("category", "")).begins_with("instant"):
			return true
	return false


func has_settlement() -> bool:
	if settlement_kind != CardConstants.SettlementKind.NONE:
		return true
	for eid in effect_id_list:
		var e: Dictionary = EffectCatalog.get_effect_by_id(eid)
		if str(e.get("category", "")).begins_with("settle"):
			return true
	return false


func duplicate_card() -> PlayingCard:
	var c: PlayingCard = duplicate(true)
	return c


## 兼容旧 CardBase 接口
func can_play(_battle: Node) -> bool:
	return true


func play(battle: Node) -> void:
	var bc := battle as BattleController
	if bc:
		apply_instant(bc, true)


## 执行即时效果（打出到接龙区时）
func apply_instant(battle: BattleController, is_player_card: bool) -> void:
	if instant_kind == CardConstants.InstantKind.NONE:
		pass
	else:
		var src: Combatant = battle.get_player() if is_player_card else battle.get_enemy()
		var tgt: Combatant = battle.get_enemy() if is_player_card else battle.get_player()
		if instant_damage > 0:
			battle.deal_damage_from_card(src, tgt, instant_damage)
		if instant_shield > 0:
			src.add_block(instant_shield)
		if instant_heal > 0:
			src.heal(instant_heal)
		if instant_buff_type == BuffTypes.Type.OVERFLOW:
			if src.has_method("gain_energy_temp"):
				src.gain_energy_temp(instant_buff_stacks * 6)
		elif instant_buff_type >= 0:
			src.buffs.add_buff(instant_buff_type, instant_buff_stacks)
		if instant_debuff_type == BuffTypes.Type.SEAL:
			_deduct_seal_energy(tgt, instant_debuff_stacks)
		elif instant_debuff_type >= 0:
			tgt.buffs.try_add_debuff(instant_debuff_type, instant_debuff_stacks)

	for eid in effect_id_list:
		var e: Dictionary = EffectCatalog.get_effect_by_id(eid)
		var cat: String = str(e.get("category", ""))
		if not cat.begins_with("instant"):
			continue
		var src: Combatant = battle.get_player() if is_player_card else battle.get_enemy()
		var tgt: Combatant = battle.get_enemy() if is_player_card else battle.get_player()
		var dmg: int = int(e.get("damage", 0))
		if dmg > 0:
			battle.deal_damage_from_card(src, tgt, dmg)
		var shd: int = int(e.get("shield", 0))
		if shd > 0:
			src.add_block(shd)
		var heal: int = int(e.get("heal", 0))
		if heal > 0:
			src.heal(heal)
		var bt: int = int(e.get("buff_type", -1))
		if bt == BuffTypes.Type.OVERFLOW:
			if src.has_method("gain_energy_temp"):
				src.gain_energy_temp(int(e.get("buff_stacks", 1)) * 6)
		elif bt >= 0:
			src.buffs.add_buff(bt, int(e.get("buff_stacks", 1)))
		var dt: int = int(e.get("debuff_type", -1))
		if dt == BuffTypes.Type.SEAL:
			_deduct_seal_energy(tgt, int(e.get("debuff_stacks", 1)))
		elif dt >= 0:
			tgt.buffs.try_add_debuff(dt, int(e.get("debuff_stacks", 1)))


## 执行结算效果（结算阶段，按列从下到上）
func apply_settlement(battle: BattleController, is_player_card: bool) -> void:
	match settlement_kind:
		CardConstants.SettlementKind.DAMAGE:
			var src: Combatant = battle.get_player() if is_player_card else battle.get_enemy()
			var tgt: Combatant = battle.get_enemy() if is_player_card else battle.get_player()
			for i in settle_damage_b:
				battle.deal_damage_from_card(src, tgt, settle_damage_a)
		CardConstants.SettlementKind.DEFENSE:
			var owner: Combatant = battle.get_player() if is_player_card else battle.get_enemy()
			owner.add_block(settle_shield_a * settle_shield_b)
		CardConstants.SettlementKind.BUFF:
			var owner: Combatant = battle.get_player() if is_player_card else battle.get_enemy()
			var opponent: Combatant = battle.get_enemy() if is_player_card else battle.get_player()
			if settle_buff_type >= 0:
				owner.buffs.add_buff(settle_buff_type, settle_buff_stacks)
			if settle_debuff_type == BuffTypes.Type.SEAL:
				_deduct_seal_energy(opponent, settle_debuff_stacks)
			elif settle_debuff_type >= 0:
				opponent.buffs.try_add_debuff(settle_debuff_type, settle_debuff_stacks)
		CardConstants.SettlementKind.SPECIAL:
			_apply_special_settlement(battle, is_player_card)

	for eid in effect_id_list:
		var e: Dictionary = EffectCatalog.get_effect_by_id(eid)
		var cat: String = str(e.get("category", ""))
		if not cat.begins_with("settle"):
			continue
		var src: Combatant = battle.get_player() if is_player_card else battle.get_enemy()
		var tgt: Combatant = battle.get_enemy() if is_player_card else battle.get_player()
		match cat:
			"settle_damage":
				for _i in range(int(e.get("damage_b", 1))):
					battle.deal_damage_from_card(src, tgt, int(e.get("damage_a", 0)))
			"settle_defense":
				src.add_block(int(e.get("shield_a", 0)) * int(e.get("shield_b", 1)))
			"settle_buff":
				var bt: int = int(e.get("buff_type", -1))
				if bt >= 0:
					src.buffs.add_buff(bt, int(e.get("buff_stacks", 1)))
				var dt: int = int(e.get("debuff_type", -1))
				if dt == BuffTypes.Type.SEAL:
					_deduct_seal_energy(tgt, int(e.get("debuff_stacks", 1)))
				elif dt >= 0:
					tgt.buffs.try_add_debuff(dt, int(e.get("debuff_stacks", 1)))


func _apply_special_settlement(battle: BattleController, is_player_card: bool) -> void:
	match settle_special_id:
		"draw2":
			if is_player_card:
				battle.draw_for_player(2)
			else:
				battle.draw_for_enemy(2)
		"energy1":
			if is_player_card:
				battle.get_player().gain_energy_temp(1)
			else:
				battle.get_enemy().gain_energy_temp(1)
		_:
			pass


func _deduct_seal_energy(target: Combatant, stacks: int) -> void:
	if stacks <= 0:
		return
	if "max_energy" not in target or "current_energy" not in target:
		return
	var max_e: int = target.max_energy
	if max_e <= 0:
		return
	var cut := int(float(max_e) * 0.2 * float(stacks))
	if cut <= 0:
		return
	target.current_energy = maxi(0, target.current_energy - cut)


func to_dict() -> Dictionary:
	return {
		"id": id,
		"rank": rank,
		"suit": suit,
		"is_joker": is_joker,
		"display_name": display_name,
		"description": description,
		"effect_text": effect_text,
		"instant_kind": instant_kind,
		"settlement_kind": settlement_kind,
		"instant_damage": instant_damage,
		"instant_shield": instant_shield,
		"instant_heal": instant_heal,
		"instant_buff_type": instant_buff_type,
		"instant_buff_stacks": instant_buff_stacks,
		"instant_debuff_type": instant_debuff_type,
		"instant_debuff_stacks": instant_debuff_stacks,
		"delayed_turns": delayed_turns,
		"settle_damage_a": settle_damage_a,
		"settle_damage_b": settle_damage_b,
		"settle_shield_a": settle_shield_a,
		"settle_shield_b": settle_shield_b,
		"settle_buff_type": settle_buff_type,
		"settle_buff_stacks": settle_buff_stacks,
		"settle_debuff_type": settle_debuff_type,
		"settle_debuff_stacks": settle_debuff_stacks,
		"settle_special_id": settle_special_id,
		"effect_id_list": effect_id_list.duplicate(),
	}


static func from_dict(data: Dictionary) -> PlayingCard:
	var c := PlayingCard.new()
	c.id = str(data.get("id", ""))
	c.rank = int(data.get("rank", 1))
	c.suit = int(data.get("suit", CardConstants.Suit.SPADE))
	c.is_joker = bool(data.get("is_joker", false))
	c.display_name = str(data.get("display_name", ""))
	c.description = str(data.get("description", ""))
	c.effect_text = str(data.get("effect_text", ""))
	c.instant_kind = int(data.get("instant_kind", CardConstants.InstantKind.NONE))
	c.settlement_kind = int(data.get("settlement_kind", CardConstants.SettlementKind.NONE))
	c.instant_damage = int(data.get("instant_damage", 0))
	c.instant_shield = int(data.get("instant_shield", 0))
	c.instant_heal = int(data.get("instant_heal", 0))
	c.instant_buff_type = int(data.get("instant_buff_type", -1))
	c.instant_buff_stacks = int(data.get("instant_buff_stacks", 0))
	c.instant_debuff_type = int(data.get("instant_debuff_type", -1))
	c.instant_debuff_stacks = int(data.get("instant_debuff_stacks", 0))
	c.delayed_turns = int(data.get("delayed_turns", 0))
	c.settle_damage_a = int(data.get("settle_damage_a", 0))
	c.settle_damage_b = int(data.get("settle_damage_b", 0))
	c.settle_shield_a = int(data.get("settle_shield_a", 0))
	c.settle_shield_b = int(data.get("settle_shield_b", 0))
	c.settle_buff_type = int(data.get("settle_buff_type", -1))
	c.settle_buff_stacks = int(data.get("settle_buff_stacks", 0))
	c.settle_debuff_type = int(data.get("settle_debuff_type", -1))
	c.settle_debuff_stacks = int(data.get("settle_debuff_stacks", 0))
	c.settle_special_id = str(data.get("settle_special_id", ""))
	var eff_list: Array = data.get("effect_id_list", [])
	c.effect_id_list = []
	for eid in eff_list:
		c.effect_id_list.append(str(eid))
	return c
