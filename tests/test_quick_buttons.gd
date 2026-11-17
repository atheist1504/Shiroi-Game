extends SceneTree

# Hàng nút có icon bên trái bản đồ nhỏ (docs/GIAO_DIEN.md): mỗi nút mở đúng bảng như phím tắt.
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
	var hud: Node = scene.get_node("UI")
	var column: HBoxContainer = hud.get("quick_buttons")
	_check(column != null and column.get_child_count() == 6, "Có 6 nút")
	var minimap_left: float = 533.0 - 3.0
	var rect := column.get_global_rect()
	_check(rect.end.x <= minimap_left and rect.position.y >= 0.0 and rect.end.y <= 8.0 + 96.0 + 6.0 and rect.size.x > rect.size.y * 4.0, "Hàng nút nằm ngang sát bên trái bản đồ nhỏ, không đè lên")

	var base_manager: Node = root.get_node("BaseManager")
	var minimap: Node = scene.get_node("Minimap")
	var party_ui: Node = scene.get_node("PartyUI")
	var cases := [
		["QuickB", "Túi đồ", func() -> bool: return scene.get_node("InventoryUI").visible],
		["QuickJ", "Nhiệm vụ", func() -> bool: return scene.get_node("QuestJournal").visible],
		["QuickG", "Xây dựng", func() -> bool: return bool(base_manager.get("is_build_mode"))],
		["QuickH", "Triệu hồi", func() -> bool: return scene.get_node("GachaUI").visible],
		["QuickP", "Tổ đội", func() -> bool: return bool(party_ui.call("is_open"))],
		["QuickM", "Bản đồ", func() -> bool: return bool(minimap.call("is_world_map_open"))],
	]
	for entry in cases:
		var button := column.get_node(entry[0]) as Button
		var is_open: Callable = entry[2]
		_check(button != null and button.focus_mode == Control.FOCUS_NONE and button.get_child(0).get("kind") != null and button.text.is_empty(), "Nút %s có icon, không chữ, không giữ tiêu điểm bàn phím" % entry[1])
		button.pressed.emit()
		await _frames(3)
		_check(is_open.call(), "Bấm nút %s mở đúng bảng" % entry[1])
		hud.call("press_shortcut", KEY_ESCAPE)
		await _frames(3)
		if is_open.call():
			hud.call("press_shortcut", KEY_G if entry[0] == "QuickG" else KEY_ESCAPE)
			await _frames(3)
		_check(not is_open.call() and not paused, "Đóng lại được, game chạy tiếp (%s)" % entry[1])

	print("Quick button checks: %d/%d passed" % [_passed, _total])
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
