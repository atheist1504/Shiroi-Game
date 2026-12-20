extends SceneTree

# Chụp ảnh kiểm tra bằng mắt (2026-12-20): gợi ý, ban đêm, rương ẩn. Chạy có cửa sổ.
func _initialize() -> void:
	call_deferred("_run")

func _shot(name: String) -> void:
	await process_frame
	await process_frame
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://docs/screenshots/" + name))

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 10:
		await process_frame
	var title := scene.get_node_or_null("TitleMenu")
	if title and title.visible:
		title.call("_close", &"new")
	paused = false
	scene.get_node("FirstNight").call("skip_night")
	var player: Node2D = scene.get_node("Player")
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
	var chests: Node = scene.get_node("TreasureChests")
	for i in 30:
		await process_frame
	var chest: Node2D = chests.get_chest("ruins_altar")
	player.global_position = chest.global_position + Vector2(20, 6)
	root.get_node("BaseManager").unlock_base_for_debug()
	for i in 40:
		await process_frame
	await _shot("goi_y_ruong_ngay.png")
	var day_night: Node = scene.get_node("DayNight")
	root.get_node("WorldClock").advance(day_night.DAY_LENGTH * 0.7)
	for i in 30:
		await process_frame
	await _shot("ban_dem.png")
	quit(0)
