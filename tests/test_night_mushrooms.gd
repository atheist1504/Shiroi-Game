extends SceneTree

# Nấm phát sáng chỉ hiện ban đêm (2026-12-20): hiện/ẩn theo đêm, F hái, mỗi đêm một lần, lưu bằng cờ.

var _passed := 0
var _total := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await _frames(3)
	var mushrooms: Node = scene.get_node_or_null("NightMushrooms")
	_check(mushrooms != null, "Có nút NightMushrooms trong main.tscn")
	var player: Node2D = scene.get_node("Player")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
	var clock := root.get_node("WorldClock")
	var world_state := root.get_node("WorldState")
	var inventory := root.get_node("InventoryManager")
	var day_night: Node = scene.get_node("DayNight")
	var npc_manager: Node = scene.get_node("NPCManager")
	world_state.set_flag(mushrooms.PICKED_FLAG, {})

	_check(inventory.get_item_def(&"glow_mushroom") != null, "Có vật phẩm Nấm phát sáng")
	_check(root.get_node("BaseManager").get_shop_sell_price(&"glow_mushroom") > 0, "Bán được nấm cho Cửa hàng")
	_check(mushrooms.SPOTS.size() == 8, "Có 8 chỗ mọc nấm")
	var all_walkable := true
	for data in mushrooms.SPOTS:
		var spot: Node2D = mushrooms.get_spot(data["id"])
		var snapped: Vector2 = npc_manager.call("find_walkable_near", spot.global_position) if spot else Vector2.INF
		all_walkable = all_walkable and spot != null and snapped.distance_to(spot.global_position) < 1.0
	_check(all_walkable, "Nấm nằm trên ô đi được")
	var terrain: Node = null
	for node in scene.find_children("*", "", true, false):
		if node.has_method("get_ground_at"):
			terrain = node
			break
	var on_grass := terrain != null
	for data in mushrooms.SPOTS:
		var at: Vector2 = mushrooms.get_spot(data["id"]).global_position
		on_grass = on_grass and int(terrain.get_ground_at(at)) in [0, 1] # GRASS, FOREST
		for dx in range(-2, 3):
			for dy in range(-2, 3):
				on_grass = on_grass and not (int(terrain.get_ground_at(at + Vector2(dx, dy) * 16.0)) in [9, 10]) # WATER, CLIFF
	_check(on_grass, "Nấm mọc trên cỏ/rừng, cách nước và cầu ít nhất 2 ô")
	var clear_of_nodes := true
	for node in scene.get_node("ResourceNodes").get_children():
		for data in mushrooms.SPOTS:
			if (node as Node2D).global_position.distance_to(mushrooms.get_spot(data["id"]).global_position) < 32.0:
				clear_of_nodes = false
				printerr("  sát tài nguyên: %s - %s" % [data["id"], node.name])
	_check(clear_of_nodes, "Nấm không sát điểm tài nguyên (cách >= 32 px, chữ nhắc không đè nhau)")

	# Bắt đầu chu kỳ (qua đêm đầu) ở buổi sáng.
	scene.get_node("FirstNight").call("skip_night")
	day_night.set("_check_left", 0.0)
	await _frames(3)
	var spot: Node2D = mushrooms.get_spot("forest_a")
	player.global_position = spot.global_position + Vector2(6, 0)
	await _frames(3)
	_check(not day_night.is_night() and mushrooms.available_count() == 0, "Ban ngày không có nấm")
	_check(not spot.visible and not mushrooms.get("_prompt").visible, "Ban ngày nấm ẩn, không có chữ nhắc")
	_check(not mushrooms.pick("forest_a"), "Ban ngày không hái được")

	# Tới đêm: nấm hiện, có quầng sáng, đứng sát có chữ nhắc.
	clock.advance(day_night.DAY_LENGTH * 0.7)
	await _frames(3)
	_check(day_night.is_night() and mushrooms.available_count() == 8, "Đêm thì cả 8 chỗ có nấm")
	_check(spot.visible and spot.has_glow(), "Đêm nấm hiện và phát sáng")
	_check(mushrooms.get("_prompt").visible and str(mushrooms.get("_prompt").text).contains("Nấm phát sáng"), "Đứng sát có chữ [F] Hái Nấm phát sáng")

	# Bấm F hái.
	var before := int(inventory.get_item_count(&"glow_mushroom"))
	var event := InputEventKey.new()
	event.physical_keycode = KEY_F
	event.pressed = true
	mushrooms._unhandled_input(event)
	_check(int(inventory.get_item_count(&"glow_mushroom")) == before + mushrooms.PICK_AMOUNT, "Bấm F nhận 2 Nấm phát sáng")
	_check(not mushrooms.is_available("forest_a") and mushrooms.available_count() == 7, "Hái rồi thì chỗ đó hết nấm đêm nay")
	_check(not mushrooms.pick("forest_a"), "Không hái lại trong cùng đêm")
	await _frames(3)
	_check(not spot.visible and not mushrooms.get("_prompt").visible, "Chỗ đã hái thì ẩn, hết chữ nhắc")

	# Lưu/tải giữ chỗ đã hái.
	var saved: Dictionary = world_state.to_dict()
	world_state.set_flag(mushrooms.PICKED_FLAG, {})
	_check(mushrooms.is_available("forest_a"), "Xóa cờ thì nấm có lại (giả lập game mới)")
	world_state.load_from_dict(saved)
	_check(not mushrooms.is_available("forest_a") and mushrooms.is_available("forest_b"), "Tải lại giữ đúng chỗ đã hái")

	# Sáng ra ẩn hết; đêm sau mọc lại.
	clock.advance(day_night.DAY_LENGTH * 0.3)
	await _frames(3)
	_check(not day_night.is_night() and not spot.visible and mushrooms.available_count() == 0, "Sáng ra nấm ẩn hết")
	clock.advance(day_night.DAY_LENGTH * 0.7)
	await _frames(3)
	_check(day_night.is_night() and mushrooms.is_available("forest_a"), "Đêm hôm sau chỗ cũ mọc lại")
	_finish()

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
