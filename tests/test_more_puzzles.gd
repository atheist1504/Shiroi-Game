extends SceneTree

# (2026-12-21) Các câu đố thêm: đẩy đá, trụ đá, phiến đá ở Tàn Tích, bếp lửa trong rừng; rương thưởng ẩn
# tới khi giải (scripts/puzzle_chest.gd).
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
	var player: Node2D = scene.get_node("Player")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	var wallet := root.get_node("WalletManager")
	var rock: Node2D = scene.get_node("RuinsRockPuzzle")
	var pillars: Node2D = scene.get_node("RuinsSwitchPuzzle")
	var slabs: Node2D = scene.get_node("SlabPuzzle")
	var braziers: Node2D = scene.get_node("ForestBrazierPuzzle")
	var all_puzzles := [rock, pillars, slabs, braziers]
	var ids := {}
	for puzzle in all_puzzles:
		ids[puzzle.get_puzzle_id()] = true
	for puzzle in get_nodes_in_group("map_puzzles"):
		ids[puzzle.get_puzzle_id()] = true
	_check(get_nodes_in_group("map_puzzles").size() == 7 and ids.size() == 7, "7 câu đố, mã không trùng")
	var hidden := true
	for puzzle in all_puzzles:
		hidden = hidden and not puzzle.is_solved() and not puzzle.get_chest().visible
	_check(hidden, "Game mới: chưa giải, rương ẩn")

	# Chỗ đặt: các điểm chính không nằm trong vật cản, trên nền đi được.
	var space := root.get_world_2d().direct_space_state
	var points: Array[Vector2] = []
	for puzzle in all_puzzles:
		points.append(puzzle.get_chest().global_position)
	for i in 4:
		points.append(pillars.get_pillar_position(i))
		points.append(braziers.get_brazier_position(i))
		points.append(slabs.get_slab_position(i))
	var free := true
	for p in points:
		var query := PhysicsPointQueryParameters2D.new()
		query.position = p
		query.collision_mask = 1
		if not space.intersect_point(query, 1).is_empty():
			free = false
			printerr("  vướng vật cản ở %s" % p)
	_check(free, "Rương, trụ, bếp, phiến không nằm trong vật cản")
	var apart := true
	for a in all_puzzles.size():
		for b in range(a + 1, all_puzzles.size()):
			if all_puzzles[a].get_chest().global_position.distance_to(all_puzzles[b].get_chest().global_position) < 40.0:
				apart = false
	_check(apart, "Rương các câu đố không chồng nhau")

	# Đẩy đá Tàn Tích: mọi ô trong khung đẩy tới được; trái 3, lên 2 là giải.
	player.global_position = rock.global_position + Vector2(-30, -30)
	var all_free := true
	for y in rock.AREA_CELLS.y:
		for x in rock.AREA_CELLS.x:
			var cell := Vector2i(x, y)
			if cell != rock.rock_start and cell != rock.chest_cell and not rock.can_move_to(cell):
				all_free = false
				printerr("  ô (%d,%d) bị vướng" % [x, y])
	_check(all_free, "Đẩy đá Tàn Tích: mọi ô trong khung (trừ rương) đẩy tới được")
	var moves := [Vector2i(-1, 0), Vector2i(-1, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(0, -1)]
	var ok := true
	for move in moves:
		ok = rock.push(move) and ok
	_check(ok and rock.is_solved() and rock.get_chest().visible, "Đẩy đá Tàn Tích: trái 3, lên 2 thì giải, rương hiện")

	# Trụ đá Tàn Tích: bắt đầu sáng-tối-tối-sáng, bấm lần lượt cả 4 trụ là giải.
	_check(str(pillars.get_lit_states()) == "[true, false, false, true]", "Trụ đá Tàn Tích: trạng thái đầu khác câu cũ")
	for i in 4:
		pillars.press_pillar(i)
	_check(pillars.is_solved() and pillars.get_chest().visible, "Trụ đá Tàn Tích: bấm cả 4 trụ thì giải, rương hiện")

	# Phiến đá: sai thứ tự thì tắt hết; đúng 1-2-3-4 thì giải.
	_check(not slabs.step_on(2) and slabs.get_progress() == 0, "Phiến đá: bước phiến 3 chấm trước thì không tính")
	slabs.step_on(0)
	_check(slabs.get_progress() == 1, "Phiến 1 chấm sáng")
	_check(not slabs.step_on(3) and slabs.get_progress() == 0, "Bước sai giữa chừng: tắt hết")
	# Qua vị trí thật của người chơi: đứng lên từng phiến theo thứ tự.
	for i in 4:
		player.global_position = slabs.get_slab_position(i)
		await process_frame
		await process_frame
	_check(slabs.is_solved() and slabs.get_chest().visible, "Đứng lần lượt lên phiến 1-2-3-4: giải, rương hiện")
	var gold_before := int(wallet.get_gold())
	var chest: Node2D = slabs.get_chest()
	_check(chest.open() and int(wallet.get_gold()) == gold_before + 160 and not chest.open(), "Mở rương phiến đá: 160 vàng, một lần")

	# Bếp lửa trong rừng: 4 bếp.
	for i in 4:
		braziers.light_brazier(i)
	_check(braziers.is_solved() and braziers.get_chest().visible, "Bếp lửa trong rừng: thắp đủ 4 bếp thì giải, rương hiện")

	# Mở rương bằng F khi đứng sát.
	var rock_chest: Node2D = rock.get_chest()
	player.global_position = rock_chest.global_position + Vector2(0, 8)
	await process_frame
	gold_before = int(wallet.get_gold())
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F
	key.keycode = KEY_F
	key.pressed = true
	root.push_input(key)
	await process_frame
	_check(rock_chest.is_opened() and int(wallet.get_gold()) == gold_before + 140, "Đứng sát rương bấm F: mở, nhận 140 vàng")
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
