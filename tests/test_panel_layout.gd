extends SceneTree

# (2026-12-25) Bảng J, B, Chế tạo phủ kín màn; bảng G gọn bên trái đủ 15 dòng; thông báo không bị bảng che.
var _passed := 0
var _total := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 5:
		await process_frame
	var view := root.get_visible_rect()
	var notifications := root.get_node("NotificationManager")
	var opens := {
		"QuestJournal": func(open: bool) -> void: scene.get_node("QuestJournal").set_journal_visible(open),
		"InventoryUI": func(open: bool) -> void: scene.get_node("InventoryUI").set_inventory_visible(open),
		"CraftingUI": func(open: bool) -> void: scene.get_node("CraftingUI").set_crafting_visible(open),
	}
	for panel_name in opens:
		var ui: Node = scene.get_node(panel_name)
		opens[panel_name].call(true)
		await process_frame
		await process_frame
		var rect: Rect2 = ui.get_node("PanelContainer").get_global_rect()
		_check(rect.is_equal_approx(view.grow(-4.0)), "%s phủ kín màn, chừa viền 4 điểm" % panel_name)
		var notice: Label = ui.find_child("NoticeLabel", true, false)
		notifications.show_warning("Thử " + panel_name)
		await process_frame
		_check(notice.text == "Thử " + panel_name and view.encloses(notice.get_global_rect()), "%s: thông báo hiện trong bảng" % panel_name)
		opens[panel_name].call(false)
		_check(notice.text == "", "%s: đóng bảng thì xóa dòng thông báo" % panel_name)

	var base := root.get_node("BaseManager")
	root.get_node("WorldState").set_flag(&"base_unlocked_hope_valley_base", true)
	paused = false
	base.call("_enter_build_mode")
	await process_frame
	await process_frame
	var build: Rect2 = base.get("_build_panel").get_global_rect()
	_check(base.is_build_mode and build.size.x <= view.size.x * 0.3, "Bảng G chiếm không quá 30% bề ngang")
	_check(view.encloses(build) and base.get("_building_buttons").size() == 15, "Bảng G đủ 15 dòng, không tràn màn")
	base.select_building(&"watchtower")
	await process_frame
	await process_frame
	var status: Rect2 = base.get("_build_status_panel").get_global_rect()
	_check(view.encloses(status) and not status.intersects(build), "Dải trạng thái nằm trong màn, không đè danh sách")
	_check(notifications.get("_column").global_position.x >= build.end.x, "Mở bảng G thì thông báo nằm bên phải bảng")
	base.call("_exit_build_mode")
	_check(is_equal_approx(notifications.get("_column").global_position.x, 8.0), "Đóng bảng G thì thông báo về chỗ cũ")
	print("Panel layout checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: " + description)
	else:
		printerr("FAIL: " + description)
