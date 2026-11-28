extends Control

@onready var suit_list_container: VBoxContainer = %SuitListContainer
@onready var effect_category_buttons: HBoxContainer = %EffectCategoryButtons
@onready var effect_list_container: ScrollContainer = %EffectListContainer
@onready var preview_card_container: Control = %PreviewCardContainer
@onready var selected_effect_label: Label = %SelectedEffectLabel
@onready var confirm_btn: Button = %ConfirmButton
@onready var finish_btn: Button = %FinishButton
@onready var reset_btn: Button = %ResetButton

var current_config: DeckConfig
var selected_suit: int = -1
var selected_rank: int = -1
var selected_effect_id: String = ""
var selected_effect_id2: String = ""
var current_category: String = "instant_normal"

var _deck_name_lbl: Label
var _slot_btns: Array[Button] = []
var _editing_slot: int = -1
var _is_readonly: bool = false
var _game_flow: Node

signal confirmed

func _ready() -> void:
	_game_flow = get_node_or_null("/root/GameFlow")
	current_config = DeckConfig.new()
	_editing_slot = -1

	if _game_flow:
		var active: int = _game_flow.get_active_slot()
		if active >= 0 and _game_flow.is_slot_used(active):
			_editing_slot = active
			current_config = _game_flow.get_slot_deck_config(active)

	_build_deck_bar()
	_build_suit_rank_list()
	_build_category_buttons()
	_refresh_effect_list()
	confirm_btn.pressed.connect(func():
		BattleAnimations.button_press_effect(confirm_btn)
		_on_confirm()
	)
	finish_btn.pressed.connect(func():
		BattleAnimations.button_press_effect(finish_btn)
		_on_finish()
	)
	reset_btn.pressed.connect(func():
		BattleAnimations.button_press_effect(reset_btn)
		_on_reset()
	)
	_theme_buttons()


func _build_deck_bar() -> void:
	var bar := HBoxContainer.new()
	bar.position = Vector2(12, 10)
	bar.add_theme_constant_override("separation", 6)

	var prev_btn := Button.new()
	prev_btn.text = "◀"
	prev_btn.custom_minimum_size = Vector2(28, 30)
	prev_btn.flat = true
	prev_btn.pressed.connect(_on_prev_slot)
	bar.add_child(prev_btn)

	_deck_name_lbl = Label.new()
	_deck_name_lbl.custom_minimum_size = Vector2(140, 30)
	_deck_name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(_deck_name_lbl)

	var next_btn := Button.new()
	next_btn.text = "▶"
	next_btn.custom_minimum_size = Vector2(28, 30)
	next_btn.flat = true
	next_btn.pressed.connect(_on_next_slot)
	bar.add_child(next_btn)

	bar.add_child(_make_bar_spacer())

	var slot_count := 5
	if _game_flow:
		slot_count = _game_flow.get_slot_count()
	for i in range(slot_count):
		var sbtn := Button.new()
		sbtn.text = str(i + 1)
		sbtn.custom_minimum_size = Vector2(30, 30)
		sbtn.flat = true
		sbtn.name = "SlotBtn_%d" % i
		sbtn.pressed.connect(_make_slot_press_handler(i))
		_slot_btns.append(sbtn)
		bar.add_child(sbtn)

	bar.add_child(_make_bar_spacer())

	var save_btn := Button.new()
	save_btn.text = "保存"
	save_btn.custom_minimum_size = Vector2(56, 30)
	save_btn.flat = true
	save_btn.pressed.connect(_on_save_deck)
	bar.add_child(save_btn)

	add_child(bar)
	_refresh_deck_bar()


func _make_bar_spacer() -> Control:
	var sp := Control.new()
	sp.size_flags_horizontal = SIZE_EXPAND_FILL
	return sp


func _make_slot_press_handler(slot: int) -> Callable:
	return func(): _on_slot_selected(slot)


func _refresh_deck_bar() -> void:
	_deck_name_lbl.text = _slot_display_name(_editing_slot)
	if _is_readonly:
		_deck_name_lbl.text += " (只读)"
	var slot_count := 5
	if _game_flow:
		slot_count = _game_flow.get_slot_count()
	for i in range(slot_count):
		if i >= _slot_btns.size():
			break
		var btn := _slot_btns[i]
		var used: bool = _game_flow != null and _game_flow.is_slot_used(i)
		var active: bool = i == _editing_slot
		btn.add_theme_color_override("font_color", Color(0.65, 0.85, 0.35) if used else Color(0.45, 0.45, 0.45))
		if active:
			btn.add_theme_color_override("font_color", Color(0.95, 0.8, 0.2))
		btn.tooltip_text = _game_flow.get_slot_name(i) if _game_flow else "槽位 %d" % (i + 1)


func _slot_display_name(slot: int) -> String:
	if _game_flow:
		return _game_flow.get_slot_name(slot)
	return "默认卡组" if slot < 0 else "槽位 %d" % (slot + 1)


func _on_prev_slot() -> void:
	var min_idx := -1
	var max_idx := 4
	if _game_flow:
		max_idx = _game_flow.get_slot_count() - 1
	if _editing_slot <= min_idx:
		return
	switch_to_slot(_editing_slot - 1)


func _on_next_slot() -> void:
	var max_idx := 4
	if _game_flow:
		max_idx = _game_flow.get_slot_count() - 1
	if _editing_slot >= max_idx:
		return
	switch_to_slot(_editing_slot + 1)


func _on_slot_selected(slot: int) -> void:
	if slot == _editing_slot:
		return
	switch_to_slot(slot)


func switch_to_slot(slot: int) -> void:
	_editing_slot = slot
	_is_readonly = (slot < 0)
	if slot < 0:
		current_config = DeckConfig.default_config()
	elif _game_flow:
		current_config = _game_flow.get_slot_deck_config(slot)
	else:
		current_config = DeckConfig.new()
	selected_suit = -1
	selected_rank = -1
	selected_effect_id = ""
	selected_effect_id2 = ""
	current_category = "instant_normal"
	_on_category_selected("instant_normal")
	_rebuild_suit_rank_list()
	_refresh_preview()
	_refresh_deck_bar()


func _on_save_deck() -> void:
	if not _game_flow:
		return
	if _is_readonly:
		return
	if not current_config.is_complete_for_side(true):
		return

	var target_slot := _editing_slot
	if target_slot < 0:
		for i in range(_game_flow.get_slot_count()):
			if not _game_flow.is_slot_used(i):
				target_slot = i
				break
		if target_slot < 0:
			target_slot = 0

	var name: String
	if _game_flow.is_slot_used(target_slot):
		name = _game_flow.get_slot_name(target_slot)
	else:
		name = "卡组 %d" % (target_slot + 1)

	_game_flow.save_to_slot(target_slot, name, current_config)
	_game_flow.switch_to_slot(target_slot)
	_editing_slot = target_slot
	_refresh_deck_bar()


func _build_suit_rank_list() -> void:
	var suits = [
		{"id": CardConstants.Suit.HEART, "name": "红桃"},
		{"id": CardConstants.Suit.DIAMOND, "name": "方块"}
	]
	for suit_data in suits:
		var suit_box := HBoxContainer.new()
		suit_box.add_theme_constant_override("separation", 8)

		var suit_label := Label.new()
		suit_label.text = suit_data.name
		suit_label.add_theme_color_override("font_color", Color(0.95, 0.35, 0.45))
		suit_label.add_theme_font_size_override("font_size", 15)
		suit_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		suit_label.custom_minimum_size = Vector2(60, 30)
		suit_box.add_child(suit_label)

		var grid := GridContainer.new()
		grid.columns = 13
		grid.add_theme_constant_override("h_separation", 3)
		grid.add_theme_constant_override("v_separation", 3)
		suit_box.add_child(grid)

		for r in range(1, 14):
			var btn := Button.new()
			btn.text = CardConstants.rank_label(r)
			btn.flat = true
			btn.add_theme_font_size_override("font_size", 13)
			btn.custom_minimum_size = Vector2(36, 28)
			_set_slot_button_style(btn, suit_data.id, r)
			btn.pressed.connect(_make_slot_handler(suit_data.id, r))
			grid.add_child(btn)

		suit_list_container.add_child(suit_box)


func _make_slot_handler(suit_id: int, rank: int) -> Callable:
	return func(): _on_slot_clicked(suit_id, rank)


func _set_slot_button_style(btn: Button, suit: int, rank: int) -> void:
	var filled_normal := StyleBoxFlat.new()
	filled_normal.bg_color = Color(0.35, 0.55, 0.2)
	filled_normal.border_width_left = 1
	filled_normal.border_width_right = 1
	filled_normal.border_width_top = 1
	filled_normal.border_width_bottom = 1
	filled_normal.border_color = Color(0.5, 0.75, 0.35)
	filled_normal.corner_radius_top_left = 3
	filled_normal.corner_radius_top_right = 3
	filled_normal.corner_radius_bottom_left = 3
	filled_normal.corner_radius_bottom_right = 3

	var empty_normal := StyleBoxFlat.new()
	empty_normal.bg_color = Color(0.18, 0.2, 0.26)
	empty_normal.border_width_left = 1
	empty_normal.border_width_right = 1
	empty_normal.border_width_top = 1
	empty_normal.border_width_bottom = 1
	empty_normal.border_color = Color(0.45, 0.15, 0.18)
	empty_normal.corner_radius_top_left = 3
	empty_normal.corner_radius_top_right = 3
	empty_normal.corner_radius_bottom_left = 3
	empty_normal.corner_radius_bottom_right = 3

	if current_config.has_entry(suit, rank):
		btn.add_theme_stylebox_override("normal", filled_normal)
		btn.add_theme_color_override("font_color", Color(0.05, 0.12, 0.05))
	else:
		btn.add_theme_stylebox_override("normal", empty_normal)
		btn.add_theme_color_override("font_color", Color(0.75, 0.72, 0.65))


func _rebuild_suit_rank_list() -> void:
	var suits: Array = [CardConstants.Suit.HEART, CardConstants.Suit.DIAMOND]
	var suit_idx := 0
	for suit_box in suit_list_container.get_children():
		if suit_box is HBoxContainer:
			var suit_id: int = suits[min(suit_idx, 1)]
			for child in suit_box.get_children():
				if child is GridContainer:
					var rank_idx := 1
					for btn in child.get_children():
						if btn is Button:
							_set_slot_button_style(btn, suit_id, rank_idx)
							rank_idx += 1
			suit_idx += 1


func _build_category_buttons() -> void:
	var categories = [
		{"id": "instant_normal", "name": "普通即时"},
		{"id": "instant_counter", "name": "反制即时"},
		{"id": "settle_damage", "name": "结算伤害"},
		{"id": "settle_defense", "name": "结算防御"},
		{"id": "settle_buff", "name": "结算BUFF/DEBUFF"},
	]

	var cat_normal := StyleBoxFlat.new()
	cat_normal.bg_color = Color(0.18, 0.2, 0.26)
	cat_normal.border_width_left = 1
	cat_normal.border_width_right = 1
	cat_normal.border_width_top = 1
	cat_normal.border_width_bottom = 1
	cat_normal.border_color = Color(0.45, 0.15, 0.18)
	cat_normal.corner_radius_top_left = 4
	cat_normal.corner_radius_top_right = 4
	cat_normal.corner_radius_bottom_left = 4
	cat_normal.corner_radius_bottom_right = 4

	var cat_active := StyleBoxFlat.new()
	cat_active.bg_color = Color(0.65, 0.15, 0.2)
	cat_active.border_color = Color(1.0, 0.25, 0.3)
	cat_active.border_width_left = 1
	cat_active.border_width_right = 1
	cat_active.border_width_top = 1
	cat_active.border_width_bottom = 1
	cat_active.corner_radius_top_left = 4
	cat_active.corner_radius_top_right = 4
	cat_active.corner_radius_bottom_left = 4
	cat_active.corner_radius_bottom_right = 4

	for cat in categories:
		var btn := Button.new()
		btn.text = cat.name
		btn.flat = true
		btn.add_theme_font_size_override("font_size", 13)
		btn.custom_minimum_size = Vector2(90, 34)
		btn.add_theme_color_override("font_color", Color(0.8, 0.78, 0.72))
		if cat.id == current_category:
			btn.add_theme_stylebox_override("normal", cat_active)
			btn.add_theme_color_override("font_color", Color(0.95, 0.92, 0.85))
		else:
			btn.add_theme_stylebox_override("normal", cat_normal)
		btn.pressed.connect(_make_category_handler(cat.id))
		effect_category_buttons.add_child(btn)


func _make_category_handler(cat_id: String) -> Callable:
	return func(): _on_category_selected(cat_id)


func _on_category_selected(category_id: String) -> void:
	current_category = category_id
	selected_effect_id = ""
	selected_effect_id2 = ""

	var cat_normal := StyleBoxFlat.new()
	cat_normal.bg_color = Color(0.18, 0.2, 0.26)
	cat_normal.border_width_left = 1
	cat_normal.border_width_right = 1
	cat_normal.border_width_top = 1
	cat_normal.border_width_bottom = 1
	cat_normal.border_color = Color(0.45, 0.15, 0.18)
	cat_normal.corner_radius_top_left = 4
	cat_normal.corner_radius_top_right = 4
	cat_normal.corner_radius_bottom_left = 4
	cat_normal.corner_radius_bottom_right = 4

	var cat_active := StyleBoxFlat.new()
	cat_active.bg_color = Color(0.65, 0.15, 0.2)
	cat_active.border_color = Color(1.0, 0.25, 0.3)
	cat_active.border_width_left = 1
	cat_active.border_width_right = 1
	cat_active.border_width_top = 1
	cat_active.border_width_bottom = 1
	cat_active.corner_radius_top_left = 4
	cat_active.corner_radius_top_right = 4
	cat_active.corner_radius_bottom_left = 4
	cat_active.corner_radius_bottom_right = 4

	var cat_ids = [
		"instant_normal", "instant_counter", "settle_damage",
		"settle_defense", "settle_buff"
	]
	var idx := 0
	for btn in effect_category_buttons.get_children():
		if btn is Button:
			if cat_ids[min(idx, 4)] == category_id:
				btn.add_theme_stylebox_override("normal", cat_active)
				btn.add_theme_color_override("font_color", Color(0.95, 0.92, 0.85))
			else:
				btn.add_theme_stylebox_override("normal", cat_normal)
				btn.add_theme_color_override("font_color", Color(0.8, 0.78, 0.72))
			idx += 1

	_refresh_effect_list()
	_refresh_preview()


func _refresh_effect_list() -> void:
	for child in effect_list_container.get_children():
		child.queue_free()

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	vbox.size_flags_horizontal = SIZE_EXPAND_FILL
	vbox.size_flags_vertical = SIZE_EXPAND_FILL
	effect_list_container.add_child(vbox)

	var effects: Array[Dictionary] = EffectCatalog.get_effects_for_category(current_category)

	if effects.is_empty():
		var empty_label := Label.new()
		empty_label.text = "该分类暂无可用效果"
		empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_label.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))
		vbox.add_child(empty_label)
		return

	for entry in effects:
		var btn := Button.new()
		var desc: String = EffectCatalog.format_description(entry)
		var buf_detail: String = EffectCatalog.get_buff_debuff_detail(entry)
		var cost: int = int(entry.get("cost", 0))
		btn.text = ("[%d费] " % cost) + entry.name + "\n" + desc
		btn.flat = true
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.custom_minimum_size = Vector2(0, 56)
		btn.size_flags_horizontal = SIZE_EXPAND_FILL
		btn.add_theme_color_override("font_color", Color(0.78, 0.76, 0.7))
		if buf_detail:
			btn.tooltip_text = "%s\n\n%s" % [desc, buf_detail]

		var ef_normal := StyleBoxFlat.new()
		ef_normal.bg_color = Color(0.15, 0.17, 0.22)
		ef_normal.border_width_left = 1
		ef_normal.border_width_right = 1
		ef_normal.border_width_top = 1
		ef_normal.border_width_bottom = 1
		ef_normal.border_color = Color(0.35, 0.12, 0.15)
		ef_normal.corner_radius_top_left = 4
		ef_normal.corner_radius_top_right = 4
		ef_normal.corner_radius_bottom_left = 4
		ef_normal.corner_radius_bottom_right = 4

		btn.add_theme_stylebox_override("normal", ef_normal)

		var ef_hover := StyleBoxFlat.new()
		ef_hover.bg_color = Color(0.25, 0.28, 0.35)
		ef_hover.border_color = Color(0.55, 0.18, 0.22)
		ef_hover.border_width_left = 1
		ef_hover.border_width_right = 1
		ef_hover.border_width_top = 1
		ef_hover.border_width_bottom = 1
		ef_hover.corner_radius_top_left = 4
		ef_hover.corner_radius_top_right = 4
		ef_hover.corner_radius_bottom_left = 4
		ef_hover.corner_radius_bottom_right = 4
		btn.add_theme_stylebox_override("hover", ef_hover)

		if entry.id == selected_effect_id or entry.id == selected_effect_id2:
			var ef_sel := StyleBoxFlat.new()
			ef_sel.bg_color = Color(0.45, 0.18, 0.12)
			ef_sel.border_color = Color(0.9, 0.25, 0.3)
			ef_sel.border_width_left = 1
			ef_sel.border_width_right = 1
			ef_sel.border_width_top = 1
			ef_sel.border_width_bottom = 1
			ef_sel.corner_radius_top_left = 4
			ef_sel.corner_radius_top_right = 4
			ef_sel.corner_radius_bottom_left = 4
			ef_sel.corner_radius_bottom_right = 4
			btn.add_theme_stylebox_override("normal", ef_sel)
			btn.disabled = true

		if selected_suit >= 0 and selected_rank >= 0:
			var existing := current_config.get_entries(selected_suit, selected_rank)
			var err := EffectCatalog.can_combine(existing, entry.id, selected_rank)
			if not err.is_empty():
				btn.disabled = true
				btn.add_theme_color_override("font_color", Color(0.35, 0.33, 0.3))
				btn.tooltip_text = "%s\n（%s）" % [btn.tooltip_text if btn.tooltip_text else desc, err]

		btn.pressed.connect(_make_effect_handler(entry.id))
		vbox.add_child(btn)


func _make_effect_handler(effect_id: String) -> Callable:
	return func(): _on_effect_selected(effect_id)


func _on_effect_selected(effect_id: String) -> void:
	if _is_readonly:
		return
	if selected_suit < 0 or selected_rank < 0:
		return
	var existing := current_config.get_entries(selected_suit, selected_rank)
	if existing.size() >= 2:
		return

	if existing.has(effect_id):
		return

	var err := EffectCatalog.can_combine(existing, effect_id, selected_rank)
	if not err.is_empty():
		return

	current_config.add_entry(selected_suit, selected_rank, effect_id)
	_rebuild_suit_rank_list()
	_refresh_effect_list()
	_refresh_preview()


func _on_slot_clicked(suit: int, rank: int) -> void:
	selected_suit = suit
	selected_rank = rank
	var ids := current_config.get_entries(suit, rank)
	selected_effect_id = ids[0] if ids.size() > 0 else ""
	selected_effect_id2 = ids[1] if ids.size() > 1 else ""
	if ids.size() > 0:
		var entry: Dictionary = EffectCatalog.get_effect_by_id(ids[0])
		if entry:
			current_category = entry.get("category", "instant_normal")
			_on_category_selected(current_category)
	else:
		current_category = "instant_normal"
		_on_category_selected(current_category)
	_refresh_preview()
	_refresh_effect_list()


func _refresh_preview() -> void:
	for child in preview_card_container.get_children():
		child.queue_free()
	selected_effect_label.text = ""

	if selected_suit < 0 or selected_rank < 0:
		var tip := Label.new()
		tip.text = "◀ 点击左侧卡牌\n选择效果"
		tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tip.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))
		tip.add_theme_font_size_override("font_size", 14)
		tip.set_anchors_preset(Control.PRESET_FULL_RECT)
		preview_card_container.add_child(tip)
		return

	var c: PlayingCard = CardLibrary._make_pip_card(selected_rank, selected_suit)
	var ids := current_config.get_entries(selected_suit, selected_rank)
	if ids.size() >= 1:
		var entry: Dictionary = EffectCatalog.get_effect_by_id(ids[0])
		if entry:
			EffectCatalog.apply_effect_to_card(c, entry)
	if ids.size() >= 2:
		var entry2: Dictionary = EffectCatalog.get_effect_by_id(ids[1])
		if entry2:
			EffectCatalog.apply_effect_to_card(c, entry2)

	var label_text := ""
	var total_cost := current_config.get_total_cost(selected_suit, selected_rank)
	if ids.size() > 0:
		var parts: Array[String] = []
		for eid in ids:
			var e := EffectCatalog.get_effect_by_id(eid)
			var buf := EffectCatalog.get_buff_debuff_detail(e)
			var line: String = e.get("name", "")
			if buf:
				line += "\n  " + buf.replace("\n", "\n  ")
			parts.append(line)
		label_text = "已绑定(%d/%d费)：" % [total_cost, selected_rank] + "\n".join(parts)
	selected_effect_label.text = label_text

	var widget: Control = CardVisualBuilder.build_hand_card(c, Vector2(150, 214))
	widget.set_anchors_preset(Control.PRESET_CENTER)
	preview_card_container.add_child(widget)


func _on_reset() -> void:
	if _is_readonly:
		return
	current_config = DeckConfig.new()
	selected_suit = -1
	selected_rank = -1
	selected_effect_id = ""
	selected_effect_id2 = ""
	current_category = "instant_normal"
	_on_category_selected("instant_normal")
	_rebuild_suit_rank_list()
	_refresh_preview()


func _on_confirm() -> void:
	var err := CardLibrary.validate_deck_config(current_config, true)
	if not err.is_empty():
		OS.alert(err)
		return
	var gf = get_node_or_null("/root/GameFlow")
	if gf:
		if _editing_slot >= 0:
			gf.save_to_slot(_editing_slot, gf.get_slot_name(_editing_slot), current_config)
		gf.switch_to_slot(_editing_slot)
		gf.player_deck_config_dict = current_config.to_dict()
		gf.go_battle()
	else:
		confirmed.emit()


func _on_finish() -> void:
	var gf = get_node_or_null("/root/GameFlow")
	if gf:
		if _editing_slot >= 0:
			gf.save_to_slot(_editing_slot, gf.get_slot_name(_editing_slot), current_config)
		gf.switch_to_slot(_editing_slot)
		gf.player_deck_config_dict = current_config.to_dict()
		gf.go_main_menu()


func save_config() -> Dictionary:
	return current_config.to_dict()


func _theme_buttons() -> void:
	var btn_style := StyleBoxFlat.new()
	btn_style.bg_color = Color(0.15, 0.16, 0.22)
	btn_style.border_width_left = 2
	btn_style.border_width_right = 2
	btn_style.border_width_top = 2
	btn_style.border_width_bottom = 2
	btn_style.border_color = Color(0.75, 0.18, 0.22)
	btn_style.corner_radius_top_left = 6
	btn_style.corner_radius_top_right = 6
	btn_style.corner_radius_bottom_left = 6
	btn_style.corner_radius_bottom_right = 6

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

	for btn in [confirm_btn, finish_btn, reset_btn]:
		btn.add_theme_stylebox_override("normal", btn_style)
		btn.add_theme_stylebox_override("hover", hover)
		btn.add_theme_color_override("font_color", Color(0.88, 0.86, 0.82))
		btn.add_theme_color_override("font_hover_color", Color.WHITE)
		btn.add_theme_font_size_override("font_size", 14)

	_theme_bar_buttons()
	_theme_slot_grid()


func _theme_bar_buttons() -> void:
	var bar_normal := StyleBoxFlat.new()
	bar_normal.bg_color = Color(0.16, 0.18, 0.24)
	bar_normal.border_width_left = 1
	bar_normal.border_width_right = 1
	bar_normal.border_width_top = 1
	bar_normal.border_width_bottom = 1
	bar_normal.border_color = Color(0.4, 0.14, 0.16)
	bar_normal.corner_radius_top_left = 3
	bar_normal.corner_radius_top_right = 3
	bar_normal.corner_radius_bottom_left = 3
	bar_normal.corner_radius_bottom_right = 3

	var bar_hover := StyleBoxFlat.new()
	bar_hover.bg_color = Color(0.55, 0.22, 0.15)
	bar_hover.border_color = Color(0.9, 0.25, 0.3)
	bar_hover.border_width_left = 1
	bar_hover.border_width_right = 1
	bar_hover.border_width_top = 1
	bar_hover.border_width_bottom = 1
	bar_hover.corner_radius_top_left = 3
	bar_hover.corner_radius_top_right = 3
	bar_hover.corner_radius_bottom_left = 3
	bar_hover.corner_radius_bottom_right = 3

	for btn in _slot_btns:
		btn.add_theme_stylebox_override("normal", bar_normal)
		btn.add_theme_stylebox_override("hover", bar_hover)
		btn.add_theme_font_size_override("font_size", 12)


func _theme_slot_grid() -> void:
	var slot_normal := StyleBoxFlat.new()
	slot_normal.bg_color = Color(0.18, 0.2, 0.26)
	slot_normal.border_width_left = 1
	slot_normal.border_width_right = 1
	slot_normal.border_width_top = 1
	slot_normal.border_width_bottom = 1
	slot_normal.border_color = Color(0.45, 0.15, 0.18)
	slot_normal.corner_radius_top_left = 3
	slot_normal.corner_radius_top_right = 3
	slot_normal.corner_radius_bottom_left = 3
	slot_normal.corner_radius_bottom_right = 3

	var slot_hover := StyleBoxFlat.new()
	slot_hover.bg_color = Color(0.55, 0.22, 0.15)
	slot_hover.border_color = Color(0.9, 0.25, 0.3)
	slot_hover.border_width_left = 1
	slot_hover.border_width_right = 1
	slot_hover.border_width_top = 1
	slot_hover.border_width_bottom = 1
	slot_hover.corner_radius_top_left = 3
	slot_hover.corner_radius_top_right = 3
	slot_hover.corner_radius_bottom_left = 3
	slot_hover.corner_radius_bottom_right = 3

	var suits: Array = [CardConstants.Suit.HEART, CardConstants.Suit.DIAMOND]
	var suit_idx := 0
	for suit_box in suit_list_container.get_children():
		if suit_box is HBoxContainer:
			for child in suit_box.get_children():
				if child is GridContainer:
					for btn in child.get_children():
						if btn is Button:
							btn.add_theme_stylebox_override("normal", slot_normal)
							btn.add_theme_stylebox_override("hover", slot_hover)
			suit_idx += 1
