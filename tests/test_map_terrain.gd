extends SceneTree

# Bản đồ Rừng Nguyệt Ảnh: nền, sông và cầu, hồ, vòng vách Tàn Tích, cổng khóa theo nhiệm vụ, save/load.
const TEST_SLOT := 92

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
	var terrain: Node = scene.get_node("Environment/Terrain")
	var navigation: Node = scene.get_node("NPCManager")
	var gate: Node = scene.get_node("Environment/RuinsGate")
	var world := root.get_node("WorldState")
	var save_manager := root.get_node("SaveManager")
	var player: CharacterBody2D = scene.get_node("Player")
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
	navigation.call("refresh_navigation")
	var layer: TileMapLayer = terrain.get_node("Ground")

	# Nền: Rừng Nguyệt Ảnh là rừng, không còn đầm lầy hay đồi cát.
	# (2026-11-24) Khung phủ cả lục địa; phần chưa mở có địa hình thật nhưng bị lớp Locked chặn.
	_check(layer.get_used_cells().size() == terrain.MAP_CELLS.x * terrain.MAP_CELLS.y and terrain.MAP_CELLS == Vector2i(320, 180) and terrain.MAP_CELLS == terrain.WORLD_CELLS, "Tile phủ kín cả lục địa 320x180 ô")
	var locked_layer := terrain.get_node("Locked") as TileMapLayer
	var snow_north := layer.get_used_cells().filter(func(c): return int(layer.get_cell_tile_data(c).get_custom_data("ground")) == terrain.Ground.SNOW)
	var snow_locked := snow_north.all(func(c): return locked_layer.get_cell_source_id(c) >= 0)
	_check(snow_north.size() > 0 and snow_locked, "Núi tuyết phía bắc có tile, đều nằm trong vùng chưa mở")
	_check(terrain.get_ground_at(Vector2(1000, -300)) == terrain.Ground.VOID, "Vùng chưa mở phía bắc bị chặn (lớp Locked)")
	_check(terrain.is_in_play_area(Vector2(-600, 1100)) and terrain.is_in_play_area(Vector2(3300, 1100)) and not terrain.is_in_play_area(Vector2(1000, -300)), "Vùng chơi kéo sang tây, sang đông; phía bắc đường ranh là mây")
	_check(terrain.get_ground_at(Vector2(944, 640)) == terrain.Ground.DIRT, "Trại là khoảng trống đất")
	_check(terrain.get_ground_at(Vector2(1500, 200)) == terrain.Ground.FOREST, "Khu Rừng nền rừng")
	_check(terrain.get_ground_at(Vector2(2200, 520)) == terrain.Ground.GOLD, "Mỏ Vàng là bãi đá lộ quặng vàng")
	_check(terrain.get_ground_at(Vector2(2100, 900)) == terrain.Ground.RUIN, "Tàn Tích nền đá cổ")
	_check(terrain.get_ground_at(Vector2(-2000, 10)) == -1 and terrain.get_ground_at(Vector2(1000, 2000)) == -1, "Ngoài bản đồ không có nền")
	_check(terrain.get_ground_at(Vector2(24, 24)) == terrain.Ground.VOID and not terrain.is_in_play_area(Vector2(24, 24)), "Góc khung bản đồ nằm ngoài vùng chơi bầu dục, bị chặn")
	_check(terrain.is_in_play_area(Vector2(1280, 720)) and terrain.is_in_play_area(Vector2(944, 600)), "Trại nằm trong vùng chơi")
	var outside_nodes := 0
	var locked_nodes := 0
	for node in get_nodes_in_group("resource_nodes") + get_nodes_in_group("enemies"):
		var v: float = terrain.play_shape_value((node as Node2D).global_position)
		# (2026-11-24) Tài nguyên núi được đặt sẵn sâu trong vùng khóa (lớp Locked chặn tới khi mở vùng).
		if v > 1.15 and node.is_in_group("resource_nodes"):
			locked_nodes += 1
		elif v > 1.15 and node.get("region_id") == &"north_mountains":
			pass # (2026-12-25) sói tuyết trên núi băng
		elif v > 0.85:
			outside_nodes += 1
	_check(outside_nodes == 0, "Không tài nguyên hay quái nào nằm sát mép mây (trong hay ngoài)")
	_check(locked_nodes > 0, "Có tài nguyên núi đặt sẵn sâu trong vùng khóa")
	var kinds := {}
	# Chỉ xét trong hình bầu dục của Rừng Nguyệt Ảnh cũ (phần nối ra lục địa có bãi cát bờ biển).
	var in_old_oval := func(c: Vector2i) -> bool:
		var rel := (Vector2(c) * 16.0 + Vector2(8, 8) - Vector2(1280, 720)) / Vector2(76 * 16, 42 * 16)
		return pow(absf(rel.x), 4.0) + pow(absf(rel.y), 4.0) <= 1.0
	# (2026-11-21) Cát chỉ là bãi biển: ô cát nào cũng cách nước biển (hàng 11) tối đa 8 ô
	# (2026-12-07: bãi cát rộng 2,5-7,5 ô theo nhiễu, trước đây cố định 3 ô).
	var obstacle_layer := terrain.get_node("Obstacles") as TileMapLayer
	var inland_sand := 0
	for cell in layer.get_used_cells().filter(in_old_oval):
		var kind := int(layer.get_cell_tile_data(cell).get_custom_data("ground"))
		kinds[kind] = true
		if kind == terrain.Ground.SAND:
			var by_sea := false
			for dx in range(-8, 9):
				for dy in range(-8, 9):
					var n: Vector2i = cell + Vector2i(dx, dy)
					if obstacle_layer.get_cell_source_id(n) >= 0 and obstacle_layer.get_cell_atlas_coords(n).y == 5:
						by_sea = true
			if not by_sea:
				inland_sand += 1
	_check(not kinds.has(terrain.Ground.MUD) and inland_sand == 0, "Rừng Nguyệt Ảnh không còn đầm lầy; cát chỉ ở bãi biển")
	# Không cây nào (tán 3x3) phủ lên bãi cát.
	var canopy := terrain.get_node("Canopy") as TileMapLayer
	var sand_trees := 0
	for cell in canopy.get_used_cells():
		# (2026-11-24) Cây dừa (hàng 31 cột 0) mọc trên bãi cát có chủ đích.
		if canopy.get_cell_atlas_coords(cell) == Vector2i(6, 18):
			continue
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				var g := layer.get_cell_tile_data(cell + Vector2i(dx, dy))
				if g and int(g.get_custom_data("ground")) == terrain.Ground.SAND:
					sand_trees += 1
	for node in terrain.get_node("TreeNodes").get_children():
		var g := layer.get_cell_tile_data(Vector2i(((node as Node2D).position / 16.0).floor()))
		if g and int(g.get_custom_data("ground")) == terrain.Ground.SAND:
			sand_trees += 1
	_check(sand_trees == 0, "Không có cây trên bãi cát")
	var forest_cells := 0
	for cell in layer.get_used_cells().filter(in_old_oval):
		if int(layer.get_cell_tile_data(cell).get_custom_data("ground")) == terrain.Ground.FOREST:
			forest_cells += 1
	_check(forest_cells > 160 * 90 / 4, "Rừng phủ phần lớn bản đồ")
	# Bản đồ nằm trong scene riêng, tileset lưu thành file để sửa trong editor.
	_check(terrain.scene_file_path == "res://scenes/world_map.tscn", "Bản đồ nạp từ scene world_map.tscn")
	_check(layer.tile_set.resource_path == "res://assets/tiles/terrain_tileset.tres", "Tileset là file riêng, sửa được trong editor")
	var obstacles: TileMapLayer = terrain.get_node("Obstacles")
	_check(terrain.has_node("Decoration") and obstacles.get_used_cells().size() > 0, "Có lớp Vật cản và lớp Trang trí")
	_check(terrain.get_ground_at(Vector2(380, 1080)) == terrain.Ground.WATER, "Hồ nước nằm ở lớp Vật cản")
	_check(layer.get_cell_tile_data(Vector2i(40, 21)).get_custom_data("ground") == terrain.Ground.GRASS, "Tile mang loại nền trong custom data")
	# Không còn bức vách thẳng chia đôi bản đồ.
	var long_wall := false
	for y in 90:
		var run := 0
		for x in 160:
			run = run + 1 if int(terrain.get_ground_at(Vector2(x, y) * 16.0 + Vector2(8, 8))) == terrain.Ground.CLIFF else 0
			if run >= 60:
				long_wall = true
	_check(not long_wall, "Không có bức vách thẳng dài chia cắt rừng")

	# Tài nguyên không nằm trên ô chặn.
	# (2026-11-24) Tài nguyên núi đặt sẵn trong vùng khóa: xét địa hình dưới lớp Locked.
	var blocked_nodes := 0
	for node in get_nodes_in_group("resource_nodes"):
		var ncell := Vector2i(((node as Node2D).global_position / 16.0).floor())
		var od: TileData = obstacles.get_cell_tile_data(ncell)
		if od and int(od.get_custom_data("ground")) in terrain.SOLID_GROUNDS:
			blocked_nodes += 1
	_check(blocked_nodes == 0, "Không điểm tài nguyên nào nằm trên nước hay vách đá")
	var far_count := 0
	for node in get_nodes_in_group("resource_nodes"):
		if str(node.get("node_id")).begins_with("far_"):
			far_count += 1
	# Hòn đá nhỏ rải trên bản đồ nhặt được 1 đá (2026-11-17).
	var pebbles: Node = terrain.get_node_or_null("StonePickups")
	_check(pebbles != null and pebbles.get_child_count() >= 20, "Có hòn đá nhỏ nhặt được rải trên bản đồ")
	if pebbles and pebbles.get_child_count() > 0:
		var pebble: Node = pebbles.get_child(0)
		var inv := root.get_node("InventoryManager")
		var before := int(inv.call("get_item_count", &"stone"))
		pebble.call("_try_gather")
		_check(pebble.get("node_type") == "pebble" and pebble.is_in_group("resource_nodes") and int(inv.call("get_item_count", &"stone")) == before + 1 and bool(pebble.get("is_harvested")), "Nhặt hòn đá nhỏ được 1 đá rồi hòn đá biến mất")
		pebble.call("set_harvested", false, false)
	# Bụi quả đỏ rải trong rừng là thảo dược nhặt được (2026-11-17).
	var herbs: Node = terrain.get_node_or_null("HerbPickups")
	_check(herbs != null and herbs.get_child_count() >= 15, "Có bụi thảo dược nhặt được rải trên bản đồ")
	if herbs and herbs.get_child_count() > 0:
		var bush: Node = herbs.get_child(0)
		var inv_h := root.get_node("InventoryManager")
		var herb_before := int(inv_h.call("get_item_count", &"herb"))
		bush.call("_try_gather")
		_check(bush.get("node_type") == "herb" and int(inv_h.call("get_item_count", &"herb")) == herb_before + 1 and bool(bush.get("is_harvested")), "Nhặt bụi thảo dược được 1 thảo dược")
		bush.call("set_harvested", false, false)
	# Gốc cây nhặt được 1 gỗ (2026-11-17).
	var stumps: Node = terrain.get_node_or_null("WoodPickups")
	_check(stumps != null and stumps.get_child_count() >= 10, "Có gốc cây nhặt được gỗ rải trên bản đồ")
	if stumps and stumps.get_child_count() > 0:
		var stump: Node = stumps.get_child(0)
		var inv_w := root.get_node("InventoryManager")
		var wood_before := int(inv_w.call("get_item_count", &"wood"))
		stump.call("_try_gather")
		_check(stump.get("node_type") == "stump" and int(inv_w.call("get_item_count", &"wood")) == wood_before + 1 and bool(stump.get("is_harvested")), "Nhặt gốc cây được 1 gỗ")
		stump.call("set_harvested", false, false)
	# Cây tán trơn sẫm chặt được 3 gỗ, tảng đá đập được 3 đá (2026-11-17).
	var inv_r := root.get_node("InventoryManager")
	for spec in [["TreeNodes", &"wood", "tree"], ["RockNodes", &"stone", "rock"]]:
		var holder: Node = terrain.get_node_or_null(spec[0])
		_check(holder != null and holder.get_child_count() >= 10, "Có %s trên bản đồ" % spec[0])
		if holder and holder.get_child_count() > 0:
			var target: Node = holder.get_child(0)
			var amount_before := int(inv_r.call("get_item_count", spec[1]))
			target.call("_try_gather")
			_check(target.get("node_type") == spec[2] and int(inv_r.call("get_item_count", spec[1])) == amount_before + 3, "%s cho 3 %s" % [spec[0], spec[1]])
			target.call("set_harvested", false, false)
	# Tán cây (3x3 ô, gốc ở ô dưới giữa) không chồng lên nhau.
	var canopy_cover := {}
	var canopy_overlap := 0
	var tree_cells: Array[Vector2i] = []
	for cell in (terrain.get_node("Canopy") as TileMapLayer).get_used_cells():
		tree_cells.append(cell)
	for node in terrain.get_node("TreeNodes").get_children() + terrain.get_node("PineNodes").get_children():
		tree_cells.append(Vector2i(((node as Node2D).position / 16.0).floor()))
	for cell in tree_cells:
		for dx in range(-1, 2):
			for dy in range(-2, 1):
				var k: Vector2i = cell + Vector2i(dx, dy)
				if canopy_cover.has(k):
					canopy_overlap += 1
				canopy_cover[k] = true
	_check(canopy_overlap == 0, "Tán cây không che lên nhau")
	_check(far_count == 6,"Vùng phía nam có 6 điểm tài nguyên (cây, thảo dược; đá và vàng chỉ ở bãi mỏ)")

	# Sông chặn đường, chỉ qua được ở cầu.
	player.global_position = Vector2(1240, 400)
	player.velocity = Vector2.ZERO
	await physics_frame
	_check(player.test_move(player.global_transform, Vector2(120, 0)), "Sông chặn người chơi")
	# (2026-11-17) Cầu đông-tây rộng 3 ô: đứng ở hàng giữa (hàng dưới của cầu 2 ô cũ) vẫn đi qua được.
	var bridge_cells: Array = terrain.get_meta("bridges", []).filter(func(b): return b[1] and b[0].x < 90 and b[0].y < 20)
	var bx := Vector2i(9999, 9999)
	var bmax := Vector2i(-9999, -9999)
	for b in bridge_cells:
		bx = Vector2i(mini(bx.x, b[0].x), mini(bx.y, b[0].y))
		bmax = Vector2i(maxi(bmax.x, b[0].x), maxi(bmax.y, b[0].y))
	_check(bmax.y - bx.y + 1 == 3, "Cầu đông-tây phía bắc rộng 3 ô")
	player.global_position = Vector2(bx.x * 16 - 8, (bx.y + 1) * 16 + 8)
	await physics_frame
	_check(not player.test_move(player.global_transform, Vector2((bmax.x - bx.x + 2) * 16, 0)), "Đứng hàng dưới của cầu cũ vẫn đi qua sông được")
	player.global_position = Vector2(1240, 400)
	await physics_frame
	var to_iron: PackedVector2Array = navigation.call("get_world_path", Vector2(944, 640), Vector2(1600, 560))
	_check(not to_iron.is_empty() and not _crosses_water(terrain, to_iron), "Từ Trại tới Mỏ Sắt đi qua cầu, không lội nước")
	var to_south: PackedVector2Array = navigation.call("get_world_path", Vector2(944, 640), Vector2(700, 1180))
	_check(not to_south.is_empty() and not _crosses_water(terrain, to_south), "Từ Trại xuống rừng phía nam qua cầu")
	var water_path: PackedVector2Array = navigation.call("get_world_path", Vector2(200, 1200), Vector2(560, 1200))
	_check(not water_path.is_empty() and not _crosses_water(terrain, water_path), "Đường đi vòng tránh hồ")

	# Cổng Tàn Tích.
	_check(not gate.is_open and not bool(world.is_region_unlocked(&"ruins")), "Cổng Tàn Tích ban đầu đóng")
	_check((navigation.call("get_world_path", Vector2(2128, 650), Vector2(2100, 900)) as PackedVector2Array).is_empty(), "Cổng đóng thì không có đường vào Tàn Tích")
	var from_outside: PackedVector2Array = navigation.call("get_world_path", Vector2(1500, 900), Vector2(2100, 900))
	_check(from_outside.is_empty(), "Vòng vách đá quanh Tàn Tích chặn mọi lối trừ cổng")
	_check(await _save(save_manager), "Lưu khi cổng còn đóng")
	world.unlock_region(&"ruins")
	await _wait_frames(12)
	_check(gate.is_open and not gate.visible, "Mở khóa thì cổng mở")
	var through_gate: PackedVector2Array = navigation.call("get_world_path", Vector2(2128, 650), Vector2(2100, 900))
	_check(not through_gate.is_empty(), "Cổng mở thì có đường vào Tàn Tích")
	_check(await _load(save_manager), "F9 về lúc cổng đóng")
	await _wait_frames(12)
	_check(not gate.is_open and gate.visible, "F9 khóa lại cổng")
	_check((navigation.call("get_world_path", Vector2(2128, 650), Vector2(2100, 900)) as PackedVector2Array).is_empty(), "F9 cũng khóa lại đường đi")

	# Nhiệm vụ mở cổng.
	var quests := root.get_node("QuestManager")
	_check(quests.get_quest_definition(&"sys_05_defend")["rewards"]["unlock_regions"] == [&"ruins"], "Nhiệm vụ phòng thủ mở cổng Tàn Tích")
	var archive: Node2D = scene.get_node("AncientArchive")
	_check(int(terrain.get_ground_at(archive.global_position)) == terrain.Ground.RUIN, "Di tích cuối nằm trong Tàn Tích")

	# (2026-11-24) Nút F3 "Mở thế giới": tắt chặn vùng chưa mở và ẩn mây, bấm lại thì khóa lại.
	var north := Vector2(1000, -300)
	var blocked_at := func() -> bool:
		var query := PhysicsPointQueryParameters2D.new()
		query.position = north
		query.collision_mask = 1
		return not scene.get_world_2d().direct_space_state.intersect_point(query).is_empty()
	await physics_frame
	_check(blocked_at.call(), "Vùng chưa mở phía bắc bị chặn khi chưa mở thế giới")
	var open_btn := scene.get_node("DebugPanel").find_child("BtnOpenWorld", true, false) as Button
	_check(open_btn != null and open_btn.toggle_mode, "Bảng F3 có nút Mở thế giới")
	open_btn.button_pressed = true
	await physics_frame
	await physics_frame
	_check(not blocked_at.call() and not terrain.get_node("FogBorder").visible, "Mở thế giới: đi được vào vùng dưới mây, mây ẩn")
	# Bản đồ nhỏ/M hiện cả vùng chưa mở: điểm ảnh phía bắc lấy đúng màu ô tile, không phải mây.
	var minimap := scene.get_node("Minimap")
	var north_px: Vector2i = (Vector2i(north / 16.0) + terrain.REGION_OFFSET) * terrain.CONTINENT_PIXELS_PER_CELL
	var map_img: Image = (minimap.get("_world_rect").texture as Texture2D).get_image()
	var tile_img: Image = minimap.build_map_image()
	var tile_px: Color = tile_img.get_pixelv(Vector2i(north / 16.0) - terrain.MAP_ORIGIN)
	_check(tile_px.a > 0.5 and map_img.get_pixelv(north_px).is_equal_approx(tile_px), "Mở thế giới: bản đồ nhỏ/M hiện địa hình vùng chưa mở")
	open_btn.button_pressed = false
	await physics_frame
	await physics_frame
	_check(blocked_at.call() and terrain.get_node("FogBorder").visible, "Bấm lại thì khóa thế giới, mây hiện lại")
	map_img = (minimap.get("_world_rect").texture as Texture2D).get_image()
	_check(minimap.build_map_image().get_pixelv(Vector2i(north / 16.0) - terrain.MAP_ORIGIN).a == 0.0 and not map_img.get_pixelv(north_px).is_equal_approx(tile_px), "Khóa lại thì bản đồ che vùng chưa mở như cũ")

	# (2026-11-24) Tầng địa hình: vách giữa các tầng, nhảy xuống tầng thấp, không nhảy lên.
	_check(terrain.has_meta("heights") and terrain.get_tier_at(Vector2(1000, -1050)) >= 0, "Bản đồ có độ cao từng ô để tính tầng")
	var obst: TileMapLayer = terrain.get_node("Obstacles")
	var jump_from := Vector2.ZERO
	var jump_dir := Vector2.ZERO
	var low_side := Vector2.ZERO
	for cell in obst.get_used_cells():
		if int(obst.get_cell_tile_data(cell).get_custom_data("ground")) != terrain.Ground.CLIFF or Rect2i(0, 0, 160, 90).has_point(cell):
			continue
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			# Sườn vách dày 1-3 ô: đi ngược về phía tầng cao tới ô đầu tiên không phải vách.
			var back: Vector2i = cell - d
			while obst.get_cell_tile_data(back) != null and int(obst.get_cell_tile_data(back).get_custom_data("ground")) == terrain.Ground.CLIFF and (back - cell).length() < 3:
				back -= d
			var hi: Vector2 = Vector2(back) * 16.0 + Vector2(8, 8)
			var lo: Vector2 = Vector2(cell + d) * 16.0 + Vector2(8, 8)
			if terrain.get_terrain_at(hi) in terrain.SOLID_GROUNDS or terrain.get_terrain_at(lo) in terrain.SOLID_GROUNDS:
				continue
			if terrain.get_tier_at(hi) > terrain.get_tier_at(lo) and terrain.get_tier_at(lo + Vector2(d) * 4.0) < terrain.get_tier_at(hi):
				jump_from = hi
				jump_dir = Vector2(d)
				low_side = lo
				break
		if jump_dir != Vector2.ZERO:
			break
	_check(jump_dir != Vector2.ZERO, "Có vách giữa hai tầng địa hình")
	open_btn.button_pressed = true
	await physics_frame
	var landing: Variant = player.call("find_jump_landing", jump_from, jump_dir)
	_check(landing != null and terrain.get_tier_at(landing) < terrain.get_tier_at(jump_from), "Đứng mép vách tầng cao nhảy xuống được tầng thấp")
	_check(player.call("find_jump_landing", low_side, -jump_dir) == null, "Không nhảy lên được tầng cao (phải đi đèo)")
	_check(player.call("find_jump_landing", Vector2(944, 600), Vector2.RIGHT) == null, "Đất bằng không có vách: chỉ bật tại chỗ")
	# (2026-11-24) Suối hẹp 1 ô nhảy qua được, nước rộng 2 ô thì không.
	var stream_ok := false
	var wide_ok := false
	for cell in obst.get_used_cells():
		if stream_ok and wide_ok:
			break
		if int(obst.get_cell_tile_data(cell).get_custom_data("ground")) != terrain.Ground.WATER:
			continue
		for d in [Vector2i.RIGHT, Vector2i.DOWN]:
			var a: Vector2 = Vector2(cell - d) * 16.0 + Vector2(8, 8)
			var b1: Vector2 = Vector2(cell + d) * 16.0 + Vector2(8, 8)
			var b2: Vector2 = Vector2(cell + d * 2) * 16.0 + Vector2(8, 8)
			var land := func(p: Vector2) -> bool:
				var g: int = terrain.get_terrain_at(p)
				return g >= 0 and not g in terrain.SOLID_GROUNDS and terrain.get_tier_at(p) == terrain.get_tier_at(a)
			if not land.call(a):
				continue
			if not stream_ok and land.call(b1) and land.call(b1 + Vector2(d) * 16.0):
				stream_ok = player.call("find_jump_landing", a, Vector2(d)) != null
			elif not wide_ok and terrain.get_terrain_at(b1) == terrain.Ground.WATER and land.call(b2) and land.call(b2 + Vector2(d) * 16.0):
				wide_ok = player.call("find_jump_landing", a, Vector2(d)) == null
	_check(stream_ok, "Nhảy qua được suối hẹp 1 ô")
	_check(wide_ok, "Không nhảy qua được nước rộng 2 ô")
	player.global_position = jump_from
	player.reset_physics_interpolation()
	player.call("_start_jump", jump_dir)
	await create_timer(0.8).timeout
	_check(not bool(player.get("is_jumping")) and player.global_position.distance_to(landing) < 2.0 and player.get_collision_mask_value(1), "Nhảy xong đáp đúng chỗ ở tầng dưới, va chạm bật lại")
	open_btn.button_pressed = false
	await physics_frame
	player.global_position = Vector2(944, 600)
	player.reset_physics_interpolation()

	# (2026-11-24) Điều khiển: Space nhảy; nhấn nhanh chuột phải là lướt, giữ là chạy.
	var space_jump := InputMap.action_get_events("jump").any(func(e): return e is InputEventKey and e.physical_keycode == KEY_SPACE)
	var space_dodge := InputMap.action_get_events("dodge").any(func(e): return e is InputEventKey and e.physical_keycode == KEY_SPACE)
	_check(space_jump and not space_dodge, "Space là nút nhảy, không còn là lướt")
	player.set("stamina", 100.0)
	player.set("dodge_cooldown_timer", 0.0)
	Input.action_press("sprint")
	player.call("_physics_process", 1.0 / 60.0)
	Input.action_release("sprint")
	player.call("_physics_process", 1.0 / 60.0)
	_check(bool(player.get("is_dodging")), "Nhấn nhanh chuột phải thì lướt né")
	player.call("_end_dodge")
	Input.action_press("sprint")
	for _i in 20:
		player.call("_physics_process", 1.0 / 60.0)
	_check(bool(player.call("_is_sprint_active")) and not bool(player.get("is_dodging")), "Giữ chuột phải thì chạy, không lướt")
	Input.action_release("sprint")
	player.call("_physics_process", 1.0 / 60.0)
	_check(not bool(player.get("is_dodging")), "Nhả chuột phải sau khi giữ thì không lướt")
	# (2026-12-21) Cú nhấn ngắn hơn một khung hình (bấm touchpad): nhấn và nhả tới trong cùng khung vẫn lướt.
	player.set("dodge_cooldown_timer", 0.0)
	player.set("stamina", 100.0)
	for pressed in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_RIGHT
		click.pressed = pressed
		player.call("_input", click)
	player.call("_physics_process", 1.0 / 60.0)
	_check(bool(player.get("is_dodging")), "Nhấn nhả chuột phải trong cùng một khung vẫn lướt")
	player.call("_end_dodge")
	# Bấm lúc lướt còn hồi (dưới 0,2 giây) thì lướt ngay khi hồi xong.
	player.set("dodge_cooldown_timer", 0.1)
	player.set("stamina", 100.0)
	Input.action_press("sprint")
	player.call("_physics_process", 1.0 / 60.0)
	Input.action_release("sprint")
	player.call("_physics_process", 1.0 / 60.0)
	var dodged_late := false
	for _i in 10:
		player.call("_physics_process", 1.0 / 60.0)
		dodged_late = dodged_late or bool(player.get("is_dodging"))
	_check(dodged_late, "Bấm lướt hơi sớm lúc còn hồi thì lướt khi hồi xong")
	player.call("_end_dodge")

	# (2026-11-24) Tài nguyên mới: đồng hoa có bụi Mật hoa, núi tuyết có Tinh ngân, Trường sinh thảo.
	var inv_new := root.get_node("InventoryManager")
	_check(inv_new.get_item_def(&"mat_hoa") != null and inv_new.get_item_def(&"tinh_ngan") != null and inv_new.get_item_def(&"truong_sinh_thao") != null, "Có vật phẩm Mật hoa, Tinh ngân, Trường sinh thảo")
	for spec in [["NectarPickups", &"mat_hoa"], ["SilverNodes", &"tinh_ngan"], ["SnowHerbPickups", &"truong_sinh_thao"], ["PineNodes", &"wood"]]:
		var holder: Node = terrain.get_node_or_null(spec[0])
		_check(holder != null and holder.get_child_count() > 0 and holder.get_child(0).get("resource_id") == spec[1], "Có %s cho %s" % [spec[0], spec[1]])
	var blend: TileMapLayer = terrain.get_node("Blend")
	_check(blend.get_cell_atlas_coords(Vector2i(33, 22)).y == 11, "Cánh đồng hoa ở cuối đường mòn chỗ xuất phát")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(_slot_path()))
	_finish()

func _wait_frames(count: int) -> void:
	for _i in count:
		await physics_frame
	await process_frame

func _slot_path() -> String:
	return "user://saves/slot_%02d.json" % TEST_SLOT

func _save(save_manager: Node) -> bool:
	await create_timer(0.45).timeout
	return bool(save_manager.call("save_game", TEST_SLOT))

func _load(save_manager: Node) -> bool:
	await create_timer(0.45).timeout
	return bool(save_manager.call("load_game", TEST_SLOT))

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: " + description)
	else:
		printerr("FAIL: " + description)

func _finish() -> void:
	print("Map terrain checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)

func _crosses_water(terrain: Node, path: PackedVector2Array) -> bool:
	for point in path:
		if int(terrain.get_ground_at(point)) == terrain.Ground.WATER:
			return true
	return false
