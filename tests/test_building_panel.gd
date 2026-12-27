extends SceneTree

# (2026-12-22) Bảng công trình (scripts/building_panel.gd): nhấp chuột trái vào công trình thì mở, có quái gần thì
# không; hiện chỉ số, giá, nút nâng cấp / dùng / sửa. Công trình không còn chữ nổi.
var _passed := 0
var _total := 0
var base_manager: Node

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await _frames(3)
	var title := scene.get_node_or_null("TitleMenu")
	if title and title.visible:
		title.call("_close", &"new")
	paused = false
	scene.get_node("FirstNight").call("skip_night")
	await _frames(5)
	if scene.get_node("NarrativeUI").visible:
		scene.get_node("NarrativeUI").call("finish")
	scene.get_node("BaseRaid").process_mode = Node.PROCESS_MODE_DISABLED
	base_manager = root.get_node("BaseManager")
	var inventory := root.get_node("InventoryManager")
	var wallet := root.get_node("WalletManager")
	var panel: CanvasLayer = base_manager.get("_building_panel")
	var player: Node2D = scene.get_node("Player")
	var center: Vector2 = base_manager.CAMP_CENTER
	for enemy in get_nodes_in_group("enemies"):
		if (enemy as Node2D).global_position.distance_to(center) < 500.0:
			enemy.free()
	base_manager.unlock_base_for_debug()
	player.global_position = center + Vector2(0, 60)
	for type_id in base_manager.BUILDING_DEFINITIONS:
		_check(panel.get_art(type_id) != null, "Có hình cho %s" % type_id)
	# (2026-12-27) Mọi công trình: người đi xuyên, quái bị chặn, che người thì mờ.
	var slime: CharacterBody2D = (load("res://slime.tscn") as PackedScene).instantiate()
	scene.add_child(slime)
	slime.set_physics_process(false)
	slime.global_position = center + Vector2(0, -300)
	for type_id in base_manager.BUILDING_DEFINITIONS:
		var sample := _add(scene, type_id, center + Vector2(0, -20))
		await physics_frame
		await physics_frame
		var from := Transform2D(0, sample.global_position + Vector2(0, 50))
		player.global_position = sample.global_position
		_check(not (player as CharacterBody2D).test_move(from, Vector2(0, -100)) and slime.test_move(from, Vector2(0, -100)) and sample._hides_player(), "%s: người đi xuyên, quái bị chặn, che người thì mờ" % type_id)
		sample.free()
	slime.free()
	player.global_position = center + Vector2(0, 60)
	var tower := _add(scene, &"watchtower", center + Vector2(-90, 0))
	var wall := _add(scene, &"stone_wall", center + Vector2(90, 0))
	var well := _add(scene, &"well", center + Vector2(0, 90))
	await _frames(30)
	_check(tower.find_children("*", "Label", true, false).is_empty(), "Tháp canh không có chữ nổi")

	# Nhấp vào phần mái (nằm ngoài ô nền) vẫn trúng.
	await _click(tower.global_position + Vector2(0, -30))
	_check(panel.visible and paused and panel.get_building() == tower, "Nhấp vào tháp mở bảng, game tạm dừng")
	var upgrade := panel.find_child("UpgradeButton", true, false) as Button
	_check(upgrade != null and upgrade.disabled, "Thiếu nguyên liệu: nút Nâng cấp tắt")
	wallet.add_gold(100)
	inventory.add_item(&"wooden_plank", 6)
	inventory.add_item(&"processed_stone", 3)
	panel.refresh()
	upgrade = panel.find_child("UpgradeButton", true, false) as Button
	_check(not upgrade.disabled, "Đủ thì nút Nâng cấp bật")
	upgrade.pressed.emit()
	_check(tower.level == 2 and panel.visible, "Bấm Nâng cấp: tháp lên cấp 2, bảng vẫn mở")
	_check((panel.find_child("UseButton", true, false) as Button).disabled, "Đứng xa thì nút Giao việc tắt")
	panel.close()
	_check(not paused, "Đóng bảng thì game chạy tiếp")

	await _click(wall.global_position)
	_check(panel.get_building() == wall and panel.find_child("UpgradeButton", true, false) == null, "Tường đá không có nút Nâng cấp")
	panel.close()

	player.global_position = well.global_position + Vector2(0, 26)
	await _frames(2)
	await _click(well.global_position)
	var use := panel.find_child("UseButton", true, false) as Button
	_check(use != null and not use.disabled, "Đứng cạnh giếng: nút Uống nước bật")
	use.pressed.emit()
	_check(base_manager.well_cooldown_left(well) > 0.0 and not panel.visible, "Bấm Uống nước dùng giếng và đóng bảng")

	# (2026-12-27) Phá bỏ trong bảng: bấm hai lần, trả 80% vật liệu; mở lại thì phải bấm hai lần từ đầu.
	base_manager.open_building_panel(tower)
	(panel.find_child("DemolishButton", true, false) as Button).pressed.emit()
	_check(is_instance_valid(tower) and panel.visible and (panel.find_child("DemolishButton", true, false) as Button).text.begins_with("Bấm lần nữa"), "Bấm Phá bỏ lần đầu: chỉ hỏi lại")
	panel.close()
	base_manager.open_building_panel(tower)
	(panel.find_child("DemolishButton", true, false) as Button).pressed.emit()
	_check(not tower.is_queued_for_deletion(), "Đóng rồi mở lại thì phải bấm hai lần từ đầu")
	panel.close()
	base_manager.open_building_panel(wall)
	var stone := int(inventory.get_item_count(&"processed_stone"))
	var refund := int(base_manager.get_demolish_refund(wall).get(&"processed_stone", 0))
	(panel.find_child("DemolishButton", true, false) as Button).pressed.emit()
	(panel.find_child("DemolishButton", true, false) as Button).pressed.emit()
	_check(refund > 0 and wall.is_queued_for_deletion() and not panel.visible and not paused and int(inventory.get_item_count(&"processed_stone")) == stone + refund, "Bấm lần hai: tường bị phá, trả vật liệu, bảng đóng")

	await _click(center + Vector2(0, -110))
	_check(not panel.visible, "Nhấp chỗ trống không mở bảng")
	var enemy := Node2D.new()
	enemy.add_to_group("enemies")
	scene.add_child(enemy)
	enemy.global_position = player.global_position + Vector2(100, 0)
	await _click(tower.global_position)
	_check(not panel.visible, "Có quái gần thì nhấp là đánh, không mở bảng")
	enemy.free()
	print("%d/%d PASS" % [_passed, _total])
	quit(0 if _passed == _total else 1)

func _click(world_point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = root.get_canvas_transform() * world_point
	base_manager._input(event)
	await process_frame

func _add(scene: Node, type_id: StringName, world_pos: Vector2) -> BaseBuilding:
	var building := (load("res://scenes/base_building.tscn") as PackedScene).instantiate() as BaseBuilding
	building.configure(base_manager.get_definition(type_id), StringName("t_" + str(type_id)), base_manager.BASE_ID, Vector2i((world_pos / 16.0).floor()), false)
	scene.add_child(building)
	return building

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
