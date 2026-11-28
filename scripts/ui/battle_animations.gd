class_name BattleAnimations
extends RefCounted
## 战斗动画工具：抽牌/出牌/伤害飘字/回血飘字/护盾飘字/反制闪光/按钮特效。


static func tween_card_to_column(
	host: Control,
	card_widget: Control,
	target_global: Vector2,
) -> void:
	if card_widget == null or not is_instance_valid(card_widget):
		return
	var layer := host.get_node_or_null("%FloatTextLayer") as Control
	if layer == null:
		return
	var start := card_widget.global_position
	card_widget.reparent(layer)
	card_widget.global_position = start
	card_widget.z_index = 30
	var tw := host.create_tween()
	tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(card_widget, "global_position", target_global, 0.28)
	tw.parallel().tween_property(card_widget, "scale", Vector2(0.85, 0.85), 0.28)
	await tw.finished
	if is_instance_valid(card_widget):
		card_widget.queue_free()


static func card_draw_from_deck(
	host: Control,
	deck_global: Vector2,
	hand_callback: Callable,
) -> void:
	var layer := host.get_node_or_null("%FloatTextLayer") as Control
	if layer == null:
		hand_callback.call()
		return
	var ghost := CardVisualBuilder.build_card_back()
	ghost.global_position = deck_global
	ghost.z_index = 30
	layer.add_child(ghost)
	var tw := host.create_tween()
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(ghost, "scale", Vector2(1.3, 1.3), 0.12)
	tw.tween_property(ghost, "scale", Vector2(0.6, 0.6), 0.25)
	await tw.finished
	if is_instance_valid(ghost):
		ghost.queue_free()
	hand_callback.call()


static func counter_chain_flash(host: Control, flash_target: Control) -> void:
	if flash_target == null or not is_instance_valid(flash_target):
		return
	flash_target.modulate = Color(0.3, 0.55, 1.0)
	var tw := host.create_tween()
	tw.tween_property(flash_target, "modulate", Color(1.6, 1.0, 1.0), 0.12)
	tw.tween_property(flash_target, "modulate", Color.WHITE, 0.35)


static func spawn_damage_number(host: Control, text: String, at: Vector2, is_enemy_target: bool) -> void:
	var layer := host.get_node_or_null("%FloatTextLayer") as Control
	if layer == null:
		return
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 22)
	lbl.add_theme_color_override("font_color", Color(1, 0.25, 0.2))
	lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.5))
	lbl.position = at
	lbl.z_index = 20
	layer.add_child(lbl)
	var tw := host.create_tween()
	tw.tween_property(lbl, "position:y", at.y - 56, 0.75).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.75)
	tw.finished.connect(lbl.queue_free)
	BattleAudio.play_hit()


static func spawn_heal_number(host: Control, text: String, at: Vector2) -> void:
	var layer := host.get_node_or_null("%FloatTextLayer") as Control
	if layer == null:
		return
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", Color(0.25, 0.95, 0.35))
	lbl.add_theme_font_color_override("font_outline_color", Color(0, 0, 0, 0.5))
	lbl.position = at
	lbl.z_index = 20
	layer.add_child(lbl)
	var tw := host.create_tween()
	tw.tween_property(lbl, "position:y", at.y - 48, 0.7).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.7)
	tw.finished.connect(lbl.queue_free)
	BattleAudio.play_heal()


static func spawn_shield_number(host: Control, text: String, at: Vector2) -> void:
	var layer := host.get_node_or_null("%FloatTextLayer") as Control
	if layer == null:
		return
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", Color(0.35, 0.65, 1.0))
	lbl.add_theme_font_color_override("font_outline_color", Color(0, 0, 0, 0.5))
	lbl.position = at
	lbl.z_index = 20
	layer.add_child(lbl)
	var tw := host.create_tween()
	tw.tween_property(lbl, "position:y", at.y - 48, 0.7).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.7)
	tw.finished.connect(lbl.queue_free)
	BattleAudio.play_block()


static func buff_pop_effect(host: Control, icon: Control) -> void:
	if icon == null or not is_instance_valid(icon):
		return
	var tw := host.create_tween()
	tw.tween_property(icon, "scale", Vector2(1.5, 1.5), 0.1)
	tw.tween_property(icon, "scale", Vector2.ONE, 0.15)
	BattleAudio.play_buff()


static func fade_in_overlay(overlay: Control, duration: float = 0.3) -> void:
	if overlay == null or not is_instance_valid(overlay):
		return
	overlay.modulate = Color.TRANSPARENT
	overlay.visible = true
	var tw := overlay.create_tween()
	tw.tween_property(overlay, "modulate", Color.WHITE, duration).set_trans(Tween.TRANS_QUAD)


static func fade_out_overlay(overlay: Control, duration: float = 0.2) -> void:
	if overlay == null or not is_instance_valid(overlay):
		return
	var tw := overlay.create_tween()
	tw.tween_property(overlay, "modulate", Color.TRANSPARENT, duration)
	tw.tween_callback(func(): overlay.visible = false)


static func button_press_effect(btn: Button) -> void:
	if btn == null or not is_instance_valid(btn):
		return
	var tw := btn.create_tween()
	tw.tween_property(btn, "scale", Vector2(0.92, 0.92), 0.06)
	tw.tween_property(btn, "scale", Vector2.ONE, 0.08)
	BattleAudio.play_click()


static func flash_column(btn: Button) -> void:
	if btn == null:
		return
	var tw := btn.create_tween()
	tw.tween_property(btn, "modulate", Color(1.4, 1.3, 0.5), 0.15)
	tw.tween_property(btn, "modulate", Color.WHITE, 0.35)


static func flash_sprite(sprite: CanvasItem) -> void:
	if sprite == null:
		return
	var tw := sprite.create_tween()
	tw.tween_property(sprite, "modulate", Color(1, 0.3, 0.3), 0.08)
	tw.tween_property(sprite, "modulate", Color.WHITE, 0.25)


static func screen_shake(host: Control, intensity: float = 4.0) -> void:
	var tw := host.create_tween()
	for i in range(4):
		tw.tween_property(host, "position", Vector2(randf_range(-intensity, intensity), randf_range(-intensity, intensity)), 0.03)
	tw.tween_property(host, "position", Vector2.ZERO, 0.03)
