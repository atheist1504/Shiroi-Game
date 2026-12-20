extends SceneTree

# Chụp ảnh kiểm tra bằng mắt (2026-12-20, vòng 2): rương trên bản đồ M, đàn quái di cư,
# trạm nghỉ đêm, chữ "đang cạn". Chạy có cửa sổ:
#   Godot --path . --script tools/capture_dec20b.gd
func _initialize() -> void:
	call_deferred("_run")

func _shot(name: String) -> void:
	await process_frame
	await process_frame
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://docs/screenshots/" + name))

func _wait(n: int) -> void:
	for i in n:
		await process_frame

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await _wait(10)
	var title := scene.get_node_or_null("TitleMenu")
	if title and title.visible:
		title.call("_close", &"new")
	paused = false
	scene.get_node("FirstNight").call("skip_night")
	var player: Node2D = scene.get_node("Player")
	var raid := scene.get_node_or_null("BaseRaid")
	if raid:
		raid.process_mode = Node.PROCESS_MODE_DISABLED
	await _wait(30)

	# 1. Bản đồ M: một rương đã thấy, một rương đã mở.
	var chests: Node = scene.get_node("TreasureChests")
	var minimap: Node = scene.get_node("Minimap")
	player.global_position = chests.get_chest("stone_ledge").global_position + Vector2(40, 0)
	minimap.call("reveal_around", player.global_position)
	await _wait(10)
	chests.open_chest("iron_hollow")
	minimap.call("reveal_around", chests.get_chest("iron_hollow").global_position)
	await _wait(10)
	minimap.set_world_map_open(true)
	await _wait(5)
	await _shot("ban_do_ruong.png")
	minimap.set_world_map_open(false)

	# 2. Đàn quái di cư ở Khu Rừng, người chơi đứng xa ngoài tầm đuổi.
	var migration: Node = scene.get_node("MonsterMigration")
	migration.start_migration(migration.ROUTES[0])
	var pack: Array = migration.get_pack()
	player.global_position = pack[0].global_position + Vector2(180, 40)
	await _wait(90)
	await _shot("dan_quai_di_cu.png")

	# 3. Chữ "đang cạn" ở một cây bị chặt liên tục.
	var tree: Node2D = null
	for node in scene.get_node("ResourceNodes").get_children():
		if node.get("node_id") == &"zone_tree_01":
			tree = node
	if tree:
		for i in 4:
			tree.call("add_strain")
		player.global_position = tree.global_position + Vector2(0, 14)
		await _wait(20)
		await _shot("tai_nguyen_dang_can.png")
	quit(0)
