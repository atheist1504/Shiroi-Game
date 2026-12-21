extends SceneTree

# (2026-12-21) Câu đố bếp lửa (scripts/brazier_puzzle.gd).
var _passed := 0
var _total := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	scene.get_node("FirstNight").call("skip_night")
	scene.get_node("BaseRaid").process_mode = Node.PROCESS_MODE_DISABLED
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
	var player: Node2D = scene.get_node("Player")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	await create_timer(0.3).timeout
	var puzzle: Node2D = scene.get_node_or_null("BrazierPuzzle")
	_check(puzzle != null and puzzle.is_in_group("map_puzzles"), "Có câu đố bếp lửa, thuộc nhóm bản đồ")
	_check(not puzzle.call("is_solved") and int(puzzle.call("get_lit_count")) == 0, "Đầu game chưa bếp nào cháy")
	var terrain: Node = null
	for n in scene.find_children("*", "", true, false):
		if n.has_method("get_ground_at"):
			terrain = n
			break
	var on_grass := true
	for i in 3:
		on_grass = on_grass and int(terrain.call("get_ground_at", puzzle.call("get_brazier_position", i))) == 0
	_check(on_grass, "Ba bếp đặt trên cỏ")

	_check(puzzle.call("light_brazier", 0) and is_equal_approx(float(puzzle.call("get_time_left")), 12.0), "Thắp bếp đầu: bắt đầu đếm 12 giây")
	_check(not puzzle.call("light_brazier", 0), "Bếp đã cháy không thắp lại")
	puzzle.set("_time_left", 0.05)
	await create_timer(0.2).timeout
	_check(int(puzzle.call("get_lit_count")) == 0, "Hết giờ: mọi bếp tắt")

	var wallet := root.get_node("WalletManager")
	var gold_before := int(wallet.call("get_gold"))
	puzzle.call("light_brazier", 2)
	puzzle.call("light_brazier", 1)
	_check(not puzzle.call("is_solved"), "Hai bếp chưa đủ")
	puzzle.call("light_brazier", 0)
	var chest: Node2D = puzzle.call("get_chest")
	_check(puzzle.call("is_solved") and int(wallet.call("get_gold")) == gold_before and chest.visible, "Đủ 3 bếp trong giờ: giải xong, rương hiện ra")
	_check(chest.open() and int(wallet.call("get_gold")) == gold_before + 150, "Mở rương nhận 150 vàng")
	_check(not puzzle.call("light_brazier", 0), "Đã giải thì không thao tác được")
	await create_timer(0.2).timeout
	_check(int(puzzle.call("get_lit_count")) == 3, "Đã giải: bếp cháy mãi")

	# Bấm F thật khi đứng cạnh bếp (chỉ kiểm phần chọn bếp gần nhất).
	player.global_position = puzzle.call("get_brazier_position", 1) + Vector2(4, 6)
	_check(int(puzzle.call("_nearest_brazier", player)) == 1, "Đứng sát bếp nào thì chọn bếp đó")
	print("Brazier puzzle checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: ", description)
	else:
		print("FAIL: ", description)
