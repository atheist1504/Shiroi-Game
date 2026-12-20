extends SceneTree

# Người chở hàng có thân (2026-12-20): kho trạm đầy thì một người đi bộ thật tới Kho chứa, giao rồi quay về.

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

	# Xây Dược viên (đặt đâu cũng được) và Kho chứa trong Trại.
	base_manager.unlock_base_for_debug()
	inventory.add_item(&"wooden_plank", 20)
	inventory.add_item(&"processed_stone", 10)
	base_manager.set("is_build_mode", true)
	var camp_area := Rect2(base_manager.CAMP_CENTER - Vector2(150, 150), Vector2(300, 300))
	_check(base_manager.place_building(&"storage", _find_free_grid_in(base_manager, &"storage", camp_area)), "Xây Kho chứa")
	_check(base_manager.place_building(&"herb_garden", _find_free_grid_in(base_manager, &"herb_garden", camp_area)), "Xây Dược viên")
	base_manager.set("is_build_mode", false)
	await physics_frame
	await physics_frame
	npc_manager.call("refresh_navigation")
	var garden: BaseBuilding = null
	var storage: BaseBuilding = null
	for node in get_nodes_in_group("placed_buildings"):
		if node.building_type_id == &"herb_garden":
			garden = node
		elif node.building_type_id == &"storage":
			storage = node
	garden.set_physics_process(false) # tự gọi _update_station cho chắc
	garden.hired = 2

	# Đầy kho trạm: một người ra khỏi trạm, mang bao hàng, chấm NPC ở trạm bớt một.
	garden.stock = {&"herb": garden.get_station_capacity()}
	garden._update_station(0.016)
	var porter := garden.get_porter()
	_check(garden.is_hauling() and porter != null, "Kho trạm đầy thì người chở hàng ra khỏi trạm")
	_check(porter != null and porter.visible and int((porter.get("cargo") as Dictionary).get(&"herb", 0)) == garden.get_station_capacity(), "Người chở mang đủ hàng của trạm")
	_check(str(porter.call("get_state_name")) == "MOVING", "Người chở đang đi bộ")
	var start_pos := porter.global_position
	var start_distance := start_pos.distance_to(storage.global_position)
	var full_while_walking := true
	for _i in 20:
		await physics_frame
		garden._update_station(0.016)
		if garden.is_porter_out() and not garden._porter_returning:
			full_while_walking = full_while_walking and garden.get_stock_total() == garden.get_station_capacity() and not (porter.get("cargo") as Dictionary).is_empty()
	_check(porter.global_position.distance_to(start_pos) > 4.0, "Người chở thật sự di chuyển")
	_check(porter.global_position.distance_to(storage.global_position) < start_distance, "Người chở đi về phía Kho chứa")
	_check(full_while_walking, "Đang đi tới Kho thì hàng chưa vào Kho")

	# Tới Kho: giao hàng, quay về trạm, hết lượt chở.
	porter.set("move_speed", 400.0)
	await _wait_until(func() -> bool:
		garden._update_station(0.016)
		return garden.get_stock_total() == 0, 600)
	_check(_storage_count(base_manager, storage.instance_id, &"herb") == garden.get_station_capacity(), "Tới Kho thì giao đủ thảo dược")
	_check(is_instance_valid(porter) and (porter.get("cargo") as Dictionary).is_empty() and garden.is_hauling(), "Giao xong thì bỏ bao hàng, quay về trạm")
	await _wait_until(func() -> bool:
		garden._update_station(0.016)
		return not garden.is_hauling(), 600)
	_check(not garden.is_hauling() and not garden.is_porter_out(), "Về tới trạm thì vào trong, hết lượt chở")
	await process_frame
	_check(not is_instance_valid(porter), "Thân người chở được xóa khi vào trạm")

	# Lưu giữa chuyến: hàng còn ở trạm, tải lại thì chờ rồi cho người đi chở tiếp.
	garden.stock = {&"herb": garden.get_station_capacity()}
	garden._update_station(0.016)
	_check(garden.is_porter_out(), "Lượt chở mới có người ra")
	var saved: Dictionary = garden.to_save_dict()
	_check(float(saved["haul_left"]) > 0.0 and int((saved["stock"] as Dictionary).get("herb", 0)) == garden.get_station_capacity(), "Save giữa chuyến giữ hàng và trạng thái đang chở")

	# Kho bị phá giữa chuyến: tới nơi không giao được, mang hàng về, chờ rồi thử lại.
	storage.queue_free()
	await process_frame
	garden.get_porter().set("move_speed", 400.0)
	await _wait_until(func() -> bool:
		garden._update_station(0.016)
		return not garden.is_porter_out(), 900)
	_check(not garden.is_porter_out() and garden.get_stock_total() == garden.get_station_capacity(), "Không còn Kho thì mang hàng về trạm")
	_check(garden.is_hauling() and is_equal_approx(garden._haul_left, BaseBuilding.STATION_HAUL_RETRY), "Chờ rồi thử chở lại")
	_check(garden.station_status.contains("Kho chứa"), "Báo không có Kho chứa còn chỗ")

	# Không có Kho thì không có đường đi: hết giờ chờ vẫn dùng cách cũ, không sinh người.
	garden._update_station(BaseBuilding.STATION_HAUL_RETRY + 0.1)
	_check(not garden.is_porter_out(), "Không có Kho thì không cho người đi")

	# Trạm bị phá khi người đang đi: thân người chở cũng mất.
	base_manager.set("is_build_mode", true)
	_check(base_manager.place_building(&"storage", _find_free_grid_in(base_manager, &"storage", camp_area)), "Xây lại Kho chứa")
	base_manager.set("is_build_mode", false)
	await physics_frame
	npc_manager.call("refresh_navigation")
	garden._haul_left = -1.0
	garden._update_station(0.016)
	var last_porter := garden.get_porter()
	_check(last_porter != null, "Có Kho lại thì người chở ra đi")
	garden.queue_free()
	await process_frame
	await process_frame
	_check(not is_instance_valid(last_porter), "Trạm mất thì người chở cũng mất")

	_finish()

func _find_free_grid_in(base_manager: Node, type_id: StringName, area: Rect2) -> Vector2i:
	var start := Vector2i((area.position / 16.0).ceil())
	var size := Vector2i((area.size / 16.0).floor())
	for y in range(0, size.y, 2):
		for x in range(0, size.x, 2):
			var grid := start + Vector2i(x, y)
			if str(base_manager._get_placement_block_reason(type_id, grid)).is_empty():
				return grid
	return start

func _storage_count(base_manager: Node, building_id: StringName, item_id: StringName) -> int:
	var total := 0
	for slot in base_manager.get_storage_contents(building_id):
		if slot["item_id"] == item_id:
			total += int(slot["amount"])
	return total

func _wait_until(condition: Callable, max_frames: int) -> void:
	for _i in max_frames:
		if condition.call():
			return
		await physics_frame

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
