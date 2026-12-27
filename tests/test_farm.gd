extends SceneTree

# Ruộng thảo dược (2026-12-20, docs/CAN_CU.md): xây trong Trại; F gieo 1 Thảo dược, sau 180 giây giờ game
# F thu 4 Thảo dược; cờ farm_planted_at; lưu/tải giữ tiến độ; túi đầy thì không thu.

var _passed := 0
var _total := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	await process_frame
	await physics_frame
	var base_manager := root.get_node("BaseManager")
	var inventory := root.get_node("InventoryManager")
	var world_state := root.get_node("WorldState")
	var clock := root.get_node("WorldClock")
	var player: Node2D = scene.get_node("Player")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	scene.get_node("BaseRaid").process_mode = Node.PROCESS_MODE_DISABLED
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
		node.global_position = Vector2(100, 100)
	player.global_position = base_manager.CAMP_CENTER + Vector2(0, -200)

	var definition = base_manager.get_definition(&"farm")
	_check(definition != null and definition.display_name == "Ruộng" and definition.footprint_cells == Vector2i(3, 3), "Có công trình Ruộng 3x3")
	_check(base_manager.get("_building_buttons").has(&"farm"), "Ruộng có trong danh sách xây")

	base_manager.unlock_base_for_debug()
	for item_id in [&"wood", &"wooden_plank", &"herb"]:
		_set_count(inventory, item_id, 0)
	inventory.add_item(&"wood", 4)
	inventory.add_item(&"wooden_plank", 2)
	base_manager.set("is_build_mode", true)
	var camp_area := Rect2(base_manager.CAMP_CENTER - Vector2(150, 150), Vector2(300, 300))
	_check(base_manager.place_building(&"farm", _find_free_grid_in(base_manager, &"farm", camp_area)) and inventory.get_item_count(&"wood") == 0 and inventory.get_item_count(&"wooden_plank") == 0, "Xây Ruộng tốn 4 Gỗ + 2 Ván gỗ")
	base_manager.set("is_build_mode", false)
	await physics_frame
	# (2026-12-27) Ruộng và Dược viên chỉ đặt trong Trại; vào chế độ xây thì ngưng thời gian.
	base_manager.unlock_base_for_debug()
	var outside := 0
	for x in range(-20, 200, 9):
		for y in range(4, 84, 7):
			for type_id: StringName in [&"farm", &"herb_garden"]:
				if base_manager.can_place_at(type_id, Vector2i(x, y)) and not base_manager.is_in_camp(Vector2(x, y) * 16.0):
					outside += 1
	_check(outside == 0, "Ruộng, Dược viên không đặt được ngoài Trại")
	base_manager._exit_build_mode()
	paused = false
	var walker: CharacterBody2D = get_first_node_in_group("player")
	var old_mode := walker.process_mode
	walker.process_mode = Node.PROCESS_MODE_INHERIT
	base_manager._enter_build_mode()
	var clock_node := root.get_node("WorldClock")
	var clock_before := float(clock_node.get_time())
	var walk_from := walker.global_position
	Input.action_press("move_right")
	for i in 30: await physics_frame
	Input.action_release("move_right")
	_check(paused and is_equal_approx(float(clock_node.get_time()), clock_before), "Vào chế độ xây: thời gian ngưng")
	_check(walker.global_position.distance_to(walk_from) > 10.0, "Đang xây vẫn đi được")
	base_manager._exit_build_mode()
	_check(not paused and walker.process_mode == Node.PROCESS_MODE_INHERIT, "Thoát xây: thời gian chạy lại")
	walker.global_position = walk_from
	walker.process_mode = old_mode

	var farm: BaseBuilding = null
	for node in get_nodes_in_group("placed_buildings"):
		if node.building_type_id == &"farm":
			farm = node
	_check(farm != null and not base_manager.is_farm_planted(farm), "Ruộng mới xây còn trống")
	_check(base_manager.farm_status_text(farm).begins_with("Gieo"), "Tình trạng: gieo")

	# Gieo: cần thảo dược.
	_check(not base_manager.use_farm(farm) and not base_manager.is_farm_planted(farm), "Không có Thảo dược thì không gieo được")
	inventory.add_item(&"herb", 1)
	_check(base_manager.use_farm(farm) and base_manager.is_farm_planted(farm) and inventory.get_item_count(&"herb") == 0, "Gieo tốn 1 Thảo dược")
	_check(base_manager.farm_status_text(farm).begins_with("Thảo dược đang lớn"), "Tình trạng: đang lớn")

	# Chưa chín thì không thu.
	clock.advance(90.0)
	_check(absf(base_manager.farm_progress(farm) - 0.5) < 0.02, "Sau 90 giây lớn được nửa")
	_check(not base_manager.use_farm(farm) and inventory.get_item_count(&"herb") == 0, "Chưa chín thì không thu")

	# Lưu/tải giữ tiến độ.
	var saved: Dictionary = world_state.to_dict()
	world_state.set_flag(&"farm_planted_at", {})
	_check(not base_manager.is_farm_planted(farm), "Xóa cờ thì ruộng trống")
	world_state.load_from_dict(saved)
	_check(base_manager.is_farm_planted(farm) and absf(base_manager.farm_progress(farm) - 0.5) < 0.02, "Tải lại giữ ruộng đã gieo và tiến độ")

	# Chín: túi đầy thì không thu, có chỗ thì thu 4.
	clock.advance(91.0)
	_check(base_manager.farm_progress(farm) >= 1.0 and base_manager.farm_status_text(farm).begins_with("Chín rồi"), "Sau 180 giây chín, báo thu hoạch")
	var inventory_backup: Dictionary = inventory.to_dict()
	var filler := 0
	while inventory.can_add_item(&"stone", 99) and filler < 60:
		inventory.add_item(&"stone", 99)
		filler += 1
	_check(not inventory.can_add_item(&"herb", 4) and not base_manager.use_farm(farm) and base_manager.is_farm_planted(farm), "Túi đầy thì không thu, ruộng giữ nguyên")
	inventory.load_from_dict(inventory_backup)
	_set_count(inventory, &"herb", 0)
	_check(base_manager.use_farm(farm) and inventory.get_item_count(&"herb") == 4 and not base_manager.is_farm_planted(farm), "Thu hoạch được 4 Thảo dược, ruộng trống lại")
	_finish()

func _set_count(inventory: Node, item_id: StringName, count: int) -> void:
	var have := int(inventory.get_item_count(item_id))
	if have > count:
		inventory.remove_item(item_id, have - count)
	elif have < count:
		inventory.add_item(item_id, count - have)

func _find_free_grid_in(base_manager: Node, type_id: StringName, area: Rect2) -> Vector2i:
	var start := Vector2i((area.position / 16.0).ceil())
	var size := Vector2i((area.size / 16.0).floor())
	for y in range(0, size.y, 2):
		for x in range(0, size.x, 2):
			var grid := start + Vector2i(x, y)
			if str(base_manager._get_placement_block_reason(type_id, grid)).is_empty():
				return grid
	return start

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
