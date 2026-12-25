extends SceneTree

# Rương ẩn trên bản đồ M (2026-12-20): chỉ đánh dấu rương đã thấy, màu theo đã/chưa mở, có dòng đếm.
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
	var chests: Node = scene.get_node("TreasureChests")
	var minimap: Node = scene.get_node("Minimap")
	var world_state := root.get_node("WorldState")
	var player: Node2D = scene.get_node("Player")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
	world_state.set_flag(chests.CHEST_FLAG, [])
	world_state.set_flag(chests.SEEN_FLAG, [])

	# Chưa thấy rương nào: bản đồ không có dấu, đếm 0/20.
	player.global_position = Vector2(1000, 800)
	await process_frame
	await process_frame
	minimap.set_world_map_open(true)
	_check(_marks(minimap).is_empty(), "Chưa thấy rương thì bản đồ M không đánh dấu")
	var count: Label = minimap.get("_chest_count_label")
	_check(count != null and count.visible and count.text == "Rương ẩn: 0/20", "Có dòng đếm Rương ẩn: 0/20")
	minimap.set_world_map_open(false)

	# Tới gần một rương: ghi đã thấy, bản đồ có dấu vàng (chưa mở).
	var stone: Node2D = chests.get_chest("stone_ledge")
	player.global_position = stone.global_position + Vector2(40, 0)
	await process_frame
	await process_frame
	_check(chests.is_seen("stone_ledge") and not chests.is_seen("west_shore"), "Tới gần thì rương ghi là đã thấy, rương khác chưa")
	minimap.set_world_map_open(true)
	var marks := _marks(minimap)
	_check(marks.size() == 1 and not bool(marks[0].get_meta("opened")), "Bản đồ M có 1 dấu rương chưa mở")
	var expected: Vector2 = minimap.world_to_world_map(stone.global_position)
	_check(marks.size() == 1 and (marks[0].position + marks[0].size * 0.5).distance_to(expected) < 0.5, "Dấu nằm đúng chỗ rương")
	minimap.set_world_map_open(false)

	# Mở rương khác (chưa tới gần trước): tính đã thấy, dấu xám; đếm 1/20.
	chests.open_chest("iron_hollow")
	minimap.set_world_map_open(true)
	marks = _marks(minimap)
	var opened_marks := marks.filter(func(m: Control) -> bool: return bool(m.get_meta("opened")))
	_check(marks.size() == 2 and opened_marks.size() == 1 and opened_marks[0].name == "Chest_iron_hollow", "Rương đã mở có dấu xám riêng")
	_check(count.text == "Rương ẩn: 1/20", "Đếm 1/20 sau khi mở")
	minimap.set_world_map_open(false)

	# Lưu/tải: giữ dấu đã thấy.
	var saved: Dictionary = world_state.to_dict()
	world_state.set_flag(chests.SEEN_FLAG, [])
	world_state.set_flag(chests.CHEST_FLAG, [])
	world_state.load_from_dict(saved)
	_check(chests.is_seen("stone_ledge") and chests.is_opened("iron_hollow"), "Tải lại giữ rương đã thấy và đã mở")
	_finish()

func _marks(minimap: Node) -> Array:
	var labels: Control = minimap.get("_world_labels")
	return labels.get_children().filter(func(c: Node) -> bool: return str(c.name).begins_with("Chest_") and not c.is_queued_for_deletion())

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
