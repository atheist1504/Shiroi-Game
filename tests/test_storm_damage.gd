extends SceneTree

# Bão hư hại nhẹ công trình (2026-12-20, docs/CAN_CU.md, giả định của Claude): mỗi 30 giây giờ game của cơn bão
# mọi công trình đã xây mất 2% máu tối đa, không xuống dưới 50%; tải save giữa bão không trừ lại mốc đã qua.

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
	var day_night: Node = scene.get_node("DayNight")
	var weather: Node = scene.get_node("Weather")
	weather.set_process(false)
	scene.get_node("Player").process_mode = Node.PROCESS_MODE_DISABLED
	scene.get_node("BaseRaid").process_mode = Node.PROCESS_MODE_DISABLED
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
		node.global_position = Vector2(-5000, -5000)
	scene.get_node("FirstNight").call("skip_night")
	day_night.set("_check_left", 0.0)
	await process_frame

	base_manager.unlock_base_for_debug()
	inventory.add_item(&"wood", 20)
	inventory.add_item(&"stone", 20)
	inventory.add_item(&"wooden_plank", 20)
	inventory.add_item(&"processed_stone", 20)
	base_manager.set("is_build_mode", true)
	var camp_area := Rect2(base_manager.CAMP_CENTER - Vector2(150, 150), Vector2(300, 300))
	_check(base_manager.place_building(&"well", _find_free_grid_in(base_manager, &"well", camp_area)), "Xây Giếng")
	_check(base_manager.place_building(&"stone_wall", _find_free_grid_in(base_manager, &"stone_wall", camp_area)), "Xây Tường đá")
	base_manager.set("is_build_mode", false)
	await physics_frame
	var buildings: Array = []
	for node in get_nodes_in_group("placed_buildings"):
		if node.building_type_id in [&"well", &"stone_wall"]:
			buildings.append(node)
	_check(buildings.size() == 2, "Có 2 công trình để đo")
	var well: BaseBuilding = buildings[0]
	var wall: BaseBuilding = buildings[1]

	var day := 1
	while not weather.happens_on(day) and day < 200:
		day += 1
	var length: float = day_night.DAY_LENGTH
	_goto(world_state, clock, day_night, day, weather.START_PHASE + 1.0 / length)
	_check(weather.is_storm(), "Bão vừa nổi (ngày %d)" % day)
	weather.call("_process", 0.016)
	_check(is_equal_approx(well.current_health, well.max_health) and is_equal_approx(wall.current_health, wall.max_health), "Bão vừa nổi: chưa hư hại")
	clock.advance(30.0)
	weather.call("_process", 0.016)
	_check(is_equal_approx(well.current_health, well.max_health * 0.98) and is_equal_approx(wall.current_health, wall.max_health * 0.98), "30 giây bão: mất 2% máu tối đa")
	weather.call("_process", 0.016)
	_check(is_equal_approx(well.current_health, well.max_health * 0.98), "Cùng mốc không trừ hai lần")
	clock.advance(30.0)
	weather.call("_process", 0.016)
	_check(is_equal_approx(well.current_health, well.max_health * 0.96), "60 giây bão: mất 4%")

	# Tải save giữa bão (máu đã lưu, mốc đã qua không trừ lại).
	weather.set("_was_active", false)
	weather.set("_damage_ticks_done", -1)
	weather.call("_process", 0.016)
	_check(is_equal_approx(well.current_health, well.max_health * 0.96), "Tải giữa bão: không trừ lại mốc đã qua")
	clock.advance(90.0)
	weather.call("_process", 0.016)
	_check(not weather.is_storm(), "Bão tan sau 150 giây")
	_check(is_equal_approx(well.current_health, well.max_health * 0.96), "Bão tan: không trừ thêm")

	# Không xuống dưới 50%.
	well.current_health = well.max_health * 0.51
	_check(weather.damage_buildings() >= 1 and is_equal_approx(well.current_health, well.max_health * 0.5), "Còn 51%: chỉ trừ tới 50%")
	weather.damage_buildings()
	_check(is_equal_approx(well.current_health, well.max_health * 0.5) and is_instance_valid(well) and not well.is_queued_for_deletion(), "Bão không phá sập công trình")

	# Ngày không bão: không hư hại.
	var calm := 1
	while weather.happens_on(calm):
		calm += 1
	wall.repair_full()
	_goto(world_state, clock, day_night, calm, 0.4)
	weather.call("_process", 0.016)
	clock.advance(60.0)
	weather.call("_process", 0.016)
	_check(not weather.is_storm() and is_equal_approx(wall.current_health, wall.max_health), "Ngày không bão: không hư hại")
	_finish()

# Đặt giờ vào ngày `day`, phần ngày `phase`, không lùi đồng hồ.
func _goto(world_state: Node, clock: Node, day_night: Node, day: int, phase: float) -> void:
	world_state.set_flag(day_night.CYCLE_FLAG, float(clock.get_time()) - (day - 1 + phase) * day_night.DAY_LENGTH)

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
