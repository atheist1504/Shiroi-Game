extends SceneTree

# (2026-12-22) Xoay và dời công trình trong chế độ G: R xoay rào/tường/cổng thành dọc (ô nền 1×2), công
# trình khác lật hình (ô nền giữ); bấm vào công trình đã xây để nhấc lên, đặt chỗ mới không tốn nguyên liệu,
# hủy thì về chỗ cũ; hướng lưu trong save.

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
	player.disable_mode = CollisionObject2D.DISABLE_MODE_KEEP_ACTIVE
	player.process_mode = Node.PROCESS_MODE_DISABLED
	scene.get_node("BaseRaid").process_mode = Node.PROCESS_MODE_DISABLED
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
		node.global_position = Vector2(100, 100)
	player.global_position = base_manager.CAMP_CENTER + Vector2(0, -200)
	base_manager.unlock_base_for_debug()
	inventory.add_item(&"wooden_plank", 40)
	inventory.add_item(&"processed_stone", 20)
	base_manager.call("_enter_build_mode")
	var camp_area := Rect2(base_manager.CAMP_CENTER - Vector2(150, 150), Vector2(300, 300))

	# Xoay khi đặt: phím R đổi hướng hình xem trước.
	base_manager.select_building(&"stone_wall")
	var preview: BaseBuilding = base_manager.get("_preview")
	_check(preview.get_footprint() == Vector2(32, 16), "Tường đá ngang: ô nền 32×16")
	base_manager.rotate_placement()
	_check(bool(base_manager.get("_turned")) and preview.turned and preview.get_footprint() == Vector2(16, 32), "R: tường xoay dọc, ô nền 16×32")
	var wall_grid := _find_free_grid_in(base_manager, &"stone_wall", camp_area, true)
	_check(base_manager.place_building(&"stone_wall", wall_grid, true), "Xây tường dọc")
	var wall := _find(&"stone_wall")
	_check(wall != null and wall.turned and wall.get_footprint() == Vector2(16, 32), "Tường đã xây giữ hướng dọc")
	var col := wall.get_node("CollisionShape2D") as CollisionShape2D
	_check((col.shape as RectangleShape2D).size.y > (col.shape as RectangleShape2D).size.x, "Va chạm tường dọc cao hơn rộng")
	base_manager.rotate_placement()
	base_manager.call("_cancel_placement")

	# Công trình khác: xoay chỉ lật hình, ô nền giữ nguyên.
	base_manager.select_building(&"storage")
	base_manager.rotate_placement()
	preview = base_manager.get("_preview")
	_check(preview.turned and preview.get_footprint() == Vector2(48, 32), "Kho xoay: lật hình, ô nền vẫn 48×32")
	var storage_grid := _find_free_grid_in(base_manager, &"storage", camp_area, true)
	_check(base_manager.place_building(&"storage", storage_grid, true), "Xây kho đã lật")
	base_manager.call("_cancel_placement")
	await physics_frame

	# Dời: nhấc kho lên, đặt chỗ mới, không tốn nguyên liệu, giữ cấp và máu.
	var storage := _find(&"storage")
	storage.set_level(2)
	storage.take_damage(30.0)
	var health_before := storage.current_health
	var planks := int(inventory.get_item_count(&"wooden_plank"))
	_check(base_manager.building_at(storage.global_position) == storage, "Bấm vào giữa kho thì chọn đúng kho")
	_check(base_manager.start_move(storage) and not storage.visible, "Nhấc kho lên: kho ẩn, đang cầm")
	await physics_frame
	var target := _find_free_grid_in(base_manager, &"storage", camp_area, true, storage)
	_check(target != storage.grid_position and str(base_manager._get_placement_block_reason(&"storage", target, true, storage)).is_empty(), "Có chỗ trống khác để dời")
	_check(str(base_manager._get_placement_block_reason(&"storage", storage_grid, true, storage)).is_empty(), "Chỗ cũ không tự chặn khi đang dời")
	base_manager.rotate_placement()
	_check(base_manager.finish_move(target), "Đặt kho ở chỗ mới")
	_check(storage.visible and storage.grid_position == target and storage.position == Vector2(target) * 16.0, "Kho hiện ở chỗ mới")
	_check(not storage.turned, "R khi dời đổi hướng kho")
	_check(storage.level == 2 and is_equal_approx(storage.current_health, health_before), "Dời giữ cấp và máu")
	_check(int(inventory.get_item_count(&"wooden_plank")) == planks, "Dời không tốn nguyên liệu")
	_check(base_manager.get("_moving") == null and base_manager.get("_preview") == null, "Dời xong thì không còn cầm gì")
	await physics_frame
	await physics_frame
	_check(not (storage.get_node("CollisionShape2D") as CollisionShape2D).disabled, "Kho có va chạm lại sau khi dời")

	# Hủy dời: chuột phải trả về chỗ cũ.
	_check(base_manager.start_move(storage), "Nhấc kho lần nữa")
	base_manager.call("_cancel_placement")
	_check(storage.visible and storage.grid_position == target and base_manager.get("_moving") == null, "Hủy thì kho về chỗ cũ")
	# Thoát chế độ G khi đang cầm cũng trả về.
	base_manager.start_move(storage)
	base_manager.call("_exit_build_mode")
	_check(storage.visible and storage.grid_position == target, "Thoát G khi đang dời: kho về chỗ cũ")

	# Lưu / tải giữ hướng.
	var data: Dictionary = base_manager.to_dict()
	_check(base_manager.load_from_dict(data), "Tải lại dữ liệu công trình")
	await process_frame
	wall = _find(&"stone_wall")
	_check(wall != null and wall.turned and wall.get_footprint() == Vector2(16, 32), "Tải lại: tường vẫn dọc")
	var old_entry := {"instance_id": "old_1", "building_type_id": "fence", "base_id": str(base_manager.BASE_ID), "grid_x": 0, "grid_y": 0, "health": 100.0, "level": 1}
	_check(base_manager.validate_save_data({"schema_version": 2, "buildings": [old_entry]}), "Save cũ không có khóa turned vẫn hợp lệ")
	_finish()

func _find(type_id: StringName) -> BaseBuilding:
	for node in get_nodes_in_group("placed_buildings"):
		if node is BaseBuilding and node.building_type_id == type_id and not node.is_queued_for_deletion():
			return node
	return null

func _find_free_grid_in(base_manager: Node, type_id: StringName, area: Rect2, turned: bool, ignore: Node = null) -> Vector2i:
	var start := Vector2i((area.position / 16.0).ceil())
	var size := Vector2i((area.size / 16.0).floor())
	for y in range(0, size.y, 2):
		for x in range(0, size.x, 2):
			var grid := start + Vector2i(x, y)
			if ignore and grid == (ignore as BaseBuilding).grid_position:
				continue
			if str(base_manager._get_placement_block_reason(type_id, grid, turned, ignore)).is_empty():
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
