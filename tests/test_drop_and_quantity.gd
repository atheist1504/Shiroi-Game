extends SceneTree

# Vứt đồ từ túi (B) và nhập số lượng khi gửi/lấy ở Kho chứa (docs/KINH_TE.md).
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
	var base := root.get_node("BaseManager")
	var inventory := root.get_node("InventoryManager")
	var player: Node2D = scene.get_node("Player")
	scene.get_node("BaseRaid").process_mode = Node.PROCESS_MODE_DISABLED
	var center: Vector2 = base.CAMP_CENTER
	for enemy in get_nodes_in_group("enemies"):
		if (enemy as Node2D).global_position.distance_to(center) < 400.0:
			enemy.free()
	player.global_position = center + Vector2(0, 100)
	inventory.call("_init_empty_slots")
	inventory.add_item(&"wood", 10)

	# --- Vứt đồ ---
	var inv_ui: CanvasLayer = scene.get_node("InventoryUI")
	inv_ui.set_inventory_visible(true)
	await _frames(2)
	inv_ui.call("_show_item_details", 0)
	var drop_row := inv_ui.find_child("DropRow", true, false) as Control
	_check(drop_row != null and drop_row.visible, "Chọn ô có đồ thì hiện hàng Vứt ra")
	var drop_spin := inv_ui.find_child("DropSpin", true, false) as SpinBox
	_check(int(drop_spin.max_value) == 10, "Ô số lượng vứt tối đa bằng số đồ trong ô")
	var pickups_before := get_nodes_in_group("pickup_items").size()
	drop_spin.value = 4
	(inv_ui.find_child("DropBtn", true, false) as Button).pressed.emit()
	await _frames(2)
	_check(inventory.get_item_count(&"wood") == 6, "Vứt 4 Gỗ: túi còn 6")
	var dropped: Node2D = null
	for node in get_nodes_in_group("pickup_items"):
		if node.get("item_id") == &"wood" and int(node.get("amount")) == 4:
			dropped = node
	_check(get_nodes_in_group("pickup_items").size() == pickups_before + 1 and dropped != null, "Đồ vứt thành 1 đống Gỗ x4 dưới đất")
	_check(dropped != null and dropped.global_position.distance_to(player.global_position) < 24.0, "Đống đồ nằm dưới chân người chơi")
	(inv_ui.find_child("DropAllBtn", true, false) as Button).pressed.emit()
	_check(int(drop_spin.value) == 6, "Nút Hết đặt số lượng bằng cả ô")
	_check(bool(inv_ui.call("drop_selected", 0)) and inventory.get_item_count(&"wood") == 5, "Số lượng nhỏ hơn 1 được kẹp về 1")
	inv_ui.set_inventory_visible(false)
	await _frames(2)

	# Nhặt lại bằng F.
	inventory.call("_init_empty_slots")
	player.global_position = dropped.global_position
	for _i in 6:
		await physics_frame
	_press_f()
	await create_timer(0.8).timeout
	_check(inventory.get_item_count(&"wood") == 5, "Nhặt lại bằng F cả 2 đống đồ vừa vứt (4 + 1 Gỗ)")

	# --- Kho chứa: nhập số lượng ---
	base.unlock_base_for_debug()
	inventory.call("_init_empty_slots")
	inventory.add_item(&"wooden_plank", 4)
	inventory.add_item(&"processed_stone", 2)
	player.global_position = center + Vector2(60, 0)
	base._enter_build_mode()
	var placed: bool = base.place_building(&"storage", Vector2i(((center + Vector2(-100, 60)) / 16.0).floor()))
	base._exit_build_mode()
	_check(placed, "Xây Kho chứa")
	var storage_id: StringName = &""
	for node in get_nodes_in_group("placed_buildings"):
		if node.building_type_id == &"storage":
			storage_id = node.instance_id
			player.global_position = node.global_position + Vector2(0, 30)
	await physics_frame
	inventory.add_item(&"stone", 30)
	_check(bool(base.call("open_storage_interaction", storage_id)), "Mở Kho chứa")
	var spin: SpinBox = base.get("_storage_amount_spin")
	base.call("_on_storage_slot_selected", &"player", 0)
	_check(spin != null and int(spin.max_value) == 30 and int(spin.value) == 1, "Chọn ô 30 Đá: số lượng mặc định 1, tối đa 30")
	spin.value = 12
	base.get("_storage_deposit_button").emit_signal("pressed")
	await create_timer(0.22).timeout
	_check(inventory.get_item_count(&"stone") == 18 and _count(base.call("get_storage_contents", storage_id), &"stone") == 12, "Gửi 12 Đá vào kho")
	_check(str(base.get("_storage_feedback_label").get("text")) == "Đã gửi 12 vật phẩm vào kho.", "Thông báo đúng số đã gửi")
	base.call("_on_storage_slot_selected", &"storage", 0)
	var all_button := base.get("_storage_panel").find_child("AmountAllButton", true, false) as Button
	all_button.pressed.emit()
	_check(int(spin.value) == 12, "Nút Hết ở kho đặt bằng cả ô trong kho")
	base.get("_storage_withdraw_button").emit_signal("pressed")
	await create_timer(0.22).timeout
	_check(inventory.get_item_count(&"stone") == 30 and _count(base.call("get_storage_contents", storage_id), &"stone") == 0, "Lấy hết 12 Đá ra")
	base.close_storage_interaction()

	print("Drop/quantity checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)

func _count(slots: Array, item_id: StringName) -> int:
	var total := 0
	for slot in slots:
		if StringName(str(slot.get("item_id", ""))) == item_id:
			total += int(slot.get("amount", 0))
	return total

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
