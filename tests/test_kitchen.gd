extends SceneTree

# Bếp (2026-12-20, docs/CAN_CU.md): F nấu bữa (2 Thảo dược + 2 Gỗ); 360 giây giờ game thợ ở trạm khai thác
# làm nhanh x1,25 (chỉ phần người làm, không phần trạm tự sinh); còn no thì không nấu; cờ meal_until.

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
	scene.get_node("WorkerManager").set_process(false)
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
		node.global_position = Vector2(100, 100)
	player.global_position = base_manager.CAMP_CENTER + Vector2(0, -200)

	var definition = base_manager.get_definition(&"kitchen")
	_check(definition != null and definition.display_name == "Bếp", "Có công trình Bếp")
	_check(base_manager.get("_building_buttons").has(&"kitchen"), "Bếp có trong danh sách xây")

	base_manager.unlock_base_for_debug()
	for item_id in [&"stone", &"wooden_plank", &"herb", &"wood", &"processed_stone"]:
		_set_count(inventory, item_id, 0)
	inventory.add_item(&"stone", 6)
	inventory.add_item(&"wooden_plank", 8)
	inventory.add_item(&"processed_stone", 2)
	base_manager.set("is_build_mode", true)
	var camp_area := Rect2(base_manager.CAMP_CENTER - Vector2(150, 150), Vector2(300, 300))
	_check(base_manager.place_building(&"kitchen", _find_free_grid_in(base_manager, &"kitchen", camp_area)) and inventory.get_item_count(&"stone") == 0 and inventory.get_item_count(&"wooden_plank") == 4, "Xây Bếp tốn 6 Đá + 4 Ván gỗ")
	_check(base_manager.place_building(&"herb_garden", _find_free_grid_in(base_manager, &"herb_garden", camp_area)), "Xây Dược viên để đo tốc độ")
	base_manager.set("is_build_mode", false)
	await physics_frame
	var garden: BaseBuilding = null
	for node in get_nodes_in_group("placed_buildings"):
		if node.building_type_id == &"herb_garden":
			garden = node
	garden.set_physics_process(false)
	garden.hired = 2
	# Ban ngày, không bão: đặt mốc chu kỳ ở ngày 1 buổi sáng sớm (trước giờ bão).
	world_state.set_flag(scene.get_node("DayNight").CYCLE_FLAG, float(clock.get_time()) - 0.1 * scene.get_node("DayNight").DAY_LENGTH)
	_check(not garden.is_resting(), "Ban ngày người làm đang làm")
	var base_rate := garden.get_production_rate()
	_check(base_manager.kitchen_status_text().begins_with("Nấu bữa"), "Tình trạng: nấu bữa")

	_check(not base_manager.cook_meal() and base_manager.meal_time_left() == 0.0, "Thiếu nguyên liệu thì không nấu được")
	inventory.add_item(&"herb", 2)
	inventory.add_item(&"wood", 2)
	_check(base_manager.cook_meal() and inventory.get_item_count(&"herb") == 0 and inventory.get_item_count(&"wood") == 0, "Nấu bữa tốn 2 Thảo dược + 2 Gỗ")
	_check(absf(base_manager.meal_time_left() - 360.0) < 1.0, "Thợ no 360 giây")
	var fed_rate := garden.get_production_rate()
	# (2026-12-20) Hệ số chỗ ngủ (base_manager.get_worker_sleep_factor) nhân vào phần người làm.
	var expected: float = (float(garden.level) + 2.0 * 1.25 * base_manager.get_worker_sleep_factor()) / garden.STATION_SECONDS_PER_UNIT
	_check(absf(fed_rate - expected) < 0.0001 and fed_rate > base_rate, "Thợ no: phần người làm x1,25 (%.4f so với %.4f)" % [fed_rate, base_rate])
	_check(base_manager.kitchen_status_text().begins_with("Thợ đang no"), "Tình trạng: thợ đang no")
	inventory.add_item(&"herb", 2)
	inventory.add_item(&"wood", 2)
	_check(not base_manager.cook_meal() and inventory.get_item_count(&"herb") == 2, "Còn no thì không nấu tiếp, không mất nguyên liệu")

	# Lưu/tải giữ giờ no.
	var saved: Dictionary = world_state.to_dict()
	world_state.set_flag(&"meal_until", 0.0)
	_check(base_manager.meal_time_left() == 0.0, "Xóa cờ thì hết no")
	world_state.load_from_dict(saved)
	_check(base_manager.meal_time_left() > 300.0, "Tải lại giữ giờ no")

	clock.advance(361.0)
	world_state.set_flag(scene.get_node("DayNight").CYCLE_FLAG, float(clock.get_time()) - 0.1 * scene.get_node("DayNight").DAY_LENGTH)
	_check(base_manager.meal_time_left() == 0.0 and is_equal_approx(garden.get_production_rate(), base_rate), "Hết 360 giây: tốc độ về như cũ")
	_check(base_manager.cook_meal(), "Hết no thì nấu tiếp được")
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
