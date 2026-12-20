extends SceneTree

# Tài nguyên cạn dần khi khai thác quá mức, tự hồi chậm theo giờ game (2026-12-20).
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
	scene.get_node("NPCManager").set_process(false)
	var clock := root.get_node("WorldClock")
	var world_state := root.get_node("WorldState")
	var inventory := root.get_node("InventoryManager")
	var nodes: Node = scene.get_node("ResourceNodes")
	var tree: Node = _find_node(nodes, &"zone_tree_01")
	_check(tree != null and not root.get_node("BaseManager").is_in_camp(tree.global_position), "Có cây ngoài Trại để thử")
	world_state.set_flag(&"strain_zone_tree_01", null)
	_check(is_equal_approx(float(tree.call("get_strain")), 0.0) and is_equal_approx(float(tree.call("get_strain_factor")), 1.0), "Ban đầu chưa cạn, hệ số 1")

	# Hai lần đầu khai thác vẫn mọc lại đúng 60 giây.
	var wood := int(inventory.get_item_count(&"wood"))
	var waits: Array[float] = []
	for i in 5:
		var start := float(clock.call("get_time"))
		tree.call("_try_gather")
		var respawn_at := float(world_state.call("get_flag", &"respawn_at_zone_tree_01", -1.0))
		waits.append(respawn_at - start)
		clock.call("advance", respawn_at - start + 0.5)
		await process_frame
		await process_frame
	_check(int(inventory.get_item_count(&"wood")) > wood, "Khai thác vẫn nhận gỗ")
	_check(absf(waits[0] - 60.0) < 0.5 and absf(waits[1] - 60.0) < 0.5, "Hai lần đầu mọc lại sau 60 giây")
	_check(waits[2] > 60.5 and waits[3] > waits[2] and waits[4] > waits[3], "Khai thác liên tục thì mọc lại chậm dần (%s)" % str(waits))
	_check(waits[4] <= 60.0 * tree.STRAIN_MAX_FACTOR + 0.5, "Không chậm quá hệ số tối đa")
	_check(not bool(tree.get("is_harvested")), "Hết giờ chờ thì vẫn mọc lại")
	_check(bool(tree.call("is_strained")) and str(tree.call("_get_prompt_text")).ends_with("- đang cạn"), "Chữ nhắc báo đang cạn")

	# Để yên lâu thì hồi lại bình thường.
	var strain := float(tree.call("get_strain"))
	clock.call("advance", tree.STRAIN_DECAY_SECONDS * 2.0)
	_check(float(tree.call("get_strain")) < strain - 1.9, "Độ cạn tự giảm theo giờ game")
	clock.call("advance", tree.STRAIN_DECAY_SECONDS * 10.0)
	_check(is_equal_approx(float(tree.call("get_strain_factor")), 1.0) and not str(tree.call("_get_prompt_text")).ends_with("- đang cạn"), "Để yên lâu thì hết cạn")

	# NPC khai thác cũng tính.
	var rock: Node = _find_node(nodes, &"zone_rock_01")
	world_state.set_flag(&"strain_zone_rock_01", null)
	rock.call("reserve_for_npc", &"npc_test")
	_check(int(rock.call("harvest_for_npc", &"npc_test")) > 0 and float(rock.call("get_strain")) > 0.9, "NPC khai thác cũng tăng độ cạn")

	# Lưu/tải: độ cạn nằm trong WorldState.
	tree.call("add_strain")
	tree.call("add_strain")
	tree.call("add_strain")
	var before := float(tree.call("get_strain"))
	var saved: Dictionary = world_state.to_dict()
	world_state.set_flag(&"strain_zone_tree_01", null)
	world_state.load_from_dict(saved)
	_check(absf(float(tree.call("get_strain")) - before) < 0.01, "Tải lại giữ độ cạn")
	# Tải lại không tự cộng độ cạn khi cây đang ở trạng thái đã khai thác.
	tree.call("set_harvested", true, false)
	_check(absf(float(tree.call("get_strain")) - before) < 0.01, "Đặt trạng thái khai thác khi tải không cộng độ cạn")
	_finish()

func _find_node(parent: Node, id: StringName) -> Node:
	for child in parent.get_children():
		if child.get("node_id") == id:
			return child
	return null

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
