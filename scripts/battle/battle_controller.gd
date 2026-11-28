class_name BattleController
extends Control
## 《链战》对战总控：五阶段回合、共用接龙区、共享牌库/弃牌区、结算、UI 与动画。


const OPENING_HAND := 5
const DRAW_PER_TURN := 2
const HAND_CAP := 10
const ENERGY_CAP_START := 5
const ENERGY_CAP_PER_ROUND := 2
const SOLITAIRE_OVERLAP := 32.0

enum BattleState { OPENING, PLAYER_TURN, ENEMY_TURN, SETTLEMENT, OVER }

var shared_deck: DeckSystem = DeckSystem.new()
var shared_board: SolitaireBoard = SolitaireBoard.new()
var player_hand: Array[PlayingCard] = []
var enemy_hand: Array[PlayingCard] = []

var _state: int = BattleState.OPENING
var _phase: int = TurnPhases.Phase.PREPARE
var _round: int = 1
var _player_goes_first: bool = true
var _battle_over: bool = false

var _selected_hand_index: int = -1
var _discard_pick: Array[int] = []
var _discard_mode: bool = false
var _counter_window: bool = false

var _hand_widgets: Array[HandCardWidget] = []
var _column_buttons: Array[Button] = []
var _column_stack_areas: Array[Control] = []
var _settle_display_bars: Array[Control] = []

var _blind_pick_overlay: Control = null
var _discard_viewer_overlay: Control = null
var _blind_pick_player_cards: Array[PlayingCard] = []
var _blind_pick_enemy_cards: Array[PlayingCard] = []
var _blind_pick_player_choice: int = -1
var _blind_pick_enemy_choice: int = -1
var _blind_pick_is_locked: bool = false
var _blind_pick_grid_container: Control = null
var _blind_pick_reveal_area: Control = null
var _blind_pick_status_label: Label = null
var _blind_pick_player_slot: Control = null
var _blind_pick_enemy_slot: Control = null
var _blind_pick_result_label: Label = null

signal player_hand_changed

var _mp_remote_cards_data: Array = []
var _mp_remote_blind_choice: int = -1
var _mp_remote_play_queue: Array[Dictionary] = []
var _mp_remote_end_turn: bool = false
var _mp_remote_counter_idx: int = -1  # -2 = skip, -1 = waiting, >=0 = counter index
var _mp_remote_discard_indices: Array[int] = []
var _mp_init_done: bool = false
var _mp_battle_started: bool = false
var _mp_rng_seed: int = 0

@onready var _player: PlayerCombatant = %PlayerCombatant
@onready var _enemy: EnemyCombatant = %EnemyCombatant
@onready var _hand_area: HBoxContainer = %HandArea
@onready var _hint_label: Label = %CardHintLabel
@onready var _turn_label: Label = %TurnPhaseLabel
@onready var _phase_btn: Button = %PhaseButton
@onready var _skip_counter_btn: Button = %SkipCounterButton
@onready var _result_overlay: Control = %ResultOverlay
@onready var _result_title: Label = %ResultTitleLabel
@onready var _result_btn: Button = %ResultToMenuButton
@onready var _solitaire_area: HBoxContainer = %SolitaireArea
@onready var _player_anim: AnimationPlayer = %PlayerBattleAnim
@onready var _enemy_anim: AnimationPlayer = %EnemyBattleAnim
@onready var _player_sprite: ColorRect = %PlayerSprite
@onready var _enemy_sprite: ColorRect = %EnemySprite
@onready var _hud: BattleHUD = %BattleHUD
@onready var _round_label: Label = %RoundLabel
@onready var _hand_cap_label: Label = %HandCapLabel
@onready var _deck_count: Label = %DeckCountLabel
@onready var _discard_count: Label = %DiscardCountLabel
@onready var _enemy_hand_area: HBoxContainer = %EnemyHandArea
@onready var _quit_btn: Button = %QuitButton


func _game_flow() -> Node:
	var gf: Node = get_tree().root.get_node_or_null("GameFlow")
	return gf


func _is_challenge_mode() -> bool:
	var gf: Node = _game_flow()
	if gf:
		return bool(gf.get("is_challenge_mode"))
	return false


func _is_multiplayer_game() -> bool:
	var gf: Node = _game_flow()
	if gf:
		return bool(gf.get("is_multiplayer"))
	return false


func _is_multiplayer_host() -> bool:
	var gf: Node = _game_flow()
	if gf:
		return bool(gf.get("is_multiplayer_host"))
	return false


func _mp_remote_peer_id() -> int:
	if not _is_multiplayer_game():
		return 0
	var peers := multiplayer.get_peers()
	if peers.is_empty():
		return 0
	return peers[0]


func _mp_on_peer_disconnected(id: int) -> void:
	_battle_over = true
	_hint_label.text = "对手已断开连接"
	await get_tree().create_timer(2.0).timeout
	var gf := _game_flow()
	if gf:
		gf.set("is_multiplayer", false)
	multiplayer.multiplayer_peer = null
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _mp_client_wait_for_init() -> void:
	_hint_label.text = "等待对手同步数据..."
	var player_config: DeckConfig = null
	var gf := _game_flow()
	if gf:
		player_config = gf.call("get_player_deck_config")
	if player_config == null or not player_config.is_complete_for_side(true):
		player_config = _default_player_config()
	_blind_pick_player_cards = CardLibrary.build_deck_with_config(true, player_config)
	var cards_data: Array[Dictionary] = []
	for c in _blind_pick_player_cards:
		cards_data.append(c.to_dict())
	rpc_id(1, "_mp_send_cards_data", cards_data)


func _mp_host_send_deck_configs(host_config: DeckConfig) -> void:
	_hint_label.text = "等待对手同步数据..."
	_mp_remote_cards_data.clear()
	while _mp_remote_cards_data.is_empty():
		await get_tree().process_frame
	_blind_pick_enemy_cards.clear()
	for d in _mp_remote_cards_data:
		_blind_pick_enemy_cards.append(PlayingCard.from_dict(d))

	var host_data: Array[Dictionary] = []
	for c in _blind_pick_player_cards:
		host_data.append(c.to_dict())
	var enemy_data: Array[Dictionary] = []
	for c in _blind_pick_enemy_cards:
		enemy_data.append(c.to_dict())

	_mp_rng_seed = randi() | 1
	rpc("_mp_init_game", host_data, enemy_data, _mp_rng_seed)
	_mp_init_done = true
	_show_blind_pick_overlay()


@rpc("any_peer", "call_remote", "reliable")
func _mp_send_cards_data(cards_data: Array) -> void:
	if not _is_multiplayer_host():
		return
	_mp_remote_cards_data = cards_data


@rpc("authority", "call_remote", "reliable")
func _mp_init_game(host_cards_data: Array, enemy_cards_data: Array, rng_seed: int = 0) -> void:
	if _is_multiplayer_host():
		return
	_blind_pick_player_cards.clear()
	for d in enemy_cards_data:
		_blind_pick_player_cards.append(PlayingCard.from_dict(d))
	_blind_pick_enemy_cards.clear()
	for d in host_cards_data:
		_blind_pick_enemy_cards.append(PlayingCard.from_dict(d))
	_mp_rng_seed = rng_seed
	_mp_init_done = true
	_show_blind_pick_overlay()


@rpc("any_peer", "call_remote", "reliable")
func _mp_blind_pick_choice(choice: int) -> void:
	_mp_remote_blind_choice = choice


@rpc("any_peer", "call_remote", "reliable")
func _mp_play_card(hand_idx: int, col_idx: int) -> void:
	_mp_remote_play_queue.append({"hand_idx": hand_idx, "col_idx": col_idx})


@rpc("any_peer", "call_remote", "reliable")
func _mp_end_turn() -> void:
	_mp_remote_end_turn = true


@rpc("any_peer", "call_remote", "reliable")
func _mp_counter_choice(hand_idx: int) -> void:
	_mp_remote_counter_idx = hand_idx


@rpc("any_peer", "call_remote", "reliable")
func _mp_skip_counter() -> void:
	_mp_remote_counter_idx = -2


@rpc("any_peer", "call_remote", "reliable")
func _mp_discard(indices: Array) -> void:
	_mp_remote_discard_indices = indices.duplicate()
	_mp_remote_discard_indices.sort()
	_mp_remote_discard_indices.reverse()


func _mp_enemy_play_one(hand_idx: int, col_idx: int) -> void:
	await _enemy_play_card(hand_idx, col_idx)


func _mp_wait_for_remote_counter() -> int:
	var result: int = _mp_remote_counter_idx
	if result == -1:
		while _mp_remote_counter_idx == -1 and not _battle_over:
			await get_tree().process_frame
		result = _mp_remote_counter_idx
	_mp_remote_counter_idx = -1
	if _battle_over:
		return -2
	return result


func _mp_wait_for_remote_discard() -> Array[int]:
	if not _mp_remote_discard_indices.is_empty():
		var result := _mp_remote_discard_indices.duplicate()
		_mp_remote_discard_indices.clear()
		return result
	_mp_remote_discard_indices.clear()
	while _mp_remote_discard_indices.is_empty() and not _battle_over:
		await get_tree().process_frame
	if _battle_over:
		return []
	var result := _mp_remote_discard_indices.duplicate()
	_mp_remote_discard_indices.clear()
	return result


func _mp_enemy_turn_flow() -> void:
	if _battle_over:
		return
	_phase = TurnPhases.Phase.PREPARE
	_turn_label.text = "对手 " + TurnPhases.label(TurnPhases.Phase.PREPARE)
	_enemy.buffs.on_turn_prepare_start(_enemy)
	_enemy.reset_energy_for_new_turn()
	_refresh_all_ui()
	await get_tree().create_timer(0.4).timeout
	if _battle_over:
		return

	_phase = TurnPhases.Phase.DRAW
	_turn_label.text = "对手 " + TurnPhases.label(TurnPhases.Phase.DRAW)
	_enemy.buffs.on_turn_start(_enemy)
	_draw_for_enemy(DRAW_PER_TURN)
	_refresh_all_ui()
	await get_tree().create_timer(0.4).timeout
	if _battle_over:
		return

	_phase = TurnPhases.Phase.PLAY
	_turn_label.text = "对手 " + TurnPhases.label(TurnPhases.Phase.PLAY)
	_refresh_all_ui()
	while not _battle_over:
		if _mp_remote_play_queue.is_empty():
			if _mp_remote_end_turn:
				break
			await get_tree().process_frame
			continue
		var act: Dictionary = _mp_remote_play_queue.pop_front()
		await _mp_enemy_play_one(int(act.get("hand_idx", -1)), int(act.get("col_idx", -1)))
		await get_tree().create_timer(0.05).timeout
	if _battle_over:
		return

	_phase = TurnPhases.Phase.DISCARD
	var excess := enemy_hand.size() - HAND_CAP
	if excess > 0:
		_turn_label.text = "对手 " + TurnPhases.label(TurnPhases.Phase.DISCARD)
		_refresh_all_ui()
		var idxs: Array[int] = await _mp_wait_for_remote_discard()
		_discard_enemy_by_indices(idxs)
	await get_tree().create_timer(0.2).timeout

	_phase = TurnPhases.Phase.END
	_refresh_all_ui()
	_enemy.buffs.on_turn_end(_enemy, _enemy.energy_spent_this_turn)
	_enemy.clear_block()
	await get_tree().create_timer(0.2).timeout
	await _run_settlement_round()


func _ready() -> void:
	BattleAudio.play_music("music_battle")
	_apply_level()
	_result_overlay.visible = false
	_skip_counter_btn.visible = false
	_connect_signals()
	_setup_board()
	_setup_discard_viewer_button()
	if _is_multiplayer_game():
		multiplayer.peer_disconnected.connect(_mp_on_peer_disconnected)
		if _is_multiplayer_host():
			_start_opening()
		else:
			_mp_client_wait_for_init()
	else:
		_start_opening()


func _connect_signals() -> void:
	_player.hp_changed.connect(func(_c, _m): _refresh_all_ui())
	_enemy.hp_changed.connect(func(_c, _m): _refresh_all_ui())
	_player.energy_changed.connect(func(_c, _m): _refresh_all_ui())
	_enemy.energy_changed.connect(func(_c, _m): _refresh_all_ui())
	_player.died.connect(func(): _show_result(false))
	_enemy.died.connect(func(): _show_result(true))
	_player.buffs_changed.connect(_refresh_all_ui)
	_enemy.buffs_changed.connect(_refresh_all_ui)
	_player.float_text.connect(func(t, d): _spawn_float_text_near(t, d, true))
	_enemy.float_text.connect(func(t, d): _spawn_float_text_near(t, d, false))
	player_hand_changed.connect(_on_player_hand_changed)
	_phase_btn.pressed.connect(_on_phase_button)
	_skip_counter_btn.pressed.connect(func():
		BattleAnimations.button_press_effect(_skip_counter_btn)
		if _is_multiplayer_game():
			if _is_multiplayer_host():
				rpc("_mp_skip_counter")
			else:
				rpc_id(1, "_mp_skip_counter")
		_close_counter_window()
	)
	_result_btn.pressed.connect(_on_result_button)
	_quit_btn.pressed.connect(func():
		BattleAnimations.button_press_effect(_quit_btn)
		_on_quit()
	)
	_theme_control_buttons()


func _theme_control_buttons() -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.15, 0.16, 0.22)
	normal.border_width_left = 2
	normal.border_width_right = 2
	normal.border_width_top = 2
	normal.border_width_bottom = 2
	normal.border_color = Color(0.75, 0.18, 0.22)
	normal.corner_radius_top_left = 6
	normal.corner_radius_top_right = 6
	normal.corner_radius_bottom_left = 6
	normal.corner_radius_bottom_right = 6

	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(0.65, 0.15, 0.2)
	hover.border_color = Color(1.0, 0.25, 0.3)
	hover.border_width_left = 2
	hover.border_width_right = 2
	hover.border_width_top = 2
	hover.border_width_bottom = 2
	hover.corner_radius_top_left = 6
	hover.corner_radius_top_right = 6
	hover.corner_radius_bottom_left = 6
	hover.corner_radius_bottom_right = 6

	for btn in [_phase_btn, _skip_counter_btn, _quit_btn]:
		btn.add_theme_stylebox_override("normal", normal)
		btn.add_theme_stylebox_override("hover", hover)
		btn.add_theme_color_override("font_color", Color(0.88, 0.86, 0.82))
		btn.add_theme_color_override("font_hover_color", Color.WHITE)


func _apply_level() -> void:
	var lid := 1
	var gf := _game_flow()
	if gf:
		lid = int(gf.get("current_level_id"))
	var cfg := LevelConfig.get_level(lid)
	if _is_challenge_mode() or _is_multiplayer_game():
		_player.max_hp = 54
		_enemy.max_hp = 54
	else:
		_player.max_hp = int(cfg.get("player_max_hp", 40))
		_enemy.max_hp = int(cfg.get("enemy_max_hp", 30))
	_player.current_hp = _player.max_hp
	_enemy.current_hp = _enemy.max_hp
	_player.max_energy = ENERGY_CAP_START
	_enemy.max_energy = ENERGY_CAP_START


func _setup_board() -> void:
	var suits := CardConstants.column_suits_alternating()
	shared_board.setup_column_suits(suits)
	_build_column_ui()


func _build_column_ui() -> void:
	for c in _solitaire_area.get_children():
		c.queue_free()
	_column_buttons.clear()
	_column_stack_areas.clear()
	_settle_display_bars.clear()
	for i in shared_board.columns.size():
		var col_container := VBoxContainer.new()
		col_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col_container.alignment = BoxContainer.ALIGNMENT_CENTER
		col_container.add_theme_constant_override("separation", 4)

		var stack_area := Control.new()
		stack_area.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		stack_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
		stack_area.custom_minimum_size = Vector2(CardVisualBuilder.COLUMN_CARD_WIDTH, CardVisualBuilder.COLUMN_CARD_HEIGHT)
		stack_area.clip_contents = true
		col_container.add_child(stack_area)
		_column_stack_areas.append(stack_area)

		var settle_display := _build_settle_display_bar()
		col_container.add_child(settle_display)
		_settle_display_bars.append(settle_display)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(130, 36)
		btn.add_theme_font_size_override("font_size", 16)
		btn.add_theme_color_override("font_color", Color(0.88, 0.86, 0.82))
		btn.add_theme_color_override("font_hover_color", Color.WHITE)
		btn.add_theme_color_override("font_pressed_color", Color(0.95, 0.9, 0.85))
		var col_normal := StyleBoxFlat.new()
		col_normal.bg_color = Color(0.12, 0.13, 0.18)
		col_normal.border_width_left = 2
		col_normal.border_width_right = 2
		col_normal.border_width_top = 2
		col_normal.border_width_bottom = 2
		col_normal.border_color = Color(0.65, 0.15, 0.2)
		col_normal.corner_radius_top_left = 4
		col_normal.corner_radius_top_right = 4
		col_normal.corner_radius_bottom_left = 4
		col_normal.corner_radius_bottom_right = 4
		btn.add_theme_stylebox_override("normal", col_normal)
		var col_hover := StyleBoxFlat.new()
		col_hover.bg_color = Color(0.18, 0.2, 0.28)
		col_hover.border_color = Color(0.85, 0.22, 0.28)
		col_hover.border_width_left = 2
		col_hover.border_width_right = 2
		col_hover.border_width_top = 2
		col_hover.border_width_bottom = 2
		col_hover.corner_radius_top_left = 4
		col_hover.corner_radius_top_right = 4
		col_hover.corner_radius_bottom_left = 4
		col_hover.corner_radius_bottom_right = 4
		btn.add_theme_stylebox_override("hover", col_hover)
		var ci := i
		btn.pressed.connect(func(): _on_column_pressed(ci))
		col_container.add_child(btn)
		_column_buttons.append(btn)
		_solitaire_area.add_child(col_container)


func _build_settle_display_bar() -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.06, 0.07, 0.11, 0.85)
	panel_style.border_width_left = 1
	panel_style.border_width_right = 1
	panel_style.border_width_top = 1
	panel_style.border_width_bottom = 1
	panel_style.border_color = Color(0.35, 0.12, 0.16, 0.6)
	panel_style.corner_radius_top_left = 4
	panel_style.corner_radius_top_right = 4
	panel_style.corner_radius_bottom_left = 4
	panel_style.corner_radius_bottom_right = 4
	panel_style.content_margin_left = 7
	panel_style.content_margin_top = 5
	panel_style.content_margin_right = 7
	panel_style.content_margin_bottom = 5
	panel.add_theme_stylebox_override("panel", panel_style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	panel.add_child(vbox)

	vbox.add_child(_make_settle_row())
	vbox.add_child(_make_settle_buff_row())
	vbox.add_child(_make_settle_row())
	vbox.add_child(_make_settle_buff_row())

	return panel


func _make_settle_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var lbl := Label.new()
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color(0.7, 0.72, 0.78, 1))
	lbl.name = "TitleLabel"
	row.add_child(lbl)
	return row


func _make_settle_buff_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.name = "BuffRow"
	return row


func _refresh_settle_display() -> void:
	for col_i in shared_board.columns.size():
		if col_i >= _settle_display_bars.size():
			continue
		var bar := _settle_display_bars[col_i] as PanelContainer
		if bar == null or not is_instance_valid(bar):
			continue
		var vbox := bar.get_child(0) as VBoxContainer
		if vbox == null:
			continue

		var col := shared_board.columns[col_i]
		var player_cards: Array[PlayingCard] = []
		var enemy_cards: Array[PlayingCard] = []
		for j in range(col.cards.size()):
			if col.cards[j].settlement_kind == CardConstants.SettlementKind.NONE:
				continue
			if col._card_owners[j]:
				player_cards.append(col.cards[j])
			else:
				enemy_cards.append(col.cards[j])

		if vbox.get_child_count() >= 4:
			var player_row := vbox.get_child(0) as HBoxContainer
			var player_buf_row := vbox.get_child(1) as HBoxContainer
			var enemy_row := vbox.get_child(2) as HBoxContainer
			var enemy_buf_row := vbox.get_child(3) as HBoxContainer

			_settle_row_text(player_row, "我方", player_cards)
			_settle_buf_row_icons(player_buf_row, player_cards, true)
			_settle_row_text(enemy_row, "敌方", enemy_cards)
			_settle_buf_row_icons(enemy_buf_row, enemy_cards, false)


func _settle_row_text(row: HBoxContainer, owner_label: String, cards: Array[PlayingCard]) -> void:
	for c in row.get_children():
		c.queue_free()
	var dmg_total: int = 0
	var heal_total: int = 0
	var shield_total: int = 0
	var parts: Array[String] = []

	for card in cards:
		match card.settlement_kind:
			CardConstants.SettlementKind.DAMAGE:
				dmg_total += card.settle_damage_a * card.settle_damage_b
			CardConstants.SettlementKind.DEFENSE:
				shield_total += card.settle_shield_a * card.settle_shield_b
			_:
				pass
		for eid in card.effect_id_list:
			var e: Dictionary = EffectCatalog.get_effect_by_id(eid)
			match str(e.get("category", "")):
				"settle_damage":
					dmg_total += int(e.get("damage_a", 0)) * int(e.get("damage_b", 1))
				"settle_defense":
					shield_total += int(e.get("shield_a", 0)) * int(e.get("shield_b", 1))

	if dmg_total > 0 or heal_total > 0 or shield_total > 0:
		if dmg_total > 0:
			parts.append("伤%d" % dmg_total)
		if heal_total > 0:
			parts.append("愈%d" % heal_total)
		if shield_total > 0:
			parts.append("盾%d" % shield_total)
		var label := Label.new()
		label.text = "%s:%s" % [owner_label, " ".join(parts)]
		label.add_theme_font_size_override("font_size", 14)
		label.add_theme_color_override("font_color", Color(0.6, 0.62, 0.72, 1))
		row.add_child(label)

func _settle_buf_row_icons(row: HBoxContainer, cards: Array[PlayingCard], is_player: bool) -> void:
	for c in row.get_children():
		c.queue_free()
	var buf_stacks: Dictionary = {}

	for card in cards:
		match card.settlement_kind:
			CardConstants.SettlementKind.BUFF:
				if card.settle_buff_type >= 0:
					var key: int = card.settle_buff_type
					buf_stacks[key] = buf_stacks.get(key, 0) + card.settle_buff_stacks
				if card.settle_debuff_type >= 0:
					var key: int = card.settle_debuff_type
					buf_stacks[key] = buf_stacks.get(key, 0) + card.settle_debuff_stacks
			_:
				pass
		for eid in card.effect_id_list:
			var e: Dictionary = EffectCatalog.get_effect_by_id(eid)
			if str(e.get("category", "")) != "settle_buff":
				continue
			var bt: int = int(e.get("buff_type", -1))
			if bt >= 0:
				buf_stacks[bt] = buf_stacks.get(bt, 0) + int(e.get("buff_stacks", 1))
			var dt: int = int(e.get("debuff_type", -1))
			if dt >= 0:
				buf_stacks[dt] = buf_stacks.get(dt, 0) + int(e.get("debuff_stacks", 1))

	for buf_type in buf_stacks:
		var stacks: int = buf_stacks[buf_type]
		var icon_label := Label.new()
		var icon_text: String = "%s" % BuffTypes.ICONS.get(buf_type, "?")
		if stacks > 1:
			icon_text += "×%d" % stacks
		icon_label.text = icon_text
		icon_label.add_theme_font_size_override("font_size", 16)
		icon_label.tooltip_text = BuffTypes.DESCRIPTIONS.get(buf_type, "")
		row.add_child(icon_label)


func _start_opening() -> void:
	var gf: Node = _game_flow()
	var player_config: DeckConfig = null
	var is_challenge: bool = false
	if gf:
		player_config = gf.call("get_player_deck_config")
		is_challenge = bool(gf.get("is_challenge_mode"))
	if player_config == null or not player_config.is_complete_for_side(true):
		player_config = _default_player_config()
	_blind_pick_player_cards = CardLibrary.build_deck_with_config(true, player_config)

	if _is_multiplayer_game():
		if _is_multiplayer_host():
			_mp_host_send_deck_configs(player_config)
		return

	var enemy_config: DeckConfig
	if is_challenge:
		enemy_config = ChallengeAIDeckBuilder.build_counter_config(player_config)
	else:
		enemy_config = AIDeckBuilder.build_enemy_config()
	_blind_pick_enemy_cards = CardLibrary.build_deck_with_config(false, enemy_config)

	_show_blind_pick_overlay()


func _default_player_config() -> DeckConfig:
	return DeckConfig.default_config()


func _show_blind_pick_overlay() -> void:
	if _blind_pick_overlay:
		_blind_pick_overlay.queue_free()
	_blind_pick_overlay = Control.new()
	_blind_pick_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_blind_pick_overlay.z_index = 25
	_blind_pick_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_blind_pick_overlay)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blind_pick_overlay.add_child(dim)

	var center_vbox := VBoxContainer.new()
	center_vbox.anchor_left = 0.5
	center_vbox.anchor_top = 0.5
	center_vbox.anchor_right = 0.5
	center_vbox.anchor_bottom = 0.5
	center_vbox.offset_left = -500
	center_vbox.offset_top = -360
	center_vbox.offset_right = 500
	center_vbox.offset_bottom = 360
	center_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	center_vbox.add_theme_constant_override("separation", 18)
	_blind_pick_overlay.add_child(center_vbox)

	var title := Label.new()
	title.text = "盲选一张牌，决定先后手"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.95, 0.92, 0.85))
	center_vbox.add_child(title)

	_blind_pick_status_label = Label.new()
	_blind_pick_status_label.text = "点击下方任意卡牌进行盲选"
	_blind_pick_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_blind_pick_status_label.add_theme_font_size_override("font_size", 14)
	_blind_pick_status_label.add_theme_color_override("font_color", Color(0.7, 0.75, 0.8))
	center_vbox.add_child(_blind_pick_status_label)

	_blind_pick_grid_container = VBoxContainer.new()
	_blind_pick_grid_container.custom_minimum_size = Vector2(960, 480)
	_blind_pick_grid_container.mouse_filter = Control.MOUSE_FILTER_PASS
	_blind_pick_grid_container.alignment = BoxContainer.ALIGNMENT_CENTER
	center_vbox.add_child(_blind_pick_grid_container)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 0)
	_blind_pick_grid_container.add_child(hbox)

	var grid := GridContainer.new()
	grid.columns = 9
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	hbox.add_child(grid)

	for i in range(_blind_pick_player_cards.size()):
		var idx := i
		var widget := CardVisualBuilder.build_blind_pick_button(func(): _on_blind_pick_card_selected(idx))
		widget.z_index = 99
		grid.add_child(widget)

	var reveal := Control.new()
	reveal.visible = false
	reveal.custom_minimum_size = Vector2(0, 280)
	reveal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_vbox.add_child(reveal)
	_blind_pick_reveal_area = reveal

	var vs_row := HBoxContainer.new()
	vs_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vs_row.add_theme_constant_override("separation", 96)
	vs_row.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	vs_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reveal.add_child(vs_row)

	var left_spacer := Control.new()
	left_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vs_row.add_child(left_spacer)

	_blind_pick_player_slot = Control.new()
	_blind_pick_player_slot.custom_minimum_size = Vector2(136, 196)
	_blind_pick_player_slot.size = Vector2(136, 196)
	_blind_pick_player_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vs_row.add_child(_blind_pick_player_slot)

	var vs_label := Label.new()
	vs_label.text = "VS"
	vs_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vs_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	vs_label.custom_minimum_size = Vector2(60, 48)
	vs_label.add_theme_font_size_override("font_size", 28)
	vs_label.add_theme_color_override("font_color", Color(0.95, 0.75, 0.35))
	vs_row.add_child(vs_label)

	_blind_pick_enemy_slot = Control.new()
	_blind_pick_enemy_slot.custom_minimum_size = Vector2(136, 196)
	_blind_pick_enemy_slot.size = Vector2(136, 196)
	_blind_pick_enemy_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vs_row.add_child(_blind_pick_enemy_slot)

	var right_spacer := Control.new()
	right_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vs_row.add_child(right_spacer)

	_blind_pick_result_label = Label.new()
	_blind_pick_result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_blind_pick_result_label.custom_minimum_size.x = 200
	_blind_pick_result_label.add_theme_font_size_override("font_size", 20)
	_blind_pick_result_label.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
	_blind_pick_result_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	reveal.add_child(_blind_pick_result_label)


func _on_blind_pick_card_selected(index: int) -> void:
	if _blind_pick_is_locked:
		return
	_blind_pick_is_locked = true
	_blind_pick_player_choice = index

	if _blind_pick_grid_container:
		for child in _blind_pick_grid_container.get_children():
			if child is HBoxContainer:
				for sub in child.get_children():
					if sub is GridContainer:
						for btn in sub.get_children():
							btn.modulate = Color(0.5, 0.5, 0.5)

	if _blind_pick_status_label:
		_blind_pick_status_label.text = "已选择，等待对手..."

	if _is_multiplayer_game():
		if _is_multiplayer_host():
			rpc("_mp_blind_pick_choice", index)
		else:
			rpc_id(1, "_mp_blind_pick_choice", index)
		await get_tree().create_timer(0.3).timeout
		_run_blind_pick_reveal()
	else:
		await get_tree().create_timer(0.4).timeout
		_run_blind_pick_reveal()


func _run_blind_pick_reveal() -> void:
	if _blind_pick_grid_container:
		_blind_pick_grid_container.visible = false
	if _blind_pick_reveal_area:
		_blind_pick_reveal_area.visible = true

	if _is_multiplayer_game():
		while _mp_remote_blind_choice < 0:
			await get_tree().process_frame
		_blind_pick_enemy_choice = _mp_remote_blind_choice
	else:
		_blind_pick_enemy_choice = randi() % _blind_pick_enemy_cards.size()

	var player_picked: PlayingCard = _blind_pick_player_cards[_blind_pick_player_choice]
	var enemy_picked: PlayingCard = _blind_pick_enemy_cards[_blind_pick_enemy_choice]

	_show_card_in_slot(_blind_pick_player_slot, player_picked, true)
	_show_card_in_slot(_blind_pick_enemy_slot, enemy_picked, false)

	await get_tree().create_timer(0.5).timeout

	await _flip_card_in_slot(_blind_pick_player_slot, player_picked, true)
	await _flip_card_in_slot(_blind_pick_enemy_slot, enemy_picked, false)

	await get_tree().create_timer(0.35).timeout

	var pr := player_picked.get_rank_for_play() if not player_picked.is_joker else 14
	var er := enemy_picked.get_rank_for_play() if not enemy_picked.is_joker else 14

	if pr == er:
		_blind_pick_result_label.text = "点数相同，请重新选择！"
		_blind_pick_result_label.add_theme_color_override("font_color", Color(1, 0.55, 0.35))
		await _flash_label(_blind_pick_result_label)
		await get_tree().create_timer(1.2).timeout
		_reset_blind_pick()
		return

	_player_goes_first = pr > er
	if _player_goes_first:
		_blind_pick_result_label.text = "我方先手！"
		_blind_pick_result_label.add_theme_color_override("font_color", Color(0.4, 1, 0.55))
	else:
		_blind_pick_result_label.text = "敌方先手！"
		_blind_pick_result_label.add_theme_color_override("font_color", Color(1, 0.4, 0.35))
	await _flash_label(_blind_pick_result_label)

	_hint_label.text = "开局比牌：你 %s%s vs 敌 %s%s → %s" % [
		player_picked.get_rank_text(), player_picked.get_suit_symbol(),
		enemy_picked.get_rank_text(), enemy_picked.get_suit_symbol(),
		"你先手" if _player_goes_first else "敌先手",
	]

	await get_tree().create_timer(1.5).timeout
	await _fade_out_blind_pick_overlay()
	_finish_opening_after_blind_pick()


func _show_card_in_slot(slot: Control, card: PlayingCard, is_player: bool) -> void:
	var children = slot.get_children().duplicate()
	for c in children:
		if is_instance_valid(c):
			c.queue_free()
	var back := CardVisualBuilder.build_card_back(Vector2(136, 196))
	back.set_anchors_preset(Control.PRESET_CENTER)
	slot.add_child(back)


func _flip_card_in_slot(slot: Control, card: PlayingCard, is_player: bool) -> void:
	var children = slot.get_children().duplicate()
	for c in children:
		if is_instance_valid(c):
			c.queue_free()
	var back := CardVisualBuilder.build_card_back(Vector2(136, 196))
	back.set_anchors_preset(Control.PRESET_CENTER)
	slot.add_child(back)
	var face := CardVisualBuilder.build_hand_card(card, Vector2(136, 196))
	face.set_anchors_preset(Control.PRESET_CENTER)
	face.modulate.a = 0.0
	slot.add_child(face)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(back, "scale:x", 0.0, 0.18).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(face, "modulate:a", 1.0, 0.1).set_delay(0.16)
	await tw.finished
	if is_instance_valid(back):
		back.queue_free()
	await get_tree().create_timer(0.15).timeout


func _flash_label(lbl: Label) -> void:
	var tw := create_tween()
	tw.tween_property(lbl, "scale", Vector2(1.25, 1.25), 0.15).set_trans(Tween.TRANS_BACK)
	tw.tween_property(lbl, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_QUAD)
	await tw.finished


func _reset_blind_pick() -> void:
	_blind_pick_is_locked = false
	_blind_pick_player_choice = -1
	_blind_pick_enemy_choice = -1
	_mp_remote_blind_choice = -1

	if _blind_pick_reveal_area:
		_blind_pick_reveal_area.visible = false
	if _blind_pick_player_slot:
		var children_p = _blind_pick_player_slot.get_children().duplicate()
		for c in children_p:
			if is_instance_valid(c):
				c.queue_free()
	if _blind_pick_enemy_slot:
		var children_e = _blind_pick_enemy_slot.get_children().duplicate()
		for c in children_e:
			if is_instance_valid(c):
				c.queue_free()

	if _blind_pick_grid_container:
		_blind_pick_grid_container.visible = true
		for child in _blind_pick_grid_container.get_children():
			if child is HBoxContainer:
				for sub in child.get_children():
					if sub is GridContainer:
						for btn in sub.get_children():
							btn.modulate = Color.WHITE

	if _blind_pick_status_label:
		_blind_pick_status_label.text = "点击下方任意卡牌进行盲选"


func _fade_out_blind_pick_overlay() -> void:
	if not _blind_pick_overlay:
		return
	var tw := create_tween()
	tw.tween_property(_blind_pick_overlay, "modulate:a", 0.0, 0.5)
	await tw.finished


func _finish_opening_after_blind_pick() -> void:
	if _blind_pick_overlay:
		_blind_pick_overlay.queue_free()
		_blind_pick_overlay = null

	var all_cards: Array[PlayingCard] = []
	all_cards.append_array(_blind_pick_player_cards)
	all_cards.append_array(_blind_pick_enemy_cards)
	_blind_pick_player_cards.clear()
	_blind_pick_enemy_cards.clear()

	if _is_multiplayer_game():
		shared_deck.set_seed(_mp_rng_seed)
	shared_deck.setup(all_cards)
	_refresh_all_ui()

	await _deal_opening_hands_animated()

	if _player_goes_first:
		_start_player_turn()
	else:
		_start_enemy_turn()


func _deal_opening_hands_animated() -> void:
	_hint_label.text = "双方各发 5 张起始手牌…"

	var deck_center := Vector2(140, 240)
	if _deck_count:
		deck_center = _deck_count.global_position + _deck_count.size * 0.5

	for i in range(OPENING_HAND):
		_draw_for_player(1)
		await get_tree().create_timer(0.12).timeout

	for i in range(OPENING_HAND):
		_draw_for_enemy(1)
		await get_tree().create_timer(0.08).timeout

	_refresh_all_ui()
	await get_tree().create_timer(0.3).timeout


func draw_for_player(count: int) -> int:
	return _draw_for_player(count)


func draw_for_enemy(count: int) -> int:
	return _draw_for_enemy(count)


func _draw_for_player(count: int) -> int:
	var n := 0
	for i in range(count):
		var c := shared_deck.pop_from_draw()
		if c == null:
			break
		player_hand.append(c)
		n += 1
		BattleAudio.play_card_draw()
	if n > 0:
		player_hand_changed.emit()
	return n


func _draw_for_enemy(count: int) -> int:
	var n := 0
	for i in range(count):
		var c := shared_deck.pop_from_draw()
		if c == null:
			break
		enemy_hand.append(c)
		n += 1
		BattleAudio.play_card_draw()
	return n


func _remove_player_from_hand(idx: int) -> PlayingCard:
	if idx < 0 or idx >= player_hand.size():
		return null
	var c: PlayingCard = player_hand[idx]
	player_hand.remove_at(idx)
	player_hand_changed.emit()
	return c


func _remove_enemy_from_hand(idx: int) -> PlayingCard:
	if idx < 0 or idx >= enemy_hand.size():
		return null
	var c: PlayingCard = enemy_hand[idx]
	enemy_hand.remove_at(idx)
	return c


func _discard_player_by_indices(idxs: Array[int]) -> void:
	idxs.sort()
	idxs.reverse()
	for idx in idxs:
		if idx >= 0 and idx < player_hand.size():
			shared_deck.discard_card(player_hand[idx])
			player_hand.remove_at(idx)
	player_hand_changed.emit()


func _discard_enemy_by_indices(idxs: Array[int]) -> void:
	idxs.sort()
	idxs.reverse()
	for idx in idxs:
		if idx >= 0 and idx < enemy_hand.size():
			shared_deck.discard_card(enemy_hand[idx])
			enemy_hand.remove_at(idx)


func _peek_player(idx: int) -> PlayingCard:
	if idx < 0 or idx >= player_hand.size():
		return null
	return player_hand[idx]


func _peek_enemy(idx: int) -> PlayingCard:
	if idx < 0 or idx >= enemy_hand.size():
		return null
	return enemy_hand[idx]


func get_player() -> PlayerCombatant:
	return _player


func get_enemy() -> EnemyCombatant:
	return _enemy


func deal_damage_from_card(attacker: Combatant, defender: Combatant, base: int) -> void:
	if _battle_over:
		return
	var dmg := attacker.buffs.modify_outgoing_damage(base)
	var res := defender.receive_incoming_damage(dmg, attacker)
	if res.hp_loss > 0:
		attacker.buffs.on_dealt_hp_damage(defender, res.hp_loss)
		var at := _enemy_sprite.global_position + Vector2(80, 20) if defender == _enemy else _player_sprite.global_position + Vector2(80, 20)
		BattleAnimations.spawn_damage_number(self, "-%d" % res.hp_loss, at, defender == _enemy)
		if attacker == _player:
			BattleAnimations.flash_sprite(_enemy_sprite)
			await _play_anim_safe(_enemy_anim, "hit")
		else:
			BattleAnimations.flash_sprite(_player_sprite)
			await _play_anim_safe(_player_anim, "hit")
		if res.hp_loss >= 6:
			BattleAnimations.screen_shake(self, minf(res.hp_loss * 0.8, 8.0))
	_check_end()


func _start_player_turn() -> void:
	if _battle_over:
		return
	_state = BattleState.PLAYER_TURN
	_run_player_phase(TurnPhases.Phase.PREPARE)


func _run_player_phase(phase: int) -> void:
	if _battle_over:
		return
	_phase = phase
	_turn_label.text = TurnPhases.label(phase)
	match phase:
		TurnPhases.Phase.PREPARE:
			_player.buffs.on_turn_prepare_start(_player)
			_player.reset_energy_for_new_turn()
			_refresh_all_ui()
			await get_tree().create_timer(0.3).timeout
			_run_player_phase(TurnPhases.Phase.DRAW)
		TurnPhases.Phase.DRAW:
			_player.buffs.on_turn_start(_player)
			_draw_for_player(DRAW_PER_TURN)
			_refresh_all_ui()
			await get_tree().create_timer(0.3).timeout
			_run_player_phase(TurnPhases.Phase.PLAY)
		TurnPhases.Phase.PLAY:
			_selected_hand_index = -1
			_hint_label.text = "③ 出牌：选牌后点接龙列。不管抽到红黑花色都可打出。"
			_refresh_all_ui()
			_update_phase_controls()
		TurnPhases.Phase.DISCARD:
			_discard_mode = player_hand.size() > HAND_CAP
			if _discard_mode:
				_hint_label.text = "④ 弃牌：手牌超过 %d，点选要弃的牌后确认。" % HAND_CAP
				_discard_pick.clear()
				_update_phase_controls()
			else:
				_run_player_phase(TurnPhases.Phase.END)
		TurnPhases.Phase.END:
			_player.buffs.on_turn_end(_player, _player.energy_spent_this_turn)
			_player.clear_block()
			_refresh_all_ui()
			await get_tree().create_timer(0.25).timeout
			if _is_multiplayer_game():
				if _is_multiplayer_host():
					rpc("_mp_end_turn")
				else:
					rpc_id(1, "_mp_end_turn")
				_start_enemy_turn()
			else:
				await _do_settle()
				if _battle_over:
					return
				_start_enemy_turn()


func _update_phase_controls() -> void:
	if _battle_over:
		_phase_btn.disabled = true
		_phase_btn.text = "结束回合"
		return

	var in_play := (
		_state == BattleState.PLAYER_TURN
		and _phase == TurnPhases.Phase.PLAY
		and not _counter_window
	)
	var in_discard := (
		_state == BattleState.PLAYER_TURN
		and _phase == TurnPhases.Phase.DISCARD
		and _discard_mode
	)
	var in_any_player_phase := _state == BattleState.PLAYER_TURN and not _counter_window

	_phase_btn.disabled = not (in_play or in_discard or in_any_player_phase)

	if in_play:
		var moves := _count_playable_moves()
		if moves <= 0:
			_phase_btn.text = "结束回合"
			_hint_label.text = "已无可出的牌，请点击【结束回合】进入弃牌阶段。"
		else:
			_phase_btn.text = "结束回合（%d张可出）" % moves
	elif in_discard:
		var need := player_hand.size() - HAND_CAP
		if _discard_pick.size() >= need:
			_phase_btn.text = "确认弃牌（%d/%d）" % [_discard_pick.size(), need]
		else:
			_phase_btn.text = "确认弃牌（还需%d张）" % (need - _discard_pick.size())
	else:
		_phase_btn.text = "结束回合"


func _count_playable_moves() -> int:
	var n := 0
	for i in range(player_hand.size()):
		var card := player_hand[i]
		if card.get_cost() > _player.current_energy:
			continue
		for col in shared_board.columns:
			if col.can_accept(card):
				n += 1
				break
	return n


func _on_phase_button() -> void:
	if _phase_btn.disabled:
		return
	BattleAnimations.button_press_effect(_phase_btn)
	match _phase:
		TurnPhases.Phase.PLAY:
			_run_player_phase(TurnPhases.Phase.DISCARD)
		TurnPhases.Phase.DISCARD:
			if _discard_mode:
				_apply_player_discard()
			else:
				_run_player_phase(TurnPhases.Phase.END)
		_:
			if _state == BattleState.PLAYER_TURN:
				_run_player_phase(TurnPhases.Phase.DISCARD)


func _apply_player_discard() -> void:
	var need := player_hand.size() - HAND_CAP
	if _discard_pick.size() < need:
		_hint_label.text = "还需弃 %d 张。" % (need - _discard_pick.size())
		return
	_discard_player_by_indices(_discard_pick.duplicate())
	_discard_mode = false
	if _is_multiplayer_game():
		var sorted := _discard_pick.duplicate()
		sorted.sort()
		sorted.reverse()
		if _is_multiplayer_host():
			rpc("_mp_discard", sorted)
		else:
			rpc_id(1, "_mp_discard", sorted)
	_discard_pick.clear()
	_refresh_hand_ui()
	_run_player_phase(TurnPhases.Phase.END)


func _start_enemy_turn() -> void:
	if _battle_over:
		return
	_state = BattleState.ENEMY_TURN
	_update_phase_controls()
	_enemy.reset_turn_spent_energy()
	if _is_multiplayer_game():
		_mp_remote_end_turn = false
		_mp_remote_play_queue.clear()
		await _mp_enemy_turn_flow()
	else:
		await _enemy_auto_phase(TurnPhases.Phase.PREPARE)


func _enemy_auto_phase(phase: int) -> void:
	if _battle_over:
		return
	_phase = phase
	_turn_label.text = "敌人 " + TurnPhases.label(phase)
	_refresh_all_ui()
	match phase:
		TurnPhases.Phase.PREPARE:
			_enemy.buffs.on_turn_prepare_start(_enemy)
			_enemy.reset_energy_for_new_turn()
			await get_tree().create_timer(0.2).timeout
			await _enemy_auto_phase(TurnPhases.Phase.DRAW)
		TurnPhases.Phase.DRAW:
			_enemy.buffs.on_turn_start(_enemy)
			_draw_for_enemy(DRAW_PER_TURN)
			await get_tree().create_timer(0.2).timeout
			await _enemy_auto_phase(TurnPhases.Phase.PLAY)
		TurnPhases.Phase.PLAY:
			await _enemy_ai_play_all()
			await get_tree().create_timer(0.15).timeout
			await _enemy_auto_phase(TurnPhases.Phase.DISCARD)
		TurnPhases.Phase.DISCARD:
			var excess := enemy_hand.size() - HAND_CAP
			if excess > 0:
				var idxs: Array[int]
				if _is_challenge_mode():
					idxs = ChallengeAI.decide_discard(enemy_hand, excess)
				else:
					idxs = SolitaireAI.decide_discard(enemy_hand, excess)
				_discard_enemy_by_indices(idxs)
			await get_tree().create_timer(0.15).timeout
			await _enemy_auto_phase(TurnPhases.Phase.END)
		TurnPhases.Phase.END:
			_enemy.buffs.on_turn_end(_enemy, _enemy.energy_spent_this_turn)
			_enemy.clear_block()
			await get_tree().create_timer(0.2).timeout
			await _run_settlement_round()


func _enemy_ai_play_all() -> void:
	var is_challenge: bool = _is_challenge_mode()
	while true:
		var act
		if is_challenge:
			act = ChallengeAI.pick_one_play(enemy_hand, shared_board, _enemy.current_energy)
		else:
			act = SolitaireAI.pick_one_play(enemy_hand, shared_board, _enemy.current_energy)
		if act == null:
			break
		await _enemy_play_card(act.hand_index, act.column_index)
		await get_tree().create_timer(0.12).timeout


func _enemy_play_card(hand_idx: int, col_i: int) -> void:
	if hand_idx < 0 or hand_idx >= enemy_hand.size():
		return
	var card := _peek_enemy(hand_idx)
	if card == null:
		return
	if card.is_joker:
		if _is_challenge_mode():
			ChallengeAI._assign_joker_smart(card, shared_board.columns[col_i])
		else:
			SolitaireAI._assign_joker_smart(card, shared_board.columns[col_i])
	if not _enemy.spend_energy(card.get_cost()):
		return
	var played := shared_board.try_play(hand_idx, enemy_hand, col_i, false)
	if played == null:
		return
	if played.is_instant():
		await _resolve_enemy_instant(played, col_i)
	_refresh_solitaire_ui()


func _resolve_enemy_instant(card: PlayingCard, col_i: int = -1) -> void:
	if card.instant_kind != CardConstants.InstantKind.NORMAL:
		card.apply_instant(self, false)
		return

	card.apply_instant(self, false)
	var tree := get_tree()
	if not tree:
		return
	await tree.process_frame
	_refresh_all_ui()

	var eff_summary: String = card.effect_text.replace("\n", " + ")
	var card_info: String = "%s%s  %s" % [card.get_rank_text(), card.get_suit_symbol(), eff_summary]
	if col_i >= 0 and col_i < _column_buttons.size():
		BattleAnimations.flash_column(_column_buttons[col_i])
	_hint_label.text = "敌方打出 %s" % card_info
	await tree.create_timer(0.8).timeout
	if _battle_over:
		return

	_counter_window = true
	_skip_counter_btn.visible = true
	var valid_counters := _get_valid_counter_indices()
	if valid_counters.is_empty():
		_hint_label.text = "敌方打出 %s —— 手牌中无可用反制牌，直接跳过。" % card_info
		if _is_multiplayer_game():
			if _is_multiplayer_host():
				rpc("_mp_skip_counter")
			else:
				rpc_id(1, "_mp_skip_counter")
		await tree.create_timer(0.6).timeout
		_close_counter_window()
	else:
		_hint_label.text = "敌方打出 %s —— 选择反制牌连锁，或跳过。" % card_info
	_update_phase_controls()
	_refresh_hand_ui()
	while _counter_window and not _battle_over:
		await tree.process_frame


func _get_valid_counter_indices() -> Array[int]:
	var result: Array[int] = []
	for i in range(player_hand.size()):
		var c := player_hand[i]
		if c.is_counter() and c.get_cost() <= _player.current_energy:
			result.append(i)
	return result


func _try_player_counter(hand_idx: int) -> bool:
	var card := _peek_player(hand_idx)
	if card == null or not card.is_counter():
		return false
	if not _player.spend_energy(card.get_cost()):
		return false
	var removed := _remove_player_from_hand(hand_idx)
	if removed == null:
		return false

	BattleAudio.play_counter_chain()
	if hand_idx >= 0 and hand_idx < _hand_widgets.size():
		BattleAnimations.counter_chain_flash(self, _hand_widgets[hand_idx])

	removed.apply_instant(self, true)
	_hint_label.text = "反制连锁！"
	await get_tree().create_timer(0.35).timeout

	shared_deck.discard_card(removed)
	_hint_label.text = "反制牌进入弃牌区。"
	_refresh_all_ui()

	if _is_multiplayer_game():
		if _is_multiplayer_host():
			rpc("_mp_counter_choice", hand_idx)
		else:
			rpc_id(1, "_mp_counter_choice", hand_idx)

	_close_counter_window()
	return true


func _close_counter_window() -> void:
	_counter_window = false
	_skip_counter_btn.visible = false
	_update_phase_controls()
	_refresh_hand_ui()


func _on_card_play_requested(index: int) -> void:
	if _counter_window:
		if await _try_player_counter(index):
			_refresh_hand_ui()
		else:
			var counter_card := _peek_player(index)
			if counter_card and not counter_card.is_counter():
				_hint_label.text = "只有反制牌可以在此阶段使用，请选择蓝色高亮牌或跳过。"
			else:
				_hint_label.text = "能量不足，无法使用该反制牌。"
		return
	if _state != BattleState.PLAYER_TURN or _phase != TurnPhases.Phase.PLAY:
		if _discard_mode and _phase == TurnPhases.Phase.DISCARD:
			_toggle_discard_pick(index)
		return
	var card := _peek_player(index)
	if card == null:
		return
	_selected_hand_index = index
	_hint_label.text = "已选【%s】→ 点击高亮接龙列出牌。" % card.display_name
	_refresh_hand_ui()


func _on_column_pressed(col_i: int) -> void:
	if _state != BattleState.PLAYER_TURN or _phase != TurnPhases.Phase.PLAY:
		return
	if _selected_hand_index < 0:
		return
	var col: SolitaireColumn = shared_board.columns[col_i]
	var card := _peek_player(_selected_hand_index)
	if card == null or not col.can_accept(card):
		_hint_label.text = "无法接到该列（需同花色且点数相连）。"
		return
	await _player_play_to_column(_selected_hand_index, col_i)


func _player_play_to_column(hand_idx: int, col_i: int) -> void:
	var card := _peek_player(hand_idx)
	if card == null:
		return
	var widget: HandCardWidget = null
	if hand_idx >= 0 and hand_idx < _hand_widgets.size():
		widget = _hand_widgets[hand_idx]
	if card.is_joker:
		SolitaireAI._assign_joker_smart(card, shared_board.columns[col_i])
	if not _player.spend_energy(card.get_cost()):
		_hint_label.text = "能量不足。"
		return
	BattleAudio.play_card_play()
	var target_btn := _column_buttons[col_i]
	var target_pos := target_btn.global_position + target_btn.size * 0.5
	if widget:
		await BattleAnimations.tween_card_to_column(self, widget, target_pos)
	var played := shared_board.try_play(hand_idx, player_hand, col_i, true)
	if played == null:
		_player.refund_energy(card.get_cost())
		_hint_label.text = "接龙失败。"
		_refresh_all_ui()
		return
	_selected_hand_index = -1
	player_hand_changed.emit()
	BattleAnimations.flash_column(target_btn)

	if _is_multiplayer_game():
		if _is_multiplayer_host():
			rpc("_mp_play_card", hand_idx, col_i)
		else:
			rpc_id(1, "_mp_play_card", hand_idx, col_i)

	if played.is_instant():
		await _resolve_player_instant_chain(played)
	await _play_anim_safe(_player_anim, "attack")
	_refresh_all_ui()
	_check_end()
	_update_phase_controls()


func _resolve_player_instant_chain(card: PlayingCard) -> void:
	if card.instant_kind != CardConstants.InstantKind.NORMAL:
		card.apply_instant(self, true)
		return

	card.apply_instant(self, true)
	var tree := get_tree()
	if not tree:
		return
	await tree.process_frame
	_refresh_all_ui()

	if _is_multiplayer_game():
		var counter_idx: int = await _mp_wait_for_remote_counter()
		if counter_idx >= 0:
			var counter := _peek_enemy(counter_idx)
			if counter and _enemy.spend_energy(counter.get_cost()):
				_remove_enemy_from_hand(counter_idx)
				counter.apply_instant(self, false)
				_hint_label.text = "对手反制连锁！"
				await tree.create_timer(0.35).timeout
				shared_deck.discard_card(counter)
				_hint_label.text = "反制牌进入弃牌区。"
		return

	var cidx := SolitaireAI.should_counter(enemy_hand, _enemy.current_energy)
	if cidx >= 0:
		var counter := _peek_enemy(cidx)
		if counter and _enemy.spend_energy(counter.get_cost()):
			_remove_enemy_from_hand(cidx)
			counter.apply_instant(self, false)
			_hint_label.text = "敌人反制连锁！"
			await tree.create_timer(0.35).timeout
			shared_deck.discard_card(counter)
			_hint_label.text = "反制牌进入弃牌区。"


func _run_settlement_round() -> void:
	if _battle_over:
		return
	await _do_settle()
	if _battle_over:
		return
	_player.increase_max_energy(ENERGY_CAP_PER_ROUND)
	_enemy.increase_max_energy(ENERGY_CAP_PER_ROUND)
	_round += 1
	_refresh_all_ui()
	await get_tree().create_timer(0.45).timeout
	if _battle_over:
		return
	_start_player_turn()


func _do_settle() -> void:
	var complete_cols := shared_board.get_complete_column_indices()
	if complete_cols.is_empty():
		return
	_state = BattleState.SETTLEMENT
	_turn_label.text = "⑤ 结算"
	_hint_label.text = "接龙列完成，进入结算…"
	_phase_btn.disabled = true
	_refresh_all_ui()
	await get_tree().create_timer(0.35).timeout
	await _settle_shared_board()
	_refresh_all_ui()


func _settle_shared_board() -> void:
	var complete_cols := shared_board.get_complete_column_indices()
	for i in complete_cols:
		if i < _column_buttons.size():
			BattleAnimations.flash_column(_column_buttons[i])

	var settled := shared_board.settle_columns_left_to_right()

	for col_settle in settled:
		var entries: Array = col_settle["entries"]
		for entry in entries:
			shared_deck.discard_card(entry["card"])

	for col_settle in settled:
		var entries: Array = col_settle["entries"]
		if entries.is_empty():
			continue

		var total := entries.size()
		_hint_label.text = "接龙完成，共 %d 张牌进入结算…" % total

		BattleAudio.play_settle()

		var dmg_entries: Array = []
		var buff_entries: Array = []
		var def_entries: Array = []
		var spec_entries: Array = []
		for entry in entries:
			var c: PlayingCard = entry["card"]
			match c.settlement_kind:
				CardConstants.SettlementKind.DAMAGE:
					dmg_entries.append(entry)
				CardConstants.SettlementKind.BUFF:
					buff_entries.append(entry)
				CardConstants.SettlementKind.DEFENSE:
					def_entries.append(entry)
				_:
					if c.has_settlement():
						spec_entries.append(entry)

		for entry in dmg_entries:
			var c: PlayingCard = entry["card"]
			var card_is_player: bool = entry["is_player"]
			var dmg_total := c.settle_damage_a * c.settle_damage_b
			var tgt_name := "敌方" if card_is_player else "己方"
			_hint_label.text = "触发伤害：%s 受到 %d 点伤害" % [tgt_name, dmg_total]
			c.apply_settlement(self, card_is_player)
			await get_tree().create_timer(0.15).timeout
		for entry in buff_entries:
			var c: PlayingCard = entry["card"]
			var card_is_player: bool = entry["is_player"]
			_hint_label.text = "触发 BUFF：%s" % c.effect_text.replace("\n", " + ")
			c.apply_settlement(self, card_is_player)
			await get_tree().create_timer(0.1).timeout
		for entry in def_entries:
			var c: PlayingCard = entry["card"]
			var card_is_player: bool = entry["is_player"]
			_hint_label.text = "获得护盾：%s" % c.effect_text.replace("\n", " + ")
			c.apply_settlement(self, card_is_player)
			await get_tree().create_timer(0.1).timeout
		for entry in spec_entries:
			var c: PlayingCard = entry["card"]
			var card_is_player: bool = entry["is_player"]
			c.apply_settlement(self, card_is_player)
			await get_tree().create_timer(0.08).timeout

	_check_end()
	_refresh_solitaire_ui()


func _check_end() -> void:
	if _battle_over:
		return
	if not _enemy.is_alive():
		_show_result(true)
	elif not _player.is_alive():
		_show_result(false)


func _on_player_hand_changed() -> void:
	if _state == BattleState.PLAYER_TURN and not _battle_over:
		_refresh_hand_ui()
		_update_phase_controls()


func _refresh_all_ui() -> void:
	if _hud:
		_hud.refresh(
			_player, _enemy,
			shared_deck.draw_pile_count(),
			shared_deck.discard_count(),
			player_hand.size(),
			enemy_hand.size(),
			_turn_label.text if _state != BattleState.SETTLEMENT else "结算回合",
			_round
		)
	_refresh_enemy_hand_ui()
	_refresh_solitaire_ui()
	_refresh_settle_display()
	_refresh_column_highlights()
	_refresh_hand_ui()
	_update_phase_controls()


func _refresh_enemy_hand_ui() -> void:
	if _enemy_hand_area == null:
		return
	for c in _enemy_hand_area.get_children():
		c.queue_free()
	for i in enemy_hand.size():
		var card := CardVisualBuilder.build_card_back()
		card.custom_minimum_size = Vector2(70, 102)
		_enemy_hand_area.add_child(card)


func _refresh_column_highlights() -> void:
	if _state != BattleState.PLAYER_TURN or _phase != TurnPhases.Phase.PLAY:
		for btn in _column_buttons:
			btn.modulate = Color(0.75, 0.75, 0.78)
			btn.disabled = false
		return
	var card: PlayingCard = null
	if _selected_hand_index >= 0:
		card = _peek_player(_selected_hand_index)
	for i in range(_column_buttons.size()):
		var btn := _column_buttons[i]
		var col: SolitaireColumn = shared_board.columns[i]
		if card == null:
			btn.modulate = Color(0.9, 0.9, 0.92)
			btn.disabled = false
		elif col.can_accept(card):
			btn.modulate = Color(1.15, 1.12, 0.75)
			btn.disabled = false
		else:
			btn.modulate = Color(0.55, 0.55, 0.58)
			btn.disabled = true


func _refresh_solitaire_ui() -> void:
	for i in range(_column_buttons.size()):
		var col: SolitaireColumn = shared_board.columns[i]
		var top := col.top_rank()
		var mark := "✓K" if col.is_complete() else ("—" if top <= 0 else CardConstants.rank_label(top))
		_column_buttons[i].text = "%s\n%s" % [CardConstants.SUIT_SYMBOL[col.column_suit], mark]

	for i in range(_column_stack_areas.size()):
		var stack := _column_stack_areas[i]
		for c in stack.get_children():
			c.queue_free()
		var col: SolitaireColumn = shared_board.columns[i]
		if col.cards.is_empty():
			continue
		for j in range(col.cards.size()):
			var card: PlayingCard = col.cards[j]
			var is_player_owned := col.card_owner_at(j)
			var ci := i
			var widget := CardVisualBuilder.build_solitaire_card_widget(
				card,
				is_player_owned,
				func(): _hint_label.text = card_tooltip(card),
			func(): _hint_label.text = "悬停卡牌查看属性。",
			)
			widget.position = Vector2(0, j * SOLITAIRE_OVERLAP)
			stack.add_child(widget)


func _refresh_hand_ui() -> void:
	_clear_hand_widgets()
	if _state != BattleState.PLAYER_TURN and not _counter_window:
		if not (_is_multiplayer_game() and _state == BattleState.ENEMY_TURN):
			return
	var is_interactive := (_state == BattleState.PLAYER_TURN and not _counter_window) or _counter_window
	for i in range(player_hand.size()):
		var card := player_hand[i]
		var w := HandCardWidget.new()
		var idx := i
		w.setup(
			card,
			i,
			func(): await _on_card_play_requested(idx),
			func(): _hint_label.text = card_tooltip(card),
		)
		w.set_selected(_selected_hand_index == i)
		w.set_discard_marked(i in _discard_pick)
		if not is_interactive:
			w.mouse_filter = Control.MOUSE_FILTER_IGNORE
			w.modulate = Color(0.75, 0.75, 0.75)
		if _counter_window:
			if card.is_counter():
				w.set_counter_highlight(true)
			else:
				w.modulate = Color(0.4, 0.4, 0.4)
		_hand_area.add_child(w)
		_hand_widgets.append(w)


func _toggle_discard_pick(index: int) -> void:
	if index in _discard_pick:
		_discard_pick.erase(index)
	else:
		_discard_pick.append(index)
	_refresh_hand_ui()
	_update_phase_controls()


func _clear_hand_widgets() -> void:
	for w in _hand_widgets:
		if is_instance_valid(w):
			w.queue_free()
	_hand_widgets.clear()


func card_tooltip(card: PlayingCard) -> String:
	var rank_info := "%s%s" % [card.get_rank_text(), card.get_suit_symbol()]
	var tip := rank_info

	var has_instant := card.is_instant()
	var has_settle := card.has_settlement()

	var type_parts: Array[String] = []
	if has_instant:
		var shown_counter: bool = card.instant_kind == CardConstants.InstantKind.COUNTER
		if not shown_counter:
			for eid in card.effect_id_list:
				var e: Dictionary = EffectCatalog.get_effect_by_id(eid)
				if str(e.get("category", "")) == "instant_counter":
					shown_counter = true
					break
		if shown_counter:
			type_parts.append("反制")
		else:
			type_parts.append("即时")
	if has_settle:
		type_parts.append(EffectCatalog.get_settle_type_name(card.settlement_kind))
		for eid in card.effect_id_list:
			var e: Dictionary = EffectCatalog.get_effect_by_id(eid)
			if str(e.get("category", "")).begins_with("settle"):
				var sname: String = EffectCatalog.get_settle_type_name(int(e.get("settlement_kind_override", -1)))
				if sname.is_empty():
					match str(e.get("category", "")):
						"settle_damage": sname = "结算伤害"
						"settle_defense": sname = "结算防御"
						"settle_buff": sname = "结算BUFF"
				type_parts.append(sname)

	var eff_summary: String = card.effect_text.replace("\n", " + ")
	if not eff_summary.is_empty():
		tip += "  " + eff_summary
	if not type_parts.is_empty():
		tip += "\n" + " + ".join(type_parts)

	var detail: String = card.description
	if not detail.is_empty():
		tip += "\n" + detail

	tip += "\n⚡ %d" % card.get_cost()

	var buf_lines: Array[String] = []
	var buf_types: Array[int] = []
	if card.settle_buff_type >= 0:
		buf_types.append(card.settle_buff_type)
	if card.settle_debuff_type >= 0:
		buf_types.append(card.settle_debuff_type)
	if card.instant_buff_type >= 0:
		buf_types.append(card.instant_buff_type)
	if card.instant_debuff_type >= 0:
		buf_types.append(card.instant_debuff_type)
	for eid in card.effect_id_list:
		var e: Dictionary = EffectCatalog.get_effect_by_id(eid)
		var bt: int = int(e.get("buff_type", -1))
		if bt >= 0:
			buf_types.append(bt)
		var dt: int = int(e.get("debuff_type", -1))
		if dt >= 0:
			buf_types.append(dt)
	for bt in buf_types:
		var name: String = BuffTypes.NAMES.get(bt, "?")
		var desc: String = BuffTypes.DESCRIPTIONS.get(bt, "")
		if name != "?":
			buf_lines.append("%s：%s" % [name, desc])
	if buf_lines:
		tip += "\n" + "\n".join(buf_lines)
	return tip


func _spawn_float_text_near(text: String, is_debuff: bool, is_player: bool) -> void:
	var layer := get_node_or_null("%FloatTextLayer") as Control
	if layer == null:
		return
	var sprite := _player_sprite if is_player else _enemy_sprite
	var base_at := sprite.global_position + Vector2(40, 20)
	var at := Vector2(randf_range(base_at.x - 30, base_at.x + 30), randf_range(base_at.y - 10, base_at.y + 10))
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 17)
	if text.begins_with("+") and not is_debuff:
		lbl.add_theme_color_override("font_color", Color(0.25, 0.95, 0.35))
	elif text.begins_with("+") and "盾" in text:
		lbl.add_theme_color_override("font_color", Color(0.35, 0.65, 1.0))
	else:
		lbl.add_theme_color_override("font_color", Color(1, 0.4, 0.35) if is_debuff else Color(0.45, 1, 0.55))
	lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.5))
	lbl.position = at
	lbl.z_index = 20
	layer.add_child(lbl)
	var tw := create_tween()
	tw.tween_property(lbl, "position:y", at.y - 40, 0.85)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.85)
	tw.finished.connect(lbl.queue_free)


func _show_result(won: bool) -> void:
	if _battle_over:
		return
	_battle_over = true
	_state = BattleState.OVER
	BattleAudio.stop_music(0.8)
	if won:
		BattleAudio.play_victory()
	else:
		BattleAudio.play_defeat()
	var gf := _game_flow()
	if gf:
		gf.call("set_battle_result", won)
		if won and not _is_challenge_mode() and not _is_multiplayer_game():
			gf.call("unlock_after_clearing", int(gf.get("current_level_id")))
	_phase_btn.disabled = true
	_quit_btn.visible = false
	_hint_label.text = ""
	_refresh_all_ui()
	_build_result_popup(won)
	await BattleAnimations.fade_in_overlay(_result_overlay, 0.4)


func _build_result_popup(won: bool) -> void:
	if _result_overlay and is_instance_valid(_result_overlay):
		_result_overlay.queue_free()
	_result_overlay = Control.new()
	_result_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_result_overlay.z_index = 100
	_result_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_result_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.7)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_result_overlay.add_child(dim)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -300
	panel.offset_top = -160
	panel.offset_right = 300
	panel.offset_bottom = 160
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	_result_overlay.add_child(panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.08, 0.1, 0.15)
	panel_style.border_width_left = 2
	panel_style.border_width_right = 2
	panel_style.border_width_top = 2
	panel_style.border_width_bottom = 2
	panel_style.border_color = Color(0.75, 0.18, 0.22)
	panel_style.corner_radius_top_left = 8
	panel_style.corner_radius_top_right = 8
	panel_style.corner_radius_bottom_left = 8
	panel_style.corner_radius_bottom_right = 8
	panel.add_theme_stylebox_override("panel", panel_style)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_bottom", 24)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 20)
	margin.add_child(vbox)

	var title := Label.new()
	title.text = "胜利！" if won else "失败…"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color(0.95, 0.85, 0.35) if won else Color(0.85, 0.35, 0.3))
	vbox.add_child(title)

	var btn := Button.new()
	btn.text = "返回主菜单"
	btn.custom_minimum_size = Vector2(220, 60)
	btn.add_theme_font_size_override("font_size", 19)
	btn.add_theme_color_override("font_color", Color(0.88, 0.86, 0.82))
	btn.pressed.connect(_on_result_button)

	var btn_normal := StyleBoxFlat.new()
	btn_normal.bg_color = Color(0.15, 0.16, 0.22)
	btn_normal.border_width_left = 2
	btn_normal.border_width_right = 2
	btn_normal.border_width_top = 2
	btn_normal.border_width_bottom = 2
	btn_normal.border_color = Color(0.75, 0.18, 0.22)
	btn_normal.corner_radius_top_left = 6
	btn_normal.corner_radius_top_right = 6
	btn_normal.corner_radius_bottom_left = 6
	btn_normal.corner_radius_bottom_right = 6
	btn.add_theme_stylebox_override("normal", btn_normal)

	var btn_hover := StyleBoxFlat.new()
	btn_hover.bg_color = Color(0.65, 0.15, 0.2)
	btn_hover.border_color = Color(1.0, 0.25, 0.3)
	btn_hover.border_width_left = 2
	btn_hover.border_width_right = 2
	btn_hover.border_width_top = 2
	btn_hover.border_width_bottom = 2
	btn_hover.corner_radius_top_left = 6
	btn_hover.corner_radius_top_right = 6
	btn_hover.corner_radius_bottom_left = 6
	btn_hover.corner_radius_bottom_right = 6
	btn.add_theme_stylebox_override("hover", btn_hover)

	vbox.add_child(btn)
	_result_btn = btn


func _on_result_button() -> void:
	BattleAudio.stop_music()
	var gf := _game_flow()
	var was_challenge := _is_challenge_mode()
	var was_multiplayer := _is_multiplayer_game()
	if gf:
		gf.set("is_challenge_mode", false)
		gf.set("is_multiplayer", false)
	if was_multiplayer:
		multiplayer.multiplayer_peer = null
	if was_challenge or was_multiplayer:
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/select_level.tscn")


func _on_quit() -> void:
	BattleAudio.stop_music()
	var gf := _game_flow()
	var was_challenge := _is_challenge_mode()
	var was_multiplayer := _is_multiplayer_game()
	if gf:
		gf.set("is_challenge_mode", false)
		gf.set("is_multiplayer", false)
	if was_multiplayer:
		multiplayer.multiplayer_peer = null
	if was_challenge or was_multiplayer:
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/select_level.tscn")


func _play_anim_safe(anim: AnimationPlayer, anim_name: StringName) -> void:
	if anim and anim.has_animation(str(anim_name)):
		anim.play(anim_name)
		await anim.animation_finished
	else:
		await get_tree().create_timer(0.12).timeout


func _setup_discard_viewer_button() -> void:
	if _discard_count == null:
		return
	var discard_panel := _discard_count.get_parent() as Control
	if discard_panel == null:
		return

	var btn := Button.new()
	btn.text = "查看弃牌"
	btn.custom_minimum_size = Vector2(88, 36)
	btn.add_theme_font_size_override("font_size", 14)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	discard_panel.add_child(btn)
	btn.pressed.connect(_on_discard_clicked)


func _on_discard_clicked() -> void:
	if _discard_viewer_overlay and is_instance_valid(_discard_viewer_overlay):
		_close_discard_viewer()
		return
	if _battle_over:
		return
	var pile := shared_deck.discard_pile
	if pile.is_empty():
		_hint_label.text = "弃牌区为空。"
		return
	_show_discard_viewer(pile)


func _show_discard_viewer(pile: Array[PlayingCard]) -> void:
	_discard_viewer_overlay = Control.new()
	_discard_viewer_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_discard_viewer_overlay.z_index = 20
	_discard_viewer_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_discard_viewer_overlay)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_discard_viewer_overlay.add_child(dim)

	var close_btn := Button.new()
	close_btn.flat = true
	close_btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	close_btn.pressed.connect(_close_discard_viewer)
	_discard_viewer_overlay.add_child(close_btn)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -360
	panel.offset_top = -240
	panel.offset_right = 360
	panel.offset_bottom = 240
	_discard_viewer_overlay.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "弃牌区（%d 张）" % pile.size()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.9, 0.88, 0.82))
	vbox.add_child(title)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(680, 400)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(grid)

	var card_size := Vector2(110, 158)
	for c in pile:
		var wrapper := Control.new()
		wrapper.custom_minimum_size = card_size
		wrapper.mouse_filter = Control.MOUSE_FILTER_PASS

		var face := CardVisualBuilder.build_column_card(c, true, card_size)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wrapper.add_child(face)

		var hover_btn := Button.new()
		hover_btn.flat = true
		hover_btn.set_anchors_preset(Control.PRESET_FULL_RECT)
		hover_btn.mouse_entered.connect(func(): _hint_label.text = card_tooltip(c))
		hover_btn.mouse_exited.connect(func(): _hint_label.text = "弃牌区 · 点击空白处关闭")
		wrapper.add_child(hover_btn)

		grid.add_child(wrapper)

	var hint := Label.new()
	hint.text = "点击卡片查看详情 · 点击遮罩关闭"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.5, 0.5, 0.55))
	vbox.add_child(hint)


func _close_discard_viewer() -> void:
	if _discard_viewer_overlay and is_instance_valid(_discard_viewer_overlay):
		_discard_viewer_overlay.queue_free()
	_discard_viewer_overlay = null
