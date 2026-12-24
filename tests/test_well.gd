extends SceneTree

# Giếng nước (2026-12-20, docs/CAN_CU.md): xây trong Trại, F uống nước hồi 30% máu cả đội,
# mỗi giếng chờ 120 giây giờ game; lần uống lưu bằng cờ WorldState.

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
	var base_manager := root.get_node("BaseManager")
	var inventory := root.get_node("InventoryManager")
	var world_state := root.get_node("WorldState")
	var clock := root.get_node("WorldClock")
	var player: Node2D = scene.get_node("Player")
	scene.get_node("BaseRaid").process_mode = Node.PROCESS_MODE_DISABLED
	var center: Vector2 = base_manager.CAMP_CENTER
	for enemy in get_nodes_in_group("enemies"):
		if (enemy as Node2D).global_position.distance_to(center) < 400.0:
			enemy.free()
	world_state.set_flag(base_manager.WELL_FLAG, {})

	var definition = base_manager.get_definition(&"well")
	_check(definition != null and definition.display_name == "Giếng nước", "Có định nghĩa công trình Giếng nước")
	_check(base_manager.get("_building_buttons").has(&"well"), "Giếng nước có trong danh sách xây")

	# Thiếu nguyên liệu thì không xây được; đủ thì xây, trừ 8 Đá + 2 Ván gỗ.
	base_manager.unlock_base_for_debug()
	player.global_position = center + Vector2(60, 0)
	var grid := Vector2i(((center + Vector2(-100, 70)) / 16.0).floor())
	for item_id in [&"stone", &"wooden_plank"]:
		var count := int(inventory.get_item_count(item_id))
		if count > 0:
			inventory.remove_item(item_id, count)
	base_manager._enter_build_mode()
	_check(not base_manager.place_building(&"well", grid), "Thiếu nguyên liệu thì không xây được")
	inventory.add_item(&"stone", 8)
	inventory.add_item(&"wooden_plank", 2)
	var placed: bool = base_manager.place_building(&"well", grid)
	base_manager._exit_build_mode()
	_check(placed and inventory.get_item_count(&"stone") == 0 and inventory.get_item_count(&"wooden_plank") == 0, "Xây Giếng nước tốn 8 Đá, 2 Ván gỗ")
	var well := _find_well()
	_check(well != null, "Giếng nước xuất hiện trong Trại")

	# Đứng cạnh: chữ nhắc uống nước.
	player.global_position = well.global_position + Vector2(0, well.get_footprint().y * 0.5 + 10)
	await _frames(3)
	_check(base_manager.is_player_near_building(well) and base_manager.building_status_text(well).begins_with("Uống nước"), "Đứng cạnh giếng: tình trạng dùng được")

	# Mất máu rồi bấm F: hồi 30% máu tối đa.
	var max_health := float(player.get("max_health"))
	player.set("current_health", max_health * 0.4)
	_press_f()
	await _frames(3)
	_check(is_equal_approx(float(player.get("current_health")), max_health * 0.7), "Bấm F hồi 30%% máu (%.1f/%.1f)" % [float(player.get("current_health")), max_health])
	_check(base_manager.well_cooldown_left(well) > 119.0, "Uống xong thì giếng chờ 120 giây")

	# Đang chờ: bấm lại không hồi.
	player.set("current_health", max_health * 0.4)
	_check(not base_manager.use_well(well) and is_equal_approx(float(player.get("current_health")), max_health * 0.4), "Đang chờ thì không hồi")
	await _frames(3)
	_check(base_manager.building_status_text(well).begins_with("Giếng đang đầy lại"), "Tình trạng báo giếng đang đầy lại")

	# Lưu/tải giữ thời gian chờ.
	var saved: Dictionary = world_state.to_dict()
	world_state.set_flag(base_manager.WELL_FLAG, {})
	_check(is_zero_approx(base_manager.well_cooldown_left(well)), "Xóa cờ thì giếng dùng được ngay (giả lập game mới)")
	world_state.load_from_dict(saved)
	_check(base_manager.well_cooldown_left(well) > 100.0, "Tải lại giữ thời gian chờ")

	# Hết 120 giây giờ game thì dùng lại được.
	clock.advance(121.0)
	_check(is_zero_approx(base_manager.well_cooldown_left(well)), "Qua 120 giây giờ game thì giếng đầy lại")
	_check(base_manager.use_well(well) and is_equal_approx(float(player.get("current_health")), max_health * 0.7), "Uống lại được, hồi 30%")
	_finish()

func _find_well() -> BaseBuilding:
	for node in get_nodes_in_group("placed_buildings"):
		if node.building_type_id == &"well" and not node.is_queued_for_deletion():
			return node
	return null

func _press_f() -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_F
		event.keycode = KEY_F
		event.pressed = pressed
		Input.parse_input_event(event)

func _frames(count: int) -> void:
	for _i in count:
		await process_frame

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
