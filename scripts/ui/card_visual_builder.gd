class_name CardVisualBuilder
extends RefCounted
## 标准扑克牌 UI：浅底深字、花色区分、圆角边框、文字不溢出。
## 共用接龙区卡牌归属区分：玩家打出白底、敌方打出灰底。


const CARD_WIDTH := 136.0
const CARD_HEIGHT := 196.0
const CARD_SIZE := Vector2(CARD_WIDTH, CARD_HEIGHT)

const COLUMN_CARD_WIDTH := 122.0
const COLUMN_CARD_HEIGHT := 172.0
const COLUMN_CARD_SIZE := Vector2(COLUMN_CARD_WIDTH, COLUMN_CARD_HEIGHT)


static func build_hand_card(card: PlayingCard, pixel_size: Vector2 = CARD_SIZE) -> Control:
	var root := Control.new()
	root.custom_minimum_size = pixel_size
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bg_color := Color(0.96, 0.96, 0.93)
	var border_color := Color(0.12, 0.12, 0.15)

	var outer := ColorRect.new()
	outer.color = border_color
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(outer)

	var inner := ColorRect.new()
	inner.color = bg_color
	inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	inner.offset_left = 3
	inner.offset_top = 3
	inner.offset_right = -3
	inner.offset_bottom = -3
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(inner)

	var suit_col := Color(0.85, 0.12, 0.15) if CardConstants.suit_color(card.get_suit_for_play()) == CardConstants.CardColor.RED else Color(0.1, 0.1, 0.12)
	var padding := 6.0
	var inner_w := pixel_size.x - padding * 2
	var inner_h := pixel_size.y - padding * 2

	var rank_lbl := Label.new()
	rank_lbl.text = card.get_rank_text()
	rank_lbl.position = Vector2(padding, padding)
	rank_lbl.size = Vector2(30, 24)
	rank_lbl.add_theme_font_size_override("font_size", 21)
	rank_lbl.add_theme_color_override("font_color", suit_col)
	rank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	rank_lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	rank_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(rank_lbl)

	var suit_lbl := Label.new()
	suit_lbl.text = card.get_suit_symbol()
	suit_lbl.position = Vector2(pixel_size.x - padding - 28, padding)
	suit_lbl.size = Vector2(28, 26)
	suit_lbl.add_theme_font_size_override("font_size", 27)
	suit_lbl.add_theme_color_override("font_color", suit_col)
	suit_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	suit_lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	suit_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(suit_lbl)

	var center_area_y := padding + 30
	var center_area_h := inner_h - 60

	_render_effect_body(card, root, padding, center_area_y, inner_w, center_area_h)

	var bottom_y := pixel_size.y - padding - 24
	var cost_lbl := Label.new()
	cost_lbl.text = "⚡ %d" % card.get_cost()
	cost_lbl.position = Vector2(padding, bottom_y)
	cost_lbl.size = Vector2(inner_w, 18)
	cost_lbl.add_theme_font_size_override("font_size", 14)
	cost_lbl.add_theme_color_override("font_color", Color(0.25, 0.25, 0.28))
	cost_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	cost_lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	cost_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(cost_lbl)

	return root


static func build_column_card(card: PlayingCard, is_player_owned: bool, pixel_size: Vector2 = COLUMN_CARD_SIZE) -> Control:
	var root := Control.new()
	root.custom_minimum_size = pixel_size
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bg_color := Color(0.96, 0.96, 0.93) if is_player_owned else Color(0.62, 0.62, 0.64)
	var border_color := Color(0.12, 0.12, 0.15)

	var outer := ColorRect.new()
	outer.color = border_color
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(outer)

	var inner := ColorRect.new()
	inner.color = bg_color
	inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	inner.offset_left = 3
	inner.offset_top = 3
	inner.offset_right = -3
	inner.offset_bottom = -3
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(inner)

	var suit_col := Color(0.85, 0.12, 0.15) if CardConstants.suit_color(card.get_suit_for_play()) == CardConstants.CardColor.RED else Color(0.1, 0.1, 0.12)
	var padding := 5.0

	var rank_lbl := Label.new()
	rank_lbl.text = card.get_rank_text()
	rank_lbl.position = Vector2(padding, padding)
	rank_lbl.size = Vector2(26, 20)
	rank_lbl.add_theme_font_size_override("font_size", 19)
	rank_lbl.add_theme_color_override("font_color", suit_col)
	rank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	rank_lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	rank_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(rank_lbl)

	var suit_lbl := Label.new()
	suit_lbl.text = card.get_suit_symbol()
	suit_lbl.position = Vector2(pixel_size.x - padding - 24, padding)
	suit_lbl.size = Vector2(24, 24)
	suit_lbl.add_theme_font_size_override("font_size", 25)
	suit_lbl.add_theme_color_override("font_color", suit_col)
	suit_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	suit_lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	suit_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(suit_lbl)

	var center_y := padding + 26
	var center_h := pixel_size.y - padding * 2 - 52

	_render_effect_body(card, root, padding, center_y, pixel_size.x - padding * 2, center_h)

	return root


static func build_solitaire_card_widget(card: PlayingCard, is_player_owned: bool, on_hover_enter: Callable, on_hover_exit: Callable, pixel_size: Vector2 = COLUMN_CARD_SIZE) -> Control:
	var root := Control.new()
	root.custom_minimum_size = pixel_size
	root.mouse_filter = Control.MOUSE_FILTER_PASS

	var face := build_column_card(card, is_player_owned, pixel_size)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(face)

	var highlight := ColorRect.new()
	highlight.color = Color(0.95, 0.85, 0.3, 0.0)
	highlight.set_anchors_preset(Control.PRESET_FULL_RECT)
	highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(highlight)

	var btn := Button.new()
	btn.flat = true
	btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	root.add_child(btn)

	var _entered: bool = false

	btn.mouse_entered.connect(func():
		_entered = true
		highlight.color = Color(0.95, 0.85, 0.3, 0.35)
		var tw := root.create_tween().set_parallel(true)
		tw.tween_property(root, "scale", Vector2(1.08, 1.08), 0.1).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(root, "position:y", root.position.y - 10, 0.1).set_trans(Tween.TRANS_QUAD)
		on_hover_enter.call()
	)

	btn.mouse_exited.connect(func():
		_entered = false
		highlight.color = Color(0.95, 0.85, 0.3, 0.0)
		var tw := root.create_tween().set_parallel(true)
		tw.tween_property(root, "scale", Vector2.ONE, 0.08).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(root, "position:y", root.position.y + 10, 0.08).set_trans(Tween.TRANS_QUAD)
		on_hover_exit.call()
	)

	return root


static func build_card_back(pixel_size: Vector2 = Vector2(70, 102)) -> Control:
	var root := Control.new()
	root.custom_minimum_size = pixel_size

	var outer := ColorRect.new()
	outer.color = Color(0.1, 0.12, 0.18)
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(outer)

	var inner := ColorRect.new()
	inner.color = Color(0.15, 0.18, 0.28)
	inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	inner.offset_left = 3
	inner.offset_top = 3
	inner.offset_right = -3
	inner.offset_bottom = -3
	root.add_child(inner)

	var pat := Label.new()
	pat.text = "◆"
	pat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pat.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pat.set_anchors_preset(Control.PRESET_FULL_RECT)
	pat.add_theme_font_size_override("font_size", 24)
	pat.add_theme_color_override("font_color", Color(0.35, 0.45, 0.65))
	root.add_child(pat)

	return root


static func build_blind_pick_button(on_pressed: Callable, pixel_size: Vector2 = Vector2(106, 152)) -> Control:
	var root := Control.new()
	root.custom_minimum_size = pixel_size
	root.size = pixel_size
	root.mouse_filter = Control.MOUSE_FILTER_PASS

	var back := build_card_back(pixel_size)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(back)

	var highlight := ColorRect.new()
	highlight.color = Color(0.95, 0.85, 0.3, 0.0)
	highlight.set_anchors_preset(Control.PRESET_FULL_RECT)
	highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(highlight)

	var btn := Button.new()
	btn.flat = true
	btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.pressed.connect(on_pressed)

	btn.mouse_entered.connect(func():
		highlight.color = Color(0.95, 0.85, 0.3, 0.25)
	)
	btn.mouse_exited.connect(func():
		highlight.color = Color(0.95, 0.85, 0.3, 0.0)
	)

	root.add_child(btn)
	return root


static func _render_effect_body(card: PlayingCard, parent: Control, x: float, y: float, w: float, h: float) -> void:
	var effect_lines: PackedStringArray = card.effect_text.split("\n", false)

	if effect_lines.size() >= 2:
		_render_multi_effect(parent, x, y, w, effect_lines)
		return

	var has_instant: bool = card.instant_kind != CardConstants.InstantKind.NONE
	var has_settle: bool = card.settlement_kind != CardConstants.SettlementKind.NONE

	var cur_y: float = y + 6
	var type_h: float = 14.0

	if has_instant or has_settle:
		var tcol: Color
		var ttext: String
		if has_instant:
			if card.instant_kind == CardConstants.InstantKind.COUNTER:
				tcol = Color(0.65, 0.18, 0.85); ttext = "反制"
			else:
				tcol = Color(0.18, 0.65, 0.18); ttext = "即时"
		else:
			match card.settlement_kind:
				CardConstants.SettlementKind.DAMAGE: tcol = Color(0.85, 0.18, 0.18); ttext = "结算伤害"
				CardConstants.SettlementKind.DEFENSE: tcol = Color(0.2, 0.5, 0.85); ttext = "结算防御"
				CardConstants.SettlementKind.BUFF: tcol = Color(0.85, 0.65, 0.1); ttext = "结算BUFF"
				_: tcol = Color(0.55, 0.3, 0.75); ttext = "特殊"

		var tlbl: Label = _make_body_label(ttext, x, cur_y, w, type_h, 9, tcol)
		parent.add_child(tlbl)
		cur_y += type_h + 2

	var eff_text: String = card.effect_text
	if eff_text.is_empty():
		eff_text = card.display_name

	var eff_h: float = h - (cur_y - y)
	var eff_lbl: Label = _make_body_label(eff_text, x, cur_y, w, eff_h, 11, Color(0.15, 0.15, 0.18))
	eff_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	eff_lbl.clip_contents = true
	parent.add_child(eff_lbl)


static func _render_multi_effect(parent: Control, x: float, y: float, w: float, lines: PackedStringArray) -> void:
	var cur_y: float = y + 3
	var type_h: float = 13.0
	var eff_h: float = 13.0
	var font_sz: int = 10

	for i in range(lines.size()):
		var ln: String = lines[i].strip_edges()
		var e: Dictionary = _find_effect_by_name(ln)
		var cat: String = str(e.get("category", ""))

		var type_text: String
		var type_col: Color
		match cat:
			"instant_normal":
				type_text = "即时"; type_col = Color(0.18, 0.65, 0.18)
			"instant_counter":
				type_text = "反制"; type_col = Color(0.65, 0.18, 0.85)
			"settle_damage":
				type_text = "结算伤害"; type_col = Color(0.85, 0.18, 0.18)
			"settle_defense":
				type_text = "结算防御"; type_col = Color(0.2, 0.5, 0.85)
			"settle_buff":
				type_text = "结算BUFF"; type_col = Color(0.85, 0.65, 0.1)
			_:
				type_text = "特殊"; type_col = Color(0.55, 0.3, 0.75)

		var tlbl: Label = _make_body_label(type_text, x + 2, cur_y, w - 4, type_h, font_sz, type_col, HORIZONTAL_ALIGNMENT_CENTER)
		parent.add_child(tlbl)
		cur_y += type_h

		var elbl: Label = _make_body_label(ln, x + 2, cur_y, w - 4, eff_h, 9, Color(0.15, 0.15, 0.18), HORIZONTAL_ALIGNMENT_CENTER)
		elbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		elbl.clip_contents = true
		parent.add_child(elbl)
		cur_y += eff_h + 5


static func _find_effect_by_name(name: String) -> Dictionary:
	for e in EffectCatalog.all_effects():
		if e.get("name", "") == name:
			return e
	return {}


static func _make_body_label(text: String, px: float, py: float, pw: float, ph: float, font_sz: int, col: Color, halign: int = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.position = Vector2(px, py)
	lbl.size = Vector2(pw, ph)
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", col)
	lbl.horizontal_alignment = halign
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lbl
