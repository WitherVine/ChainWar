class_name BattleHUD
extends Control
## 顶部/中部 HUD：血条、能量、BUFF 图标、牌库弃牌数、敌方手牌背面。
## 红黑科技风格，HP平滑过渡，BUFF带入场动画。


@onready var _player_hp_bar: ProgressBar = %PlayerHpBar
@onready var _enemy_hp_bar: ProgressBar = %EnemyHpBar
@onready var _player_hp_text: Label = %PlayerHpText
@onready var _enemy_hp_text: Label = %EnemyHpText
@onready var _player_buff_row: HBoxContainer = %PlayerBuffRow
@onready var _enemy_buff_row: HBoxContainer = %EnemyBuffRow
@onready var _deck_label: Label = %DeckCountLabel
@onready var _discard_label: Label = %DiscardCountLabel
@onready var _enemy_hand_row: HBoxContainer = %EnemyHandArea
@onready var _phase_label: Label = %TurnPhaseLabel
@onready var _round_label: Label = %RoundLabel
@onready var _hand_cap_label: Label = %HandCapLabel
@onready var _player_energy_lbl: Label = %PlayerEnergyLabel
@onready var _enemy_energy_lbl: Label = %EnemyEnergyLabel

var _prev_player_hp: int = -1
var _prev_enemy_hp: int = -1


func _ready() -> void:
	_style_hp_bars()


func _style_hp_bars() -> void:
	if _player_hp_bar:
		var p_style := _player_hp_bar.get_theme_stylebox("fill") as StyleBoxFlat
		if p_style == null:
			p_style = StyleBoxFlat.new()
		p_style.bg_color = Color(0.18, 0.72, 0.38)
		p_style.corner_radius_top_left = 5
		p_style.corner_radius_bottom_left = 5
		p_style.corner_radius_top_right = 5
		p_style.corner_radius_bottom_right = 5
		_player_hp_bar.add_theme_stylebox_override("fill", p_style)
		var bg_style := StyleBoxFlat.new()
		bg_style.bg_color = Color(0.12, 0.08, 0.08)
		bg_style.corner_radius_top_left = 5
		bg_style.corner_radius_bottom_left = 5
		bg_style.corner_radius_top_right = 5
		bg_style.corner_radius_bottom_right = 5
		_player_hp_bar.add_theme_stylebox_override("background", bg_style)

	if _enemy_hp_bar:
		var e_style := _enemy_hp_bar.get_theme_stylebox("fill") as StyleBoxFlat
		if e_style == null:
			e_style = StyleBoxFlat.new()
		e_style.bg_color = Color(0.82, 0.22, 0.25)
		e_style.corner_radius_top_left = 5
		e_style.corner_radius_bottom_left = 5
		e_style.corner_radius_top_right = 5
		e_style.corner_radius_bottom_right = 5
		_enemy_hp_bar.add_theme_stylebox_override("fill", e_style)
		var bg_style := StyleBoxFlat.new()
		bg_style.bg_color = Color(0.12, 0.08, 0.08)
		bg_style.corner_radius_top_left = 5
		bg_style.corner_radius_bottom_left = 5
		bg_style.corner_radius_top_right = 5
		bg_style.corner_radius_bottom_right = 5
		_enemy_hp_bar.add_theme_stylebox_override("background", bg_style)


func refresh(
	player: PlayerCombatant,
	enemy: EnemyCombatant,
	deck_count: int,
	discard_count: int,
	player_hand_size: int,
	enemy_hand_size: int,
	phase_text: String,
	round_n: int,
) -> void:
	_smooth_set_hp(_player_hp_bar, _player_hp_text, player.current_hp, player.max_hp, _prev_player_hp)
	_smooth_set_hp(_enemy_hp_bar, _enemy_hp_text, enemy.current_hp, enemy.max_hp, _prev_enemy_hp)
	_prev_player_hp = player.current_hp
	_prev_enemy_hp = enemy.current_hp
	if _player_energy_lbl:
		_player_energy_lbl.text = "⚡ %d/%d" % [player.current_energy, player.max_energy]
	if _enemy_energy_lbl:
		_enemy_energy_lbl.text = "⚡ %d/%d" % [enemy.current_energy, enemy.max_energy]
	if _phase_label:
		_phase_label.text = phase_text
	if _round_label:
		_round_label.text = "第 %d 轮" % round_n
	if _hand_cap_label:
		_hand_cap_label.text = "手牌 %d/%d" % [player_hand_size, DeckSystem.HAND_LIMIT]
	if _deck_label:
		_deck_label.text = str(deck_count)
	if _discard_label:
		_discard_label.text = str(discard_count)
	_rebuild_buff_row(_player_buff_row, player.buffs, false, player.block_value)
	_rebuild_buff_row(_enemy_buff_row, enemy.buffs, true, enemy.block_value)


func refresh_enemy_hand_back(count: int) -> void:
	if _enemy_hand_row == null:
		return
	for c in _enemy_hand_row.get_children():
		c.queue_free()
	for i in count:
		var card := CardVisualBuilder.build_card_back()
		card.custom_minimum_size = Vector2(70, 102)
		_enemy_hand_row.add_child(card)


func _smooth_set_hp(bar: ProgressBar, lbl: Label, cur: int, mx: int, prev: int) -> void:
	if bar == null:
		return
	var target := float(cur) / float(maxi(1, mx))
	if prev >= 0 and prev != cur:
		var tw := bar.create_tween()
		tw.tween_property(bar, "value", cur, 0.3).set_trans(Tween.TRANS_QUAD)
	else:
		bar.value = cur
	bar.max_value = maxi(1, mx)
	if lbl:
		lbl.text = "%d / %d" % [cur, mx]


func _rebuild_buff_row(row: HBoxContainer, buffs: BuffManager, is_enemy: bool, block_val: int) -> void:
	if row == null:
		return
	for c in row.get_children():
		c.queue_free()
	for t in BuffTypes.Type.values():
		var stacks: int = buffs.get_stacks(t)
		if stacks <= 0:
			continue
		var chip := Label.new()
		chip.text = "%s%d" % [BuffTypes.ICONS.get(t, "?"), stacks]
		chip.mouse_filter = Control.MOUSE_FILTER_STOP
		chip.add_theme_font_size_override("font_size", 13)
		var positive := BuffTypes.is_positive(t)
		chip.add_theme_color_override("font_color",
			Color(0.55, 0.85, 1.0) if positive else Color(1.0, 0.45, 0.4))
		var desc: String = BuffTypes.DESCRIPTIONS.get(t, "")
		chip.tooltip_text = "%s%s ×%d\n%s" % [
			BuffTypes.ICONS.get(t, ""), BuffTypes.NAMES.get(t, ""), stacks, desc
		]
		row.add_child(chip)
		var tw := chip.create_tween()
		chip.scale = Vector2(0.5, 0.5)
		tw.tween_property(chip, "scale", Vector2(1.3, 1.3), 0.08)
		tw.tween_property(chip, "scale", Vector2.ONE, 0.1)

	if block_val > 0:
		var shield := Label.new()
		shield.text = "🛡️%d" % block_val
		shield.mouse_filter = Control.MOUSE_FILTER_STOP
		shield.add_theme_font_size_override("font_size", 13)
		shield.add_theme_color_override("font_color", Color(0.35, 0.65, 1.0))
		shield.tooltip_text = "护盾：抵挡 %d 点伤害" % block_val
		row.add_child(shield)
		var tw := shield.create_tween()
		shield.scale = Vector2(0.5, 0.5)
		tw.tween_property(shield, "scale", Vector2(1.3, 1.3), 0.08)
		tw.tween_property(shield, "scale", Vector2.ONE, 0.1)
