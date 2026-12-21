extends SceneTree

# Câu đố trụ đá (2026-12-20, docs/BAN_DO.md): 4 trụ, bấm một trụ thì nó và hai trụ cạnh đổi sáng/tối;
# thắp sáng cả 4 thì phong ấn mở, thưởng một lần, cờ puzzles_solved; rời xa thì trụ về trạng thái đầu.

var _passed := 0
var _total := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 4:
		await process_frame
	var puzzle: Node2D = scene.get_node_or_null("SwitchPuzzle")
	var world_state := root.get_node("WorldState")
	var wallet := root.get_node("WalletManager")
	var inventory := root.get_node("InventoryManager")
	var player: Node2D = scene.get_node("Player")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	_check(puzzle != null, "Có nút SwitchPuzzle trong cảnh chính")
	_check(not puzzle.is_solved(), "Game mới: câu đố chưa giải")
	_check(not puzzle.get_chest().visible, "Chưa giải: rương ẩn")
	_check(str(puzzle.get_lit_states()) == "[false, true, false, false]", "Trạng thái đầu: chỉ trụ 2 sáng")

	# Vị trí: trên ô đi được, nền cỏ/rừng, không sát tài nguyên, rương, nấm.
	var npc_manager := scene.get_node("NPCManager")
	var snapped: Vector2 = npc_manager.call("find_walkable_near", puzzle.global_position)
	_check(snapped.distance_to(puzzle.global_position) < 1.0, "Câu đố nằm trên ô đi được")
	var terrain: Node = null
	for node in scene.find_children("*", "", true, false):
		if node.has_method("get_ground_at"):
			terrain = node
			break
	var on_grass := terrain != null
	for i in 4:
		on_grass = on_grass and int(terrain.get_ground_at(puzzle.get_pillar_position(i))) in [0, 1]
	_check(on_grass, "4 trụ đứng trên cỏ/rừng")
	var clear := true
	for node in scene.get_node("ResourceNodes").get_children():
		for i in 4:
			if (node as Node2D).global_position.distance_to(puzzle.get_pillar_position(i)) < 40.0:
				clear = false
	_check(clear, "Trụ không sát điểm tài nguyên (>= 40 px)")
	_check(puzzle.global_position.distance_to(root.get_node("BaseManager").CAMP_CENTER) > 400.0, "Câu đố ở ngoài Trại")

	# Bấm trụ: đổi nó và hai trụ cạnh.
	_check(puzzle.press_pillar(0) and str(puzzle.get_lit_states()) == "[true, false, false, false]", "Bấm trụ 1: trụ 1, 2 đổi")
	puzzle.press_pillar(0)
	_check(str(puzzle.get_lit_states()) == "[false, true, false, false]", "Bấm lại trụ 1: về như cũ")
	puzzle.press_pillar(3)
	_check(str(puzzle.get_lit_states()) == "[false, true, true, true]", "Bấm trụ 4: trụ 3, 4 đổi")
	puzzle.press_pillar(3)

	# Rời xa thì trụ về trạng thái đầu.
	puzzle.press_pillar(1)
	player.global_position = puzzle.global_position + Vector2(400, 0)
	await process_frame
	await process_frame
	await process_frame
	_check(str(puzzle.get_lit_states()) == "[false, true, false, false]", "Rời xa giữa chừng: trụ về trạng thái đầu")

	# Giải: bấm trụ 1 và trụ 3.
	player.global_position = puzzle.get_pillar_position(0)
	var gold_before := int(wallet.get_gold())
	var tv_before := int(wallet.get_tinh_van())
	var crystal_before := int(inventory.get_item_count(&"wind_crystal"))
	puzzle.press_pillar(0)
	_check(not puzzle.is_solved(), "Bấm một trụ chưa giải xong")
	puzzle.press_pillar(2)
	_check(puzzle.is_solved() and str(puzzle.get_lit_states()) == "[true, true, true, true]", "Bấm trụ 1 rồi trụ 3: cả 4 sáng, giải xong")
	# (2026-12-21) Giải xong rương mới hiện; thưởng khi người chơi mở rương.
	var chest: Node2D = puzzle.get_chest()
	_check(int(wallet.get_gold()) == gold_before and chest.visible and not chest.is_opened(), "Giải xong: rương hiện ra, chưa nhận thưởng")
	_check(chest.open() and not chest.open(), "Mở rương được một lần")
	_check(int(wallet.get_gold()) == gold_before + 120 and int(wallet.get_tinh_van()) == tv_before + 10, "Thưởng 120 vàng + 10 Tinh Vẫn")
	_check(int(inventory.get_item_count(&"wind_crystal")) == crystal_before + 2, "Thưởng 2 Tinh thể phong")
	var solved: Variant = world_state.get_flag(&"puzzles_solved", [])
	_check(solved is Array and (solved as Array).has("pillar_row"), "Ghi cờ puzzles_solved")
	_check(not puzzle.press_pillar(1) and int(wallet.get_gold()) == gold_before + 120, "Giải rồi thì không bấm được, không thưởng lại")

	# Tải save chưa giải (cờ trống) thì trụ về đầu; cờ có thì sáng hết.
	world_state.set_flag(&"puzzles_solved", [])
	player.global_position = puzzle.global_position + Vector2(0, 30)
	await process_frame
	await process_frame
	_check(not puzzle.is_solved() and str(puzzle.get_lit_states()) == "[false, true, false, false]", "Cờ trống (tải save cũ): trụ về trạng thái đầu")
	world_state.set_flag(&"puzzles_solved", ["pillar_row"])
	await process_frame
	await process_frame
	_check(str(puzzle.get_lit_states()) == "[true, true, true, true]", "Cờ đã giải: 4 trụ sáng")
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
