extends SceneTree

# (2026-12-26) Lưới chung, nền vuông, rào từng ô tự nối và kéo chuột để xây, phá bỏ trả 80% vật liệu,
# đất quanh công trình, mờ khi che nhân vật, chuyển save cũ.

var _passed := 0
var _total := 0
var bm: Node
var inv: Node

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	await process_frame
	await physics_frame
	bm = root.get_node("BaseManager")
	inv = root.get_node("InventoryManager")
	var player: CharacterBody2D = scene.get_node("Player")
	player.disable_mode = CollisionObject2D.DISABLE_MODE_KEEP_ACTIVE
	player.process_mode = Node.PROCESS_MODE_DISABLED
	scene.get_node("BaseRaid").process_mode = Node.PROCESS_MODE_DISABLED
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
		node.global_position = Vector2(100, 100)
	player.global_position = bm.CAMP_CENTER + Vector2(0, 60)
	bm.unlock_base_for_debug()
	inv.add_item(&"wooden_plank", 60)
	inv.add_item(&"processed_stone", 40)
	inv.add_item(&"stone", 40)
	bm.call("_enter_build_mode")

	# Mọi loại: mép nền trùng vạch ô, và con trỏ giữa nền cho lại đúng ô.
	var aligned := true
	for type_id in bm.BUILDING_DEFINITIONS:
		for turned in [false, true]:
			var cells := BaseBuilding.footprint_cells_for(type_id, bm.get_definition(type_id).footprint_cells, turned)
			var center := BaseBuilding.center_for(Vector2i(50, 40), cells)
			var corner := center - Vector2(cells) * 8.0
			aligned = aligned and corner == (corner / 16.0).round() * 16.0 and BaseBuilding.grid_for(center + Vector2(5, -5), cells) == Vector2i(50, 40)
	_check(aligned, "Mọi công trình nằm khớp một lưới chung")
	_check(bm.get_definition(&"house").footprint_cells == Vector2i(4, 4) and bm.get_definition(&"kitchen").footprint_cells == Vector2i(3, 3), "Nhà 4×4, Bếp 3×3")

	# Kéo chuột xây rào: đi vòng góc, tự nối.
	bm.select_building(&"fence")
	var planks: int = inv.get_item_count(&"wooden_plank")
	_check(bm.place_building(&"fence", Vector2i(54, 46)), "Đặt ô rào đầu")
	bm.set("_drag_cell", Vector2i(54, 46))
	_check(bm.drag_build_to(Vector2i(57, 46)) == 3, "Kéo ngang 3 ô: xây 3 ô rào")
	_check(bm.drag_build_to(Vector2i(57, 44)) == 2, "Kéo lên 2 ô: xây 2 ô rào")
	_check(inv.get_item_count(&"wooden_plank") == planks - 6, "Mỗi ô rào tốn 1 Ván gỗ")
	_check(_at(Vector2i(54, 46)).links == 2 and _at(Vector2i(55, 46)).links == 10 and _at(Vector2i(57, 46)).links == 9 and _at(Vector2i(57, 44)).links == 4, "Rào tự nối đúng hướng, kể cả góc")
	bm.set("_drag_cell", Vector2i(54, 46))
	_check(bm.drag_build_to(Vector2i(56, 46)) == 0, "Kéo lại trên ô đã có rào: không xây thêm")
	_check(bm.place_building(&"gate", Vector2i(59, 46)), "Đặt cổng nối đuôi rào")
	_check(_at(Vector2i(57, 46)).links == 11, "Rào nối vào đầu cổng")
	bm.call("_cancel_placement")

	# Đất quanh công trình.
	var dirt := scene.find_child("BuildDirt", true, false)
	var spot := _grass_grid(dirt, &"storage")
	var ring := Rect2i(spot - Vector2i(2, 2), Vector2i(5, 5))
	var blend: TileMapLayer = scene.get_node("Environment/Terrain/Blend")
	var before := _snapshot(blend, ring.grow(1))
	_check(bm.place_building(&"storage", spot), "Xây Kho trên cỏ")
	var all_dirt := true
	for y in range(ring.position.y, ring.end.y):
		for x in range(ring.position.x, ring.end.x):
			all_dirt = all_dirt and (dirt.is_dirt(Vector2i(x, y)) or not dirt.call("_is_grass", Vector2i(x, y)))
	_check(all_dirt, "Nền và 1 ô xung quanh thành đất")

	# Phá bỏ.
	var storage := _find(&"storage")
	await physics_frame
	storage.set_level(2)
	_check(bm.get_demolish_refund(storage) == {&"wooden_plank": 8, &"processed_stone": 4}, "Kho cấp 2 trả 80% của 10 ván, 5 đá")
	inv.remove_item(&"stone", 20)
	bm.deposit_npc_cargo(storage.instance_id, {&"wood": 25})
	var full: Array = inv.get("_slots").duplicate(true)
	for slot in inv.get("_slots"):
		if slot["item_id"] == StringName():
			slot["item_id"] = &"seashell"
			slot["amount"] = inv.get_item_def(&"seashell").max_stack
	_check(not str(bm.demolish_building(storage)).is_empty() and is_instance_valid(storage) and bm.count_in_storages(&"wood") == 25, "Túi đầy, Kho còn đồ: không cho phá")
	inv.set("_slots", full)
	planks = inv.get_item_count(&"wooden_plank")
	var woods: int = inv.get_item_count(&"wood")
	bm.start_move(storage)
	bm.call("_press_demolish")
	_check(_find(&"storage") != null and str(bm.get("_demolish_button").text).begins_with("Bấm lần nữa"), "X lần đầu chỉ hỏi lại")
	bm.call("_press_demolish")
	await physics_frame
	_check(_find(&"storage") == null and inv.get_item_count(&"wooden_plank") == planks + 8 and inv.get_item_count(&"wood") == woods + 25, "X lần hai: phá, trả vật liệu và đồ trong Kho")
	_check(_snapshot(blend, ring.grow(1)) == before, "Phá xong cỏ hiện lại như cũ")

	# Mờ khi che nhân vật và khi đang xây.
	_check(bm.place_building(&"storage", spot), "Xây lại Kho")
	storage = _find(&"storage")
	for i in 40:
		await process_frame
	_check(storage.modulate.a < 0.7, "Đang xây thì công trình mờ")
	bm.call("_exit_build_mode")
	storage.modulate.a = 1.0
	player.global_position = storage.global_position + Vector2(0, -26)
	for i in 60:
		await process_frame
	_check(storage.modulate.a < 0.5, "Đứng sau Kho thì Kho mờ")
	player.global_position = storage.global_position + Vector2(0, 40)
	for i in 60:
		await process_frame
	_check(is_equal_approx(storage.modulate.a, 1.0), "Đứng trước Kho thì Kho rõ")

	# Save mới giữ nguyên; save cũ tách rào.
	var data: Dictionary = bm.to_dict()
	var count := get_nodes_in_group("placed_buildings").size()
	_check(bm.load_from_dict(data) and get_nodes_in_group("placed_buildings").size() == count and _at(Vector2i(55, 46)).links == 10, "Tải save mới: đủ công trình, rào vẫn nối")
	var base_id := str(bm.BASE_ID)
	var old := {"schema_version": 2, "buildings": [
		{"instance_id": "a", "building_type_id": "fence", "base_id": base_id, "grid_x": 55, "grid_y": 46, "health": 150.0, "level": 1},
		{"instance_id": "b", "building_type_id": "stone_wall", "base_id": base_id, "grid_x": 60, "grid_y": 46, "turned": true, "health": 300.0, "level": 1},
		{"instance_id": "c", "building_type_id": "kitchen", "base_id": base_id, "grid_x": 65, "grid_y": 36, "health": 100.0, "level": 1}]}
	_check(bm.load_from_dict(old) and get_nodes_in_group("placed_buildings").size() == 5, "Save cũ: mỗi khúc rào, tường thành 2 ô")
	_check(_at(Vector2i(54, 46)).current_health == 75.0 and _at(Vector2i(55, 46)).links == 8, "Rào cũ: máu chia đôi, hai ô nối nhau")
	_check(_at(Vector2i(60, 45)).links == 4 and _at(Vector2i(60, 46)).current_health == 150.0, "Tường dọc cũ tách theo chiều dọc")
	_check(_find(&"kitchen").get_cell_rect() == Rect2i(64, 34, 3, 3), "Bếp cũ giữ đáy nền")
	_finish()

func _snapshot(layer: TileMapLayer, area: Rect2i) -> Array:
	var out := []
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			out.append(layer.get_cell_atlas_coords(Vector2i(x, y)))
	return out

func _grass_grid(dirt: Node, type_id: StringName) -> Vector2i:
	for y in range(24, 52):
		for x in range(46, 72):
			if dirt.call("_is_grass", Vector2i(x, y)) and str(bm._get_placement_block_reason(type_id, Vector2i(x, y))).is_empty():
				return Vector2i(x, y)
	return Vector2i.ZERO

func _at(cell: Vector2i) -> BaseBuilding:
	return bm.call("_barrier_cells").get(cell)

func _find(type_id: StringName) -> BaseBuilding:
	for node in get_nodes_in_group("placed_buildings"):
		if node is BaseBuilding and node.building_type_id == type_id and not node.is_queued_for_deletion():
			return node
	return null

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: " + description)
	else:
		print("FAIL: " + description)

func _finish() -> void:
	print("%d/%d PASS" % [_passed, _total])
	quit(0 if _passed == _total else 1)
