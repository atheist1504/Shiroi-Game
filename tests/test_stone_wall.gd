extends SceneTree

# Tường đá (2026-12-20, docs/CAN_CU.md): xây bằng Đá chế biến, 450 máu, chặn đường như hàng rào,
# quái đột kích không nhắm tới nhưng bị chặn thì phá; nối sát rào/tường; sửa chỉ tốn đá.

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
	var player: Node2D = scene.get_node("Player")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	scene.get_node("BaseRaid").process_mode = Node.PROCESS_MODE_DISABLED
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
		node.global_position = Vector2(100, 100)
	player.global_position = base_manager.CAMP_CENTER + Vector2(0, -200)

	var definition = base_manager.get_definition(&"stone_wall")
	_check(definition != null and definition.display_name == "Tường đá", "Có định nghĩa công trình Tường đá")
	_check(base_manager.get("_building_buttons").has(&"stone_wall"), "Tường đá có trong danh sách xây")

	base_manager.unlock_base_for_debug()
	_set_count(inventory, &"processed_stone", 0)
	base_manager.set("is_build_mode", true)
	var camp_area := Rect2(base_manager.CAMP_CENTER - Vector2(150, 150), Vector2(300, 300))
	var grid := _find_free_grid_in(base_manager, &"stone_wall", camp_area)
	_check(not base_manager.place_building(&"stone_wall", grid), "Thiếu Đá chế biến thì không xây được")
	inventory.add_item(&"processed_stone", 1)
	_check(base_manager.place_building(&"stone_wall", grid) and inventory.get_item_count(&"processed_stone") == 0, "Xây một ô Tường đá tốn 1 Đá chế biến")
	# Nối sát: tường cạnh tường, rào cạnh tường được; công trình khác thì phải cách 1 ô.
	_check(not str(base_manager._get_placement_block_reason(&"stone_wall", grid + Vector2i(1, 0))).contains("Quá sát"), "Tường đá nối sát tường đá được")
	_check(not str(base_manager._get_placement_block_reason(&"fence", grid + Vector2i(-1, 0))).contains("Quá sát"), "Hàng rào nối sát tường đá được")
	_check(str(base_manager._get_placement_block_reason(&"well", grid + Vector2i(0, 2))).contains("Quá sát"), "Giếng sát tường thì không được")
	inventory.add_item(&"wooden_plank", 20)
	inventory.add_item(&"processed_stone", 10)
	_check(base_manager.place_building(&"storage", _find_free_grid_in(base_manager, &"storage", camp_area)), "Xây Kho chứa để làm mục tiêu")
	base_manager.set("is_build_mode", false)
	await physics_frame
	var wall: BaseBuilding = null
	for node in get_nodes_in_group("placed_buildings"):
		if node.building_type_id == &"stone_wall":
			wall = node
	_check(wall != null and is_equal_approx(wall.max_health, 225.0), "Tường đá có 225 máu mỗi ô (rào 75)")
	_check(wall.collision_layer == BaseBuilding.GATE_COLLISION_LAYER, "Tường đá chỉ cản quái, người đi qua")

	# Quái đột kích: không chọn tường làm mục tiêu; đang phá tường thì phá tới sập.
	var slime_scene := load("res://slime.tscn") as PackedScene
	var raider := slime_scene.instantiate() as Node2D
	scene.add_child(raider)
	raider.global_position = wall.global_position + Vector2(0, 30)
	raider.enable_raid_mode()
	_check(raider._find_nearest_building() != wall and raider._find_nearest_building() != null, "Quái đột kích không chọn tường đá làm mục tiêu")
	raider._raid_target = wall
	raider._raid_retarget_timer = 0.0
	raider._process_raid()
	_check(raider._raid_target == wall, "Đang phá tường thì không bỏ đi chỗ khác")
	raider.queue_free()

	# Sửa: chỉ tốn đá.
	wall.take_damage(150.0)
	var cost: Dictionary = base_manager.get_repair_cost(wall)
	_check(int(cost.get(&"stone", 0)) == 2 and not cost.has(&"wood"), "Tường mất 150 máu: sửa 2 đá, không tốn gỗ")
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
