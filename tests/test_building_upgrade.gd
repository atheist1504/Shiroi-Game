extends SceneTree

# Nâng cấp công trình (docs/CAN_CU.md): Kho chứa, tháp canh, rào, trạm khai thác tối đa cấp 3,
# trả vàng + nguyên liệu (thiếu thì không trừ gì); mỗi cấp +30% máu; Kho thêm 10 ô, tháp bắn mạnh
# và xa hơn, trạm chứa và tự sinh nhiều hơn; lưu/tải giữ cấp và đồ ở ô mới của Kho.
const TEST_SLOT := 88
const BUILDING_SCENE := preload("res://scenes/base_building.tscn")

var _passed := 0
var _total := 0
var base_manager: Node
var inventory: Node
var wallet: Node

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	await physics_frame
	base_manager = root.get_node("BaseManager")
	inventory = root.get_node("InventoryManager")
	wallet = root.get_node("WalletManager")
	var save_manager := root.get_node("SaveManager")
	var player: Node2D = scene.get_node("Player")
	scene.get_node("BaseRaid").process_mode = Node.PROCESS_MODE_DISABLED
	var center: Vector2 = base_manager.CAMP_CENTER
	for enemy in get_nodes_in_group("enemies"):
		if (enemy as Node2D).global_position.distance_to(center) < 400.0:
			enemy.free()
	base_manager.unlock_base_for_debug()
	player.global_position = center + Vector2(0, 150)

	var storage := _add(scene, &"storage", "test_storage", center + Vector2(-120, -60))
	var tower := _add(scene, &"watchtower", "test_tower", center + Vector2(-120, 60))
	var fence := _add(scene, &"fence", "test_fence", center + Vector2(100, -100))
	var camp := _add(scene, &"lumber_camp", "test_camp", center + Vector2(120, 60))
	await _frames(2)

	# Kho cấp 1: 30 ô. Không đủ vàng/nguyên liệu thì không nâng, không trừ gì.
	_check(storage.level == 1 and base_manager.get_storage_slot_count(storage.instance_id) == 30, "Kho chứa cấp 1 có 30 ô")
	_empty_gold()
	inventory.add_item(&"wooden_plank", 6)
	inventory.add_item(&"processed_stone", 3)
	_check(not base_manager.upgrade_building(storage) and storage.level == 1 and inventory.get_item_count(&"wooden_plank") == 6, "Thiếu vàng thì không nâng, giữ nguyên liệu")
	inventory.remove_item(&"wooden_plank", 6)
	inventory.remove_item(&"processed_stone", 3)
	wallet.add_gold(100)
	_check(not base_manager.upgrade_building(storage) and storage.level == 1 and int(wallet.get_gold()) == 100, "Thiếu nguyên liệu thì không nâng, giữ vàng")

	# Lên cấp 2: 100 vàng + 6 Ván gỗ + 3 Đá chế biến; 40 ô, máu 400 -> 520.
	inventory.add_item(&"wooden_plank", 6)
	inventory.add_item(&"processed_stone", 3)
	_check(base_manager.upgrade_building(storage) and storage.level == 2, "Kho chứa lên cấp 2")
	_check(int(wallet.get_gold()) == 0 and inventory.get_item_count(&"wooden_plank") == 0 and inventory.get_item_count(&"processed_stone") == 0, "Lên cấp 2 trừ 100 vàng, 6 Ván gỗ, 3 Đá chế biến")
	_check(base_manager.get_storage_slot_count(storage.instance_id) == 40, "Kho cấp 2 có 40 ô")
	_check(is_equal_approx(storage.max_health, 520.0) and is_equal_approx(storage.current_health, 520.0), "Máu Kho tăng 30%%: %.0f" % storage.max_health)

	# Lên cấp 3 rồi hết nâng.
	_pay_standard_level3()
	_check(base_manager.upgrade_building(storage) and storage.level == 3 and base_manager.get_storage_slot_count(storage.instance_id) == 50, "Kho chứa lên cấp 3, có 50 ô")
	_check(int(wallet.get_gold()) == 0 and inventory.get_item_count(&"basic_building_kit") == 0, "Lên cấp 3 trừ 250 vàng và nguyên liệu")
	wallet.add_gold(1000)
	_check(not base_manager.upgrade_building(storage) and storage.level == 3 and base_manager.get_upgrade_cost(storage).is_empty(), "Cấp 3 là tối đa")
	_empty_gold()
	# Đặt đồ vào ô thứ 46 để kiểm lưu/tải.
	var slots: Array = base_manager._get_or_create_storage_slots(storage.instance_id)
	slots[45] = {"item_id": &"wood", "amount": 7}

	# Bảng Kho: tiêu đề có cấp, 50 ô hiện, nút nâng cấp tắt khi tối đa.
	player.global_position = storage.global_position + Vector2(0, storage.get_footprint().y * 0.5 + 8)
	await _frames(2)
	_check(base_manager.open_storage_interaction(storage.instance_id), "Mở được bảng Kho")
	var visible_slots := 0
	for button in base_manager.get("_base_storage_slots"):
		if button.visible:
			visible_slots += 1
	var upgrade_button: Button = base_manager.get("_storage_upgrade_button")
	_check(visible_slots == 50 and upgrade_button.disabled and str(base_manager.get("_storage_title").text).contains("cấp 3"), "Bảng Kho hiện 50 ô, ghi cấp 3, nút nâng cấp tắt")
	base_manager.close_storage_interaction()

	# Tháp canh: sát thương 12 -> 16, tầm 160 -> 176; nâng qua nút trong bảng giao việc.
	_check(is_equal_approx(tower.get_tower_damage(), 12.0) and is_equal_approx(tower.get_tower_range(), 160.0), "Tháp cấp 1: 12 sát thương, tầm 160")
	wallet.add_gold(100)
	inventory.add_item(&"wooden_plank", 6)
	inventory.add_item(&"processed_stone", 3)
	base_manager.open_staff_panel(tower)
	var staff_panel: CanvasLayer = base_manager.get("_staff_panel")
	var staff_button := staff_panel.find_child("UpgradeButton", true, false) as Button
	_check(staff_button != null and not staff_button.disabled, "Bảng giao việc có nút Nâng cấp")
	if staff_button:
		staff_button.pressed.emit()
	staff_panel.call("close")
	_check(tower.level == 2 and is_equal_approx(tower.get_tower_damage(), 16.0) and is_equal_approx(tower.get_tower_range(), 176.0), "Tháp cấp 2: 16 sát thương, tầm 176")
	_check(str(base_manager.staff_summary(tower)).contains("cấp 2"), "Tình trạng tháp ghi cấp")

	# Trạm khai thác: kho 30 -> 45, tự sinh 1 -> 2 đơn vị mỗi 30 giây.
	_check(camp.get_station_capacity() == 30 and is_equal_approx(camp.get_production_rate(), 1.0 / 30.0), "Trạm cấp 1: kho 30, tự sinh 1/30 giây")
	wallet.add_gold(100)
	inventory.add_item(&"wooden_plank", 6)
	inventory.add_item(&"processed_stone", 3)
	_check(base_manager.upgrade_building(camp) and camp.get_station_capacity() == 45 and is_equal_approx(camp.get_production_rate(), 2.0 / 30.0), "Trạm cấp 2: kho 45, tự sinh 2/30 giây")
	_check(str(base_manager.staff_summary(camp)).contains("/45"), "Tình trạng trạm ghi kho /45")

	# Rào: F mở bảng công trình, nút Nâng cấp (20 vàng + 2 Ván gỗ), máu 150 -> 195.
	wallet.add_gold(20)
	inventory.add_item(&"wooden_plank", 2)
	player.global_position = fence.global_position + Vector2(0, fence.get_footprint().y * 0.5 + 8)
	await _frames(3)
	_press_f()
	await _frames(3)
	var building_panel: CanvasLayer = base_manager.get("_building_panel")
	_check(building_panel.visible and paused and building_panel.get_building() == fence and fence.level == 1, "F cạnh rào mở bảng công trình, chưa nâng")
	(building_panel.find_child("UpgradeButton", true, false) as Button).pressed.emit()
	building_panel.close()
	await _frames(2)
	_check(fence.level == 2 and int(wallet.get_gold()) == 0 and inventory.get_item_count(&"wooden_plank") == 0, "Nút Nâng cấp đưa rào lên cấp 2, trừ 20 vàng + 2 Ván gỗ")
	_check(is_equal_approx(fence.max_health, 195.0), "Máu rào 150 -> 195")

	# Máu đang mất vẫn giữ khi lưu/tải; cấp và ô Kho mới giữ nguyên.
	tower.take_damage(100.0)
	var tower_health: float = tower.current_health
	player.global_position = center + Vector2(0, 150)
	save_manager.set("is_busy", false)
	save_manager.set("_last_op_tick", 0)
	_check(bool(save_manager.save_game(TEST_SLOT)), "Lưu game")
	save_manager.set("is_busy", false)
	save_manager.set("_last_op_tick", 0)
	_check(bool(save_manager.load_game(TEST_SLOT)), "Tải game")
	await _frames(2)
	var loaded_storage := _find(&"test_storage")
	var loaded_tower := _find(&"test_tower")
	_check(loaded_storage and loaded_storage.level == 3 and base_manager.get_storage_slot_count(loaded_storage.instance_id) == 50, "Tải lại: Kho cấp 3, 50 ô")
	var loaded_slots: Array = base_manager.get_storage_contents(&"test_storage")
	_check(loaded_slots.size() == 50 and loaded_slots[45]["item_id"] == &"wood" and int(loaded_slots[45]["amount"]) == 7, "Tải lại: đồ ở ô 46 còn nguyên")
	_check(loaded_tower and loaded_tower.level == 2 and is_equal_approx(loaded_tower.max_health, 455.0) and is_equal_approx(loaded_tower.current_health, tower_health), "Tải lại: tháp cấp 2, máu %.0f/%.0f" % [loaded_tower.current_health if loaded_tower else 0.0, loaded_tower.max_health if loaded_tower else 0.0])
	_check(_find(&"test_fence").level == 2 and _find(&"test_camp").level == 2, "Tải lại: rào và trạm giữ cấp 2")
	# Save cũ: Kho 30 ô vẫn hợp lệ; ghi quá số ô của cấp thì bị từ chối.
	_check(base_manager._validate_storage_slots({"schema_version": 1, "max_slots": 30, "slots": []}, 30), "Save cũ Kho 30 ô hợp lệ")
	_check(not base_manager._validate_storage_slots({"schema_version": 1, "max_slots": 50, "slots": []}, 30), "Kho cấp 1 không nhận dữ liệu 50 ô")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(str(save_manager.call("get_save_path", TEST_SLOT))))
	print("Building upgrade checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)

func _add(scene: Node, type_id: StringName, id: String, world_pos: Vector2) -> BaseBuilding:
	var building := BUILDING_SCENE.instantiate() as BaseBuilding
	building.configure(base_manager.get_definition(type_id), StringName(id), base_manager.BASE_ID, Vector2i((world_pos / 16.0).floor()), false)
	scene.add_child(building)
	return building

func _find(id: StringName) -> BaseBuilding:
	for node in get_nodes_in_group("placed_buildings"):
		if node.instance_id == id and not node.is_queued_for_deletion():
			return node
	return null

func _empty_gold() -> void:
	var gold := int(wallet.get_gold())
	if gold > 0:
		wallet.spend_gold(gold)

func _pay_standard_level3() -> void:
	wallet.add_gold(250)
	inventory.add_item(&"wooden_plank", 10)
	inventory.add_item(&"processed_stone", 6)
	inventory.add_item(&"basic_building_kit", 1)

func _press_f() -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_F
		event.keycode = KEY_F
		event.pressed = pressed
		Input.parse_input_event(event)

func _frames(count: int) -> void:
	for i in count:
		await process_frame

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: " + description)
	else:
		printerr("FAIL: " + description)
