extends SceneTree

# Lịch trình ngày đêm cho trạm khai thác (2026-12-20): đêm người làm nghỉ, người chở hàng chờ sáng.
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
	await physics_frame
	var npc_manager: Node = scene.get_node("NPCManager")
	var workers: Node = scene.get_node("WorkerManager")
	var base_manager := root.get_node("BaseManager")
	var inventory := root.get_node("InventoryManager")
	var world_state := root.get_node("WorldState")
	var clock := root.get_node("WorldClock")
	var day_night: Node = scene.get_node("DayNight")
	var player: Node2D = scene.get_node("Player")
	player.global_position = Vector2(300, 300)
	player.process_mode = Node.PROCESS_MODE_DISABLED
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
		node.global_position = Vector2(100, 100)
	npc_manager.set_process(false)
	workers.set_process(false)
	var raid := scene.get_node_or_null("BaseRaid")
	if raid:
		raid.process_mode = Node.PROCESS_MODE_DISABLED
	scene.get_node("FirstNight").call("skip_night")

	base_manager.unlock_base_for_debug()
	inventory.add_item(&"wooden_plank", 30)
	inventory.add_item(&"processed_stone", 15)
	inventory.add_item(&"basic_building_kit", 1)
	base_manager.set("is_build_mode", true)
	var camp_area := Rect2(base_manager.CAMP_CENTER - Vector2(150, 150), Vector2(300, 300))
	_check(base_manager.place_building(&"storage", _find_free_grid_in(base_manager, &"storage", camp_area)), "Xây Kho chứa")
	_check(base_manager.place_building(&"herb_garden", _find_free_grid_in(base_manager, &"herb_garden", camp_area)), "Xây Dược viên")
	_check(base_manager.place_building(&"watchtower", _find_free_grid_in(base_manager, &"watchtower", camp_area)), "Xây tháp canh")
	base_manager.set("is_build_mode", false)
	await physics_frame
	await physics_frame
	npc_manager.call("refresh_navigation")
	var garden: BaseBuilding = null
	var tower: BaseBuilding = null
	for node in get_nodes_in_group("placed_buildings"):
		if node.building_type_id == &"herb_garden":
			garden = node
		elif node.building_type_id == &"watchtower":
			tower = node
	garden.set_physics_process(false)
	garden.hired = 2
	tower.hired = 1

	# Ban ngày: người làm góp sức, không nghỉ.
	_set_phase(world_state, clock, day_night, 0.2)
	_check(not day_night.is_night() and not garden.is_resting(), "Ban ngày người làm không nghỉ")
	var day_rate := garden.get_production_rate()
	_check(day_rate > float(garden.level) / garden.STATION_SECONDS_PER_UNIT, "Ban ngày NPC thuê làm trạm sinh nhanh hơn")

	# Ban đêm: nghỉ, chỉ tự sinh theo cấp; tháp canh vẫn gác.
	_set_phase(world_state, clock, day_night, 0.7)
	_check(day_night.is_night() and garden.is_resting(), "Ban đêm người làm ở trạm nghỉ")
	_check(is_equal_approx(garden.get_production_rate(), float(garden.level) / garden.STATION_SECONDS_PER_UNIT), "Đêm trạm chỉ tự sinh theo cấp")
	_check(not tower.is_resting() and tower.is_manned(), "Tháp canh vẫn có người gác ban đêm")

	# Đêm kho đầy: không có ai đi chở, báo chờ sáng.
	garden.stock = {&"herb": garden.get_station_capacity()}
	garden._update_station(0.016)
	_check(garden.get_porter() == null and not garden.is_hauling(), "Đêm kho trạm đầy thì không ai đi chở")
	_check(str(garden.station_status).begins_with("Đêm"), "Trạm báo nghỉ đêm, sáng mai chở")

	# Save cũ đang chở (hết giờ chờ) vào ban đêm: vẫn chờ, không mất hàng.
	garden.set("_haul_left", 0.001)
	garden._update_station(0.016)
	_check(garden.get_porter() == null and garden.is_hauling() and garden.get_stock_total() == garden.get_station_capacity(), "Đang chờ chở mà tới đêm thì chờ tiếp, giữ hàng")

	# Sáng ra: người chở xuất phát.
	_set_phase(world_state, clock, day_night, 0.985)
	_check(not garden.is_resting(), "Rạng đông người làm dậy")
	garden._update_station(0.016)
	_check(garden.get_porter() != null, "Sáng ra người chở hàng đi giao")

	# Đang đi giữa đường mà tới đêm: đi nốt (không bị xóa).
	var porter := garden.get_porter()
	_set_phase(world_state, clock, day_night, 0.7)
	garden._update_station(0.016)
	_check(is_instance_valid(porter) and garden.get_porter() == porter, "Chuyến đang đi tới đêm vẫn đi nốt")
	_finish()

func _set_phase(world_state: Node, clock: Node, day_night: Node, phase: float) -> void:
	world_state.set_flag(day_night.CYCLE_FLAG, float(clock.get_time()) - phase * day_night.DAY_LENGTH)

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
