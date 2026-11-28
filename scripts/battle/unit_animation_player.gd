extends AnimationPlayer
## 挂在「战斗立绘容器」子节点上：相对父节点做缩放攻击、受击闪烁。
## hit_sprite_name：与父节点下用于闪烁的 ColorRect 子节点名一致（玩家默认 PlayerSprite，敌人 EnemySprite）。

@export var hit_sprite_name: String = "PlayerSprite"


func _ready() -> void:
	root_node = NodePath("..")
	call_deferred("_deferred_setup")


func _deferred_setup() -> void:
	var root := get_parent() as Control
	if root:
		root.pivot_offset = root.size * 0.5
		if not root.resized.is_connected(_on_root_resized):
			root.resized.connect(_on_root_resized.bind(root))

	var lib := AnimationLibrary.new()
	lib.add_animation("attack", _make_attack_anim())
	lib.add_animation("hit", _make_hit_anim())
	add_animation_library("", lib)


func _on_root_resized(root: Control) -> void:
	root.pivot_offset = root.size / 2.0


func _make_attack_anim() -> Animation:
	var anim := Animation.new()
	anim.length = 0.34
	var ti := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(ti, NodePath(".:scale"))
	anim.track_set_interpolation_type(ti, Animation.INTERPOLATION_CUBIC)
	anim.track_insert_key(ti, 0.0, Vector2(1.0, 1.0))
	anim.track_insert_key(ti, 0.15, Vector2(1.12, 1.08))
	anim.track_insert_key(ti, 0.34, Vector2(1.0, 1.0))
	return anim


func _make_hit_anim() -> Animation:
	var anim := Animation.new()
	anim.length = 0.42
	var ti := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(ti, NodePath("%s:modulate" % hit_sprite_name))
	anim.track_insert_key(ti, 0.0, Color(1, 1, 1, 1))
	anim.track_insert_key(ti, 0.08, Color(1.0, 0.35, 0.35, 1.0))
	anim.track_insert_key(ti, 0.22, Color(1.0, 0.85, 0.85, 1.0))
	anim.track_insert_key(ti, 0.42, Color(1, 1, 1, 1))
	return anim
