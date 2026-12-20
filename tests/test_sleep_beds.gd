extends SceneTree

# (2026-12-20) Chỗ ngủ: mỗi cấp Nhà ở 2 chỗ; người làm nhiều hơn chỗ ngủ thì phần người làm ở trạm x0,85.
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
	scene.get_node("Player").process_mode = Node.PROCESS_MODE_DISABLED
	var raid := scene.get_node_or_null("BaseRaid")
	if raid:
		raid.process_mode = Node.PROCESS_MODE_DISABLED
	scene.get_node("WorkerManager").set_process(false)
	var base_manager := root.get_node("BaseManager")
	var inventory := root.get_node("InventoryManager")
	inventory.load_from_dict({"slots": []})
	for item in [&"wood", &"stone", &"wooden_plank", &"processed_stone"]:
		inventory.add_item(item, 99)
	base_manager.unlock_base_for_debug()
	var area := Rect2(base_manager.CAMP_CENTER - Vector2(150, 150), Vector2(300, 300))

	var start_houses: int = base_manager.get_house_level_total()
	base_manager.set("is_build_mode", true)
	if start_houses == 0:
		_check(base_manager.place_building(&"house", _free_grid(base_manager, &"house", area)), "Xây Nhà ở")
	_check(base_manager.place_building(&"herb_garden", _free_grid(base_manager, &"herb_garden", area)), "Xây Dược viên")
	base_manager.set("is_build_mode", false)
	await physics_frame

	var house: BaseBuilding = null
	var camp: BaseBuilding = null
	for node in get_nodes_in_group("placed_buildings"):
		if node.building_type_id == &"house" and house == null:
			house = node
		elif node.building_type_id == &"herb_garden":
			camp = node
	for node in get_nodes_in_group("placed_buildings"):
		if node.building_type_id == &"house" and node != house:
			node.level = 1
	house.level = 1
	var levels: int = base_manager.get_house_level_total()
	_check(base_manager.get_bed_count() == 2 * levels, "Mỗi cấp Nhà ở 2 chỗ ngủ (%d chỗ)" % base_manager.get_bed_count())

	camp.hired = 0
	_check(base_manager.get_sleeper_count() == 0 and not base_manager.lacks_beds(), "Chưa thuê ai: không thiếu chỗ")
	var beds: int = base_manager.get_bed_count()
	camp.hired = mini(3, beds)
	_check(not base_manager.lacks_beds() and is_equal_approx(base_manager.get_worker_sleep_factor(), 1.0), "Người làm bằng số chỗ ngủ: không chậm")
	var normal_rate: float = camp.get_production_rate()

	# Cho đủ người vượt chỗ ngủ: thêm 1 người ở trạm (tối đa 3), hạ chỗ ngủ nếu cần.
	if camp.hired >= 3:
		house.level = 1
		for node in get_nodes_in_group("placed_buildings"):
			if node.building_type_id == &"house" and node != house:
				node.level = 0
		camp.hired = 3
	else:
		camp.hired += 1
	_check(base_manager.lacks_beds(), "Người làm (%d) hơn chỗ ngủ (%d): thiếu" % [base_manager.get_sleeper_count(), base_manager.get_bed_count()])
	_check(is_equal_approx(base_manager.get_worker_sleep_factor(), base_manager.SLEEP_WORK_PENALTY), "Hệ số làm việc x0,85")
	var meal: float = base_manager.get_worker_meal_bonus()
	var expected: float = (float(camp.level) + camp.hired * meal * base_manager.SLEEP_WORK_PENALTY) / camp.STATION_SECONDS_PER_UNIT
	_check(camp.is_resting() or is_equal_approx(camp.get_production_rate(), expected), "Phần người làm ở trạm chậm lại, phần trạm tự sinh giữ nguyên")
	_check(str(base_manager.call("_beds_text")).contains("thiếu"), "Chữ nhắc Nhà ở báo thiếu chỗ ngủ")

	house.level = 3
	_check(not base_manager.lacks_beds(), "Nâng Nhà ở lên cấp 3 (6 chỗ): hết thiếu")
	_check(str(base_manager.call("_beds_text")).begins_with("Chỗ ngủ: %d/" % base_manager.get_sleeper_count()), "Chữ nhắc ghi số người/chỗ ngủ")
	_check(normal_rate > 0.0, "Tốc độ bình thường đo được")
	_finish()

func _free_grid(base_manager: Node, type_id: StringName, area: Rect2) -> Vector2i:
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
		print("PASS: ", description)
	else:
		print("FAIL: ", description)

func _finish() -> void:
	print("Sleep bed checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)
