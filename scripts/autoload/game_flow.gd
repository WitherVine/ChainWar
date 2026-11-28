extends Node
## 全局流程：场景切换、关卡进度（内存）、奖励牌组扩展、多卡组管理。


var last_battle_won: bool = false
## 当前已解锁的最高关卡编号（含）；初始仅关卡 1。
var max_unlocked_level: int = 1
## 即将进入或正在进行的关卡 id。
var current_level_id: int = 1
## 玩家当前激活的配卡配置（用于对战读取）
var player_deck_config_dict: Dictionary = {}
## 挑战模式标记
var is_challenge_mode: bool = false
## 多人联机模式
var is_multiplayer: bool = false
var is_multiplayer_host: bool = false
## 防止重复场景切换的标志
var _is_changing_scene: bool = false

## ──── 多卡组存储 ────
const MAX_CUSTOM_DECKS := 5
const DEFAULT_SLOT_INDEX := -1
const DECK_SAVES_PATH := "user://deck_saves.cfg"
const PROGRESS_PATH := "user://progress.cfg"

## _deck_slots[i] = {name, entries}  (i: 0..4)
var _deck_slots: Array[Dictionary] = []
## 当前选中的槽位；-1=默认卡组
var _active_slot: int = DEFAULT_SLOT_INDEX

func _ready() -> void:
	get_tree().tree_changed.connect(_on_tree_changed)
	_init_deck_slots()
	_load_all_decks()
	_load_progress()


func _on_tree_changed() -> void:
	_is_changing_scene = false


## ──── 卡组槽位初始化 ────
func _init_deck_slots() -> void:
	_deck_slots.clear()
	for i in range(MAX_CUSTOM_DECKS):
		_deck_slots.append({"name": "空槽位 %d" % (i + 1), "entries": {}})


## ──── 持久化加载全部 ────
func _load_all_decks() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(DECK_SAVES_PATH) != OK:
		return
	for i in range(MAX_CUSTOM_DECKS):
		var sec := "slot_%d" % i
		if not cfg.has_section(sec):
			continue
		var nm: String = str(cfg.get_value(sec, "name", ""))
		if nm.is_empty():
			continue
		_deck_slots[i]["name"] = nm
		var entries: Dictionary = {}
		for key in cfg.get_section_keys(sec):
			if key == "name":
				continue
			entries[key] = str(cfg.get_value(sec, key))
		_deck_slots[i]["entries"] = entries

	# Restore last active slot
	if cfg.has_section("active"):
		_active_slot = int(cfg.get_value("active", "slot", DEFAULT_SLOT_INDEX))
		if _active_slot >= 0 and _active_slot < MAX_CUSTOM_DECKS:
			if not (_deck_slots[_active_slot]["entries"] as Dictionary).is_empty():
				player_deck_config_dict["entries"] = _deck_slots[_active_slot]["entries"]
		else:
			_active_slot = DEFAULT_SLOT_INDEX
			player_deck_config_dict = {}


## ──── 持久化保存全部 ────
func _save_all_decks() -> void:
	var cfg := ConfigFile.new()
	for i in range(MAX_CUSTOM_DECKS):
		if (_deck_slots[i]["name"] as String).begins_with("空槽位"):
			continue
		var sec := "slot_%d" % i
		cfg.set_value(sec, "name", _deck_slots[i]["name"])
		for key in _deck_slots[i]["entries"]:
			cfg.set_value(sec, str(key), _deck_slots[i]["entries"][key])
	cfg.set_value("active", "slot", _active_slot)
	cfg.save(DECK_SAVES_PATH)


## ──── 卡组槽位操作 ────
func get_slot_name(slot: int) -> String:
	if slot == DEFAULT_SLOT_INDEX:
		return "默认卡组"
	if slot >= 0 and slot < MAX_CUSTOM_DECKS:
		return _deck_slots[slot].get("name", "空槽位")
	return "无效"

func get_active_slot() -> int:
	return _active_slot

func get_slot_count() -> int:
	return MAX_CUSTOM_DECKS

func is_slot_empty(slot: int) -> bool:
	if slot < 0 or slot >= MAX_CUSTOM_DECKS:
		return false
	return (_deck_slots[slot]["entries"] as Dictionary).is_empty()

func is_slot_used(slot: int) -> bool:
	if slot < 0 or slot >= MAX_CUSTOM_DECKS:
		return false
	return not (_deck_slots[slot]["entries"] as Dictionary).is_empty()

## 保存当前配卡到指定槽位
func save_to_slot(slot: int, new_name: String, config: DeckConfig) -> bool:
	if slot < 0 or slot >= MAX_CUSTOM_DECKS:
		return false
	_deck_slots[slot]["name"] = new_name
	_deck_slots[slot]["entries"] = config.to_dict().get("entries", {})
	_save_all_decks()
	return true

## 设置当前激活槽位（不改变游戏内配卡数据）
func set_active_slot(slot: int) -> void:
	_active_slot = slot
	_save_all_decks()

## 切换激活槽位并将该槽位的卡组设为当前使用配卡
func switch_to_slot(slot: int) -> void:
	_active_slot = slot
	if slot == DEFAULT_SLOT_INDEX:
		player_deck_config_dict = {}
	else:
		player_deck_config_dict = {"entries": _deck_slots[slot].get("entries", {})}
	_save_all_decks()

## 用默认卡组覆盖当前激活配卡（退出配卡界面但不保存时）
func reset_to_default() -> void:
	_active_slot = DEFAULT_SLOT_INDEX
	player_deck_config_dict = {}
	_save_all_decks()

## 删除指定槽位
func delete_slot(slot: int) -> bool:
	if slot < 0 or slot >= MAX_CUSTOM_DECKS:
		return false
	_deck_slots[slot] = {"name": "空槽位 %d" % (slot + 1), "entries": {}}
	if _active_slot == slot:
		_active_slot = DEFAULT_SLOT_INDEX
		player_deck_config_dict = {}
	_save_all_decks()
	return true

## 获取槽位的配卡配置对象（用于加载到编辑器）
func get_slot_deck_config(slot: int) -> DeckConfig:
	var cfg := DeckConfig.new()
	if slot == DEFAULT_SLOT_INDEX:
		return cfg
	if slot >= 0 and slot < MAX_CUSTOM_DECKS and is_slot_used(slot):
		cfg.from_dict({"entries": _deck_slots[slot]["entries"]})
	return cfg


## ──── 场景切换 ────
func go_main_menu() -> void:
	if _is_changing_scene:
		return
	_is_changing_scene = true
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func go_select_level() -> void:
	if _is_changing_scene:
		return
	_is_changing_scene = true
	get_tree().change_scene_to_file("res://scenes/select_level.tscn")


func go_battle() -> void:
	if _is_changing_scene:
		return
	_is_changing_scene = true
	last_battle_won = false
	get_tree().change_scene_to_file("res://scenes/battle.tscn")


func set_battle_result(won: bool) -> void:
	last_battle_won = won
	_is_changing_scene = false


func go_deck_builder() -> void:
	if _is_changing_scene:
		return
	_is_changing_scene = true
	get_tree().change_scene_to_file("res://scenes/deck_builder.tscn")


func go_multiplayer_lobby() -> void:
	if _is_changing_scene:
		return
	_is_changing_scene = true
	is_challenge_mode = false
	get_tree().change_scene_to_file("res://scenes/multiplayer_lobby.tscn")


func start_level(level_id: int) -> void:
	if _is_changing_scene:
		return
	current_level_id = level_id
	last_battle_won = false
	go_battle()


func get_player_deck_config() -> DeckConfig:
	var cfg := DeckConfig.new()
	cfg.from_dict(player_deck_config_dict)
	return cfg


func is_level_unlocked(level_id: int) -> bool:
	return level_id >= 1 and level_id <= max_unlocked_level


func unlock_after_clearing(level_id: int) -> void:
	if level_id >= max_unlocked_level:
		max_unlocked_level = min(LevelConfig.level_count(), level_id + 1)
	save_progress()


## ──── 进度持久化 ────
func save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "max_unlocked_level", max_unlocked_level)
	cfg.save(PROGRESS_PATH)


func _load_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PROGRESS_PATH) != OK:
		return
	if cfg.has_section_key("progress", "max_unlocked_level"):
		max_unlocked_level = int(cfg.get_value("progress", "max_unlocked_level", 1))
