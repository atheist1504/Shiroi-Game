extends SceneTree

# (2026-12-25) Núi băng phía bắc: mở vùng, rương, sói tuyết, boss; 2 nhiệm vụ mỏ; sói thường ở bản đồ quen.
var _passed := 0
var _total := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 4:
		await physics_frame
	var world := root.get_node("WorldState")
	var quests := root.get_node("QuestManager")
	var bus := root.get_node("EventBus")
	var terrain := scene.get_node("Environment/Terrain")
	var north: Node = scene.get_node("NorthPass")
	var minimap: Node = scene.get_node("Minimap")
	var player: Node2D = scene.get_node("Player")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	for enemy in get_nodes_in_group("enemies"):
		if enemy.get("region_id") != &"north_mountains":
			enemy.process_mode = Node.PROCESS_MODE_DISABLED
	var locked := terrain.get_node("Locked") as TileMapLayer
	var peak := Vector2(1032, -776)

	var first_wolf: Node2D = scene.get_node("SnowWolf1")
	for i in 30:
		await physics_frame
	_check(first_wolf.global_position == Vector2(40, -648) and not first_wolf.can_process(), "Vùng còn khóa: sói tuyết đứng yên đúng chỗ")

	# --- Chữ nhắc khi lại gần mây ---
	var tips := get_first_node_in_group("tutorial_tips")
	var hint: Label = tips.get("_text")
	var panel: Control = tips.get("_panel")
	player.global_position = Vector2(944, 640)
	await create_timer(0.3).timeout
	_check(tips.get("_notice") == "", "Ở Trại: không có chữ nhắc mây")
	var border := Vector2(1700, 60)
	while not terrain.is_locked_at(border):
		border.y -= 16.0
	player.global_position = border + Vector2(0, 40)
	await create_timer(0.3).timeout
	_check(panel.visible and hint.text == "Mây đen giăng lối, hãy hoàn thành nhiệm vụ:\nBản Ghi Trong Tàn Tích và Kẻ Giữ Mỏ Vàng" and tips.get("_title").text == "[HỆ THỐNG] Thông báo", "Lại gần mây: ô Hệ thống nhắc hai nhiệm vụ")
	player.global_position = Vector2(1144, 1464)
	await create_timer(0.3).timeout
	_check(tips.get("_notice") == "" and tips.get("_title").text == "[HỆ THỐNG] Gợi ý", "Bờ biển phía nam: không nhắc mây")
	player.global_position = border + Vector2(0, 40)

	# --- Nhiệm vụ mỏ và nối tiếp ---
	_check(int(quests.get_quest_status(&"side_iron_vein")) == 0 and int(quests.get_quest_status(&"side_gold_lord")) == 0, "Nhiệm vụ mỏ khóa khi chưa tới Trại")
	var statuses: Dictionary = quests.get("_quest_status")
	statuses[&"side_iron_vein"] = 2
	statuses[&"side_gold_lord"] = 2
	bus.item_collected.emit(&"iron_ore", 6)
	_check(int(quests.get_quest_status(&"side_iron_vein")) == 3, "Có 6 Quặng sắt thì xong Quặng Đỏ")
	bus.enemy_defeated.emit(&"hog_lord", &"zone_gold_mine")
	_check(int(quests.get_quest_status(&"side_gold_lord")) == 3, "Hạ Nhím Đá Chúa thì xong Kẻ Giữ Mỏ Vàng")
	_check(north.get_missing()[1] == "Kẻ Giữ Mỏ Vàng (đã xong, mở Nhật ký nhận thưởng)", "Xong mà chưa nhận thưởng thì nhắc nhận thưởng")
	quests.complete_quest(&"side_gold_lord")
	await create_timer(0.3).timeout
	_check(panel.visible and hint.text.ends_with("\nBản Ghi Trong Tàn Tích"), "Xong một nhiệm vụ thì chỉ còn nhắc nhiệm vụ kia")
	_check(int(quests.get_quest_status(&"side_snow_path")) == 2 and bool(world.get_flag(&"gold_lord_defeated", false)), "Nhận thưởng xong thì mở Mây Tan Phía Bắc")

	# --- Mở vùng: cần đủ hai điều kiện ---
	await process_frame
	await process_frame
	_check(not bool(north.get("is_open")) and locked.collision_enabled and terrain.is_locked_at(peak), "Mới hạ Nhím Đá Chúa: núi băng còn khóa")
	var locked_pixel: Color = minimap.build_map_image().get_pixelv(Vector2i((peak / 16.0).floor()) - terrain.MAP_ORIGIN)
	var before: Dictionary = world.to_dict()
	world.set_flag(&"demo_completed", true)
	var started := Time.get_ticks_msec()
	await process_frame
	await process_frame
	print("mo vung mat ", Time.get_ticks_msec() - started, " ms")
	for i in 4:
		await physics_frame
	_check(bool(north.get("is_open")) and world.is_region_unlocked(&"north_mountains"), "Xong cả Bản Ghi Trong Tàn Tích thì mây tan")
	_check(not locked.collision_enabled and not terrain.is_locked_at(peak) and int(terrain.get_ground_at(peak)) == terrain.Ground.SNOW, "Lớp khóa hết chặn, đỉnh núi là nền tuyết")
	_check(terrain.get_node("FogBorder").visible, "Mây còn viền quanh khung bản đồ")
	var open_pixel: Color = minimap.build_map_image().get_pixelv(Vector2i((peak / 16.0).floor()) - terrain.MAP_ORIGIN)
	_check(locked_pixel.a < 0.1 and open_pixel.a > 0.9, "Bản đồ vẽ địa hình núi băng sau khi mở")
	var fog: Image = minimap.build_fog_image()
	var chunk: Vector2i = minimap._chunk_of(peak)
	_check(chunk.y < 0 and fog.get_pixel(chunk.x, chunk.y - minimap._chunk_top()).a > 0.5, "Núi băng chưa đi tới thì bản đồ vẫn che")
	minimap.reveal_around(peak)
	fog = minimap.build_fog_image()
	_check(fog.get_pixel(chunk.x, chunk.y - minimap._chunk_top()).a < 0.1 and fog.get_pixel(chunk.x + 12, chunk.y - minimap._chunk_top()).a > 0.5, "Đi tới đỉnh núi thì chỗ đó hiện, chỗ khác vẫn che")

	await create_timer(0.3).timeout
	_check(tips.get("_notice") == "", "Mây tan thì hết chữ nhắc")
	_check(first_wolf.can_process(), "Vùng mở: sói tuyết hoạt động")

	# --- Đi bộ tới được mọi rương, quái (dò va chạm thật) ---
	var reach := _reachable(terrain, Vector2(944, 640))
	var bad: Array = []
	var chests: Node = scene.get_node("TreasureChests")
	for data in chests.CHESTS:
		if not reach.has(_cell(chests.get_chest(data["id"]).global_position)):
			bad.append(data["id"])
	_check(bad.is_empty(), "Đi bộ từ Trại tới được cả 20 rương %s" % str(bad))
	# (2026-12-26) Tinh ngân, Trường sinh thảo rải trên núi, đi bộ tới được, thu thập được.
	var found := {&"tinh_ngan": 0, &"truong_sinh_thao": 0}
	for node in get_nodes_in_group("resource_nodes"):
		if found.has(node.resource_id):
			found[node.resource_id] += 1
			if not reach.has(_cell(node.global_position)) or terrain.get_tier_at(node.global_position) < 2:
				bad.append(str(node.name))
	_check(found[&"tinh_ngan"] == 5 and found[&"truong_sinh_thao"] == 5 and bad.is_empty(), "Trên núi có 5 Tinh ngân, 5 Trường sinh thảo, đều tới được %s" % str(bad))
	var inventory := root.get_node("InventoryManager")
	var ore: Node = scene.get_node("ResourceNodes/NorthSilver01")
	var herb: Node = scene.get_node("ResourceNodes/NorthHerb01")
	ore.call("_try_gather")
	herb.call("_try_gather")
	_check(ore.is_harvested and herb.is_harvested and int(inventory.get_item_count(&"tinh_ngan")) == 1 and int(inventory.get_item_count(&"truong_sinh_thao")) == 1, "Thu thập được Tinh ngân và Trường sinh thảo")
	var wolves: Array = []
	var boss: Node = scene.get_node("SnowWolfAlpha")
	for enemy in get_nodes_in_group("enemies"):
		if enemy.get("region_id") == &"north_mountains":
			if not reach.has(_cell(enemy.global_position)):
				bad.append(str(enemy.name))
			if enemy != boss:
				wolves.append(enemy)
	_check(wolves.size() == 15 and bad.is_empty(), "15 sói tuyết rải trên núi, chỗ nào cũng tới được %s" % str(bad))
	var close := false
	for a in wolves:
		for b in wolves:
			close = close or (a != b and a.global_position.distance_to(b.global_position) < 90.0)
	_check(not close, "Sói tuyết đứng rải rác, không dồn cục")
	_check(terrain.get_tier_at(boss.global_position) == 3 and boss.is_in_group("boss") and float(boss.get("max_health")) == 1300.0, "Boss Sói Tuyết Đầu Đàn đứng trên đỉnh tuyết")
	_check(int(wolves[0].get_node("Sprite2D").texture.get_width()) == 155 and wolves[0].get("enemy_id") == &"wolf_snow", "Sói tuyết có hình riêng")

	# --- Tường mép khung ---
	var walker := CharacterBody2D.new()
	walker.collision_mask = 1
	var shape := CollisionShape2D.new()
	shape.shape = CircleShape2D.new()
	(shape.shape as CircleShape2D).radius = 5.0
	walker.add_child(shape)
	scene.add_child(walker)
	var top := Vector2(200, -1060)
	walker.global_position = top
	for i in 3:
		await physics_frame
	for i in 120:
		await physics_frame
		walker.velocity = Vector2(0, -300)
		walker.move_and_slide()
	_check(walker.global_position.y > terrain.map_rect().position.y + 20.0, "Không đi ra ngoài khung bản đồ được")
	walker.queue_free()

	# --- Khám phá núi tuyết, boss đánh ---
	bus.region_discovered.emit(&"zone_snow_mountain")
	quests.complete_quest(&"side_snow_path")
	_check(int(quests.get_quest_status(&"side_snow_alpha")) == 2, "Tới Núi Tuyết thì mở nhiệm vụ hạ đầu đàn")
	player.set("max_health", 9999.0)
	player.set("current_health", 9999.0)
	player.global_position = boss.global_position + Vector2(120, 0)
	boss.process_mode = Node.PROCESS_MODE_INHERIT
	var charges := 0
	var ice := 0
	var slams := 0
	var was_charging := false
	var was_slam := false
	for i in 900:
		await physics_frame
		var charging: bool = boss.is_charging()
		if charging and not was_charging:
			charges += 1
		was_charging = charging
		var slam: bool = int(boss.get("current_state")) == 5
		if slam and not was_slam:
			slams += 1
		was_slam = slam
		for node in scene.get_children():
			if node.get("kind") == "ice":
				ice += 1
		player.global_position = boss.global_position + (Vector2(110, 0) if i < 600 else Vector2(40, 0))
		if charges >= 2 and ice > 0 and slams > 0:
			break
	_check(charges >= 2 and ice > 0 and slams > 0, "Boss lao, phun mảnh băng và dậm đất (%d, %d, %d)" % [charges, ice, slams])
	boss.take_damage(99999.0)
	await process_frame
	await process_frame
	_check(int(quests.get_quest_status(&"side_snow_alpha")) == 3, "Hạ Sói Tuyết Đầu Đàn thì xong nhiệm vụ")
	var silver := false
	for pickup in get_nodes_in_group("pickup_items"):
		silver = silver or (pickup.get("item_id") == &"tinh_ngan" and int(pickup.get("amount")) == 3)
	_check(silver, "Boss rơi 3 Tinh ngân")

	# --- Tải save cũ thì khóa lại, save đã mở thì mở ---
	var after: Dictionary = world.to_dict()
	world.load_from_dict(before)
	for i in 4:
		await process_frame
		await physics_frame
	_check(not bool(north.get("is_open")) and locked.collision_enabled and terrain.is_locked_at(peak), "Tải save chưa mở: núi băng khóa lại")
	world.load_from_dict(after)
	for i in 4:
		await process_frame
		await physics_frame
	_check(bool(north.get("is_open")) and not locked.collision_enabled, "Tải save đã mở: núi băng mở")

	# --- Sói thường ở bản đồ quen ---
	var plain := 0
	var camp_slimes := 0
	for enemy in get_nodes_in_group("enemies"):
		if enemy.get("variant") == &"wolf":
			plain += 1
			_check(reach.has(_cell(enemy.global_position)) and enemy.get("enemy_id") == &"wolf" and float(enemy.get("max_health")) == 80.0, "Sói thường %s đứng chỗ đi được, 80 máu" % enemy.name)
		elif enemy.get("enemy_id") == &"slime" and enemy.get("region_id") == &"forest_clearing":
			camp_slimes += 1
	_check(plain == 16 and camp_slimes >= 5, "16 sói thường; quanh Trại còn đủ slime cho nhiệm vụ (%d)" % camp_slimes)
	print("North checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)

func _cell(at: Vector2) -> Vector2i:
	return Vector2i((at / 16.0).floor())

# Loang 4 hướng từ start qua các ô mà thân người chơi đứng lọt.
func _reachable(terrain: Node, start: Vector2) -> Dictionary:
	var space := root.world_2d.direct_space_state
	var query := PhysicsShapeQueryParameters2D.new()
	var probe := CircleShape2D.new()
	probe.radius = 6.0
	query.shape = probe
	query.collision_mask = 1
	var ground := terrain.get_node("Ground") as TileMapLayer
	var seen := {_cell(start): true}
	var queue: Array[Vector2i] = [_cell(start)]
	var index := 0
	while index < queue.size():
		var cell := queue[index]
		index += 1
		for step in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var next: Vector2i = cell + step
			if seen.has(next) or ground.get_cell_source_id(next) < 0:
				continue
			query.transform = Transform2D(0.0, Vector2(next) * 16.0 + Vector2(8, 8))
			if not space.intersect_shape(query, 1).is_empty():
				continue
			seen[next] = true
			queue.append(next)
	return seen

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: " + description)
	else:
		printerr("FAIL: " + description)
