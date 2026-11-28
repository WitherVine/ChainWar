class_name HandCardWidget
extends Control
## 手牌控件：悬停上浮、高亮边框、选中状态。


const HOVER_SCALE := Vector2(1.06, 1.06)
const HOVER_Y := -12.0

var card: PlayingCard
var hand_index: int = -1

var _base_y: float = 0.0
var _face: Control
var _highlight: ColorRect
var _btn: Button
var _tween: Tween


func setup(p_card: PlayingCard, index: int, on_pressed: Callable, on_hover: Callable) -> void:
	card = p_card
	hand_index = index
	custom_minimum_size = CardVisualBuilder.CARD_SIZE + Vector2(8, 12)
	mouse_filter = Control.MOUSE_FILTER_PASS

	_highlight = ColorRect.new()
	_highlight.color = Color(0.95, 0.85, 0.3, 0.0)
	_highlight.set_anchors_preset(Control.PRESET_FULL_RECT)
	_highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_highlight)

	_face = CardVisualBuilder.build_hand_card(card)
	_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	_face.offset_left = 4
	_face.offset_top = 4
	_face.offset_right = -4
	_face.offset_bottom = -4
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_face)

	_btn = Button.new()
	_btn.flat = true
	_btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_child(_btn)

	_btn.pressed.connect(on_pressed)
	_btn.mouse_entered.connect(func():
		_on_hover_enter()
		on_hover.call())
	_btn.mouse_exited.connect(_on_hover_exit)

	call_deferred("_cache_base_y")


func set_selected(selected: bool) -> void:
	if _highlight:
		_highlight.color = Color(0.95, 0.85, 0.3, 0.5) if selected else Color(0.95, 0.85, 0.3, 0.0)


func set_discard_marked(marked: bool) -> void:
	modulate = Color(1, 0.5, 0.5) if marked else Color.WHITE


func set_counter_highlight(enabled: bool) -> void:
	if _highlight:
		_highlight.color = Color(0.25, 0.55, 1.0, 0.4) if enabled else Color(0.95, 0.85, 0.3, 0.0)


func _cache_base_y() -> void:
	_base_y = position.y


func _on_hover_enter() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "scale", HOVER_SCALE, 0.1).set_trans(Tween.TRANS_QUAD)
	_tween.tween_property(self, "position:y", _base_y + HOVER_Y, 0.1)
	if _highlight:
		_highlight.color = Color(0.95, 0.85, 0.3, 0.3)


func _on_hover_exit() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "scale", Vector2.ONE, 0.08)
	_tween.tween_property(self, "position:y", _base_y, 0.08)
