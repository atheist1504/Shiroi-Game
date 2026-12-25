extends SceneTree

# (2026-12-25) Cây trang trí: đòn cận chiến 3 nhát mới đổ, 2 cây được 1 gỗ; cây có [F] không đổi.
var _checks := 0
var _passed := 0
var _player: Node2D
var _trees: Node
var _canopy: TileMapLayer

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	paused = false
	_player = scene.get_node("Player")
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	_trees = scene.get_node("DecorTrees")
	_canopy = scene.get_node("Environment/Terrain/Canopy")
	var inventory := root.get_node("InventoryManager")
	var world := root.get_node("WorldState")
	var clock := root.get_node("WorldClock")
	inventory.load_from_dict({"slots": []})
	var cells: Array[Vector2i] = _canopy.get_used_cells()
	var total := cells.size()
	_check(total > 100, "Bản đồ có cây trang trí")
	# Chọn hai cây đứng cách mọi cây khác hơn tầm chém.
	var picked: Array[Vector2i] = []
	for cell in cells:
		if picked.size() < 2 and cells.all(func(other: Vector2i) -> bool: return other == cell or Vector2(other - cell).length() > 9.0):
			picked.append(cell)
	_check(picked.size() == 2, "Tìm được hai cây đứng riêng")

	var before := _canopy.get_cell_atlas_coords(picked[0])
	_attack(picked[0], &"sword", 25.0)
	_attack(picked[0], &"sword", 25.0)
	_check(_trees.has_tree(picked[0]), "Hai nhát thì cây chưa đổ")
	_attack(picked[0], &"sword", -25.0)
	_attack(picked[0], &"sword", 70.0)
	_check(_trees.has_tree(picked[0]), "Quay lưng hoặc đứng xa thì chém không trúng")
	_attack(picked[0], &"sword", 25.0)
	_check(not _trees.has_tree(picked[0]) and inventory.get_item_count(&"wood") == 0, "Nhát thứ ba thì đổ, cây đầu chưa được gỗ")

	world.load_from_dict(JSON.parse_string(JSON.stringify(world.to_dict())))
	for weapon in [&"hammer", &"spear", &"spear"]:
		_attack(picked[1], weapon, 20.0)
	_check(not _trees.has_tree(picked[1]) and inventory.get_item_count(&"wood") == 1, "Búa, thương chặt được; cây thứ hai được 1 gỗ, save nhớ cây lẻ")

	# Mọc lại sau một phút giờ game, đúng loại cây.
	var time_data: Dictionary = clock.to_dict()
	time_data["elapsed"] = float(time_data["elapsed"]) + 61.0
	clock.load_from_dict(time_data)
	await process_frame
	await process_frame
	_check(_canopy.get_used_cells().size() == total and _canopy.get_cell_atlas_coords(picked[0]) == before, "Cây mọc lại đủ và đúng loại")

	# Cây thu thập [F] vẫn như cũ.
	var node: Node2D = (load("res://scenes/resource_node.tscn") as PackedScene).instantiate()
	node.set("node_id", &"chop_test_tree")
	scene.add_child(node)
	node.global_position = Vector2(9000, 9000)
	_player.global_position = node.global_position - _aim() * 20.0
	for i in 3:
		_player.call("_perform_attack")
	_check(not node.get("is_harvested"), "Cây có [F] chém không đổ")
	node.call("_try_gather")
	_check(node.get("is_harvested") and inventory.get_item_count(&"wood") == 4, "Cây có [F] vẫn cho 3 gỗ")
	var library: Node = get_first_node_in_group("tactics_library")
	library.call("show_tab", &"grounds")
	_check(library.find_children("*", "Label", true, false).any(func(label: Label) -> bool: return label.text.contains("đổ 2 cây mới được 1 gỗ")), "Bảng H có mô tả cây không có [F]")
	print("Tree chop checks: %d/%d passed" % [_passed, _checks])
	quit(0 if _passed == _checks else 1)

func _aim() -> Vector2:
	return (_player.get_global_mouse_position() - _player.global_position).normalized()

# Đứng cách gốc cây `distance` ngược hướng chuột rồi đánh một đòn (âm: cây ở sau lưng).
func _attack(cell: Vector2i, weapon: StringName, distance: float) -> void:
	var base: Vector2 = _trees.base_of(cell)
	_player.global_position = base
	for i in 4: # hướng chuột đổi theo chỗ đứng
		_player.global_position = base - _aim() * distance
	_player.set("weapon_type", weapon)
	_player.call("_perform_attack")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if condition:
		_passed += 1
		print("PASS: " + label)
	else:
		printerr("FAIL: " + label)
