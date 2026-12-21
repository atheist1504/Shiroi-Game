extends SceneTree

# Câu đố trên bản đồ M (2026-12-20): chỉ đánh dấu câu đố đã thấy (tới gần) hoặc đã giải, màu theo
# đã/chưa giải; dòng "Câu đố: n/2"; cờ puzzles_seen giữ khi lưu/tải.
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
	var pillars: Node2D = scene.get_node("SwitchPuzzle")
	var rocks: Node2D = scene.get_node("RockPuzzle")
	var minimap: Node = scene.get_node("Minimap")
	var world_state := root.get_node("WorldState")
	var player: Node2D = scene.get_node("Player")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
	world_state.set_flag(&"puzzles_seen", [])
	world_state.set_flag(&"puzzles_solved", [])

	player.global_position = Vector2(1000, 800)
	await _frames(3)
	minimap.set_world_map_open(true)
	_check(_marks(minimap).is_empty(), "Chưa thấy câu đố thì bản đồ M không đánh dấu")
	var count: Label = minimap.get("_puzzle_count_label")
	_check(count != null and count.visible and count.text == "Câu đố: 0/3", "Có dòng đếm Câu đố: 0/3")
	var chest_count: Label = minimap.get("_chest_count_label")
	_check(chest_count.position.x + chest_count.size.x <= count.position.x and count.position.x + count.size.x <= 608.0, "Dòng đếm câu đố không đè dòng đếm rương, nằm trong khung")
	minimap.set_world_map_open(false)

	# Tới gần câu đố trụ đá: đã thấy, dấu xanh ngọc chưa giải đúng chỗ.
	player.global_position = pillars.global_position + Vector2(0, 50)
	await _frames(3)
	_check(pillars.is_seen() and not rocks.is_seen(), "Tới gần thì câu đố trụ đá ghi là đã thấy, câu kia chưa")
	minimap.set_world_map_open(true)
	var marks := _marks(minimap)
	_check(marks.size() == 1 and marks[0].name == "Puzzle_pillar_row" and not bool(marks[0].get_meta("solved")), "Bản đồ M có 1 dấu câu đố chưa giải")
	var expected: Vector2 = minimap.world_to_world_map(pillars.global_position)
	_check(marks.size() == 1 and (marks[0].position + marks[0].size * 0.5).distance_to(expected) < 0.5, "Dấu nằm đúng chỗ câu đố")
	_check(marks.size() == 1 and str(marks[0].tooltip_text).begins_with("Câu đố trụ đá"), "Dấu có tên câu đố khi rê chuột")
	minimap.set_world_map_open(false)

	# Giải câu đẩy đá (chưa tới gần trước): tính là đã thấy, dấu xám, đếm 1/2.
	player.global_position = Vector2(1000, 800)
	await _frames(2)
	rocks.push(Vector2i(1, 0))
	rocks.push(Vector2i(1, 0))
	rocks.push(Vector2i(0, -1))
	_check(rocks.is_solved() and rocks.is_seen(), "Giải câu đẩy đá thì tính là đã thấy")
	minimap.set_world_map_open(true)
	marks = _marks(minimap)
	var solved_marks := marks.filter(func(m: Control) -> bool: return bool(m.get_meta("solved")))
	_check(marks.size() == 2 and solved_marks.size() == 1 and solved_marks[0].name == "Puzzle_rock_plate", "Câu đố đã giải có dấu xám riêng")
	_check(count.text == "Câu đố: 1/3", "Đếm 1/3 sau khi giải")
	minimap.set_world_map_open(false)

	# Lưu/tải: giữ đã thấy.
	var saved: Dictionary = world_state.to_dict()
	world_state.set_flag(&"puzzles_seen", [])
	world_state.set_flag(&"puzzles_solved", [])
	_check(not pillars.is_seen(), "Xóa cờ thì mất đã thấy")
	world_state.load_from_dict(saved)
	_check(pillars.is_seen() and rocks.is_solved(), "Tải lại giữ câu đố đã thấy và đã giải")
	_finish()

func _marks(minimap: Node) -> Array:
	var labels: Control = minimap.get("_world_labels")
	return labels.get_children().filter(func(c: Node) -> bool: return str(c.name).begins_with("Puzzle_") and not c.is_queued_for_deletion())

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
