extends SceneTree

# Rương ẩn (2026-12-20): hiện khi tới gần, F mở, thưởng, lưu bằng cờ WorldState.
const TEST_SLOT := 93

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
	await process_frame
	var chests: Node = scene.get_node_or_null("TreasureChests")
	_check(chests != null, "Có nút TreasureChests trong main.tscn")
	var player: Node2D = scene.get_node("Player")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
	var wallet := root.get_node("WalletManager")
	var inventory := root.get_node("InventoryManager")
	var world_state := root.get_node("WorldState")
	var npc_manager: Node = scene.get_node("NPCManager")
	_check(chests.CHESTS.size() == 20, "Có 20 rương ẩn")
	var all_walkable := true
	for data in chests.CHESTS:
		if data.has("north"):
			continue # rương núi băng xét ở test_north.gd
		var chest: Node2D = chests.get_chest(data["id"])
		if not chest:
			all_walkable = false
			continue
		var snapped: Vector2 = npc_manager.call("find_walkable_near", chest.global_position)
		all_walkable = all_walkable and snapped.distance_to(chest.global_position) < 1.0
	_check(all_walkable, "Rương nằm trên ô đi được")
	# (2026-12-21) Không rương nào sát vách: trong 12 điểm ảnh bốn phía đều trống (không đè lên mép tường).
	var space := (chests as Node2D).get_world_2d().direct_space_state
	var query := PhysicsPointQueryParameters2D.new()
	query.collision_mask = 1
	var cramped: Array = []
	for data in chests.CHESTS:
		if data.has("north"):
			continue
		var chest: Node2D = chests.get_chest(data["id"])
		for offset in [Vector2(12, 0), Vector2(-12, 0), Vector2(0, 12), Vector2(0, -12)]:
			query.position = chest.global_position + offset
			if not space.intersect_point(query).is_empty():
				cramped.append(data["id"])
				break
	_check(cramped.is_empty(), "Rương không nằm sát vách %s" % str(cramped))

	# Ở xa thì ẩn; tới gần thì hiện và có chữ nhắc.
	var chest: Node2D = chests.get_chest("ruins_altar")
	player.global_position = chest.global_position + Vector2(400, 0)
	await process_frame
	await process_frame
	_check(float(chest.get("near")) > chests.SHOW_RADIUS, "Ở xa thì rương ẩn")
	player.global_position = chest.global_position + Vector2(10, 0)
	await process_frame
	await process_frame
	_check(float(chest.get("near")) <= chests.SHOW_RADIUS and chests.get("_prompt").visible, "Tới sát thì rương hiện, có chữ [F] Mở rương")

	# Mở bằng F: thưởng vàng, Tinh Vẫn, đồ; ghi cờ.
	var gold := int(wallet.get_gold())
	var tinh_van := int(wallet.get_tinh_van())
	var potions := int(inventory.get_item_count(&"small_health_potion"))
	var event := InputEventKey.new()
	event.physical_keycode = KEY_F
	event.pressed = true
	chests._unhandled_input(event)
	_check(chests.is_opened("ruins_altar"), "Bấm F mở rương")
	_check(int(wallet.get_gold()) == gold + 120 and int(wallet.get_tinh_van()) == tinh_van + 10, "Nhận 120 vàng + 10 Tinh Vẫn")
	_check(int(inventory.get_item_count(&"small_health_potion")) == potions + 2, "Nhận 2 bình máu nhỏ")
	_check(not chests.open_chest("ruins_altar") and int(wallet.get_gold()) == gold + 120, "Không mở lại được rương đã mở")
	await process_frame
	await process_frame
	_check(not chests.get("_prompt").visible, "Rương đã mở thì hết chữ nhắc")

	# Lưu rồi tải: rương đã mở vẫn mở, rương khác vẫn đóng.
	var saved: Dictionary = world_state.to_dict()
	world_state.set_flag(chests.CHEST_FLAG, [])
	_check(not chests.is_opened("ruins_altar"), "Xóa cờ thì rương đóng lại (giả lập game mới)")
	world_state.load_from_dict(saved)
	_check(chests.is_opened("ruins_altar") and not chests.is_opened("west_shore"), "Tải lại giữ đúng rương đã mở")
	_check(chests.opened_count() == 1, "Đếm 1/20 rương đã mở")
	_finish()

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
