extends SceneTree

# Nút Hệ thống cạnh bản đồ nhỏ và bảng Hệ thống (docs/GIAO_DIEN.md):
# mỗi chức năng trong bảng mở đúng bảng như phím tắt.
var _passed := 0
var _total := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	await physics_frame
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
	root.get_node("WorldState").set_flag(&"base_unlocked_hope_valley_base", true)
	root.get_node("PartyManager").set_player_name("Shiroi")
	var hud: Node = scene.get_node("UI")
	var button: Button = hud.get("system_button")
	var menu: CanvasLayer = hud.get("system_menu")
	_check(button != null and menu != null, "Có nút và bảng Hệ thống")
	_check(scene.get_node("UI").get_node_or_null("QuickButtons") == null, "Hàng 6 nút cũ đã bỏ")
	var rect := button.get_global_rect()
	_check(rect.end.x <= 533.0 - 3.0 and rect.position.y >= 0.0 and rect.end.y <= 8.0 + 96.0 + 6.0, "Nút Hệ thống sát bên trái bản đồ nhỏ, không đè lên")
	_check(button.focus_mode == Control.FOCUS_NONE and button.text.is_empty(), "Nút Hệ thống chỉ có icon, không giữ tiêu điểm bàn phím")

	# Mở, đóng bảng.
	button.pressed.emit()
	await _frames(2)
	_check(bool(menu.call("is_open")) and paused, "Bấm nút thì mở bảng Hệ thống, game tạm dừng")
	var name_found := false
	for label in menu.find_children("*", "Label", true, false):
		if (label as Label).text == "Shiroi":
			name_found = true
	_check(name_found, "Bảng ghi tên nhân vật chính")
	var art_found := false
	for rect_node in menu.find_children("*", "TextureRect", true, false):
		if (rect_node as TextureRect).texture == load("res://assets/player/shiroi_character.png"):
			art_found = true
	_check(art_found, "Bảng có ảnh nhân vật chính")
	hud.call("press_shortcut", KEY_B)
	await _frames(3)
	_check(bool(menu.call("is_open")) and not scene.get_node("InventoryUI").visible, "Khi bảng mở, phím khác không mở bảng chồng lên")
	hud.call("press_shortcut", KEY_ESCAPE)
	await _frames(3)
	_check(not bool(menu.call("is_open")) and not paused and not scene.get_node("PauseMenu").visible, "Esc đóng bảng, không mở menu tạm dừng")
	button.pressed.emit()
	await _frames(2)
	(menu.find_child("CloseButton", true, false) as Button).pressed.emit()
	await _frames(2)
	_check(not bool(menu.call("is_open")) and not paused, "Nút X đóng bảng")

	# Từng chức năng.
	var base_manager: Node = root.get_node("BaseManager")
	var minimap: Node = scene.get_node("Minimap")
	var party_ui: Node = scene.get_node("PartyUI")
	var cases := [
		["Túi đồ", func() -> bool: return scene.get_node("InventoryUI").visible],
		["Nhiệm vụ", func() -> bool: return scene.get_node("QuestJournal").visible],
		["Xây dựng", func() -> bool: return bool(base_manager.get("is_build_mode"))],
		["Triệu hồi", func() -> bool: return scene.get_node("GachaUI").visible],
		["Tổ đội", func() -> bool: return bool(party_ui.call("is_open"))],
		["Bản đồ", func() -> bool: return bool(minimap.call("is_world_map_open"))],
		["Nhân vật", func() -> bool: return bool(scene.get_node("CharacterUI").call("is_open"))],
	]
	var items: Node = menu.find_child("Items", true, false)
	_check(items != null and items.get_child_count() == cases.size(), "Bảng có 7 chức năng")
	for i in cases.size():
		var is_open: Callable = cases[i][1]
		var item := items.get_child(i) as Button
		var label_ok := false
		for label in item.find_children("*", "Label", true, false):
			label_ok = label_ok or (label as Label).text == cases[i][0]
		_check(label_ok and item.get_child(0).get("kind") != null, "Ô %s có icon và tên" % cases[i][0])
		button.pressed.emit()
		await _frames(2)
		item.pressed.emit()
		await _frames(3)
		_check(not bool(menu.call("is_open")) and is_open.call(), "Chọn %s: bảng Hệ thống đóng, mở đúng bảng" % cases[i][0])
		hud.call("press_shortcut", KEY_ESCAPE)
		await _frames(3)
		if is_open.call():
			hud.call("press_shortcut", KEY_G if cases[i][0] == "Xây dựng" else KEY_ESCAPE)
			await _frames(3)
		_check(not is_open.call() and not paused, "Đóng lại được, game chạy tiếp (%s)" % cases[i][0])

	print("System menu checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)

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
