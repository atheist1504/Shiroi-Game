extends SceneTree

# Thợ đói (2026-12-20, docs/CAN_CU.md): chưa có Bếp thì không đói; có Bếp mà hết no quá 360 giây giờ game thì
# phần người làm ở trạm khai thác x0,75, trạm báo "Thợ đói"; nấu bữa thì hết đói (x1,25).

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

	var day_night: Node = scene.get_node("DayNight")
	base_manager.unlock_base_for_debug()
	for item_id in [&"stone", &"wooden_plank", &"herb", &"wood", &"processed_stone"]:
		_set_count(inventory, item_id, 0)
	inventory.add_item(&"stone", 6)
	inventory.add_item(&"wooden_plank", 8)
	inventory.add_item(&"processed_stone", 2)
	world_state.set_flag(&"meal_until", 0.0)
	var camp_area := Rect2(base_manager.CAMP_CENTER - Vector2(150, 150), Vector2(300, 300))
	base_manager.set("is_build_mode", true)
	_check(base_manager.place_building(&"herb_garden", _find_free_grid_in(base_manager, &"herb_garden", camp_area)), "Xây Dược viên")
	base_manager.set("is_build_mode", false)
	await physics_frame
	var garden: BaseBuilding = null
	for node in get_nodes_in_group("placed_buildings"):
		if node.building_type_id == &"herb_garden":
			garden = node
	garden.set_physics_process(false)
	garden.hired = 2
	_set_day(world_state, clock, day_night)
	# (2026-12-20) Hệ số chỗ ngủ (base_manager.get_worker_sleep_factor) nhân vào phần người làm.
	var sleep: float = base_manager.get_worker_sleep_factor()
	var normal_rate: float = (float(garden.level) + 2.0 * sleep) / garden.STATION_SECONDS_PER_UNIT
	clock.advance(1000.0)
	_set_day(world_state, clock, day_night)
	_check(not base_manager.are_workers_hungry() and is_equal_approx(garden.get_production_rate(), normal_rate), "Chưa có Bếp: lâu không ăn vẫn không đói")

	base_manager.set("is_build_mode", true)
	_check(base_manager.place_building(&"kitchen", _find_free_grid_in(base_manager, &"kitchen", camp_area)), "Xây Bếp")
	base_manager.set("is_build_mode", false)
	await physics_frame
	_check(absf(float(world_state.get_flag(&"meal_until", 0.0)) - float(clock.get_time())) < 1.0, "Xây Bếp: tính như vừa ăn xong")
	_check(not base_manager.are_workers_hungry() and is_equal_approx(garden.get_production_rate(), normal_rate), "Vừa xây Bếp: chưa đói, tốc độ thường")
	clock.advance(300.0)
	_set_day(world_state, clock, day_night)
	_check(not base_manager.are_workers_hungry(), "300 giây sau vẫn chưa đói")
	clock.advance(70.0)
	_set_day(world_state, clock, day_night)
	_check(base_manager.are_workers_hungry(), "Quá 360 giây không ăn: thợ đói")
	var hungry_expected: float = (float(garden.level) + 2.0 * 0.75 * sleep) / garden.STATION_SECONDS_PER_UNIT
	_check(absf(garden.get_production_rate() - hungry_expected) < 0.0001, "Thợ đói: phần người làm x0,75 (%.4f)" % garden.get_production_rate())
	_check(base_manager.kitchen_status_text().begins_with("Thợ đói"), "Tình trạng Bếp: thợ đói")
	garden._update_station(0.01)
	_check(garden.station_status.begins_with("Thợ đói"), "Trạm báo thợ đói")
	garden.hired = 0
	garden._update_station(0.01)
	_check(garden.station_status.is_empty(), "Trạm không có người thì không báo đói")
	garden.hired = 2
	_check(base_manager.get_worker_meal_bonus() == 0.75, "Hệ số người làm khi đói 0,75")

	# Ban đêm trạm nghỉ: tốc độ chỉ theo cấp, đói không làm giảm thêm.
	world_state.set_flag(day_night.CYCLE_FLAG, float(clock.get_time()) - 0.8 * day_night.DAY_LENGTH)
	if garden.is_resting():
		_check(is_equal_approx(garden.get_production_rate(), float(garden.level) / garden.STATION_SECONDS_PER_UNIT), "Đêm: chỉ trạm tự sinh, đói không trừ thêm")
	else:
		_check(true, "Đêm: (bỏ qua, mốc 0,8 không phải đêm)")
	_set_day(world_state, clock, day_night)

	inventory.add_item(&"herb", 2)
	inventory.add_item(&"wood", 2)
	_check(base_manager.cook_meal(), "Đói thì nấu bữa được")
	_check(not base_manager.are_workers_hungry() and base_manager.get_worker_meal_bonus() == 1.25, "Ăn xong: hết đói, làm nhanh x1,25")
	clock.advance(361.0)
	_set_day(world_state, clock, day_night)
	_check(not base_manager.are_workers_hungry() and base_manager.get_worker_meal_bonus() == 1.0, "Hết no nhưng chưa quá 360 giây: tốc độ thường")
	clock.advance(361.0)
	_set_day(world_state, clock, day_night)
	_check(base_manager.are_workers_hungry(), "Hết no quá 360 giây: lại đói")

	# Xây thêm Bếp không làm mất trạng thái đói.
	inventory.add_item(&"stone", 6)
	inventory.add_item(&"wooden_plank", 4)
	base_manager.set("is_build_mode", true)
	base_manager.place_building(&"kitchen", _find_free_grid_in(base_manager, &"kitchen", camp_area))
	base_manager.set("is_build_mode", false)
	await physics_frame
	_check(base_manager.are_workers_hungry(), "Xây Bếp thứ hai lúc đói: vẫn đói (chỉ Bếp đầu tiên tính như vừa ăn)")
	_finish()

# Ban ngày ngày hiện tại, buổi sáng sớm (trước giờ bão).
func _set_day(world_state: Node, clock: Node, day_night: Node) -> void:
	world_state.set_flag(day_night.CYCLE_FLAG, float(clock.get_time()) - 0.1 * day_night.DAY_LENGTH)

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
