extends SceneTree

# (2026-12-21) Thư viện chiến thuật (scripts/tactics_library.gd): phím H mở, T là Triệu hồi; mục chưa gặp
# hiện "???", gặp rồi thì ghi vào cờ WorldState và hiện nội dung.
var _passed := 0
var _total := 0

func _initialize() -> void:
	call_deferred("_run")

func _press(key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = true
	root.push_input(event)

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 3:
		await process_frame
	var title := scene.get_node_or_null("TitleMenu")
	if title and title.visible:
		title.call("_close", &"new")
	paused = false
	scene.get_node("FirstNight").call("skip_night")
	for i in 5:
		await process_frame
	var narrative := scene.get_node("NarrativeUI")
	if narrative.visible:
		narrative.call("finish")
	await process_frame
	var library: Node = scene.get_node("TacticsLibrary")
	var gacha_ui: Node = scene.get_node("GachaUI")
	var world := root.get_node("WorldState")

	# Phím: H mở Thư viện, T mở Triệu hồi.
	_check(InputMap.has_action("open_library") and InputMap.has_action("open_gacha"), "Có hành động open_library và open_gacha")
	_press(KEY_H)
	await process_frame
	await process_frame
	_check(library.visible and paused and not gacha_ui.visible, "H mở Thư viện chiến thuật, game tạm dừng")
	_press(KEY_ESCAPE)
	await process_frame
	await process_frame
	_check(not library.visible and not paused and not scene.get_node("PauseMenu").visible, "Esc đóng Thư viện, không bật menu Tạm dừng")
	_press(KEY_T)
	await process_frame
	await process_frame
	_check(gacha_ui.visible and not library.visible, "T mở bảng Triệu hồi")
	gacha_ui.set_gacha_visible(false)
	await process_frame

	# Ghi nhận: đứng ở đâu thì biết nền đó; quái lại gần thì biết quái.
	var player: Node2D = scene.get_node("Player")
	library.call("_scan")
	var known_grounds: Array = world.get_flag(library.GROUNDS_FLAG, [])
	_check(known_grounds.size() >= 1, "Đứng trên một loại nền thì ghi nhận nền đó")
	_check(not library.is_monster_known(&"hog_lord"), "Chưa gặp Nhím Đá Chúa")
	var slimes := get_nodes_in_group("enemies")
	var near_id := StringName()
	for enemy in slimes:
		if (enemy as Node2D).visible:
			player.global_position = (enemy as Node2D).global_position + Vector2(40, 0)
			near_id = StringName(str(enemy.get("enemy_id")))
			break
	library.call("_scan")
	_check(near_id != StringName() and library.is_monster_known(near_id), "Lại gần quái (%s) thì ghi nhận" % near_id)

	# Tab Quái vật: quái đã gặp hiện tên và đòn, chưa gặp hiện ???.
	library.set_open(true)
	library.show_tab(&"monsters")
	await process_frame
	var texts: Array[String] = []
	for label in library.find_children("*", "Label", true, false):
		texts.append((label as Label).text)
	_check(texts.has("???") and texts.has("Chưa gặp."), "Quái chưa gặp hiện ???")
	_check(library.get_entry_count() == library.MONSTERS.size(), "Tab Quái vật có đủ mục")

	# Tab Câu đố: câu đã thấy hiện tên, tình trạng và hướng dẫn.
	world.set_flag(&"puzzles_seen", ["rock_plate"])
	library.show_tab(&"puzzles")
	await process_frame
	var found_guide := false
	for label in library.find_children("*", "Label", true, false):
		found_guide = found_guide or (label as Label).text.contains("Đi vào tảng đá")
	_check(found_guide and library.get_entry_count() == get_nodes_in_group("map_puzzles").size(), "Câu đố đã thấy có hướng dẫn, đủ số câu đố")

	# Tab Vật phẩm: vật phẩm đã cầm thì hiện; vật phẩm nhiệm vụ có nhãn.
	root.get_node("InventoryManager").add_item(&"herb", 1)
	library.call("_scan")
	_check(library.is_item_known(&"herb"), "Cầm Thảo dược thì ghi nhận")
	library.show_tab(&"characters")
	await process_frame
	var has_skill := false
	for label in library.find_children("*", "Label", true, false):
		has_skill = has_skill or (label as Label).text.contains("Phong Nhận")
	_check(has_skill, "Tab Nhân vật có nhân vật chính và kỹ năng E/R")
	for tab in library.TABS:
		library.show_tab(tab[1])
	await process_frame
	library.show_tab(&"weapons")
	_check(library.get_entry_count() == 5, "Mở được mọi tab, tab Vũ khí có 5 kiểu")
	library.show_tab(&"buildings")
	await process_frame
	var has_tower := false
	for label in library.find_children("*", "Label", true, false):
		var text := (label as Label).text
		has_tower = has_tower or (text.contains("Sát thương 12 / 16 / 20") and text.contains("Lên cấp 2: 100 vàng, 6 Ván gỗ, 3 Đá chế biến"))
	_check(library.get_entry_count() == root.get_node("BaseManager").BUILDING_DEFINITIONS.size() and has_tower, "Tab Công trình đủ mọi loại, có chỉ số và giá từng cấp")
	library.set_open(false)
	_finish()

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
