extends SceneTree

# Đổi phím trong Cài đặt (2026-12-20, docs/GIAO_DIEN.md, giả định của Claude): 8 phím (đi 4 hướng, E, R, B, J);
# bấm nút rồi nhấn phím mới, Esc hủy; trùng thì đổi chỗ; phím dành riêng bị từ chối; mũi tên luôn đi được;
# lưu [keys] trong user://settings.cfg; Phím mặc định trả lại như cũ. Giữ nguyên file cài đặt thật.

var _passed := 0
var _total := 0
var _backup: PackedByteArray = PackedByteArray()
var _had_settings := false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_had_settings = FileAccess.file_exists("user://settings.cfg")
	if _had_settings:
		_backup = FileAccess.get_file_as_bytes("user://settings.cfg")
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await _frames(3)
	var menu: CanvasLayer = scene.get_node("PauseMenu")
	var player: Node2D = scene.get_node("Player")
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
	menu.call("reset_keys")
	_check(menu.bound_key(&"skill_e") == KEY_E and menu.bound_key(&"move_up") == KEY_W and menu.bound_key(&"toggle_inventory") == KEY_B, "Mặc định: W, E, B")
	menu.call("pause_game")
	menu.call("open_settings")
	var settings: Control = menu.get("settings_panel")
	var bindings := settings.find_child("KeyBindings", true, false)
	_check(bindings != null and bindings.get_child_count() == 8, "Bảng Cài đặt có 8 nút đổi phím")
	var e_button := settings.find_child("Key_skill_e", true, false) as Button
	_check(e_button.text == "Kỹ năng 1: E", "Nút ghi tên và phím đang gán (%s)" % e_button.text)

	# Bấm nút rồi nhấn phím mới.
	e_button.pressed.emit()
	_check(menu.get("waiting_action") == &"skill_e" and e_button.text.ends_with("..."), "Bấm nút: chờ phím mới")
	_press(KEY_Z)
	await _frames(2)
	_check(menu.bound_key(&"skill_e") == KEY_Z and e_button.text == "Kỹ năng 1: Z" and menu.get("waiting_action") == &"", "Nhấn Z: Kỹ năng 1 thành Z")
	_check(menu.visible and settings.visible, "Nhấn phím lúc đổi không đóng bảng")
	var party_ui := scene.get_node("PartyUI")
	party_ui.call("_refresh_hud")
	_check(_find_label(party_ui, "Z") != null and _find_label(party_ui, "E") == null, "Ô kỹ năng trên HUD ghi Z thay cho E")
	var z_event := InputEventKey.new()
	z_event.physical_keycode = KEY_Z
	z_event.pressed = true
	var e_event := InputEventKey.new()
	e_event.physical_keycode = KEY_E
	e_event.pressed = true
	_check(z_event.is_action_pressed("skill_e") and not e_event.is_action_pressed("skill_e"), "InputMap: Z là kỹ năng 1, E không còn")

	# Esc hủy, không đóng bảng.
	e_button.pressed.emit()
	_press(KEY_ESCAPE)
	await _frames(2)
	_check(menu.bound_key(&"skill_e") == KEY_Z and settings.visible and menu.get("waiting_action") == &"", "Esc khi chờ: hủy, giữ Z, bảng còn mở")

	# Phím dành riêng bị từ chối.
	_check(not str(menu.rebind_key(&"skill_r", KEY_F)).is_empty() and menu.bound_key(&"skill_r") == KEY_R, "Phím F (tương tác) bị từ chối")
	_check(not str(menu.rebind_key(&"move_up", KEY_1)).is_empty(), "Phím 1 (đổi người) bị từ chối")

	# Trùng thì đổi chỗ.
	_check(str(menu.rebind_key(&"skill_r", KEY_Z)).is_empty() and menu.bound_key(&"skill_r") == KEY_Z and menu.bound_key(&"skill_e") == KEY_R, "Gán Z cho kỹ năng 2: hai phím đổi chỗ (kỹ năng 1 thành R)")

	# Phím đi: đổi W thành I, mũi tên lên vẫn đi được.
	menu.rebind_key(&"move_up", KEY_I)
	var up_events: Array = []
	for event in InputMap.action_get_events(&"move_up"):
		if event is InputEventKey:
			up_events.append((event as InputEventKey).physical_keycode)
	_check(KEY_I in up_events and KEY_UP in up_events and not (KEY_W in up_events), "Đi lên: I + mũi tên, bỏ W")
	menu.call("resume_game")
	await _frames(1)
	Input.action_press(&"move_up")
	_check(player.call("_get_input_direction").y < 0.0, "Hành động đi lên vẫn chạy")
	Input.action_release(&"move_up")

	# Mở Túi đồ theo phím mới.
	menu.rebind_key(&"toggle_inventory", KEY_K)
	var inventory_ui: Node = scene.get_node("InventoryUI")
	_press(KEY_B)
	await _frames(2)
	_check(not inventory_ui.visible, "Đổi Túi đồ sang K: nhấn B không mở")
	_press(KEY_K)
	await _frames(2)
	_check(inventory_ui.visible, "Nhấn K mở Túi đồ")
	inventory_ui.call("set_inventory_visible", false)
	await _frames(1)
	var system_menu: Node = scene.get_node("UI").get("system_menu")
	if system_menu:
		system_menu.call("choose", 0)
		await _frames(3)
		_check(inventory_ui.visible, "Bảng Hệ thống mở Túi đồ theo phím đã đổi")
		inventory_ui.call("set_inventory_visible", false)
		await _frames(1)
	else:
		_check(false, "Tìm thấy bảng Hệ thống")

	# Lưu và đọc lại.
	var config := ConfigFile.new()
	_check(config.load("user://settings.cfg") == OK and int(config.get_value("keys", "toggle_inventory", 0)) == KEY_K, "Ghi [keys] vào user://settings.cfg")
	menu.call("_set_action_key", &"toggle_inventory", KEY_B)
	menu.call("load_settings")
	_check(menu.bound_key(&"toggle_inventory") == KEY_K and menu.bound_key(&"move_up") == KEY_I, "Đọc lại file: giữ phím đã đổi")

	# Mặc định.
	menu.call("reset_keys")
	_check(menu.bound_key(&"skill_e") == KEY_E and menu.bound_key(&"skill_r") == KEY_R and menu.bound_key(&"move_up") == KEY_W and menu.bound_key(&"toggle_inventory") == KEY_B, "Phím mặc định: trả lại W, E, R, B")

	if _had_settings:
		var file := FileAccess.open("user://settings.cfg", FileAccess.WRITE)
		file.store_buffer(_backup)
		file.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://settings.cfg"))
	_finish()

func _find_label(node: Node, text: String) -> Label:
	for child in node.find_children("*", "Label", true, false):
		if (child as Label).text == text and (child as Label).is_visible_in_tree():
			return child
	return null

func _press(keycode: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = keycode
		event.keycode = keycode
		event.pressed = pressed
		Input.parse_input_event(event)

func _frames(count: int) -> void:
	for i in count:
		await process_frame

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: " + description)
	else:
		printerr("FAIL: " + description)

func _finish() -> void:
	print("%d/%d PASS" % [_passed, _total])
	quit(0 if _passed == _total else 1)
