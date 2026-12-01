extends SceneTree

# Giao việc ở tháp canh (docs/CAN_CU.md): F mở bảng, đưa Lính canh vào thì ẩn đi và tháp bắn;
# rút ra hoặc tháp bị phá thì hiện lại; save giữ việc giao.
const TEST_SLOT := 93
const GUARD := &"gacha_char_05"
const MINER := &"gacha_char_04"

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
	var wallet := root.get_node("WalletManager")
	var save_manager := root.get_node("SaveManager")
	var player: Node2D = scene.get_node("Player")
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
		node.global_position = Vector2(100, 100)
	scene.get_node("BaseRaid").process_mode = Node.PROCESS_MODE_DISABLED
	root.get_node("GachaManager").debug_unlock_all()
	workers.sync_workers()
	var all_hidden := true
	for character_id in workers.get_worker_ids():
		all_hidden = all_hidden and not workers.get_worker_body(character_id).visible
	_check(workers.get_worker_ids().size() == 5 and all_hidden, "Thợ chưa giao việc đều ẩn, không đứng ở Trại")

	# Xây tháp canh trong Trại.
	base_manager.unlock_base_for_debug()
	inventory.add_item(&"wooden_plank", 60)
	inventory.add_item(&"processed_stone", 30)
	inventory.add_item(&"basic_building_kit", 2)
	var center: Vector2 = base_manager.CAMP_CENTER
	player.global_position = center + Vector2(60, 0)
	for enemy in get_nodes_in_group("enemies"):
		if (enemy as Node2D).global_position.distance_to(center) < 320.0:
			enemy.free()
	base_manager._enter_build_mode()
	var placed: bool = base_manager.place_building(&"watchtower", Vector2i(((center + Vector2(110, -60)) / 16.0).floor()))
	base_manager._exit_build_mode()
	_check(placed, "Xây được tháp canh trong Trại")
	await physics_frame
	await physics_frame
	npc_manager.call("refresh_navigation")
	var tower: BaseBuilding = null
	for node in get_nodes_in_group("placed_buildings"):
		if node.building_type_id == &"watchtower":
			tower = node
	_check(tower != null and tower.is_staffable() and not tower.is_manned(), "Tháp mới xây chưa có người canh")

	# Bảng giao việc mở bằng F khi đứng cạnh tháp.
	player.global_position = tower.global_position + Vector2(0, tower.get_footprint().y * 0.5 + 10)
	await physics_frame
	var panel: CanvasLayer = base_manager.get("_staff_panel")
	_press_f()
	await _frames(3)
	_check(panel.visible and paused, "F cạnh tháp mở bảng giao việc, game tạm dừng")
	_check(panel.find_child("Worker_%s" % str(GUARD), true, false) != null, "Bảng liệt kê Lính canh")
	_check(panel.find_child("Worker_%s" % str(MINER), true, false) == null, "Bảng không liệt kê người khác nghề")
	wallet.add_gold(100)
	var gold_before := int(wallet.get_gold())
	(panel.find_child("HireButton", true, false) as Button).pressed.emit()
	await _frames(2)
	_check(tower.hired == 1 and int(wallet.get_gold()) == gold_before - 50 and tower.is_manned(), "Thuê NPC canh tháp 50 vàng, tháp có người")
	(panel.find_child("Worker_%s" % str(GUARD), true, false) as Button).pressed.emit()
	await _frames(2)
	_check(workers.get_assignment(GUARD) == tower.instance_id and workers.get_worker_body(GUARD).visible, "Đưa Lính canh vào tháp: hiện ra để đi tới tháp")
	_press_f()
	await _frames(3)
	_check(not panel.visible and not paused, "F lần nữa đóng bảng, game chạy tiếp")

	# Lính canh đi tới tháp rồi vào trong.
	var guard_body: Node2D = workers.get_worker_body(GUARD)
	guard_body.set("move_speed", 200.0)
	await _wait_until(func() -> bool: return bool(workers.is_inside_building(GUARD)), 900)
	_check(workers.is_inside_building(GUARD) and not guard_body.visible and workers.count_station_workers(tower.instance_id) == 1, "Lính canh vào trong tháp và ẩn đi")
	tower.hired = 0
	_check(tower.is_manned(), "Chỉ có Lính canh thì tháp vẫn có người canh")

	# Lưu rồi tải: vẫn ở trong tháp.
	player.global_position = base_manager.CAMP_CENTER + Vector2(0, 120)
	save_manager.set("is_busy", false)
	save_manager.set("_last_op_tick", 0)
	_check(bool(save_manager.save_game(TEST_SLOT)), "Lưu game")
	workers.unassign(GUARD)
	save_manager.set("is_busy", false)
	save_manager.set("_last_op_tick", 0)
	_check(bool(save_manager.load_game(TEST_SLOT)), "Tải game")
	_check(workers.get_assignment(GUARD) != &"", "Tải lại vẫn nhớ Lính canh được giao vào tháp")
	for node in get_nodes_in_group("placed_buildings"):
		if node.building_type_id == &"watchtower":
			tower = node
	npc_manager.call("refresh_navigation")
	workers.get_worker_body(GUARD).set("move_speed", 200.0)
	await _wait_until(func() -> bool: return bool(workers.is_inside_building(GUARD)), 900)
	_check(workers.is_inside_building(GUARD) and not workers.get_worker_body(GUARD).visible, "Sau khi tải, Lính canh lại vào trong tháp")

	# Rút ra thì hiện lại.
	_check(workers.unassign(GUARD) and not workers.get_worker_body(GUARD).visible and not workers.is_inside_building(GUARD), "Rút Lính canh ra thì về chờ việc (ẩn)")
	_check(not tower.is_manned(), "Không còn ai thì tháp trống")

	# Tháp bị phá: người trong tháp ra ngoài, bỏ giao việc.
	workers.assign(GUARD, tower)
	await _wait_until(func() -> bool: return bool(workers.is_inside_building(GUARD)), 900)
	tower.take_damage(99999.0)
	await _frames(5)
	_check(workers.get_assignment(GUARD) == &"" and not workers.get_worker_body(GUARD).visible, "Tháp bị phá thì Lính canh hết giao việc, về chờ (ẩn)")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(str(save_manager.call("get_save_path", TEST_SLOT))))
	print("Staffing checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)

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

func _wait_until(condition: Callable, max_frames: int) -> void:
	for _i in max_frames:
		if condition.call():
			return
		await physics_frame

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: " + description)
	else:
		printerr("FAIL: " + description)
