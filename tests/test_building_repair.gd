extends SceneTree

# Sửa công trình bị hỏng bằng nguyên liệu (2026-12-20).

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
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
		node.global_position = Vector2(100, 100)

	base_manager.unlock_base_for_debug()
	inventory.add_item(&"wooden_plank", 20)
	inventory.add_item(&"processed_stone", 10)
	inventory.add_item(&"wood", 20)
	base_manager.set("is_build_mode", true)
	var camp_area := Rect2(base_manager.CAMP_CENTER - Vector2(150, 150), Vector2(300, 300))
	_check(base_manager.place_building(&"storage", _find_free_grid_in(base_manager, &"storage", camp_area)), "Xây Kho chứa")
	_check(base_manager.place_building(&"fence", _find_free_grid_in(base_manager, &"fence", camp_area)), "Xây hàng rào")
	base_manager.set("is_build_mode", false)
	await physics_frame
	var storage: BaseBuilding = null
	var fence: BaseBuilding = null
	for node in get_nodes_in_group("placed_buildings"):
		if node.building_type_id == &"storage":
			storage = node
		elif node.building_type_id == &"fence":
			fence = node

	# Giá theo máu đã mất.
	_check(base_manager.get_repair_cost(storage).is_empty(), "Công trình đầy máu không cần sửa")
	storage.take_damage(120.0)
	var cost: Dictionary = base_manager.get_repair_cost(storage)
	_check(int(cost.get(&"wood", 0)) == 3 and int(cost.get(&"stone", 0)) == 2, "Mất 120 máu: 3 gỗ + 2 đá")
	fence.take_damage(60.0)
	var fence_cost: Dictionary = base_manager.get_repair_cost(fence)
	_check(int(fence_cost.get(&"wood", 0)) == 2 and not fence_cost.has(&"stone"), "Rào mất 60 máu: chỉ 2 gỗ")

	# Thiếu đá: chữ nhắc báo thiếu, F vẫn mở kho như cũ.
	_set_count(inventory, &"stone", 0)
	player.global_position = storage.global_position + Vector2(0, storage.get_footprint().y * 0.5 + 8)
	fence.global_position += Vector2(400, 0) # đưa rào ra xa để Kho là công trình hỏng gần nhất
	await process_frame
	await process_frame
	_check(storage.get_repair_prompt_text().begins_with("Hỏng"), "Thiếu nguyên liệu thì chữ nhắc báo hỏng và giá sửa")
	_check(not base_manager._try_repair_nearby(), "Thiếu nguyên liệu thì F không sửa")
	_check(storage.current_health < storage.max_health, "Kho vẫn còn hỏng")

	# Đủ nguyên liệu: F sửa đầy máu, trừ đúng nguyên liệu.
	inventory.add_item(&"stone", 5)
	await process_frame
	await process_frame
	_check(storage.get_repair_prompt_text().begins_with("[F] Sửa"), "Đủ nguyên liệu thì chữ nhắc [F] Sửa")
	var wood_before := int(inventory.get_item_count(&"wood"))
	var event := InputEventKey.new()
	event.physical_keycode = KEY_F
	event.pressed = true
	base_manager._input(event)
	_check(is_equal_approx(storage.current_health, storage.max_health), "Bấm F sửa Kho đầy máu")
	_check(int(inventory.get_item_count(&"wood")) == wood_before - 3 and int(inventory.get_item_count(&"stone")) == 3, "Trừ 3 gỗ + 2 đá")
	_check(not base_manager.is_storage_interaction_open, "Lần bấm F để sửa không mở kho")
	await process_frame
	await process_frame
	_check(storage.get_repair_prompt_text() == "", "Sửa xong thì hết chữ nhắc sửa")

	# Rào hỏng ở gần thì sửa được bằng gỗ.
	player.global_position = fence.global_position + Vector2(0, 20)
	await process_frame
	await process_frame
	_check(base_manager._try_repair_nearby() and is_equal_approx(fence.current_health, fence.max_health), "Sửa rào bằng gỗ")
	_finish()

func _set_count(inventory: Node, item_id: StringName, amount: int) -> void:
	var have := int(inventory.get_item_count(item_id))
	if have > amount:
		inventory.remove_items_atomic({item_id: have - amount})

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
