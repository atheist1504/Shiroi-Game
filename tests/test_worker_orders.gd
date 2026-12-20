extends SceneTree

# (2026-12-20) Đơn đặt thợ: Thợ rèn/Dược sư nhận đơn, lấy nguyên liệu Kho chứa trước rồi túi,
# làm 60 giây mỗi món khi đang được giao việc, xong gửi vào Kho chứa; lưu/tải giữ hàng đợi.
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
	scene.get_node("Player").process_mode = Node.PROCESS_MODE_DISABLED
	var inventory := root.get_node("InventoryManager")
	var base_manager := root.get_node("BaseManager")
	var workers: Node = scene.get_node("WorkerManager")
	workers.set_process(false)

	_check(workers.order_job_for(&"weapon_sword_1") == &"blacksmith" and workers.order_job_for(&"gold_bar") == &"blacksmith", "Vũ khí và Vàng khối là việc của Thợ rèn")
	_check(workers.order_job_for(&"small_health_potion") == &"alchemist" and workers.order_job_for(&"wooden_plank") == &"", "Bình thuốc là của Dược sư; Ván gỗ không đặt được")

	inventory.load_from_dict({"slots": []})
	inventory.add_item(&"herb", 3)
	inventory.add_item(&"slime_gel", 1)
	_check(not workers.check_order(&"small_health_potion")["ok"], "Chưa có Dược sư làm ở căn cứ thì không nhận đơn")

	var worker = load("res://scripts/worker_manager.gd").Worker.new()
	worker.character_id = &"gacha_char_02"
	worker.job = &"alchemist"
	worker.assigned_id = &"herb_garden_1"
	workers.get("_workers")[&"gacha_char_02"] = worker
	_check(workers.check_order(&"small_health_potion")["ok"], "Dược sư đang làm: đủ nguyên liệu trong túi thì đặt được")

	# Kho chứa giữ 2 thảo dược: lấy kho trước, túi bù 1.
	var storage := _place_storage(base_manager, scene)
	_check(storage != null, "Đặt được một Kho chứa để thử")
	var storage_id := StringName(str(storage.get("instance_id")))
	_check(base_manager.deposit_npc_cargo(storage_id, {&"herb": 2}) and base_manager.count_in_storages(&"herb") == 2, "Kho chứa có 2 thảo dược")
	_check(workers.place_order(&"small_health_potion"), "Đặt đơn Bình hồi phục nhỏ")
	_check(base_manager.count_in_storages(&"herb") == 0 and inventory.get_item_count(&"herb") == 2 and inventory.get_item_count(&"slime_gel") == 0, "Lấy 2 thảo dược trong kho, 1 trong túi, gel trong túi")
	_check(workers.get_orders(&"alchemist").size() == 1, "Hàng đợi Dược sư có 1 đơn")

	workers.call("_tick_orders", 30.0)
	_check(base_manager.count_in_storages(&"small_health_potion") == 0 and is_equal_approx(float(workers.get_orders(&"alchemist")[0]["progress"]), 30.0), "30 giây: chưa xong")
	worker.assigned_id = &""
	workers.call("_tick_orders", 60.0)
	_check(is_equal_approx(float(workers.get_orders(&"alchemist")[0]["progress"]), 30.0), "Dược sư nghỉ việc thì đơn dừng")
	worker.assigned_id = &"herb_garden_1"

	# Lưu giữa chừng rồi tải lại.
	var saved: Dictionary = workers.to_dict()
	workers.get("_orders")[&"alchemist"] = []
	workers.get("_workers").erase(&"gacha_char_02")
	_check(workers.validate_save_data(saved), "Save có hàng đợi hợp lệ")
	workers.load_from_dict(saved)
	workers.get("_workers")[&"gacha_char_02"] = worker
	_check(workers.get_orders(&"alchemist").size() == 1 and is_equal_approx(float(workers.get_orders(&"alchemist")[0]["progress"]), 30.0), "Tải lại giữ đơn và tiến độ 30 giây")
	var old_save: Dictionary = saved.duplicate(true)
	old_save.erase("orders")
	_check(workers.validate_save_data(old_save), "Save cũ không có đơn vẫn hợp lệ")
	var bad: Dictionary = saved.duplicate(true)
	bad["orders"] = {"alchemist": [{"recipe": "weapon_sword_1", "progress": 0.0}]}
	_check(not workers.validate_save_data(bad), "Save gán vũ khí cho Dược sư bị từ chối")

	workers.call("_tick_orders", 30.0)
	_check(base_manager.count_in_storages(&"small_health_potion") == 1 and workers.get_orders(&"alchemist").is_empty(), "Đủ 60 giây: bình vào Kho chứa, hết đơn")

	# Tối đa 5 đơn.
	inventory.add_item(&"herb", 30)
	inventory.add_item(&"slime_gel", 10)
	for _i in workers.MAX_ORDERS:
		workers.place_order(&"small_health_potion")
	_check(workers.get_orders(&"alchemist").size() == workers.MAX_ORDERS and not workers.check_order(&"small_health_potion")["ok"], "Nhận tối đa 5 đơn")

	# Không có Kho chứa thì vào túi.
	storage.remove_from_group("placed_buildings")
	var potions_before: int = inventory.get_item_count(&"small_health_potion")
	workers.call("_tick_orders", 60.0)
	_check(inventory.get_item_count(&"small_health_potion") == potions_before + 1, "Không có Kho chứa: món xong vào túi")

	workers.get("_orders")[&"alchemist"] = []
	workers.get("_workers").erase(&"gacha_char_02")
	_finish()

func _place_storage(base_manager: Node, scene: Node) -> Node:
	var inventory := root.get_node("InventoryManager")
	base_manager.unlock_base_for_debug()
	inventory.add_item(&"wooden_plank", 20)
	inventory.add_item(&"processed_stone", 10)
	base_manager.set("is_build_mode", true)
	var area := Rect2(base_manager.CAMP_CENTER - Vector2(150, 150), Vector2(300, 300))
	var start := Vector2i((area.position / 16.0).ceil())
	var size := Vector2i((area.size / 16.0).floor())
	var grid := start
	for y in range(0, size.y, 2):
		for x in range(0, size.x, 2):
			if str(base_manager._get_placement_block_reason(&"storage", start + Vector2i(x, y))).is_empty():
				grid = start + Vector2i(x, y)
				break
		if grid != start:
			break
	base_manager.place_building(&"storage", grid)
	base_manager.set("is_build_mode", false)
	inventory.remove_item(&"wooden_plank", inventory.get_item_count(&"wooden_plank"))
	inventory.remove_item(&"processed_stone", inventory.get_item_count(&"processed_stone"))
	for building in root.get_tree().get_nodes_in_group("placed_buildings"):
		if StringName(str(building.get("building_type_id"))) == &"storage":
			return building
	return null

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: ", description)
	else:
		print("FAIL: ", description)

func _finish() -> void:
	print("Worker order checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)
