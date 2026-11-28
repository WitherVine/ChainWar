extends Control
## 选关：读取 GameFlow 解锁进度，进入对战或返回主菜单。


@onready var _list: VBoxContainer = %LevelList
@onready var _back: Button = %BackButton


func _ready() -> void:
	_back.pressed.connect(func():
		BattleAnimations.button_press_effect(_back)
		_on_back()
	)
	_style_back_button()
	_build_level_buttons()


func _style_back_button() -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.12, 0.13, 0.18)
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

	_back.add_theme_stylebox_override("normal", normal)
	_back.add_theme_stylebox_override("hover", hover)
	_back.add_theme_color_override("font_color", Color(0.88, 0.86, 0.82))
	_back.add_theme_color_override("font_hover_color", Color.WHITE)
	_back.add_theme_font_size_override("font_size", 14)


func _gf() -> Node:
	return get_tree().root.get_node_or_null("GameFlow")


func _build_level_buttons() -> void:
	for c in _list.get_children():
		c.queue_free()
	var gf := _gf()
	var n := LevelConfig.level_count()

	var unlocked_style := StyleBoxFlat.new()
	unlocked_style.bg_color = Color(0.12, 0.13, 0.18)
	unlocked_style.border_width_left = 2
	unlocked_style.border_width_right = 2
	unlocked_style.border_width_top = 2
	unlocked_style.border_width_bottom = 2
	unlocked_style.border_color = Color(0.75, 0.18, 0.22)
	unlocked_style.corner_radius_top_left = 8
	unlocked_style.corner_radius_top_right = 8
	unlocked_style.corner_radius_bottom_left = 8
	unlocked_style.corner_radius_bottom_right = 8

	var hover_style := StyleBoxFlat.new()
	hover_style.bg_color = Color(0.65, 0.15, 0.2)
	hover_style.border_color = Color(1.0, 0.25, 0.3)
	hover_style.border_width_left = 2
	hover_style.border_width_right = 2
	hover_style.border_width_top = 2
	hover_style.border_width_bottom = 2
	hover_style.corner_radius_top_left = 8
	hover_style.corner_radius_top_right = 8
	hover_style.corner_radius_bottom_left = 8
	hover_style.corner_radius_bottom_right = 8

	var locked_style := StyleBoxFlat.new()
	locked_style.bg_color = Color(0.08, 0.09, 0.12)
	locked_style.border_width_left = 2
	locked_style.border_width_right = 2
	locked_style.border_width_top = 2
	locked_style.border_width_bottom = 2
	locked_style.border_color = Color(0.25, 0.08, 0.1)
	locked_style.corner_radius_top_left = 8
	locked_style.corner_radius_top_right = 8
	locked_style.corner_radius_bottom_left = 8
	locked_style.corner_radius_bottom_right = 8

	for i in range(1, n + 1):
		var cfg := LevelConfig.get_level(i)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(400, 62)
		btn.text = "%s\n%s" % [str(cfg.get("title", "")), str(cfg.get("hint", ""))]
		btn.add_theme_font_size_override("font_size", 14)
		var unlocked := true
		if gf != null and gf.has_method("is_level_unlocked"):
			unlocked = bool(gf.call("is_level_unlocked", i))
		btn.disabled = not unlocked
		if unlocked:
			btn.add_theme_stylebox_override("normal", unlocked_style)
			btn.add_theme_stylebox_override("hover", hover_style)
			btn.add_theme_color_override("font_color", Color(0.88, 0.86, 0.82))
			btn.add_theme_color_override("font_hover_color", Color.WHITE)
		else:
			btn.add_theme_stylebox_override("normal", locked_style)
			btn.add_theme_color_override("font_color", Color(0.35, 0.35, 0.38))
			btn.tooltip_text = "通关前一关后解锁"
		var lid := i
		btn.pressed.connect(func():
			BattleAnimations.button_press_effect(btn)
			_on_level(lid)
		)
		_list.add_child(btn)


func _on_level(level_id: int) -> void:
	var gf := _gf()
	if gf != null and gf.has_method("start_level"):
		gf.call("start_level", level_id)


func _on_back() -> void:
	var gf := _gf()
	if gf != null and gf.has_method("go_main_menu"):
		gf.call("go_main_menu")
