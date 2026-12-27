extends SceneTree

# (2026-12-20) Xây/phá công trình chỉ dò lại lưới đường quanh nó: kết quả phải giống dò cả bản đồ, và nhanh.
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
	scene.get_node("Player").process_mode = Node.PROCESS_MODE_DISABLED
	var npc_manager: Node = scene.get_node("NPCManager")
	var base_manager := root.get_node("BaseManager")
	var inventory := root.get_node("InventoryManager")
	npc_manager.set_process(false)
	npc_manager.call("refresh_navigation")
	for item in [&"wood", &"stone", &"wooden_plank", &"processed_stone"]:
		inventory.add_item(item, 99)
	base_manager.unlock_base_for_debug()
	var area := Rect2(base_manager.CAMP_CENTER - Vector2(150, 150), Vector2(300, 300))

	base_manager.set("is_build_mode", true)
	var started := Time.get_ticks_usec()
	_check(base_manager.place_building(&"storage", _free_grid(base_manager, &"storage", area)), "Xây Kho chứa")
	base_manager.set("is_build_mode", false)
	await physics_frame
	await physics_frame
	var place_ms := 0.0
	for _i in 3:
		await physics_frame
	var storage: Node2D = null
	for node in get_nodes_in_group("placed_buildings"):
		if node.building_type_id == &"storage":
			storage = node
	var cell: Vector2i = Vector2i((storage.global_position / 16.0).floor())
	started = Time.get_ticks_usec()
	npc_manager.call("refresh_navigation_area", npc_manager.call("_building_area", storage.instance_id))
	place_ms = (Time.get_ticks_usec() - started) / 1000.0
	_check(not npc_manager.get("_world_astar").is_point_solid(cell), "(2026-12-27) Kho chứa chỉ cản quái: dân làng vẫn đi qua được ô của Kho")
	var local_world := _snapshot(npc_manager.get("_world_astar"), storage.global_position)
	var local_base := _snapshot(npc_manager.get("_astar"), storage.global_position)
	npc_manager.call("refresh_navigation")
	_check(local_world == _snapshot(npc_manager.get("_world_astar"), storage.global_position), "Lưới thế giới quanh Kho chứa giống dò cả bản đồ")
	_check(local_base == _snapshot(npc_manager.get("_astar"), storage.global_position), "Lưới Trại quanh Kho chứa giống dò cả bản đồ")
	_check(place_ms < 20.0, "Cập nhật lưới đường quanh một công trình nhanh (%.1f ms)" % place_ms)

	base_manager.destroy_building(storage)
	for _i in 4:
		await physics_frame
	_check(not npc_manager.get("_world_astar").is_point_solid(cell), "Phá Kho chứa: ô mở lại")
	_finish()

func _snapshot(grid: AStarGrid2D, center: Vector2) -> Array:
	var cells: Array = []
	var middle := Vector2i((center / 16.0).floor())
	for y in range(middle.y - 8, middle.y + 9):
		for x in range(middle.x - 8, middle.x + 9):
			var cell := Vector2i(x, y)
			cells.append(grid.region.has_point(cell) and grid.is_point_solid(cell))
	return cells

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
	print("Local nav refresh checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)
