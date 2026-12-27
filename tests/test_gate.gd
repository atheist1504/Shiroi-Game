extends SceneTree

# Cổng (2026-12-20, docs/CAN_CU.md): người chơi và dân làng đi qua, quái bị chặn; quái đột kích
# không nhắm cổng nhưng bị chặn thì phá; nối sát rào/tường; lưới đường dân làng coi cổng là lối đi.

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
	var player: CharacterBody2D = scene.get_node("Player")
	# Tắt xử lý nhưng giữ trong không gian vật lý để test_move còn đúng.
	player.disable_mode = CollisionObject2D.DISABLE_MODE_KEEP_ACTIVE
	player.process_mode = Node.PROCESS_MODE_DISABLED
	scene.get_node("BaseRaid").process_mode = Node.PROCESS_MODE_DISABLED
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
		node.global_position = Vector2(100, 100)
	player.global_position = base_manager.CAMP_CENTER + Vector2(0, -200)

	var definition = base_manager.get_definition(&"gate")
	_check(definition != null and definition.display_name == "Cổng", "Có định nghĩa công trình Cổng")
	_check(base_manager.get("_building_buttons").has(&"gate"), "Cổng có trong danh sách xây")

	base_manager.unlock_base_for_debug()
	_set_count(inventory, &"wooden_plank", 0)
	_set_count(inventory, &"processed_stone", 0)
	base_manager.set("is_build_mode", true)
	var camp_area := Rect2(base_manager.CAMP_CENTER - Vector2(150, 150), Vector2(300, 300))
	var grid := _find_free_grid_in(base_manager, &"gate", camp_area)
	_check(not base_manager.place_building(&"gate", grid), "Thiếu nguyên liệu thì không xây được")
	inventory.add_item(&"wooden_plank", 3)
	inventory.add_item(&"processed_stone", 1)
	_check(base_manager.place_building(&"gate", grid) and inventory.get_item_count(&"wooden_plank") == 0 and inventory.get_item_count(&"processed_stone") == 0, "Xây Cổng tốn 3 Ván gỗ + 1 Đá chế biến")
	_check(not str(base_manager._get_placement_block_reason(&"stone_wall", grid + Vector2i(2, 0))).contains("Quá sát"), "Tường đá nối sát cổng được")
	_check(not str(base_manager._get_placement_block_reason(&"fence", grid + Vector2i(-2, 0))).contains("Quá sát"), "Hàng rào nối sát cổng được")
	inventory.add_item(&"wooden_plank", 20)
	inventory.add_item(&"processed_stone", 10)
	_check(base_manager.place_building(&"storage", _find_free_grid_in(base_manager, &"storage", camp_area)), "Xây Kho chứa để làm mục tiêu")
	base_manager.set("is_build_mode", false)
	await physics_frame
	var gate: BaseBuilding = null
	for node in get_nodes_in_group("placed_buildings"):
		if node.building_type_id == &"gate":
			gate = node
	_check(gate != null and is_equal_approx(gate.max_health, 300.0), "Cổng có 300 máu")
	_check(gate.collision_layer == BaseBuilding.GATE_COLLISION_LAYER and (gate.collision_layer & 1) == 0, "Cổng ở lớp va chạm riêng, không ở lớp 1")

	# Người chơi đi xuyên qua cổng (dịch chuyển thử bằng test_move, không cần chạy vật lý người chơi).
	var down := Vector2(0, 40)
	player.global_position = gate.global_position + Vector2(0, -20)
	await physics_frame
	_check(not player.test_move(player.global_transform, down), "Người chơi đi xuyên qua cổng")

	var slime_scene := load("res://slime.tscn") as PackedScene
	var raider := slime_scene.instantiate() as CharacterBody2D
	raider.disable_mode = CollisionObject2D.DISABLE_MODE_KEEP_ACTIVE
	scene.add_child(raider)
	raider.process_mode = Node.PROCESS_MODE_DISABLED
	raider.global_position = gate.global_position + Vector2(0, -20)
	await physics_frame
	_check(raider.get_collision_mask_value(5), "Quái va chạm với lớp của cổng")
	_check(raider.test_move(raider.global_transform, down), "Quái bị cổng chặn")

	# Dân làng: cùng mặt nạ 1 như người chở hàng, đi xuyên cổng.
	var npc := (load("res://scenes/autonomous_test_npc.tscn") as PackedScene).instantiate() as CharacterBody2D
	npc.disable_mode = CollisionObject2D.DISABLE_MODE_KEEP_ACTIVE
	scene.add_child(npc)
	npc.process_mode = Node.PROCESS_MODE_DISABLED
	npc.global_position = gate.global_position + Vector2(0, -20)
	await physics_frame
	_check(not npc.test_move(npc.global_transform, down), "Dân làng đi xuyên qua cổng")

	# (2026-12-27) Nhà ở, hàng rào: người chơi và dân làng đi xuyên, quái bị chặn; Kho vẫn cản người.
	for type_id: StringName in [&"house", &"fence"]:
		var solid := BaseBuilding.new()
		var solid_shape := CollisionShape2D.new()
		solid_shape.name = "CollisionShape2D"
		solid_shape.shape = RectangleShape2D.new()
		solid.add_child(solid_shape)
		solid.configure(base_manager.get_definition(type_id), &"enemy_only_test", base_manager.BASE_ID, Vector2i(20, 45))
		scene.add_child(solid)
		var above := solid.global_position + Vector2(0, -solid.get_footprint().y * 0.5 - 14)
		var through := Vector2(0, solid.get_footprint().y + 10)
		for body: CharacterBody2D in [player, npc, raider]:
			body.global_position = above
		await physics_frame
		_check(not player.test_move(player.global_transform, through) and not npc.test_move(npc.global_transform, through), "Người đi xuyên %s" % type_id)
		_check(raider.test_move(raider.global_transform, through), "Quái bị %s chặn" % type_id)
		solid.free()

	# Hình cổng mở khi người chơi/dân làng ở gần, quái ở gần thì vẫn đóng.
	player.global_position = gate.global_position + Vector2(0, -60)
	npc.global_position = gate.global_position + Vector2(0, -80)
	raider.global_position = gate.global_position + Vector2(0, -12)
	gate._update_gate()
	_check(not gate.is_gate_open(), "Chỉ có quái ở gần thì cổng đóng")
	player.global_position = gate.global_position + Vector2(0, -12)
	gate._update_gate()
	_check(gate.is_gate_open(), "Người chơi ở gần thì cổng mở")
	player.global_position = gate.global_position + Vector2(0, -60)
	npc.global_position = gate.global_position + Vector2(0, 12)
	gate._update_gate()
	_check(gate.is_gate_open(), "Dân làng ở gần thì cổng mở")
	npc.global_position = gate.global_position + Vector2(0, -80)
	gate._update_gate()
	_check(not gate.is_gate_open(), "Mọi người đi xa thì cổng đóng lại")

	# Lưới đường dân làng (dò lớp 1) không coi cổng là vật cản.
	var npc_manager := scene.get_node_or_null("NPCManager")
	if npc_manager:
		npc_manager.refresh_navigation()
	var world_astar = npc_manager.get("_world_astar") if npc_manager else null
	if world_astar:
		var cell := Vector2i((gate.global_position / 16.0).floor())
		_check(world_astar.is_in_boundsv(cell) and not world_astar.is_point_solid(cell), "Lưới đường coi ô cổng là lối đi")
	else:
		_check(false, "Có lưới đường của NPCManager để kiểm")

	# Quái đột kích: không chọn cổng làm mục tiêu; đang phá cổng thì phá tới sập.
	raider.enable_raid_mode()
	_check(raider._find_nearest_building() != gate and raider._find_nearest_building() != null, "Quái đột kích không chọn cổng làm mục tiêu")
	raider._raid_target = gate
	raider._raid_retarget_timer = 0.0
	raider._process_raid()
	_check(raider._raid_target == gate, "Đang phá cổng thì không bỏ đi chỗ khác")
	raider.queue_free()
	npc.queue_free()

	gate.repair_full()
	gate.take_damage(100.0)
	var cost: Dictionary = base_manager.get_repair_cost(gate)
	_check(int(cost.get(&"wood", 0)) == 2 and int(cost.get(&"stone", 0)) == 1, "Cổng mất 100 máu: sửa 2 gỗ + 1 đá")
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
