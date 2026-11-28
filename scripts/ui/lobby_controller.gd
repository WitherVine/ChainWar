class_name LobbyController
extends Control

@onready var _status_label: Label = %StatusLabel
@onready var _host_btn: Button = %HostButton
@onready var _join_btn: Button = %JoinButton
@onready var _back_btn: Button = %BackButton
@onready var _connect_btn: Button = %ConnectButton
@onready var _start_btn: Button = %StartButton
@onready var _ip_input: LineEdit = %IpInput
@onready var _port_input: LineEdit = %PortInput
@onready var _host_section: Control = %HostSection
@onready var _join_section: Control = %JoinSection
@onready var _menu_section: Control = %MenuSection
@onready var _host_ip_label: Label = %HostIpLabel

var _is_host: bool = false
var _is_connecting: bool = false


func _ready() -> void:
	_host_btn.pressed.connect(_on_host)
	_join_btn.pressed.connect(_on_join)
	_back_btn.pressed.connect(_on_back)
	_connect_btn.pressed.connect(_on_connect)
	_start_btn.pressed.connect(_on_start)
	_style_ui()
	_show_menu()


func _style_ui() -> void:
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

	for btn in [_host_btn, _join_btn, _back_btn, _start_btn, _connect_btn]:
		btn.add_theme_stylebox_override("normal", btn_style)
		btn.add_theme_stylebox_override("hover", hover)
		btn.add_theme_color_override("font_color", Color(0.88, 0.86, 0.82))
		btn.add_theme_color_override("font_hover_color", Color.WHITE)
		btn.add_theme_font_size_override("font_size", 20)

	_style_line_edit(_ip_input)
	_style_line_edit(_port_input)


func _style_line_edit(le: LineEdit) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.15, 0.16, 0.22)
	s.border_width_left = 2
	s.border_width_right = 2
	s.border_width_top = 2
	s.border_width_bottom = 2
	s.border_color = Color(0.55, 0.18, 0.22)
	s.corner_radius_top_left = 4
	s.corner_radius_top_right = 4
	s.corner_radius_bottom_left = 4
	s.corner_radius_bottom_right = 4
	le.add_theme_stylebox_override("normal", s)
	le.add_theme_color_override("font_color", Color(0.9, 0.88, 0.82))
	le.add_theme_font_size_override("font_size", 18)


func _get_local_ip() -> String:
	var addresses := IP.get_local_addresses()
	var filtered: Array[String] = []
	for addr in addresses:
		if addr == "127.0.0.1" or addr.begins_with("169.254.") or addr.begins_with("0."):
			continue
		if "." not in addr:
			continue
		filtered.append(addr)
	if filtered.is_empty():
		return "127.0.0.1"
	if filtered.size() == 1:
		return filtered[0]
	return "\n".join(filtered)


func _show_menu() -> void:
	_menu_section.visible = true
	_host_section.visible = false
	_join_section.visible = false
	_start_btn.visible = false
	_status_label.text = "选择创建房间或加入房间"


func _on_host() -> void:
	_menu_section.visible = false
	_host_section.visible = true
	_join_section.visible = false
	_start_btn.visible = false
	_is_host = true
	var port := int(_port_input.text) if _port_input.text.is_valid_int() else 4242
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, 2)
	if err != OK:
		_status_label.text = "创建房间失败，端口 %d 可能被占用" % port
		return
	multiplayer.multiplayer_peer = peer
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	var ip_list := _get_local_ip()
	var ip_text: String
	if "\n" in ip_list:
		ip_text = "你的 IP（多网卡，选其一）：\n" + ip_list + "\n端口：%d" % port
	else:
		ip_text = "你的 IP：%s  端口：%d" % [ip_list, port]
	_host_ip_label.text = ip_text
	_status_label.text = "等待对手加入... 请将上方 IP 告诉对方"
	_host_btn.disabled = true


func _on_join() -> void:
	_menu_section.visible = false
	_host_section.visible = false
	_join_section.visible = true
	_start_btn.visible = false
	_status_label.text = "请输入对方的 IP 地址和端口号"


func _on_connect() -> void:
	if _is_connecting:
		return
	var ip := _ip_input.text.strip_edges()
	if ip.is_empty():
		_status_label.text = "请输入对方 IP 地址"
		return
	var port := int(_port_input.text) if _port_input.text.is_valid_int() else 4242
	_is_connecting = true
	_status_label.text = "正在连接 %s:%d..." % [ip, port]
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(ip, port)
	if err != OK:
		_status_label.text = "连接失败，请检查地址和端口"
		_is_connecting = false
		return
	multiplayer.multiplayer_peer = peer
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.connected_to_server.connect(_on_connected_to_server)


func _on_peer_connected(id: int) -> void:
	_status_label.text = "对手已加入！"
	_start_btn.visible = true


func _on_peer_disconnected(id: int) -> void:
	_status_label.text = "对手断开连接"
	_start_btn.visible = false


func _on_connected_to_server() -> void:
	_is_connecting = false
	_status_label.text = "已连接到房间，等待房主开始..."


func _on_connection_failed() -> void:
	_is_connecting = false
	_status_label.text = "连接失败，请检查地址和端口"


func _on_start() -> void:
	rpc("_mp_start_battle")
	_do_start_battle()


func _do_start_battle() -> void:
	var gf := get_tree().root.get_node_or_null("GameFlow")
	if gf:
		gf.set("is_multiplayer", true)
		gf.set("is_multiplayer_host", _is_host)
		gf.call("go_battle")


@rpc("any_peer", "call_remote", "reliable")
func _mp_start_battle() -> void:
	_do_start_battle()


func _on_back() -> void:
	multiplayer.multiplayer_peer = null
	var gf := get_tree().root.get_node_or_null("GameFlow")
	if gf:
		gf.call("go_main_menu")