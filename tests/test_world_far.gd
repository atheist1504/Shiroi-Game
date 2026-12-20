extends SceneTree

# (2026-12-20) Thế giới tiếp tục chạy khi người chơi đi xa: đứng ở cột đá phía đông (cách Trại ~1800 px),
# trạm khai thác vẫn sinh hàng, đồng hồ vẫn chạy, đột kích vẫn tới và quái vẫn đi về phía Trại.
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
	var title := scene.get_node_or_null("TitleMenu")
	if title and title.visible:
		title.call("_close", &"new")
	paused = false
	var first_night := scene.get_node_or_null("FirstNight")
	if first_night:
		first_night.call("skip_night")
	await process_frame
	var player: Node2D = scene.get_node("Player")
	var base_manager := root.get_node("BaseManager")
	var inventory := root.get_node("InventoryManager")
	for item in [&"wood", &"stone", &"wooden_plank", &"processed_stone"]:
		inventory.add_item(item, 60)
	base_manager.unlock_base_for_debug()
	base_manager.set("is_build_mode", true)
	var area := Rect2(base_manager.CAMP_CENTER - Vector2(150, 150), Vector2(300, 300))
	_check(base_manager.place_building(&"herb_garden", _free_grid(base_manager, &"herb_garden", area)), "Xây Dược viên trong Trại")
	base_manager.set("is_build_mode", false)
	var garden: BaseBuilding = null
	for node in get_nodes_in_group("placed_buildings"):
		if node.building_type_id == &"herb_garden":
			garden = node
	garden.hired = 2

	# Đi thật xa: cột đá phía đông.
	player.global_position = Vector2(2748, 552)
	player.process_mode = Node.PROCESS_MODE_DISABLED
	var far: float = player.global_position.distance_to(base_manager.CAMP_CENTER)
	_check(far > 1500.0, "Người chơi cách Trại %d px" % int(far))
	_check(garden.can_process(), "Trạm khai thác vẫn được xử lý khi người chơi ở xa")

	var clock := root.get_node("WorldClock")
	var clock_start := float(clock.get_time())
	Engine.time_scale = 30.0
	for _i in 900:
		await process_frame
		if garden.get_stock_total() > 0:
			break
	_check(garden.get_stock_total() > 0, "Trạm sinh hàng khi người chơi ở xa (%d món)" % garden.get_stock_total())
	_check(float(clock.get_time()) > clock_start, "Đồng hồ thế giới vẫn chạy")

	var raid: Node = scene.get_node("BaseRaid")
	_check(raid.start_raid(), "Đột kích bắt đầu dù người chơi ở xa")
	var raiders: Array = get_nodes_in_group("raiders")
	_check(not raiders.is_empty(), "Có quái đột kích")
	var raider: Node2D = raiders[0]
	var start_distance := raider.global_position.distance_to(base_manager.CAMP_CENTER)
	for _i in 120:
		await physics_frame
	_check(not is_instance_valid(raider) or raider.global_position.distance_to(base_manager.CAMP_CENTER) < start_distance, "Quái đột kích tự đi về phía Trại")
	Engine.time_scale = 1.0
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
	print("World far checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)
