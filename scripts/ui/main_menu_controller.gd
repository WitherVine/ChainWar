extends Control
## 主菜单：选关或退出。红黑扑克+科技战斗风。


@onready var _select_level: Button = %SelectLevelButton
@onready var _deck_builder: Button = %DeckBuilderButton
@onready var _gameplay_guide: Button = %GameplayGuideButton
@onready var _challenge: Button = %ChallengeButton
@onready var _multiplayer: Button = %MultiplayerButton
@onready var _quit: Button = %QuitButton


func _ready() -> void:
	_select_level.pressed.connect(_on_select_level)
	_deck_builder.pressed.connect(_on_deck_builder)
	_gameplay_guide.pressed.connect(_on_gameplay_guide)
	_challenge.pressed.connect(_on_challenge)
	_multiplayer.pressed.connect(_on_multiplayer)
	_quit.pressed.connect(_on_quit)
	_select_level.pressed.connect(func(): BattleAnimations.button_press_effect(_select_level))
	_deck_builder.pressed.connect(func(): BattleAnimations.button_press_effect(_deck_builder))
	_gameplay_guide.pressed.connect(func(): BattleAnimations.button_press_effect(_gameplay_guide))
	_challenge.pressed.connect(func(): BattleAnimations.button_press_effect(_challenge))
	_multiplayer.pressed.connect(func(): BattleAnimations.button_press_effect(_multiplayer))
	_quit.pressed.connect(func(): BattleAnimations.button_press_effect(_quit))
	_style_buttons()
	BattleAudio.play_music("music_menu")


func _style_buttons() -> void:
	var btn_style := StyleBoxFlat.new()
	btn_style.bg_color = Color(0.12, 0.13, 0.18)
	btn_style.border_width_left = 3
	btn_style.border_width_right = 3
	btn_style.border_width_top = 3
	btn_style.border_width_bottom = 3
	btn_style.border_color = Color(0.75, 0.18, 0.22)
	btn_style.corner_radius_top_left = 8
	btn_style.corner_radius_top_right = 8
	btn_style.corner_radius_bottom_left = 8
	btn_style.corner_radius_bottom_right = 8

	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(0.65, 0.15, 0.2)
	hover.border_width_left = 3
	hover.border_width_right = 3
	hover.border_width_top = 3
	hover.border_width_bottom = 3
	hover.border_color = Color(1.0, 0.25, 0.3)
	hover.corner_radius_top_left = 8
	hover.corner_radius_top_right = 8
	hover.corner_radius_bottom_left = 8
	hover.corner_radius_bottom_right = 8

	var pressed := StyleBoxFlat.new()
	pressed.bg_color = Color(0.45, 0.1, 0.14)
	pressed.border_color = Color(0.85, 0.22, 0.25)
	pressed.border_width_left = 3
	pressed.border_width_right = 3
	pressed.border_width_top = 3
	pressed.border_width_bottom = 3
	pressed.corner_radius_top_left = 8
	pressed.corner_radius_top_right = 8
	pressed.corner_radius_bottom_left = 8
	pressed.corner_radius_bottom_right = 8

	_apply_button_theme(_select_level, btn_style, hover, pressed)
	_apply_button_theme(_deck_builder, btn_style, hover, pressed)
	_apply_button_theme(_gameplay_guide, btn_style, hover, pressed)
	_apply_button_theme(_challenge, btn_style, hover, pressed)
	_apply_button_theme(_multiplayer, btn_style, hover, pressed)
	_apply_button_theme(_quit, btn_style, hover, pressed)


func _apply_button_theme(btn: Button, normal: StyleBoxFlat, hover: StyleBoxFlat, pressed: StyleBoxFlat) -> void:
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_color_override("font_color", Color(0.88, 0.86, 0.82))
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color(0.95, 0.9, 0.85))
	btn.add_theme_font_size_override("font_size", 20)


func _on_select_level() -> void:
	var gf := get_tree().root.get_node_or_null("GameFlow")
	if gf:
		gf.call("go_select_level")


func _on_deck_builder() -> void:
	var gf := get_tree().root.get_node_or_null("GameFlow")
	if gf:
		gf.call("go_deck_builder")


func _on_gameplay_guide() -> void:
	var guide: GameplayGuideController = GameplayGuideController.create()
	add_child(guide)
	guide.closed.connect(func(): guide.queue_free())


func _on_challenge() -> void:
	var gf := get_tree().root.get_node_or_null("GameFlow")
	if gf:
		gf.set("is_challenge_mode", true)
		gf.call("go_battle")


func _on_multiplayer() -> void:
	var gf := get_tree().root.get_node_or_null("GameFlow")
	if gf:
		gf.call("go_multiplayer_lobby")


func _on_quit() -> void:
	get_tree().quit()
