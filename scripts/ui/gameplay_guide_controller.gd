class_name GameplayGuideController
extends Control

signal closed

const GUIDE_TEXT: String = """[center][font_size=28]链战 — 游戏玩法介绍[/font_size][/center]

[font_size=20]游戏目标[/font_size]
通过出牌接龙触发卡牌效果，将敌方血量先降低至 0 即可获胜。

[font_size=20]核心玩法[/font_size]
1. 采用扑克接龙机制，任意点数均可作为一列开头，后续只需点数严格递增即可接龙。
2. 每列接龙完成后，会结算该列所有卡牌的结算效果（伤害、护盾、BUFF/DEBUFF）。
3. 双方轮流进行回合，依次执行：准备 → 摸牌 → 出牌 → 弃牌 → 结束阶段。

[font_size=20]卡牌与效果[/font_size]
1. 卡牌点数 = 所需能量，花色对应接龙列（♠♡♢♣）。
2. 每张卡牌可配置即时效果（打出时立刻生效）与结算效果（接龙完成时生效）。
3. 即时效果分为普通及时（打出后进入反制窗口）和反制及时（用于连锁对方）。
4. 反制牌可在对方打出即时牌时使用，形成连锁并优先结算。
5. BUFF（增益）与 DEBUFF（减益）均可叠加层数，回合结束自动减1层。

[font_size=20]效果类型[/font_size]
● 即时 — 打出时立刻生效（伤害/护盾/回复/溢流等）
● 反制 — 作为反制牌连锁对方，优先结算
● 结算伤害 — 接龙完成时对敌方造成多次伤害
● 结算防御 — 接龙完成时获得多层护盾
● 结算BUFF — 接龙完成时施加增益或减益

[font_size=20]配卡系统[/font_size]
1. 战前配卡：为每张牌选择效果，效果按强度分为 1~5 费。
2. 卡牌点数决定费用上限，每张牌最多携带 2 个效果。
3. 同类型效果不可重复、同类 BUFF 上限1个、强力效果全局唯一。
4. 系统提供 1 套默认卡组（只读），玩家可自定义保存 5 套卡组。

[font_size=20]对战流程[/font_size]
1. 开局比点数大小决定先手。
2. 每回合抽 2 张牌，手牌上限 10 张。
3. 出牌接龙，完成列后结算该列效果。
4. 牌库耗尽自动洗入弃牌堆。
5. 通过效果、伤害、护盾、BUFF/DEBUFF 逐步削减敌方血量取得胜利。
"""


static func create() -> GameplayGuideController:
	var root: GameplayGuideController = GameplayGuideController.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.06, 0.07, 0.11, 0.96)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(bg)

	var margin: float = 48.0
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.set_offset(SIDE_LEFT, margin)
	scroll.set_offset(SIDE_TOP, margin)
	scroll.set_offset(SIDE_RIGHT, -margin)
	scroll.set_offset(SIDE_BOTTOM, -margin - 60.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.custom_minimum_size.x = 620.0
	vbox.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_theme_constant_override("separation", 14)
	scroll.add_child(vbox)

	var sections: Array[Dictionary] = _parse_sections()
	for sec in sections:
		if sec.has("title"):
			var title_lbl: Label = _make_label(str(sec["title"]), 22, Color(0.92, 0.78, 0.32))
			vbox.add_child(title_lbl)
		var body_str: String = str(sec.get("body", ""))
		if not body_str.is_empty():
			for line in body_str.split("\n", false):
				var stripped: String = line.strip_edges()
				if stripped.is_empty():
					var spacer: Control = Control.new()
					spacer.custom_minimum_size.y = 8.0
					vbox.add_child(spacer)
					continue
				var body_lbl: Label = _make_label(stripped, 16, Color(0.8, 0.8, 0.77))
				vbox.add_child(body_lbl)

	var footer: Control = Control.new()
	footer.custom_minimum_size.y = 24.0
	vbox.add_child(footer)

	var btn_panel: Panel = Panel.new()
	btn_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	btn_panel.set_offset(SIDE_TOP, -60.0)
	btn_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.09, 0.13)))
	root.add_child(btn_panel)

	var back_btn: Button = Button.new()
	back_btn.text = "返回"
	back_btn.custom_minimum_size = Vector2(200, 48)
	back_btn.set_anchors_preset(Control.PRESET_CENTER)
	back_btn.add_theme_font_size_override("font_size", 18)
	_style_button(back_btn)
	back_btn.pressed.connect(func():
		BattleAnimations.button_press_effect(back_btn)
		root.emit_signal("closed")
	)
	btn_panel.add_child(back_btn)

	return root


static func _parse_sections() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var current_title: String = ""
	var current_body: String = ""
	for raw_line in GUIDE_TEXT.split("\n", false):
		var line: String = raw_line.strip_edges()
		if line.begins_with("[font_size=20]"):
			if not current_title.is_empty() or not current_body.is_empty():
				out.append({"title": current_title, "body": current_body})
				current_body = ""
			current_title = line.replace("[font_size=20]", "").replace("[/font_size]", "")
		elif line.begins_with("[center]"):
			if not current_title.is_empty() or not current_body.is_empty():
				out.append({"title": current_title, "body": current_body})
				current_body = ""
			current_title = line.replace("[center]", "").replace("[/center]", "").replace("[font_size=28]", "").replace("[/font_size]", "")
		elif not line.is_empty():
			if not current_body.is_empty():
				current_body += "\n"
			current_body += line
	if not current_title.is_empty() or not current_body.is_empty():
		out.append({"title": current_title, "body": current_body})
	return out


static func _make_label(text: String, font_size: int, col: Color) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", col)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return lbl


static func _style_button(btn: Button) -> void:
	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = Color(0.18, 0.22, 0.30)
	normal.border_width_left = 2
	normal.border_width_right = 2
	normal.border_width_top = 2
	normal.border_width_bottom = 2
	normal.border_color = Color(0.5, 0.5, 0.55)
	normal.corner_radius_top_left = 8
	normal.corner_radius_top_right = 8
	normal.corner_radius_bottom_left = 8
	normal.corner_radius_bottom_right = 8

	var hover: StyleBoxFlat = StyleBoxFlat.new()
	hover.bg_color = Color(0.25, 0.30, 0.40)
	hover.border_width_left = 2
	hover.border_width_right = 2
	hover.border_width_top = 2
	hover.border_width_bottom = 2
	hover.border_color = Color(0.65, 0.65, 0.70)
	hover.corner_radius_top_left = 8
	hover.corner_radius_top_right = 8
	hover.corner_radius_bottom_left = 8
	hover.corner_radius_bottom_right = 8

	var pressed: StyleBoxFlat = StyleBoxFlat.new()
	pressed.bg_color = Color(0.12, 0.15, 0.22)
	pressed.border_width_left = 2
	pressed.border_width_right = 2
	pressed.border_width_top = 2
	pressed.border_width_bottom = 2
	pressed.border_color = Color(0.4, 0.4, 0.45)
	pressed.corner_radius_top_left = 8
	pressed.corner_radius_top_right = 8
	pressed.corner_radius_bottom_left = 8
	pressed.corner_radius_bottom_right = 8

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_color_override("font_color", Color(0.9, 0.9, 0.88))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 0.95))
	btn.add_theme_color_override("font_pressed_color", Color(0.7, 0.7, 0.68))


static func _make_panel_style(col: Color) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = col
	return s
