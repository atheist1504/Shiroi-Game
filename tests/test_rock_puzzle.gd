extends SceneTree

# Câu đố đẩy đá (2026-12-20, docs/BAN_DO.md): F đẩy tảng đá 1 ô theo hướng người chơi -> đá; không ra
# khỏi khung, không lên ô vướng; đá lên bàn đạp thì mở rương, thưởng một lần, cờ puzzles_solved;
# rời xa hoặc tải save chưa giải thì đá về chỗ đầu.

var _passed := 0
var _total := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 3:
		await process_frame
	await physics_frame
	await physics_frame
	var puzzle: Node2D = scene.get_node_or_null("RockPuzzle")
	var world_state := root.get_node("WorldState")
	var wallet := root.get_node("WalletManager")
	var inventory := root.get_node("InventoryManager")
	var player: Node2D = scene.get_node("Player")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	_check(puzzle != null, "Có nút RockPuzzle trong cảnh chính")
	_check(not puzzle.is_solved() and puzzle.get_rock_cell() == puzzle.ROCK_START, "Game mới: đá ở chỗ đầu, chưa giải")

	# Vị trí: mọi ô của khung trên cỏ/rừng, ngoài Trại, không sát tài nguyên.
	var terrain: Node = null
	for node in scene.find_children("*", "", true, false):
		if node.has_method("get_ground_at"):
			terrain = node
			break
	var all_grass := terrain != null
	for y in puzzle.AREA_CELLS.y:
		for x in puzzle.AREA_CELLS.x:
			var g := int(terrain.get_ground_at(puzzle.cell_to_world(Vector2i(x, y))))
			if not (g in [0, 1]):
				all_grass = false
				printerr("  ô (%d,%d) nền %d" % [x, y, g])
	_check(all_grass, "Cả khung nằm trên cỏ/rừng")
	var clear := true
	for node in scene.get_node("ResourceNodes").get_children():
		var p := (node as Node2D).global_position
		if Rect2(puzzle.global_position - Vector2(24, 24), Vector2(puzzle.AREA_CELLS) * 16.0 + Vector2(48, 48)).has_point(p):
			clear = false
			printerr("  tài nguyên sát khung: %s %s" % [node.name, p])
	_check(clear, "Không có điểm tài nguyên trong và sát khung")
	_check(puzzle.global_position.distance_to(root.get_node("BaseManager").CAMP_CENTER) > 400.0, "Câu đố ở ngoài Trại")
	var all_free := true
	for y in puzzle.AREA_CELLS.y:
		for x in puzzle.AREA_CELLS.x:
			var cell := Vector2i(x, y)
			if cell != puzzle.ROCK_START and cell != puzzle.CHEST_CELL and not puzzle.can_move_to(cell):
				all_free = false
				printerr("  ô (%d,%d) bị vướng" % [x, y])
	_check(all_free, "Mọi ô trong khung (trừ rương) đẩy đá tới được")

	# Hướng đẩy theo chỗ đứng.
	var rock: Vector2 = puzzle.get_rock_position()
	_check(puzzle.push_direction_from(rock + Vector2(-14, 2)) == Vector2i(1, 0), "Đứng bên trái: đẩy sang phải")
	_check(puzzle.push_direction_from(rock + Vector2(3, 14)) == Vector2i(0, -1), "Đứng bên dưới: đẩy lên")

	# Đá chặn người chơi (vật cản lớp 1).
	_check(puzzle.get_node("Rock").collision_layer == 1, "Tảng đá là vật cản")

	# Không ra khỏi khung.
	puzzle.push(Vector2i(0, -1))
	puzzle.push(Vector2i(0, -1))
	_check(puzzle.get_rock_cell() == Vector2i(2, 0) and not puzzle.push(Vector2i(0, -1)), "Không đẩy ra khỏi khung")

	# Rời xa: đá về chỗ đầu.
	player.global_position = puzzle.global_position + Vector2(500, 0)
	await process_frame
	await process_frame
	_check(puzzle.get_rock_cell() == puzzle.ROCK_START, "Rời xa giữa chừng: đá về chỗ đầu")

	# Giải: phải, phải, lên.
	player.global_position = puzzle.global_position + Vector2(-30, -30)
	var gold_before := int(wallet.get_gold())
	var tv_before := int(wallet.get_tinh_van())
	var ore_before := int(inventory.get_item_count(&"gold_ore"))
	_check(puzzle.push(Vector2i(1, 0)) and puzzle.push(Vector2i(1, 0)) and not puzzle.is_solved(), "Đẩy sang phải 2 ô, chưa giải")
	_check(puzzle.push(Vector2i(0, -1)) and puzzle.get_rock_cell() == puzzle.PLATE_CELL and puzzle.is_solved(), "Đẩy lên bàn đạp: giải xong")
	_check(int(wallet.get_gold()) == gold_before + 100 and int(wallet.get_tinh_van()) == tv_before + 5, "Thưởng 100 vàng + 5 Tinh Vẫn")
	_check(int(inventory.get_item_count(&"gold_ore")) == ore_before + 3, "Thưởng 3 Quặng vàng")
	var solved: Variant = world_state.get_flag(&"puzzles_solved", [])
	_check(solved is Array and (solved as Array).has("rock_plate"), "Ghi cờ puzzles_solved")
	_check(not puzzle.push(Vector2i(1, 0)) and int(wallet.get_gold()) == gold_before + 100, "Giải rồi thì không đẩy nữa, không thưởng lại")

	# Câu đố trụ đá dùng chung cờ nhưng không bị tính là đã giải.
	_check(not scene.get_node("SwitchPuzzle").is_solved(), "Câu đố trụ đá vẫn chưa giải")

	# Tải save chưa giải: đá về chỗ đầu; cờ có: đá trên bàn đạp.
	world_state.set_flag(&"puzzles_solved", [])
	player.global_position = puzzle.global_position
	await process_frame
	await process_frame
	_check(not puzzle.is_solved() and puzzle.get_rock_cell() == puzzle.ROCK_START, "Cờ trống (tải save cũ): đá về chỗ đầu")
	world_state.set_flag(&"puzzles_solved", ["rock_plate"])
	await process_frame
	await process_frame
	_check(puzzle.get_rock_cell() == puzzle.PLATE_CELL, "Cờ đã giải: đá nằm trên bàn đạp")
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
