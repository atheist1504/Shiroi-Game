extends SceneTree

# (2026-12-20) Lịch trình thợ: ban đêm người làm ở trạm khai thác đi bộ về Nhà ở gần nhất ngủ (ẩn trong nhà),
# sáng ra đi làm lại; Lính canh không về; chưa có Nhà ở thì nghỉ tại trạm.
const ALCHEMIST := &"gacha_char_02"
const GUARD := &"gacha_char_05"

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
	var world_state := root.get_node("WorldState")
	var clock := root.get_node("WorldClock")
	var day_night: Node = scene.get_node("DayNight")
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
		node.global_position = Vector2(100, 100)
	scene.get_node("BaseRaid").process_mode = Node.PROCESS_MODE_DISABLED
	player.process_mode = Node.PROCESS_MODE_DISABLED
	var first_night := scene.get_node_or_null("FirstNight")
	if first_night:
		first_night.call("skip_night")
	root.get_node("GachaManager").debug_unlock_all()
	workers.sync_workers()
	_set_phase(world_state, clock, day_night, 0.1)

	base_manager.unlock_base_for_debug()
	for item in [&"wood", &"stone", &"wooden_plank", &"processed_stone"]:
		inventory.add_item(item, 99)
	var area := Rect2(base_manager.CAMP_CENTER - Vector2(150, 150), Vector2(300, 300))
	base_manager.set("is_build_mode", true)
	_check(base_manager.place_building(&"herb_garden", _free_grid(base_manager, &"herb_garden", area)), "Xây Dược viên")
	base_manager.set("is_build_mode", false)
	await physics_frame
	await physics_frame
	npc_manager.call("refresh_navigation")
	var garden: BaseBuilding = _find(&"herb_garden")
	_check(workers.assign(ALCHEMIST, garden), "Giao Dược sư vào Dược viên")
	Engine.time_scale = 4.0
	await _wait_until(func() -> bool: return bool(workers.is_inside_building(ALCHEMIST)), 1500)
	_check(workers.is_inside_building(ALCHEMIST), "Ban ngày Dược sư vào làm trong Dược viên")

	# Chưa có Nhà ở: đêm nghỉ tại trạm.
	var house: BaseBuilding = _find(&"house")
	if house:
		house.queue_free()
		await physics_frame
	_set_phase(world_state, clock, day_night, 0.65)
	await _frames(120)
	_check(workers.is_inside_building(ALCHEMIST) and not workers.is_sleeping(ALCHEMIST), "Chưa có Nhà ở: đêm vẫn nghỉ trong trạm")

	# Có Nhà ở: đêm đi bộ về ngủ.
	_set_phase(world_state, clock, day_night, 0.1)
	base_manager.set("is_build_mode", true)
	_check(base_manager.place_building(&"house", _free_grid(base_manager, &"house", area)), "Xây Nhà ở")
	base_manager.set("is_build_mode", false)
	await physics_frame
	await physics_frame
	npc_manager.call("refresh_navigation")
	house = _find(&"house")
	_set_phase(world_state, clock, day_night, 0.65)
	var body: Node2D = workers.get_worker_body(ALCHEMIST)
	var saw_walking := false
	for _i in 1500:
		await physics_frame
		saw_walking = saw_walking or (body.visible and not workers.is_inside_building(ALCHEMIST))
		if workers.is_sleeping(ALCHEMIST):
			break
	_check(saw_walking, "Tối: Dược sư hiện ra đi bộ khỏi trạm")
	_check(workers.is_sleeping(ALCHEMIST) and not body.visible, "Dược sư vào Nhà ở ngủ và ẩn đi")
	_check(body.global_position.distance_to(house.global_position) < body.global_position.distance_to(garden.global_position) or body.global_position.distance_to(house.global_position) < 80.0, "Dược sư ở cạnh Nhà ở")
	_check(workers.count_assigned_to(garden.instance_id) == 1 and workers.get_assignment(ALCHEMIST) == garden.instance_id, "Ngủ vẫn giữ việc giao ở Dược viên, vẫn tính chỗ ngủ")

	# Sáng: đi làm lại.
	_set_phase(world_state, clock, day_night, 0.1)
	await _wait_until(func() -> bool: return bool(workers.is_inside_building(ALCHEMIST)), 1500)
	_check(workers.is_inside_building(ALCHEMIST) and not workers.is_sleeping(ALCHEMIST), "Sáng: Dược sư quay lại làm trong Dược viên")

	# Lính canh không về nhà.
	var guard_worker = workers.get("_workers")[GUARD]
	guard_worker.assigned_id = &"watchtower_x"
	_set_phase(world_state, clock, day_night, 0.65)
	_check(not workers.call("_should_sleep", guard_worker), "Lính canh gác đêm, không về nhà ngủ")
	guard_worker.assigned_id = &""
	Engine.time_scale = 1.0
	_finish()

func _set_phase(world_state: Node, clock: Node, day_night: Node, phase: float) -> void:
	world_state.set_flag(day_night.CYCLE_FLAG, float(clock.get_time()) - phase * day_night.DAY_LENGTH)
	day_night.set("_check_left", 0.0)

func _find(type_id: StringName) -> BaseBuilding:
	for node in get_nodes_in_group("placed_buildings"):
		if node.building_type_id == type_id and not node.is_queued_for_deletion():
			return node
	return null

func _free_grid(base_manager: Node, type_id: StringName, area: Rect2) -> Vector2i:
	var start := Vector2i((area.position / 16.0).ceil())
	var size := Vector2i((area.size / 16.0).floor())
	for y in range(0, size.y, 2):
		for x in range(0, size.x, 2):
			var grid := start + Vector2i(x, y)
			if str(base_manager._get_placement_block_reason(type_id, grid)).is_empty():
				return grid
	return start

func _frames(count: int) -> void:
	for i in count:
		await process_frame

func _wait_until(condition: Callable, max_frames: int) -> void:
	for _i in max_frames:
		if condition.call():
			return
		await physics_frame

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: ", description)
	else:
		print("FAIL: ", description)

func _finish() -> void:
	print("Worker sleep checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)
