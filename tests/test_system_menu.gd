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

	# (2026-12-27) Đang xây (G): bấm nút Hệ thống không mở bảng.
	var base_manager: Node = root.get_node("BaseManager")
	base_manager.is_build_mode = true
	button.pressed.emit()
	await _frames(2)
	_check(not bool(menu.call("is_open")) and not paused, "Đang xây dựng thì nút Hệ thống không mở bảng")
	base_manager.is_build_mode = false

	# Từng chức năng.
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
		["Thư viện", func() -> bool: return scene.get_node("TacticsLibrary").visible],
	]
	var items: Node = menu.find_child("Items", true, false)
	_check(items != null and items.get_child_count() == cases.size() + 4, "Bảng có 12 chức năng (thêm Cửa hàng, Lưu, Tải, Cài đặt)")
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

	# (2026-12-19) Ô Cửa hàng: chưa xây thì chỉ báo, đã xây thì mở bảng Cửa hàng từ xa.
	var shop_item := items.get_child(cases.size()) as Button
	var shop_label_ok := false
	for label in shop_item.find_children("*", "Label", true, false):
		shop_label_ok = shop_label_ok or (label as Label).text == "Cửa hàng"
	_check(shop_label_ok and shop_item.get_child(0).get("kind") == &"shop", "Ô Cửa hàng có icon và tên")
	var shop_panel: CanvasLayer = base_manager.get("_shop_panel")
	button.pressed.emit()
	await _frames(2)
	shop_item.pressed.emit()
	await _frames(3)
	_check(not bool(menu.call("is_open")) and not shop_panel.visible and not paused, "Chưa xây Cửa hàng: không mở bảng, game chạy tiếp")
	var shop := (load("res://scenes/base_building.tscn") as PackedScene).instantiate()
	shop.call("configure", base_manager.get_definition(&"shop"), &"test_menu_shop", base_manager.BASE_ID, Vector2i(10, 10), false)
	scene.add_child(shop)
	await _frames(1)
	button.pressed.emit()
	await _frames(2)
	shop_item.pressed.emit()
	await _frames(3)
	_check(not bool(menu.call("is_open")) and shop_panel.visible and paused, "Đã xây Cửa hàng: chọn Cửa hàng mở bảng từ xa")
	shop_panel.call("close")
	await _frames(2)
	_check(not shop_panel.visible and not paused, "Đóng bảng Cửa hàng, game chạy tiếp")

	# (2026-12-19) Ô Lưu game, Tải game (gửi F5/F9) và Cài đặt (mở menu Esc ở bảng Cài đặt).
	var save_manager := root.get_node("SaveManager")
	var save_path := ProjectSettings.globalize_path(str(save_manager.call("get_save_path", 1)))
	DirAccess.remove_absolute(save_path)
	var labels := ["Lưu game", "Tải game", "Cài đặt"]
	var kinds := [&"save", &"load", &"settings"]
	for k in 3:
		var extra := items.get_child(cases.size() + 1 + k) as Button
		var ok := false
		for label in extra.find_children("*", "Label", true, false):
			ok = ok or (label as Label).text == labels[k]
		_check(ok and extra.get_child(0).get("kind") == kinds[k], "Ô %s có icon và tên" % labels[k])
	save_manager.set("is_busy", false)
	save_manager.set("_last_op_tick", 0)
	button.pressed.emit()
	await _frames(2)
	items.get_child(cases.size() + 1).pressed.emit()
	await _frames(4)
	_check(FileAccess.file_exists(save_path) and not bool(menu.call("is_open")) and not paused, "Chọn Lưu game: ghi slot 1, game chạy tiếp")
	save_manager.set("is_busy", false)
	save_manager.set("_last_op_tick", 0)
	var load_signal := [false]
	save_manager.connect("load_completed", func(_slot, success, _msg): load_signal[0] = success, CONNECT_ONE_SHOT)
	button.pressed.emit()
	await _frames(2)
	items.get_child(cases.size() + 2).pressed.emit()
	await _frames(6)
	_check(load_signal[0] and not bool(menu.call("is_open")), "Chọn Tải game: tải slot 1")
	var pause_menu: CanvasLayer = scene.get_node("PauseMenu")
	button.pressed.emit()
	await _frames(2)
	items.get_child(cases.size() + 3).pressed.emit()
	await _frames(3)
	_check(not bool(menu.call("is_open")) and pause_menu.visible and bool(pause_menu.call("is_settings_open")) and paused, "Chọn Cài đặt: mở bảng Cài đặt, game dừng")
	pause_menu.call("resume_game")
	await _frames(2)
	_check(not pause_menu.visible and not paused, "Đóng Cài đặt, game chạy tiếp")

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
